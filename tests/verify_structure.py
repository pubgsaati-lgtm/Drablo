"""DRABLO: static structure smoke test (not a Godot engine test)."""
from pathlib import Path

root = Path(__file__).resolve().parent.parent
project = (root / 'project.godot').read_text(encoding='utf-8')
scene = (root / 'scenes/main.tscn').read_text(encoding='utf-8')
game = (root / 'scripts/house_test.gd').read_text(encoding='utf-8')
player = (root / 'scripts/fps_player.gd').read_text(encoding='utf-8')
assert 'res://scenes/empty_house.tscn' in project
assert 'res://scripts/house_test.gd' in scene
assert 'res://scripts/fps_player.gd' in scene
assert 'res://assets/house.glb' in game
assert all(name in game for name in ('KEY_R', 'KEY_L', 'KEY_N'))
assert 'KEY_F' in player and 'move_and_slide()' in player
print('STATIC PASS; Godot runtime check needed')
