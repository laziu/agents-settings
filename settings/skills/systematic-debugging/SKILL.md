---
name: systematic-debugging
description: Find root causes before proposing or implementing fixes for reproducible failures, regressions, flaky checks, build errors, or unexpected behavior.
---

# Systematic Debugging

Find the root cause before editing suspected code.

## Investigate

- Preserve the exact error, reproduction steps, environment, and relevant state before editing
- Reproduce reliably; if you cannot, gather more evidence instead of guessing
- Check recent changes and compare the failing path with a similar working one
- Trace bad data, config, or state to its source across component boundaries

## Test a Hypothesis

- State one concrete root-cause hypothesis with supporting evidence
- Test one variable with the smallest useful experiment
- If results contradict the hypothesis, discard it and reinvestigate instead of stacking fixes
- After three materially different failed hypotheses, stop and reassess assumptions or architecture with the user

## Fix and Verify

- Add failing regression proof before fixing when practical, or explain why not
- Run the targeted check plus the smallest relevant broader check before reporting success
- Remove temporary instrumentation unless it adds useful production observability
- Replace arbitrary sleeps with condition- or event-based waits
