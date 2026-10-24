extends Control
## Persistent visited-cell map. Assign world before adding to the tree.
signal close_requested
signal marker_selected(title: String)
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
	resized.connect(queue_redraw)
	queue_redraw()

func map_rect() -> Rect2:
	var padding := 8.0 if compact else 16.0
	var top := 22.0 if compact else 40.0
	var bottom := 20.0 if compact else 42.0
	var available = Vector2(maxf(1,size.x - 2 * padding),maxf(1,size.y - top - bottom))
	var scale_factor = minf(available.x / world_bounds.size.x,available.y / world_bounds.size.y)
	var extent = world_bounds.size * scale_factor
	return Rect2(Vector2(padding,top) + (available - extent) * 0.5,extent)

func world_to_screen(point: Vector2) -> Vector2:
	var rect = map_rect()
	return rect.position + (point - world_bounds.position) / world_bounds.size * rect.size

func screen_to_world(point: Vector2) -> Vector2:
	var rect = map_rect()
	return world_bounds.position + (point - rect.position) / rect.size * world_bounds.size

func _cell(point: Vector2) -> Vector2i:
	return Vector2i(floori((point.x - world_bounds.position.x) / FOG_CELL),floori((point.y - world_bounds.position.y) / FOG_CELL))

func _key(cell: Vector2i) -> String:
	return "%d,%d" % [cell.x,cell.y]

func update_exploration(player_position: Vector2) -> void:
	if not is_instance_valid(world) or world.state == null or not player_position.is_finite() or not world_bounds.has_point(player_position): return
	if not world.state.quest_flags.get("map_cells") is Dictionary:
		world.state.quest_flags.map_cells = {}
	world.state.quest_flags.map_cells[_key(_cell(player_position))] = true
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
	draw_string(font,Vector2(10,17 if compact else 25),"BÖLGE HARİTASI",HORIZONTAL_ALIGNMENT_LEFT,-1,11 if compact else 18,Color("d0b477"))
	var rect = map_rect()
	draw_rect(rect,Color("090b10"))
	var count = Vector2i(ceili(world_bounds.size.x / FOG_CELL),ceili(world_bounds.size.y / FOG_CELL))
	for y in range(count.y):
		for x in range(count.x):
			var at = world_bounds.position + Vector2(x,y) * FOG_CELL
			if not is_explored(at + Vector2.ONE): continue
			var end = (at + Vector2.ONE * FOG_CELL).min(world_bounds.end)
			var cell_rect = Rect2(world_to_screen(at),world_to_screen(end) - world_to_screen(at))
			draw_rect(cell_rect,Color("33382e"))
			draw_rect(cell_rect,Color("424735"),false,0.5)
	for marker in LANDMARKS:
		if not is_explored(marker.position): continue
		var at = world_to_screen(marker.position)
		draw_circle(at,3 if compact else 5,Color("d8b66b"))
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
	draw_string(font,Vector2(10,size.y - 8),footer,HORIZONTAL_ALIGNMENT_LEFT,size.x - 20,10 if compact else 13,Color("c3bcaa"))
	if not compact:
		draw_string(font,Vector2(10,size.y - 26),"Yalnızca ziyaret edilen bölgeler görünür. İşaretleri seçerek incele.",HORIZONTAL_ALIGNMENT_LEFT,size.x - 20,12,Color("918d81"))

func _gui_input(event: InputEvent):
	if compact or not event is InputEventMouseButton or not event.pressed or event.button_index != MOUSE_BUTTON_LEFT: return
	if not map_rect().has_point(event.position): return
	for marker in LANDMARKS:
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
