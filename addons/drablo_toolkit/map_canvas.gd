@tool
extends Control
signal edited(message: String)
var document: RefCounted
var mode := "select"
var polygon_points: Array[Vector2] = []
var polygon_mode := ""
var spawn_count := 3
var spawn_radius := 120.0
var zone_state := "fog"
var zone_radius := 300.0
var zone_temperature := 0.0
var zone_priority := 0
var preview_textures: Dictionary = {}
var wall_length := 200.0
var wall_thickness := 20.0
var portal_target := Vector2.ZERO
var portal_map := ""
var landmark_title := "Yeni konum"
var landmark_service := "shelter"
var brush_size := Vector2(200,200)
var brush_layer := -1
var prop_rotation := 0.0
var prop_scale := 1.0
var prop_layer := 0
var light_color := Color(1,0.7,0.4)
var light_energy := 1.0
var light_radius := 200.0
var enemy_path := "res://data/enemies/grave_guard.tres"
var selected_category := ""
var selected_index := -1
var dragging := false
var drag_position := Vector2.ZERO
func _init():
	custom_minimum_size = Vector2(300,240)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL
func area() -> Rect2:
	var available = size - Vector2(16,16)
	var ratio = minf(available.x / 3400.0,available.y / 2200.0)
	var extent = Vector2(3400,2200) * ratio
	return Rect2((size - extent) * 0.5,extent)
func to_screen(point: Vector2) -> Vector2:
	return area().position + (point + Vector2(1700,1100)) / Vector2(3400,2200) * area().size
func to_world(point: Vector2) -> Vector2:
	return (point - area().position) / area().size * Vector2(3400,2200) - Vector2(1700,1100)
func clear_selection():
	selected_category = ""
	selected_index = -1
	dragging = false
	queue_redraw()
func delete_selection():
	if document != null and document.remove_entry(selected_category,selected_index):
		clear_selection()
		edited.emit("Selection deleted. Undo restores it.")
