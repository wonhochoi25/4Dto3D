# Folded Relay — four-station presentation showcase

This is the shortened, presentation-oriented version. The basic movement lesson and intermediate pressure-plate errand are omitted; the useful doorway reveal is folded into the animated-slice exhibit. The original twelve-fold game remains at `game/relay/folded_relay.tscn`.

## Run

Open `project.godot` in Godot, open **`game/showcase/presentation_relay.tscn`**, and press **F6**. Alternatively press F5 and select **Presentation showcase · four exhibits**, or double-click `game/showcase/launch.command` on macOS. Press Enter to begin.

The menu has F1–F4 station buttons. These restore authored recovery snapshots and display **PRESENTER PRESET**; they are intended for rehearsal, questions and recovery. R starts the continuous playable route again. B restores the latest local station checkpoint including the key and mechanism state.

## Four exhibits and a reliable walkthrough

### 1. Moving slices and projection comparison

Press V to open the specimen. Both views use the same transformed tesseract. The left intersects it with a W-plane; the right linearly projects all 16 vertices and 32 source edges, with a translucent convex envelope. Move the W-offset slider to make the slice disappear while the projection remains. The plane picker supports all six 4D rotation planes. Play/pause rotates the selected plane. The matrix button shows the actual 5×5 affine matrix used for both views.

Close with V. At the initial forward-facing camera, press 2 (XZW), hold D until W is about 3, press 1 (XYZ), then hold W to pass the first doorway. F enters paused inspection; left drag orbits, wheel zooms, X toggles X-ray. The hidden-axis ruler shows the current plane and the full key extent. M exposes the live frame vectors and geometry statistics.

### 2. Key, sizing board and slot

The copper key starts at X13, Y0, W3. Get close, aim at it and T to carry. Carry to approximately X18, then strafe toward Y2.5, where the cyan sizing board is on the end wall.

T puts the key down. Aim at it, G starts resizing. Look toward the nearby board and walk closer: KEY SIZE should fall. At 0.55–0.65, G commits; aim at the key and T carries it again. Back away to X18 before turning, return to Y≈0, and carry through the turquoise slot at X22. Keep W≈3. The live fit prompt distinguishes too-large cargo from alignment problems.

T preserves size. G changes the real uniform scale by maintaining apparent size against scene geometry. Changing dimensions alone never shrinks the key.

### 3. Folded service loop, materials and optional wall gravity

Two offset bulkheads now form a short service loop, borrowing the full Relay's dimension-changing turns. Keep the small key carried and face forward while strafing:

1. Use XYZ to move Y toward −2.5, then XZW to move W toward 6.4.
2. Walk through the first opening (X28.5), continuing into the pocket around X29.4.
3. In XZW, return W toward 3. Switch to XYZ and strafe Y toward +2.5.
4. Pass the second opening at X32, then return Y toward 0 for the final bay.

The key remains small throughout. These are physical passages, not required-keypress flags. The HUD and hidden-axis ruler show the active aperture's whole-key clearance.

In the bay beyond the slot, C smoothly blends the reused abandoned/modern ship materials. It changes appearance, not collision or coordinates. For the clearest material comparison use first person, or switch X-ray off in inspection.

For the optional gravity moment, set down the key in the central lane. Walk to X≈27.3, then Y≈4. Press 3 (XYW); the down direction becomes −X and the brass support wall becomes a floor. Press 1 to restore −Z, return to Y≈0, and retrieve the key. B recovers the station if disoriented. This is an exhibit, not a condition for opening the exit.

### 4. Contact crown

Carry the small key to the final bay at X33. Put down with T, aim at the key and G, then aim at a distant wall slightly upward to clear the floor. Enlarge to about 0.95–1.05. G commits; T carries again.

Stand around X36.4, Y0, W3, aim slightly down toward the gold pad at X39, and T releases into the cradle. Projected A/B callouts mark both contact targets even when the current slice misses them; leader lines and “outside slice” labels distinguish these hints from physical geometry. Both callouts turn green when their real contacts activate. Once docked, hold Right toward 45°. The live XW diagram and lamps use the same scale/angle as the contact calculation. A too-small key can be unseated with U and resized locally.

Once both contacts light, leave the key mounted. Strafe around it using Y≈−2.4, walk to X42, return toward Y0, then walk through the shutter past X45.5. The relay is restored.

## Controls

| Input | Action |
| --- | --- |
| WASD / mouse | Grounded movement / first-person look |
| Space / double-tap W | Jump / sprint |
| 1 / 2 / 3 / 4 | XYZ / XZW / XYW / YZW; checked animated change |
| F / drag / wheel | Inspection / orbit / zoom |
| X | Toggle X-ray during inspection |
| T / G | Fixed-size carry / perspective resize; press same key to release or commit |
| Left / right arrows / U | Turn mounted key / remove unpowered key |
| V | Slice-versus-projection specimen, with cursor controls |
| C / M / H | Material blend / live math / extra handling help |
| O | Cycle normal (0.9 s), slow (2.6 s), instant frame changes |
| P or Escape | Pause/presenter menu |
| F1–F4 | Restore labeled presentation station snapshots |
| B / R | Recover station / restart continuous route |
| F8 | Clean audience view; press again to recover HUD |

