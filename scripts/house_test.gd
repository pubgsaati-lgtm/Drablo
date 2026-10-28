extends Node3D
## DRABLO: test house and automatically imported Blender house.
## F flashlight, L indoor light, N day/night, R temporary roof.

@onready var house_root: Node3D = $House
@onready var roof_root: Node3D = $RoofTest
@onready var player: CharacterBody3D = $Player
@onready var sky_light: DirectionalLight3D = $NightSkyLight
@onready var kitchen_light: OmniLight3D = $KitchenLight
@onready var world_env: WorldEnvironment = $WorldEnvironment

var night: bool = true
var imported_house: bool = false
var custom_roof: bool = false
var model_has_baked_openings: bool = false
var info_label: Label
var weather_controller: Node3D
var house_interactions: Node3D
var house_portals: Node3D

func _ready() -> void:
    _setup_environment()
    imported_house = _load_blender_house()
    if not imported_house:
        _make_demo_house()
    if imported_house and not model_has_baked_openings:
        house_portals = preload("res://scripts/house_portals.gd").new()
        house_portals.name = "HousePortals"
        add_child(house_portals)
        house_portals.call("configure", house_root)
    house_interactions = preload("res://scripts/house_interactions.gd").new()
    house_interactions.name = "HouseInteractions"
    add_child(house_interactions)
    house_interactions.call("configure", house_root, player)
    _create_temp_roof()
    weather_controller = preload("res://scripts/weather_controller.gd").new()
    weather_controller.name = "WeatherController"
    add_child(weather_controller)
    weather_controller.connect("weather_changed", _refresh_lighting)
    weather_controller.call("configure", player, world_env, sky_light)
    _create_ui()
    _refresh_lighting()
    var toolkit: CanvasLayer = preload("res://scripts/asset_toolkit.gd").new()
    toolkit.name = "DrabloAssetToolkit"
    add_child(toolkit)
    toolkit.call("configure", house_root, player)

func _setup_environment() -> void:
    if world_env.environment != null:
        return
    var environment := Environment.new()
    var panorama := PanoramaSkyMaterial.new()
    panorama.panorama = preload("res://assets/materials/NightSkyHDRI016A_2K_HDR.exr")
    var sky := Sky.new()
    sky.sky_material = panorama
    environment.sky = sky
    environment.background_energy_multiplier = 0.25
    environment.background_mode = Environment.BG_SKY
    environment.background_color = Color(0.014, 0.020, 0.032)
    environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color = Color(0.38, 0.45, 0.60)
    environment.ambient_light_energy = 0.3
    environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    world_env.environment = environment

func _load_blender_house() -> bool:
    var existing := house_root.get_node_or_null("BlenderHouse")
    if existing != null:
        model_has_baked_openings = existing.find_child("DRABLO_BakedOpenings", true, false) != null
        return true
    if not ResourceLoader.exists("res://assets/house.glb"):
        return false
    var packed := load("res://assets/house.glb") as PackedScene
    if packed == null:
        push_warning("house.glb load failed, demo house selected")
        return false
    var model := packed.instantiate()
    model_has_baked_openings = model.find_child("DRABLO_BakedOpenings", true, false) != null
    model.name = "BlenderHouse"
    house_root.add_child(model)
    preload("res://scripts/house_materials.gd").apply(model)
    _attach_collision(model)
    var meshes: Array[MeshInstance3D] = []
    _find_meshes(model, meshes)
    for m in meshes:
        if "roof" in m.name.to_lower() or "çatı" in m.name.to_lower() or "cati" in m.name.to_lower():
            custom_roof = true
    if meshes.size() > 0:
        var bounds := _mesh_bounds(meshes)
        var cx: float = bounds.position.x + bounds.size.x * 0.5
        var cz: float = bounds.position.z + bounds.size.z * 0.5
        player.global_position = Vector3(cx, maxf(1.05, bounds.position.y + 1.05), bounds.end.z + 3.0)
        player.look_at(Vector3(cx, player.global_position.y, cz), Vector3.UP)
        _solid_box(self, "Temporary Yard", Vector3(cx, bounds.position.y - 0.19, cz), Vector3(maxf(bounds.size.x + 16.0, 24.0), 0.32, maxf(bounds.size.z + 16.0, 24.0)), Color(0.14, 0.18, 0.14))
    print("DRABLO imported meshes: ", meshes.size())
    return true