func _draw():
	draw_rect(Rect2(Vector2.ZERO,size),Color("171b1c"))
	draw_rect(area(),Color("30392f"))
	for x in range(-1600,1700,200): draw_line(to_screen(Vector2(x,-1100)),to_screen(Vector2(x,1100)),Color("3e483b"))
	for y in range(-1000,1100,200): draw_line(to_screen(Vector2(-1700,y)),to_screen(Vector2(1700,y)),Color("3e483b"))
	if document == null or document.data.is_empty(): return
	for category in ["terrain","walls","props","spawns","landmarks","portals","lights","weather_zones","collisions","interiors","spawn_areas"]:
		for index in range(document.data.get(category,[]).size()):
			var entry: Dictionary = document.data[category][index]
			var coords: Array = entry.source if category == "portals" else entry.position
			var point = Vector2(coords[0],coords[1])
			var selected = category == selected_category and index == selected_index
			if selected and dragging: point = drag_position
			var at = to_screen(point)
			var color = Color("e0695b") if category == "spawns" else Color("c4ae76")
			if category in ["collisions","interiors"]:
				var vertices=PackedVector2Array()
				for vertex in entry.points: vertices.append(to_screen(point+Vector2(vertex[0],vertex[1])))
				draw_colored_polygon(vertices,Color(0.8,0.3,0.3,0.4) if category=="collisions" else Color(0.3,0.7,0.9,0.3))
				vertices.append(vertices[0]); draw_polyline(vertices,Color.WHITE,1)
			elif category == "spawn_areas":
				draw_arc(at,float(entry.radius)/3400*area().size.x,0,TAU,32,Color(1,0.4,0.2),2)
				for i in range(int(entry.count)): draw_circle(at+Vector2.from_angle(TAU*i/float(entry.count))*float(entry.radius)*0.65/3400*area().size.x,2,Color.RED)
			elif category == "weather_zones":
				draw_circle(at,float(entry.radius)/3400*area().size.x,Color(0.6,0.7,0.9,0.18))
				draw_arc(at,float(entry.radius)/3400*area().size.x,0,TAU,32,Color(0.6,0.8,1),1)
			elif category == "walls":
				var offset = Vector2.RIGHT.rotated(deg_to_rad(float(entry.get("rotation",0)))) * float(entry.length)*0.5
				draw_line(to_screen(point-offset),to_screen(point+offset),Color("b2b0b0"),maxf(2,float(entry.thickness)/3400*area().size.x))
			elif category == "terrain":
				var extent = Vector2(entry.size[0],entry.size[1]) / Vector2(3400,2200) * area().size
				draw_rect(Rect2(at-extent*0.5,extent),preload("res://scenes/world/map_decoration.gd").COLORS[entry.kind])
			elif category == "lights":
				draw_circle(at,5,Color(entry.color[0],entry.color[1],entry.color[2]))
				draw_arc(at,float(entry.radius)/3400*area().size.x,0,TAU,24,Color(1,1,0.6,0.5))
			elif category == "props":
				draw_line(at,at+Vector2.RIGHT.rotated(deg_to_rad(float(entry.get("rotation",0))))*10,Color.WHITE)
				var texture = prop_texture(entry.kind)
				if texture != null:
					var extent=Vector2(28,36)*float(entry.get("scale",1))
					draw_set_transform(at,deg_to_rad(float(entry.get("rotation",0))))
					draw_texture_rect(texture,Rect2(Vector2(-extent.x*0.5,-extent.y),extent),false)
					draw_set_transform(Vector2.ZERO)
				match entry.kind:
					"tree": draw_circle(at,3,Color("65a36c"))
					"house": draw_rect(Rect2(at-Vector2(5,4),Vector2(10,8)),Color("c5a184"))
					"grave": draw_line(at-Vector2(0,4),at+Vector2(0,4),Color("adadb8"),2)
			else: draw_circle(at,4,color)
			if selected: draw_arc(at,8,0,TAU,20,Color.WHITE,1.5)
	if not polygon_points.is_empty():
		var line=PackedVector2Array()
		for point in polygon_points: line.append(to_screen(point)); draw_circle(to_screen(point),3,Color.YELLOW)
		if line.size()>1: draw_polyline(line,Color.YELLOW,2)
