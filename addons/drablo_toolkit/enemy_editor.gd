@tool
extends VBoxContainer
const Enemy = preload("res://addons/drablo_toolkit/enemy_editor_data.gd")
var fields: Dictionary = {}
var resources: OptionButton
var overwrite: CheckBox
var status: Label
func _ready():
	resources = OptionButton.new(); add_child(resources)
	resources.item_selected.connect(_load_enemy)
	_button("Refresh enemy resources",_refresh)
	_button("New enemy",func(): _fill(Enemy.defaults()))
	_button("Duplicate with new ID",func(): fields.id.text += "_copy"; fields.title.text += " copy"; overwrite.button_pressed = false)
	var defaults = Enemy.defaults()
	for key in defaults:
		var label = Label.new(); label.text = key; add_child(label)
		if defaults[key] is Dictionary or defaults[key] is Array:
			var json = TextEdit.new(); json.custom_minimum_size=Vector2(260,100); fields[key]=json; add_child(json)
		elif defaults[key] is bool:
			var checkbox = CheckBox.new(); fields[key] = checkbox; add_child(checkbox)
		elif defaults[key] is float:
			var number = SpinBox.new(); number.min_value = 0; number.max_value = 100000; number.step = 0.05; fields[key] = number; add_child(number)
		elif key in ["corpse_kind","behavior","attack_element"]:
			var choice = OptionButton.new()
			var options = {"corpse_kind":["skeleton","mage","beast","none"],"behavior":["melee","charger","caster","summoner"],"attack_element":["physical","fire","cold","lightning","poison","shadow","bone"]}
			for option in options[key]: choice.add_item(option)
			fields[key] = choice; add_child(choice)
		else:
			var line = LineEdit.new(); fields[key] = line; add_child(line)
	var note = Label.new(); note.text = "loot_table references a runtime loot table ID.\nNew enemies can be placed in the Map tab.\nphases JSON: [{\"hp_below\":0.5,\"behavior\":\"caster\",\"damage_multiplier\":1.5}]\nai JSON: {\"leash_range\":700,\"retreat_below\":0.2,\"preferred_range\":150,\"help_radius\":200}"; note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; add_child(note)
	overwrite = CheckBox.new(); overwrite.text = "Overwrite existing enemy (keep .bak)"; add_child(overwrite)
	_button("Validate and save enemy .tres",_save)
	status = Label.new(); status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; add_child(status)
	_refresh(); _fill(defaults)
func _button(text: String,action: Callable):
	var button = Button.new(); button.text = text; button.pressed.connect(action); add_child(button)
func _refresh():
	resources.clear()
	for file in DirAccess.get_files_at("res://data/enemies"):
		if file.ends_with(".tres") and not file.ends_with(".pending.tres"): resources.add_item(file)
func _fill(data: Dictionary):
	for key in fields:
		var control = fields[key]
		if control is TextEdit: control.text=JSON.stringify(data[key],"  ")
		elif control is SpinBox: control.value = data[key]
		elif control is CheckBox: control.button_pressed = data[key]
		elif control is OptionButton:
			for i in range(control.item_count):
				if control.get_item_text(i) == data[key]: control.select(i); break
		else: control.text = data[key]
	overwrite.button_pressed = false
func _load_enemy(index: int):
	var resource = ResourceLoader.load("res://data/enemies/" + resources.get_item_text(index),"",ResourceLoader.CACHE_MODE_IGNORE)
	if resource != null: _fill(Enemy.from_resource(resource))
func _save():
	var data = {}
	for key in fields:
		var control = fields[key]
		if control is TextEdit:
			var parsed=JSON.parse_string(control.text)
			if parsed == null: status.text="Invalid JSON in " + key; return
			data[key]=parsed
		elif control is SpinBox: data[key] = control.value
		elif control is CheckBox: data[key] = control.button_pressed
		elif control is OptionButton: data[key] = control.get_item_text(control.selected)
		else: data[key] = control.text.strip_edges()
	var result = Enemy.save(data,overwrite.button_pressed)
	status.text = "Saved " + result.path if result.ok else result.error
	if result.ok: EditorInterface.get_resource_filesystem().scan(); _refresh()
