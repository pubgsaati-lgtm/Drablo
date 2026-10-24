@tool
extends VBoxContainer
const Data = preload("res://addons/drablo_toolkit/survival_editor_data.gd")
var fields: Dictionary = {}
var resources: OptionButton
var overwrite: CheckBox
var status: Label
func _ready() -> void:
	resources = OptionButton.new(); add_child(resources)
	resources.item_selected.connect(load_entry)
	button("Yenile", refresh)
	button("Yeni durum", func(): fill(Data.defaults()))
	for key in Data.KEYS:
		var label := Label.new(); label.text = key; add_child(label)
		var control: Control
		match key:
			"trigger":
				control = OptionButton.new()
				for value in ["cold","cold_exposure","injury","dirty_water","fatigue"]: control.add_item(value)
			"treatment":
				control = OptionButton.new()
				for value in ["medicine","bandage","rest","warmth","tea"]: control.add_item(value)
			"modifiers":
				control = TextEdit.new(); control.custom_minimum_size = Vector2(250,90)
			"vfx_color": control = ColorPickerButton.new()
			"id","title","icon": control = LineEdit.new()
			_:
				control = SpinBox.new(); control.max_value = 86400; control.step = 0.001
		fields[key] = control; add_child(control)
	overwrite = CheckBox.new(); overwrite.text = "Mevcut tanımı yedekleyerek değiştir"; add_child(overwrite)
	button("Doğrula ve .tres kaydet", save_entry)
	status = Label.new(); status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; add_child(status)
	refresh(); fill(Data.defaults())
func button(title: String, action: Callable) -> void:
	var control := Button.new(); control.text = title; control.pressed.connect(action); add_child(control)
func refresh() -> void:
	resources.clear()
	for file in DirAccess.get_files_at("res://data/survival"):
		if file.ends_with(".tres") and not file.ends_with(".pending.tres"): resources.add_item(file)
func fill(data: Dictionary) -> void:
	for key in fields:
		var control = fields[key]
		if control is SpinBox: control.value = data[key]
		elif control is ColorPickerButton: control.color = data[key]
		elif control is OptionButton:
			for index in range(control.item_count):
				if control.get_item_text(index) == data[key]: control.select(index)
		elif control is TextEdit: control.text = JSON.stringify(data[key], "  ")
		else: control.text = data[key]
	overwrite.button_pressed = false
func load_entry(index: int) -> void:
	var resource = ResourceLoader.load("res://data/survival/" + resources.get_item_text(index),"",ResourceLoader.CACHE_MODE_IGNORE)
	if resource is Data.Definition: fill(Data.from_resource(resource))
func save_entry() -> void:
	var data := {}
	for key in fields:
		var control = fields[key]
		if control is SpinBox: data[key] = control.value
		elif control is ColorPickerButton: data[key] = control.color
		elif control is OptionButton: data[key] = control.get_item_text(control.selected)
		elif control is TextEdit: data[key] = JSON.parse_string(control.text)
		else: data[key] = control.text.strip_edges()
	var result := Data.save(data,overwrite.button_pressed)
	status.text = "Kaydedildi: " + result.path if result.ok else result.error
	if result.ok:
		if Engine.is_editor_hint(): EditorInterface.get_resource_filesystem().scan()
		refresh()
