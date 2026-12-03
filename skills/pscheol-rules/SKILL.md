---
name: pscheol-rules
description: >-
  코드·스크립트·Markdown 문서를 설계·작성·수정·리뷰할 때 적용하는 개인 규칙(공통 원칙, 코딩 가독성, 설계, 문서 작성).
  코드·테스트·스크립트·Markdown 문서 작업을 시작하거나 리뷰할 때 반드시 활성화해 작업 유형에 맞는 규칙을 확인한다.
---

# 개인 지침 (`pscheol-rules`)

코드나 Markdown 문서 작업을 시작하기 전에 아래 규칙 파일이 모두 있는지 확인한다. 하나라도 없으면 작업을 진행하지 않고, 없는 파일의 경로를 사용자에게 알린다.

- [common-rule.md](./references/common-rule.md)
- [coding-rule.md](./references/coding-rule.md)
- [design-rule.md](./references/design-rule.md)
- [doc-rule.md](./references/doc-rule.md)

파일이 모두 있으면 [common-rule.md](./references/common-rule.md)를 먼저 읽고 따른다. 이어서 작업 유형에 맞는 파일을 읽고 따른다.

- 프로그래밍 언어 소스코드와 테스트 코드를 설계·작성·수정·리뷰하는 작업: [coding-rule.md](./references/coding-rule.md), [design-rule.md](./references/design-rule.md)
- 그 밖의 스크립트(셸 등)를 작성·수정·리뷰하는 작업: [coding-rule.md](./references/coding-rule.md)
- 저장소의 Markdown 문서를 만들거나 고치는 작업: [doc-rule.md](./references/doc-rule.md)
