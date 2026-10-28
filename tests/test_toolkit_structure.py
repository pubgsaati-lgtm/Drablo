"""DRABLO Toolkit v0.1 file-level static acceptance checks; not Godot runtime QA."""
from pathlib import Path
src = (Path(__file__).resolve().parents[1] / "scripts" / "asset_toolkit.gd").read_text("utf8")
for token in ["KEY_F6", "func configure(", "ZIPReader.new()", "ColorPickerButton.new()", "roughness", "metallic", "normal_texture", "ao_texture", "triplanar", "set_surface_override_material", "toolkit_materials.json", "FileAccess.open"]:
    assert token in src, token
print("Toolkit static smoke checks PASS; run Godot F5 for runtime tests")
