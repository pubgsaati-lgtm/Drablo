@tool
extends VBoxContainer
const Document = preload("res://addons/drablo_toolkit/map_document.gd")
var document = Document.new()
var maps: OptionButton
var map_id: LineEdit
var title_edit: LineEdit
var overwrite: CheckBox
var canvas: Control
var status: Label
var enemy_picker: OptionButton
func _ready():
	maps = OptionButton.new(); add_child(maps)
	maps.item_selected.connect(_load_map)
	_button("Refresh map list",_refresh)
	_button("New empty map",func():
		document.load_data({"version":1,"id":"new_map","title":"New map","props":[],"spawns":[],"portals":[],"landmarks":[]}); _sync())
	map_id = LineEdit.new(); map_id.placeholder_text = "Map ID"; add_child(map_id)
	title_edit = LineEdit.new(); title_edit.placeholder_text = "Map title"; add_child(title_edit)
	var mode = OptionButton.new()
	for label in ["Select / drag","Place tree","Place house","Place grave","Place enemy","Paint grass","Paint dirt","Paint stone","Paint water","Place light","Place wall","Place portal","Place landmark","Weather zone","Collision polygon","Interior polygon","Spawn area"]: mode.add_item(label)
	add_child(mode)
	mode.item_selected.connect(func(index): canvas.mode = ["select","tree","house","grave","enemy","grass","dirt","stone","water","light","wall","portal","landmark","zone","collision","interior","spawn_area"][index])
	enemy_picker = OptionButton.new(); add_child(enemy_picker)
	enemy_picker.item_selected.connect(func(index): canvas.enemy_path = enemy_picker.get_item_metadata(index))
	canvas = preload("res://addons/drablo_toolkit/map_canvas.gd").new()
	canvas.document = document
	canvas.edited.connect(func(message): status.text = message)
	add_child(canvas)
	for entry in [["Spawn count",1,12,3,"spawn_count"],["Spawn radius",32,400,120,"spawn_radius"],["Zone radius",32,1000,300,"zone_radius"],["Zone temperature offset",-40,40,0,"zone_temperature"],["Zone priority",-20,20,0,"zone_priority"],["Wall length",10,1000,200,"wall_length"],["Wall thickness",4,200,20,"wall_thickness"],["Portal target X",-1700,1700,0,"target_x"],["Portal target Y",-1100,1100,0,"target_y"],["Terrain width",10,1000,200,"width"],["Terrain height",10,1000,200,"height"],["Terrain layer",-20,-1,-1,"brush_layer"],["Prop rotation",-180,180,0,"prop_rotation"],["Prop scale",0.25,4,1,"prop_scale"],["Prop layer",-20,20,0,"prop_layer"],["Light energy",0,4,1,"light_energy"],["Light radius",32,800,200,"light_radius"]]:
		var label := Label.new(); label.text = entry[0]; add_child(label)
		var spin := SpinBox.new(); spin.min_value=entry[1]; spin.max_value=entry[2]; spin.step=0.05 if entry[4] in ["prop_scale","light_energy"] else 1; spin.value=entry[3]; add_child(spin)
		spin.value_changed.connect(func(value):
			if entry[4] == "width": canvas.brush_size.x=value
			elif entry[4] == "height": canvas.brush_size.y=value
			elif entry[4] == "target_x": canvas.portal_target.x=value
			elif entry[4] == "target_y": canvas.portal_target.y=value
			else: canvas.set(entry[4],value))
	for entry in [["Portal destination map (blank = same map)","portal_map"],["Landmark title","landmark_title"]]:
		var line := LineEdit.new(); line.placeholder_text=entry[0]; line.text=canvas.get(entry[1]); add_child(line); line.text_changed.connect(func(value): canvas.set(entry[1],value))
	var weather_picker := OptionButton.new()
	for value in JSON.parse_string(FileAccess.get_file_as_string("res://data/weather/states.json")).keys(): weather_picker.add_item(value)
	add_child(weather_picker); weather_picker.item_selected.connect(func(index): canvas.zone_state=weather_picker.get_item_text(index))
	var service := OptionButton.new()
	for value in ["shelter","trade","stash","recruit","treasure","crypt","exit","altar","tame"]: service.add_item(value)
	add_child(service); service.item_selected.connect(func(index): canvas.landmark_service=service.get_item_text(index))
	var color := ColorPickerButton.new(); color.color=canvas.light_color; add_child(color); color.color_changed.connect(func(value): canvas.light_color=value)
	_button("Apply brush settings to selection",func():
		var values := {}
		match canvas.selected_category:
			"spawn_areas": values={"count":canvas.spawn_count,"radius":canvas.spawn_radius,"definition":canvas.enemy_path}
			"weather_zones": values={"state":canvas.zone_state,"radius":canvas.zone_radius,"temperature_offset":canvas.zone_temperature,"priority":canvas.zone_priority}
			"walls": values={"length":canvas.wall_length,"thickness":canvas.wall_thickness,"rotation":canvas.prop_rotation}
			"portals":
				values={"target":[canvas.portal_target.x,canvas.portal_target.y]}
				values.target_map=canvas.portal_map
			"landmarks": values={"title":canvas.landmark_title,"service":canvas.landmark_service}
			"props": values={"rotation":canvas.prop_rotation,"scale":canvas.prop_scale,"layer":canvas.prop_layer}
			"terrain": values={"size":[canvas.brush_size.x,canvas.brush_size.y],"layer":canvas.brush_layer}
			"lights": values={"color":[canvas.light_color.r,canvas.light_color.g,canvas.light_color.b],"energy":canvas.light_energy,"radius":canvas.light_radius}
		if not values.is_empty():
			status.text="Updated selection." if document.update_entry(canvas.selected_category,canvas.selected_index,values) else document.error
			canvas.queue_redraw())
	var note = Label.new(); note.text = "Click: place/select · Drag: move · Delete: remove\nCtrl+Z / Ctrl+Y: undo/redo · 10-unit snap\nPolygon: click corners, Enter finish, Escape cancel."; note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; add_child(note)
	_button("Undo",func(): document.undo(); canvas.clear_selection())
	_button("Redo",func(): document.redo(); canvas.clear_selection())
	_button("Delete selected",func(): canvas.delete_selection())
	overwrite = CheckBox.new(); overwrite.text = "Overwrite existing map (keep .bak)"; add_child(overwrite)
	_button("Save runtime map JSON",_save)
	status = Label.new(); status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; add_child(status)
	_refresh()
	if maps.item_count > 0: _load_map(0)
