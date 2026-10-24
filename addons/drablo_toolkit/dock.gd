@tool
extends VBoxContainer
const Data = preload("res://addons/drablo_toolkit/toolkit_data.gd")
var fields: Dictionary = {}
var item_list: OptionButton
var status: Label
var overwrite: CheckBox
var delete_confirm: ConfirmationDialog
var weather: TextEdit
var skills: OptionButton
var rank: SpinBox
var skill_output: TextEdit
var image_preview: TextureRect
var texture_dialog: EditorFileDialog

func _ready():
	custom_minimum_size = Vector2(320,400)
	var tabs = TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(tabs)
	var playtest_tab = _tab(tabs,"Playtest")
	playtest_tab.add_child(preload("res://addons/drablo_toolkit/playtest_panel.gd").new())
	var map_tab = _tab(tabs,"Map")
	map_tab.add_child(preload("res://addons/drablo_toolkit/map_editor.gd").new())
	var enemy_tab = _tab(tabs,"Enemies")
	enemy_tab.add_child(preload("res://addons/drablo_toolkit/enemy_editor.gd").new())
	var loot_tab = _tab(tabs,"Loot")
	loot_tab.add_child(preload("res://addons/drablo_toolkit/loot_editor.gd").new())
	var skill_maker_tab = _tab(tabs,"Skill Maker")
	skill_maker_tab.add_child(preload("res://addons/drablo_toolkit/skill_editor.gd").new())
	var class_tab = _tab(tabs,"Classes")
	class_tab.add_child(preload("res://addons/drablo_toolkit/class_editor.gd").new())
	var survival_tab = _tab(tabs,"Survival")
	survival_tab.add_child(preload("res://addons/drablo_toolkit/survival_editor.gd").new())
	var item_tab = _tab(tabs,"Items")
	item_list = OptionButton.new()
	item_tab.add_child(item_list)
	item_list.item_selected.connect(_load_selected)
	_button(item_tab,"Refresh resource list",_reload_items)
	var row = HBoxContainer.new()
	item_tab.add_child(row)
	_button(row,"New",_new_item)
	_button(row,"Duplicate",_duplicate_item)
	for key in ["id","title","kind","rarity","power","width","height","max_stack","slots","modifiers","use_effect","required_level","required_attributes","price","weight","visual_type","required_classes","set_id","unique_effect","curse_modifiers","skill_bonuses"]:
		var label = Label.new()
		label.text = key + (" (JSON)" if key in ["slots","modifiers","required_attributes","required_classes","curse_modifiers","skill_bonuses"] else "")
		item_tab.add_child(label)
		if key in ["slots","modifiers","required_attributes","required_classes","curse_modifiers","skill_bonuses"]:
			var edit = TextEdit.new()
			edit.custom_minimum_size.y = 65
			fields[key] = edit
			item_tab.add_child(edit)
		elif key == "kind":
			var option = OptionButton.new()
			for kind in ["weapon","consumable","armor","material"]: option.add_item(kind)
			fields[key] = option
			item_tab.add_child(option)
		elif key in ["rarity","power","width","height","max_stack","required_level","price","weight"]:
			var number = SpinBox.new()
			number.min_value = 0
			number.max_value = 999999
			number.step = 0.1 if key == "power" else 1.0
			fields[key] = number
			item_tab.add_child(number)
		else:
			var line = LineEdit.new()
			fields[key] = line
			item_tab.add_child(line)
	var tint_label = Label.new()
	tint_label.text = "Tint"
	item_tab.add_child(tint_label)
	fields.tint = ColorPickerButton.new()
	item_tab.add_child(fields.tint)
	overwrite = CheckBox.new()
	overwrite.text = "Allow overwriting existing ID (backup kept)"
	item_tab.add_child(overwrite)
	_button(item_tab,"Validate and save .tres",_save_item)
	_button(item_tab,"Archive unused item…",func(): delete_confirm.popup_centered())
	delete_confirm = ConfirmationDialog.new()
	delete_confirm.dialog_text = "Archive this ID after scanning project references?\nOriginal will be preserved in data/items/.trash.\nExternal player saves cannot be inspected."
	delete_confirm.confirmed.connect(_delete_item)
	add_child(delete_confirm)
	_button(item_tab,"Choose texture preview…",func(): texture_dialog.popup_centered_ratio(0.7))
	image_preview = TextureRect.new()
	image_preview.custom_minimum_size = Vector2(96,96)
	image_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	item_tab.add_child(image_preview)
	var preview_note = Label.new()
	preview_note.text = "Görsel eşya Resource dosyasına kaydedilir; çantada aynı görsel kullanılır."
	preview_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item_tab.add_child(preview_note)
	texture_dialog = EditorFileDialog.new()
	texture_dialog.file_mode = EditorFileDialog.FILE_MODE_OPEN_FILE
	texture_dialog.access = EditorFileDialog.ACCESS_RESOURCES
	texture_dialog.add_filter("*.png,*.jpg,*.jpeg,*.webp,*.svg","Textures")
	texture_dialog.file_selected.connect(func(path):
		var texture = load(path)
		if texture is Texture2D: image_preview.texture = texture
		else: status.text = "Selected resource is not a Texture2D.")
	add_child(texture_dialog)
	var weather_form = preload("res://addons/drablo_toolkit/weather_editor.gd").new()
	weather_form.name = "Weather"
	tabs.add_child(weather_form)
	var skill_tab = _tab(tabs,"Skills")
	skills = OptionButton.new()
	for id in Data.skill_ids(): skills.add_item(id)
	skill_tab.add_child(skills)
	rank = SpinBox.new()
	rank.min_value = 1
	rank.max_value = 10
	skill_tab.add_child(rank)
	skill_output = TextEdit.new()
	skill_output.editable = false
	skill_output.custom_minimum_size = Vector2(280,420)
	skill_tab.add_child(skill_output)
	skills.item_selected.connect(func(_index): _preview_skill())
	rank.value_changed.connect(func(_value): _preview_skill())
	status = Label.new()
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(status)
	_reload_items()
	_new_item()
	_preview_skill()

