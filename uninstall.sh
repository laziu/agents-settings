#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
TARGETS_CSV="codex,claude,copilot,antigravity,opencode,acpx"
DRY_RUN=0
INCLUDE_CODEX_LEGACY_SKILLS=0

usage() {
  cat <<'USAGE'
Usage: ./uninstall.sh [options]

Options:
  --targets LIST                    Comma-separated targets: codex,claude,copilot,antigravity,opencode,acpx,all
  --dry-run                         Print actions without changing files
  --codex-legacy-skills             Also remove links from $CODEX_HOME/skills
  --include-codex-legacy-skills     Alias for --codex-legacy-skills
  -h, --help                        Show this help
USAGE
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    --targets|--target)
      shift
      TARGETS_CSV="${1:?Missing value for --targets}"
      ;;
    --all)
      TARGETS_CSV="all"
      ;;
    --dry-run)
      DRY_RUN=1
      ;;
    --codex-legacy-skills|--include-codex-legacy-skills)
      INCLUDE_CODEX_LEGACY_SKILLS=1
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Unknown argument: $1" >&2
      usage >&2
      exit 1
      ;;
  esac
  shift
done

normalize_target() {
  printf '%s' "$1" | tr '[:upper:]' '[:lower:]' | tr -d '[:space:]'
}

IFS=',' read -r -a REQUESTED_RAW <<< "$TARGETS_CSV"
REQUESTED=()
for target in "${REQUESTED_RAW[@]}"; do
  target="$(normalize_target "$target")"
  [ -n "$target" ] || continue
  case "$target" in
    all|codex|claude|copilot|antigravity|opencode|acpx)
      REQUESTED+=("$target")
      ;;
    *)
      echo "Unknown target: $target. Valid targets: codex, claude, copilot, antigravity, opencode, acpx, all" >&2
      exit 1
      ;;
  esac
done

if [ "${#REQUESTED[@]}" -eq 0 ]; then
  echo "No targets selected" >&2
  exit 1
fi

has_target() {
  local needle="$1"
  local target
  for target in "${REQUESTED[@]}"; do
    if [ "$target" = "all" ] || [ "$target" = "$needle" ]; then
      return 0
    fi
  done
  return 1
}

