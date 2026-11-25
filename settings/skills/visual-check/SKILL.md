---
name: visual-check
description: Verify rendered output by capturing it and judging the captures - UI screens, web pages, charts, canvas or 3D scenes. Use when building or changing anything whose result is judged by eye (before the change when existing output must stay the same), or when asked to check how a page or scene looks.
---

# Visual Check

Judge what is on screen, not what the code intends: a render can be wrong while the code runs without an exception.

## Capture

- Run the real output and capture it with the browser or screenshot tool the project or session provides
- Before changing existing output, capture the views that must not change
- When a change alters what is drawn in several steps, capture after each step and not only at the end, so a defect shows up next to its cause
- Fix everything that varies between runs: viewport size, device scale, data, random seed, and animation time. Two captures of the same state must match
- Reach each state through a URL, a script, or scripted input, so the capture can be repeated
- Wait for a ready condition the output exposes, not for a fixed delay
- Cover every state the change touches (empty, loading, error, long content), each target viewport, and a short frame sequence for anything that moves
- Use a lossless format for captures that will be compared

## Failures

- Console errors, failed requests, shader or validation warnings, and blank or single-colour frames are failures even when nothing throws
- A capture that shows a loading screen, a menu over the result, or a software-rendered fallback in place of the intended state is not a capture of that state

## Judge

- Open every capture at full size and compare it with the requirement: missing content, clipped or overlapping elements, misalignment, unreadable contrast, and rendering errors such as holes or wrong colours
- Compare neighbouring frames of a sequence for flicker, popping, and elements that jump
- For a change to existing output, compare the views that must not change with their captures from before the change; they must be identical or explainably different
- A reviewer of the result gets the captures and the requirement, not the code

## Report

- The states and viewports captured, and the tool and browser used
- Each defect with its capture and the region where it appears
- What could not be captured
