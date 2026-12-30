#!/usr/bin/env bash
set -euo pipefail

ACTION="install"
SETTINGS_PATH=""
HOME_OVERRIDE=""
DRY_RUN=0
REMOVE_MANAGED=""

usage() {
  cat <<'USAGE'
Usage: sync.sh [--install|--uninstall] [--settings-path PATH] [--home PATH] [--dry-run] [--remove-managed|--keep-managed]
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
    --settings-path)
      shift
      SETTINGS_PATH="${1:?Missing value for --settings-path}"
      ;;
    --home)
      shift
      HOME_OVERRIDE="${1:?Missing value for --home}"
      ;;
    --dry-run)
      DRY_RUN=1
      ;;
    --remove-managed)
      REMOVE_MANAGED="yes"
      ;;
    --keep-managed)
      REMOVE_MANAGED="no"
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

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd -P)"
POLICY_DIR="$(cd "$SCRIPT_DIR/.." && pwd -P)"
PROFILE_HOME="${HOME_OVERRIDE:-${HOME:?HOME is required}}"
GEMINI_CONFIG_DIR="${GEMINI_CONFIG_DIR:-$PROFILE_HOME/.gemini}"
if [ -z "$SETTINGS_PATH" ]; then
  SETTINGS_PATH="$GEMINI_CONFIG_DIR/antigravity-cli/settings.json"
fi
MARKER_PATH="$(dirname "$SETTINGS_PATH")/.agents-settings-managed.json"

if ! command -v python3 >/dev/null 2>&1; then
  echo "python3 is required to sync Antigravity settings: $SETTINGS_PATH" >&2
  exit 1
fi

if [ "$ACTION" = "uninstall" ]; then
  if [ ! -f "$MARKER_PATH" ]; then
    printf 'MISS    %s (no managed marker)\n' "$SETTINGS_PATH"
    exit 0
  fi
  if [ ! -f "$SETTINGS_PATH" ]; then
    printf 'REMOVE  %s\n' "$MARKER_PATH"
    if [ "$DRY_RUN" -ne 1 ]; then
      rm -f "$MARKER_PATH"
    fi
    exit 0
  fi

  if [ -z "$REMOVE_MANAGED" ]; then
    if [ "$DRY_RUN" -eq 1 ]; then
      printf 'PROMPT  Remove managed Antigravity settings from %s? [y/N] (default: keep)\n' "$SETTINGS_PATH"
      exit 0
    fi
    if [ ! -t 0 ]; then
      printf 'KEEP    %s (non-interactive default)\n' "$SETTINGS_PATH"
      exit 0
    fi
    read -r -p "Remove managed Antigravity settings from $SETTINGS_PATH? [y/N] " reply || reply=n
    case "$reply" in
      [Yy]|[Yy][Ee][Ss]) REMOVE_MANAGED="yes" ;;
      *) REMOVE_MANAGED="no" ;;
    esac
  fi

  if [ "$REMOVE_MANAGED" != "yes" ]; then
    printf 'KEEP    %s\n' "$SETTINGS_PATH"
    exit 0
  fi
fi

PLATFORM_OVERLAY="linux.json"
TEMP_DIR="${TMPDIR:-/tmp}"
case "$(uname -s 2>/dev/null || true)" in
  MINGW*|MSYS*|CYGWIN*)
    PLATFORM_OVERLAY="windows.json"
    TEMP_DIR="${TEMP:-${TMP:-$TEMP_DIR}}"
    if command -v cygpath >/dev/null 2>&1; then
      PROFILE_HOME="$(cygpath -m "$PROFILE_HOME")"
      TEMP_DIR="$(cygpath -m "$TEMP_DIR")"
    fi
    ;;
esac

python3 - "$ACTION" "$POLICY_DIR" "$SETTINGS_PATH" "$MARKER_PATH" "$PROFILE_HOME" "$TEMP_DIR" "$DRY_RUN" "$PLATFORM_OVERLAY" <<'PY'
from __future__ import annotations

import copy
import json
import os
import stat
import sys
import tempfile

action, policy_dir, settings_path, marker_path, profile_home, temp_dir, dry_run_arg, platform_overlay = sys.argv[1:]
dry_run = dry_run_arg == "1"
perm_lists = ("allow", "ask", "deny")


def normalize_dir(path: str) -> str:
    cleaned = path.replace("\\", "/").rstrip("/")
    return cleaned or "/"


def substitute(value, replacements: dict[str, str]):
    if isinstance(value, str):
        for token, target in replacements.items():
            value = value.replace(token, target)
        return value
    if isinstance(value, list):
        return [substitute(item, replacements) for item in value]
    if isinstance(value, dict):
        return {k: substitute(v, replacements) for k, v in value.items()}
    return value


def dedupe(items: list[str]) -> list[str]:
    seen: set[str] = set()
    result: list[str] = []
    for item in items:
        if item not in seen:
            seen.add(item)
            result.append(item)
    return result


def load_json_object(path: str, missing_ok: bool) -> dict:
    if not os.path.exists(path):
        if missing_ok:
            return {}
        raise SystemExit(f"File not found: {path}")
    try:
        with open(path, "r", encoding="utf-8") as fh:
            data = json.load(fh)
    except json.JSONDecodeError as exc:
        raise SystemExit(f"Invalid JSON in {path}: {exc}") from exc
    if not isinstance(data, dict):
        raise SystemExit(f"Expected JSON object in {path}")
    return data


