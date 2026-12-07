# The Folded Relay

**Concept proposal for review — no gameplay implementation**

**Date:** December 6, 2026

**Working project:** SEAM / 4Dto3D

## 1. Recommendation

Build one continuous, enclosed observatory maintenance level: **The Folded Relay**. The player restores a disconnected relay by carrying a copper tesseract through a folded service route, shrinking it to clear a passage, enlarging it again, using it to activate a plate, and finally rotating it in XW to bridge two contacts.

Use four connected sections, each containing three spatial problems. They should feel like parts of one machine, not twelve numbered tutorial rooms. A glass-walled view of the final relay near the entrance establishes the destination; service tunnels and visible cables explain why the route bends away from it.

**The central rule changes:** the player may request any of the four coordinate systems anywhere. Stations become landmarks and checkpoint locations, not permission switches. Architecture, standing clearance, gravity, object size, and actual circuit state determine what is possible.

Targets:

- **Known solution:** 140–175 seconds of active play, including normal aiming and handling, with roughly 12–16 frame changes. This is a design estimate, not a measured completion time.
- **First successful attempt:** approximately 8–15 minutes, with unlimited inspection and optional hints. This needs human playtesting.
- **Minimum required changes:** design the route for at least **12**, independent of which frames a player prefers. Section 5 specifies how to justify this geometrically and what must be checked before claiming the guarantee.
- **Complexity:** combine familiar mechanics in new relationships; avoid precision placement, mandatory camera toggles, key-code memorization, forced waits, and a second inventory item.
- **Scope:** one hero object, one intermediate plate, one final two-contact device, four recovery checkpoints, no enemies or timers.

This is an intermediate capstone for someone who has already played the introductory chambers or Survey School, not a replacement first tutorial.

The design is intentionally ambitious, but its complexity comes from planning and spatial recombination. Adding every available experimental control would make it harder to understand without making it more interesting.

## 2. What “free dimension switching” means

Here, “change level” is interpreted as **change the active coordinate system**, not load a different scene.

### Player rules

1. All four systems are available from the start: **1 XYZ, 2 XZW, 3 XYW, 4 YZW**, following SEAM's existing order. Show names beside keys; the older hybrid demos use a different order.
2. A frame change preserves the player's exact X/Y/Z/W position. It changes the movable axes, hidden axis, camera orientation, and gravity according to the table below. No W-layer teleporting.
3. Requests work while walking, standing, carrying, inspecting, or airborne. There are no authorization pads, charges, unlockable frame buttons, or required spots.
4. A change can fail if the reoriented player body or a checked cargo transfer would intersect a solid. Preview the offending volume and say **“Not enough clearance”**, never **“Find a station.”** Generous clearings should make this uncommon.
5. A hidden coordinate cannot drift from gravity or player movement. Ordinary traversal changes it only after it becomes visible.
6. Inspecting freezes player, cargo, and mechanism simulation. The player may change frames and orbit; returning resumes from the same physical position. Inspection is never required for an objective flag.
7. A frame change must not create a jump impulse, replenish jump eligibility, or reset falling velocity as a way to hover. Grounding comes from support geometry. Velocity handling needs a consistent 4D projection policy before free airborne switching is enabled.

### Gravity: use one predictable rule for this level

Use SEAM's existing **priority gravity**, not selectable gravity during the canonical level. Selectable gravity remains a separate sandbox experiment, because it would substantially expand both shortcut possibilities and the control burden.

| Key | System | Down | Horizontal movement | Frozen |
| --- | --- | --- | --- | --- |
| 1 | XYZ | −Z | X/Y | W |
| 2 | XZW | −Z | X/W | Y |
| 3 | XYW | −X | Y/W | Z |
| 4 | YZW | −Z | Y/W | X |

Changing to XYW turns an X wall into a floor and preserves the player's earned Z height. Returning to a Z-containing frame restores Z gravity. The same physical surface keeps its axis color when it becomes a wall or floor.

**Do not borrow the hybrid demo's Y-up flying assumptions.** SEAM has a 1.7-unit standing collider; its current movement is 4.5 units/s walking, 7.2 sprinting, with gravity 18 and jump impulse 6.1. The ideal ballistic jump rise is only about 1.03 units. Larger climbs need several ledges, a route under another gravity direction, or a drop—not an impossible single jump.

