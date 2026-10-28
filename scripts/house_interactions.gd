extends Node3D
## DRABLO / Home Builder: group real door leaves, never animate wall fillers or frames.
## Door Slab / Door Leaf mesh groups share a single hinge and target angle.
const INTERACT_DISTANCE: float = 3.6
const OPEN_ANGLE: float = 1.42
const ROTATION_SPEED: float = 1.85
const GROUP_DISTANCE: float = 0.68

var player: CharacterBody3D
var camera: Camera3D
var doors: Array[Dictionary] = []
var glass_surfaces: int = 0
var door_leaf_count: int = 0
var prompt_label: Label
var debug_label: Label
var aim_index: int = -1
var action_text: String = ""
var action_left: float = 0.0

func configure(house: Node3D, active_player: CharacterBody3D) -> void:
    player = active_player
    camera = active_player.get_node("Camera3D") as Camera3D
    var meshes: Array[MeshInstance3D] = []
    _collect_meshes(house, meshes)
    var leaf_meshes: Array[MeshInstance3D] = []
    var accessories: Array[MeshInstance3D] = []
    for m in meshes:
        if not house.has_meta("editor_authored"):
            _repair_glass(m)
        var n: String = _clean(m.name)
        # Never accept generic "Door": those meshes may be boolean cutters or
        # placeholder covers, while "Door Slab" is the real Home Builder leaf.
        if _is_real_door_leaf(n):
            leaf_meshes.append(m)
        elif _is_door_hardware(n):
            accessories.append(m)
    for leaf in leaf_meshes:
        _add_leaf(leaf)
    for item in accessories:
        _attach_nearest_handle(item)
    _finish_groups()
    _make_prompt()
    print("[DRABLO DOORS] Real leaves=", door_leaf_count,
          " door groups=", doors.size(), " glass=", glass_surfaces)
    for i in range(doors.size()):
        var d: Dictionary = doors[i]
        var parts: Array = d["parts"]
        var names := PackedStringArray()
        for part in parts:
            var obj: MeshInstance3D = part["mesh"]
            names.append(obj.name)
        print("[DRABLO DOORS] Group ", i, " hinge=", d["hinge"], " center=", d["center"], " meshes=", ", ".join(names))
    if doors.is_empty():
        push_warning("No real Door Slab / Door Leaf meshes detected. Need house.glb to inspect mesh names.")

func _clean(value: String) -> String:
    return value.to_lower().replace("_", " ").replace("-", " ")

func _is_real_door_leaf(n: String) -> bool:
    return ("door slab" in n or "door leaf" in n or "pocket leaf" in n
        or "barn door" in n or "bi fold panel" in n or "sliding panel" in n)

func _is_door_hardware(n: String) -> bool:
    return ("door handle" in n or "door knob" in n or "door hardware" in n
        or ("handle" in n and "window" not in n and "sash" not in n)
        or ("knob" in n and "window" not in n))

func _collect_meshes(node: Node, output: Array[MeshInstance3D]) -> void:
    if node is MeshInstance3D:
        var mi := node as MeshInstance3D
        if mi.mesh != null:
            output.append(mi)
    for child in node.get_children():
        _collect_meshes(child, output)

func _bounds(node: MeshInstance3D) -> AABB:
    var b: AABB = node.get_aabb()
    var lo := Vector3(INF, INF, INF)
    var hi := Vector3(-INF, -INF, -INF)
    for ix in [0.0, 1.0]:
        for iy in [0.0, 1.0]:
            for iz in [0.0, 1.0]:
                var p: Vector3 = node.to_global(b.position + b.size * Vector3(ix, iy, iz))
                lo = lo.min(p)
                hi = hi.max(p)
    return AABB(lo, hi - lo)

func _center(m: MeshInstance3D) -> Vector3:
    var b := _bounds(m)
    return b.position + b.size * 0.5

func _horizontal_distance(a: Vector3, b: Vector3) -> float:
    return Vector2(a.x - b.x, a.z - b.z).length()

func _part(m: MeshInstance3D) -> Dictionary:
    return {"mesh": m, "original": m.global_transform}

func _add_leaf(mesh_node: MeshInstance3D) -> void:
    var c: Vector3 = _center(mesh_node)
    var best: int = -1
    var best_distance: float = GROUP_DISTANCE
    for i in range(doors.size()):
        var state: Dictionary = doors[i]
        var previous: Vector3 = state["center"]
        var distance: float = _horizontal_distance(previous, c)
        if distance < best_distance and absf(previous.y - c.y) < 0.82:
            best_distance = distance
            best = i
    if best < 0:
        doors.append({
            "center": c,
            "bounds": _bounds(mesh_node),
            "parts": [_part(mesh_node)],
            "hinge": c,
            "angle": 0.0,
            "target": 0.0
        })
    else:
        var state: Dictionary = doors[best]
        var all_parts: Array = state["parts"]
        all_parts.append(_part(mesh_node))
        state["parts"] = all_parts
        var b: AABB = state["bounds"]
        var union_b: AABB = b.merge(_bounds(mesh_node))
        state["bounds"] = union_b
        state["center"] = union_b.position + union_b.size * 0.5
        doors[best] = state
    door_leaf_count += 1

func _attach_nearest_handle(handle: MeshInstance3D) -> void:
    var c: Vector3 = _center(handle)
    var best: int = -1
    var min_dist: float = 1.55
    for i in range(doors.size()):
        var d: Dictionary = doors[i]
        var target: Vector3 = d["center"]
        var distance: float = c.distance_to(target)
        if distance < min_dist:
            min_dist = distance
            best = i
    if best >= 0:
        var state: Dictionary = doors[best]
        var parts: Array = state["parts"]
        parts.append(_part(handle))
        state["parts"] = parts
        doors[best] = state

