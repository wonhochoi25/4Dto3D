# The Folded Relay — playable level

Open the project's normal SEAM menu and select **The Folded Relay · complete level**. Alternatively, open `game/relay/folded_relay.tscn` and press F6. Press Enter to begin. The previous `calibration.tscn` remains a separate movement test; it is not the level.

This scene includes the complete progression: twelve enclosed 4D traversal volumes, four section checkpoints, continuous movement, a single persistent conductor, perspective shrinking, a physical narrow slot, enlargement, a forgiving reusable latching plate, an XW rotation/contact finale, and an exit. The existing campaigns retain their rules and geometry.

## Controls

| Input | Action |
| --- | --- |
| WASD / mouse | Walk / look in first person |
| Space | Grounded jump; use on the broad steps |
| Double-tap and hold W | Sprint |
| 1 / 2 / 3 / 4 | XYZ / XZW / XYW / YZW anywhere with physical clearance |
| Tab | Cycle frames |
| T | Fixed-size grab / release within three units |
| G | Perspective resize / commit; aim at a surface and change distance |
| Left / right arrows | Rotate the nearby docked conductor in XW |
| U | Remove an unpowered conductor from the cradle |
| F / Inspect button | Pause simulation and inspect in third person |
| Left mouse drag / wheel while inspecting | Orbit / zoom |
| X-ray button | Toggle transparent inspection walls |
| H | Cycle hints: explanation → handling steps → route coordinates |
| B | Recover the whole section snapshot |
| R / Escape | Restart / menu |

Changing frames preserves player coordinates. A frame's hidden coordinate cannot move, including under gravity. XYZ, XZW and YZW use −Z gravity; XYW uses −X. Inspection freezes movement and mechanisms; changing frames remains available. Released cargo retains its gravity until picked up again. There is no mass/weight mechanic.

## Route and visual language

The Split Approach establishes offset openings and stairs. The Needleworks supplies the copper key: shrink to roughly 0.6, commit, and carry through the 1.5-unit Y slot. The Return Bus requires restoring its reach, releasing it approximately on the violet plate, then picking it up again. The Contact Crown docks the same key; rotate until both contacts light and follow the final passage out.

Copper traces follow physical route coordinates. Turquoise rims mark door bands. Three service housings introduce side passages: fold 3 around negative W, folds 6 and 9 around negative Y. Strafe while looking down the passage when transporting the larger key. The final diagram uses the same scale and angle as the physical contact calculation. A small key can dock but cannot bridge the circuit; U releases it for resizing.

Walls use staggered stone blocks with mortar, bevel shading, per-block tones and restrained veins; floors use square slabs. These textures are procedural shaders, with blue, turquoise, amber and pale section palettes. Machinery and gates reuse `hybrid/wall_grid.gdshader`; the key reuses the engraved copper material from `hybrid/missing_span/conductor.gdshader`. No downloaded art assets are required. The conductor uses the shared real tesseract transform, slice intersection and solid-hull renderer.

## Implementation and design adjustments

`relay_world.gd` owns physics and puzzle state; `layout.gd` defines physical 4D solids; `grip.gd` adapts the shared grab controller to the standing body; `relay_view.gd` renders slices and procedural materials; `relay_main.gd` owns input/HUD. Existing frame and swept-box placement APIs remain the source of coordinate and collision semantics. Cargo turns and frame transfers check both legs of an outside-corner path, including the player's body. A blocked switch rolls back frame, pose and grip state.

This is an end-to-end playable blockout of the proposal, not a claim that every architectural vignette in the concept document has been reproduced. The validated solution mainly uses XYZ/XZW, plus two extra changes at the last service housing: **14 changes** total. All four systems are available, including wall gravity, but the proposal's specific six gravity transitions and exact 12-frame reference sequence are not mandatory here. The architecture uses serial stair galleries and service doglegs rather than the proposed balcony/window arrangement around a central atrium. These choices make physical clearance and the full cargo route testable without scripting a required frame sequence.

The twelve serial bulkheads close the full Y/Z/W shell. Consecutive openings differ by 18 in X, 4 in Y/W and 3.6 in Z. Even using the smallest player half-extent (.28), their legal center intervals are disjoint on every axis: lateral full width at most 3.74 and vertical span at most 2.74. Each crossing therefore requires changing all four coordinates, which no fixed frame can do. This geometric lower bound is **12 changes**, not a claim that the measured 14-change route is optimal. Gate state does not remove the surrounding bulkhead; there is no switch-count win condition.

The automated solution currently takes **94.5 simulated seconds**, excluding deliberate human looking/decision time and wheel input time (the test steps the wheel directly). A two-to-three-minute human completion target remains unverified. No waits or carrying-speed penalties have been added to force the target. Human readability and alternative-frame routes warrant further playtesting.

## Verification

Run from the project directory:

```sh
python3 game/relay/tests/run_tests.py
python3 game/relay/tests/run_tests.py --rendered
python3 game/tests/run_tests.py
```

- `test_rules.gd`: free switching, preserved fall/hidden coordinates, released-object gravity, invalid placements, tolerant plate, key retrieval semantics, small/large wheel contact, coherent recovery, narrow-slot collision, gate collision and throat interval bounds.
- `test_route.gd`: architecture-only traversal; explicitly opens gates to isolate movement. This is not the completion test.
- `test_playthrough.gd`: actual walking, jumping, grabbing, shrinking, enlarging, checked transfers, plate release/retrieval, docking, rotation and exit. It never sets success flags or teleports the player/key. Samples player/cargo penetration against actual solids throughout the route.
- `test_presentation.gd`: scene loading, first/third person, inspection freeze, all render bases, diagram and optional screenshots. Finale rendering uses a fixture; completion is established by the separate physical route test.

Rendered captures are written to `/tmp/folded-relay-*.png`. The existing SEAM campaign and presentation suites pass (160 and 32 checks respectively).

The HUD always shows the next state-dependent objective and current grab controls. H hints remain at the selected detail level across folds; resizing hints give explicit target scales, commit/pickup steps, plate retrieval and wrong-size cradle recovery.

Normal doorway half-widths are now 2.15 in Y/W; only the intentional sizing slot stays narrow in Y. Near doors, a carried-key clearance readout explains hidden-axis obstruction and locked mechanisms. See `../designs/DEMO_COMPARISON.md` for the Survey School comparison and rationale.
