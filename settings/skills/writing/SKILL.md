---
name: writing
description: Structure and sentence rules for document prose in any language. Use when writing or rewriting paragraphs in a document file (README, design doc, spec, report, proposal); not for chat replies, code comments, commit messages, or edits of a sentence or two.
metadata:
  derived-from: snap-stanford/snap-skills paper-writing (MIT), docwriter.org plain-writing (MIT)
---

# Writing

These rules cover how to order a document and how to write its sentences, in any language. Planning and questions before writing follow the profile rules.

## Structure

- Start each section and paragraph with its claim; support follows. Never open with background, history, or a survey of the field
- Order the argument: the problem before the solution, what a thing is for before how it is built, the question before the data and method
- Present the evidence or the difficulty and let the reader conclude; do not label a point as key, core, or important
- Write body text as paragraphs. Use a list or table only for items the reader scans or compares, such as steps, options, or fields
- Add no section the content does not need: no overview that previews the headings, no closing summary that repeats the body

## Sentences

- One claim per sentence. Split a sentence that joins two claims or has three or more commas
- Each sentence adds a fact; never rephrase the previous one
- Give the number or the name instead of the abstraction
- Use active voice with the actor as the subject
- Cut a clause that tells the reader what they already know
- Use one term per concept; do not vary it for style
- Use established terms. Do not coin a label, abbreviation, or compound for the occasion; define a term the reader may not know
- Headings describe their content; no slogans or catchy titles

## Patterns to Cut

- Emphasis words that carry no fact: significant, crucial, key, novel, robust, comprehensive, and their equivalents in the document's language
- Text about the text: "In this section", "As mentioned above"
- Praise before criticism: "X has made impressive strides, however"
- Paragraph openers such as "Furthermore", "Moreover", "Additionally"
- A colon that announces a claim before making it: "X is powerful: it does Y"
- Em dashes; use a period or a comma
- Analogies and metaphors; describe the thing itself
- "Not just X but Y"; state what the thing is
- Rhetorical questions
- "This", "That", or "These" standing alone as a subject; name the referent

## Korean

These rules add to the ones above when the text is Korean.

- 번역투, 불필요한 피동 표현, 명사를 길게 이어 붙인 표현을 풀어 쓴다.
- 종결 어미는 이미 쓰인 글의 문체를 따른다.

## Examples

Before: Caching is a crucial part of the build pipeline, and it plays a key role in significantly reducing build times by reusing the outputs of previous builds, which are stored on disk.
After: The build cache reuses outputs from earlier builds. A clean build takes 14 minutes. A cached build takes 2.

Before: The key insight is simple: the scheduler does not need global state.
After: Each worker reads only its own queue, so the scheduler takes no shared lock.

Before: The migration is reversible. This means that it can be rolled back if something goes wrong.
After: `migrate down` restores the previous schema in one step.

Before: We introduce a Redis-backed retry queue with exponential backoff. Reliability has received growing attention in recent years. In our system, some webhook deliveries fail.
After: 3% of webhook deliveries fail on the first attempt. The sender drops them. The retry queue resends each one up to five times with exponential backoff.
