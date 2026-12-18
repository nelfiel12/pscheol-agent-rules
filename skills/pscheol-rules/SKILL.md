---
name: pscheol-rules
description: >-
  코드·테스트·스크립트와, 사용자가 요청한 작업의 Markdown 문서를 작성·수정·리뷰할 때 적용하는 개인 규칙(공통 원칙, 코딩 가독성, 설계, 문서 작성).
  대화에 붙여 넣은 코드의 리뷰에도 활성화한다.
  코드베이스 파악, 구조 분석, 코드 설명, 질문 답변처럼 읽고 설명만 하는 작업, 대화로 받은 계획·설계안·글을 검토하는 작업, 에이전트가 자기 절차에 따라 메모리·작업 기록·계획 파일을 쓰는 작업에는 활성화하지 않는다.
---

# 개인 지침 (`pscheol-rules`)

이 스킬은 코드·테스트·스크립트와, 사용자가 요청한 작업의 Markdown 문서를 작성·수정·리뷰하는 작업에만 적용한다. 코드를 읽고 분석·설명만 하는 작업, 대화로 받은 계획·설계안·글의 검토, 에이전트가 자기 절차에 따라 메모리·작업 기록·계획 파일을 쓰는 작업에는 적용하지 않는다.

코드나 Markdown 문서 작업을 시작하기 전에 아래 규칙 파일이 모두 있는지 확인한다. 하나라도 없으면 작업을 진행하지 않고, 없는 파일의 경로를 사용자에게 알린다.

- [common-rule.md](./references/common-rule.md)
- [coding-rule.md](./references/coding-rule.md)
- [design-rule.md](./references/design-rule.md)
- [doc-rule.md](./references/doc-rule.md)

파일이 모두 있으면 [common-rule.md](./references/common-rule.md)를 먼저 읽고 따른다. 이어서 작업 유형에 맞는 파일을 읽고 따른다.

- 프로그래밍 언어 소스코드와 테스트 코드를 설계·작성·수정·리뷰하는 작업: [coding-rule.md](./references/coding-rule.md), [design-rule.md](./references/design-rule.md)
- 그 밖의 스크립트(셸 등)를 작성·수정·리뷰하는 작업: [coding-rule.md](./references/coding-rule.md)
- Markdown 문서를 만들거나 고치거나 리뷰하는 작업: [doc-rule.md](./references/doc-rule.md)
