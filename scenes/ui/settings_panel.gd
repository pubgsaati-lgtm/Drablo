extends PanelContainer
signal closed
var service: RefCounted
var _capture: String = ""
var _message: Label
var _rows: VBoxContainer
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	if service == null: service = load("res://systems/settings/settings_service.gd").new()
	build()
func build() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var margin := MarginContainer.new()
	for edge in ["left", "right", "top", "bottom"]: margin.add_theme_constant_override("margin_" + edge, 24)
	add_child(margin)
	var scroll := ScrollContainer.new(); margin.add_child(scroll)
	_rows = VBoxContainer.new(); _rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL; scroll.add_child(_rows)
	var title := Label.new(); title.text = "AYARLAR"; title.add_theme_font_size_override("font_size", 26); _rows.add_child(title)
	var resolution := OptionButton.new()
	for index in range(service.RESOLUTIONS.size()):
		var size_value: Vector2i = service.RESOLUTIONS[index]
		resolution.add_item("%d × %d" % [size_value.x, size_value.y])
		if size_value == service.values.resolution: resolution.select(index)
	resolution.item_selected.connect(func(index): change("resolution", service.RESOLUTIONS[index]))
	row("Çözünürlük", resolution)
	var quality := OptionButton.new()
	for title_text in ['Düşük','Orta','Yüksek','Ultra','Özel']: quality.add_item(title_text)
	quality.select(['low','medium','high','ultra','custom'].find(service.values.quality))
	quality.item_selected.connect(func(index):
		if index<4: service.set_preset(['low','medium','high','ultra'][index]); service.apply(get_window()); build())
	row('Grafik kalitesi',quality)
	var shadows := OptionButton.new()
	for title_text in ['Kapalı','Keskin','Yumuşak','Yüksek örnekleme']: shadows.add_item(title_text)
	shadows.select(service.values.shadows); shadows.item_selected.connect(func(index): change('shadows',index))
	row('Dinamik gölgeler',shadows)
	for pair in [["fullscreen", "Tam ekran"], ["vsync", "Dikey eşitleme"], ["enemy_info", "Düşman bilgisi (O)"],['post_processing','Renk ve atmosfer'],['camera_effects','Kamera yumuşatma']]:
		var toggle := CheckButton.new(); toggle.button_pressed = service.values[pair[0]]
		toggle.toggled.connect(func(value): change(pair[0], value))
		row(pair[1], toggle)
	for pair in [["effects", "Hava efektleri"],['particles','Parçacık yoğunluğu'], ["ui_scale", "Arayüz ölçeği"], ["master", "Ana ses"], ["music", "Müzik"], ["sfx", "Efekt sesi"], ["ambience", "Ortam sesi"]]:
		var slider := HSlider.new(); slider.min_value = 0.75 if pair[0] == "ui_scale" else 0.0
		slider.max_value = 1.5 if pair[0] == "ui_scale" else 1.0; slider.step = 0.05; slider.value = service.values[pair[0]]
		slider.custom_minimum_size.x = 240
		slider.value_changed.connect(func(value): change(pair[0], value))
		row(pair[1], slider)
	var names := {"move_left": "Sol", "move_right": "Sağ", "move_up": "Yukarı", "move_down": "Aşağı", "attack": "Saldırı", "power": "Güç saldırısı", "interact": "Etkileşim"}
	for action in service.bindings:
		var button := Button.new(); button.text = OS.get_keycode_string(service.bindings[action])
		button.pressed.connect(func(): _capture = action; _message.text = "Yeni tuşa basın. İptal: ESC")
		row(names[action], button)
	_message = Label.new(); _message.text = "Değişiklikler hemen uygulanır. Kaydet ile kalıcı olur."; _rows.add_child(_message)
	var buttons := HBoxContainer.new(); _rows.add_child(buttons)
	var save := Button.new(); save.text = "Kaydet"; buttons.add_child(save)
	save.pressed.connect(func(): _message.text = "Ayarlar kaydedildi." if service.save_settings() == OK else "Ayarlar kaydedilemedi.")
	var reset := Button.new(); reset.text = "Varsayılanlar"; buttons.add_child(reset)
	reset.pressed.connect(func(): service.reset_defaults(); service.apply(get_window()); build())
	var back := Button.new(); back.text = "Geri"; buttons.add_child(back); back.pressed.connect(func(): closed.emit())
func row(text: String, control: Control) -> void:
	var container := HBoxContainer.new(); _rows.add_child(container)
	var label := Label.new(); label.text = text; label.custom_minimum_size.x = 190; container.add_child(label)
	control.size_flags_horizontal = Control.SIZE_EXPAND_FILL; container.add_child(control)
func change(key: String, value: Variant) -> void:
	if service.set_value(key, value): service.apply(get_window())
func _input(event: InputEvent) -> void:
	if _capture.is_empty() or not event is InputEventKey or not event.pressed or event.echo: return
	get_viewport().set_input_as_handled()
	if event.keycode == KEY_ESCAPE:
		_capture = ""; _message.text = "Tuş değişikliği iptal edildi."; return
	if service.remap(_capture, event.physical_keycode if event.physical_keycode != 0 else event.keycode):
		_capture = ""; service.apply(get_window()); build()
	else: _message.text = "Tuş kullanılıyor veya ayrılmış. Başka bir tuş seçin."
