#!/usr/bin/env python3
"""Run the unified game's physical solution and UI/render checks."""
import argparse
import os
from pathlib import Path
import subprocess
import tempfile

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('--godot', default=os.environ.get('GODOT_BIN', str(Path.home() / 'Applications/Godot.app/Contents/MacOS/Godot')))
parser.add_argument('--rendered', action='store_true', help='Render scene captures to .godot/showcase-*.png and .godot/teammate-*.png')
args = parser.parse_args()
project = Path(__file__).resolve().parents[2]
failed = False
with tempfile.TemporaryDirectory(prefix='showcase-tests-') as logs:
    for suite in ['test_unified_world.gd', 'test_forgiving_docking.gd', 'test_unified_modes.gd', 'test_unified_presentation.gd', 'test_teammate_routes.gd', 'test_teammate_presentation.gd', 'test_projected_relay.gd']:
        display = ['--rendering-method', 'gl_compatibility', '--windowed', '--resolution', '1440x900'] if args.rendered and suite in ['test_unified_presentation.gd','test_teammate_presentation.gd'] else ['--headless']
        try:
            result = subprocess.run([args.godot, *display, '--path', str(project), '--script',
                                     f'res://game/tests/{suite}', '--log-file', str(Path(logs) / (suite + '.log'))],
                                    capture_output=True, text=True, timeout=90)
            output = result.stdout + result.stderr
            print(output, flush=True)
            errors = [line for line in output.splitlines() if ('ERROR:' in line or 'FAIL:' in line)
                      and 'Condition "ret != noErr"' not in line]
            failed |= result.returncode != 0 or bool(errors)
        except subprocess.TimeoutExpired:
            print(f'FAIL: {suite} timed out', flush=True)
            failed = True
print('FAIL' if failed else 'PASS: unified game')
raise SystemExit(int(failed))
