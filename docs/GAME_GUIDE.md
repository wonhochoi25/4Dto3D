# The Folded Relay: final game guide

## Run and modes

Open `project.godot` with Godot 4.7 and press F5, or run `game/launch.command` on macOS. The common menu entry is `game/main.tscn`. **The Folded Relay** now loads `game/levels/projected_relay/projected_relay.tscn`. Open Q to inspect the three routes and click the connected route's letter, enter XZW to lock the hidden W phase of the conductor, then follow it and click when the copper trace meets both receiver terminals. **Learn with Pip** and **Bonus · The Missing Span** are described in [their route guide](TEAMMATE_LEVELS.md). The original four-station showcase described below remains available as the standalone `game/levels/relay/relay.tscn` scene.

Guided mode displays Pip's context-sensitive observations. H cycles from explanation to concrete actions and coordinates. It does not unlock actions, require inspection or authorize frame changes. Presentation mode starts with less guidance and exposes F1–F4 station snapshots. The pause-menu mode button changes assistance only; it preserves the current physical state. Pip can be independently enabled or muted in either mode.

The visual language is shared: blue/teal ship panels, copper key and route, turquoise openings, warm/cool 4D emitters, gold cradle, orange inactive contacts and green active contacts. The abandoned/modern material blend changes appearance only.

## Route

1. **Moving slice.** V opens the mathematical specimen. For the doorway, press 2 (XZW), move along W toward 3, then 1 (XYZ) and walk through. When initially facing forward, D increases W in XZW. F inspection and its hidden-axis ruler show why the doorway appears in another slice.
2. **Sizing station.** The key starts at X13 / Y0 / W3. Aim + T to carry near X18 / Y2.5 / W3, facing the cyan board. T puts it down; aim + G takes the resize grip. Walk toward the nearby board until size is about 0.55–0.65. G commits, aim + T carries. Back away to X18, return Y toward 0 and pass the slot at X22.
3. **Folded service loop.** Keep the small key. In XYZ, move Y toward −2.5; in XZW, move W toward 6.4. Face forward and pass the first opening at X28.5 into the turning pocket around X29.4. Return W toward 3, switch to XYZ, and strafe Y toward +2.5. Pass the second opening at X32 and return Y toward 0. Whole-key fit hints distinguish size and hidden-axis alignment.
4. **Contact crown.** Near X33, T puts down the key; aim + G, then aim at a distant wall slightly upward to enlarge toward 0.78–1.05. G commits; T carries. Around X36.4 / Y0 / W3, aim slightly down at the gold pad (X39), then T releases. Once docked, hold Right toward 45°. A/B hints and the diagram use the real contact state. U removes an undersized unpowered key. Once green, leave the key mounted, go around it via Y≈−2.4 to X42, return Y toward 0 and walk through the exit past X45.5.

C blends materials. The optional wall-gravity alcove is near X27.3 / Y4: put down the key, press 3 for XYW and −X gravity, then 1 to restore −Z. This exhibit is not a completion flag.

## Unified rules and controls

1 XYZ / 2 XZW / 3 XYW / 4 YZW everywhere with physical clearance. XYZ, XZW and YZW use −Z gravity; XYW uses −X. The player never teleports on a frame change, and a hidden coordinate cannot move. WASD is relative to camera yaw; mouse pitch does not permit flight. Space jumps from actual support; double-tap W sprints.

T carries at fixed size or puts down. G resizes or commits. Put down one grip before selecting the other. Resizing is an explicit physical-scale operation, distinct from changing slices. Released cargo keeps its gravity. Contact rotation preserves scale.

F inspects with simulation paused; drag orbits, wheel zooms, X toggles X-ray. V shows the same transformed tesseract as a plane intersection and a linear projection; all six rotation planes and the live 5×5 matrix are available. M shows live math; H asks Pip for more help. Esc or P opens the menu, B restores the station, R restarts the route.

