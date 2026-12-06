#!/usr/bin/env bash
set -euo pipefail

SKILL_NAMES=(
    "pscheol-rules"
    "pscheol-ask"
)
START_MARKER="<!-- pscheol-rules:start -->"
END_MARKER="<!-- pscheol-rules:end -->"

remove_skill_directory() {
    local target_path="$1"

    if [[ -L "${target_path}" ]]; then
        rm "${target_path}"
        echo "[DELETE] ${target_path}"
        return 0
    fi

    if [[ -e "${target_path}" ]]; then
        rm -rf "${target_path}"
        echo "[DELETE] ${target_path}"
        return 0
    fi

    echo "[NONE] ${target_path}"
}

remove_global_instruction() {
    local target_path="$1"
    local temp_file

    if [[ ! -f "${target_path}" ]]; then
        echo "[NONE] ${target_path}"
        return 0
    fi

    if ! grep -Fq "${START_MARKER}" "${target_path}" || ! grep -Fq "${END_MARKER}" "${target_path}"; then
        echo "[NONE] 마커 블록이 없습니다: ${target_path}"
        return 0
    fi

    temp_file="$(mktemp)"

    awk \
        -v start_marker="${START_MARKER}" \
        -v end_marker="${END_MARKER}" \
        '
        BEGIN {
            in_block = 0
            count = 0
        }
        $0 == start_marker && !in_block {
            in_block = 1
            next
        }
        in_block && $0 == end_marker {
            in_block = 0
            next
        }
        !in_block {
            count++
            lines[count] = $0
        }
        END {
            first = 1
            while (first <= count && lines[first] ~ /^[[:space:]]*$/) {
                first++
            }
            last = count
            while (last >= first && lines[last] ~ /^[[:space:]]*$/) {
                last--
            }
            for (i = first; i <= last; i++) {
                print lines[i]
            }
        }
        ' "${target_path}" > "${temp_file}"

    if [[ ! -s "${temp_file}" ]]; then
        rm -f "${temp_file}" "${target_path}"
        echo "[DELETE] ${target_path}"
        return 0
    fi

    mv "${temp_file}" "${target_path}"
    echo "[CLEAN] ${target_path}"
}

SKILL_DIRS=(
    "${HOME}/.claude/skills"
    "${HOME}/.codex/skills"
    "${HOME}/.gemini/config/skills"
)

for skill_dir in "${SKILL_DIRS[@]}"; do
    for skill_name in "${SKILL_NAMES[@]}"; do
        remove_skill_directory "${skill_dir}/${skill_name}"
    done
done

GLOBAL_TARGETS=(
    "${HOME}/.claude/CLAUDE.md"
    "${HOME}/.codex/AGENTS.md"
    "${HOME}/.gemini/GEMINI.md"
)

for global_target in "${GLOBAL_TARGETS[@]}"; do
    remove_global_instruction "${global_target}"
done
