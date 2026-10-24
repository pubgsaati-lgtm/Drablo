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
	for label in ["Select / drag","Place tree","Place house","Place grave","Place enemy"]: mode.add_item(label)
	add_child(mode)
	mode.item_selected.connect(func(index): canvas.mode = ["select","tree","house","grave","enemy"][index])
	enemy_picker = OptionButton.new(); add_child(enemy_picker)
	enemy_picker.item_selected.connect(func(index): canvas.enemy_path = enemy_picker.get_item_metadata(index))
	canvas = preload("res://addons/drablo_toolkit/map_canvas.gd").new()
	canvas.document = document
	canvas.edited.connect(func(message): status.text = message)
	add_child(canvas)
	var note = Label.new(); note.text = "Click: place/select · Drag: move · Delete: remove\nCtrl+Z / Ctrl+Y: undo/redo · 10-unit snap\nPortals and landmarks are preserved."; note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; add_child(note)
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
