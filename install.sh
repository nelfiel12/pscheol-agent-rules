#!/usr/bin/env bash
set -euo pipefail

SKILL_NAMES=(
    "pscheol-rules"
    "pscheol-ask"
)
START_MARKER="<!-- pscheol-rules:start -->"
END_MARKER="<!-- pscheol-rules:end -->"
LEGACY_HEADING="# 개인 지침"
LEGACY_SIGNATURE="common-rule.md"
LEGACY_RULE_FILES=(
    "common-rule.md"
    "coding-rule.md"
    "design-rule.md"
    "doc-rule.md"
)

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
GLOBAL_SOURCE="${SCRIPT_DIR}/GLOBAL.md"

for skill_name in "${SKILL_NAMES[@]}"; do
    if [[ ! -d "${SCRIPT_DIR}/skills/${skill_name}" ]]; then
        echo "스킬 원본 폴더를 찾을 수 없습니다: ${SCRIPT_DIR}/skills/${skill_name}" >&2
        exit 1
    fi
done

if [[ ! -f "${GLOBAL_SOURCE}" ]]; then
    echo "전역 지침 원본 파일을 찾을 수 없습니다: ${GLOBAL_SOURCE}" >&2
    exit 1
fi

remove_legacy_rule_files() {
    local dir_path="$1"
    local file_name
    local file_path

    if [[ ! -d "${dir_path}" ]]; then
        return 0
    fi

    for file_name in "${LEGACY_RULE_FILES[@]}"; do
        file_path="${dir_path}/${file_name}"
        if [[ -f "${file_path}" ]]; then
            rm "${file_path}"
            echo "[LEGACY-DEL] ${file_path}"
        fi
    done

    if [[ -z "$(ls -A "${dir_path}")" ]]; then
        rmdir "${dir_path}"
        echo "[LEGACY-RMDIR] ${dir_path}"
    fi
}

