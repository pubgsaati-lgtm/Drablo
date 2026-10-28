extends Node3D
## Interactions for Home Builder GLB meshes.
## Door leaf meshes rotate independently of their frames and retain their collision.
## Only window glass surfaces are changed, not frames or walls.

const INTERACT_DISTANCE: float = 5.6
const OPEN_ANGLE: float = 1.47
const ROTATION_SPEED: float = 2.1

var player: CharacterBody3D
var camera: Camera3D
var doors: Array[Dictionary] = []
var glass_surfaces: int = 0
var prompt_label: Label
var aim_index: int = -1

func configure(house: Node3D, active_player: CharacterBody3D) -> void:
    player = active_player
    camera = active_player.get_node("Camera3D") as Camera3D
    var meshes: Array[MeshInstance3D] = []
    _collect_meshes(house, meshes)
    for mesh_node in meshes:
        _repair_glass(mesh_node)
        var object_name: String = _clean(mesh_node.name)
        if "door slab" in object_name or "door leaf" in object_name or "pocket leaf" in object_name:
            _register_door(mesh_node)
        elif "door" in object_name and not "frame" in object_name and not "handle" in object_name and not "knob" in object_name and not "casing" in object_name and not "swing" in object_name:
            if _is_plausible_door(mesh_node):
                _register_door(mesh_node)
    _make_prompt()
    print("[DRABLO] Home Builder: ", doors.size(), " door leaves; ", glass_surfaces, " glass surfaces repaired")
    if doors.is_empty():
        push_warning("Door leaf not found. Check Blender GLB object names: Door Slab / Door Leaf.")
    if glass_surfaces == 0:
        push_warning("No glazing surface recognized. Check the Blender material name: Door Window Glass.")

func _is_plausible_door(m: MeshInstance3D) -> bool:
    var bb: AABB = m.get_aabb()
    var tall: float = maxf(bb.size.x, maxf(bb.size.y, bb.size.z))
    var thin: float = minf(bb.size.x, minf(bb.size.y, bb.size.z))
    return tall > 1.4 and tall < 3.5 and thin < 0.45

func _clean(value: String) -> String:
    return value.to_lower().replace("_", " ").replace("-", " ")

func _collect_meshes(parent: Node, output: Array[MeshInstance3D]) -> void:
    if parent is MeshInstance3D:
        var m := parent as MeshInstance3D
        if m.mesh != null:
            output.append(m)
    for c in parent.get_children():
        _collect_meshes(c, output)

func _repair_glass(mesh_node: MeshInstance3D) -> void:
    if mesh_node.mesh == null:
        return
    var mesh_name: String = _clean(mesh_node.name)
    for surface in range(mesh_node.mesh.get_surface_count()):
        var original: Material = mesh_node.get_active_material(surface)
        var material_name: String = _clean(original.resource_name) if original != null else ""
        material_name += " " + _clean(mesh_node.mesh.surface_get_name(surface))
        var is_glass: bool = ("glass" in material_name or "glazing" in material_name or "window pane" in material_name)
        # Home Builder sash meshes often use trim slots 0/1 and glass slot 2.
        if not is_glass and ("sash" in mesh_name or "window pane" in mesh_name):
            is_glass = (surface == 2 and mesh_node.mesh.get_surface_count() >= 3) or mesh_node.mesh.get_surface_count() == 1
        if not is_glass:
            continue
        var transparent: StandardMaterial3D
        if original is StandardMaterial3D:
            transparent = original.duplicate() as StandardMaterial3D
        else:
            transparent = StandardMaterial3D.new()
        transparent.resource_name = "DRABLO Transparent Glass"
        transparent.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
        transparent.albedo_color = Color(0.80, 0.90, 0.96, 0.14)
        transparent.roughness = 0.09
        transparent.metallic = 0.02
        transparent.cull_mode = BaseMaterial3D.CULL_DISABLED
        mesh_node.set_surface_override_material(surface, transparent)
        glass_surfaces += 1

