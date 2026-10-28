extends Node3D
## DRABLO V0.4 - temporary automatic door/window wall cutouts for Home Builder GLB.
## CSG is a test-only fallback for GLBs with door/window faces placed on SOLID walls.
## If a wall is nonmanifold and CSG cannot produce a mesh, its original geometry stays.
const MAX_HOLES_PER_WALL: int = 16

var scan_report: String = "GLB aciklik taramasi bekleniyor"
var openings: Array[Dictionary] = []
var changed_walls: int = 0
var failed_walls: int = 0
var cut_count: int = 0
var csg_pairs: Array[Dictionary] = []
var show_cutouts: bool = true
var debug_label: Label

func configure(house: Node3D) -> void:
    var meshes: Array[MeshInstance3D] = []
    _collect(house, meshes)
    var walls: Array[MeshInstance3D] = []
    var leaves: Array[MeshInstance3D] = []
    var windows: Array[MeshInstance3D] = []
    for m in meshes:
        var low: String = _normal(m.name)
        if low.begins_with("wall") or " wall " in low or low.begins_with("exterior wall"):
            if _is_large_wall(m):
                walls.append(m)
        if "door slab" in low or "door leaf" in low:
            leaves.append(m)
        if "sash" in low or "window frame" in low or "window glass" in low:
            windows.append(m)
    # Deduplicate frames and panes by center; frame is preferred if found.
    for m in leaves:
        _add_opening(m, true)
    for m in windows:
        _add_opening(m, false)
    print("[DRABLO PORTAL] walls=", walls.size(), " door leaves=", leaves.size(), " windows=", windows.size(), " opening boxes=", openings.size())
    scan_report = "Duvar %d / Kapi %d / Pencere %d" % [walls.size(), leaves.size(), windows.size()]
    _make_status()
    _set_status("ACIKLIK TARAMASI: " + scan_report)
    if openings.is_empty() or walls.is_empty():
        var names := PackedStringArray()
        for mesh_node in meshes:
            if names.size() >= 45:
                break
            names.append(mesh_node.name)
        print("[DRABLO GLB] Mesh names: ", ", ".join(names))
        _set_status("GLB DELIK BULUNAMADI | house.glb dosyasini gonder")
        push_warning("DRABLO: Portal wall cutting skipped. GLB may have flattened/renamed meshes.")
        return
    _build_cutouts(walls)


func _make_status() -> void:
    var layer := CanvasLayer.new()
    layer.name = "PortalDiagnostics"
    add_child(layer)
    debug_label = Label.new()
    debug_label.position = Vector2(16.0, 134.0)
    debug_label.add_theme_font_size_override("font_size", 13)
    debug_label.add_theme_color_override("font_color", Color(0.76, 0.96, 0.86))
    layer.add_child(debug_label)

func _set_status(message: String) -> void:
    if debug_label != null:
        debug_label.text = message

func _normal(s: String) -> String:
    return s.to_lower().replace("_", " ").replace("-", " ")

func _collect(node: Node, output: Array[MeshInstance3D]) -> void:
    if node is MeshInstance3D:
        var m := node as MeshInstance3D
        if m.mesh != null:
            output.append(m)
    for child in node.get_children():
        _collect(child, output)

func _is_large_wall(node: MeshInstance3D) -> bool:
    var b: AABB = _world_box(node)
    return b.size.y > 1.2 and maxf(b.size.x, b.size.z) > 1.1

func _world_box(node: MeshInstance3D) -> AABB:
    var raw: AABB = node.mesh.get_aabb()
    var lo := Vector3(INF, INF, INF)
    var hi := Vector3(-INF, -INF, -INF)
    for ix in [0.0, 1.0]:
        for iy in [0.0, 1.0]:
            for iz in [0.0, 1.0]:
                var p: Vector3 = node.to_global(raw.position + raw.size * Vector3(ix, iy, iz))
                lo = lo.min(p)
                hi = hi.max(p)
    return AABB(lo, hi - lo)

func _add_opening(node: MeshInstance3D, is_door: bool) -> void:
    var bb := _world_box(node)
    if bb.size.y < 0.22:
        return
    var center: Vector3 = bb.position + bb.size * 0.5
    for i in range(openings.size()):
        var previous: Dictionary = openings[i]
        var old_box: AABB = previous["bounds"]
        var old_center: Vector3 = old_box.position + old_box.size * 0.5
        # A window frame and its sash are the same cutout, do not cut twice.
        if is_door == bool(previous["is_door"]) and center.distance_to(old_center) < 0.33:
            if bb.size.x * bb.size.y * bb.size.z > old_box.size.x * old_box.size.y * old_box.size.z:
                openings[i] = {"bounds": bb, "source": node, "is_door": is_door}
            return
    openings.append({"bounds": bb, "source": node, "is_door": is_door})

func _opening_in_wall_local(wall: MeshInstance3D, source: MeshInstance3D) -> AABB:
    var raw: AABB = source.mesh.get_aabb()
    var low := Vector3(INF, INF, INF)
    var high := Vector3(-INF, -INF, -INF)
    for ix in [0.0, 1.0]:
        for iy in [0.0, 1.0]:
            for iz in [0.0, 1.0]:
                var world_pos: Vector3 = source.to_global(raw.position + raw.size * Vector3(ix, iy, iz))
                var local_pos: Vector3 = wall.to_local(world_pos)
                low = low.min(local_pos)
                high = high.max(local_pos)
    return AABB(low, high - low)