### Cargo rules

The hero is one uniformly scaled tesseract. Its scale and actual 4D pose are authoritative; a different-looking slice does not by itself shrink it or change its mass.

- **T: fixed-size carry/release.** Carrying preserves size. Across a frame change, use the newer collision-checked transfer from the old object pose to the new carry pose. A clear destination alone is insufficient; the entire transfer must be clear. The player is never translated to accommodate the object.
- **G: perspective-resize grip/release.** Moving or aiming relative to surfaces changes the object's physical uniform scale while retaining its apparent size. This is an explicit resizing tool, distinct from changing the slice.
- If a frame is requested during resizing, commit the last accepted size, convert to fixed-size carry, and attempt the checked transfer. If that transfer fails, preserve the old pose and frame and explain the obstruction. This convenient handoff is **new integration work**; currently the shared grab controller rejects switching during resize.
- While carried, the object uses the accepted carry pose; on release, it keeps the gravity axis of that pose. It does not move merely because the player later looks through another frame.
- Rotation is available only when docked at the final wheel. No arbitrary handheld rotation in this version.
- No weight thresholds, mass-changing puzzles, throwing challenges, or momentum-based deliveries.

Use one coherent control legend in this scene: WASD/mouse/Space and double-tap sprint for locomotion, 1–4 for frames, T for carry/release, G for resize/release, arrows for the nearby mounted wheel, F for inspection, H for hints, B for section recovery, and Escape for pause. G does not cycle gravity in this authored level. Keep pickup and wheel-use reach local (approximately 2.5–3 units); do not inherit the experimental grab controller's 24-unit carry pickup reach. A key seen through a distant inspection view is not remotely interactable.

Do not mix three different existing carry behaviors silently: chamber four's rigid 4D tether, SEAM's attachment reanchoring, and the new grab controller's checked transfer are different. **This proposal chooses checked transfer**, with visible feedback and broad clearance. Preserve the original demo scenes as they are.

## 3. The physical and visual premise

The player enters a maintenance annex beside a broken observatory relay. Through a protected window, they can see an empty cradle, two dark contact lamps, and the exit shutter. A copper service line runs away from the relay into the walls.

The route follows that line through four architectural identities:

| Section | Visual identity | Main question | Reward |
| --- | --- | --- | --- |
| A. The Split Approach | Blue stone, exposed axis-colored ribs | Which direction am I unable to move in? | Reach the workshop and acquire the conductor |
| B. The Needleworks | Turquoise sizing frames, brass-edged slots | How do I transport an object through a route I can fit through? | Deliver the small conductor to the expansion bay |
| C. The Return Bus | Amber service galleries, violet plate, overhead cables | Why must I undo the resize, but keep my spatial progress? | Activate the service circuit and reopen the route with the same object |
| D. The Contact Crown | Pale crystal, copper cradle, two warm lamps | How can rotation reach what size alone cannot? | Bridge the circuit and traverse the now-open exit route |

Each section contains three connected spatial beats. Short transfer passages separate their larger spaces; no loading screens. Show occasional views back into earlier spaces at different heights or slices to make the architecture feel connected.

**Closed in four dimensions:** a wall that only bounds the visible XYZ room is not enough. Shells, bulkheads, and closed shutters must occupy the relevant Y/Z/W extents too. Prevent walking around the level through W by construction, not invisible mode locks.

Use marks with meanings that remain stable:

- Axis colors identify physical axes, not “correct routes.”
- Turquoise/brass aperture bands show usable spatial ranges, not permission to switch.
- Copper identifies the conductor and circuit path.
- Violet is an unpowered plate; green is activated.
- Ghost outlines are explicitly previews; the actual solids remain the collision authority.
- The material lab contributes authored stone/crystal/fiber treatments. Its full editing UI is not part of the puzzle.

## 4. The complete intended journey

The following is a **12-change reference route**, not a script the game requires the player to follow. A different solution using different frames is valid. Each beat also satisfies the geometric constraints in section 5; a nominal XYZ→XZW annotation alone does not prove that switch is necessary.

### A. The Split Approach — discovery and reorientation

**A1 / The seam behind the wall — XYZ → XZW**