func _finish_groups() -> void:
    for i in range(doors.size()):
        var state: Dictionary = doors[i]
        var b: AABB = state["bounds"]
        var center: Vector3 = b.position + b.size * 0.5
        var hinge: Vector3 = center
        # Choose the horizontal width axis from the whole leaf group bounds.
        # Never use mesh-local axes: Blender GLB may rotate them 90 degrees.
        var axis_x: bool = b.size.x >= b.size.z
        if axis_x:
            hinge.x = b.position.x
        else:
            hinge.z = b.position.z
        state["hinge"] = hinge
        state["center"] = center
        doors[i] = state

func _repair_glass(mesh_node: MeshInstance3D) -> void:
    if mesh_node.mesh == null:
        return
    var n: String = _clean(mesh_node.name)
    for surf in range(mesh_node.mesh.get_surface_count()):
        var original: Material = mesh_node.get_active_material(surf)
        var mat_name: String = _clean(original.resource_name) if original != null else ""
        if mesh_node.mesh is ArrayMesh:
            mat_name += " " + _clean(mesh_node.mesh.surface_get_name(surf))
        var is_glass: bool = ("glass" in mat_name or "glazing" in mat_name or "window pane" in mat_name)
        if not is_glass and ("sash" in n or "window pane" in n):
            # Do not turn a one-surface sash/frame into a fully transparent panel.
            is_glass = surf == 2 and mesh_node.mesh.get_surface_count() >= 3
        if not is_glass:
            continue
        var mat := StandardMaterial3D.new()
        mat.resource_name = "DRABLO Transparent Glass"
        mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        mat.albedo_color = Color(0.80, 0.9, 0.96, 0.12)
        mat.roughness = 0.08
        mat.cull_mode = BaseMaterial3D.CULL_DISABLED
        mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
        mesh_node.set_surface_override_material(surf, mat)
        glass_surfaces += 1

func _make_prompt() -> void:
    var layer := CanvasLayer.new()
    layer.name = "DoorPromptLayer"
    add_child(layer)
    prompt_label = Label.new()
    prompt_label.position = Vector2(16, 83)
    prompt_label.add_theme_font_size_override("font_size", 18)
    prompt_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.73))
    layer.add_child(prompt_label)
    debug_label = Label.new()
    debug_label.position = Vector2(16, 110)
    debug_label.add_theme_font_size_override("font_size", 14)
    debug_label.add_theme_color_override("font_color", Color(0.92, 0.85, 0.63))
    debug_label.text = "GERCEK KAPI: %d | PARCA: %d | CAM: %d" % [doors.size(), door_leaf_count, glass_surfaces]
    layer.add_child(debug_label)

func _process(delta: float) -> void:
    if player == null or camera == null:
        return
    aim_index = _find_target()
    action_left = maxf(action_left - delta, 0.0)
    if prompt_label != null:
        prompt_label.text = action_text if action_left > 0.0 else ""
        if aim_index >= 0 and action_left <= 0.0:
            var d: Dictionary = doors[aim_index]
            prompt_label.text = "[E] KAPIYI KAPAT" if absf(float(d["target"])) > 0.2 else "[E] KAPIYI AC"
    for i in range(doors.size()):
        var d: Dictionary = doors[i]
        var angle: float = move_toward(float(d["angle"]), float(d["target"]), ROTATION_SPEED * delta)
        if is_equal_approx(angle, float(d["angle"])):
            continue
        d["angle"] = angle
        var pivot: Vector3 = d["hinge"]
        var around_hinge: Transform3D = (
            Transform3D(Basis(Vector3.UP, angle), pivot)
            * Transform3D(Basis.IDENTITY, -pivot))
        var parts: Array = d["parts"]
        for part in parts:
            var m: MeshInstance3D = part["mesh"]
            if is_instance_valid(m):
                var original: Transform3D = part["original"]
                m.global_transform = around_hinge * original
        doors[i] = d

func _find_target() -> int:
    var result: int = -1
    var best: float = INTERACT_DISTANCE
    var eye: Vector3 = camera.global_position
    var forward: Vector3 = -camera.global_transform.basis.z.normalized()
    for i in range(doors.size()):
        var d: Dictionary = doors[i]
        var mid: Vector3 = d["center"]
        var to: Vector3 = mid - eye
        var dist: float = to.length()
        if dist < 0.01 or dist > best or forward.dot(to.normalized()) < 0.30:
            continue
        best = dist
        result = i
    return result

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_E:
        aim_index = _find_target()
        if aim_index < 0:
            action_text = "KAPI ALGILANMADI"
            action_left = 1.7
            return
        var d: Dictionary = doors[aim_index]
        var opening: bool = absf(float(d["target"])) < 0.2
        if opening:
            var center: Vector3 = d["center"]
            var hinge: Vector3 = d["hinge"]
            var normal: Vector3 = Vector3.UP.cross(center - hinge).normalized()
            var side: float = (player.global_position - center).dot(normal)
            d["target"] = -OPEN_ANGLE if side >= 0.0 else OPEN_ANGLE
        else:
            d["target"] = 0.0
        doors[aim_index] = d
        var moved_parts: Array = d["parts"]
        action_text = "KAPI ACILIYOR (%d PARCA)" % moved_parts.size() if opening else "KAPI KAPANIYOR"
        action_left = 1.5
        print("[DRABLO DOORS] ", action_text, " group=", aim_index)

