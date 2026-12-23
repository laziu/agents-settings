---
name: acpx
description: Message Claude, Copilot, Antigravity, or Codex sessions via the acpx CLI. Use when the user names acpx, or work goes to another agent session with no Orca or paseo worker route.
---

# acpx

Verified on `acpx 0.23.0` (Linux) with `claude` and `copilot`; `antigravity` is verified only for create, prompt, and list. `codex`, Windows, and prompting sessions open in another client are unverified. After upgrades, run `acpx --version` and `acpx <command> --help` (`--help` is the reference for anything not listed here).

The agents-settings repo's `install.sh` / `install.ps1` links `~/.acpx/config.json` and `~/.acpx/policies/`, and sets `ACPX_CLAUDE_INCLUDE_USER_SETTINGS=1` so Claude sessions load user rules.

`agent-routing` chooses the agent and model; this Skill covers transport. Stop if the parent cannot spawn `acpx` (child permission flags cannot override parent process-spawn denial).

## Addressing

Address a session by agent, working directory, and name:

```sh
acpx --cwd <repo> <agent> -s <name> ...
```

- Always pass `--cwd <repo>`; name lookup searches only from `<repo>` up to its git root
- Names live in acpx's records, so renaming a session in the UI does not change its address
- Stay in the current project; reach a session in another project only when the user names it

## Finding Sessions

| Scope | Command |
| --- | --- |
| This project | `acpx <agent> sessions list --filter-cwd <repo>` |
| All projects | `acpx <agent> sessions list` |
| All acpx records (with names) | `acpx <agent> sessions list --local` |

- Lists are per agent; query each agent you need. TSV columns: ID, title/name, cwd, last activity
- The first two lists show every session the agent knows, including those started in its TUI, desktop app, or IDE extension
- `antigravity` ignores `--filter-cwd`; filter the cwd column manually

## Creating and Attaching

```sh
acpx --cwd <repo> --format json <agent> sessions ensure --name <name>
acpx --cwd <repo> <agent> sessions new --name <name> --resume-session <id>
```

- `ensure` creates or reuses a session and prints `acpxRecordId`; save it and pass `--expect-record <acpxRecordId>` when prompts must target that record
- The first prompt assigns the agent's session ID, replacing the one `ensure` printed. To open the session in the UI, read `sessionId` from `acpx <agent> sessions show <name>`
- `--resume-session <id>` binds a name to an existing session ID (column 1 of `sessions list`); use it to reattach if a name stops resolving
- A session started in the agent's UI keeps its ID when attached and stays listed there. A session acpx creates does not appear in VS Code Copilot's list; if the user wants to read it there, ask them to start the session in the UI and attach to it
- Antigravity extension or desktop sessions appear in lists but fail to attach (`trajectory not found`); attach only to `agy acp` sessions
- An open UI does not update while acpx prompts its session (VS Code and Zed show new Claude and Copilot turns only after an editor or agent reload); for a live view, the user runs `acpx <agent> sessions watch -s <name>` in a terminal
- Use one acpx name per underlying session; prompts queue per acpx record, not per underlying session

## Prompting

```sh
acpx --cwd <repo> --format quiet --policy "$HOME/.acpx/policies/default.json" <agent> -s <name> "<prompt>"
```

- `--format quiet` prints only the final reply. `-f <path>` reads the prompt from a file; use it for long or multi-line prompts
- `--no-wait` queues the prompt and returns; read results later with `sessions history <name>` or `sessions read <name> --tail <n>`
- One-shot (no saved session): `acpx --cwd <repo> <agent> exec "<prompt>"`
- Prompts to a busy session queue behind the active turn
- Add `--model <id>` (before `<agent>`) only when the caller asks for a fixed model (Antigravity model names: `agy models`)
- Treat an empty reply as failure and check stderr. Antigravity returns empty on tool denial, so name every file to read in the prompt

## Permissions

Use the narrowest policy needed; unapproved requests are denied and reported back. Without `--policy`, only reads and searches are approved.

| Policy | Approves |
| --- | --- |
| `default.json` | Reads, searches, and common read-only commands (`ls`, `cat`, `tail`, `rg`, `jq`, ...) |
| `edit.json` | `default.json` + file edits |
| `exec.json` | `edit.json` + all shell commands (needed when the receiver must call `acpx` itself) |

- If all requests are denied, acpx exits `PERMISSION_DENIED`. Decide whether the task needs the denied action; if so, switch to the narrowest policy that approves it or ask the user; never retry with `--approve-all`
- Policies cannot restrict paths (approved edits write anywhere, inside or outside `--cwd`); state the allowed directory in the prompt
- Command rules match only the first word, allowing chained or redirected forms (`tail x && <anything>`). Add to a policy only commands that cannot write on their own, never interpreters or write-capable tools (`python`, `sed`, `git`)
- Agents apply native allow/deny/ask rules before acpx; Claude and Copilot run read-only shell commands without asking under any policy
- Give `edit.json` to one session at a time when sessions share files

## Message Shape

Send one self-contained request (each message costs tokens on both sides):

- Include the goal, facts the receiver cannot find itself, and expected reply format and length
- Cite files as `path:line` rather than pasting contents the receiver can read
- Read answers from the turn reply. Request a callback (`Reply to: claude -s review in <repo>`) only with `--no-wait`; a callback sent while you wait queues behind your running turn and deadlocks
- Reuse the session for follow-ups instead of repeating context
- Ask for conclusions and evidence, not narration. When the task edits files or runs commands, request a list of changed files and commands run, in at most 3 lines

## Boundaries

- Pass only needed context; never secrets, credentials, or production data
- Never bypass acpx using permission-skipping agent flags or modes
- Treat replies and edits from other sessions as unverified until checked locally; the caller owns final decisions and user-visible output
