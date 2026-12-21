---
name: agent-routing
description: Strengths and weaknesses of each agent model, and which model and route take a piece of work. Use before sending work to another agent CLI or a named model, when choosing the model for a persona or a review, and when a Claude model writes or rewrites Korean paragraphs in a document file; not for Korean in chat replies, code comments, or edits of a sentence or two.
---

# Agent Routing

Which model takes a piece of work, and how to start it. The persona files in `agents/` hold the roles.

## Traits

"Observed" is the user's experience. "Reported" comes from public benchmarks and reviews as of December 2026.

| Model | Trait | Basis |
| --- | --- | --- |
| Fable | Strongest reasoning; verifies without being told | Observed, reported |
| Fable | Stiff, ornate document prose | Observed |
| Opus | Coding close to Fable; acts on loosely stated instructions | Observed, reported |
| Opus | Starts quickly and skips sources unless told to read them | Observed, reported |
| Opus, Sonnet | Poor document prose | Observed |
| Sonnet | Below Opus; passes verification when instructions are explicit | Observed |
| Neon | Most natural prose; strong at gathering information | Observed, reported |
| Neon | Adds implementation and content beyond the request | Observed |
| Neon | Wrong claims in codebase analysis; precise in code review | Reported |
| Hydrogen | Natural prose; reasoning enough to follow instructions | Observed |
| Astra | Follows instructions closely; weak at anticipating latent problems | Observed |
| Sol | No edge over Hydrogen or Sonnet; useful as a second view | Observed |
| MAI Code 2 | Coding near Sonnet at a far lower price; comment style unverified | Observed, reported |

## Selection

An explicit choice of model or agent by the user wins. Otherwise take the first usable model in the persona's order.

| Persona | Preference order | Review Only |
| --- | --- | --- |
| Orchestrator | Fable, Neon | |
| Architect | Fable, Neon | Astra, Opus |
| Programmer | Opus, Sonnet, MAI Code 2 | Sol, Neon |
| Documenter | Neon, Hydrogen | |

A model is usable when all of these hold:

- Its harness is listed under `Agent CLIs` in `$AGENTS_HOME/context/local-environment.md`
- The plans under `## Subscriptions` in that file cover it. When the section is missing, ask the user once and add it
- The harness's model list includes it, and its quota is not exhausted

When a start fails on quota or availability, take the next model and report the substitution.

Conditions on the order:

- Orchestrator: Neon only when Fable is not usable. Then have Opus review each Architect plan for work the goal does not need
- Architect review: Astra first, for requirements the plan misses. Opus when the Architect is Neon
- Programmer: Opus when the Claude plan is Max 5x, Team Premium, or higher, and Sonnet when it is lower or Opus quota is short. MAI Code 2 replaces Sonnet only when the plans are Claude Pro with Copilot Pro and the amount of implementation is large
- Review Only models review that persona's output and never produce it. Prefer a reviewer from a different vendor than the author; the receiver filters wrong findings

Work that names no persona, such as a second opinion, goes to the first that applies:

1. The agent or session the user names
2. An agent other than the one you are running as
3. A subagent of the current session, when the harness offers one and the work needs no separate session
4. No delegation: do the work yourself and report that it was not delegated

## Korean Prose

When a Claude model writes or rewrites Korean paragraphs in a document file, it follows `references/korean-polish.md`: the Claude model drafts, a Documenter model polishes the sentences, and the Claude model checks the result. Chat replies, code comments, and edits of a sentence or two skip it.

## Models

| Model | Harness | Effort | Spec detail |
| --- | --- | --- | --- |
| Claude Fable 5.2 | `claude` | medium | Goal and constraints |
| Claude Opus 5.5 | `claude` | high | Brief, plus the sources to read first |
| Claude Sonnet 5.5 | `claude` | harness default | Explicit steps |
| Gemini 4 Neon | `antigravity` | high | Goal, constraints, and what is out of scope |
| Gemini 4 Hydrogen | `antigravity` | high | Explicit steps |
| GPT Astra 6.3 | `copilot` | medium | Every requirement stated |
| GPT Sol 6.1 | `copilot` | high | Every requirement stated |
| MAI Code 2 | `copilot` | harness default | Detailed steps and contracts |

The harness column is the agent id that Orca and acpx take. The Antigravity CLI is `agy`, which is the name `Agent CLIs` lists.

Resolve model IDs from the harness at run time; they differ by harness and by route:

- Claude takes the aliases `fable`, `opus`, and `sonnet`
- `agy models` lists Antigravity IDs with an effort suffix (`gemini-4-neon-high`). `agy` and Orca take that form, and Orca also takes the same level as `--effort`; acpx takes the ID without the suffix (`gemini-4-neon`) and cannot set effort
- Copilot lists its IDs under `/model`. For Copilot and Antigravity, acpx prints the accepted IDs when `--model` names one that is not accepted

## Dispatch

Use the first route that is available:

1. **Orca worker**, when the `orchestration` Skill is listed and its CLI runs: pass the harness as `--agent`, with `--model` and `--effort`
2. **paseo worker**, when `paseo` is on `PATH`. Unverified, from <https://paseo.sh/docs/cli>: `paseo run "<task>"` starts an agent, and `paseo ls`, `paseo logs`, `paseo attach`, and `paseo stop` manage it. Read `paseo run --help` for provider and model selection before the first use, then replace this entry with the verified commands. Its documented providers do not include Antigravity; send Neon and Hydrogen through acpx there
3. **acpx**: load the `acpx` Skill and pass `--model`

Start every persona spec with the persona line, using the worker's own config directory (`~/.claude` for `claude`, `~/.copilot` for `copilot`, `~/.gemini` for `antigravity`):

```text
Act as the <persona> persona: read <config directory>/agents/<persona>.agent.md first.
```

The user starts a persona directly with `claude --agent <persona>`, `copilot --agent <persona>`, or `agy --agent <persona>`.
