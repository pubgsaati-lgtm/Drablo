extends Control
signal close_requested
var settings: RefCounted
var widgets: Dictionary = {}
var handles: Dictionary = {}
var editing := false
var _dragging := ""
var _offset := Vector2.ZERO
var _toolbar: PanelContainer
var _selected := "hp"
var _scale_control: HSlider
var _visibility_control: CheckButton
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(apply_layout)
func register_widget(id: String, content: Control, dimensions: Vector2) -> void:
	var wrapper := Control.new(); wrapper.name = "HUD_" + id; wrapper.size = dimensions
	wrapper.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(wrapper)
	if content.get_parent() != null: content.reparent(wrapper)
	else: wrapper.add_child(content)
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	widgets[id] = wrapper
	var handle := Panel.new(); handle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	handle.mouse_filter = Control.MOUSE_FILTER_STOP
	var style := StyleBoxFlat.new(); style.bg_color = Color(0.15,0.38,0.5,0.35); style.border_color = Color(0.5,0.8,1)
	style.set_border_width_all(2); handle.add_theme_stylebox_override("panel",style)
	wrapper.add_child(handle); handle.z_index = 20
	handle.gui_input.connect(func(event): drag_input(id,event))
	handles[id] = handle
	apply_layout()
func apply_layout() -> void:
	if settings == null: return
	var area := size if size.x > 0 and size.y > 0 else get_viewport_rect().size
	for id in widgets:
		var widget: Control = widgets[id]; var entry: Dictionary = settings.hud_layout[id]
		widget.scale = Vector2.ONE * float(entry.scale)
		widget.position = Vector2(entry.x,entry.y) * area
		widget.position = widget.position.clamp(Vector2.ZERO, (area - widget.size * widget.scale).max(Vector2.ZERO))
		widget.visible = editing or entry.visible
		handles[id].visible = editing
func move_widget(id: String, position_value: Vector2) -> void:
	if not widgets.has(id): return
	var area := size if size.x > 0 and size.y > 0 else get_viewport_rect().size
	var point := position_value.clamp(Vector2.ZERO, (area - widgets[id].size * widgets[id].scale).max(Vector2.ZERO))
	var entry: Dictionary = settings.hud_layout[id].duplicate()
	entry.x = point.x / maxf(area.x,1); entry.y = point.y / maxf(area.y,1)
	settings.set_hud_widget(id,entry); apply_layout()
func drag_input(id: String, event: InputEvent) -> void:
	if not editing: return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_dragging = id; _offset = get_global_mouse_position() - widgets[id].global_position
		else: _dragging = ""
		accept_event()
func _input(event: InputEvent) -> void:
	if not editing or _dragging.is_empty(): return
	if event is InputEventMouseMotion:
		move_widget(_dragging, get_global_mouse_position() - global_position - _offset)
		get_viewport().set_input_as_handled()
	if event is InputEventMouseButton and not event.pressed:
		_dragging = ""; get_viewport().set_input_as_handled()
func set_editing(value: bool) -> void:
	editing = value; _dragging = ""
	if _toolbar == null: create_toolbar()
	_toolbar.visible = editing
	apply_layout()
func create_toolbar() -> void:
	_toolbar = PanelContainer.new(); _toolbar.position = Vector2(330, 110); _toolbar.z_index = 100
	add_child(_toolbar)
	var box := VBoxContainer.new(); _toolbar.add_child(box)
	var title := Label.new(); title.text = "HUD DÜZENİ · Kutuları sürükle · F3: kaydet ve oyuna dön"; box.add_child(title)
	var row := HBoxContainer.new(); box.add_child(row)
	var choice := OptionButton.new()
	for id in settings.DEFAULT_HUD: choice.add_item({"hp":"Can","mana":"Mana","hotbar":"Yetenek çubuğu","minimap":"Mini harita"}[id])
	choice.item_selected.connect(func(index): _selected = settings.DEFAULT_HUD.keys()[index]; refresh_controls())
	row.add_child(choice)
	_scale_control = HSlider.new(); _scale_control.min_value = 0.5; _scale_control.max_value = 1.8; _scale_control.step = 0.05; _scale_control.custom_minimum_size.x = 180
	_scale_control.value_changed.connect(func(value): update_selected("scale",value))
	row.add_child(_scale_control)
	_visibility_control = CheckButton.new(); _visibility_control.text = "Göster"
	_visibility_control.toggled.connect(func(value): update_selected("visible",value)); row.add_child(_visibility_control)
	var reset := Button.new(); reset.text = "Yerleşimi sıfırla"; reset.pressed.connect(reset_layout); box.add_child(reset)
	var close := Button.new(); close.text = "Kaydet ve dön"; close.pressed.connect(func(): close_requested.emit()); box.add_child(close)
	refresh_controls()
func refresh_controls() -> void:
	_scale_control.set_value_no_signal(settings.hud_layout[_selected].scale)
	_visibility_control.set_pressed_no_signal(settings.hud_layout[_selected].visible)
func update_selected(key: String, value: Variant) -> void:
	var entry: Dictionary = settings.hud_layout[_selected].duplicate(); entry[key] = value
	settings.set_hud_widget(_selected, entry); apply_layout()
func reset_layout() -> void:
	settings.reset_hud(); apply_layout()
	if _toolbar != null: refresh_controls()
