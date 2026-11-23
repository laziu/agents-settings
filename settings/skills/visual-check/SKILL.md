---
name: visual-check
description: Verify rendered output by capturing it and judging the captures - UI screens, web pages, charts, canvas or 3D scenes. Use after building or changing anything whose result is judged by eye, or when asked to check how a page or scene looks.
---

# Visual Check

Judge what is on screen, not what the code intends: a render can be wrong while the code runs without an exception.

## Capture

- Run the real output and capture it with the browser or screenshot tool the project or session provides
- Capture after each change that alters what is drawn, so a defect shows up next to its cause
- Fix everything that varies between runs: viewport size, device scale, data, random seed, and animation time. Two captures of the same state must match
- Reach each state through a URL, a script, or scripted input, so the capture can be repeated
- Wait for a ready condition the output exposes, not for a fixed delay
- Cover every state the change touches (empty, loading, error, long content), each target viewport, and a short frame sequence for anything that moves
- Use a lossless format for captures that will be compared

## Failures

- Console errors, failed requests, shader or validation warnings, and blank or single-colour frames are failures even when nothing throws
- A capture of a loading screen, a menu over the result, or a software-rendered fallback is not a capture of the result

## Judge

- Open every capture at full size and compare it with the requirement: missing content, clipped or overlapping elements, misalignment, unreadable contrast, and rendering errors such as holes or wrong colours
- Compare neighbouring frames of a sequence for flicker, popping, and elements that jump
- For a change to existing output, capture the views that must not change before and after; they must be identical or explainably different
- A reviewer of the result gets the captures and the requirement, not the code

## Report

- The states and viewports captured, and the tool and browser used
- Each defect with its capture and the region where it appears
- What could not be captured
