# Korean Polish

## Procedure

1. **Draft**: Load and follow the `writing` Skill to write a complete Korean draft. Settle content, structure, and terms yourself: the polisher fixes sentences only and must get nothing left to decide.
2. **Polish**: Fill the prompt below with `writing`'s Korean rules as `{style}` and the draft as `{draft}`. Send it in one request to the Documenter model from Selection, over the route from Dispatch, without the persona line (the polisher uses no tools). On async routes (e.g., Orca worker), end the turn and resume at Check when the reply arrives.
3. **Check**: Compare with the draft. Backticked text, numbers, proper nouns, links, and Markdown structure must be identical, and no statement may be added, dropped, or changed in meaning. Where a sentence fails, restore the draft sentence.
4. **Write**: Put the checked text into the file yourself.

If no Documenter model is usable or the reply is empty, write the draft as is and report that it was not polished.

## Prompt

```text
<draft>의 한국어 문서 초안을 자연스러운 문장으로 다듬어라.

규칙:
- 내용, 사실, 순서를 유지하고 정보를 더하거나 빼지 않는다.
- 백틱 안의 텍스트, 숫자, 고유명사, 링크는 글자 그대로 둔다.
- 마크다운 구조(제목, 목록, 표, 코드 블록 등)와 문단 수를 유지한다.
{style}
- 도구, 셸 명령, 파일 탐색, 검색을 쓰지 않는다. 필요한 내용은 모두 여기 있다.
- 설명, 머리말, 코드 펜스 없이 다듬은 본문만 출력한다.

<draft>
{draft}
</draft>
```
