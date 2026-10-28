extends RefCounted
## Imported geometry stays separate; materials can be edited without re-exporting Blender.
static func apply(root: Node) -> void:
    if root.name == "BlenderHouse":
        var kitchen := MeshInstance3D.new()
        kitchen.name = "KitchenTileFloor"
        var plane := PlaneMesh.new()
        plane.size = Vector2(5.8, 2.5)
        plane.material = preload("res://assets/materials/tile.tres")
        kitchen.mesh = plane
        root.add_child(kitchen)
        kitchen.position = Vector3(3.0, 0.016, -1.5)
    if root is MeshInstance3D:
        var mi := root as MeshInstance3D
        if mi.mesh != null:
            var label := mi.name.to_lower()
            for i in range(mi.mesh.get_surface_count()):
                var original := mi.get_active_material(i)
                var material_name := original.resource_name.to_lower() if original else ""
                var replacement: Material = null
                if "glass" in material_name or "metal" in material_name or "handle" in label or "knob" in label or "pull" in label:
                    continue
                if label.begins_with("wall"):
                    replacement = preload("res://assets/materials/brick.tres")
                elif "countertop" in label or "counter top" in label:
                    replacement = preload("res://assets/materials/tile.tres")
                elif label.begins_with("floor"):
                    replacement = preload("res://assets/materials/wood.tres")
                elif "finish" in material_name or "interior" in material_name or "door" in label or "drawer" in label or "cabinet" in label or "shelf" in label:
                    replacement = preload("res://assets/materials/cabinet.tres")
                if replacement:
                    mi.set_surface_override_material(i, replacement)
    for child in root.get_children():
        apply(child)
