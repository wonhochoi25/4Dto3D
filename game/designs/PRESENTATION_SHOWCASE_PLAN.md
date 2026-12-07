# The Folded Relay: presentation showcase plan

**Status:** original six-station proposal, superseded for implementation by the four-station cut below.

**Purpose:** an eight-minute class presentation followed by two minutes of questions. Show what the team learned, explain the graphics implementation, and demonstrate it through a small playable game.

**Basis:** the current Folded Relay, Learn with Pip (`levels/survey_school.tscn`), The Missing Span (`hybrid/missing_span.tscn`), and the existing technical lab.

## Implemented four-station cut

Following the request to reserve more time for pure mathematics, the separate movement tutorial and intermediate pressure plate were cut. The doorway reveal is now part of the moving-slice/specimen exhibit. The implementation is `game/showcase/presentation_relay.tscn`; launch and rehearsal instructions are in `game/showcase/README.md`.

The four retained stations are: (1) animated slices and projection comparison, (2) key resizing and the deliberate slot, (3) procedural materials and optional wall gravity, (4) enlargement, docking and geometric contact rotation. They form a shorter continuous route, with labeled presenter snapshots for each station. Frame changes support normal/slow/instant visual transitions; simulation uses checked endpoint states. The math specimen adds all six rotation planes and a live 5×5 matrix display.

The new rehearsal budget reserves 2.5 minutes for pure mathematics before a 2.5-minute live demonstration. The schedule and six-station details below remain the design history, not the final implemented scope. Optional rigid-body physics, a complete procedural editor and projection echoes were not added to the main route.

## 1. Change the success criterion

The showcase succeeds when the audience can see and explain three relationships:

1. A single persistent 4D world produces different 3D slices; switching dimensions does not teleport the player.
2. Transforming or slicing a 4D object changes what is visible, while physical clearance depends on the full object.
3. One coherent rendering and interaction pipeline supports exploration, inspection, procedural appearance and a working geometric mechanism.

The player will restore a relay with one copper key. That gives the demonstration a purpose and a visible ending, but solving a difficult puzzle is no longer the priority. The audience should see the effect before hearing a long explanation of it.

Replace the twelve-crossing route with a short, connected exhibition annex containing six demonstration stations. Preserve the broad narrative—discover W, manipulate the key, activate the relay—but remove repeated alignment work and most stairs. **Do not require twelve switches or a two-to-three-minute known-solution puzzle.** Those were goals for the earlier gameplay version, not useful constraints for this presentation.

Keep the current longer Folded Relay available as a separate scene. Develop the presentation version alongside it, reusing shared mechanics and assets. The proposed scene is `game/showcase/presentation_relay.tscn`; this path is a plan, not an existing file.

## 2. An eight-minute run of show

| Presentation time | What the team does | What the audience learns |
| --- | --- | --- |
| 0:00–0:45 | State the question: how do you explore a four-dimensional space on a 3D display? Show the relay and its copper key. | A concrete objective and the meaning of the extra coordinate |
| 0:45–2:15 | Explain the pipeline with one diagram: 4D geometry → transforms → slice/projection → 3D mesh → Godot camera. | What the team implemented and what Godot supplies |
| 2:15–5:45 | Play the six-station showcase below. Short technical captions appear only when requested. | Working evidence for the claims |
| 5:45–7:00 | Revisit two frozen views: animated slice interpolation and full-4D clearance/contact calculations. | The main algorithms and design tradeoffs |
| 7:00–7:45 | Show validation, limitations, contributions and what the team learned. | Honest scope and engineering evidence |
| 7:45–8:00 | Buffer and final relay view. | A clean finish without rushing |
| Following 2 minutes | Questions; use saved station presets to revisit details. | Inspectable implementation rather than another long playthrough |

The live route has a **210-second budget**, including short explanations and deliberate pauses for the audience. This is a rehearsal target, not measured performance. A few quiet seconds to perceive a transition are useful; walking through empty corridors to consume time is not.

## 3. The playable route: six technical stations

All stations are in one maintenance annex with recognizable sightlines. The first view shows the final relay behind protective architecture. Copper traces lead through the exhibits and back toward it. Each station has one large action prompt, one obvious target and an optional technical overlay. Normal play never requires opening the editor or typing a matrix.

### Station 1 — A direction you cannot currently walk (30 seconds)

**Action:** approach a divider with an opening outside the starting W band. Enter inspection, demonstrate the hidden-axis ruler, animate XYZ → XZW, walk a short distance along W, then return to XYZ and pass through.

**Visible result:** the wall continuously changes cross-section during the transition; the opening appears as the slice reaches it. Coordinate readouts confirm that pressing the frame button leaves the player's X/Y/Z/W unchanged. Walking changes W only once W is available.