abs_path() {
  local path="$1"
  local dir
  local base

  if [ -d "$path" ]; then
    (cd "$path" && pwd -P)
    return
  fi

  dir="$(dirname "$path")"
  base="$(basename "$path")"
  if [ -d "$dir" ]; then
    (cd "$dir" && printf '%s/%s\n' "$(pwd -P)" "$base")
    return
  fi

  case "$path" in
    /*|[A-Za-z]:*)
      printf '%s\n' "$path"
      ;;
    *)
      printf '%s/%s\n' "$PWD" "$path"
      ;;
  esac
}

resolve_link_target() {
  local link_path="$1"
  local target="$2"

  case "$target" in
    /*|[A-Za-z]:*)
      abs_path "$target"
      ;;
    *)
      abs_path "$(dirname "$link_path")/$target"
      ;;
  esac
}

remove_link_if_owned() {
  local source="$1"
  local destination="$2"
  local source_abs
  local current
  local current_abs

  if [ ! -e "$destination" ] && [ ! -L "$destination" ]; then
    printf 'MISS    %s\n' "$destination"
    return
  fi

  if [ ! -L "$destination" ]; then
    printf 'SKIP    %s is not a link\n' "$destination"
    return
  fi

  source_abs="$(abs_path "$source")"
  current="$(readlink "$destination")"
  current_abs="$(resolve_link_target "$destination" "$current")"

  if [ "$current_abs" != "$source_abs" ]; then
    printf 'SKIP    %s points elsewhere: %s\n' "$destination" "$current_abs"
    return
  fi

  printf 'REMOVE  %s\n' "$destination"
  if [ "$DRY_RUN" -ne 1 ]; then
    rm "$destination"
  fi
}

is_link_owned() {
  local source="$1"
  local destination="$2"
  local source_abs
  local current
  local current_abs

  [ -L "$destination" ] || return 1

  source_abs="$(abs_path "$source")"
  current="$(readlink "$destination")"
  current_abs="$(resolve_link_target "$destination" "$current")"
  [ "$current_abs" = "$source_abs" ]
}

child_link_specs() {
  local source_dir="$1"
  local kind="$2"
  local pattern="${3:-*}"
  local source

  [ -d "$source_dir" ] || return 0

  if [ "$kind" = "file" ]; then
    for source in "$source_dir"/$pattern; do
      [ -f "$source" ] || continue
      printf '%s\t%s\n' "$(basename "$source")" "$source"
    done
    return
  fi

  for source in "$source_dir"/*; do
    [ -d "$source" ] || continue
    printf '%s\t%s\n' "$(basename "$source")" "$source"
  done
}

remove_directory_links() {
  local source_dir="$1"
  local destination_dir="$2"
  local legacy_specs="${3-}"
  local destination_name
  local source_path

  if [ ! -e "$destination_dir" ] && [ ! -L "$destination_dir" ]; then
    printf 'MISS    %s\n' "$destination_dir"
    return
  fi

  if [ -L "$destination_dir" ]; then
    remove_link_if_owned "$source_dir" "$destination_dir"
    return
  fi

  if [ ! -d "$destination_dir" ]; then
    printf 'SKIP    %s is not a link\n' "$destination_dir"
    return
  fi

  while IFS=$'\t' read -r destination_name source_path; do
    [ -n "$destination_name" ] || continue
    remove_link_if_owned "$source_path" "$destination_dir/$destination_name"
  done <<< "$legacy_specs"
}

# Removes only the exact line install.sh appended; any other setting of the variable stays.
remove_acpx_env() {
  local file="$1"
  local remaining

  if [ ! -f "$file" ] || ! grep -qxF "$ACPX_ENV_LINE" "$file"; then
    return
  fi

  printf 'ENV     %s -= %s\n' "$file" "$ACPX_ENV_LINE"
  if [ "$DRY_RUN" -eq 1 ]; then
    return
  fi

  remaining="$(mktemp)"
  grep -vxF "$ACPX_ENV_LINE" "$file" > "$remaining" || true
  # Write through the existing file to keep its mode and any symlink.
  cat "$remaining" > "$file"
  rm "$remaining"
}

PROFILE_HOME="${HOME:?HOME is required}"
CODEX_HOME="${CODEX_HOME:-$PROFILE_HOME/.codex}"
CLAUDE_CONFIG_DIR="${CLAUDE_CONFIG_DIR:-$PROFILE_HOME/.claude}"
COPILOT_HOME="${COPILOT_HOME:-$PROFILE_HOME/.copilot}"
GEMINI_CONFIG_DIR="${GEMINI_CONFIG_DIR:-$PROFILE_HOME/.gemini}"
OPENCODE_CONFIG_HOME="${XDG_CONFIG_HOME:-$PROFILE_HOME/.config}/opencode"
AGENTS_HOME="${AGENTS_HOME:-$PROFILE_HOME/.agents}"
ACPX_HOME="$PROFILE_HOME/.acpx"

ACPX_ENV_NAME="ACPX_CLAUDE_INCLUDE_USER_SETTINGS"
ACPX_ENV_LINE="export $ACPX_ENV_NAME=1 # agents-settings:acpx"
# Every file install.sh may have chosen; the shell setup can change between install and uninstall.
ACPX_ENV_FILES=(
  "$PROFILE_HOME/.zshenv"
  "$PROFILE_HOME/.bash_profile"
  "$PROFILE_HOME/.bash_login"
  "$PROFILE_HOME/.profile"
)
if [ -n "${ZDOTDIR:-}" ] && [ "$ZDOTDIR" != "$PROFILE_HOME" ]; then
  ACPX_ENV_FILES+=("$ZDOTDIR/.zshenv")
fi

ACPX_SOURCE="$ROOT/settings/acpx"
POLICY_SOURCE="$ROOT/settings/AGENTS.md"
CLAUDE_POLICY_SOURCE="$ROOT/settings/CLAUDE.md"
SKILLS_SOURCE="$ROOT/settings/skills"
REFERENCES_SOURCE="$ROOT/settings/references"
SHARED_AGENTS_SOURCE="$ROOT/settings/agents/shared"
CODEX_AGENTS_SOURCE="$ROOT/settings/agents/codex"

LEGACY_SKILL_LINKS="$(child_link_specs "$SKILLS_SOURCE" directory)"
LEGACY_CODEX_AGENT_LINKS="$(child_link_specs "$CODEX_AGENTS_SOURCE" file "*.toml")"
LEGACY_SHARED_AGENT_LINKS="$(child_link_specs "$SHARED_AGENTS_SOURCE" file "*.agent.md")"

if has_target codex; then
  remove_link_if_owned "$POLICY_SOURCE" "$CODEX_HOME/AGENTS.md"
  remove_directory_links "$REFERENCES_SOURCE" "$CODEX_HOME/references"
  remove_directory_links "$CODEX_AGENTS_SOURCE" "$CODEX_HOME/agents" "$LEGACY_CODEX_AGENT_LINKS"

  if [ "$INCLUDE_CODEX_LEGACY_SKILLS" -eq 1 ]; then
    remove_directory_links "$SKILLS_SOURCE" "$CODEX_HOME/skills" "$LEGACY_SKILL_LINKS"
  fi
fi

if has_target claude; then
  remove_link_if_owned "$POLICY_SOURCE" "$CLAUDE_CONFIG_DIR/AGENTS.md"
  remove_link_if_owned "$CLAUDE_POLICY_SOURCE" "$CLAUDE_CONFIG_DIR/CLAUDE.md"
  remove_link_if_owned "$POLICY_SOURCE" "$CLAUDE_CONFIG_DIR/CLAUDE.md"
  remove_directory_links "$REFERENCES_SOURCE" "$CLAUDE_CONFIG_DIR/references"
  remove_directory_links "$SKILLS_SOURCE" "$CLAUDE_CONFIG_DIR/skills" "$LEGACY_SKILL_LINKS"
  remove_directory_links "$SHARED_AGENTS_SOURCE" "$CLAUDE_CONFIG_DIR/agents" "$LEGACY_SHARED_AGENT_LINKS"
fi

if has_target copilot; then
  remove_link_if_owned "$POLICY_SOURCE" "$COPILOT_HOME/copilot-instructions.md"
  remove_directory_links "$REFERENCES_SOURCE" "$COPILOT_HOME/references"
  remove_directory_links "$SKILLS_SOURCE" "$COPILOT_HOME/skills" "$LEGACY_SKILL_LINKS"
  remove_directory_links "$SHARED_AGENTS_SOURCE" "$COPILOT_HOME/agents" "$LEGACY_SHARED_AGENT_LINKS"
fi

if has_target antigravity; then
  remove_link_if_owned "$POLICY_SOURCE" "$GEMINI_CONFIG_DIR/GEMINI.md"
  remove_directory_links "$REFERENCES_SOURCE" "$GEMINI_CONFIG_DIR/references"
  remove_directory_links "$SKILLS_SOURCE" "$GEMINI_CONFIG_DIR/skills" "$LEGACY_SKILL_LINKS"
  remove_directory_links "$SHARED_AGENTS_SOURCE" "$GEMINI_CONFIG_DIR/agents" "$LEGACY_SHARED_AGENT_LINKS"
fi

if has_target opencode; then
  remove_link_if_owned "$POLICY_SOURCE" "$OPENCODE_CONFIG_HOME/AGENTS.md"
fi

if has_target codex || has_target opencode; then
  shared_skills_in_use=0
  if ! has_target codex && is_link_owned "$POLICY_SOURCE" "$CODEX_HOME/AGENTS.md"; then
    shared_skills_in_use=1
  fi
  if ! has_target opencode && is_link_owned "$POLICY_SOURCE" "$OPENCODE_CONFIG_HOME/AGENTS.md"; then
    shared_skills_in_use=1
  fi

  if [ "$shared_skills_in_use" -eq 1 ]; then
    printf 'KEEP    %s is used by another installed target\n' "$AGENTS_HOME/skills"
  else
    remove_directory_links "$SKILLS_SOURCE" "$AGENTS_HOME/skills" "$LEGACY_SKILL_LINKS"
  fi
fi

if has_target acpx; then
  remove_link_if_owned "$ACPX_SOURCE/config.json" "$ACPX_HOME/config.json"
  remove_link_if_owned "$ACPX_SOURCE/policies" "$ACPX_HOME/policies"
  for acpx_env_file in "${ACPX_ENV_FILES[@]}"; do
    remove_acpx_env "$acpx_env_file"
  done
fi