func _gui_input(event: InputEvent):
	if document == null or document.data.is_empty(): return
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_ENTER and not polygon_points.is_empty(): finish_polygon(); accept_event(); return
		if event.keycode == KEY_ESCAPE: polygon_points.clear(); queue_redraw(); accept_event(); return
		if event.keycode == KEY_DELETE: delete_selection(); accept_event()
		elif event.ctrl_pressed and event.keycode in [KEY_Z,KEY_Y]:
			if event.keycode == KEY_Y or event.shift_pressed: document.redo()
			else: document.undo()
			clear_selection(); edited.emit("History updated."); accept_event()
	if event is InputEventMouseMotion and dragging:
		drag_position = to_world(event.position).clamp(Vector2(-1700,-1100),Vector2(1700,1100)).snapped(Vector2(10,10))
		queue_redraw(); accept_event()
	if not event is InputEventMouseButton or event.button_index != MOUSE_BUTTON_LEFT: return
	if not event.pressed:
		if dragging:
			dragging = false
			var ok = document.move_entry(selected_category,selected_index,drag_position)
			edited.emit("Moved selection." if ok else document.error)
			queue_redraw(); accept_event()
		return
	grab_focus()
	if not area().has_point(event.position): return
	var point = to_world(event.position).snapped(Vector2(10,10))
	if mode in ["collision","interior"]:
		if polygon_mode!=mode: polygon_points.clear(); polygon_mode=mode
		if polygon_points.size()<64: polygon_points.append(point)
		edited.emit("Polygon: click corners, Enter finish, Escape cancel."); queue_redraw(); accept_event(); return
	if mode == "select":
		clear_selection()
		var closest := 9.0
		for category in ["props","spawns","terrain","lights","walls","portals","landmarks","weather_zones","collisions","interiors","spawn_areas"]:
			for index in range(document.data.get(category,[]).size()):
				var coordinates: Array = document.data[category][index].source if category == "portals" else document.data[category][index].position
				var at = Vector2(coordinates[0],coordinates[1])
				var distance = to_screen(at).distance_to(event.position)
				if distance <= closest:
					closest = distance; selected_category = category; selected_index = index; drag_position = at
		dragging = selected_index >= 0
		if dragging: edited.emit("Selected " + document.data[selected_category][selected_index].id + ". Drag to move; Delete to remove.")
	else:
		var category = "spawns" if mode == "enemy" else ("lights" if mode == "light" else ("terrain" if mode in ["grass","dirt","stone","water"] else "props"))
		if mode == "spawn_area": category="spawn_areas"
		if mode == "zone": category="weather_zones"
		if mode == "wall": category="walls"
		if mode == "portal": category="portals"
		if mode == "landmark": category="landmarks"
		var ids: Array = []
		for group in ["props","spawns","landmarks","portals","terrain","lights","animals","npcs","containers","walls","weather_zones","collisions","interiors","spawn_areas"]:
			for entry in document.data.get(group,[]): ids.append(entry.id)
		var serial := 0
		while ids.has(mode + "_" + str(serial)): serial += 1
		var entry = {"id":mode + "_" + str(serial),"position":[point.x,point.y]}
		if mode == "enemy": entry.definition = enemy_path
		elif mode == "spawn_area": entry.merge({"definition":enemy_path,"count":spawn_count,"radius":spawn_radius})
		elif mode == "zone": entry.merge({"state":zone_state,"radius":zone_radius,"temperature_offset":zone_temperature,"priority":zone_priority})
		elif mode == "wall": entry.merge({"length":wall_length,"thickness":wall_thickness,"rotation":prop_rotation})
		elif mode == "portal":
			entry.erase("position"); entry.merge({"source":[point.x,point.y],"target":[portal_target.x,portal_target.y],"radius":50})
			if not portal_map.is_empty(): entry.target_map=portal_map
		elif mode == "landmark": entry.merge({"title":landmark_title,"service":landmark_service})
		elif category == "terrain": entry.merge({"kind":mode,"size":[brush_size.x,brush_size.y],"layer":brush_layer})
		elif category == "lights": entry.merge({"color":[light_color.r,light_color.g,light_color.b],"energy":light_energy,"radius":light_radius})
		else: entry.merge({"kind":mode,"rotation":prop_rotation,"scale":prop_scale,"layer":prop_layer})
		var ok = document.add_entry(category,entry)
		edited.emit("Placed " + entry.id if ok else document.error)
	queue_redraw(); accept_event()

func prop_texture(kind: String) -> Texture2D:
	if preview_textures.has(kind): return preview_textures[kind]
	var path: String = {"tree":"ancient_fir.png","house":"kulkapi_cottage.png"}.get(kind,"")
	if path.is_empty(): return null
	var texture=preload("res://systems/animation/asset_cache.gd").texture("res://assets/environment/"+path)
	preview_textures[kind]=texture
	return texture

func finish_polygon() -> bool:
	if polygon_points.size()<3: edited.emit("At least three corners required."); return false
	var origin=polygon_points[0]
	var points:Array=[]
	for point in polygon_points: points.append([point.x-origin.x,point.y-origin.y])
	var category="collisions" if polygon_mode=="collision" else "interiors"
	var ids:Array=[]
	for values in document.data.values():
		if values is Array:
			for entry in values:
				if entry is Dictionary and entry.has("id"): ids.append(entry.id)
	var serial=0
	while ids.has(category+"_"+str(serial)): serial+=1
	var ok=document.add_entry(category,{"id":category+"_"+str(serial),"position":[origin.x,origin.y],"points":points})
	if ok: polygon_points.clear()
	edited.emit("Polygon saved." if ok else document.error); queue_redraw()
	return ok