func _attach_collision(node: Node) -> void:
    if node is MeshInstance3D:
        var mi := node as MeshInstance3D
        if mi.mesh != null and not _has_static_parent(node):
            var body := StaticBody3D.new()
            body.name = "ImportedMeshCollision"
            mi.add_child(body)
            var shape := CollisionShape3D.new()
            shape.shape = mi.mesh.create_trimesh_shape()
            body.add_child(shape)
    for child in node.get_children():
        if child.name != "ImportedMeshCollision":
            _attach_collision(child)

func _has_static_parent(node: Node) -> bool:
    var ancestor := node.get_parent()
    while ancestor != null and ancestor != house_root:
        if ancestor is StaticBody3D:
            return true
        ancestor = ancestor.get_parent()
    return false

func _find_meshes(node: Node, output: Array[MeshInstance3D]) -> void:
    if node is MeshInstance3D:
        var mi := node as MeshInstance3D
        if mi.mesh != null:
            output.append(mi)
    for child in node.get_children():
        _find_meshes(child, output)

func _mesh_bounds(meshes: Array[MeshInstance3D]) -> AABB:
    var low := Vector3(INF, INF, INF)
    var high := Vector3(-INF, -INF, -INF)
    for m in meshes:
        var local_aabb := m.get_aabb()
        for x in [0.0, 1.0]:
            for y in [0.0, 1.0]:
                for z in [0.0, 1.0]:
                    var p := m.to_global(local_aabb.position + Vector3(local_aabb.size.x * x, local_aabb.size.y * y, local_aabb.size.z * z))
                    low = low.min(p)
                    high = high.max(p)
    if not is_finite(low.x):
        return AABB(Vector3(-4, 0, -4), Vector3(8, 3, 8))
    return AABB(low, high - low)

func _make_demo_house() -> void:
    var wall := Color(0.58, 0.57, 0.54)
    _solid_box(house_root, "Garden Ground", Vector3(0, -0.31, 0), Vector3(44, 0.28, 44), Color(0.15, 0.20, 0.15))
    _solid_box(house_root, "Floor Old Planks", Vector3(0, -0.11, 0), Vector3(8, 0.24, 8), Color(0.26, 0.18, 0.12))
    _solid_box(house_root, "North Wall", Vector3(0, 1.5, -4), Vector3(8.2, 3, 0.19), wall)
    _solid_box(house_root, "West Wall", Vector3(-4, 1.5, 0), Vector3(0.19, 3, 8.2), wall)
    _solid_box(house_root, "East Wall", Vector3(4, 1.5, 0), Vector3(0.19, 3, 8.2), wall)
    _solid_box(house_root, "South Wall Left", Vector3(-2.63, 1.5, 4), Vector3(2.95, 3, 0.19), wall)
    _solid_box(house_root, "South Wall Right", Vector3(2.63, 1.5, 4), Vector3(2.95, 3, 0.19), wall)
    _solid_box(house_root, "South Door Header", Vector3(0, 2.62, 4), Vector3(2.35, 0.76, 0.19), wall)
    _solid_box(house_root, "Kitchen Partition Left", Vector3(-2.35, 1.5, -0.9), Vector3(3.3, 3, 0.16), wall)
    _solid_box(house_root, "Kitchen Partition Right", Vector3(2.35, 1.5, -0.9), Vector3(3.3, 3, 0.16), wall)
    _solid_box(house_root, "Kitchen Door Header", Vector3(0, 2.55, -0.9), Vector3(1.4, 0.9, 0.16), wall)
    _solid_box(house_root, "Kitchen Tile Floor", Vector3(0, 0.023, -2.45), Vector3(7.7, 0.025, 2.8), Color(0.38, 0.39, 0.37))
    _solid_box(house_root, "Kitchen Counter", Vector3(2, 0.45, -3.50), Vector3(2.8, 0.9, 0.75), Color(0.3, 0.23, 0.19))
    _solid_box(house_root, "Countertop", Vector3(2, 0.94, -3.50), Vector3(2.95, 0.09, 0.88), Color(0.19, 0.19, 0.18))
    _solid_box(house_root, "Dining Table", Vector3(-1.4, 0.68, 1.4), Vector3(1.5, 0.11, 0.85), Color(0.29, 0.17, 0.1))
    for x in [-2.05, -0.75]:
        for z in [1.1, 1.7]:
            _solid_box(house_root, "Table Leg", Vector3(x, 0.33, z), Vector3(0.1, 0.66, 0.1), Color(0.2, 0.12, 0.07))