The front divider appears closed in XYZ. An inclined side passage first requires travel in X/Y and several small Z steps. Its far corner exposes a W service stripe. Switching to XZW allows continuous W travel to the opening's band. The turn is generous enough to experiment before, on, or after the stripe.

The player learns the difference between exposing W and actually moving along it. The inspection ruler shows the doorway band, but it is also discoverable by following the rail and watching the wall section change.

**A2 / The wall-side balcony — XZW → XYW**

The player climbs a short, broad stair stack in Z before reaching the next barrier. In XYW, that achieved height is frozen and an X wall becomes the supporting floor. A rail bends through Y/W around the partition. The player sees the workshop below but cannot descend into it yet.

This combines height preservation and continuous W movement. It should feel like walking around the edge of the same architecture, not a new room appearing.

**A3 / The backward turn — XYW → YZW**

A stepped feature on the X-supported side first changes X. The useful route goes away from the workshop in Y, then turns back along W. Switching to YZW freezes X and restores Z movement, letting the player descend into the workshop through a broad landing.

The “wrong direction” is motivated by a visible copper cable disappearing around the corner. The workshop reveals the conductor in a stable rack. This is the first checkpoint and a brief visual reward, not a modal lesson.

### B. The Needleworks — carry, shrink, and transfer

**B1 / The sizing alcove — YZW → XYZ**

The conductor initially has scale 1.0: two units across each physical axis. The delivery passage is narrower than that. A nearby sizing board presents a turquoise target silhouette. Use G to reduce the conductor to approximately **0.55–0.65 scale**, release to commit, and use T to carry it.

W travel within the alcove aligns the entrance to the delivery passage. XYZ then provides the required X movement. The passage must remain comfortable for the human-sized player; do not reuse the old 1.3-by-1.3 slot unchanged.

A candidate cargo restriction is 1.5 units across physical Y with at least 2.2 units of standing Z clearance. The player's width fits; the full-size object's Y width does not; a scale-0.65 object has 1.3 Y width. There must also be adequate X/W carry clearance.

**B2 / The staggered slot — XYZ → XZW**

A lateral Y bend and a shallow Z rise lead to a second part of the slot at a different W coordinate. The player must carry the small conductor into XZW and advance through W. At the elbow, the rail shows the next aperture range.

This is the first meaningful transfer while carrying. If the object snags, show its obstructed edge; do not make the player discover an invisible centering requirement. The alcove is wide enough to step back and retry without dropping the object.

**B3 / The blind elbow — XZW → YZW**

An X-offset passage ends at a grille, with a side lane in Y visible through it. Change to YZW, freeze the attained X coordinate, and carry around the Y/W elbow before descending slightly in Z into the expansion bay.

The interesting distinction is that this frame change does not change gravity. It changes which lateral coordinate is available. The small conductor remains small; no automatic restoration occurs at the section boundary.

Checkpoint B records the player's arrival and the conductor's accepted size/pose.

### C. The Return Bus — enlargement and reusable activation

**C1 / The expansion gallery — YZW → XYW**

A broad stair puts the player and small conductor above a service barrier. XYW preserves that height while the X wall becomes a floor. The gallery has a distant sizing surface and a clearly marked large target. Use perspective resizing again, this time to restore the conductor to **0.95–1.05 scale**.

The farther target means this operation is visibly the inverse of shrinking. The larger object is needed for the final circuit, not because it is heavier. A small conductor can be carried onward, but the target gauge and later wheel must explain why it cannot finish the circuit. Do not secretly reject the plate because the object is “underweight.”

Give this bay enough room to resize safely under −X gravity. The board is aligned to the local floor/camera convention, rather than assuming world Y is up.

**C2 / The service plate — XYW → XYZ**

After travel along W on the wall-side gallery, return to XYZ and descend onto a normal landing. Release the conductor roughly over a violet pressure plate. A broad outlined capture region checks its center in all four dimensions, matching chamber four's forgiving placement rule.

The plate turns green and **latches the service shutter open**. The conductor can then be picked up again and taken onward. This removable, latching plate is a deliberate extension: current chamber four permanently secures its key; this version must not consume the only conductor needed at the finale.

Use an open clamp graphic and “Circuit latched — conductor reusable” prompt. Do not make the player guess whether the key can be retrieved. No remote timer or race to the door.

