# Retired demos and design history

The maintained application contains the Folded Relay showcase (guided and presentation modes), Learn with Pip, and the optional Missing Span puzzle. The mathematical/procedural lab remains at `scenes/app.tscn`.

The pre-cleanup version is preserved locally by the lightweight Git tag **pre-final-demo-cleanup-2026-12-07**, pointing to merged PR #7 (`a45ebab`). No new commit or push was made for cleanup. Old scenes can be inspected through Git history or restored in an isolated checkout if needed; do not copy all of them back into the active Godot project.

Retired entry points: initial SEAM three-room campaign; hybrid four-chamber training; perspective resize sandbox; Relay movement calibration; twelve-fold campaign; the old standalone Survey School and Missing Span controllers (their levels now have maintained adaptations under `game/levels/`); artifact and guided-experience prototypes. Their reusable frame, movement, resize, placement, slicing, box-carving and diagram code was extracted before their scene/UI files were removed.

The documents here are historical proposals, not current launch instructions. Original resource paths inside them refer to that preserved baseline. Current behavior and controls are documented in `../GAME_GUIDE.md`.
