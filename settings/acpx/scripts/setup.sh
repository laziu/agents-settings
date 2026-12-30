#!/usr/bin/env bash
set -euo pipefail

ACTION="install"
DRY_RUN=0

usage() {
  cat <<'USAGE'
Usage: setup.sh [--install|--uninstall] [--dry-run]
USAGE
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    --install)
      ACTION="install"
      ;;
    --uninstall)
      ACTION="uninstall"
      ;;
    --dry-run)
      DRY_RUN=1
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

PROFILE_HOME="${HOME:?HOME is required}"
# acpx reads this from its own environment; config.json has no equivalent key.
ACPX_ENV_NAME="ACPX_CLAUDE_INCLUDE_USER_SETTINGS"
ACPX_ENV_LINE="export $ACPX_ENV_NAME=1 # agents-settings:acpx"

install_acpx_cli() {
  local install_hint="Install Node.js >= 22.13 with npm, then run: npm install -g acpx"
  local reply

  if command -v acpx >/dev/null 2>&1; then
    printf 'OK      acpx %s\n' "$(acpx --version)"
    return
  fi

  if ! command -v node >/dev/null 2>&1 || ! command -v npm >/dev/null 2>&1; then
    printf 'NOTE    acpx not found and npm is unavailable. %s\n' "$install_hint"
    return
  fi

  if ! node -e 'const [major, minor] = process.versions.node.split(".").map(Number); process.exit(major > 22 || (major === 22 && minor >= 13) ? 0 : 1)'; then
    printf 'NOTE    acpx not found and Node.js %s is too old. %s\n' "$(node --version)" "$install_hint"
    return
  fi

  if [ "$DRY_RUN" -eq 1 ]; then
    printf 'INSTALL acpx (npm install -g acpx, after confirmation)\n'
    return
  fi

  if [ ! -t 0 ]; then
    printf 'NOTE    acpx not found. Run: npm install -g acpx\n'
    return
  fi

  read -r -p "Install acpx globally with npm? [Y/n] " reply || reply=n
  case "$reply" in
    ""|[Yy]|[Yy][Ee][Ss])
      npm install -g acpx
      ;;
    *)
      printf 'SKIP    acpx install declined. Run: npm install -g acpx\n'
      ;;
  esac
}

# Only the exact marked line is owned, so uninstall never removes a user-managed setting.
install_acpx_env() {
  local file="$1"

  if [ -f "$file" ] && grep -qxF "$ACPX_ENV_LINE" "$file"; then
    printf 'OK      %s sets %s\n' "$file" "$ACPX_ENV_NAME"
    return
  fi

  # A value of 1 in the current shell may come from this installer's own line, so it does not count.
  if [ "${!ACPX_ENV_NAME:-1}" != "1" ] || { [ -f "$file" ] && grep -q "$ACPX_ENV_NAME" "$file"; }; then
    printf 'KEEP    %s is already set outside this installer\n' "$ACPX_ENV_NAME"
    return
  fi

  printf 'ENV     %s += %s\n' "$file" "$ACPX_ENV_LINE"
  if [ "$DRY_RUN" -eq 1 ]; then
    return
  fi

  mkdir -p "$(dirname "$file")"
  if [ -s "$file" ] && [ -n "$(tail -c 1 "$file")" ]; then
    printf '\n' >> "$file"
  fi
  printf '%s\n' "$ACPX_ENV_LINE" >> "$file"
  printf 'NOTE    Restart open shells and agent sessions to load %s\n' "$ACPX_ENV_NAME"
}

# Removes only the exact line install appended; any other setting of the variable stays.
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

if [ "$ACTION" = "install" ]; then
  # Pick the file the login shell actually reads. Uninstall scans every candidate listed below.
  acpx_env_file="$PROFILE_HOME/.profile"
  case "$(basename "${SHELL:-}")" in
    zsh)
      # A top-level zsh reads ~/.zshenv even when that file is what sets ZDOTDIR.
      if [ -f "$PROFILE_HOME/.zshenv" ] && grep -q 'ZDOTDIR' "$PROFILE_HOME/.zshenv"; then
        acpx_env_file="$PROFILE_HOME/.zshenv"
      else
        acpx_env_file="${ZDOTDIR:-$PROFILE_HOME}/.zshenv"
      fi
      ;;
    *)
      # A bash login shell reads only the first of these that exists.
      for candidate in .bash_profile .bash_login; do
        if [ -f "$PROFILE_HOME/$candidate" ]; then
          acpx_env_file="$PROFILE_HOME/$candidate"
          break
        fi
      done
      ;;
  esac

  install_acpx_cli
  install_acpx_env "$acpx_env_file"
  exit 0
fi

# Every file install may have chosen; the shell setup can change between install and uninstall.
acpx_env_files=(
  "$PROFILE_HOME/.zshenv"
  "$PROFILE_HOME/.bash_profile"
  "$PROFILE_HOME/.bash_login"
  "$PROFILE_HOME/.profile"
)
if [ -n "${ZDOTDIR:-}" ] && [ "$ZDOTDIR" != "$PROFILE_HOME" ]; then
  acpx_env_files+=("$ZDOTDIR/.zshenv")
fi

for acpx_env_file in "${acpx_env_files[@]}"; do
  remove_acpx_env "$acpx_env_file"
done
