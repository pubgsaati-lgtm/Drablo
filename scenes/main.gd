extends Node

const State = preload("res://systems/character/game_state.gd")
const Store = preload("res://systems/saving/save_store.gd")
const World = preload("res://scenes/world/world.tscn")
const Orb = preload("res://scenes/ui/orb.gd")
const IconFactory = preload("res://scenes/ui/icon_factory.gd")
const SkillPresentation = preload("res://systems/skills/skill_presentation.gd")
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
var hud_composer: Control
var target_panel: Control
var region_label: Label
var graphics_controller: Node

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	menus.main = self
	settings.load_settings()
	settings.changed.connect(apply_settings)
	graphics_controller=preload('res://systems/settings/graphics_controller.gd').new()
	graphics_controller.main=self; add_child(graphics_controller)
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
	theme.default_font_size = 15
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color(0.024, 0.025, 0.027, 0.98)
	panel.border_color = Color(0.59, 0.43, 0.24)
	panel.set_border_width_all(2)
	panel.set_corner_radius_all(5)
	panel.set_content_margin_all(14)
	theme.set_stylebox("panel", "PanelContainer", panel)
	var normal := panel.duplicate()
	normal.bg_color = Color(0.095, 0.085, 0.072, 0.98)
	normal.border_color = Color(0.35,0.28,0.20)
	normal.set_corner_radius_all(4)
	normal.set_content_margin_all(8)
	theme.set_stylebox("normal", "Button", normal)
	var hover := normal.duplicate()
	hover.bg_color = Color(0.23, 0.17, 0.10)
	hover.border_color = Color(0.85, 0.63, 0.34)
	theme.set_stylebox("hover", "Button", hover)
	theme.set_stylebox("pressed", "Button", hover)
	theme.set_color("font_color", "Label", Color(0.85, 0.82, 0.73))
	theme.set_color("font_color","Button",Color(0.92,0.87,0.76))
	theme.set_color("font_hover_color","Button",Color(1.0,0.88,0.61))
	theme.set_color("font_color","OptionButton",Color(0.92,0.87,0.76))
	ui.theme = theme
	show_menu()

func clear_ui() -> void:
	if is_instance_valid(hud_composer) and hud_composer.editing: settings.save_settings()
	hud_composer = null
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
	var available=get_viewport().get_visible_rect().size
	width=minf(width,maxf(280,available.x-32)); height=minf(height,maxf(180,available.y-32))
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.position -= Vector2(width, height) * 0.5
	panel.size = Vector2(width, height)
	ui.add_child(panel)
	modal = panel
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO
	scroll.vertical_scroll_mode=ScrollContainer.SCROLL_MODE_AUTO
	panel.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 12)
	scroll.add_child(box)
	return box

func show_menu() -> void:
	get_tree().paused = true
	clear_ui()
	var background := ColorRect.new()
	background.color = Color(0.025, 0.035, 0.045, 0.95)
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.add_child(background)
	var artwork := TextureRect.new()
	artwork.texture=preload('res://systems/animation/asset_cache.gd').texture('res://assets/menu/monastery_dusk.png')
	artwork.expand_mode=TextureRect.EXPAND_IGNORE_SIZE; artwork.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
	artwork.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); artwork.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.add_child(artwork)
	var box := centered_panel(460, 530)
	var logo := label_in(box, "D R A B L O", 52)
	logo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	logo.add_theme_color_override("font_color", Color(0.8, 0.57, 0.3))
	var subtitle := label_in(box, "KÜLKAPI'NIN SON NÖBETİ", 15)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label_in(box, "Külkapı · Geliştirme sürümü", 14)
	button_in(box, "Yeni Oyun", character_menu)
	button_in(box, "Karakterlerim / Kayıt Yükle", slots_menu)
	if is_instance_valid(world):
		button_in(box, "Oyuna Dön", resume_game)
	button_in(box, "Jenerik", credits)
	button_in(box, "Ayarlar", settings_menu)
	button_in(box, "Çıkış", request_quit)
	label_in(box, "Godot 4.7.1 · Özgün karanlık fantezi dünyası", 13)

