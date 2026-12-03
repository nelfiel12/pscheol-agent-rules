#!/usr/bin/env bash
set -euo pipefail

SKILL_NAME="pscheol-rules"
START_MARKER="<!-- pscheol-rules:start -->"
END_MARKER="<!-- pscheol-rules:end -->"

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKILL_SOURCE="${SCRIPT_DIR}/skills/${SKILL_NAME}"
GLOBAL_SOURCE="${SCRIPT_DIR}/GLOBAL.md"

if [[ ! -d "${SKILL_SOURCE}" ]]; then
    echo "스킬 원본 폴더를 찾을 수 없습니다: ${SKILL_SOURCE}" >&2
    exit 1
fi

if [[ ! -f "${GLOBAL_SOURCE}" ]]; then
    echo "전역 지침 원본 파일을 찾을 수 없습니다: ${GLOBAL_SOURCE}" >&2
    exit 1
fi

install_skill_link() {
    local target_path="$1"
    local source_path="$2"
    local parent_dir

    parent_dir="$(dirname "${target_path}")"
    mkdir -p "${parent_dir}"

    if [[ -L "${target_path}" ]]; then
        rm "${target_path}"
    elif [[ -e "${target_path}" ]]; then
        echo "[SKIP] 링크가 아닌 기존 항목이 있어 건너뜁니다: ${target_path}" >&2
        return 0
    fi

    ln -s "${source_path}" "${target_path}"
    echo "[LINK] ${target_path} -> ${source_path}"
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

BLOCK_FILE="$(mktemp)"
trap 'rm -f "${BLOCK_FILE}"' EXIT

{
    printf '%s\n' "${START_MARKER}"
    cat "${GLOBAL_SOURCE}"
    printf '%s\n' "${END_MARKER}"
} > "${BLOCK_FILE}"

SKILL_TARGETS=(
    "${HOME}/.agents/skills/${SKILL_NAME}"
    "${HOME}/.claude/skills/${SKILL_NAME}"
)

for skill_target in "${SKILL_TARGETS[@]}"; do
    install_skill_link "${skill_target}" "${SKILL_SOURCE}"
done

GLOBAL_TARGETS=(
    "${HOME}/.claude/CLAUDE.md"
    "${HOME}/.codex/AGENTS.md"
    "${HOME}/.gemini/GEMINI.md"
)

for global_target in "${GLOBAL_TARGETS[@]}"; do
    sync_global_instruction "${global_target}" "${BLOCK_FILE}"
done
