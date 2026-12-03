# 개인 지침

코드나 Markdown 문서 작업을 시작하기 전에 아래 파일이 모두 있는지 확인한다. 하나라도 없으면 작업을 진행하지 않고, 없는 파일의 경로를 사용자에게 알린다.

- `~/.gemini/agent-rules/common-rule.md`
- `~/.gemini/agent-rules/coding-rule.md`
- `~/.gemini/agent-rules/design-rule.md`
- `~/.gemini/agent-rules/doc-rule.md`

파일이 모두 있으면 `common-rule.md`를 읽고 따른다. 이어서 작업에 맞는 파일을 읽고 따른다.

- 프로그래밍 언어 소스코드와 테스트 코드를 설계·작성·수정·리뷰하는 작업: `coding-rule.md`, `design-rule.md`
- 그 밖의 스크립트(셸 등)를 작성·수정·리뷰하는 작업: `coding-rule.md`
- 저장소의 Markdown 문서를 만들거나 고치는 작업: `doc-rule.md`