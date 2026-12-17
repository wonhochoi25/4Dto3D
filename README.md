# Four dimensions, three journeys — guided by Pip

A compact game demonstrating four-dimensional geometry through interactive 3D slices, continuous dimension-change animations, key resizing, folded passages, procedural materials, 4D fixtures and a geometric contact mechanism.

Open `project.godot` in **Godot 4.7** and press **F5**, or run `game/launch.command` on macOS.

- **Learn with Pip:** A tutorial, adapted to shared controls and grounded movement.
- **The Folded Relay:** our four-station showcase with contextual Pip guidance.
- **Bonus: The Missing Span:** A compact two-contact conductor puzzle.
- **Presentation mode:** the same world and rules, with station presets and technical controls.
- **Technical lab:** the team's separate procedural, projection and physics workspace.

All three levels use the same player, interaction, collision and animation code, with separate saves. Both Folded Relay modes share one route and save format. Mode switching preserves puzzle state. Dimension changes animate through real intermediate slices, with simulation paused before an atomic, collision-checked endpoint commit.

| Control | Action |
| --- | --- |
| WASD / mouse / Space | Walk / look / jump |
| 1 / 2 / 3 / 4 | XYZ / XZW / XYW / YZW |
| T / G | Carry or put down / resize or commit |
| F / drag / wheel / X | Inspect / orbit / zoom / X-ray |
| H | More Pip help |
| V / M / C | Slice/projection specimen / mathematics / material blend |
| Left / right arrows / U | Rotate docked key / unseat |
| B / R / Esc | Recover station / restart / menu |

See [the game guide](docs/GAME_GUIDE.md) for the route, presenter shortcuts, saves and technical boundaries. [The developer lab guide](docs/LAB_GUIDE.md) covers the retained technical tools. [Architecture](docs/ARCHITECTURE.md), [physics](docs/PHYSICS.md), and [collision contracts](docs/COLLISION_BACKEND.md) describe the shared runtime.

## Checks

```sh
python3 tools/audit_resources.py
python3 game/tests/run_tests.py
python3 game/tests/run_tests.py --rendered
```

The game suite covers the continuous key-to-exit solution, interpolated frames, mode switching, recovery, saves, 4D lights, contact hints and rendering. Core and lab regression scripts remain under `tests/`.

The final game combines the team's Pip/Missing Span teaching and interaction work with the Folded Relay's grounded exploration and presentation pipeline. The teammate levels are maintained under `game/levels/pip/` and `game/levels/missing_span/`; [their guide](docs/TEAMMATE_LEVELS.md) explains the adaptations and routes. Earlier proof-of-concept campaigns were retired after extracting reusable services; [history and recovery notes](docs/history/README.md) explain where to find them in Git.

The [Learn with Pip redesign plan](docs/LEARN_WITH_PIP_REDESIGN.md) describes the proposed ten-lesson tutorial and its four-to-five-minute completion target.
