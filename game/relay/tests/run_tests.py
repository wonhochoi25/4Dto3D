#!/usr/bin/env python3
"""Run Folded Relay physics, invalid-action and presentation checks."""
import argparse
import os
from pathlib import Path
import subprocess
import tempfile

parser = argparse.ArgumentParser(description=__doc__)
parser.add_argument('--godot', default=os.environ.get('GODOT_BIN', str(Path.home() / 'Applications/Godot.app/Contents/MacOS/Godot')))
parser.add_argument('--rendered', action='store_true')
args = parser.parse_args()
project = Path(__file__).resolve().parents[3]
failed = False
with tempfile.TemporaryDirectory(prefix='folded-relay-') as logs:
    for suite in ['test_rules.gd', 'test_route.gd', 'test_playthrough.gd', 'test_presentation.gd']:
        display = ['--rendering-method', 'gl_compatibility', '--windowed'] if args.rendered and suite == 'test_presentation.gd' else ['--headless']
        try:
            result = subprocess.run([args.godot, *display, '--path', str(project), '--script',
                                     f'res://game/relay/tests/{suite}', '--log-file', str(Path(logs) / (suite + '.log'))],
                                    capture_output=True, text=True, timeout=90)
            output = result.stdout + result.stderr
            print(output, flush=True)
            errors = [line for line in output.splitlines() if ('ERROR:' in line or 'FAIL:' in line)
                      and 'Condition "ret != noErr"' not in line]
            failed |= result.returncode != 0 or bool(errors)
        except subprocess.TimeoutExpired:
            print(f'FAIL: {suite} timed out', flush=True)
            failed = True
raise SystemExit(int(failed))
