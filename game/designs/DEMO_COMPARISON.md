# Learn with Pip, The Missing Span, and Folded Relay: design comparison

Reviewed December 6, 2026 against upstream `bc5b378` (merged locally). Fetching both remotes found no newer commits. The user identified both lab buttons: **Learn with Pip** launches `levels/survey_school.tscn`; **Play The Missing Span** launches `hybrid/missing_span.tscn`. Both are already pulled locally. The analysis uses their implementation, lesson/commentary text, tests and rendered execution. Automated checks do not substitute for a first-time human usability study.

## Recommendation

Use **Learn with Pip → The Missing Span → Folded Relay** as the learning sequence. The Missing Span is the direct design comparison for the key puzzle; Survey School is its explicit tutorial. Survey School currently has the stronger teaching structure and visual identity. Folded Relay better matches the requested free-switching, grounded puzzle-game format, but its architecture is more repetitive and its handling needs better spatial feedback. Neither replaces the other wholesale.

## The Missing Span: the direct comparison

The two lab buttons are not two names for one scene. Learn with Pip teaches individual actions and offers a transition into The Missing Span. Missing Span then puts those actions into a compact puzzle without School's required lesson-completion sequence.

| Aspect | Play The Missing Span | Folded Relay |
| --- | --- | --- |
| Core idea | Restore a missing electrical span with one resized, transported and rotated tesseract | Use one conductor across a longer folded route, a service circuit and a final contact wheel |
| Cargo journey | Shrink through a 1.3-by-1.3 Y/Z opening, enlarge beyond it, dock, rotate to reach two contacts | Shrink through a standing-height slot narrow in Y, traverse several folds, enlarge, latch a plate, retrieve, dock and rotate |
| Spatial challenge | Compact room with a partition opening centered around W=3 | Twelve serial crossings, changing Y/W bands and height, plus service doglegs |
| Freedom | XYZ/YZW switches are available without School's marked-pad authorization; a resize grip must be released before switching | Four frames anywhere with physical clearance; resize-to-carry handoff on a successful frame change |
| Movement | Small symmetric player collider, Q/E vertical translation, no grounded jump/gravity model | Human standing body, gravity, stairs and jumping |
| Guidance | Physical sizing gauge matched to the opening, brass W bands, contextual Pip remarks, progressive menu hints | Longer instructions and objectives, contact diagram, and now cargo-aware door clearance feedback |
| Failure explanation | Pip remarks on caught cargo, insufficient corner reach and unseating; visible jaws establish maximum size | Hidden-axis collision messages and persistent next objectives; less integrated physical demonstration |
| Mechanisms | Cradle with jaws and two asymmetric W contacts (−1.17, +1.22); both latch an exit shutter | Reusable latching plate followed by two symmetric contacts (±1.2); both latch the final shutter |
| Inspection | Orbitable paused slice; framing can focus on the cradle | Orbitable paused slice with X-ray and four frame choices |

**Which is better?** Missing Span currently has the stronger focused key puzzle. Its sizing gauge, aperture, instrument bay and jaws make the sequence visually legible, and fewer repeated transport operations reduce confusion. Relay has the stronger foundation for the requested longer grounded campaign, but length, stairs and switch count are not automatic improvements. Its added plate/retrieval stage is a useful extension; repeated doorway alignment is a weaker source of difficulty.

**What Relay should borrow:** a real sizing station before the cargo restriction, a clearly generous expansion bay afterward, a visible maximum-size cradle gauge, and short event-driven Pip observations. The gauge should communicate the key's full 4D fit, not just its appearance in the current slice. These are recommendations only; no Missing Span or tutorial code has been modified.

**What Missing Span could borrow:** the new cargo-aware clearance readout, more forgiving incidental hidden-axis transport clearance, and a reusable intermediate mechanism when adding a sequel. Its narrow passage is intentional, so it should retain that challenge while explaining whether size or alignment is actually blocking progress.

**What should be shared:** coordinate/frame naming, interaction semantics, physical clearance calculations and contact geometry. Its small flying collider and room dimensions cannot be copied directly into Relay's standing-player world. School and Missing Span use key 2 for YZW; Relay uses it for XZW. Unify that mapping before presenting them as one uninterrupted campaign.

Missing Span can also exhibit hidden-axis fit ambiguity: its opening has finite W bounds. Pip's brass bands and gauge improve communication, but do not make a single visible slice proof that the full object fits. The same clearance principle applies to all three scenes.

## Survey School / Learn with Pip: the tutorial comparison

