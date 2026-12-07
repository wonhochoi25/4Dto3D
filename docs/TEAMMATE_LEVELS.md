# Tutorial and bonus levels in the unified project

The main menu now keeps three distinct experiences: **Learn with Pip**, **The Folded Relay**, and **Bonus · The Missing Span**. Folded Relay remains the presentation showcase; the technical lab is a fourth, separate menu destination. No old proof-of-concept campaign has been reintroduced.

## Source and adaptations

Survey School / Learn with Pip and The Missing Span were introduced in commit `b3770fa` (December 4, 2026), building on the perspective interaction work in `edb7648`. The maintained versions preserve their puzzle topology, copper tesseract, sizing-board teaching, Pip cards/observations, receiver, and geometric contact mechanism. The original sources remain recoverable in Git and via the pre-cleanup tag.

These are **adaptations**, not byte-for-byte restorations. Their former small, freely flying player has been replaced by the shared standing body, gravity, jumping, four frame choices, swept collision, and grip behavior. Room clearances and board heights were adjusted accordingly, using Z-up world coordinates. Frame keys no longer double as material-blend keys; C changes materials independently. Tutorial inspection and painted transfer spots are suggestions, not permissions or completion flags. Opening a menu or reading cards cannot unlock a door.

All three levels use the same blue/teal ship surfaces, copper key, 4D fixtures, inspection/X-ray camera, interpolation, mathematical specimen and contact callouts. Pip's little survey instrument is represented as actual 4D box geometry at the current teaching landmark, with a blue body, copper sights and teal lens. It can disappear when the slice does not intersect it. The earlier tutorial's decorative vines, mist and independent room renderer are not restored; this keeps one maintained visual pipeline.

## Shared controls

WASD / mouse: walk / look. Space: jump. Double-tap W: sprint. **1 XYZ / 2 XZW / 3 XYW / 4 YZW**, wherever collision clearance permits. **T** carries at fixed size or puts down. **G** uses perspective resizing or commits the accepted size. **F** pauses for inspection; drag orbits, wheel zooms, X toggles X-ray. **H** cycles four depths of help. **V / M / C / O** control the specimen, math, materials and transition speed. **B** recovers a coherent station; **R** restarts; **P / Esc** opens the menu.

Learn with Pip additionally has previous/next teaching-card buttons (or comma/period); **Follow progress** returns to contextual observations. All five cards can be read without changing physical progress. The teammate scenes never offer Folded Relay's F1–F4 presets, even if their assistance mode is changed.

## Learn with Pip route

1. Start near X−12 / W0. Follow the copper rail toward the turquoise instrument around X−5. Inspect the hidden W doorway band with F. Press 2, keep facing +X and strafe with D until W≈6. Press 1, then walk through the first divider at X0.
2. The key is near X5 / Y−2.5 / W6. Aim and T to carry. Stand near X4.6 / Y−2.5, face the sizing board at X8, and T down. Aim + G; approach the wall until the key is about 0.55–0.62. G commits; aim + T carries it.
3. Back away toward X4.6, return Y near 0, then carry through the slot at X8. Walk to X10.5. Press 2 and move along W to about 10.1 while facing +X. The receiver is at X13.1 / Y0 / W10.1. Aim slightly down at its gold pad and T releases the key.
4. Keep the key small: this receiver needs **one contact**, offset +0.72 along W. Hold Right toward 45°; a corner reaches farther than a flat face without changing scale. Once green, leave the key mounted. In XZW, pass beside it at X≈10.5 and walk W beyond 13.3. The menu offers **Continue to The Missing Span** (available at any time for demonstrations).

## The Missing Span route

1. Start at X−12 / W0. Pick up the conductor near X−9. Carry near X−4 / Y−2.5. Use the nearby divider and sizing board: T down → aim + G → approach until size≈0.6 → G commit → aim + T.
2. Back away toward X−4, return Y near 0, press 2 and strafe W toward 3 while facing +X. Press 1 and carry through the slot at X0. Both full key size and hidden W extent must clear its rim.
3. In the instrument bay around X3, put down with T and use G while aiming toward a distant wall slightly upward. Commit near 0.78–1.05, then T carries. Stand near X6.2 / Y0 / W3 and aim slightly down at the gold cradle at X8.8; T releases.
4. This receiver has **two contacts**, W offsets −1.17 and +1.22. Hold Right toward 45°. A still-small key cannot reach both; U unseats it for another resize. Once powered, leave the conductor mounted, move Y toward −2.5 to pass around it, walk to X13, return Y toward 0, and pass the shutter beyond X17.

## Forgiving placement

The widened gold pad is a capture area. Release the key roughly above it; a clear swept path snaps it into position. The tutorial fits any small key in scale 0.50–0.80 to 0.6; the two-contact receiver fits a roughly enlarged key in scale 0.78–1.05 to 1.0. You still turn the mounted key to reach the real contacts. A transport-sized key stays small in the two-contact receiver, so the enlargement lesson remains.

## Saves, recovery and validation

Each menu row has its own Continue action. The shared save schema stores an experience ID and refuses cross-level loads. Files are `user://pip_unified_v1.cfg`, `user://missing_span_unified_v1.cfg`, and the existing `user://folded_relay_v1.cfg`. Old teammate saves are neither loaded nor deleted. Explicit Save or leaving for the menu/lab/next level preserves the current route; Restart starts a new in-memory attempt. B restores player, frame, key, size, grip and mechanism together.

`game/runtime/animated_world.gd` owns the common frame transaction and checkpoints. `game/levels/teammate_layout.gd` and `teammate_world.gd` contain the two adapted routes; tiny scene-specific world scripts choose one. `game/levels/catalog.gd` selects scenes and save namespaces. Both use the same frontend and renderer as Folded Relay; no old `hybrid/` dependency tree is required.

Run `python3 game/tests/run_tests.py --rendered`. The teammate route suite solves both using continuous movement, actual near/far-surface resizing, checked carried frame changes, release-to-dock, and real contact rotation. It also checks recovery, correct contact counts, separate saves and cross-level rejection. Render checks cover menu selection, tutorial-card review, interpolation, landmark signage, inspection/X-ray and physical contact hints. Captures are written to `/tmp/teammate-*.png`.
