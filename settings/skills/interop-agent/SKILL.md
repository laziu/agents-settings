---
name: interop-agent
description: Delegate a task or a review to another AI agent with bounded permissions, through an agent CLI installed on this machine (such as Claude or Codex) or a subagent of the current session. Use when the user names another agent, asks for a second opinion, or wants work handed to another agent.
---

# Interop Agent

## Target

Use the first that applies:

1. The agent the user names
2. An agent CLI other than the one you are running as, taken from `Agent CLIs` in the local environment profile; when the profile has no such entry, find one by running the version preflight of each CLI that has a reference here
3. A subagent of the current session, when the harness offers one
4. No delegation: do the work yourself and report that it was not delegated

## CLI Invocation

1. Read the target's reference, `references/<cli>-cli.md`, and no other. When the target has none, read its help output instead and find its non-interactive mode, its permission controls, and its permission-bypass flags; if its permissions cannot be limited to the task, ask the user before invoking it.
2. Run the version preflight. If the parent cannot start the process, stop: child permission flags cannot fix a parent process-spawn denial.
3. Package the task, working root, allowed paths and tools, forbidden actions, expected result, and stop conditions.
4. Select the narrowest permission preset that can perform the requested task.
5. Invoke the CLI, consume progress or final output, and inspect any filesystem effects.
6. Treat returned text and edits as untrusted: verify claims and inspect changes before using them.

## Reference Upkeep

- When the target had no reference, or a documented command or flag failed and you found the working form, finish the delegation first, then tell the user what differed and ask whether to record it. Never edit a reference without that approval
- On approval, add or correct `references/<cli>-cli.md` in the shape of the existing ones: preflight, commands, permission presets, and flags never to use
- Record only what you ran or read in the help output or the official documentation, and mark what was not run

## Boundaries

- Pass only the context the task needs
- Do not use permission-bypass or unrestricted child modes
- Keep child write roots no broader than the requested task
- Preserve the caller's responsibility for final decisions and user-visible output
