extends Control
## Persistent visited-cell map. Assign world before adding to the tree.
signal close_requested
signal marker_selected(title: String)
signal travel_requested(destination: String)
var travel_destinations: OptionButton
var travel_status: Label
const Waypoints=preload("res://systems/world/waypoints.gd")
const FOG_CELL := 160.0
# Extents match AStarGrid2D region (-54,-35,109,71), 32-unit cell centers.
var world_bounds := Rect2(-1744,-1136,3488,2272)
var world: Node2D
var compact := false
var selected_marker := ""
const LANDMARKS = [
	{"position":Vector2(-180,-80),"title":"Barınak"},
	{"position":Vector2(900,450),"title":"Kripta"},
	{"position":Vector2(-1200,500),"title":"Kripta çıkışı"},
	{"position":Vector2(-1200,-760),"title":"Barınak kapısı"},
	{"position":Vector2(-100,140),"title":"Tüccar"},
	{"position":Vector2(70,-80),"title":"Kasa"},
	{"position":Vector2(-210,170),"title":"Mara"},
	{"position":Vector2(-1200,830),"title":"Antik sandık"}
]

func _ready():
	custom_minimum_size = Vector2(240,160) if compact else Vector2(680,480)
	mouse_filter = Control.MOUSE_FILTER_IGNORE if compact else Control.MOUSE_FILTER_STOP
	clip_contents = true
	if not compact:
		var close_button = Button.new()
		close_button.text = "Kapat"
		close_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		close_button.position = Vector2(size.x - 85,5)
		close_button.size = Vector2(75,28)
		close_button.pressed.connect(func(): close_requested.emit())
		add_child(close_button)
		resized.connect(func(): close_button.position = Vector2(size.x - 85,5))
	if not compact and is_instance_valid(world) and world.get("map_definition")!=null and not world.map_definition.data.is_empty():
		build_travel_controls()
	resized.connect(queue_redraw)
	queue_redraw()

func map_rect() -> Rect2:
	var padding := 8.0 if compact else 16.0
	var top := 22.0 if compact else 40.0
	var bottom := 20.0 if compact else (104.0 if travel_destinations!=null else 42.0)
	var available = Vector2(maxf(1,size.x - 2 * padding),maxf(1,size.y - top - bottom))
	var bounds := displayed_bounds()
	var scale_factor = minf(available.x / bounds.size.x,available.y / bounds.size.y)
	var extent = bounds.size * scale_factor
	return Rect2(Vector2(padding,top) + (available - extent) * 0.5,extent)

func displayed_bounds() -> Rect2:
	if compact and is_instance_valid(world) and is_instance_valid(world.player):
		return Rect2(world.player.position-Vector2(540,350),Vector2(1080,700))
	return world_bounds

func world_to_screen(point: Vector2) -> Vector2:
	var rect = map_rect()
	var bounds:=displayed_bounds()
	return rect.position+(point-bounds.position)/bounds.size*rect.size

func screen_to_world(point: Vector2) -> Vector2:
	var rect=map_rect()
	var bounds:=displayed_bounds()
	return bounds.position+(point-rect.position)/rect.size*bounds.size

func _cell(point: Vector2) -> Vector2i:
	return Vector2i(floori((point.x - world_bounds.position.x) / FOG_CELL),floori((point.y - world_bounds.position.y) / FOG_CELL))

func _key(cell: Vector2i) -> String:
	return "%d,%d" % [cell.x,cell.y]

func update_exploration(player_position: Vector2) -> void:
	if not is_instance_valid(world) or world.state == null or not player_position.is_finite() or not world_bounds.has_point(player_position): return
	if not world.state.quest_flags.get("map_cells") is Dictionary:
		world.state.quest_flags.map_cells = {}
	var origin_cell:=_cell(player_position)
	for dx in range(-2,3):
		for dy in range(-2,3):
			world.state.quest_flags.map_cells[_key(origin_cell+Vector2i(dx,dy))] = true
	queue_redraw()

func is_explored(point: Vector2) -> bool:
	if not is_instance_valid(world) or world.state == null or not world_bounds.has_point(point): return false
	var cells: Variant = world.state.quest_flags.get("map_cells",{})
	return cells is Dictionary and cells.get(_key(_cell(point)),false) == true

