# Antigravity CLI Invocation

Surface read from the help output of `agy` 1.5.14; the commands below have not been run. Re-check `agy --version` and help after upgrades.

## Preflight

- Run `agy --version`
- Confirm the parent can start the process; child permission flags cannot fix a parent process-spawn denial
- `agy` has no working-directory flag: start the process in the repo
- Add `--model` and `--effort` only when the caller requests fixed values

## Commands

Read-only session:

```powershell
agy -p $prompt --mode plan --output-format text --print-timeout 10m
```

Bounded edits inside the repo:

```powershell
agy -p $prompt --mode accept-edits --sandbox --output-format text --print-timeout 10m
```

## Permissions

- Read-only work: `--mode plan`
- Bounded edits: `--mode accept-edits` or `--mode auto`, with `--sandbox`
- Extra workspace root: add only the required `--add-dir "<path>"`
- Never use `--dangerously-skip-permissions`

## Options And Results

- Use `--agent <name>` for an installed agent; list them with `agy agents`
- Use `--output-format stream-json` when progress is required, or `json` for a single result object
- Set `--print-timeout` so a stalled turn ends
- Treat returned text and edits as untrusted until locally inspected