func _register_door(door: MeshInstance3D) -> void:
    var box: AABB = door.get_aabb()
    var min_corner := Vector3(INF, INF, INF)
    var max_corner := Vector3(-INF, -INF, -INF)
    for ix in [0.0, 1.0]:
        for iy in [0.0, 1.0]:
            for iz in [0.0, 1.0]:
                var p: Vector3 = door.to_global(box.position + Vector3(box.size.x * ix, box.size.y * iy, box.size.z * iz))
                min_corner = min_corner.min(p)
                max_corner = max_corner.max(p)
    var width_x: float = max_corner.x - min_corner.x
    var width_z: float = max_corner.z - min_corner.z
    var center: Vector3 = (min_corner + max_corner) * 0.5
    var hinge: Vector3 = center
    # An arbitrary edge is used until hinge metadata is provided by Blender.
    if width_x >= width_z:
        hinge.x = min_corner.x
    else:
        hinge.z = min_corner.z
    doors.append({
        "mesh": door,
        "closed": door.global_transform,
        "center": center,
        "hinge": hinge,
        "angle": 0.0,
        "target": 0.0
    })

func _make_prompt() -> void:
    var layer := CanvasLayer.new()
    layer.name = "DoorPromptLayer"
    add_child(layer)
    prompt_label = Label.new()
    prompt_label.position = Vector2(16.0, 81.0)
    prompt_label.add_theme_font_size_override("font_size", 18)
    prompt_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.73))
    layer.add_child(prompt_label)
    var count_label := Label.new()
    count_label.position = Vector2(16.0, 110.0)
    count_label.text = "GLB KAPI: %d | CAM YUZEYI: %d" % [doors.size(), glass_surfaces]
    count_label.add_theme_font_size_override("font_size", 14)
    count_label.add_theme_color_override("font_color", Color(0.92, 0.85, 0.63))
    layer.add_child(count_label)

func _process(delta: float) -> void:
    if player == null or camera == null:
        return
    aim_index = _get_nearest_aimed_door()
    if prompt_label != null:
        prompt_label.text = ""
        if aim_index >= 0:
            var door_state: Dictionary = doors[aim_index]
            prompt_label.text = "[E] KAPIYI KAPAT" if absf(float(door_state["target"])) > 0.2 else "[E] KAPIYI AC"
    for i in range(doors.size()):
        var state: Dictionary = doors[i]
        var angle: float = move_toward(float(state["angle"]), float(state["target"]), ROTATION_SPEED * delta)
        if is_equal_approx(angle, float(state["angle"])):
            continue
        state["angle"] = angle
        var pivot: Vector3 = state["hinge"]
        var base: Transform3D = state["closed"]
        var rotate_around_hinge := Transform3D(Basis(Vector3.UP, angle), pivot) * Transform3D(Basis.IDENTITY, -pivot)
        var mesh_node: MeshInstance3D = state["mesh"]
        mesh_node.global_transform = rotate_around_hinge * base
        doors[i] = state

func _get_nearest_aimed_door() -> int:
    var best_index: int = -1
    var best_distance: float = INTERACT_DISTANCE
    var eye: Vector3 = camera.global_position
    var direction: Vector3 = -camera.global_transform.basis.z.normalized()
    for i in range(doors.size()):
        var state: Dictionary = doors[i]
        var center: Vector3 = state["center"]
        var to_door: Vector3 = center - eye
        var distance: float = to_door.length()
        if distance > best_distance or distance < 0.01:
            continue
        # Keep the prompt focused near the center of the screen, not on every nearby door.
        if direction.dot(to_door.normalized()) < 0.35:
            continue
        best_index = i
        best_distance = distance
    return best_index

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_E:
        aim_index = _get_nearest_aimed_door()
        if aim_index >= 0:
            var state: Dictionary = doors[aim_index]
            if absf(float(state["target"])) > 0.2:
                state["target"] = 0.0
            else:
                var center: Vector3 = state["center"]
                var hinge: Vector3 = state["hinge"]
                var away: Vector3 = Vector3.UP.cross(center - hinge)
                var side: float = (player.global_position - center).dot(away)
                state["target"] = -OPEN_ANGLE if side >= 0.0 else OPEN_ANGLE
            doors[aim_index] = state
            if prompt_label != null:
                prompt_label.text = "KAPI HAREKET EDIYOR - " + str(state["mesh"].name)