| Aspect | Survey School | Folded Relay | Design implication |
| --- | --- | --- | --- |
| Structure | Five explicit lessons: movement, doorway, resize, carry/transfer, rotation | Four sections and twelve serial crossings | Teach once in School, then combine skills in Relay |
| Switching | XYZ/YZW gameplay, marked switching locations; visual blending between abandoned and modern presentations | All four frames available anywhere with physical clearance | Relay offers more spatial freedom; School reduces initial complexity |
| Movement | Small symmetric collider; three-axis input including Q/E vertical movement; no Relay-style grounded jump model | Standing collider, gravity, steps, jumping, sprinting; XYW changes down to −X | Directly copying room dimensions or control labels would cause problems |
| Object progression | Shrink to about 0.62, carry through slot, dock at the same size | Shrink, traverse, enlarge, release on reusable plate, retrieve, dock and rotate | Relay has a richer object journey but more opportunities for confusion |
| Final contact | One probe at W offset 0.72, suited to the small conductor | Two contacts at W offsets ±1.2, requiring a larger conductor and rotation | Enlargement is necessary in Relay, not in School |
| Teaching | Pip cards, optional hints, marked sizing board, fit feedback and inspection ruler | Persistent objective, handling instructions, progressive hints and contact diagram | School better connects an instruction to a specific physical target |
| Success conditions | Some progress explicitly checks inspection, W travel and a carried transfer at a marked landing | Plate and final contacts react to physical state; no required frame sequence or inspection flag | Preserve physical success conditions in Relay; tutorial flags can teach but should not gate later solutions |
| Appearance | Shared ship structure across abandoned/modern eras, corrosion, foliage, furniture, animated consoles, local lighting | Color-coded stone sections, copper traces, turquoise door rims and engraved key | Borrow coherent landmarks and atmosphere, while keeping route and collision readability |

The numeric frame mappings differ: Relay's key 2 selects XZW, while School's second gameplay system is YZW. A combined campaign must normalize the controls or explicitly introduce the difference. Otherwise tutorial knowledge actively misleads the player.

## Why the hidden-axis problem occurs in both approaches

A slice shows the intersection at the player's hidden coordinate. It cannot show the whole cargo volume. A visible opening therefore does not establish full 4D clearance. Survey School's ruler helps locate the player in the doorway band, but its `doorway_band()` uses player half-size, not the carried key's entire extent. School should not be assumed immune to the issue reported in Relay.

The correct improvement is object-aware feedback: show the usable center interval after subtracting the key's half-size, identify the hidden axis, and explain the correction. Wider passages help routine transport but cannot eliminate every bad pose. Rotation, finite openings, and deliberate cargo filters still need truthful clearance feedback.

## Changes made to Relay in this task

- Normal doorway half-widths in Y and W increased from 1.45 to 2.15 across all twelve crossings. A maximum-size 1.05 key has lateral center tolerance of approximately ±1.10, instead of ±0.40.
- The intentional Y sizing slot remains half-width 0.75. Its W clearance is widened like the other doors; it teaches size rather than simultaneous invisible W precision.
- Closed gate colliders and visible doorway rails derive their dimensions from the same opening definition.
- Near an exit doorway, carrying the key shows either a full Y/Z/W fit result or the obstructed axis, movement direction and relevant control. Hidden axes are explicitly labeled. Locked mechanisms are distinguished from geometric fit.
- These changes preserve real 4D collision and continuous movement; there is no coordinate snapping or projection-only collision exception.

The twelve-crossing argument remains valid: Y/W center intervals have maximum width `2*(2.15−0.28)=3.74`, less than their 4-unit offset. The vertical center span remains at most 2.74, less than the 3.6 height offset. Thus widening does not connect consecutive throat intervals in a single fixed frame. The measured 14-change solution remains a solution, not a proof of optimality.

Tests check offset cargo crossings at every opening, the intentional slot, clearance feedback for the reported W=−1 case and a genuinely obstructed hidden-W pose, plus the complete physical solution. The final exit test stops before the enclosing back wall, so it tests the aperture rather than incorrectly demanding room beyond the exit landing.

## How the demos can complement each other next

1. **One tutorial language:** adopt Pip's concise, local instructions and one explicit sizing board before the longer level. Explain fixed-size carry versus perspective resize with immediate visual feedback.
2. **One control map:** use consistent named frames and key assignments, interaction ranges, inspection behavior and size displays. Keep the standing-player geometry authoritative in the main campaign.
3. **One clearance model:** extend the inspection ruler to show both the doorway band and the key's full extent, using actual collision bounds. The new Relay text readout is a first step, not a full 4D visualization.
4. **Distinct challenges:** School demonstrates each action; Relay requires choosing when to use it. Avoid copying mandatory tutorial action flags into the main level.
5. **Environmental identity:** adapt School's machinery/lighting/material ideas into a few recognizable Relay landmarks, with calm turning areas and readable doors. Dense foliage and furniture should not conceal key-handling clearances.
6. **Less repetition:** retain the useful multi-stage object journey, but replace some repeated stair-door crossings with fewer, more memorable spatial structures. A switch count alone does not make an interesting puzzle.

No teammate-demo code was modified for this comparison. The recommended tutorial/campaign integration and full ruler visualization are design proposals, not implemented features.

## Running the scenes

- Focused teammate puzzle: open `hybrid/missing_span.tscn` in Godot and press F6, or choose **Play The Missing Span** in the lab.
- Teammate tutorial (**Learn with Pip**): open `levels/survey_school.tscn` in Godot and press F6.
- Current campaign level: open `game/relay/folded_relay.tscn` and press F6, or select Folded Relay from the normal SEAM menu.

Implementation references: `levels/survey_school/{field,lessons,reader,school,gallery_view}.gd`, `hybrid/missing_span/world.gd`, and `game/relay/{layout,relay_world,guidance}.gd`.
