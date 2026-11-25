# Antigravity CLI Invocation

Surface read from the help output of `agy` 1.5.14. The read-only command was run; the edit command has not been run. Re-check `agy --version` and help after upgrades.

## Preflight

- Run `agy --version`
- `agy` has no working-directory flag: start the process in the repo
- Add `--model` and `--effort` only when the caller requests fixed values; take the model name from `agy models`, since the available models change

## Commands

Read-only session:

```powershell
agy -p $prompt --mode plan --output-format text --print-timeout 10m
```

Print mode cannot prompt for a permission, so it denies the request. In a `--mode plan` run where the agent tried a shell command to find files, the run exited 0 with empty stdout and reported the denied `command` permission on stderr. The run succeeded once the prompt listed every file to read and told the agent not to run shell commands, list directories, or search. Treat empty stdout as a failure and read stderr.

Bounded edits inside the repo:

```powershell
agy -p $prompt --mode accept-edits --sandbox --output-format text --print-timeout 10m
```

## Permissions

- Read-only work: `--mode plan`
- Bounded edits: `--mode accept-edits --sandbox`; it approves edits inside the workspace, not terminal commands
- Extra workspace root: add only the required `--add-dir "<path>"`
- Never use `--dangerously-skip-permissions`

## Options And Results

- Use `--agent <name>` for an installed agent; list them with `agy agents`
- Use `--output-format stream-json` when progress is required, or `json` for a single result object
- Set `--print-timeout` so a stalled turn ends; a review of about 60 files took 6 minutes
