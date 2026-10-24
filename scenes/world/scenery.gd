extends StaticBody2D

var kind := "tree"
var variant := 0
var art: Texture2D

func _ready() -> void:
	collision_layer = 1
	collision_mask = 0
	var collider := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 19 if kind == "tree" else (48 if kind == "house" else 15)
	collider.shape = shape
	add_child(collider)
	var occluder := LightOccluder2D.new()
	var polygon := OccluderPolygon2D.new()
	var radius := shape.radius
	polygon.polygon=PackedVector2Array([Vector2(-radius,-radius*0.5),Vector2(radius,-radius*0.5),Vector2(radius,radius*0.5),Vector2(-radius,radius*0.5)])
	occluder.occluder=polygon; add_child(occluder)
	var asset: String = {"tree":"ancient_fir.png", "house":"kulkapi_cottage.png"}.get(kind, "")
	if not asset.is_empty(): art = preload("res://systems/animation/asset_cache.gd").texture("res://assets/environment/" + asset)
	if kind == "tree":
		var wind := ShaderMaterial.new()
		wind.shader = preload("res://assets/environment/tree_wind.gdshader")
		wind.set_shader_parameter("phase", position.x * 0.02)
		material = wind

func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.5))
	draw_circle(Vector2.ZERO, 34 if kind == "tree" else 55, Color(0, 0, 0, 0.3))
	draw_set_transform(Vector2.ZERO)
	if art != null:
		var rect := Rect2(-66, -153, 132, 158) if kind == "tree" else Rect2(-150, -189, 300, 200)
		draw_texture_rect(art, rect, false)
		return
	if kind == "tree":
		draw_line(Vector2.ZERO, Vector2(4, -90), Color(0.19, 0.16, 0.13), 12)
		for i in range(4):
			var y := -25.0 - i * 20
			var width := 43.0 - i * 7
			draw_colored_polygon(PackedVector2Array([Vector2(-width, y), Vector2(3, y - 48), Vector2(width, y + 3)]), Color(0.07 + i * 0.012, 0.15 + i * 0.012, 0.13 + i * 0.01))
	elif kind == "grave":
		draw_rect(Rect2(-12, -31, 24, 31), Color(0.3, 0.33, 0.31))
		draw_arc(Vector2(0, -30), 12, PI, TAU, 12, Color(0.4, 0.43, 0.4), 3)
		draw_line(Vector2(0, -27), Vector2(0, -8), Color(0.14, 0.17, 0.16), 3)
		draw_line(Vector2(-6, -20), Vector2(6, -20), Color(0.14, 0.17, 0.16), 3)
	elif kind == "house":
		draw_colored_polygon(PackedVector2Array([Vector2(-65, -70), Vector2(0, -40), Vector2(0, 10), Vector2(-65, -20)]), Color(0.22, 0.24, 0.23))
		draw_colored_polygon(PackedVector2Array([Vector2(0, -40), Vector2(70, -75), Vector2(70, -25), Vector2(0, 10)]), Color(0.15, 0.18, 0.18))
		draw_colored_polygon(PackedVector2Array([Vector2(-78, -74), Vector2(-7, -145), Vector2(82, -81), Vector2(0, -38)]), Color(0.16, 0.12, 0.13))
		draw_line(Vector2(-7, -145), Vector2(0, -38), Color(0.33, 0.25, 0.22), 3)
		draw_rect(Rect2(-49, -63, 17, 23), Color(0.94, 0.51, 0.17))
		draw_line(Vector2(-41, -63), Vector2(-41, -40), Color(0.2, 0.16, 0.12), 3)
