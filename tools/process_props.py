"""Trellis GLB -> oyuna hazir prop. Blender ile calisir:
blender -b -P tools/process_props.py   (veya tools/process_props.bat)
source_assets/trellis_raw/*.glb okur, assets/props/<ad>.glb yazar.
Zaten islenmis ve ham dosyadan yeni olanlari atlar (--force ile hepsini yeniden yapar)."""
import bpy, json, sys
from pathlib import Path
from mathutils import Vector

ROOT = Path(__file__).resolve().parent.parent
RAW = ROOT / "source_assets" / "trellis_raw"
OUT = ROOT / "assets" / "props"
SPECS = json.loads((OUT / "prop_specs.json").read_text(encoding="utf-8"))
DEFAULT = {"height_m": 1.0, "tris": 8000}
TEX_MAX = 1024
FORCE = "--force" in sys.argv

def clear():
    bpy.ops.wm.read_factory_settings(use_empty=True)

def meshes():
    return [o for o in bpy.context.scene.objects if o.type == "MESH"]

def tri_count(objs):
    return sum(sum(len(p.vertices) - 2 for p in o.data.polygons) for o in objs)

def process(src: Path):
    name = src.stem.lower()
    spec = {**DEFAULT, **SPECS.get(name, {})}
    dst = OUT / f"{name}.glb"
    if dst.exists() and dst.stat().st_mtime > src.stat().st_mtime and not FORCE:
        print(f"ATLA  {name} (guncel)"); return
    clear()
    bpy.ops.import_scene.gltf(filepath=str(src))
    objs = meshes()
    if not objs:
        print(f"HATA  {name}: mesh yok"); return
    # transformlari uygula, tek objede birlestir
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
    bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
    if len(objs) > 1:
        bpy.ops.object.join()
    obj = bpy.context.view_layer.objects.active
    for o in list(bpy.context.scene.objects):
        if o is not obj:
            bpy.data.objects.remove(o, do_unlink=True)
    obj.name = name
    # decimate
    before = tri_count([obj])
    if before > spec["tris"]:
        mod = obj.modifiers.new("dec", "DECIMATE")
        mod.ratio = spec["tris"] / before
        bpy.ops.object.modifier_apply(modifier=mod.name)
    bpy.ops.object.shade_smooth_by_angle() if hasattr(bpy.ops.object, "shade_smooth_by_angle") else None
    # olcek: yukseklik (Blender Z)
    corners = [obj.matrix_world @ Vector(c) for c in obj.bound_box]
    zmin = min(c.z for c in corners); zmax = max(c.z for c in corners)
    h = zmax - zmin
    s = spec["height_m"] / h if h > 1e-6 else 1.0
    obj.scale = (s, s, s)
    bpy.ops.object.transform_apply(scale=True)
    # pivot: taban orta
    corners = [obj.matrix_world @ Vector(c) for c in obj.bound_box]
    cx = (min(c.x for c in corners) + max(c.x for c in corners)) / 2
    cy = (min(c.y for c in corners) + max(c.y for c in corners)) / 2
    cz = min(c.z for c in corners)
    obj.data.transform(__import__("mathutils").Matrix.Translation((-cx, -cy, -cz)))
    obj.location = (0, 0, 0)
    # texture kucult
    for img in bpy.data.images:
        if img.size[0] > TEX_MAX or img.size[1] > TEX_MAX:
            r = TEX_MAX / max(img.size)
            img.scale(int(img.size[0] * r), int(img.size[1] * r))
    bpy.ops.export_scene.gltf(filepath=str(dst), export_format="GLB", use_selection=False,
                              export_yup=True, export_image_format="JPEG", export_jpeg_quality=85)
    print(f"TAMAM {name}: {before} -> {tri_count([obj])} ucgen, {spec['height_m']} m")

def main():
    files = sorted(RAW.glob("*.glb"))
    if not files:
        print(f"{RAW} bos. Trellis GLB'lerini oraya at."); return
    for f in files:
        try:
            process(f)
        except Exception as e:
            print(f"HATA  {f.stem}: {e}")

main()