func _build_cutouts(walls: Array[MeshInstance3D]) -> void:
    for wall in walls:
        var raw: AABB = wall.mesh.get_aabb()
        # GLB may retain Blender's Z-up local vertices under a rotated parent.
        var up_local: Vector3 = wall.global_transform.basis.inverse() * Vector3.UP
        var vertical: int = 1
        if absf(up_local.x) > absf(up_local.y) and absf(up_local.x) > absf(up_local.z):
            vertical = 0
        elif absf(up_local.z) > absf(up_local.y) and absf(up_local.z) > absf(up_local.x):
            vertical = 2
        var axes: Array[int] = []
        for axis in [0, 1, 2]:
            if axis != vertical:
                axes.append(axis)
        var thin: int = axes[0] if raw.size[axes[0]] < raw.size[axes[1]] else axes[1]
        var along: int = axes[1] if thin == axes[0] else axes[0]
        var width: float = raw.size[along]
        var thickness: float = raw.size[thin]
        if thickness > 0.7 or width < 1.1:
            continue
        var boxes: Array[Dictionary] = []
        for opening in openings:
            var source: MeshInstance3D = opening["source"]
            var bb: AABB = _opening_in_wall_local(wall, source)
            var normal_mid: float = (raw.position[thin] + raw.end[thin]) * 0.5
            var opening_mid: float = (bb.position[thin] + bb.end[thin]) * 0.5
            if absf(normal_mid - opening_mid) > thickness * 0.5 + 0.62:
                continue
            var along_overlap: float = minf(raw.end[along], bb.end[along]) - maxf(raw.position[along], bb.position[along])
            if along_overlap < 0.15:
                continue
            if bb.end[vertical] < raw.position[vertical] or bb.position[vertical] > raw.end[vertical]:
                continue
            var bottom: float = bb.position[vertical] - 0.12
            var top: float = bb.end[vertical] + 0.12
            if bool(opening["is_door"]):
                if up_local[vertical] >= 0.0:
                    bottom = raw.position[vertical] - 0.12
                else:
                    top = raw.end[vertical] + 0.12
            bottom = maxf(bottom, raw.position[vertical] - 0.15)
            top = minf(top, raw.end[vertical] + 0.15)
            if top < bottom + 0.25:
                continue
            var cut_size := Vector3(maxf(bb.size.x + 0.16, 0.35), maxf(bb.size.y + 0.16, 0.35), maxf(bb.size.z + 0.16, 0.35))
            cut_size[vertical] = top - bottom
            var cut_center: Vector3 = bb.position + bb.size * 0.5
            cut_center[vertical] = (bottom + top) * 0.5
            cut_center[thin] = normal_mid
            cut_size[thin] = maxf(thickness + 0.70, 1.0)
            if boxes.size() < MAX_HOLES_PER_WALL:
                boxes.append({"position": cut_center, "size": cut_size})
        if boxes.is_empty():
            continue
        var csg := CSGMesh3D.new()
        csg.name = "DrabloCutout_" + wall.name
        wall.get_parent().add_child(csg)
        csg.global_transform = wall.global_transform
        csg.mesh = wall.mesh
        csg.material_override = wall.material_override
        csg.use_collision = true
        for b in boxes:
            var hole := CSGBox3D.new()
            hole.name = "Opening"
            hole.operation = CSGShape3D.OPERATION_SUBTRACTION
            hole.size = b["size"]
            hole.position = b["position"]
            csg.add_child(hole)
        csg_pairs.append({"source": wall, "csg": csg, "holes": boxes.size()})
    # CSG generation is deferred. Never hide original walls unless we have a valid result.
    await get_tree().process_frame
    await get_tree().process_frame
    for pair in csg_pairs:
        var source: MeshInstance3D = pair["source"]
        var csg: CSGMesh3D = pair["csg"]
        var created: Array = csg.get_meshes()
        var usable: bool = created.size() >= 2 and created[1] is Mesh
        if usable:
            var generated: Mesh = created[1]
            usable = generated.get_surface_count() > 0
        if not usable:
            failed_walls += 1
            csg.queue_free()
            continue
        source.visible = false
        # HouseTest creates collision children on imported meshes before this patch runs.
        # Keep their wall physics disabled, or the invisible old wall would still block doors.
        for child in source.get_children():
            if child is StaticBody3D:
                child.collision_layer = 0
                child.collision_mask = 0
        changed_walls += 1
        cut_count += int(pair["holes"])
    scan_report += " | Delik %d | Duvar onarim %d" % [cut_count, changed_walls]
    print("[DRABLO PORTAL] ", scan_report, " failed_wall_CSG=", failed_walls)
    _set_status("GLB: " + scan_report)
    if changed_walls == 0:
        push_warning("DRABLO GLB wall meshes did not support CSG. Upload house.glb for exact Blender-side geometry repair.")
