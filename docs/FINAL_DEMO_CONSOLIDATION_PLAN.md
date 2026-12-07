# Final demo consolidation and polish proposal

**Date:** December 7, 2026

**Status:** proposal only. This document does not authorize or perform deletions, moves, gameplay changes, commits or pushes. It describes the next implementation pass.

**Reviewed baseline:** local `main`, including merged PR #7. The audience-facing experiences are currently spread across the SEAM menu, Learn with Pip, The Missing Span, the twelve-fold Relay and the presentation showcase. The technical lab has a separate launcher and additional experiments.

## 1. Recommended final product

Ship **one compact game with two modes over the same world and mechanics**:

- **Guided play:** Pip introduces actions, offers progressive hints and explains real failures. Intended for a classmate trying the project independently.
- **Presentation mode:** the same route with optional commentary, technical overlays, slow transitions, specimen comparison and labeled station presets. Intended for the eight-minute presentation and questions.

Use the current four-station showcase as the playable foundation. Bring over the teammate demos' strongest teaching and environmental ideas rather than running three complete experiences back to back. Retain the folded service loop, key resizing, 4D lights and contact finale. Make the gravity alcove, material comparison and mathematical specimen optional stops within the same experience.

Suggested working title: **The Folded Relay — guided by Pip**. Keep teammate contributions credited in documentation and the final menu.

The end state should have one obvious F5 launch, one control map, one playable route, one authoritative gameplay state and one recovery system. It does not need a new general-purpose engine or a wholesale rewrite of the technical core.

## 2. How the teammate demos and ours combine

| Source | Bring into the final game | Retire as a separate audience experience |
| --- | --- | --- |
| Learn with Pip (`levels/survey_school.tscn`) | Short contextual cards, staged explanations, a sizing board matched to the opening, clear hidden-axis teaching, coherent ship styling | Its independent small-player movement, separate save/progression system and required lesson-action flags |
| The Missing Span (`hybrid/missing_span.tscn`) | Compact key journey, physical sizing/cradle gauges, Pip's reactions to obstruction and inadequate reach, two-contact explanation | A second nearly identical shrink/carry/enlarge/dock/rotate route |
| Presentation showcase (`game/showcase/presentation_relay.tscn`) | Grounded movement, four freely requested frames, interpolated slices, folded loop, materials, 4D fixtures, math specimen, contact hints and presenter tools | A separate identity and launcher alongside the final game's menu |
| Full Relay (`game/relay/folded_relay.tscn`) | Shared movement/interaction behavior, forgiving clearance lessons, reliable snapshots and useful regression cases | Twelve repetitive crossings and the extra plate errand in the class presentation |

This is a **behavioral consolidation**, not scene concatenation. Simply loading the old tutorial before the showcase would still change collider size, gravity, frame-key meaning and checkpoint rules halfway through the experience.

## 3. The final playable sequence

1. **Observe and reframe.** The specimen is available immediately. One doorway demonstrates an animated slice change and continuous W travel. Pip explains that pressing a frame key leaves the player coordinates unchanged.
2. **Shape the key.** An unmistakable sizing board and matching slot outline teach T versus G. Fit feedback measures the whole key, including hidden extent. Guided mode gives the exact input sequence when needed.
3. **Carry through the fold.** The existing short service loop requires moving out in W, returning along W, then changing Y. Broad clearances keep the challenge spatial rather than precise. The material blend and wall-gravity alcove are optional demonstrations here.
4. **Restore the contact crown.** A clearly marked expansion surface restores key size; a visible cradle gauge and projected A/B hints explain docking and rotation. Both actual contacts light, the gate opens, and the player exits.

Do not add another key, a second finale, weight changes, a timed gate or mandatory viewing of every exhibit. The reusable plate remains documented in project history; its lesson is not essential to this final route.

The first-person camera and standing collider remain the current showcase model. Inspection freezes simulation. Frame changes remain collision-checked and available away from markers. Tutorial completion must not become permission to change dimensions.

## 4. Unify the rules before polishing appearances

Use this control map everywhere in the final game:

| Control | Meaning |
| --- | --- |
| 1 / 2 / 3 / 4 | XYZ / XZW / XYW / YZW |
| WASD, mouse, Space | Grounded movement, look, jump |
| T | Fixed-size carry / put down |
| G | Perspective resize / commit |
| F, drag, wheel | Paused inspection, orbit, zoom |
| X | X-ray inspection |
| Left / right arrows, U | Rotate mounted key / unseat |
| H | Pip help, progressing from explanation to concrete steps |
| V / M / C | Specimen / math overlay / material blend |

Presenter-only presets, transition speed and clean-view controls should be grouped in the presenter panel. Avoid making the normal player memorize the entire demonstration keyboard.

