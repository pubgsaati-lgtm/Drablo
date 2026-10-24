extends Node

const State = preload("res://systems/character/game_state.gd")
const Store = preload("res://systems/saving/save_store.gd")
const World = preload("res://scenes/world/world.tscn")
const Orb = preload("res://scenes/ui/orb.gd")
var state = State.new()
var store = Store.new()
var world: Node2D
var layer: CanvasLayer
var ui: Control
var modal: Control
var notice_label: Label
var stats_label: Label
var hp_label: Label
var mana_label: Label
var hp_orb: Control
var mana_orb: Control
var xp_bar: ProgressBar
var notice_time := 0.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = CanvasLayer.new()
	add_child(layer)
	ui = Control.new()
	ui.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(ui)
	var theme := Theme.new()
	theme.default_font_size = 17
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color(0.045, 0.052, 0.058, 0.97)
	panel.border_color = Color(0.38, 0.29, 0.17)
	panel.set_border_width_all(2)
	panel.set_content_margin_all(14)
	theme.set_stylebox("panel", "PanelContainer", panel)
	var normal := panel.duplicate()
	normal.bg_color = Color(0.1, 0.11, 0.12)
	normal.set_content_margin_all(9)
	theme.set_stylebox("normal", "Button", normal)
	var hover := normal.duplicate()
	hover.bg_color = Color(0.2, 0.17, 0.12)
	hover.border_color = Color(0.75, 0.55, 0.27)
	theme.set_stylebox("hover", "Button", hover)
	theme.set_stylebox("pressed", "Button", hover)
	theme.set_color("font_color", "Label", Color(0.85, 0.82, 0.73))
	ui.theme = theme
	show_menu()

func clear_ui() -> void:
	for child in ui.get_children():
		child.queue_free()
	modal = null
	notice_label = null
	stats_label = null
	hp_orb = null

func label_in(parent: Node, text: String, font_size: int = 17) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	parent.add_child(label)
	return label