## Suggested eight-minute presentation

| Time | Content |
| --- | --- |
| 0:00–0:30 | State the 4D exploration problem and relay objective |
| 0:30–3:00 | Pure math: 4D rotations, 5×5 affine transforms, hyperplane intersection and 3×4 projection |
| 3:00–5:30 | Four exhibits, using slow transitions and pauses for explanation |
| 5:30–7:00 | Explain frame interpolation, full-volume collision and geometric contacts using M/V |
| 7:00–7:45 | Validation, division of work, limitations and what was learned |
| 7:45–8:00 | Buffer and final view |

This is a rehearsal budget, not measured human presentation time. The scripted physical solution takes about **23.2 simulated seconds** of movement/handling, excluding visual transitions, narration, specimen use, the optional gravity exhibit and the real-time wheel hold. It establishes reachability, not the length of a polished presentation. There are no forced waits to fill the budget.

## Technical boundaries

- `frame_tween.gd` builds positively oriented orthonormal 4D frames and decomposes their relative rotation into Givens rotations. Every intermediate sample stays orthonormal. The hidden normal can have a negative sign; ±n defines the same plane.
- Room solids and cargo are genuinely intersected with the intermediate plane through the unchanged player position. The renderer reuses hull nodes instead of instantiating the entire level each frame.
- A frame request first checks the destination player body and cargo transfer. Physics remains at the source during the visual tween, then commits the accepted endpoint atomically. The cyan cargo ghost is explicitly a **projection of the checked destination**, not an intermediate physical motion simulation.
- Simulation freezes in inspection, specimen mode, pause and frame transitions. Gravity is supported at the four endpoint frames; arbitrary continuously rotated gravity/collision is not implemented.
- The world reuses the Relay movement/grab/placement APIs. Its constructor accepts the shorter layout and cradle position; the existing Relay defaults and route still pass their tests.
- Appearance uses a dedicated source-coordinate shader for paneled alloy walls, anti-slip floor slabs, ceiling vents, machinery, brass and emissive trim. Its aged/modern blend carries forward the teammate material-exhibit idea. Mesh CUSTOM0 carries source 4D coordinates with a fixed Y/Z permutation for the Y-up material convention. Brushed copper engraving and a luminous key core use a separate finish. Four warm/cool 4D service fixtures, limited local shadows and ambient fill provide depth; no bloom dependency. Housings have real 4D collision bounds and emitters span Z from 0.4 to 5.4, so normal XYW slices also reveal their bodies. All room illumination proxies derive from these 4D fixtures; there are no free-standing directional room lights. Ambient fill is an environment setting, and the isolated specimen view retains its own studio lighting. Specimen views use studio lighting and circular instrument plinths. Transparent inspection retains ordinary alpha-sorting limitations.
- The specimen renders a source-edge projection and convex envelope, not every interior projected 4D face or a 4D perspective camera. It has no colliders. General GJK/EPA rigid-body physics and native Godot projected-3D physics are separate lab experiments, not the motor used here.
- Contact tests inverse-rotate probes into key space: `max(abs(W*sin(angle)), abs(W*cos(angle))) <= scale + tolerance`. Scale stays fixed while turning.

## Verification

From the project folder:

```sh
python3 game/showcase/tests/run_tests.py
python3 game/showcase/tests/run_tests.py --rendered
python3 game/relay/tests/run_tests.py
python3 game/tests/run_tests.py
```

The showcase world suite checks 16 endpoint pairs over intermediate samples, physics freeze and atomic commit/cancellation, carried transfers, blocked requests, safe station presets, wall-gravity support and the continuous physical key-to-exit solution. The solution uses actual movement, grabbing, resizing and contact activation, without bookmarks or direct success flags. Fixtures for isolated tests are labeled separately.

Presentation tests exercise menu controls, the specimen's vanishing slice, six rotation planes, live matrix values, materials, gravity, inspection, presets, clean view and contact-state rendering. Rendered screenshots are saved to `/tmp/showcase-*.png`.

Measured CPU room-view rebuilds during a rendered transition were typically around 5–7 ms after the lighting and folded-passage additions on this machine. This is not an end-to-end GPU benchmark or a guaranteed projector frame rate. Rehearse on the actual presentation setup.

All work remains local; no commit or push was made for this implementation.

## 4D light representation

`light_4d.gd` owns each source's Vector4 position, 4D housing/emitter extents, color, energy and finite influence radius. Fixture geometry is intersected by the same hyperplane routine as walls and the key. A light body correctly disappears when a slice misses it; its influence can still intersect the slice, just as illumination extends beyond a visible fixture.

For a unit plane normal n and hidden distance d, the 4D influence sphere's 3D section has radius `sqrt(radius² − d²)`. The light's visible position comes from the current basis rows, and its energy attenuates with hidden distance. Godot OmniLight3D nodes are derived render proxies for these sections. This is a practical slice-lighting approximation, not a full 4D radiative-transfer or shadow-tracing solver. Fixture shapes, collision bounds and light parameters remain defined in four dimensions.