Only in presentation mode: F1–F4 restore authored station snapshots and mark **PRESENTER PRESET** on screen; F8 toggles a clean view. O cycles normal, slow and instant interpolation. Presets are recovery/explanation tools, not evidence of an unassisted solution. The technical lab stays separate under its own menu option or `scenes/app.tscn` (F6).

## Forgiving receiver placement

Release the key roughly over the widened gold pad. In the two-contact levels, the capture region allows center offsets of ±2.2 X, ±1.4 Y, ±1.6 Z and ±1.8 W; it snaps to the receiver after checking the complete 4D path and player clearance. A roughly enlarged key (scale 0.78–1.05) fits automatically to 1.0. Smaller transport keys still need enlargement in the two-contact puzzles. Rotation and real contact geometry open their gates. Learn with Pip uses the courier to demonstrate hidden-axis transport, then asks players to complete a final resizing and delivery puzzle on their own.

## Saves and recovery

The pause menu saves a stable route state. **Continue saved route** beside the relevant level on the main menu loads it using the same schema in either mode. Leaving for the main menu, lab or next level also saves a stable state. A pending visual transition is cancelled at its source before leaving. Each teammate level uses its own namespaced save and validates its experience ID. Relay saves use a new versioned `user://folded_relay_v1.cfg` namespace; old tutorial/campaign saves are not loaded or deleted. Mid-transition saves are refused. An active resize grip saves its accepted size as fixed-size carry.

B restores a coherent player/frame/key/mechanism checkpoint. Mode changes do not reset progress or consume the key. Guided mode hides and ignores station preset shortcuts. Saved presenter states retain their preset marker.

## Presentation outline

Reserve 0:00–0:30 for the objective, 0:30–3:00 for pure mathematics, 3:00–5:30 for the route/exhibits, 5:30–7:00 for implementation detail and 7:00–7:45 for results/limitations, leaving 15 seconds of buffer. Rehearse this budget on the actual presentation machine; automated solution time excludes narration and exhibit exploration.

## Architecture and technical boundaries

- `game/runtime/`: standing movement, frame mapping, interaction, placement, saves and shared camera resources.
- `game/levels/relay/`: the single maintained layout, world state, completion and checkpoint policy.
- `game/frontend/`: mode selection and one game controller; `game/guidance/`: Pip's physical-state explanations.
- `game/presentation/`: orthonormal frame interpolation, specimen, hidden-axis ruler and contact diagrams.
- `game/rendering/`: the game slice renderer and common material palette.
- `scripts/core/math/slice_4d.gd` and `scripts/core/geometry/box_carver_4d.gd`: reusable algorithms extracted from the early campaigns. Core does not import game UI.

Intermediate geometry is actually sliced during the frame tween; physics is frozen until the checked endpoint is committed. A cyan cargo ghost is labeled as a projection of the accepted destination. Collision is swept 4D boxes, not the independent rigid-body/GJK/EPA laboratory engine.

Fixtures own Vector4 positions and 4D housing/emitter bounds. Geometry and collision use those bounds. A finite 4D influence sphere induces a slice radius `sqrt(radius² − hidden_distance²)`; derived Godot lights render the approximation. This is not full 4D radiative transfer. Emitters remain bright in X-ray and visible in XYW when the plane cuts their Z extent. Off-slice contact targets are labeled projected hints rather than fake physical dots.

Source-coordinate procedural materials, source-edge linear projection with a convex envelope, ordinary alpha-sorting limitations and 4×4 linear / 5×5 affine / 3×4 projection matrices are explained in the exhibits. Native projected-3D physics remains a separately labeled developer lab experiment.

Run `python3 game/tests/run_tests.py` and optionally `--rendered`; captures go to `.godot/showcase-*.png` and `.godot/teammate-*.png`. `python3 tools/audit_resources.py` checks the maintained resource graph. Earlier designs are preserved in `docs/history/` and the pre-cleanup Git tag.
