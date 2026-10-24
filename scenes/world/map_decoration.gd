extends Node2D
const COLORS = {"grass":Color("344734"),"dirt":Color("534633"),"stone":Color("53585b"),"water":Color("244952")}
func configure(data: Dictionary, texture: Texture2D) -> void:
	for child in get_children():
		remove_child(child); child.queue_free()
	for entry in data.get("terrain",[]):
		var patch := Polygon2D.new()
		var extent := Vector2(entry.size[0],entry.size[1]) * 0.5
		patch.polygon = PackedVector2Array([-extent,Vector2(extent.x,-extent.y),extent,Vector2(-extent.x,extent.y)])
		patch.position = Vector2(entry.position[0],entry.position[1])
		patch.color = COLORS[entry.kind]
		patch.z_index = int(entry.get("layer",-1))
		patch.name = entry.id
		add_child(patch)
	for entry in data.get("lights",[]):
		var lamp := PointLight2D.new()
		lamp.position = Vector2(entry.position[0],entry.position[1])
		lamp.texture = texture
		lamp.texture_scale = float(entry.radius) * 2 / maxf(1,texture.get_width()) if texture != null else 1
		lamp.color = Color(entry.color[0],entry.color[1],entry.color[2])
		lamp.energy = entry.energy
		lamp.name = entry.id
		add_child(lamp)
	for entry in data.get("walls",[]):
		var wall := StaticBody2D.new(); wall.name=entry.id; wall.collision_layer=1; wall.collision_mask=0
		wall.position=Vector2(entry.position[0],entry.position[1]); wall.rotation_degrees=entry.get("rotation",0)
		var shape := RectangleShape2D.new(); shape.size=Vector2(entry.length,entry.thickness)
		var collider := CollisionShape2D.new(); collider.shape=shape; wall.add_child(collider)
		var art := Polygon2D.new(); var extent=shape.size*0.5
		art.polygon=PackedVector2Array([-extent,Vector2(extent.x,-extent.y),extent,Vector2(-extent.x,extent.y)]); art.color=Color("555354"); wall.add_child(art)
		add_child(wall)
	for entry in data.get('collisions',[]):
		var body := StaticBody2D.new(); body.name=entry.id; body.collision_layer=1; body.collision_mask=0
		body.position=Vector2(entry.position[0],entry.position[1])
		var shape := CollisionPolygon2D.new(); shape.polygon=preload('res://systems/world/map_geometry.gd').polygon(entry)
		body.add_child(shape); add_child(body)
static func navigation_obstacles(data: Dictionary) -> Array:
	var result: Array=[]
	for entry in data.get("walls",[]):
		var direction=Vector2.RIGHT.rotated(deg_to_rad(float(entry.get("rotation",0))))
		var center=Vector2(entry.position[0],entry.position[1])
		var count=maxi(1,int(ceil(float(entry.length)/float(entry.thickness))))
		for i in range(count+1):
			result.append({"position":center+direction*(-float(entry.length)*0.5+float(entry.length)*i/count),"radius":float(entry.thickness)*0.71})
	return result
static func apply_prop(node: Node2D, data: Dictionary) -> void:
	node.rotation_degrees = float(data.get("rotation",0))
	node.scale = Vector2.ONE * float(data.get("scale",1))
	node.z_index = int(data.get("layer",0))
