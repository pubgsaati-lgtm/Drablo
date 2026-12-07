extends Node3D
## assets/props/props_layout.json icindeki proplari sahneye koyar.
## Her prop icin bounding box'tan basit StaticBody3D carpisma kutusu uretir.
const LAYOUT := "res://assets/props/props_layout.json"
const PROP_DIR := "res://assets/props/"
var placed: Array[Node3D] = []
var missing: Array[String] = []

func _ready() -> void:
    load_layout()

func load_layout() -> void:
    for n in placed:
        n.queue_free()
    placed.clear()
    missing.clear()
    if not FileAccess.file_exists(LAYOUT):
        return
    var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(LAYOUT))
    if typeof(data) != TYPE_DICTIONARY:
        push_warning("props_layout.json okunamadi")
        return
    for item in data.get("items", []):
        _place(item)

func _place(item: Dictionary) -> void:
    var prop: String = item.get("prop", "")
    var path := PROP_DIR + prop + ".glb"
    if not ResourceLoader.exists(path):
        missing.append(prop)
        return
    var scene: PackedScene = load(path)
    var inst: Node3D = scene.instantiate()
    var p: Array = item.get("pos", [0, 0, 0])
    inst.position = Vector3(p[0], p[1], p[2])
    inst.rotation_degrees.y = float(item.get("rot_y", 0.0))
    inst.name = "%s_%d" % [prop, placed.size()]
    add_child(inst)
    if item.get("collide", true):
        _add_box_collision(inst)
    placed.append(inst)

func _add_box_collision(inst: Node3D) -> void:
    var box := AABB()
    var first := true
    for m in inst.find_children("*", "MeshInstance3D", true, false):
        var mi := m as MeshInstance3D
        var b := inst.global_transform.affine_inverse() * mi.global_transform * mi.get_aabb()
        box = b if first else box.merge(b)
        first = false
    if first:
        return
    var body := StaticBody3D.new()
    var shape := CollisionShape3D.new()
    var bs := BoxShape3D.new()
    bs.size = box.size
    shape.shape = bs
    shape.position = box.get_center()
    body.add_child(shape)
    inst.add_child(body)