func credits() -> void:
	clear_ui()
	var box := centered_panel(550, 330)
	label_in(box, "DRABLO", 36)
	label_in(box, "Oyun vizyonu: pubgsaati-lgtm\nMotor: Godot Engine — MIT\nKod ve prosedürel çizimler: DRABLO projesi\nTelifli Diablo varlıkları kullanılmamıştır.\nNihai görsel ve ses üretimi henüz tamamlanmadı.", 17)
	button_in(box, "Geri", show_menu)

func character_menu() -> void:
	clear_ui()
	var box := centered_panel(640, 650)
	box.add_theme_constant_override("separation", 6)
	label_in(box, "YENİ NÖBETÇİ", 30)
	var class_choice := OptionButton.new()
	var classes: Array = State.Classes.entries()
	for entry in classes:
		class_choice.add_item(entry.title)
		if not entry.get("icon", "").is_empty(): class_choice.set_item_icon(class_choice.item_count - 1, load(entry.icon))
	var class_description := Label.new(); class_description.text = classes[0].description
	class_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	class_choice.item_selected.connect(func(index): class_description.text = classes[index].description)
	box.add_child(class_choice)
	box.add_child(class_description)
	label_in(box, "Külkapı'nın son nöbetçisi.\nMezarlığın muhafızlarını yen, ganimeti topla.\nSol tık: sınıf saldırısı · K: yetenek öğren · 1–9: kullan", 17)
	var name_field := LineEdit.new()
	name_field.placeholder_text = "Karakter adı"
	name_field.max_length = 24
	name_field.text = "Gezgin"
	box.add_child(name_field)
	label_in(box, "Her sınıfta 3 ağaç, 24 yetenek · Necromancer: R ile dirilt · Avcı: E ile yemle", 13)
	var slot_choice := OptionButton.new()
	for entry in store.list_slots():
		if not entry.occupied: slot_choice.add_item("Boş kayıt yuvası %d" % entry.slot, entry.slot)
	box.add_child(slot_choice)
	var hardcore_toggle := CheckButton.new(); hardcore_toggle.text = "Hardcore · Ölüm kalıcıdır"; box.add_child(hardcore_toggle)
	var appearance_controls := {}
	var appearance_row := HBoxContainer.new(); box.add_child(appearance_row)
	for spec in [["skin","Ten",5],["hair","Saç",5],["cloak","Pelerin",6],["hair_style","Saç biçimi",3]]:
		var choice := OptionButton.new()
		for index in range(spec[2]): choice.add_item("%s %d" % [spec[1], index + 1])
		appearance_row.add_child(choice); appearance_controls[spec[0]] = choice
	var preview = load("res://scenes/ui/character_preview.gd").new()
	ui.add_child(preview)
	preview.position = Vector2(135, 350); preview.scale = Vector2(3.0,3.0)
	var refresh_preview := func():
		var appearance := {}
		for key in appearance_controls: appearance[key] = appearance_controls[key].selected
		preview.configure(classes[class_choice.selected].id, appearance)
	for key in appearance_controls: appearance_controls[key].item_selected.connect(func(_index): refresh_preview.call())
	class_choice.item_selected.connect(func(_index): refresh_preview.call())
	refresh_preview.call()
	label_in(box, "Yeni karakter yalnızca boş yuvaya kaydedilir; mevcut karakterler korunur.", 13)
	var begin := button_in(box, "Külkapı'ya Gir", func():
		if slot_choice.item_count == 0: return
		var chosen_slot: int = slot_choice.get_selected_id()
		if store.occupied(chosen_slot): return
		var previous_path: String = store.path
		store.select_slot(chosen_slot)
		var candidate = State.new()
		candidate.new_character(name_field.text, classes[class_choice.selected].id)
		candidate.hardcore = hardcore_toggle.button_pressed
		for key in appearance_controls: candidate.appearance[key] = appearance_controls[key].selected
		for item in ["bread", "water", "wood", "raw_meat", "raw_meat", "raw_meat", "cloth", "cloth", "bandage"]: candidate.add_item(item)
		if store.write(candidate):
			state = candidate; start_world()
		else:
			store.path = previous_path; label_in(box, store.last_error, 13))
	begin.disabled = slot_choice.item_count == 0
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
	if world.has_signal("dialogue_requested"): world.connect("dialogue_requested",menus.dialogue_menu)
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
	region_label = label_in(top_box, world.map_definition.data.title, 22)
	stats_label = label_in(top_box, "")
	label_in(top_box, "O: Düşman bilgisi · F4: Görev günlüğü", 14)
	survival_label = label_in(top_box, "", 13)
	var help := label_in(ui, "WASD hareket  •  Q güçlü darbe  •  E etkileşim  •  K yetenek\nTAB çanta  •  F5 kayıt  •  P ekip  •  M harita  •  F3 HUD  •  1–9 büyü", 12)
	help.modulate.a = 0.68
	help.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	help.offset_left = -520
	help.offset_right = -20
	help.offset_top = 18
	help.offset_bottom = 58
	help.mouse_filter = Control.MOUSE_FILTER_IGNORE
	target_panel = load("res://scenes/ui/target_panel.gd").new()
	ui.add_child(target_panel)
	target_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	target_panel.offset_left=-185; target_panel.offset_right=185; target_panel.offset_top=92; target_panel.offset_bottom=190
	var minimap = load("res://scenes/ui/world_map.gd").new()
	minimap.world = world; minimap.compact = true
	ui.add_child(minimap)
	minimap.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	minimap.offset_left = -260; minimap.offset_right = -20; minimap.offset_top = 100; minimap.offset_bottom = 260
	hud_composer = load("res://scenes/ui/hud_composer.gd").new()
	hud_composer.settings = settings
	ui.add_child(hud_composer)
	hud_composer.close_requested.connect(toggle_hud_editor)
	hud_composer.register_widget("minimap", minimap, Vector2(240,160))
	var hp_box := VBoxContainer.new()
	hp_box.add_theme_constant_override("separation",0)
	ui.add_child(hp_box)
	hp_orb = Orb.new()
	hp_orb.custom_minimum_size=Vector2(102,92)
	hp_box.add_child(hp_orb)
	hp_label = label_in(hp_box, "", 13)
	var hotbar_frame := PanelContainer.new()
	ui.add_child(hotbar_frame)
	var middle := VBoxContainer.new()
	middle.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	middle.add_theme_constant_override("separation",4)
	hotbar_frame.add_child(middle)
	var class_label := label_in(middle,state.class_id.to_upper()+"  ·  SEVİYE "+str(state.level),13)
	class_label.add_theme_color_override("font_color",Color("#dfbd85"))
	# All large action buttons are removed from the combat HUD; the actual
	# Q/TAB/F5 shortcuts and menu actions remain unchanged.
	hotbar_row = HBoxContainer.new()
	hotbar_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hotbar_row.add_theme_constant_override("separation",4)
	middle.add_child(hotbar_row)
	for i in range(9):
		var slot: Button = button_in(hotbar_row, str(i + 1), cast_slot.bind(i))
		slot.custom_minimum_size = Vector2(47, 38)
		slot.add_theme_font_size_override("font_size", 13)
	xp_bar = ProgressBar.new()
	xp_bar.custom_minimum_size.y = 9
	xp_bar.show_percentage = false
	var xp_fill:=StyleBoxFlat.new()
	xp_fill.bg_color=Color("#bd8b48")
	var xp_back:=StyleBoxFlat.new()
	xp_back.bg_color=Color("#211b1b")
	xp_back.border_color=Color("#735333")
	xp_back.set_border_width_all(1)
	xp_bar.add_theme_stylebox_override("fill",xp_fill)
	xp_bar.add_theme_stylebox_override("background",xp_back)
	middle.add_child(xp_bar)
	var mana_box := VBoxContainer.new()
	mana_box.add_theme_constant_override("separation",0)
	ui.add_child(mana_box)
	mana_orb = Orb.new()
	mana_orb.tint = Color(0.08, 0.25, 0.75)
	mana_orb.custom_minimum_size=Vector2(102,92)
	mana_box.add_child(mana_orb)
	mana_label = label_in(mana_box, "", 13)
	hud_composer.register_widget("hp", hp_box, Vector2(116,122))
	hud_composer.register_widget("mana", mana_box, Vector2(116,122))
	hud_composer.register_widget("hotbar",hotbar_frame,Vector2(560,142))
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