Resolve the current contradictions explicitly: the teammate's key 2 selects YZW; ours selects XZW. Some early scenes use G for grabbing or gravity selection, while the final game uses G for resizing. Some allow Q/E flight or station-only switching; the final route does neither. These should disappear with the retired interfaces, not survive as per-room exceptions.

Use one snapshot schema and versioned save format for both modes. Switching modes changes assistance and presentation controls, not physical success conditions. Old tutorial saves should not silently load incompatible positions, grip states or lesson flags. Preserve personal old saves; use a new versioned namespace rather than deleting them.

## 5. What to remove, keep, or extract

Removal candidates below are **conditional on dependency migration and verification**.

| Current item | Proposed disposition |
| --- | --- |
| Initial SEAM rooms at `game/main.tscn`, with their old room menu, level definitions and dedicated view/world | Retire their gameplay. Reuse the main entry path for the final menu if convenient; extract frame/sprint/movement services first. Do not delete the entire `game/` directory. |
| `hybrid/training.tscn` and its four proof-of-concept chambers | Remove their scenes, launcher and exclusively used controller/layout/UI code from the maintained tree after extracting dependencies. |
| `hybrid/perspective_resize_test.tscn` | Remove the standalone demonstration; retain meaningful resize/placement regression tests. |
| `game/relay/calibration.tscn` and calibration-only `main.gd`, `world.gd`, `view.gd` | Remove after confirming no remaining launch/test references. These are distinct from the `relay_*` implementation files. |
| Twelve-fold Relay scene and level-specific guidance/layout/menu | Retire after shared runtime extraction. Preserve the useful mechanics and tests that cover them. |
| Old Learn with Pip and Missing Span scenes | Remove once their selected guidance/visual behavior is available in the final game and no retained menu links to them. |
| `scenes/artifact_puzzle.tscn` and `scenes/guided_experience.tscn` | Retire the early game prototypes after auditing `scripts/game/` consumers. Do not discard reusable algorithms or tests merely because their first scene is old. |
| `scenes/app.tscn`, Playground, Procedural workspace and Projection Echo Lab | Keep as a clearly separate **developer technical lab**, not the default game or a competing campaign. Preserve the team's substantial technical work and useful question-time experiments. |
| Native projected-3D physics demo and independent 4D physics engine | Keep isolated and accurately labeled in the developer lab. Neither should replace the final game's swept 4D box motor during cleanup. |
| `scripts/core/`, shared rendering/IO, geometry generators, face data and relevant tools | Keep. Remove only individually proven dead resources, not entire technical subsystems. |
| Old design proposals and superseded run instructions | Move selected historical documents into `docs/history/` or rely on Git history; keep the final root README short and current. Preserve technical/contribution explanations. |

Do not put copies of every retired scene into a huge `archive/` directory that Godot still imports. Before deleting, create a named Git preservation tag/branch and record the retired entry points in a short history index. That keeps the maintained tree clean while making earlier work recoverable.

Do not delete `.git`, user saves or ignored local files as part of “cleanup.” Godot's `.godot/` is generated and can be regenerated when needed, but removing a running editor's cache is not necessary to simplify the source tree.

## 6. Dependencies that must be untangled first

The following are real current dependencies, not hypothetical risks:

- `game/showcase/world.gd` extends `game/relay/relay_world.gd`.
- `game/showcase/view.gd` extends `game/relay/relay_view.gd`.
- The showcase contact diagram extends `game/relay/relay_diagram.gd`.
- Both game layouts import the box carver from `hybrid/imported/scripts/campaign/chamber_builder.gd`.
- Slicing is imported from `hybrid/imported/scripts/core/math/slice_4d.gd`, despite being a reusable technical operation.
- The Relay grab adapter extends `hybrid/object_interaction/grab_controller_4d.gd`; its placement implementation is also under `hybrid/`.
- The inherited Relay view preloads the old Missing Span conductor shader and wall-grid/stone materials, even where the showcase replaces the final material.
- The Relay base world preloads its longer layout. Passing a shorter layout into the constructor does not make the old preload safe to delete.
- Lab, tutorial and prototype controllers contain hardcoded scene-return paths. Deleting scene files without updating these links creates broken navigation or load errors.

Extract the generic game runtime from the older campaign first. Level-specific constants, default layouts, victory coordinates and menu destinations must live in level definitions, not in a base world/view. Adapt the final game to the extracted runtime, verify it, and only then remove old implementations.

Keep one canonical slicer and one canonical box-carving utility under suitable pure core geometry/math locations. Keep gameplay grab policy and standing-player locomotion in the game runtime. Preserve the existing core's dependency rule: core algorithms do not import game UI or sandbox code. This task should relocate and clarify working services, not create parallel implementations.

## 7. Proposed maintained structure

Illustrative target, not a demand to rename every existing technical module:

