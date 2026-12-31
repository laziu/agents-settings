# AI Agent Harness

Personal context settings for AI coding agents.

## Layout

```text
settings/
  AGENTS.md                 shared global instructions
  CLAUDE.md                 Claude entrypoint importing AGENTS.md
  skills/*/SKILL.md         shared Skills
  agents/shared/*.agent.md  Claude/Copilot/Antigravity persona profiles
  agents/codex/*.toml       Codex custom agents
  references/*.md           optional shared profile references
  antigravity/*.json        Antigravity CLI sandbox and permission policies (common, linux, windows)
  antigravity/scripts/      Antigravity settings merge/uninstall helpers (sync.sh, sync.ps1)
  acpx/config.json          acpx agent registry and defaults (Antigravity ACP runs with --sandbox)
  acpx/policies/*.json      acpx permission policies
  acpx/scripts/             acpx CLI install and environment helpers (setup.sh, setup.ps1)
{install|uninstall}.{ps1|sh}
```

## Link Targets

| Tool | Installed links |
| --- | --- |
| Codex CLI | `$CODEX_HOME/AGENTS.md`, `$CODEX_HOME/references`, `$CODEX_HOME/agents/*`, `$AGENTS_HOME/skills/*` |
| Claude Code | `$CLAUDE_CONFIG_DIR/AGENTS.md`, `$CLAUDE_CONFIG_DIR/CLAUDE.md`, `$CLAUDE_CONFIG_DIR/references`, `$CLAUDE_CONFIG_DIR/skills/*`, `$CLAUDE_CONFIG_DIR/agents/*` |
| GitHub Copilot CLI | `$COPILOT_HOME/copilot-instructions.md`, `$COPILOT_HOME/references`, `$COPILOT_HOME/skills/*`, `$COPILOT_HOME/agents/*` |
| Antigravity | `$GEMINI_CONFIG_DIR/GEMINI.md`, `$GEMINI_CONFIG_DIR/references`, `$GEMINI_CONFIG_DIR/config/skills/*`, `$GEMINI_CONFIG_DIR/config/agents/*` |
| OpenCode | `$XDG_CONFIG_HOME/opencode/AGENTS.md`, `$AGENTS_HOME/skills/*` |
| acpx | `~/.acpx/config.json`, `~/.acpx/policies` |

- Defaults: `~/.codex`, `~/.claude`, `~/.copilot`, `~/.gemini`, `~/.config`, `~/.agents`
- Every target uses `settings/AGENTS.md`; Claude Code imports it via `settings/CLAUDE.md`
- `*`: one link per Skill or agent file so tool-managed entries (e.g., Claude `skills/synced`) coexist. Rerun install after adding or removing entries; it also prunes dangling links
- Install generates `$AGENTS_HOME/context/local-environment.md` for the `local-environment` Skill; reinstall preserves custom lines, and uninstall keeps the file
- The `antigravity` target also runs `settings/antigravity/scripts/sync.{sh,ps1}` (Bash requires `python3`):
  - Merges `common.json` with `linux.json` (POSIX) or `windows.json` (Windows / Git Bash) into `$GEMINI_CONFIG_DIR/antigravity-cli/settings.json`, preserving machine-local keys (`gcp`, `model`, `title`, `trustedWorkspaces`) and union-merging `permissions`
  - Tracks repo-managed keys and rules in `$GEMINI_CONFIG_DIR/antigravity-cli/.agents-settings-managed.json` so reinstall updates repo changes without dropping local rules
  - On uninstall, prompts whether to remove managed settings (`[y/N]`, default keep; non-interactive keeps them), removing only repo-managed entries when confirmed
- The `acpx` target also runs `settings/acpx/scripts/setup.{sh,ps1}`:
  - Offers `npm install -g acpx` when `acpx` is missing and Node.js >= 22.13 with npm is installed (otherwise prints the command)
  - Sets `ACPX_CLAUDE_INCLUDE_USER_SETTINGS=1` unless already set elsewhere, so acpx-started Claude sessions load user settings (Bash appends a marked line to `~/.zshenv`, or the first of `~/.bash_profile`, `~/.bash_login`, `~/.profile`; PowerShell sets a user env var and writes `~/.acpx/.agents-settings-env`)
  - On uninstall, removes only that marked line or marker-tracked env var, keeping the acpx CLI and session data

## Personas

Launch a persona with `claude --agent <persona>`, `copilot --agent <persona>`, or `agy --agent <persona>`. Orchestrator dispatches the other personas as workers; see [`agent-routing`](settings/skills/agent-routing/SKILL.md) for model selection and routes.

## Install

Windows symlinks require Developer Mode or an elevated shell.

### PowerShell

```powershell
.\install.ps1 -DryRun                    # print actions only
.\install.ps1
.\install.ps1 -Force                     # back up non-links and replace foreign links
.\install.ps1 -Targets claude,codex      # codex, claude, copilot, antigravity, opencode, acpx
.\install.ps1 -InstallCodexLegacySkills  # also link Skills into $CODEX_HOME/skills
.\uninstall.ps1 -DryRun
.\uninstall.ps1
```

### Bash

```bash
./install.sh --dry-run
./install.sh
./install.sh --force
./install.sh --targets claude,codex
./install.sh --codex-legacy-skills
./uninstall.sh --dry-run
./uninstall.sh
```

Uninstall removes links pointing to this repository, any installer-managed `acpx` environment entry, and (only when confirmed) managed Antigravity settings.
