---
name: visual-check
description: Capture and judge rendered output (UI, web pages, charts, canvas, 3D scenes). Use when building or changing anything judged by eye (first capture views that must not change), or checking how a page or scene looks.
---

# Visual Check

Judge what renders, not what code intends; a render can fail without throwing.

## Capture

- Run and capture the real output with the project's or session's browser or screenshot tool
- Before changing existing output, capture every view that must not change
- In multi-step visual changes, capture after each step so each defect can be traced to its cause
- Fix everything that varies between runs (viewport, device scale, data, random seed, animation time); two captures of the same state must match
- Reach states via URL, script, or scripted input for repeatability
- Wait for a ready condition the output exposes, never a fixed delay
- Cover all affected states (empty, loading, error, long content), each target viewport, and a short frame sequence for motion
- Use a lossless format for captures that will be compared

## Failures

- Console errors, failed requests, shader or validation warnings, and blank or solid-color frames are failures even without exceptions
- A capture showing a loading screen, a menu over the result, or a software-rendered fallback instead of the intended state does not count as a capture of that state

## Judge

- Inspect every capture at full size against the requirement, checking for missing content, clipping, overlap, misalignment, unreadable contrast, and rendering defects (e.g., holes, wrong colors)
- Compare adjacent motion frames for flicker, popping, or jumping
- Compare views that must not change with their pre-change captures; they must be identical or explainably different
- Any reviewer gets only the captures and requirement, not the code

## Report

- States, viewports, tool, and browser used
- Each defect with its capture and region
- Anything that could not be captured
