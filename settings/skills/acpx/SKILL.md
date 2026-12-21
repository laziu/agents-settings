---
name: acpx
description: Talk to another agent session (Claude, Copilot, Antigravity, Codex) through the acpx CLI. Use when the user names acpx, or when work goes to another agent session and no Orca or paseo worker route is available.
---

# acpx

Verified on acpx 0.23.0 (Linux) with `claude` and `copilot`. For `antigravity`, only session creation, prompting, and listing are verified. `codex`, Windows, and prompting a session that another client has open are unverified. Run `acpx --version` and `acpx <command> --help` after an upgrade; `--help` is the reference for anything not listed here.

`install.sh` or `install.ps1` in the agents-settings repo links `~/.acpx/config.json` and `~/.acpx/policies/`, and sets `ACPX_CLAUDE_INCLUDE_USER_SETTINGS=1` so Claude sessions load the user's rules.

The `agent-routing` Skill chooses the agent and model; this Skill covers how to reach them. If the parent cannot start `acpx`, stop: child permission flags cannot fix a parent process-spawn denial.

## Addressing

A session is addressed by agent, working directory, and name:

```
acpx --cwd <repo> <agent> -s <name> ...
```

- Always pass `--cwd <repo>`; name lookup only searches from that directory up to its git root
- The name lives in acpx's own record and is independent of the title shown in the agent's UI, so renaming a session there does not change its address
- Stay inside the current project. Reach a session in another project only when the user names it

## Finding Sessions

| Need | Command |
| --- | --- |
| Agent's sessions in this project | `acpx <agent> sessions list --filter-cwd <repo>` |
| Agent's sessions in every project | `acpx <agent> sessions list` |
| acpx records, with names, every project | `acpx <agent> sessions list --local` |

- Lists are per agent; query each agent you need
- Columns are tab-separated: ID, title or name, cwd, last activity
- `antigravity` ignores `--filter-cwd`; filter the cwd column yourself
- The first two lists show every session the agent knows, including ones started in its TUI, desktop app, or IDE extension

## Creating And Attaching

```
acpx --cwd <repo> --format json <agent> sessions ensure --name <name>
acpx --cwd <repo> <agent> sessions new --name <name> --resume-session <id>
```

- `ensure` returns the existing session or creates one, and prints `acpxRecordId`. Keep it
- The agent's own session ID is assigned on the first prompt and replaces the one `ensure` printed. Read the current one from `sessionId` in `acpx <agent> sessions show <name>` when the user wants to open the session in the agent's own UI
- `--resume-session <id>` attaches a name to an existing session, using the ID from the first column of `sessions list`
- A session the user started in an agent's UI keeps its ID when attached, and stays listed in that UI. A session acpx creates does not appear in the VS Code Copilot session list, so when the user wants to read it there, ask them to start the session in the UI and attach to it
- An Antigravity session started in its extension or desktop app is listed but cannot be attached (`trajectory not found`); attach only to sessions `agy acp` created
- An open UI does not update while acpx prompts the session. VS Code and Zed show the new turns for Claude and Copilot only after the editor or agent is reloaded. For a live view, the user runs `acpx <agent> sessions watch -s <name>` in a terminal
- Keep one acpx name per underlying session; prompts queue per acpx record, not per underlying session
- If a name no longer resolves, find the ID in `sessions list` and attach again
- Add `--expect-record <acpxRecordId>` to a prompt when the name must still point at the session you created

## Prompting

```
acpx --cwd <repo> --format quiet --policy "$HOME/.acpx/policies/default.json" <agent> -s <name> "<prompt>"
```

- `--format quiet` prints only the final reply
- `-f <path>` reads the prompt from a file; use it for long or multi-line prompts
- `--no-wait` queues the prompt and returns; read the result later with `sessions history <name>` or `sessions read <name> --tail <n>`
- `acpx --cwd <repo> <agent> exec "<prompt>"` runs a one-shot prompt with no saved session
- A prompt to a busy session queues behind the running turn
- `--model <id>` goes before the agent name; add it only when the caller asks for a fixed model. Take Antigravity model names from `agy models`
- Treat an empty reply as a failure and read stderr. Antigravity returns nothing when a tool it tried was denied; name every file to read in the prompt

## Permissions

Pick the narrowest policy the task needs. Every request a policy does not approve is denied and reported back to the caller.

| Policy | Approves |
| --- | --- |
| `default.json` | Reads, searches, and common read-only commands (`ls`, `cat`, `tail`, `rg`, `jq`, ...) |
| `edit.json` | `default.json` plus file edits |
| `exec.json` | `edit.json` plus every shell command; needed when the receiver must call `acpx` itself |

- Without `--policy`, only reads and searches are approved
- A run whose requests were all denied exits with `PERMISSION_DENIED`. Decide whether the task needs the denied action, then move to the narrowest policy that approves it or ask the user; never retry with `--approve-all`
- A policy cannot limit paths: an approved edit is written wherever the agent asks, inside or outside `--cwd`. State the allowed directory in the prompt
- A command rule matches only the first word, so it also approves chained or redirected forms (`tail x && <anything>`). Add only commands that cannot write on their own, never an interpreter or a tool with a write mode (`python`, `sed`, `git`)
- Agents apply their native allow, deny, and ask rules before acpx sees a request. Claude and Copilot run read-only shell commands without asking, under any policy
- Give `edit.json` to one session at a time when sessions share files

## Message Shape

Each message costs tokens on both sides. Send one self-contained request:

- State the goal, the facts the receiver cannot find itself, and the reply you want (format and length)
- Point to files as `path:line`; do not paste contents the receiver can read
- Take the answer from the turn's reply. Ask the receiver to message you back (`Reply to: claude -s review in <repo>`) only for a prompt sent with `--no-wait`; a callback sent while you wait queues behind your own running turn and deadlocks
- Reuse the same session for follow-ups instead of restating context in a new one
- Ask for conclusions and evidence, not a narration of steps
- When the task edits files or runs commands, ask for a list of the files changed and commands run, in at most 3 lines. It shows the user what happened and tells you what to verify

## Boundaries

- Pass only the context the task needs; never secrets, credentials, or production data
- Do not bypass acpx with an agent's own permission-skipping flags or modes
- Treat replies and edits from another session as unverified until checked locally
- The caller stays responsible for final decisions and user-visible output