**Technical overlay:** the three basis rows and hidden normal, with the changing components highlighted. Keep the 4×4 frame matrix collapsed until requested.

**Readability:** use a broad opening and a broad valid W interval. A ghost outline marks the goal band explicitly as a preview. This station teaches slicing; it does not test precise cargo placement.

### Station 2 — One object, two ways to view it (30 seconds)

**Action:** stop at a specimen pedestal. A side-by-side exhibit shows a slice of a rotating tesseract and a linear projection of the same source geometry. Scrub a short XW rotation or use a prepared playback.

**Visible result:** slicing changes the intersection shape and can lose the object entirely; projection retains contributions from the whole object, with overlapping vertices/edges. A small model-space orientation diagram tracks the same rotation.

**Technical overlay:** `slice: n·(v − p) = 0` versus `projection: q = P v`. Label the projection **linear**, not perspective. Show 16 vertices and 32 edges for the tesseract when the explanation is enabled.

This comparison is an exhibit, not a new collision mode for the player. The room remains slice-based. Do not silently replace the walkthrough with projected-solid physics.

### Station 3 — W changes appearance; scale changes fit (45 seconds)

**Action:** acquire the copper key using T. Change its viewing slice to show that its cross-section is not its full volume. Put it down and use G at an explicit sizing board to reduce it into a marked acceptable range. Commit and carry through one deliberate cargo slot.

**Visible result:** a target outline turns green when the actual key fits. A nearby diagram shows the key's full hidden-axis interval and the opening's usable center band. The scale gauge visibly changes only during explicit resizing, not merely because of a frame switch.

**Technical overlay:** explain apparent-size preservation and full 4D swept collision. Show a successful transfer and, optionally, a blocked preview before the transfer occurs.

**Readability:** borrow Missing Span's sizing bench and matching aperture outline. Keep a wall close enough for reliable shrinking, and leave wide turning space on both sides. Show the exact sequence: `T down → aim + G → move toward board → G commit → aim + T`.

### Station 4 — A different floor and a living surface (35 seconds)

**Action:** set down the key in a stable rack. Switch to XYW to demonstrate −X gravity in a shallow, safe alcove; walk a short distance on the former wall, then return. On a specimen panel beside it, scrub between the teammate's abandoned and modern material treatments.

**Visible result:** a wall becomes a support surface; the standing player and camera reorient coherently. The material exhibit reveals panel seams, corrosion/growth and equipment styling.

**Technical overlay:** distinguish two controls: **slice orientation** and **appearance blend**. Show that a material change alone does not change collision or move the player.

The grounded alcove is new authored geometry; it is not already validated by the existing XYZ/XZW route. Give it a catch floor, obvious support and a local recovery preset. Use one gravity demonstration, not repeated wall-walking during key transport.

Do not impose a narrative claim that W is time. The abandoned/modern blend is an artistic presentation built on the available shaders, not a physical interpretation of all four dimensions.

### Station 5 — Reuse the key; make the hidden collision visible (30 seconds)

**Action:** retrieve the key and release it roughly on a violet plate. The service gate opens and stays open. Pick it up again and take the short path to the final bay.

**Visible result:** the plate lights and the latch changes state. An optional translucent capture volume shows why off-center placement is accepted. Door clearance indicators explain any hidden-axis obstruction without requiring trial-and-error resizing.

**Technical overlay:** the plate checks a geometric region in four coordinates. It does not change mass or use a weight threshold. The same key identity persists through all stations.

The intermediate gate should frame the final relay, making this event a visible payoff rather than an arbitrary extra errand.

### Station 6 — Rotate a 4D object to complete the relay (40 seconds)

**Action:** enlarge the key at an obvious distant sizing surface, dock it in the gold cradle, and rotate in XW. Pause near the successful angle, then walk through the open exit.

**Visible result:** the rendered 3D cross-section changes while the physical scale remains fixed. Two contact lamps turn green when the actual rotated tesseract reaches both probes. The relay lights and the exit opens.

**Technical overlay:** show the live XW diagram and inverse-rotation contact calculation. Label physical size, rotation angle and contact state. At scale near 1, the useful angle is around 45°; it is a range determined by geometry, not an exact-angle password.

Allow wrong-size recovery with U. A clear cradle gauge and local retry preset prevent one manipulation mistake from consuming the presentation.

## 4. Animated dimension changes: implementation direction

### What is already available

The shared slice view exposes `begin_visual_transition`, `set_visual_transition_amount` and `visual_basis`. Its world adapter supplies interpolated bases. Survey School already uses these to blend a particular pair of gameplay views and couples them to appearance transitions. This is a strong prototype, **not a ready-made solution for Relay's four gravity-aligned frames**.

### Proposed visual algorithm

Represent the frame with three orthonormal visible rows plus a unit hidden normal. Rotate this complete orthonormal 4D frame continuously between endpoint orientations. At animation parameter t:

1. Evaluate a valid orthonormal intermediate frame, with shared-axis directions preserved where appropriate.
2. Put the slicing hyperplane through the unchanged player position: `n(t)·(v − player) = 0`.
3. Intersect each relevant 4D polytope's edges with that plane, deduplicate intersection points, and express them in the three visible rows.
4. Reconstruct and render the 3D section mesh, with source-coordinate material data where supported.
5. Animate the camera's gravity alignment separately but in sync, so camera roll does not disguise the actual change of slice.

Do not linearly interpolate arbitrary matrix entries and assume the result stays orthonormal. The four endpoint frames need a consistent sign/orientation convention; every supported directed pair must finish with the intended axis signs. Prefer tested plane rotations for the authored transitions before generalizing all frame pairs. A 3D camera quaternion alone cannot express the rotating 4D hyperplane.

Start with a 0.8-second eased transition. Offer a slow 2–3-second replay/scrub in inspection and an instant option. Use one animation parameter for the slice, diagram, labels and camera timing. Text must distinguish FROM, TO and intermediate visualization rather than prematurely announcing the destination axes.

### Simulation and input policy

For the presentation version, the tween is an **inspection of intermediate geometry**, not continuous gameplay through arbitrary rotated collision frames.

- Validate the destination player collider and complete cargo transfer first. A blocked request shows the reason and does not start a fake successful animation.
- Freeze player, cargo, mechanisms and gravity during the visual transition. Disable grabs, deliveries and further frame requests until it completes; Escape remains available.
- Keep authoritative gameplay at the source until an atomic destination commit. The accepted destination and cargo pose are cached, then applied together after the tween.
- Keep the cargo's source physical pose during the intermediate slice replay. If its accepted endpoint carry pose differs, make the checked repositioning legible with a labeled transfer preview; do not imply that an arbitrary visual morph is a collision-validated motion path.
- On cancellation or recovery, return to a coherent endpoint state. Never leave physics using an intermediate visual matrix.
- For XYW, explain that down becomes −X at the endpoint. Continuous arbitrary gravity during the tween is outside this proposal.

This policy is deliberately simple to explain: intermediate slices are geometrically meaningful; interactive collision is implemented at validated endpoints. The presentation should state that distinction candidly.

## 5. How much of the technical lab to include

Include as many **distinct, explainable effects** as the time allows. Do not expose every slider as a mandatory game mechanic.

| Feature | Presentation role | Existing basis | Needed work |
| --- | --- | --- | --- |
| Actual 4D slicing | Main route | Slice utilities and solid hull renderer | Animated sections for room geometry and overlays |
| Animated frame interpolation | Main visual highlight | Shared slice view / Survey School | Four-frame adapter, endpoint checks, synchronization and tests |
| Six-plane 4D rotation and homogeneous transforms | Specimen exhibit and finale | Core Transform4D / procedural lab | Curated preset and concise matrix overlay |
| Linear projection versus slice | Side-by-side specimen | Playground / Projection Echo Lab | Same-source comparison view, labels and shared time |
| Perspective resize and checked carry | Main route | Shared grab controller, Missing Span and Relay | Physical sizing stations and reliable presentation poses |
| Grounded wall gravity | One short alcove | SEAM frame and movement model | Safe support geometry and camera transition |
| Procedural materials / source-coordinate detail | Exhibit plus room appearance | Survey School and material experiments | Map shader coordinate inputs correctly; curate a small palette |
| Transparent inspection, orbit, hidden-axis ruler | Available throughout | Existing survey/inspection demos | Unified controls and cargo-aware interval display |
| Plate and geometric contact wheel | Main payoff | Relay and Missing Span | Presentation lighting, gauges and event feedback |
| Ghost projection echoes / trajectory previews | Optional exhibit toggle | Projection Echo Lab | Label the preview as nonphysical; keep visual clutter low |
| Parametric animation, scene hierarchy, timeline | Optional question-time preset | Procedural lab | Curated recording; no formula typing during the main demo |
| General 4D rigid-body collision/response | Optional separate physics exhibit | Core physics sandbox | Select a reproducible existing experiment; profile and verify it independently |

The general 4D physics engine, Relay's swept-box motor and the native Godot 3D projected-physics demo are **different systems**. Do not claim the game uses GJK/EPA rigid-body dynamics simply because those modules exist in the repository. The 3D projected demo uses colliders derived from projected solids; Relay retains full 4D box constraints. If shown, label each exhibit with its actual simulation model.

Technical accuracy for the slides: a 4D linear rotation is 4×4; a 4D affine transform including translation uses the existing **5×5 homogeneous representation**. A linear map from 4D to 3D is 3×4. Slice intersection is a geometric operation, not simply deleting a matrix row or column. Godot still performs the final 3D camera rendering.

## 6. Presenter controls and audience interface