func _tab(tabs: TabContainer,title: String) -> VBoxContainer:
	var scroll = ScrollContainer.new()
	scroll.name = title
	tabs.add_child(scroll)
	var box = VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(box)
	return box

func _button(parent: Node,title: String,action: Callable):
	var button = Button.new()
	button.text = title
	button.pressed.connect(action)
	parent.add_child(button)

func _reload_items():
	item_list.clear()
	var dir = DirAccess.open("res://data/items")
	if dir == null: return
	for file in dir.get_files():
		if file.ends_with(".tres") and not file.ends_with(".pending.tres"):
			item_list.add_item(file)
			item_list.set_item_metadata(item_list.item_count - 1,"res://data/items/" + file)

func _fill(data: Dictionary):
	image_preview.texture = data.get("icon")
	for key in fields:
		var control = fields[key]
		if control is SpinBox: control.value = data.get(key,0)
		elif control is OptionButton:
			for index in range(control.item_count):
				if control.get_item_text(index) == data.get(key,"weapon"): control.select(index)
		elif control is ColorPickerButton: control.color = data.get(key,Color.WHITE)
		else: control.text = JSON.stringify(data.get(key,[] if key in ["slots","required_classes"] else {}),"\t") if key in ["slots","modifiers","required_attributes","required_classes","curse_modifiers","skill_bonuses"] else str(data.get(key,""))
	overwrite.button_pressed = false

func _new_item():
	_fill({"id":"new_item","title":"New item","kind":"weapon","rarity":0,"power":1,"width":1,"height":1,"max_stack":1,"slots":[],"modifiers":{},"use_effect":"heal","required_level":1,"required_attributes":{},"price":0,"weight":0,"visual_type":"sword","required_classes":[],"set_id":"","unique_effect":"","curse_modifiers":{},"skill_bonuses":{}})

func _duplicate_item():
	fields.id.text += "_copy"
	fields.title.text += " copy"
	overwrite.button_pressed = false
	status.text = "Choose a unique ID and save to create the duplicate."

func _load_selected(index: int):
	var resource = ResourceLoader.load(item_list.get_item_metadata(index),"",ResourceLoader.CACHE_MODE_IGNORE)
	if resource is Resource and Data.has_property(resource,"id"):
		_fill(Data.item_data(resource))
		status.text = "Loaded " + resource.resource_path

func _collect_item() -> Dictionary:
	var data = {}
	data.icon = image_preview.texture
	for key in fields:
		var control = fields[key]
		if control is SpinBox: data[key] = control.value
		elif control is OptionButton: data[key] = control.get_item_text(control.selected)
		elif control is ColorPickerButton: data[key] = control.color
		elif key in ["slots","modifiers","required_attributes","required_classes","curse_modifiers","skill_bonuses"]:
			var parser = JSON.new()
			if parser.parse(control.text) != OK:
				status.text = key + ": " + parser.get_error_message()
				return {}
			data[key] = parser.data
		else: data[key] = control.text.strip_edges()
	return data

func _save_item():
	var data = _collect_item()
	if data.is_empty(): return
	var result = Data.save_item(data,overwrite.button_pressed)
	status.text = "Saved " + result.path if result.ok else result.error
	if result.ok:
		if not result.unsupported.is_empty(): status.text += "\nUnsupported schema fields: " + str(result.unsupported)
		EditorInterface.get_resource_filesystem().scan()
		_reload_items()

func _delete_item():
	var result = Data.safe_delete(fields.id.text.strip_edges())
	status.text = "Archived: " + result.path if result.ok else result.error
	if result.ok:
		EditorInterface.get_resource_filesystem().scan()
		_reload_items()

func _load_weather():
	weather.text = FileAccess.get_file_as_string("res://data/weather/states.json")

func _save_weather():
	var error = Data.save_weather(weather.text)
	status.text = "Weather saved; previous file preserved as .bak." if error.is_empty() else error

func _preview_skill():
	if skills.item_count == 0: return
	var preview = Data.skill_preview(skills.get_item_text(skills.selected),int(rank.value))
	rank.max_value = preview.get("max_rank",1)
	skill_output.text = JSON.stringify(preview,"\t")
