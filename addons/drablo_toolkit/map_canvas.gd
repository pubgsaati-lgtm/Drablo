@tool
extends Control
signal edited(message: String)
var document: RefCounted
var mode := "select"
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
	for category in ["props","spawns","landmarks","portals"]:
		for index in range(document.data[category].size()):
			var entry: Dictionary = document.data[category][index]
			var coords: Array = entry.source if category == "portals" else entry.position
			var point = Vector2(coords[0],coords[1])
			var selected = category == selected_category and index == selected_index
			if selected and dragging: point = drag_position
			var at = to_screen(point)
			var color = Color("e0695b") if category == "spawns" else Color("c4ae76")
			if category == "props":
				match entry.kind:
					"tree": draw_circle(at,3,Color("65a36c"))
					"house": draw_rect(Rect2(at-Vector2(5,4),Vector2(10,8)),Color("c5a184"))
					"grave": draw_line(at-Vector2(0,4),at+Vector2(0,4),Color("adadb8"),2)
			else: draw_circle(at,4,color)
			if selected: draw_arc(at,8,0,TAU,20,Color.WHITE,1.5)
func _gui_input(event: InputEvent):
	if document == null or document.data.is_empty(): return
	if event is InputEventKey and event.pressed:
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
	if mode == "select":
		clear_selection()
		var closest := 9.0
		for category in ["props","spawns"]:
			for index in range(document.data[category].size()):
				var coordinates: Array = document.data[category][index].position
				var at = Vector2(coordinates[0],coordinates[1])
				var distance = to_screen(at).distance_to(event.position)
				if distance <= closest:
					closest = distance; selected_category = category; selected_index = index; drag_position = at
		dragging = selected_index >= 0
		if dragging: edited.emit("Selected " + document.data[selected_category][selected_index].id + ". Drag to move; Delete to remove.")
	else:
		var category = "spawns" if mode == "enemy" else "props"
		var ids: Array = []
		for group in ["props","spawns","landmarks","portals"]:
			for entry in document.data[group]: ids.append(entry.id)
		var serial := 0
		while ids.has(mode + "_" + str(serial)): serial += 1
		var entry = {"id":mode + "_" + str(serial),"position":[point.x,point.y]}
		if mode == "enemy": entry.definition = enemy_path
		else: entry.kind = mode
		var ok = document.add_entry(category,entry)
		edited.emit("Placed " + entry.id if ok else document.error)
	queue_redraw(); accept_event()