func load_game(slot: int = -1) -> void:
	var previous_path: String = store.path
	if slot > 0 and not store.select_slot(slot): return
	var candidate = State.new()
	if store.read_into(candidate):
		state = candidate
		start_world()
		if not store.last_error.is_empty():
			notify(store.last_error)
	else:
		store.path = previous_path
		var box := modal.get_child(0)
		label_in(box, store.last_error, 14)

func death_menu() -> void:
	get_tree().paused = true
	clear_ui()
	var box := centered_panel(500, 350)
	label_in(box, "KARANLIĞA YENİLDİN", 29)
	if state.hardcore:
		var recorded: bool = store.mark_permanent_death(state)
		label_in(box, "Hardcore yolculuğun sona erdi. Bu karakter diriltilemez.")
		if not recorded:
			label_in(box, store.last_error, 14)
			button_in(box, "Ölüm kaydını yeniden dene", death_menu)
		button_in(box, "Ana Menü", show_menu)
		return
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
	if is_instance_valid(target_panel) and is_instance_valid(world):
		target_panel.update_target(world,world.get_global_mouse_position(),delta,settings.values.get("enemy_info",true))
	if is_instance_valid(region_label) and is_instance_valid(world): region_label.text=world.map_definition.data.title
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
		stats_label.text = "%s · Sv %d · Bölgede %d düşman" % [state.character_name, state.level, world.enemies.filter(func(enemy): return not enemy.dead).size()]
		if is_instance_valid(survival_label):
			var climate: Dictionary = state.weather.exposure(world.indoors)
			survival_label.text = "%s · %02d:%02d · %.0f °C\nAçlık %.0f · Su ihtiyacı %.0f · Yorgunluk %.0f\nVücut %.1f °C · Islaklık %.0f · Ekip %d/3" % [climate.label, int(state.weather.hour), int(fmod(state.weather.hour, 1) * 60), climate.temperature, state.survival.hunger, state.survival.thirst, state.survival.fatigue, state.survival.body_temperature, state.survival.wetness, state.party.members.size()]
		if is_instance_valid(survival_label):
			var conditions: Array = state.survival.status_labels()
			if not conditions.is_empty():
				var titles: Array = []
				for index in range(mini(conditions.size(),3)): titles.append(conditions[index].title + " (" + conditions[index].stage + ")")
				survival_label.text += "\nDurum: " + ", ".join(titles) + (" +%d" % (conditions.size()-3) if conditions.size() > 3 else "")
			if state.skills.get("resources") is Dictionary:
				var resources: Dictionary = state.skills.resources
				survival_label.text += "\nÖfke %.0f · Odak %.0f · Ruh %.0f" % [resources.get("rage",0),resources.get("focus",0),resources.get("spirit",0)]
		if is_instance_valid(hotbar_row):
			for i in range(9):
				var id: String = state.hotbar[i]
				var slot: Button = hotbar_row.get_child(i)
				var icon_path: String = state.skills.catalog[id].icon_path if state.skills.catalog.has(id) else ""
				var icon_key:String=id+":"+icon_path
				if slot.get_meta("skill_icon_path","")!=icon_key:
					slot.set_meta("skill_icon_path",icon_key)
					slot.icon=null
					if not id.is_empty() and state.skills.catalog.has(id):
						if not icon_path.is_empty():
							slot.icon=load(icon_path) if ResourceLoader.exists(icon_path) else preload("res://systems/animation/asset_cache.gd").texture(icon_path)
						else:
							var skill=state.skills.catalog[id]
							var effect=skill.effects[0] if not skill.effects.is_empty() else {}
							var profile=SkillPresentation.profile(state.class_id,id,effect)
							slot.icon=IconFactory.icon(id,"skill",str(effect.get("type","passive")),profile.color)
					slot.add_theme_constant_override("icon_max_width",30)
					slot.expand_icon=true
				var remaining: float = state.skills.cooldowns.get(id, 0)
				slot.text = "%.0f" % ceilf(remaining) if remaining > 0 else str(i + 1)
				slot.tooltip_text = state.skills.catalog[id].title if state.skills.catalog.has(id) else "Boş yuva"
				slot.disabled = not state.skills.ranks.has(id) or remaining > 0
		audio_director.set_weather(world.current_exposure.get("state", state.weather.state), world.indoors)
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
		KEY_O:
			settings.set_value("enemy_info",not settings.values.get("enemy_info",true))
			settings.save_settings()
		KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9:
			if not get_tree().paused: cast_slot(event.physical_keycode - KEY_1)