Add a clearly labeled **Presentation mode** with six station bookmarks, restart-station, pause, slow transition replay, technical overlays and a clean audience view. Bookmarks restore authored snapshots including player frame, key identity/pose/scale, grip and mechanism state. They are presenter tools, not a claimed player solution.

Normal play keeps continuous movement and free endpoint frame requests wherever clearance permits. On-screen prompts use the same key map across the showcase: 1 XYZ, 2 XZW, 3 XYW, 4 YZW; T carry/release; G resize/commit; F inspect; arrows turn the docked wheel. The exact overlay/bookmark shortcuts should be chosen after checking for input conflicts.

Borrow Pip's short contextual observations, but use text rather than promising voice acting. Prefer one observation per station, triggered by what actually happened. Keep the base HUD small: next action, active frame, key size, and blocked reason. Detailed matrices and coordinate tables appear only when requested. Size/color never carries meaning alone: every gate and fit indicator has a label or shape cue.

A technical overlay should answer one question at a time. Four panels of matrices, full HUD coordinates and a giant tutorial card would obscure the effect being demonstrated.

## 7. Visual direction and performance

Use the teammate's ship identity as the main setting: clean panel seams, worn surfaces in the specimen bay, brass machinery, restrained cyan service lights. Keep copper for the key/path and green for successful mechanisms. Preserve quiet, uncluttered cargo turning spaces. Growth and furniture are decoration only where they do not conceal a playable opening.

Appearance must be anchored coherently. Survey School's room shader expects 4D coordinates in CUSTOM0; assigning it directly to a BoxMesh without those attributes will not reproduce the material correctly. Adapt the mesh/material-data path or use a consciously view-space material with that limitation stated.

During slice interpolation, previously invisible room surfaces become candidates. Cull using the full nearby 4D volumes and transition envelope, not only the source/destination slices. Reuse mesh nodes and cached topology where possible; avoid recreating the entire level each tween frame. Use stable epsilon rules for grazing vertices/edges and finite fallback handling for degenerate sections.

Target 60 fps on the presentation machine, with a measured 30 fps floor during the heaviest exhibit. Report actual measurements later. Compatibility rendering should remain a fallback; do not depend on a particular GPU effect for understanding the demonstration. Transparency is an explanatory overlay and may show sorting artifacts; it is not a claim of order-independent rendering.

## 8. Implementation order after approval

1. **Build the short route and presenter bookmarks.** Use current appearance first. Verify all six starts and the ending, including recovery after resizing or docking.
2. **Integrate the slice animation.** Start with the primary XYZ/XZW pair, then validate every allowed endpoint pair and the wall-gravity transition. Show source/destination cargo poses honestly.
3. **Add the specimen comparison and live diagrams.** Slice/projection must use the same source model and transform time. Contact lamps must use the same physical state as the diagram.
4. **Add physical sizing/expansion stations and Pip prompts.** Remove ambiguity before adding decorative detail.
5. **Curate existing materials and one optional technical exhibit.** Keep experiments isolated where their simulation semantics differ.
6. **Rehearse the entire eight minutes on the actual machine.** Trim optional content before increasing speed or reducing explanation. Capture a backup demonstration video only after the final build is stable.

### Completion checks

- A live run visits all six stations and reaches the exit with one persistent key.
- Switching leaves all player coordinates unchanged; movement cannot drift along the hidden coordinate.
- Transition frames remain orthonormal; endpoint geometry and axis signs match normal rendering. Identity, reverse, mid-transition pause/cancel and repeated requests are tested.
- Simulation freezes during transition/inspection; no jump-reset exploit, remote plate activation or unchecked cargo teleport occurs.
- Ordinary doorways tolerate transport offsets. The intended size restriction is obvious and exposes whole-key hidden-axis clearance.
- A beginner can distinguish T and G after the first sizing station. The key sequence can be recovered locally without restarting the presentation.
- Main-route materials, projection exhibit and general physics demonstrations have correctly labeled coordinate/simulation semantics.
- The route fits its 210-second demonstration budget at comfortable narration speed. Performance and display readability are measured at projector resolution.
- A backup recording and tested station bookmarks are available; neither is passed off as an unassisted live solution.

## 9. Proposed scope to approve

The recommended first implementation includes all six stations, true interpolated slices, one slice/projection comparison, the key/plate/wheel sequence, one wall-gravity alcove, curated procedural materials, coherent guidance and presenter recovery controls.

Full procedural editing, a gallery of every polytope, arbitrary continuous gameplay basis rotation, live shader authoring, and a complete rigid-body physics puzzle remain optional lab exhibits for questions. Trying to make all of them mandatory would leave too little time to explain the technical work clearly.

The showcase should feel like a small working machine whose behavior reveals the mathematics. That is a stronger presentation than either a long difficult level or a collection of unrelated effects.
