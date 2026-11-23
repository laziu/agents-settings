---
name: local-environment
description: Generate or refresh the machine-local capability profile. Use when the profile is missing, a method it records fails, or its generators or capability scope change.
---

# Local Environment

The generators write the profile and print its path.

1. If the profile is missing, run the generator from this Skill directory, then read the result:
   - PowerShell: `& "<skill-directory>\scripts\generate.ps1"`
   - Bash: `bash "<skill-directory>/scripts/generate.sh"`
2. If a recorded method is unavailable, verify the affected capability, rerun the generator, read the updated selection, and use it. If the profile cannot be refreshed, use the verified method for the current task without treating the stale entry as valid.

Do not block the task when the profile cannot be read or refreshed. Use minimal task-specific discovery.

When changing the generators or capability scope, read [profile-format.md](references/profile-format.md) and keep its output example synchronized.