func _create_temp_roof() -> void:
    if roof_root.get_child_count() > 0:
        return
    if custom_roof:
        roof_root.visible = false
        return
    var meshes: Array[MeshInstance3D] = []
    _find_meshes(house_root, meshes)
    if meshes.is_empty():
        return
    var b := _mesh_bounds(meshes)
    if not imported_house:
        b = AABB(Vector3(-4.1, 0, -4.1), Vector3(8.2, 3.0, 8.2))
    var width: float = maxf(b.size.x + 0.9, 3.0)
    var depth: float = maxf(b.size.z + 0.9, 3.0)
    var cx: float = b.position.x + b.size.x * 0.5
    var cz: float = b.position.z + b.size.z * 0.5
    var half: float = width * 0.5
    var rise: float = half * 0.35
    var angle: float = atan2(rise, half)
    var length: float = sqrt(half * half + rise * rise) + 0.18
    var height: float = b.end.y + 0.04
    var color := Color(0.13, 0.14, 0.16)
    _solid_box(roof_root, "Roof Left", Vector3(cx - half * 0.5, height + rise * 0.5, cz), Vector3(length, 0.14, depth), color, angle)
    _solid_box(roof_root, "Roof Right", Vector3(cx + half * 0.5, height + rise * 0.5, cz), Vector3(length, 0.14, depth), color, -angle)
    roof_root.visible = false

func _solid_box(parent: Node3D, object_name: String, p: Vector3, dimensions: Vector3, tint: Color, angle: float = 0.0) -> void:
    var body := StaticBody3D.new()
    body.name = object_name
    parent.add_child(body)
    body.position = p
    body.rotation.z = angle
    var mi := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = dimensions
    mi.mesh = mesh
    var mat := StandardMaterial3D.new()
    mat.albedo_color = tint
    mat.roughness = 0.85
    mi.material_override = mat
    body.add_child(mi)
    var collision := CollisionShape3D.new()
    var box_shape := BoxShape3D.new()
    box_shape.size = dimensions
    collision.shape = box_shape
    body.add_child(collision)

func _create_ui() -> void:
    var layer := CanvasLayer.new()
    add_child(layer)
    var help := Label.new()
    help.position = Vector2(16, 14)
    help.text = "DRABLO | WASD | F Flash | E Door | T TOOLKIT | 0-4 Hava | N Gece | R Cati | L Isik | Esc"
    help.add_theme_color_override("font_color", Color(0.92, 0.88, 0.79))
    help.add_theme_font_size_override("font_size", 18)
    layer.add_child(help)
    info_label = Label.new()
    info_label.position = Vector2(16, 45)
    info_label.add_theme_color_override("font_color", Color(0.86, 0.79, 0.62))
    info_label.add_theme_font_size_override("font_size", 16)
    layer.add_child(info_label)
    _refresh_status()

func _refresh_lighting() -> void:
    sky_light.light_energy = 0.24 if night else 1.35
    sky_light.light_color = Color(0.46, 0.59, 0.84) if night else Color(1, 0.96, 0.87)
    var environment := world_env.environment
    environment.background_mode = Environment.BG_SKY if night else Environment.BG_COLOR
    environment.background_color = Color(0.014, 0.020, 0.032) if night else Color(0.48, 0.64, 0.79)
    environment.ambient_light_energy = 0.30 if night else 0.72
    if weather_controller != null:
        weather_controller.call("apply_lighting", sky_light.light_energy, environment.ambient_light_energy)
    _refresh_status()

func _refresh_status() -> void:
    if info_label == null:
        return
    var source := "BLENDER house.glb" if imported_house else "DEMO EV (house.glb yok)"
    var weather_name: String = "ACIK"
    if weather_controller != null:
        weather_name = str(weather_controller.call("get_weather_name"))
    info_label.text = source + " | " + ("GECE" if night else "GUNDUZ") + " | CATI " + ("ACIK" if roof_root.visible else "GIZLI") + " | ISIK " + ("ACIK" if kitchen_light.visible else "KAPALI") + " | HAVA " + weather_name

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo:
        match event.physical_keycode:
            KEY_R:
                roof_root.visible = not roof_root.visible
                _refresh_status()
            KEY_N:
                night = not night
                _refresh_lighting()
            KEY_L:
                kitchen_light.visible = not kitchen_light.visible
                _refresh_status()
