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
var menus = preload("res://scenes/ui/expansion_menus.gd").new()
var settings = preload("res://systems/settings/settings_service.gd").new()
var audio_director: Node
var survival_label: Label
var hotbar_row: HBoxContainer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	menus.main = self
	settings.load_settings()
	settings.changed.connect(apply_settings)
	audio_director = load("res://systems/audio/audio_director.gd").new()
	add_child(audio_director)
	audio_director.configure(settings)
	audio_director.start_ambience()
	layer = CanvasLayer.new()
	layer.layer = 2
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
	survival_label = null
	hotbar_row = null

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
	label_in(box, "Külkapı · Geliştirme sürümü", 14)
	button_in(box, "Yeni Oyun", character_menu)
	button_in(box, "Kayıt Yükle", load_game).disabled = not FileAccess.file_exists(store.path) and not FileAccess.file_exists(store.path + ".bak")
	if is_instance_valid(world):
		button_in(box, "Oyuna Dön", resume_game)
	button_in(box, "Jenerik", credits)
	button_in(box, "Ayarlar", settings_menu)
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
	var class_choice := OptionButton.new()
	for title in ["Savaşçı · Çelik ve irade", "Necromancer · Ölü diriltme", "Avcı · Kurt evcilleştirme"]: class_choice.add_item(title)
	box.add_child(class_choice)
	label_in(box, "Külkapı'nın son nöbetçisi.\nMezarlığın muhafızlarını yen, ganimeti topla.\nSol tık: sınıf saldırısı · K: yetenek öğren · 1–9: kullan", 17)
	var name_field := LineEdit.new()
	name_field.placeholder_text = "Karakter adı"
	name_field.max_length = 24
	name_field.text = "Gezgin"
	box.add_child(name_field)
	label_in(box, "Her sınıfta 3 ağaç, 24 yetenek · Necromancer: R ile dirilt · Avcı: E ile yemle", 13)
	label_in(box, "Yeni oyun mevcut kaydı otomatik olarak silmez.", 13)
	button_in(box, "Külkapı'ya Gir", func():
		state.new_character(name_field.text, ["warrior", "necromancer", "hunter"][class_choice.selected])
		for item in ["bread", "water", "wood", "raw_meat", "raw_meat", "raw_meat", "cloth", "cloth", "bandage"]: state.add_item(item)
		start_world())
	button_in(box, "Geri", show_menu)

