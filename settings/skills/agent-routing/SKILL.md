---
name: agent-routing
description: Model traits and dispatch routes. Use before sending work to another agent CLI or named model, picking a model for a persona or review, or when Claude writes or rewrites Korean paragraphs in a document file (not chat replies, code comments, or 1-2 sentence edits).
---

# Agent Routing

Persona roles live in `agents/`.

## Models

Trait basis: `(O)` user-observed, `(R)` public benchmarks and reviews (Dec 2026). `Harness` is the Orca and acpx agent ID (`Agent CLIs` lists Antigravity as `agy`).

| Model | Harness | Effort | Spec detail | Strengths | Caveats |
| --- | --- | --- | --- | --- | --- |
| Claude Fable 5.2 | `claude` | medium | Goal and constraints | Strongest reasoning and verifies unprompted `(O, R)` | Stiff, ornate doc prose `(O)` |
| Claude Opus 5.5 | `claude` | high | Brief, plus sources to read first | Coding near Fable and handles loose instructions `(O, R)` | Starts fast and skips sources unless told to read them `(O, R)`; poor doc prose `(O)` |
| Claude Sonnet 5.5 | `claude` | harness default | Explicit steps | Passes verification with explicit instructions `(O)` | Below Opus; poor doc prose `(O)` |
| Gemini 4 Neon | `antigravity` | high | Goal, constraints, exclusions | Most natural prose and strong info gathering `(O, R)`; precise code review `(R)` | Adds unrequested code/content `(O)`; wrong claims in codebase analysis `(R)` |
| Gemini 4 Hydrogen | `antigravity` | high | Explicit steps | Natural prose and reasoning enough to follow instructions `(O)` | |
| GPT Astra 6.3 | `copilot` | medium | Every requirement stated | Follows instructions closely `(O)` | Weak at anticipating latent problems `(O)` |
| GPT Sol 6.1 | `copilot` | high | Every requirement stated | Useful second opinion `(O)` | No edge over Hydrogen or Sonnet `(O)` |
| MAI Code 2 | `copilot` | harness default | Detailed steps and contracts | Coding near Sonnet at far lower cost `(O, R)` | Comment style unverified `(O, R)` |

## Selection

An explicit user choice of model or agent wins; otherwise take the first usable model in the persona's order.

| Persona | Preference order | Review Only |
| --- | --- | --- |
| Orchestrator | Fable, Neon | |
| Architect | Fable, Neon | Astra, Opus |
| Programmer | Opus, Sonnet, MAI Code 2 | Sol, Neon |
| Documenter | Neon, Hydrogen | |

A model is usable when all hold:

- `$AGENTS_HOME/context/local-environment.md` lists its harness under `Agent CLIs`
- The plans under `## Subscriptions` in that file cover it (if the section is missing, ask the user once and add it)
- The harness lists the model and its quota is not exhausted

If a start fails on quota or availability, use the next model and report the substitution.

Order conditions:

- Orchestrator: Neon only when Fable is unusable; Opus then reviews every Architect plan for work the goal does not need
- Architect review: Astra first, to catch requirements the plan misses; Opus when the Architect is Neon
- Programmer: Opus on Claude Max 5x, Team Premium, or higher; Sonnet below that or when Opus quota is low. Pick MAI Code 2 over Sonnet only for large implementations on Claude Pro + Copilot Pro
- Review Only models review that persona's output and never produce it. Prefer a different vendor than the author; receiver filters wrong findings

Without a persona (e.g., a second opinion), use the first applicable option:

1. User-named agent or session
2. An agent other than the one you run as
3. Subagent in this session, if available and no separate session is needed
4. Do it yourself and report it was not delegated

## Korean Prose

When Claude writes or rewrites Korean paragraphs in a document file (not chat replies, code comments, or 1-2 sentence edits), follow `references/korean-polish.md`: Claude drafts, a Documenter model polishes the sentences, and Claude checks.

## Dispatch

Use the first available route:

1. **Orca worker** (`orchestration` Skill listed and its CLI runs): pass harness as `--agent`, plus `--model` and `--effort`.
2. **paseo worker** (`paseo` on `PATH`). Use acpx for Neon and Hydrogen instead: Antigravity is not a documented paseo provider. Commands are unverified (<https://paseo.sh/docs/cli>): `paseo run "<task>"` starts an agent; `paseo ls`, `paseo logs`, `paseo attach`, `paseo stop` manage it. Check `paseo run --help` for provider/model flags before first use, then replace this entry with the verified commands.
3. **acpx**: load the `acpx` Skill and pass `--model`.

Resolve model IDs from the harness at runtime (they vary by harness and route):

- Claude: aliases `fable`, `opus`, `sonnet`.
- Antigravity: `agy models` lists effort-suffixed IDs (`gemini-4-neon-high`). `agy` and Orca take that form (Orca also accepts the level as `--effort`); acpx takes the unsuffixed ID (`gemini-4-neon`) and cannot set effort.
- Copilot: `/model` lists IDs. For Copilot and Antigravity, acpx prints the accepted IDs when it rejects the `--model` value.

Start every persona spec with this persona line, using the worker's own config directory (`~/.claude` for `claude`, `~/.copilot` for `copilot`, `~/.gemini` for `antigravity`):

```text
Act as the <persona> persona: read <config directory>/agents/<persona>.agent.md first.
```

Direct user launch: `claude --agent <persona>`, `copilot --agent <persona>`, or `agy --agent <persona>`.
