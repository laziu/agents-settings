# Korean Polish

## Procedure

1. **Draft**: load the `writing` Skill and follow it. Settle the content, structure, and terms yourself and write the complete Korean draft. The polisher fixes sentences only; it must receive nothing left to decide.
2. **Polish**: fill the prompt below with the Korean rules of the `writing` Skill as `{style}` and the draft as `{draft}`. Send it as a single request to the Documenter model that Selection gives, over the route that Dispatch gives, without the persona line: the polisher uses no tools. When the route answers after your turn ends, as an Orca worker does, end the turn and continue from Check when the reply arrives.
3. **Check**: compare the result with the draft. Backticked text, numbers, proper nouns, links, and Markdown structure must be identical, and no statement may be added, dropped, or changed in meaning. Where a sentence fails, restore the draft sentence.
4. **Write**: put the checked text into the file yourself.

When no Documenter model is usable, or the reply is empty, write the draft as it is and report that it was not polished.

## Prompt

```text
아래 <draft>의 한국어 문서 초안을 자연스러운 한국어 문장으로 다듬어라.

규칙:
- 내용, 사실, 순서를 바꾸지 않는다. 정보를 더하거나 빼지 않는다.
- 백틱 안의 텍스트, 숫자, 고유명사, 링크는 글자 그대로 둔다.
- 제목, 목록, 표, 코드 블록 같은 마크다운 구조와 문단 수를 그대로 둔다.
{style}
- 도구, 셸 명령, 파일 탐색, 검색을 쓰지 않는다. 필요한 내용은 모두 이 프롬프트에 있다.
- 다듬은 본문만 출력한다. 설명, 머리말, 코드 펜스를 붙이지 않는다.

<draft>
{draft}
</draft>
```