func start_world() -> void:
	if is_instance_valid(world):
		remove_child(world)
		world.queue_free()
	world = World.instantiate()
	world.state = state
	world.audio = audio_director
	world.process_mode = Node.PROCESS_MODE_PAUSABLE
	world.notice.connect(notify)
	world.player_died.connect(death_menu)
	world.service_requested.connect(func(kind):
		if kind == "trade": menus.trade_menu()
		elif kind == "stash": menus.stash_menu())
	add_child(world)
	apply_settings()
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
	survival_label = label_in(top_box, "", 13)
	var help := label_in(ui, "WASD Hareket · E Etkileşim · TAB Çanta · U Karakter\nK Yetenek · B Kamp · P Ekip · M Harita · F4 Görev\nSol tık / Boşluk Saldırı · Q Geniş darbe · 1–9 Yetenek", 13)
	help.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	help.offset_left = -590
	help.offset_right = -22
	help.offset_top = 24
	help.offset_bottom = 76
	help.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var minimap = load("res://scenes/ui/world_map.gd").new()
	minimap.world = world; minimap.compact = true
	ui.add_child(minimap)
	minimap.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	minimap.offset_left = -260; minimap.offset_right = -20; minimap.offset_top = 100; minimap.offset_bottom = 260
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
	label_in(middle, state.class_id.to_upper() + " / SON NÖBET", 16)
	var actions := HBoxContainer.new()
	middle.add_child(actions)
	button_in(actions, "[Q] Geniş darbe", func(): world.player.attack(true))
	button_in(actions, "[TAB] Çanta", inventory_menu)
	button_in(actions, "[F5] Kayıt", save_game)
	hotbar_row = HBoxContainer.new()
	middle.add_child(hotbar_row)
	for i in range(9):
		var slot: Button = button_in(hotbar_row, str(i + 1), cast_slot.bind(i))
		slot.custom_minimum_size = Vector2(43, 28)
		slot.add_theme_font_size_override("font_size", 12)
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
	menus.inventory_menu()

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
	var box := centered_panel(800, 600)
	label_in(box, state.character_name + " · " + state.class_id, 28)
	label_in(box, "Seviye %d · XP %d/%d · Dağıtılabilir puan %d" % [state.level, state.xp, state.xp_needed(), state.stat_points], 19)
	var grid := GridContainer.new()
	grid.columns = 4
	box.add_child(grid)
	var titles := {"strength": "Güç", "dexterity": "Çeviklik", "vitality": "Canlılık", "intelligence": "Zekâ", "wisdom": "Bilgelik", "willpower": "İrade", "endurance": "Dayanıklılık", "luck": "Şans"}
	for key in state.attributes:
		label_in(grid, "%s: %d" % [titles[key], state.attributes[key]], 17)
		button_in(grid, "+", func(): state.spend_attribute(key); character_stats()).disabled = state.stat_points <= 0
	var derived: Dictionary = state.stats()
	label_in(box, "HP %.0f / %.0f · Mana %.0f / %.0f · Enerji %.0f\nFizik hasar %.1f · Büyü hasarı %.1f · Zırh %.1f\nKritik %%%.1f · Blok %%%.1f · Kaçınma %%%.1f" % [state.hp, derived.max_hp, state.mana, derived.max_mana, state.stamina, derived.physical_damage, derived.magical_damage, derived.armor, derived.critical_chance * 100, derived.block_chance * 100, derived.dodge * 100], 18)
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
		mana_orb.fraction = state.mana / state.max_mana()
		mana_label.text = "%.0f / %.0f MANA" % [state.mana, state.max_mana()]
		xp_bar.max_value = state.xp_needed()
		xp_bar.value = state.xp
		stats_label.text = "%s · Sv %d · %d/9 muhafız" % [state.character_name, state.level, state.defeated.size()]
		if is_instance_valid(survival_label):
			var climate: Dictionary = state.weather.exposure(world.indoors)
			survival_label.text = "%s · %02d:%02d · %.0f °C\nAçlık %.0f · Su ihtiyacı %.0f · Yorgunluk %.0f\nVücut %.1f °C · Islaklık %.0f · Ekip %d/3" % [climate.label, int(state.weather.hour), int(fmod(state.weather.hour, 1) * 60), climate.temperature, state.survival.hunger, state.survival.thirst, state.survival.fatigue, state.survival.body_temperature, state.survival.wetness, state.party.members.size()]
		if is_instance_valid(hotbar_row):
			for i in range(9):
				var id: String = state.hotbar[i]
				var slot: Button = hotbar_row.get_child(i)
				var remaining: float = state.skills.cooldowns.get(id, 0)
				slot.text = "%.0f" % ceilf(remaining) if remaining > 0 else str(i + 1)
				slot.tooltip_text = state.skills.catalog[id].title if state.skills.catalog.has(id) else "Boş yuva"
				slot.disabled = not state.skills.ranks.has(id) or remaining > 0
		audio_director.set_weather(state.weather.state, world.indoors)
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
		KEY_K: menus.skills_menu()
		KEY_B: menus.camp_menu()
		KEY_P: menus.party_menu()
		KEY_F4: menus.quests_menu()
		KEY_M: map_menu()
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9:
			if not get_tree().paused: cast_slot(event.physical_keycode - KEY_1)

func cast_slot(index: int) -> void:
	if not is_instance_valid(world) or get_tree().paused: return
	world.player.facing = world.player.position.direction_to(world.player.get_global_mouse_position())
	if not world.player.skill_runtime.cast(state.hotbar[index]): notify("Yetenek öğrenilmedi, kaynak eksik veya bekleme sürüyor.")

func apply_settings() -> void:
	settings.apply(get_window())
	if is_instance_valid(world): world.overlay.intensity = settings.values.effects

func settings_menu() -> void:
	get_tree().paused = true
	clear_ui()
	var settings_panel = load("res://scenes/ui/settings_panel.gd").new()
	settings_panel.service = settings
	settings_panel.closed.connect(show_menu)
	ui.add_child(settings_panel)

func map_menu() -> void:
	get_tree().paused = true
	clear_ui()
	var map = load("res://scenes/ui/world_map.gd").new()
	map.world = world
	map.close_requested.connect(resume_game)
	ui.add_child(map)
	map.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	map.offset_left = -420; map.offset_top = -280; map.offset_right = 420; map.offset_bottom = 280
