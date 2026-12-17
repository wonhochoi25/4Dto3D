# Tutorial and bonus levels in the unified project

The main menu now keeps three distinct experiences: **Learn with Pip**, **The Folded Relay**, and **Bonus · The Missing Span**. Folded Relay remains the presentation showcase; the technical lab is a fourth, separate menu destination. No old proof-of-concept campaign has been reintroduced.

## Source and adaptations

Survey School / Learn with Pip and The Missing Span were introduced in commit `b3770fa` (December 4, 2026), building on the perspective interaction work in `edb7648`. The maintained versions preserve their puzzle topology, copper tesseract, sizing-board teaching, Pip cards/observations, receiver, and geometric contact mechanism. The original sources remain recoverable in Git and via the pre-cleanup tag.

These are **adaptations**, not byte-for-byte restorations. Their former small, freely flying player has been replaced by the shared standing body, gravity, jumping, four frame choices, swept collision, and grip behavior. Room clearances and board heights were adjusted accordingly, using Z-up world coordinates. Frame keys no longer double as material-blend keys; C changes materials independently. Tutorial inspection and painted transfer spots are suggestions, not permissions or completion flags. Opening a menu or reading cards cannot unlock a door.

All three levels use the same blue/teal ship surfaces, copper key, 4D fixtures, inspection/X-ray camera, interpolation, mathematical specimen and contact callouts. Pip's little survey instrument is represented as actual 4D box geometry at the current teaching landmark, with a blue body, copper sights and teal lens. It can disappear when the slice does not intersect it. The earlier tutorial's decorative vines, mist and independent room renderer are not restored; this keeps one maintained visual pipeline.

## Shared controls

WASD / mouse: walk / look. Space: jump. Double-tap W: sprint. **1 XYZ / 2 XZW / 3 XYW / 4 YZW**, wherever collision clearance permits. **T** carries at fixed size or puts down. **G** uses perspective resizing or commits the accepted size. **F** pauses for inspection; drag orbits, wheel zooms, X toggles X-ray. **H** cycles four depths of help. **V / M / C / O** control the specimen, math, materials and transition speed. **B** recovers a coherent station; **R** restarts; **P / Esc** opens the menu.

Learn with Pip additionally has previous/next teaching-card buttons (or comma/period); **Current lesson** returns to contextual observations. H cycles between the explanation, a contextual hint and concrete steps, including while Echo is open. Resize hints use the green width gauge as the stopping condition. B restores the last checkpoint with the player, cube and puzzle state together. The slice experiment and the rotation workshop can be replayed from the pause menu. The teammate scenes never offer Folded Relay's F1–F4 presets, even if their assistance mode is changed.

## Learn with Pip route

1. Start near X−12 / W0. Follow the copper rail toward the turquoise instrument around X−5. Move a sphere through a sheet and learn how the direction above the paper corresponds to the fourth direction, W, in the game. Press 2 and follow the compass to the purple marker at W≈2; press 1 to see the purple demonstration hologram in XYZ. Use Q to preview the hidden doorway. Look around while horizontal mouse motion turns the ghost and updates the preview percentage. Press Enter to enter XZW, follow the cyan trail toward W≈6, and return to XYZ once the body fits, then walk through the first divider at X0. H offers additional help.
2. Visit the violet gravity marker near X2.3 / Y−3.5 / W6. Press 3 and let gravity pull you toward the divider along −X. The HUD displays the outgoing and incoming gravity directions during the turn. Walk along W using the compass. Press 4 to restore −Z gravity while hiding X, walk along W again, then press 1 to return to XYZ.
3. The key is near X5 / Y−2.5 / W6. Aim and T to carry. At the sizing-board marker, put it down and pick it up again. Try 2 and 1 while holding it and observe that its scale stays fixed. T down, aim + G, and approach the board to shrink. Watch the width bars. Move away until the cube grows, then approach again to shrink to about 0.6. G commits; aim + T carries it.
4. Back away toward the cyan floor marker, bring the cube toward the copper line at Y0, then carry through the slot at X8. Pip's rotation workshop opens here. Rotate a square, compare the true slice with the projection of the whole tesseract, and use the XW plane diagram to see why the slice changes. Add another rotation and compare it with XW alone using the displayed application order. Turn a mounted conductor to reach a visible contact. Continue to the transfer marker at X10.5, then press 2 and follow the cyan trail to the start plate at W≈10.1.
5. Look toward the gold pads and press Enter when ready. The map labels X and hidden Y and shows the courier's actual body leaving the Y0 slice. The first trip pauses outside the slice until Q reveals the full route and hidden receiver. Watch the courier move along X at Y3.1 and return to Y0 at Pad B. It waits there on its first trip while the player remains on the start plate. Close Q and approach Pad B, aim slightly down, and release the small cube with T. The courier lifts it and carries it to hidden Y. Follow the green rail past W13.3 into the final challenge.
6. Shrink the fresh cube against the cyan board beside the W slot, carry it through the narrow opening, then reach the transfer marker at W19. Press 1 and deliver the cube to the gold receiver at X13.2 / Y2.5 / W19 using T. Pip diagnoses an incorrect release and offers recovery if needed. On success, the completion panel provides **Continue to The Missing Span**, a lesson review and replay.

