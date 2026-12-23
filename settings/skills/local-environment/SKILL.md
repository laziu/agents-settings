---
name: local-environment
description: Generate or refresh the machine-local capability profile. Use when it is missing, a recorded method fails, or the generators or capability scope change.
---

# Local Environment

The generator writes the profile and prints its path.

1. If the profile is missing, run the generator from this Skill directory and read the generated file:
   - PowerShell: `& "<skill-directory>\scripts\generate.ps1"`
   - Bash: `bash "<skill-directory>/scripts/generate.sh"`
2. If a recorded method fails, verify the capability, rerun the generator, then read and use the updated entry. If refresh fails, use the verified method for this task and ignore the stale entry.

If the profile cannot be read or refreshed, do not block the task; use minimal task-specific discovery.

When changing generators or capability scope, read [profile-format.md](references/profile-format.md) and keep its example synced.