func cast_slot(index: int) -> void:
	if not is_instance_valid(world) or get_tree().paused: return
	world.player.facing = world.player.global_position.direction_to(world.combat_aim_point(world.player.get_global_mouse_position()))
	if not world.player.skill_runtime.cast(state.hotbar[index]): notify("Yetenek öğrenilmedi, kaynak eksik veya bekleme sürüyor.")

func apply_settings() -> void:
	if is_instance_valid(hud_composer): hud_composer.apply_layout()
	settings.apply(get_window())
	if is_instance_valid(world): world.overlay.intensity = settings.values.effects
	if is_instance_valid(graphics_controller): graphics_controller.refresh()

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
	map.travel_requested.connect(func(destination):
		var result=preload("res://systems/world/waypoints.gd").travel(world,destination)
		if result.ok: resume_game(); notify(result.message)
		elif is_instance_valid(map.travel_status): map.travel_status.text=result.message)
	ui.add_child(map)
	map.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	map.offset_left = -420; map.offset_top = -280; map.offset_right = 420; map.offset_bottom = 280

func slots_menu() -> void:
	get_tree().paused = true
	clear_ui()
	var box := centered_panel(720, 650)
	label_in(box, "KARAKTERLERİM · 8 KAYIT YUVASI", 25)
	for entry in store.list_slots():
		var title := "%d · %s" % [entry.slot, entry.name]
		if entry.occupied: title += " · Sv %s · %s" % [str(entry.level), str(entry.class_id)]
		if entry.fallen: title += " · KALICI ÖLÜM"
		var button := button_in(box, title, func(): load_game(entry.slot))
		button.disabled = not entry.occupied or entry.fallen
	button_in(box, "Yeni Karakter", character_menu).disabled = store.first_empty_slot() < 0
	button_in(box, "Geri", show_menu)






func toggle_hud_editor() -> void:
	if not is_instance_valid(hud_composer): return
	var editing: bool = not hud_composer.editing
	hud_composer.set_editing(editing)
	get_tree().paused = editing
	if not editing:
		var result: Error = settings.save_settings()
		notify("HUD yerleşimi kaydedildi." if result == OK else "HUD yerleşimi diske kaydedilemedi.")

func request_quit() -> void:
	if is_instance_valid(audio_director): audio_director.stop_all()
	# Allow the audio mixer to release stopped playback before engine shutdown.
	await get_tree().create_timer(0.1, true).timeout
	get_tree().quit()