func _process(_delta):
	if is_instance_valid(world) and is_instance_valid(world.player):
		update_exploration(world.player.position)
	queue_redraw()

func _draw():
	draw_rect(Rect2(Vector2.ZERO,size),Color("121318"))
	draw_rect(Rect2(Vector2.ONE,size - Vector2(2,2)),Color("716346"),false,2)
	var font = ThemeDB.fallback_font
	draw_string(font,Vector2(10,17 if compact else 25),region_title(),HORIZONTAL_ALIGNMENT_LEFT,-1,11 if compact else 18,Color("d0b477"))
	var rect = map_rect()
	draw_rect(rect,Color("090b10"))
	var bounds:=displayed_bounds()
	var first:=_cell(bounds.position)
	var last:=_cell(bounds.end)
	for y in range(maxi(0,first.y),mini(ceili(world_bounds.size.y / FOG_CELL),last.y+2)):
		for x in range(maxi(0,first.x),mini(ceili(world_bounds.size.x / FOG_CELL),last.x+2)):
			var at=world_bounds.position+Vector2(x,y)*FOG_CELL
			if not is_explored(at + Vector2.ONE): continue
			var end = (at + Vector2.ONE * FOG_CELL).min(world_bounds.end)
			var cell_rect = Rect2(world_to_screen(at),world_to_screen(end) - world_to_screen(at))
			draw_rect(cell_rect,Color("33382e"))
			draw_rect(cell_rect,Color("424735"),false,0.5)
	# Explored architecture and roads provide meaningful orientation rather
	# than a black square with a handful of colored dots.
	if is_instance_valid(world) and world.get("map_definition")!=null:
		var terrain:=world.map_definition.data
		if terrain.get("theme","")!="crypt":
			for i in range(-32,32):
				var a:=Vector2(i*57,i*25+sin(float(i)*0.33)*8)
				var b:=Vector2((i+1)*57,(i+1)*25+sin(float(i+1)*0.33)*8)
				if not (is_explored(a) and is_explored(b)):continue
				var sa:=world_to_screen(a)
				var sb:=world_to_screen(b)
				if not rect.has_point(sa) or not rect.has_point(sb):continue
				draw_line(sa,sb,Color("#6d6044"),2.6 if compact else 5,true)
		for prop in terrain.get("props",[]):
			if prop.get("kind","") not in ["house","grave","tree"]:continue
			var at:=Vector2(prop.position[0],prop.position[1])
			if not is_explored(at):continue
			var pin:=world_to_screen(at)
			if not rect.has_point(pin):continue
			match prop.kind:
				"house":draw_rect(Rect2(pin-Vector2(3,3),Vector2(6,6)),Color("#bd9a68"))
				"grave":draw_rect(Rect2(pin-Vector2(1,2),Vector2(2,4)),Color("#9e9d9a"))
				"tree":draw_circle(pin,2,Color("#557159"))
	for marker in current_markers():
		if not is_explored(marker.position): continue
		var at = world_to_screen(marker.position)
		var marker_color: Color={"portal":Color("a98ce0"),"npc":Color("7ac9b0"),"treasure":Color("e6ca65"),"waypoint":Color("61cee7")}.get(marker.kind,Color("d8b66b"))
		draw_circle(at,3 if compact else 5,marker_color)
		if not compact:
			draw_string(font,at + Vector2(8,-6),marker.title,HORIZONTAL_ALIGNMENT_LEFT,-1,13,Color("e8d6a0"))
	if is_instance_valid(world):
		for enemy in world.enemies:
			if is_instance_valid(enemy) and not enemy.dead and is_explored(enemy.position):
				draw_circle(world_to_screen(enemy.position),2 if compact else 4,Color("dc6052"))
		for ally in world.companions:
			if is_instance_valid(ally) and not ally.dead and is_explored(ally.position):
				draw_circle(world_to_screen(ally.position),2 if compact else 4,Color("69bada"))
		if is_instance_valid(world.player) and world_bounds.has_point(world.player.position):
			var at = world_to_screen(world.player.position)
			draw_circle(at,4 if compact else 6,Color("f3edcf"))
			draw_arc(at,7 if compact else 10,0,TAU,24,Color("cfb776"),1.0)
	var footer = selected_marker if not selected_marker.is_empty() else ("● Sen  ● Dost  ● Düşman" if compact else "Beyaz: sen  ·  Mavi: dost  ·  Kırmızı: düşman  ·  Altın: yer işareti")
	draw_string(font,Vector2(10,size.y - (76 if travel_destinations!=null else 8)),footer,HORIZONTAL_ALIGNMENT_LEFT,size.x - 20,10 if compact else 13,Color("c3bcaa"))
	if not compact:
		draw_string(font,Vector2(10,size.y - (94 if travel_destinations!=null else 26)),"Yalnızca ziyaret edilen bölgeler görünür. İşaretleri seçerek incele.",HORIZONTAL_ALIGNMENT_LEFT,size.x - 20,12,Color("918d81"))