remove_legacy_section() {
    local target_path="$1"
    local temp_file

    temp_file="$(mktemp)"

    awk \
        -v start_marker="${START_MARKER}" \
        -v end_marker="${END_MARKER}" \
        -v legacy_heading="${LEGACY_HEADING}" \
        -v legacy_signature="${LEGACY_SIGNATURE}" \
        '
        BEGIN {
            in_managed = 0
            legacy_start = 0
            legacy_end = 0
            count = 0
        }
        {
            count++
            lines[count] = $0

            if ($0 == start_marker) {
                in_managed = 1
                next
            }
            if ($0 == end_marker) {
                in_managed = 0
                next
            }
            if (in_managed) {
                next
            }
            if (legacy_start == 0) {
                if ($0 == legacy_heading) {
                    legacy_start = count
                }
                next
            }
            if (legacy_end == 0 && ($0 ~ /^#[[:space:]]+/ || $0 == start_marker)) {
                legacy_end = count - 1
            }
        }
        END {
            if (legacy_start > 0 && legacy_end == 0) {
                legacy_end = count
            }

            has_signature = 0
            if (legacy_start > 0) {
                for (i = legacy_start; i <= legacy_end; i++) {
                    if (index(lines[i], legacy_signature) > 0) {
                        has_signature = 1
                        break
                    }
                }
            }

            out_count = 0
            for (i = 1; i <= count; i++) {
                if (has_signature && i >= legacy_start && i <= legacy_end) {
                    continue
                }
                out_count++
                out_lines[out_count] = lines[i]
            }

            first = 1
            while (first <= out_count && out_lines[first] ~ /^[[:space:]]*$/) {
                first++
            }
            last = out_count
            while (last >= first && out_lines[last] ~ /^[[:space:]]*$/) {
                last--
            }
            for (i = first; i <= last; i++) {
                print out_lines[i]
            }
        }
        ' "${target_path}" > "${temp_file}"

    if ! cmp -s "${target_path}" "${temp_file}"; then
        mv "${temp_file}" "${target_path}"
        echo "[LEGACY-CLEAN] ${target_path}"
        return 0
    fi

    rm -f "${temp_file}"
}

get_source_version() {
    local commit_info

    if ! commit_info="$(git -C "${SCRIPT_DIR}" log -1 --date=short --format='%h %ad' 2>/dev/null)"; then
        echo "unknown"
        return 0
    fi

    if [[ -z "${commit_info}" ]]; then
        echo "unknown"
        return 0
    fi

    echo "${commit_info}"
}

install_skill_directory() {
    local target_path="$1"
    local source_path="$2"
    local parent_dir

    parent_dir="$(dirname "${target_path}")"
    mkdir -p "${parent_dir}"

    if [[ -L "${target_path}" ]]; then
        rm "${target_path}"
    elif [[ -e "${target_path}" ]]; then
        rm -rf "${target_path}"
    fi

    cp -R "${source_path}" "${target_path}"
    printf '%s\n' "${SOURCE_VERSION}" > "${target_path}/VERSION"
    echo "[COPY] ${target_path} <- ${source_path} (${SOURCE_VERSION})"
}

sync_global_instruction() {
    local target_path="$1"
    local block_file="$2"
    local parent_dir
    local temp_file

    parent_dir="$(dirname "${target_path}")"
    mkdir -p "${parent_dir}"

    if [[ ! -f "${target_path}" ]]; then
        cp "${block_file}" "${target_path}"
        echo "[CREATE] ${target_path}"
        return 0
    fi

    remove_legacy_section "${target_path}"

    temp_file="$(mktemp)"

    if grep -Fq "${START_MARKER}" "${target_path}" && grep -Fq "${END_MARKER}" "${target_path}"; then
        awk \
            -v start_marker="${START_MARKER}" \
            -v end_marker="${END_MARKER}" \
            -v block_file="${block_file}" \
            '
            BEGIN {
                in_block = 0
                replaced = 0
            }
            $0 == start_marker && !replaced {
                while ((getline line < block_file) > 0) {
                    print line
                }
                close(block_file)
                in_block = 1
                replaced = 1
                next
            }
            in_block && $0 == end_marker {
                in_block = 0
                next
            }
            !in_block {
                print
            }
            ' "${target_path}" > "${temp_file}"
        mv "${temp_file}" "${target_path}"
        echo "[UPDATE] ${target_path}"
        return 0
    fi

    if [[ ! -s "${target_path}" ]]; then
        cp "${block_file}" "${target_path}"
        rm -f "${temp_file}"
        echo "[APPEND] ${target_path}"
        return 0
    fi

    cat "${target_path}" > "${temp_file}"
    printf '\n' >> "${temp_file}"
    cat "${block_file}" >> "${temp_file}"
    mv "${temp_file}" "${target_path}"
    echo "[APPEND] ${target_path}"
}

install_tool() {
    local tool_name="$1"
    local root_dir="$2"
    local legacy_rule_dir="$3"
    local skills_dir="$4"
    local global_path="$5"
    local block_file="$6"
    local skill_name

    if [[ ! -d "${root_dir}" ]]; then
        echo "[SKIP] ${tool_name} 설정 폴더가 없어 건너뜁니다: ${root_dir}"
        return 0
    fi

    remove_legacy_rule_files "${legacy_rule_dir}"
    for skill_name in "${SKILL_NAMES[@]}"; do
        install_skill_directory "${skills_dir}/${skill_name}" "${SCRIPT_DIR}/skills/${skill_name}"
    done
    sync_global_instruction "${global_path}" "${block_file}"
}

SOURCE_VERSION="$(get_source_version)"

BLOCK_FILE="$(mktemp)"
trap 'rm -f "${BLOCK_FILE}"' EXIT

{
    printf '%s\n' "${START_MARKER}"
    cat "${GLOBAL_SOURCE}"
    printf '%s\n' "${END_MARKER}"
} > "${BLOCK_FILE}"

install_tool \
    "Claude Code" \
    "${HOME}/.claude" \
    "${HOME}/.claude/rules" \
    "${HOME}/.claude/skills" \
    "${HOME}/.claude/CLAUDE.md" \
    "${BLOCK_FILE}"

install_tool \
    "Codex" \
    "${HOME}/.codex" \
    "${HOME}/.codex/agent-rules" \
    "${HOME}/.codex/skills" \
    "${HOME}/.codex/AGENTS.md" \
    "${BLOCK_FILE}"

install_tool \
    "Antigravity" \
    "${HOME}/.gemini" \
    "${HOME}/.gemini/agent-rules" \
    "${HOME}/.gemini/config/skills" \
    "${HOME}/.gemini/GEMINI.md" \
    "${BLOCK_FILE}"