**C3 / The return tunnel — XYZ → XZW**

Carry the conductor through the newly open shutter. A Y dogleg and short Z rise lead into a linear service tunnel whose second leg runs along W. Its window looks onto the original entrance from the far side. Returning to familiar visual territory provides orientation and a sense of progress.

The “return” is visual, not an invitation to replay the entire first section. Do not add a second key or an inventory swap. The object remains at the large scale, and all remaining transport openings must accommodate it with clearance.

Checkpoint C stores the open service shutter and the conductor state.

### D. The Contact Crown — combine, rotate, and finish

**D1 / The crown walk — XZW → XYW**

A final stair in Z earns a route over the relay housing. Change to XYW to preserve that height and carry the large conductor along the X-supported wall gallery. The player can see both final contact lamps through protective architecture.

This repeats the balcony idea with meaningful extra load: the object now occupies more space. Make the carry corridor generous enough for normal movement; the challenge is reading the turn, not millimeter steering.

**D2 / The cradle approach — XYW → YZW**

A short X-changing stepped approach reaches the transfer corner. YZW restores Z gravity; a broad descent and Y/W approach bring the conductor to the cradle. Release within a forgiving docking zone. A real clearance check handles alignment; no required “correct switch happened here” flag.

Turn the mounted X–W wheel with the arrow keys. The real tesseract changes cross-section and W reach as it rotates. Two live lamps and a compact XW diagram show the relationship. Both contacts must intersect the conductor at the same time to latch the final shutter.

A starting calibration is a unit-half-extent tesseract at scale 0.95–1.05, contacts near **X=0, W=±1.2** relative to the cradle, and at least 2.3 units of Y/Z clearance. At a 45-degree XW rotation, the W reach at X=0 is approximately `sqrt(2) × scale`: enough to reach both contacts. At zero rotation, reach is only `scale`, so it falls short. The small transport size cannot reach the contacts even at the diagonal.

These numbers are design starting points. The mounted swept envelope in X/W needs roughly 3.0 units of clearance at the largest accepted scale, plus a safety margin and separated player standing space. Contacts should have finite width, producing a forgiving angular band. The actual geometry, not a hard-coded angle or an integer size check, must light the lamps.

Docking refuses oversized geometry when it physically cannot fit; it should not accept a huge object that touches the contacts before turning. The nearby sizing surface remains reachable so an undersized conductor can be removed, enlarged, and docked again. Never force a whole-level restart for a wrong size.

**D3 / The final fold — YZW → XYZ**

The open shutter reveals one last broad return passage. First move along W in YZW, then restore XYZ to take the X exit leg and a gentle Z descent. This final fold completes the route rather than introducing a new puzzle. It returns the camera to familiar −Z gravity and frames a clear view of the now-lit relay.

No surprise moving platform, last-second hazard, or additional hidden receiver. The level ends on a confident execution of the language the player has learned.

## 5. Making more than ten changes genuinely necessary

### Why “twelve doors” is not enough

A route that alternates X travel and W travel can often be solved almost entirely in XZW. A wall-to-floor maneuver may have a simpler route in YZW. Providing a reference solution with twelve button presses does not establish that the level needs twelve changes.

The proposed guarantee instead uses **twelve serial traversal volumes**, matching A1 through D3. Each has one architectural entrance throat and one exit throat. A “throat” is an ordinary broad passage through a bulkhead, not a frame-change station or teleport.

For traversal volume `i`, let `E_i` be all legal player-center positions at its entrance throat and `L_i` all legal positions at its exit throat. Require that their coordinate intervals are disjoint on **every** axis:

`E_i[X] ∩ L_i[X] = ∅`, and likewise for Y, Z, and W.

Any crossing must therefore change all four player coordinates. A single frame freezes one coordinate throughout, so **no single frame can cross the volume**. At least one frame change must occur between entering and leaving it.

If the twelve crossings are serial and non-overlapping in route order, this yields at least twelve distinct changes on any valid solution. Extra swaps, alternate frames, or backtracking can increase the count; they cannot lower that bound. Gravity also cannot change the hidden coordinate.

This is a conditional design argument, **not yet a proof about built geometry**. The conditions must survive actual level construction, player extents, free airborne switching, all alternate frames, and the level's object/door states.