func _gui_input(event: InputEvent):
	if compact or not event is InputEventMouseButton or not event.pressed or event.button_index != MOUSE_BUTTON_LEFT: return
	if not map_rect().has_point(event.position): return
	for marker in current_markers():
		if is_explored(marker.position) and world_to_screen(marker.position).distance_to(event.position) <= 12:
			selected_marker = marker.title
			marker_selected.emit(marker.title)
			queue_redraw()
			if is_inside_tree(): accept_event()
			return
	var point = screen_to_world(event.position)
	selected_marker = "Konum: %d, %d" % [point.x,point.y] if is_explored(point) else "Keşfedilmemiş bölge"
	queue_redraw()
	if is_inside_tree(): accept_event()

func region_title() -> String:
	if is_instance_valid(world) and world.get("map_definition")!=null: return world.map_definition.data.get("title","BÖLGE HARİTASI")
	return "BÖLGE HARİTASI"
func current_markers() -> Array:
	if not is_instance_valid(world) or world.get("map_definition")==null or world.map_definition.data.is_empty():
		var fallback=LANDMARKS.duplicate(true)
		for marker in fallback: marker.kind="landmark"
		return fallback
	var result=[]
	var data: Dictionary=world.map_definition.data
	for landmark in data.landmarks:
		result.append({"position":Vector2(landmark.position[0],landmark.position[1]),"title":landmark.title,"kind":"landmark"})
	for portal in data.portals:
		var title="Geçit: "+portal.get("target_map",portal.id).get_file().get_basename().capitalize()
		result.append({"position":Vector2(portal.source[0],portal.source[1]),"title":title,"kind":"portal"})
	if world.get("living")!=null:
		for npc in data.get("npcs",[]): result.append({"position":world.living.npc_position(npc.id),"title":npc.title,"kind":"npc"})
	if world.get("treasure")!=null:
		for cache in world.treasure.markers(data.id):
			if not cache.opened: result.append({"position":Vector2(cache.position[0],cache.position[1]),"title":cache.title,"kind":"treasure"})
	for waypoint in Waypoints.points(data):
		result.append({"position":Vector2(waypoint.position[0],waypoint.position[1]),"title":waypoint.title,"kind":"waypoint"})
	return result

func build_travel_controls() -> void:
	var box=VBoxContainer.new(); add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	box.offset_left=12; box.offset_right=-12; box.offset_top=-66; box.offset_bottom=-8
	var row=HBoxContainer.new(); box.add_child(row)
	travel_destinations=OptionButton.new(); travel_destinations.size_flags_horizontal=Control.SIZE_EXPAND_FILL; row.add_child(travel_destinations)
	for destination in Waypoints.destinations(world):
		travel_destinations.add_item(destination.title)
		travel_destinations.set_item_metadata(travel_destinations.item_count-1,destination.id)
	var button=Button.new(); button.text="Yolculuk · 10 dayanıklılık"; row.add_child(button)
	button.disabled=travel_destinations.item_count==0
	button.pressed.connect(func():
		if travel_destinations.selected>=0: travel_requested.emit(travel_destinations.get_item_metadata(travel_destinations.selected)))
	travel_status=Label.new(); travel_status.add_theme_font_size_override("font_size",12); box.add_child(travel_status)
	var reason=Waypoints.departure_error(world)
	travel_status.text=reason if not reason.is_empty() else ("Yeni bölgeleri keşfederek yol taşlarını aç." if travel_destinations.item_count==0 else "Güvenli yolculuk hazır.")