```text
project.godot                 one default game entry
README.md                    run, controls, presentation route, validation

game/
  main.tscn                  final menu / mode selection
  frontend/                  menu, pause, credits
  runtime/                   frame, movement, interaction, world state, recovery
  levels/relay/              one final layout and physical objectives
  presentation/              specimen, frame animation, math overlays, presets
  guidance/                  Pip observations and progressive help
  rendering/                 game slice view, 4D lights, materials, contact hints
  tests/                     maintained integration and presentation suites
  launch.command             one convenient game launcher

scripts/core/                retained shared technical runtime
scripts/rendering/           shared mesh/render adapters
scripts/io/                  retained shared data loaders
scripts/sandbox/             developer lab clients
scenes/app.tscn              explicit developer lab entry
data/                        required geometry/face assets

tests/                       core and developer-lab tests
tools/                       required authoring/validation utilities
docs/                        architecture, final game guide, math, presentation notes
  history/                   a small selected record of retired designs
```

Avoid renaming the repository or creating another checkout. Moves should preserve Godot UIDs and update resource paths, launcher paths, tests and documentation together. A brief compatibility shim is acceptable during migration; remove it once all maintained clients use the canonical path.

## 8. Polish priorities

**Teaching:** adapt Pip to the actual four-frame, grounded route. Trigger observations from real key size, obstruction, contact state and position. Keep the next action short; detailed coordinates belong in the last hint level. Do not import the tutorial's mandatory-inspection or marked-transfer completion flags.

**Visual consistency:** one ship palette, one marker legend and consistent text sizing. Preserve current 4D fixture geometry and slice-derived lighting. Keep emitter bodies visible in XYW when the plane intersects them; do not force invisible objects into every slice. Contact callouts remain labeled projections when their physical probes lie outside the current slice.

**Camera comfort:** preserve mouse sensitivity, orbit behavior and inspection state across mode changes. Check the gravity alcove and slow transitions on the actual display. Prevent simultaneous overlays from obscuring Pip or the key.

**Presentation reliability:** keep a genuinely playable route, plus visibly labeled presets for recovery and questions. Show the difference between a played run and an authored snapshot. Preserve atomic endpoint collision checks during visual interpolation.

**Technical honesty:** materials and source geometry, slice/projection differences, 4×4 rotations, 5×5 affine transforms, and approximate slice lighting should have consistent explanations. Keep independent 4D rigid-body physics and projected native 3D physics labeled as separate lab experiments.

## 9. Order of work after approval

1. Preserve the merged baseline in Git; inventory both static imports and runtime scene/resource paths.
2. Extract the shared runtime and migrate the showcase without changing its behavior. Keep temporary adapters only where needed.
3. Add Pip guidance and guided/presentation modes on the same world. Normalize controls and snapshots.
4. Replace F5 and return paths with the final menu. Keep the technical lab deliberately separate.
5. Remove the early scenes and exclusively owned scripts. Update/remove obsolete tests and runners in the same change; retain useful algorithm and failure-case coverage.
6. Consolidate shaders, markers and UI only where their semantics match. Keep distinct physical materials and true-slice versus projection rendering paths.
7. Rewrite the root README and final presentation guide; reduce duplicate launchers and stale historical instructions.
8. Run import, route, rendering and export checks; rehearse the presentation before committing the final cleanup.

Prefer reviewable stages: first a behavior-preserving extraction, then unified guidance, then deletions and documentation. Avoid a single unreviewable rewrite that changes movement rules while moving every file.

## 10. Acceptance criteria

- F5 opens one obvious final menu; both modes enter the same game and share controls.
- Pip teaches the actual route without altering physical success conditions.
- The continuous key-to-exit solution passes without presets or injected success flags.
- All frame pairs, cancellations, carry transfers, hidden-axis clearance, 4D light sections and contact hints still work.
- Recovery restores player, key, gravity and mechanism state together; presentation presets remain clearly marked.
- No retained menu or developer client references a deleted resource. A fresh Godot import has no missing scripts, shaders, scenes or UID errors.
- Core/runtime tests stay meaningful; retired UI tests no longer force obsolete scenes back into the project.
- The final game and developer lab can each launch independently. An export from a clean checkout includes required shaders, geometry and non-resource face JSON; generated caches are not dependencies. There is currently no committed export preset in the inspected tree, so export configuration and a packaged smoke test are part of this future pass.
- The eight-minute presentation still leaves the planned mathematics time. Measure actual rehearsal and performance instead of adding interactions merely to display more features.
- Old experiments remain recoverable from Git, while the maintained source tree presents one coherent game.

## 11. Recommended decision

Approve the **one-world / two-mode** approach. Merge the teammate's guidance, gauges and atmosphere into the showcase; keep the longer campaign and initial proof-of-concept scenes only in history once dependencies are extracted. Preserve the technical lab and shared runtime as useful engineering work, outside the main player flow.

This is the smallest consolidation that addresses the current mess without sacrificing the project's strongest mathematical demonstrations or starting a new game from scratch.
