extends Node3D
## Playable empty house. Runtime bodies remain children of the moving door leaves.
const SPAWN := Vector3(-3.31, 0.94, 2.85)
const Interactions = preload("res://scripts/drablo_studio_interactions.gd")
const Toolkit = preload("res://scripts/asset_toolkit.gd")
const PropsPlacer = preload("res://scripts/props_placer.gd")
var interactions: Node3D
var daytime := true
var room_lights: Node3D

func _ready() -> void:
    $Player.position = SPAWN
    _prepare_house()
    _make_yard()
    _make_stair_ramp()
    _make_lights()
    var props := PropsPlacer.new()
    props.name = "Props"
    add_child(props)
    interactions = Interactions.new()
    interactions.name = "Interactions"
    add_child(interactions)
    var toolkit := Toolkit.new()
    toolkit.name = "AssetToolkit"
    add_child(toolkit)
    toolkit.configure($House, $Player)
    _make_help()
    _set_daytime()

func _prepare_house() -> void:
    for node in $House.find_children("*", "Node3D", true, false):
        if str(node.name).begins_with("Kapi_") and str(node.name).ends_with("_Mentese"):
            node.set_meta("drablo_interaction", {"kind":"rotate", "axis":1, "amount":90.0,
                "pivot":Vector3.ZERO, "duration":0.65, "distance":1.2, "label":"Kapı"})
        elif node.name == "Garaj_Kapisi_Kok":
            var panel := node.get_child(0) as MeshInstance3D
            var bounds: AABB = panel.transform * panel.get_aabb()
            # Tilt inward around the lintel, keeping the open panel below the roof.
            node.set_meta("drablo_interaction", {"kind":"rotate", "axis":0, "amount":90.0,
                "pivot":Vector3(0,bounds.end.y,0), "duration":1.8, "distance":1.2, "label":"Garaj kapısı"})
        if node is MeshInstance3D and node.mesh != null:
            # Replace the stair treads with one walkable wedge; railings keep collision.
            if not str(node.name).begins_with("Cube_278_") and not str(node.name).begins_with("Cube.278_"):
                node.create_trimesh_collision()
            if str(node.name).begins_with("Cam_"):
                node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _make_yard() -> void:
    var body := StaticBody3D.new()
    body.name = "Yard"
    body.position = Vector3(1.5,-0.16,-4.5)
    add_child(body)
    var mesh := MeshInstance3D.new()
    var box := BoxMesh.new()
    box.size = Vector3(44,0.3,36)
    mesh.mesh = box
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(0.12,0.17,0.11)
    mat.roughness = 1.0
    mesh.material_override = mat
    body.add_child(mesh)
    var shape := CollisionShape3D.new()
    var collision := BoxShape3D.new()
    collision.size = box.size
    shape.shape = collision
    body.add_child(shape)

func _make_stair_ramp() -> void:
    var body := StaticBody3D.new()
    body.name = "StairRamp"
    add_child(body)
    var shape := ConvexPolygonShape3D.new()
    # Blender's +Y stair run becomes Godot -Z. Top matches upper floor at 3.02m.
    shape.points = PackedVector3Array([
        Vector3(-3.21,-0.05,-3.30),Vector3(-1.68,-0.05,-3.30),
        Vector3(-3.21,0.03,-3.30),Vector3(-1.68,0.03,-3.30),
        Vector3(-3.21,2.94,-7.40),Vector3(-1.68,2.94,-7.40),
        Vector3(-3.21,3.02,-7.40),Vector3(-1.68,3.02,-7.40),
        Vector3(-3.21,2.94,-7.80),Vector3(-1.68,2.94,-7.80),
        Vector3(-3.21,3.02,-7.80),Vector3(-1.68,3.02,-7.80)])
    var collision := CollisionShape3D.new()
    collision.shape = shape
    body.add_child(collision)

func _make_lights() -> void:
    room_lights = Node3D.new()
    room_lights.name = "RoomLights"
    add_child(room_lights)
    for pos in [Vector3(-7,2.4,-4),Vector3(-7,2.4,-10),Vector3(0,2.4,-1),
            Vector3(0,2.4,-5),Vector3(9,2.4,-4),Vector3(-7,5.4,-1),
            Vector3(-7,5.4,-10),Vector3(0,5.4,-1),Vector3(0,5.4,-10),Vector3(-3.5,5.4,-6)]:
        var light := OmniLight3D.new()
        light.position = pos
        light.light_color = Color(1.0,0.84,0.65)
        light.light_energy = 0.9
        light.omni_range = 7.0
        light.shadow_enabled = true
        room_lights.add_child(light)

func _make_help() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
    var text := Label.new()
    text.position = Vector2(20,16)
    text.text = "DRABLO | WASD Yürü | E Kapı | F Fener | N Gece/Gündüz | L Işık | T Materyaller | Esc Fare"
    text.add_theme_font_size_override("font_size",17)
    text.add_theme_color_override("font_shadow_color",Color.BLACK)
    text.add_theme_constant_override("shadow_offset_x",2)
    text.add_theme_constant_override("shadow_offset_y",2)
    layer.add_child(text)
    var crosshair := Label.new()
    crosshair.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    crosshair.text = "·"
    crosshair.position = Vector2(796,438)
    crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
    layer.add_child(crosshair)

func _set_daytime() -> void:
    var env: Environment = $WorldEnvironment.environment
    env.background_color = Color(0.42,0.55,0.68) if daytime else Color(0.012,0.018,0.03)
    env.ambient_light_energy = 0.55 if daytime else 0.15
    $Sun.light_energy = 0.9 if daytime else 0.12
    $Sun.light_color = Color(1.0,0.94,0.84) if daytime else Color(0.42,0.55,0.8)

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo:
        if event.physical_keycode == KEY_N:
            daytime = not daytime
            _set_daytime()
        elif event.physical_keycode == KEY_L:
            room_lights.visible = not room_lights.visible
