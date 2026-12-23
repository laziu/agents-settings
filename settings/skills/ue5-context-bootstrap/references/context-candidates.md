# UE5 Project Context Candidates

Select only rules supported by the target project, plus the user defaults below unless the project defines a conflicting rule.

## User Defaults

- Never launch an additional Editor instance; open, close, restart, or relaunch the shared Editor only with explicit user permission
- Compile and save unsaved assets before an approved Editor shutdown
- Never bypass build failures via another engine path, a copied workspace, deleting `Binaries`/`Intermediate`, an IDE build, or project-file regeneration
- Live Coding or Editor lock failure: trigger Live Coding once via an existing command, then retry the same build once; if that fails, stop and report
- Out-of-memory build failure: retry once with `-MaxParallelActions=4` on the CLI; do not edit build scripts
- Widgets: keep layout, hover/focus responses, and animation in Widget Blueprint; C++ for non-design logic only; app state in a Subsystem, ActorComponent, or `UMVVMViewModelBase` ViewModel
- Blueprints: write via commandlet and verify touched assets with MCP readback; hand off EventGraph edits as exact manual steps unless project automation targets that graph

## Build And Verification

- Exact editor target, platform, configuration, project path, and repo build command
- Exact automation, cook, package, or focused test commands
- Log path and any project-owned log scanner
- Retry or concurrency rules beyond the user defaults only for observed project failures with approved recovery

## Editor Coordination

- Whether sessions share one Editor; actions requiring approval (open, close, restart, relaunch, save, compile)
- Required handling for unsaved assets or Live Coding

## Asset And Blueprint Automation

- Exact commandlet, MCP, or project automation tool and its supported write scope
- Asset paths or content roots the automation owns
- Graph types that project automation cannot edit safely (manual handoff)
- Required compile, save, and readback checks

## Module And Runtime Boundaries

- Project-specific runtime/editor module ownership
- Export macros, public dependency rules, redirects, or packaging constraints that have caused project failures
- Project contracts for save, replication, input, UI, or interaction (not general UE knowledge)

## PCG Building Generation

Only for projects generating buildings with PCG:

- Graph, generator, input, mesh-set, and output ownership paths
- Seed determinism and regeneration cleanup rules
- ISM/HISM vs. actor ownership required by gameplay
- Runtime/cook availability, collision, navigation, streaming, multiplayer, and save requirements
- Project-specific measurements or acceptance checks