### Reference sequence and required motion

Within each beat, include motion on the two shared axes as well as the outgoing and incoming exclusive axes. Those shared-axis offsets are real traversal—stairs, descents, doglegs—not invisible coordinate requirements.

| Beat | Enter → leave frame | Move before losing access | Move after gaining access | Shared coordinates that must also change |
| --- | --- | --- | --- | --- |
| A1 | XYZ → XZW | Y | W | X, Z |
| A2 | XZW → XYW | Z | Y | X, W |
| A3 | XYW → YZW | X | Z | Y, W |
| B1 | YZW → XYZ | W | X | Y, Z |
| B2 | XYZ → XZW | Y | W | X, Z |
| B3 | XZW → YZW | X | Y | Z, W |
| C1 | YZW → XYW | Z | X | Y, W |
| C2 | XYW → XYZ | W | Z | X, Y |
| C3 | XYZ → XZW | Y | W | X, Z |
| D1 | XZW → XYW | Z | Y | X, W |
| D2 | XYW → YZW | X | Z | Y, W |
| D3 | YZW → XYZ | W | X | Y, Z |

These are local displacement constraints, not instructions to move every axis positively. Alternate rises and descents, left/right doglegs, and W directions to fold the building back around itself. X changes under −X gravity require support/steps or a controlled drop; do not mistake the X-supported floor plane for freedom to walk in X.

### Geometry requirements

- Entrance/exit intervals must be disjoint for the **full traversable opening**, not only its centerline or a painted marker. Make sufficient separation rather than narrowing the openings to a precision challenge.
- Example scale for an early blockout: entrance-to-exit center separation around 5 units in X, 4 in Y, 2.4 in Z, and 4 in W, with approximately ±0.8 planar throat bands and ±0.3 supported-height bands. The numbers must be transformed and checked for each gravity orientation; they are not a universal prefab.
- Use several low steps for a 2.4-unit climb. Existing jump height does not permit one 2.4-unit jump.
- Extend outer shells and partitions through all relevant fourth-axis ranges. Ensure neighboring volumes do not accidentally meet in an uninspected slice.
- The entrance viewing window must be solid in 4D. Seeing the final cradle is not a physical shortcut.
- Door states change connectivity only where intended: the service plate opens C3; the final conductor opens D3. Neither creates a link from an early volume to a late one.
- Do not enforce the count with “you must switch twelve times” logic, mandatory F inspections, lesson-completion flags, or frame-specific receiver checks.
- Leave early/backward switching legal wherever clearance permits. Architecture can make it unhelpful without punishing curiosity.

If the blockout admits an eleven-switch route, either improve the geometry or report the new minimum honestly. Do not preserve a false twelve-switch claim by adding arbitrary switch locks.

## 6. Duration and pacing

A known-answer player should still execute a satisfying route. The level should not become a 35-second sprint once its two tricks are understood. Conversely, walking long empty corridors to reach a target duration would be poor pacing.

Budget approximately **240–300 units of total traversed path**, including stairs, wall walks, object transport, and transfer tunnels. Each section contains roughly 60–75 units, broken into short meaningful legs. These are cumulative path lengths in the active world, not a requirement for one enormous visible room.

| Work in a clean run | Target active time |
| --- | --- |
| A: spatial approach, stairs, three frame changes | 25–30 s |
| B: acquire, shrink, commit/carry, three spatial changes | 35–45 s |
| C: enlarge, plate delivery/retrieval, three spatial changes | 35–45 s |
| D: large-object delivery, dock/rotate, final exit fold | 35–45 s |
| Ordinary aiming and short transitions not captured above | 10 s |
| **Total** | **140–175 s** |

Time sanity check: 240–300 units is about 53–67 seconds at uninterrupted walking speed, or 33–42 at uninterrupted sprint speed. Direction changes, standing jumps, six gravity-direction transitions on the reference route, two resizes, pickups/releases, plate interaction, docking, and wheel adjustment must account for the rest. The totals must be measured together; do not count the same turn or jump twice.

Allow sprinting. Do not silently slow carrying just to hit the timing target. A practised speedrunner may finish faster than two minutes; the target describes a clean human run, not a mathematically enforced minimum or an adversarial speedrun.