func button_in(parent: Node, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func centered_panel(width: float, height: float) -> VBoxContainer:
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.position -= Vector2(width, height) * 0.5
	panel.size = Vector2(width, height)
	ui.add_child(panel)
	modal = panel
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	return box

func show_menu() -> void:
	get_tree().paused = true
	clear_ui()
	var background := ColorRect.new()
	background.color = Color(0.025, 0.035, 0.045, 0.95)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.add_child(background)
	var box := centered_panel(460, 530)
	var logo := label_in(box, "D R A B L O", 52)
	logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	logo.add_theme_color_override("font_color", Color(0.8, 0.57, 0.3))
	var subtitle := label_in(box, "KÜLKAPI'NIN SON NÖBETİ", 15)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label_in(box, "Phase 1 · Geliştirme sürümü", 14)
	button_in(box, "Yeni Oyun", character_menu)
	button_in(box, "Kayıt Yükle", load_game).disabled = not FileAccess.file_exists(store.path) and not FileAccess.file_exists(store.path + ".bak")
	if is_instance_valid(world):
		button_in(box, "Oyuna Dön", resume_game)
	button_in(box, "Jenerik", credits)
	button_in(box, "Çıkış", func(): get_tree().quit())
	label_in(box, "Godot 4.7.1 · Özgün prosedürel çizimler", 13)

func credits() -> void:
	clear_ui()
	var box := centered_panel(550, 330)
	label_in(box, "DRABLO", 36)
	label_in(box, "Oyun vizyonu: pubgsaati-lgtm\nMotor: Godot Engine — MIT\nKod ve prosedürel çizimler: DRABLO projesi\nTelifli Diablo varlıkları kullanılmamıştır.\nNihai görsel ve ses üretimi henüz tamamlanmadı.", 17)
	button_in(box, "Geri", show_menu)

func character_menu() -> void:
	clear_ui()
	var box := centered_panel(570, 420)
	label_in(box, "YENİ NÖBETÇİ", 30)
	label_in(box, "SAVAŞÇI  ·  Çelik ve irade", 23)
	label_in(box, "Külkapı'nın son nöbetçisi.\nMezarlığın muhafızlarını yen, ganimeti topla.\nSol tık: kılıç darbesi · 1: mana kullanan geniş darbe", 17)
	var name_field := LineEdit.new()
	name_field.placeholder_text = "Karakter adı"
	name_field.max_length = 24
	name_field.text = "Gezgin"
	box.add_child(name_field)
	label_in(box, "Diğer 19 sınıf sonraki içerik aşamasında geliştirilecek.", 13)
	label_in(box, "Yeni oyun mevcut kaydı otomatik olarak silmez.", 13)
	button_in(box, "Külkapı'ya Gir", func():
		state.new_character(name_field.text)
		start_world())
	button_in(box, "Geri", show_menu)

func start_world() -> void:
	if is_instance_valid(world):
		remove_child(world)
		world.queue_free()
	world = World.instantiate()
	world.state = state
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	world.notice.connect(notify)
	world.player_died.connect(death_menu)
	add_child(world)
	get_tree().paused = false
	build_hud()
	notify("Külkapı · Doğudaki mezarlığa ilerle. E: eşya al / sunakta dinlen.")

func resume_game() -> void:
	if is_instance_valid(world) and world.player.dead:
		death_menu()
		return
	get_tree().paused = false
	build_hud()

func build_hud() -> void:
	clear_ui()
	var top := PanelContainer.new()
	top.position = Vector2(22, 18)
	ui.add_child(top)
	var top_box := VBoxContainer.new()
	top.add_child(top_box)
	label_in(top_box, "K Ü L K A P I", 22)
	stats_label = label_in(top_box, "")
	label_in(top_box, "Doğu mezarlığındaki 9 muhafızı yen.", 14)
	var help := label_in(ui, "WASD  Hareket     E  Etkileşim     TAB  Çanta     U  Karakter\nSol tık  Saldırı     1  Geniş darbe     F5  Kaydet     ESC  Menü", 14)
	help.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	help.offset_left = -590
	help.offset_right = -22
	help.offset_top = 24
	help.offset_bottom = 76
	help.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bottom := PanelContainer.new()
	bottom.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	bottom.position = Vector2(-380, -132)
	bottom.size = Vector2(760, 116)
	ui.add_child(bottom)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	bottom.add_child(row)
	var hp_box := VBoxContainer.new()
	row.add_child(hp_box)
	hp_orb = Orb.new()
	hp_orb.custom_minimum_size = Vector2(80, 70)
	hp_box.add_child(hp_orb)
	hp_label = label_in(hp_box, "", 13)
	var middle := VBoxContainer.new()
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(middle)
	label_in(middle, "SAVAŞÇI  /  SON NÖBET", 16)
	var actions := HBoxContainer.new()
	middle.add_child(actions)
	button_in(actions, "[1] Geniş darbe", func(): world.player.attack(true))
	button_in(actions, "[TAB] Çanta", inventory_menu)
	button_in(actions, "[F5] Kayıt", save_game)
	xp_bar = ProgressBar.new()
	xp_bar.custom_minimum_size.y = 10
	xp_bar.show_percentage = false
	middle.add_child(xp_bar)
	var mana_box := VBoxContainer.new()
	row.add_child(mana_box)
	mana_orb = Orb.new()
	mana_orb.tint = Color(0.08, 0.25, 0.75)
	mana_orb.custom_minimum_size = Vector2(80, 70)
	mana_box.add_child(mana_orb)
	mana_label = label_in(mana_box, "", 13)
	notice_label = label_in(ui, "", 18)
	notice_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	notice_label.position = Vector2(-420, -177)
	notice_label.size.x = 840
	notice_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func inventory_menu() -> void:
	get_tree().paused = true
	clear_ui()
	var box := centered_panel(820, 570)
	label_in(box, "ENVANTER   ·   %d / 40" % state.inventory.size(), 27)
	label_in(box, "Kuşanılan: %s   |   Hasar: %.0f   |   Altın: %d" % [state.ITEMS[state.equipment].title, state.damage(), state.gold], 17)
	label_in(box, "Eşyaya tıkla: kuşan / iksir iç. Kuşanılan silah çantada yer kaplamaz.", 14)
	var grid := GridContainer.new()
	grid.columns = 8
	box.add_child(grid)
	for i in range(40):
		var title := "·"
		var item: Resource
		if i < state.inventory.size():
			item = state.ITEMS[state.inventory[i]]
			title = item.title.replace(" ", "\n")
		var button := button_in(grid, title, use_item.bind(i))
		button.custom_minimum_size = Vector2(91, 62)
		button.add_theme_font_size_override("font_size", 12)
		button.disabled = item == null
		if item:
			button.add_theme_color_override("font_color", item.tint)
			button.tooltip_text = "%s\nGüç: %.0f\n%s" % [item.title, item.power, "Kuşan" if item.kind == "weapon" else "40 HP iyileştir"]
	button_in(box, "Oyuna Dön", resume_game)

func use_item(index: int) -> void:
	if index >= state.inventory.size():
		return
	if state.ITEMS[state.inventory[index]].kind == "weapon":
		state.equip(index)
	else:
		state.consume(index)
	inventory_menu()

func character_stats() -> void:
	get_tree().paused = true
	clear_ui()
	var box := centered_panel(520, 370)
	label_in(box, state.character_name + " · Savaşçı", 28)
	label_in(box, "Seviye %d   XP %d / %d\nGüç %d   Hasar %.0f\nHP %.0f / %.0f\nKalan stat puanı: %d" % [state.level, state.xp, state.xp_needed(), state.strength, state.damage(), state.hp, state.max_hp(), state.stat_points], 21)
	button_in(box, "Güç +1", func(): state.spend_strength(); character_stats()).disabled = state.stat_points <= 0
	button_in(box, "Oyuna Dön", resume_game)

func save_game() -> void:
	if world.player.dead:
		notify("Ölü karakter kaydedilmedi.")
		return
	world.sync_loot()
	notify("İlerleme kaydedildi." if store.write(state) else store.last_error)

func load_game() -> void:
	if store.read_into(state):
		start_world()
		if not store.last_error.is_empty():
			notify(store.last_error)
	else:
		var box := modal.get_child(0)
		label_in(box, store.last_error, 14)

func death_menu() -> void:
	get_tree().paused = true
	clear_ui()
	var box := centered_panel(500, 350)
	label_in(box, "KARANLIĞA YENİLDİN", 29)
	label_in(box, "Sunakta diril: altının %10'unu kaybet.\nMevcut kayıt otomatik değiştirilmez.")
	button_in(box, "Sunakta Diril", func():
		state.gold = int(state.gold * 0.9)
		state.hp = state.max_hp()
		state.mana = 60
		state.location = Vector2.ZERO
		start_world())
	button_in(box, "Ana Menü", show_menu)

func notify(message: String) -> void:
	if is_instance_valid(notice_label):
		notice_label.text = message
		notice_time = 5

func _process(delta: float) -> void:
	if is_instance_valid(hp_orb):
		hp_orb.fraction = state.hp / state.max_hp()
		mana_orb.fraction = state.mana / 60
		hp_orb.queue_redraw()
		mana_orb.queue_redraw()
		hp_label.text = "%.0f / %.0f HP" % [state.hp, state.max_hp()]
		mana_label.text = "%.0f / 60 MANA" % state.mana
		xp_bar.max_value = state.xp_needed()
		xp_bar.value = state.xp
		stats_label.text = "%s · Sv %d · %d/9 muhafız" % [state.character_name, state.level, state.defeated.size()]
		notice_time -= delta
		if notice_time <= 0:
			notice_label.text = ""

func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if not is_instance_valid(world) or world.player.dead:
		return
	match event.physical_keycode:
		KEY_ESCAPE:
			if get_tree().paused:
				resume_game()
			else:
				show_menu()
		KEY_TAB:
			if get_tree().paused:
				resume_game()
			else:
				inventory_menu()
		KEY_U:
			character_stats()
		KEY_F5:
			save_game()
