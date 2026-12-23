---
name: writing
description: Use when writing or rewriting paragraphs in a document file (README, design doc, spec, report, proposal) in any language. Not for chat replies, code comments, commit messages, or 1-2 sentence edits.
metadata:
  derived-from: snap-stanford/snap-skills paper-writing (MIT), docwriter.org plain-writing (MIT)
---

# Writing

Planning and questions before writing follow the profile rules.

## Structure

- Open each section and paragraph with its claim, then support it. Never start with background, history, or a survey of the field.
- Put the problem before the solution, the purpose before the implementation, and the question before the data and method.
- Present the evidence or the difficulty and let the reader conclude. Never call a point "key", "core", or "important".
- Write body text as paragraphs. Use lists or tables only for items readers scan or compare (e.g., steps, options, fields).
- Add only sections the content needs: no overview that previews the headings and no closing summary that repeats the body.

## Sentences

- Put one claim per sentence. Split any sentence that joins two claims or has three or more commas.
- Add a new fact in each sentence. Never rephrase the previous sentence.
- Give the number or name instead of an abstraction.
- Use active voice with the actor as subject.
- Cut clauses that state what the reader already knows.
- Use one established term per concept. Do not coin labels, abbreviations, or compounds for the occasion. Define terms the reader may not know.
- Write descriptive headings, not slogans or catchy titles.

## Patterns to Cut

- Empty emphasis words: significant, crucial, key, novel, robust, comprehensive, and equivalents in the document's language
- Meta-commentary: "In this section", "As mentioned above"
- Praise before criticism: "X has made impressive strides, however"
- Paragraph openers such as "Furthermore", "Moreover", "Additionally"
- Colons that announce a claim: "X is powerful: it does Y"
- Em dashes (use a period or comma)
- Analogies and metaphors (describe the thing itself)
- "Not just X but Y" (state what the thing is)
- Rhetorical questions
- Standalone "This", "That", or "These" as subject (name the referent)

## Korean

- 번역투와 불필요한 피동을 고치고, 명사를 길게 이어 붙인 표현은 풀어 쓴다.
- 종결 어미는 기존 글의 문체를 따른다.

## Examples

Before: Caching is a crucial part of the build pipeline, playing a key role in significantly reducing build times by reusing previous outputs stored on disk.
After: The build cache reuses outputs from earlier builds. Clean builds take 14 minutes. Cached builds take 2.

Before: The key insight is simple: the scheduler does not need global state.
After: Because each worker reads only its own queue, the scheduler takes no shared lock.

Before: The migration is reversible. This means that it can be rolled back if something goes wrong.
After: `migrate down` restores the previous schema in one step.

Before: We introduce a Redis retry queue. Reliability has received growing attention in recent years. Some webhook deliveries fail.
After: 3% of webhook deliveries fail on the first attempt. The sender drops them. The Redis retry queue resends each up to five times.