def atomic_write_json(path: str, data: dict, mode: int | None) -> None:
    parent = os.path.dirname(path) or "."
    os.makedirs(parent, exist_ok=True)
    fd, tmp_path = tempfile.mkstemp(prefix=".settings-sync.", dir=parent)
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as fh:
            json.dump(data, fh, indent=2, ensure_ascii=False)
            fh.write("\n")
        os.chmod(tmp_path, mode if mode is not None else 0o600)
        os.replace(tmp_path, path)
    except Exception:
        if os.path.exists(tmp_path):
            os.unlink(tmp_path)
        raise


def existing_mode(path: str) -> int | None:
    if not os.path.exists(path):
        return None
    return stat.S_IMODE(os.stat(path).st_mode)


if action == "install":
    replacements = {
        "{{HOME}}": normalize_dir(profile_home),
        "{{TEMP}}": normalize_dir(temp_dir),
    }
    sources = [
        load_json_object(os.path.join(policy_dir, "common.json"), missing_ok=False),
        load_json_object(os.path.join(policy_dir, platform_overlay), missing_ok=False),
    ]

    desired_scalars: dict = {}
    desired_perms: dict[str, list[str]] = {name: [] for name in perm_lists}
    for raw in sources:
        resolved = substitute(raw, replacements)
        for key, value in resolved.items():
            if key == "permissions":
                if isinstance(value, dict):
                    for list_name in perm_lists:
                        desired_perms[list_name].extend(value.get(list_name, []))
            else:
                desired_scalars[key] = value
    desired_perms = {k: dedupe(v) for k, v in desired_perms.items() if v}

    existed = os.path.exists(settings_path)
    original_settings = load_json_object(settings_path, missing_ok=True)
    settings = copy.deepcopy(original_settings)
    prev_marker = load_json_object(marker_path, missing_ok=True)
    prev_scalars = prev_marker.get("scalars", {}) if isinstance(prev_marker.get("scalars"), dict) else {}
    prev_perms = prev_marker.get("permissions", {}) if isinstance(prev_marker.get("permissions"), dict) else {}

    for key, prev_value in prev_scalars.items():
        if key not in desired_scalars and key in settings and settings[key] == prev_value:
            del settings[key]
    for key, value in desired_scalars.items():
        settings[key] = value

    current_perms = settings.get("permissions")
    if not isinstance(current_perms, dict):
        current_perms = {}
    merged_perms = dict(current_perms)

    for list_name in perm_lists:
        prev_items = prev_perms.get(list_name, [])
        desired_items = desired_perms.get(list_name, [])
        removed = set(prev_items) - set(desired_items)
        existing_items = current_perms.get(list_name, [])
        if not isinstance(existing_items, list):
            existing_items = []
        combined = [item for item in existing_items if item not in removed]
        for item in desired_items:
            if item not in combined:
                combined.append(item)
        if combined:
            merged_perms[list_name] = dedupe(combined)
        elif list_name in merged_perms:
            del merged_perms[list_name]

    if merged_perms:
        settings["permissions"] = merged_perms
    elif "permissions" in settings:
        del settings["permissions"]

    new_marker = {
        "schemaVersion": 1,
        "scalars": desired_scalars,
        "permissions": desired_perms,
    }

    settings_changed = (not existed) or (settings != original_settings)
    marker_changed = (not os.path.exists(marker_path)) or (new_marker != prev_marker)

    if not settings_changed and not marker_changed:
        print(f"OK      {settings_path}")
        sys.exit(0)

    verb = "CREATE" if not existed else ("MERGE" if settings_changed else "TRACK")
    print(f"{verb:<7} {settings_path}")
    if dry_run:
        sys.exit(0)

    if settings_changed:
        atomic_write_json(settings_path, settings, existing_mode(settings_path))
    if marker_changed:
        atomic_write_json(marker_path, new_marker, existing_mode(marker_path))
    sys.exit(0)

if action == "uninstall":
    original_settings = load_json_object(settings_path, missing_ok=False)
    settings = copy.deepcopy(original_settings)
    marker = load_json_object(marker_path, missing_ok=False)
    managed_scalars = marker.get("scalars", {}) if isinstance(marker.get("scalars"), dict) else {}
    managed_perms = marker.get("permissions", {}) if isinstance(marker.get("permissions"), dict) else {}

    for key, managed_value in managed_scalars.items():
        if key in settings and settings[key] == managed_value:
            del settings[key]

    current_perms = settings.get("permissions")
    if isinstance(current_perms, dict):
        cleaned_perms = dict(current_perms)
        for list_name in perm_lists:
            to_remove = set(managed_perms.get(list_name, []))
            if not to_remove or list_name not in cleaned_perms or not isinstance(cleaned_perms[list_name], list):
                continue
            remaining = [item for item in cleaned_perms[list_name] if item not in to_remove]
            if remaining:
                cleaned_perms[list_name] = remaining
            else:
                del cleaned_perms[list_name]
        if cleaned_perms:
            settings["permissions"] = cleaned_perms
        else:
            del settings["permissions"]

    if settings != original_settings:
        print(f"CLEAN   {settings_path}")
        if not dry_run:
            atomic_write_json(settings_path, settings, existing_mode(settings_path))
    else:
        print(f"OK      {settings_path}")

    print(f"REMOVE  {marker_path}")
    if not dry_run and os.path.exists(marker_path):
        os.unlink(marker_path)
PY
