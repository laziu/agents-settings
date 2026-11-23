# Copilot CLI Invocation

Surface read from the help output of GitHub Copilot CLI 1.0.114; the commands below have not been run. Re-check `copilot --version` and help after upgrades.

## Preflight

- Run `copilot --version`
- Confirm the parent can start the process; child permission flags cannot fix a parent process-spawn denial
- Add `--model` and `--reasoning-effort` only when the caller requests fixed values

## Commands

Read-only session, final response only:

```powershell
copilot -p $prompt -s -C "<repo>" --no-ask-user
```

Bounded edits inside the repo:

```powershell
copilot -p $prompt -s -C "<repo>" --no-ask-user --allow-tool write
```

## Permissions

- Non-interactive mode denies every tool request that no allow rule approves; grant tools one rule at a time with `--allow-tool` (for example `write` or `shell(npm:*)`)
- Deny rules win over every allow: add `--deny-tool` for actions the task must not take
- Extra readable root: add only the required `--add-dir "<path>"`
- Never use `--allow-all`, `--yolo`, `--allow-all-tools`, `--allow-all-paths`, or `--autopilot`

## Options And Results

- Use `--agent <name>` for an installed custom agent
- Use `--output-format json` (one JSON object per line) when progress is required
- Name environment variables the child must not see with `--secret-env-vars`
- Do not use `--share` or `--share-gist`; they write the session to a file or a GitHub gist
- Treat returned text and edits as untrusted until locally inspected
