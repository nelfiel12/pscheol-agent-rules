# pscheol-agent-rules

Claude Code, Codex, Antigravity에서 공통으로 쓰는 개인 코딩 규칙과 스킬 모음입니다.

## 구성

| 항목 | 설명 |
|---|---|
| [`GLOBAL.md`](GLOBAL.md) | 각 도구의 전역 지침 파일에 들어가는 내용. 규칙 스킬을 읽을 시점과, 사용자가 준 정보를 확인하는 규칙 |
| [`skills/pscheol-rules`](skills/pscheol-rules/SKILL.md) | 코드·스크립트·문서를 작성·수정·리뷰할 때 적용하는 규칙 |
| [`skills/pscheol-ask`](skills/pscheol-ask/SKILL.md) | 결정을 먼저 질문하고 승인받은 뒤 작업하는 `/pscheol-ask` 명령어 |

`pscheol-rules`는 다음 규칙 파일로 이루어집니다.

- [공통 원칙](skills/pscheol-rules/references/common-rule.md): 작업 범위, 프로젝트 지침과의 우선순위, 확인과 보고, 동조·아첨 편향 방지
- [코딩 규칙](skills/pscheol-rules/references/coding-rule.md): 소스코드 가독성
- [설계 규칙](skills/pscheol-rules/references/design-rule.md): 단순한 설계와 심각도에 비례한 오류 처리
- [문서 규칙](skills/pscheol-rules/references/doc-rule.md): Markdown 문서를 반복해서 고치지 않게 쓰는 방법

## 설치

저장소를 받은 뒤 설치 스크립트를 실행합니다.

macOS · Linux:

```bash
./install.sh
```

Windows (PowerShell):

```powershell
powershell -ExecutionPolicy Bypass -File .\install.ps1
```

설치 스크립트는 다음을 합니다.

- 설정 폴더가 있는 도구에만 설치합니다. 없는 도구는 건너뜁니다.
- 스킬 폴더를 복사합니다. 이미 있으면 덮어씁니다.
- 전역 지침 파일에 `GLOBAL.md` 내용을 표시 블록(`<!-- pscheol-rules:start -->` ~ `<!-- pscheol-rules:end -->`)으로 넣습니다. 파일의 다른 내용은 그대로 둡니다.
- 각 스킬 폴더에 설치한 버전을 적은 `VERSION` 파일을 만듭니다.

| 도구 | 스킬 설치 위치 | 전역 지침 파일 |
|---|---|---|
| Claude Code | `~/.claude/skills/` | `~/.claude/CLAUDE.md` |
| Codex | `~/.codex/skills/` | `~/.codex/AGENTS.md` |
| Antigravity | `~/.gemini/config/skills/` | `~/.gemini/GEMINI.md` |

규칙을 고친 뒤에는 최신 버전을 받고 설치 스크립트를 다시 실행하면 됩니다.

## 제거

macOS · Linux:

```bash
./uninstall.sh
```

Windows (PowerShell):

```powershell
powershell -ExecutionPolicy Bypass -File .\uninstall.ps1
```

설치한 스킬 폴더와 전역 지침 파일의 표시 블록만 지웁니다. 전역 지침 파일의 다른 내용은 남깁니다.

## 클라우드 세션에서 쓰기

Claude Code 클라우드 세션은 매번 새 컨테이너에서 시작하므로, 환경 설정의 Setup script에 아래 내용을 넣어 둡니다.
세션 화면 위쪽의 환경 메뉴에서 Edit을 누르면 Setup script 칸이 있습니다.

```bash
RULES_DIR="$(mktemp -d)"
if git clone -q --depth 1 https://github.com/nelfiel12/pscheol-agent-rules "$RULES_DIR"; then
    bash "$RULES_DIR/install.sh"
fi
```

- 그 환경으로 새 세션을 만들 때마다 최신 규칙이 설치됩니다.
- Setup script는 환경마다 따로 저장되므로, 쓰는 환경마다 넣어야 합니다.
- 내려받기에 실패해도 세션은 정상적으로 시작되고, 규칙만 설치되지 않습니다.

## 사용법

### pscheol-rules

따로 실행하지 않습니다. 코드·테스트·스크립트와, 요청한 작업의 Markdown 문서를 작성·수정·리뷰할 때 에이전트가 읽고 따릅니다. 대화에 붙여 넣은 코드를 리뷰할 때도 적용합니다.
코드 설명이나 질문 답변처럼 읽고 설명만 하는 작업, 대화로 받은 계획·설계안·글의 검토, 에이전트가 자기 절차로 남기는 메모리·작업 기록·계획 파일에는 적용하지 않습니다.

### /pscheol-ask

모델이 스스로 실행하지 않고 명령어로만 실행되게 설정되어 있습니다. 명령어 뒤에 작업 요청을 적습니다.

```text
/pscheol-ask 목록 아이템에 삭제 메뉴 추가
```

에이전트는 바로 구현하지 않고 다음 순서로 진행합니다.

1. 관련 코드를 읽고 파악한 내용을 보여줍니다. 요청에 적힌 정보가 프로젝트 내용과 다르면 그것부터 묻습니다.
2. `pscheol-rules` 기준으로 구현 방향을 비교하고, 정해야 할 결정을 선택지와 권장안으로 질문합니다.
3. 결정 내용을 요약해 보여주고, 승인을 받은 뒤 작업합니다. 작업 중 예상과 다른 상황이 생기면 멈추고 다시 묻습니다.
4. 완료 기준을 실제로 확인했는지 구분해 보고합니다.

질문에는 `1①, 2②`처럼 번호로 답하거나, "전부 권장", "나머지 알아서"로 답할 수 있습니다.

큰 작업은 단계로 나눠 진행합니다. 결정과 진행 상황은 프로젝트 최상위의 `.pscheol-ask-plan.md`에 적어 둡니다.
작업이 끝나면 이 파일을 `.pscheol-ask-done/`으로 옮겨 보관합니다. 두 가지 모두 커밋하지 않습니다.

## 설치된 버전 확인

여러 PC에서 쓸 때 PC마다 설치된 버전이 다를 수 있습니다. 아래 파일로 확인합니다.

```bash
cat ~/.claude/skills/pscheol-rules/VERSION
```

설치에 쓴 저장소의 마지막 커밋과 날짜가 적혀 있습니다. git 정보 없이 설치했다면 `unknown`으로 적힙니다.

## 규칙을 다른 프로젝트에서 쓸 때

- 규칙 파일을 다른 프로젝트에 복사해 쓸 때는 내용을 바꾸지 않습니다.
- 프로젝트마다 다른 내용은 그 프로젝트의 지침 파일(`CLAUDE.md`, `AGENTS.md` 등)에 씁니다.
- 프로젝트 지침과 규칙이 충돌하면 프로젝트 쪽을 따릅니다.

## 라이선스

[MIT](LICENSE)
