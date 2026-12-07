#!/usr/bin/env python3
"""Check the final game, lab and retained tests for missing Godot resources."""
from pathlib import Path
import re
root=Path(__file__).resolve().parents[1]
pattern=re.compile(r'res://([A-Za-z0-9_./-]+\.(?:gdshader|gd|tscn|tres|json|svg))')
roots=['game/main.tscn','game/levels/relay/relay.tscn','scenes/app.tscn']
roots += [str(p.relative_to(root)) for folder in ['tests','game/tests'] for p in (root/folder).rglob('*.gd')]
seen=set();missing=[];stack=roots[:]
while stack:
    name=stack.pop()
    if name in seen:continue
    seen.add(name);p=root/name
    if not p.is_file():missing.append(name);continue
    if p.suffix in ['.gd','.tscn','.tres','.gdshader']:stack.extend(pattern.findall(p.read_text()))
if missing:raise SystemExit('Missing resources: '+', '.join(sorted(set(missing))))
print(f'PASS: {len(seen)} reachable game/lab/test resources exist.')
