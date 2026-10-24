@tool
extends VBoxContainer
const Enemy = preload("res://addons/drablo_toolkit/enemy_editor_data.gd")
var fields: Dictionary = {}
var resources: OptionButton
var overwrite: CheckBox
var status: Label
var animation_preview: Control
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
		elif defaults[key] is float or defaults[key] is int:
			var number = SpinBox.new(); number.min_value = 0; number.max_value = 100000; number.step = 0.05 if defaults[key] is float else 1; fields[key] = number; add_child(number)
		elif key in ["corpse_kind","behavior","attack_element"]:
			var choice = OptionButton.new()
			var options = {"corpse_kind":["skeleton","mage","beast","none"],"behavior":["melee","charger","caster","summoner"],"attack_element":["physical","fire","cold","lightning","poison","shadow","bone"]}
			for option in options[key]: choice.add_item(option)
			fields[key] = choice; add_child(choice)
		else:
			var line = LineEdit.new(); fields[key] = line; add_child(line)
	var picker:=FileDialog.new(); picker.file_mode=FileDialog.FILE_MODE_OPEN_FILE; picker.access=FileDialog.ACCESS_RESOURCES; picker.filters=PackedStringArray(["*.png, *.webp, *.tres; Texture2D"]); add_child(picker)
	picker.file_selected.connect(func(path): fields.sprite_sheet.text=path)
	_button("Choose imported sprite sheet",func(): picker.popup_centered_ratio(0.7))
	animation_preview=preload("res://addons/drablo_toolkit/enemy_preview.gd").new(); add_child(animation_preview)
	_button("Play sprite preview",_play_preview)
	_button("Pause sprite preview",func(): animation_preview.animator.playing=false)
	var modes:=OptionButton.new()
	for mode in ["idle","walk","run","attack","cast","hurt","death","block","dodge","interact","sit","sleep"]: modes.add_item(mode)
	add_child(modes); modes.item_selected.connect(func(index): animation_preview.mode=modes.get_item_text(index))
	var direction:=OptionButton.new()
	for name in ["E","SE","S","SW","W","NW","N","NE"]: direction.add_item(name)
	add_child(direction); direction.item_selected.connect(func(index): animation_preview.facing=Vector2.RIGHT.rotated(index*PI/4))
	var playback:=SpinBox.new(); playback.min_value=0.1; playback.max_value=4; playback.step=0.1; playback.value=1; playback.prefix="Speed "; add_child(playback); playback.value_changed.connect(func(value): animation_preview.animator.speed=value)
	var note = Label.new(); note.text = "loot_table references a runtime loot table ID.\nNew enemies can be placed in the Map tab.\nphases JSON: [{\"hp_below\":0.5,\"behavior\":\"caster\",\"damage_multiplier\":1.5}]\nai JSON: {\"leash_range\":700,\"retreat_below\":0.2,\"preferred_range\":150,\"help_radius\":200}"; note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; add_child(note)
	overwrite = CheckBox.new(); overwrite.text = "Overwrite existing enemy (keep .bak)"; add_child(overwrite)
	_button("Validate and save enemy .tres",_save)
	var archive_dialog=ConfirmationDialog.new();archive_dialog.dialog_text="Referansları tarayıp kullanılmayan düşmanı arşivle? Orijinal .trash altında korunur. Dış oyuncu kayıtları taranamaz.";add_child(archive_dialog)
	archive_dialog.confirmed.connect(func():
		var result=Enemy.archive(fields.id.text.strip_edges())
		status.text="Arşivlendi: "+result.path if result.ok else result.error
		if result.ok: _refresh())
	_button("Archive unused enemy…",func():archive_dialog.popup_centered())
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

func _play_preview():
	var resource=preload("res://systems/ai/enemy_definition.gd").new()
	for key in fields:
		var control=fields[key]
		var value: Variant
		if control is TextEdit:
			value=JSON.parse_string(control.text)
			if value==null: status.text="Invalid JSON: "+key; return
		elif control is SpinBox: value=control.value
		elif control is CheckBox: value=control.button_pressed
		elif control is OptionButton: value=control.get_item_text(control.selected)
		else: value=control.text
		resource.set(key,value)
	if animation_preview.animator.configure(resource): animation_preview.animator.playing=true; status.text="Preview playing"
	else: status.text="Provide a valid Texture2D sheet: columns=frame_count, rows=8."