## The Missing Span route

1. Start at X−12 / W0. Pick up the conductor near X−9. Carry near X−4 / Y−2.5. Use the nearby divider and sizing board: T down → aim + G → approach until size≈0.6 → G commit → aim + T.
2. Back away toward X−4, return Y near 0, press 2 and strafe W toward 3 while facing +X. Press 1 and carry through the slot at X0. Both full key size and hidden W extent must clear its rim.
3. In the instrument bay around X3, put down with T and use G while aiming toward a distant wall slightly upward. Commit near 0.78–1.05, then T carries. Stand near X6.2 / Y0 / W3 and aim slightly down at the gold cradle at X8.8; T releases.
4. This receiver has **two contacts**, W offsets −1.17 and +1.22. Hold Right toward 45°. A still-small key cannot reach both; U unseats it for another resize. Once powered, leave the conductor mounted, move Y toward −2.5 to pass around it, walk to X13, return Y toward 0, and pass the shutter beyond X17.

## Forgiving placement

In Learn with Pip, the correct pad accepts a small key (scale up to 0.80) and the courier lifts it from its release position. In The Missing Span, the widened gold pad is a capture area. A clear swept path snaps a roughly enlarged key in scale 0.78–1.05 into position at 1.0. Turn the mounted key to reach the real contacts. A transport-sized key stays small in the two-contact receiver, so the enlargement lesson remains.

## Saves, recovery and validation

Each menu row has its own Continue action. The shared save schema stores an experience ID and refuses cross-level loads. Files are `user://pip_unified_v1.cfg`, `user://missing_span_unified_v1.cfg`, and the existing `user://folded_relay_v1.cfg`. Old teammate saves are neither loaded nor deleted. Explicit Save or leaving for the menu/lab/next level preserves the current route; Restart starts a new in-memory attempt. B restores player, frame, key, size, grip and mechanism together.

`game/runtime/animated_world.gd` owns the common frame transaction and checkpoints. `game/levels/teammate_layout.gd` and `teammate_world.gd` contain the two adapted routes; tiny scene-specific world scripts choose one. `game/levels/catalog.gd` selects scenes and save namespaces. Both use the same frontend and renderer as Folded Relay; no old `hybrid/` dependency tree is required.

Run `python3 game/tests/run_tests.py --rendered`. The teammate route suite solves both using continuous movement, actual near/far-surface resizing, checked carried frame changes, release-to-dock, the courier handoff and real contact rotation. It also checks recovery, correct contact counts, separate saves and cross-level rejection. Render checks cover menu selection, the slice exercise, tutorial-card review, interpolation, landmark signage, inspection/X-ray and physical contact hints. Captures are written to `.godot/teammate-*.png`.
