# Source Index Reference

Used by `repo-context-bootstrap` to create or refresh `.agents/index/`.

## Ownership

- Project `AGENTS.md`, `CLAUDE.md`, or `.agents/index/` owns the active index format; the existing format wins unless the user explicitly requests migration or redesign.
- The index aids navigation only; source, contracts, specs, tests, and build files remain authoritative.
- Do not create a source index for trivial single-file projects unless requested.
- Mention legacy source-index paths only in a project that has them.

## Default Shape

Use this layout only for a new index with no project convention, or when the user explicitly requests it:

```text
.agents/index/
  README.md
  cards/
    <area>.yaml
```

- In the default layout, `README.md` is the index root and owns purpose, reading algorithm, active card format, maintenance rules, and legacy migration notes when needed.
- Cards store navigation data only. Keep longer explanations in canonical project docs and link to them.

## Card Fields

Use fields in this order:

```yaml
id: account-sync
owner: Sync
description: Remote account sync and local state updates.
paths:
  - src/sync/**
workflows:
  - pull remote account changes
  - persist synchronized state
entry:
  - id: boundary
    description: Remote API and local storage contracts.
    read:
      - src/sync/contracts
  - id: runtime
    description: Fetch, reconcile, and persist flow.
    needs:
      - boundary
    read:
      - src/sync/runtime
guardrails:
  - Remote IDs remain stable across local retries.
verify:
  - when: reconciliation behavior changes
    run:
      - focused sync integration tests
links:
  - docs/account-sync.md
```

- `id`: stable kebab-case ID matching the filename stem
- `owner`: project, package, team, or owning role
- `description`: concise routing hint
- `paths`: explicit glob triggers; prefer repeated simple globs over brace syntax
- `workflows`: natural-language triggers not covered by `paths`
- `entry`: ordered read groups with `id`, `description`, optional `needs`, and `read`
- `guardrails`: local ownership boundaries, migration traps, and non-obvious constraints
- `verify`: focused checks, grouped by `when` when broad
- `links`: canonical docs only; do not duplicate linked content