func _button(text: String,action: Callable):
	var button = Button.new(); button.text = text; button.pressed.connect(action); add_child(button)
func _refresh():
	enemy_picker.clear()
	for file in DirAccess.get_files_at("res://data/enemies"):
		if file.ends_with(".tres") and not file.ends_with(".pending.tres"):
			enemy_picker.add_item(file); enemy_picker.set_item_metadata(enemy_picker.item_count-1,"res://data/enemies/"+file)
	if enemy_picker.item_count > 0: canvas.enemy_path = enemy_picker.get_item_metadata(0)
	maps.clear()
	for file in DirAccess.get_files_at("res://data/maps"):
		if file.ends_with(".json"): maps.add_item(file)
func _load_map(index: int):
	if document.load_path("res://data/maps/" + maps.get_item_text(index)):
		_sync(); status.text = "Loaded runtime map."
	else: status.text = document.error
func _sync():
	map_id.text = document.data.id
	title_edit.text = document.data.title
	overwrite.button_pressed = false
	canvas.clear_selection()
func _save():
	var candidate = document.data.duplicate(true)
	candidate.id = map_id.text.strip_edges(); candidate.title = title_edit.text.strip_edges()
	if not document._commit(candidate): status.text = document.error; return
	var error = document.save_to("res://data/maps",overwrite.button_pressed)
	status.text = "Saved data/maps/" + document.data.id + ".json. " + ("Reload the world to apply." if document.data.id == "kulkapi" else "Load this map path explicitly in the runtime.") if error.is_empty() else error
	if error.is_empty(): EditorInterface.get_resource_filesystem().scan(); _refresh()