If a normal practised run is consistently below two minutes, first improve an underdeveloped spatial/handling beat—not compulsory waiting. If it exceeds three minutes, trim approach distance, reduce repeated handling, or simplify a dogleg before removing the core plate/wheel ideas.

There are four emotional beats: uncertainty about space, confidence with a small object, reconsideration when it must grow, and a final visible mechanical payoff. Transfer tunnels are short breathers that show the next objective, not content-free padding.

## 7. Fairness, feedback, and recovery

### Guidance without solving it for the player

Pip gives one short contextual observation per section, plus optional hints. No mandatory Continue cards and no HUD coordinates as the default solution.

- A: “That seam continues in a direction you cannot walk yet.”
- B: “The carrier fits. The conductor does not.”
- C: “The slot needed it small. The relay needs its reach back.”
- D: “A corner can reach farther than a flat face.”

Three H hint levels: name the relevant relationship; highlight the local geometry; finally give the coordinate band/frame/action. Inspection shows only nearby objectives on the hidden-axis ruler. Show a **fit range** and actual full-body clearance, not a single perfect coordinate.

The final XW diagram depicts the actual rotated conductor and contacts. It is a preview of the physical condition used by the circuit, not an unrelated decorative animation. All intermediate successes are local and visible: a rim turns green, a plate lights, a shutter retracts, a contact lamp responds.

### Forgiving manipulation

- Size gauges accept ranges, not exact values.
- Plate activation uses the visible capture volume and the object's center, in all four coordinates. No full-object containment surprise.
- Docking is a broad valid zone with a collision-checked alignment, not an invisible pixel-perfect aim target. Failed docking explains size, obstruction, or reach.
- Large carrying passages allow turning and recovery. Optional silhouette previews explain blocked transfers.
- Failure to switch or transfer is atomic: neither player nor object is partially moved into a bad state.
- Stage hints follow meaningful world state. Passing a marker early or using another frame must not break progression.

### Checkpoints and lost objects

Checkpoint at section entry, on stable support. It records player pose/frame, active gravity, conductor identity/scale/pose and grip state, plate/circuit latches, and door states together. Recovering cannot duplicate a conductor, reset only half a mechanism, or leave the key behind a locked door.

Prefer a nearby visible recovery rack for a dropped conductor. Recall restores the most recent safe section state; it must not summon a larger/smaller object through a cargo filter or preserve an open gate while restoring a pre-activation duplicate. Do not carry over the current room-start recall policy without adapting it to a longer level.

Use safe catch geometry for gravity mistakes. The twelve-change argument must not depend on lethal drops, precise timing, or a door closing behind the player. Early return paths may remain available; they should not provide forward shortcuts.

## 8. Reuse versus new work

The features exist across different scenes; their combined behavior does **not** exist yet. A concept that merely places all scenes together would inherit incompatible rules.

| Feature | Existing basis | Required work for this level |
| --- | --- | --- |
| First-person locomotion, sprint, jump, gravity-aligned body | `game/world.gd`, `game/frame.gd`, `game/main.gd` | Use as the authoritative player model; remove station authorization for this level; settle airborne velocity behavior |
| True slices and 4D collision | SEAM world/view, shared swept motor and core; hybrid slice utilities | Preserve shared model; ensure all shells and gates close in four dimensions |
| Carry and perspective resizing | `hybrid/object_interaction/grab_controller_4d.gd`, `box_placement_4d.gd` | Integrate with gravity-oriented human collider and scene state; unify controls; atomic resize-to-carry handoff |
| Free switching with cargo | New grab transfer plus SEAM player clearance check | Make both checks one atomic transition; no station or tutorial-marker requirement |
| Pressure plate | `hybrid/object_world.gd` | Removable conductor with a latched circuit; retain forgiving center-in-volume rule and no mass threshold |
| XW cradle and two contacts | `hybrid/missing_span/world.gd` and view | Adapt placement, gravity, human clearances and local coordinate display; keep real geometric contact |
| Survey, orbit, X-ray, hidden-axis ruler | SEAM survey; Survey School gallery/field; hybrid inspection | One consistent pause-and-inspect mode, contextual local bands; no mandatory inspection flags |
| Pip and progressive hints | Survey School reader/lessons and Missing Span | Short optional commentary, event-driven hints for four subsections rather than tutorial action gates |
| Materials, ghosts, visual transitions | Projection Echo Lab and Survey School appearance work | Reuse curated materials and stable 4D coordinates; transitions remain cosmetic while collision changes atomically |
| Multi-section recovery | Existing stable stations and room progress | Add consistent section snapshots including cargo and mechanism state |

Not in the initial version: freely selectable gravity, continuous arbitrary rotation of the player's slice basis, handheld tesseract rotation, live material editing, portals between disconnected scenes, object duplication, timed shutters, enemies, or weight changes. They are not needed to make the level deep and would undermine either readability or the proposed lower-bound argument.

Keep the existing three SEAM rooms and four hybrid chambers as references. The new level should be its own scene and definition, not a destructive rewrite of the tutorials. All game logic should use frame names/axis mappings through one adapter; old numeric mode indexes are not interchangeable.

## 9. Blockout and acceptance plan after approval

This is an implementation order, not work performed in this document.

1. **Free-switch movement prototype:** use a small test space to verify stationary/airborne/grounded changes, clearance, gravity, camera comfort and checked cargo transfer. Resolve movement-rule conflicts before building twelve volumes.
2. **One complete section:** build A as plain boxes; verify its three four-coordinate crossings. Test whether the player reads free switching as freedom rather than random trial and error.
3. **Cargo vertical slice:** build B and C at final player/cargo scales. Solve shrink, transfer, enlarge, plate, retrieval with no precision bottleneck.
4. **Finale:** adapt the XW wheel, verify the scale/angle/contact window, and build the final exit fold.
5. **Route audit:** enumerate frame choices and inspect connectivity in all four dimensions with every relevant door state. Search for fewer-switch paths; supplement coarse reachability searches with actual swept movement tests. A sampled search alone is not proof that no continuous shortcut exists.
6. **Timing and readability:** record known-route runs at ordinary human input speed, including sprint, looking and manipulation; record first-time play separately. Add materials/Pip/ghost transitions only after the greybox is sound.

### Acceptance criteria

- All four frame controls function away from landmarks; failures correspond to actual player/cargo clearance, not hidden authorization zones.
- Switching preserves all player coordinates; no free-flight or jump-reset exploit. Hidden-axis position remains fixed during movement in a frame.
- The one conductor keeps identity, physical scale and persistent pose. All carry transfers, resizing, and docking respect full 4D collision and line of sight.
- Every traversal volume forces all four player coordinates to change; all complete routes must cross the twelve volumes. No lower switch count is claimed until these conditions are validated.
- A noncanonical route is accepted if it physically works. Never require the table's exact frame sequence.
- Full-size cargo cannot bypass the narrow slot by changing its projection. Small cargo passes with margin.
- The plate accepts off-center placement inside its visible range, rejects the wrong W slice, and stays active when the conductor is retrieved.
- The small conductor cannot complete the final circuit; the intended large range can, across a comfortable angular band. The player never needs a magic angle value.
- Every section can recover player and object without duplication or deadlock; inspection freezes relevant simulation and cannot perform deliveries.
- Previous campaigns still pass their tests; the new level has a physically traversed solution and invalid-action/shortcut checks.
- Ordinary known-route runs cluster around two to three minutes. If not, revise the design and timing claim transparently.

## 10. Decisions proposed for sign-off

Approve these defaults together before writing the level:

1. **Free frame switching + fixed priority gravity**, with physical clearance restrictions only.
2. **One reusable conductor**, perspective shrinking/enlarging, a removable latching plate, then an XW two-contact finale.
3. **Four sections / twelve geometric crossings**, with the required-switch count established by actual entrance/exit connectivity rather than a scripted counter.
4. **SEAM's grounded human-sized player**, adapting the new free-moving puzzle mechanics rather than replacing locomotion with flight.
5. **Two-to-three-minute known-route target**, no forced waits, four section checkpoints, and a longer discovery experience.

The largest design risk is not the wheel or the plate. It is maintaining readable, genuinely free switching while making all twelve crossings necessary. Prove that in a greybox first. If the result feels like repetitive axis bookkeeping, shorten or reshape the crossings before adding more mechanics.
