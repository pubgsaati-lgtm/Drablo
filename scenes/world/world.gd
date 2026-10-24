extends Node2D

signal notice(message)
signal player_died
signal service_requested(kind)
const Actor = preload("res://systems/combat/actor.gd")
const Scenery = preload("res://scenes/world/scenery.gd")
const Drop = preload("res://systems/loot/ground_item.gd")
const Companion = preload("res://systems/party/companion.gd")
var map_path: String = "res://data/maps/kulkapi.json"
var map_definition = preload("res://systems/world/map_definition.gd").new()
var navigation = preload("res://systems/ai/world_navigation.gd").new()
var companions: Array = []
var ambient: CanvasModulate
var overlay: Control
var environment_clock := 0.0
var indoors := false
var wildlife_trust := 0.0
var wildlife_position := Vector2(-330, 250)
var economy = preload("res://systems/crafting/economy.gd").new()
var journal = preload("res://systems/quests/quest_journal.gd").new()
var audio: Node
var camp_light: PointLight2D
var state: RefCounted
var player: CharacterBody2D
var enemies: Array = []
var drops: Array = []
var light_texture: GradientTexture2D
var terrain: Array = []
var clock := 0.0
var floating: Array = []
var loot_generator: RefCounted

func _ready() -> void:
	y_sort_enabled = true
	loot_generator = preload("res://systems/loot/loot_generator.gd").new(state.definitions)
	if not map_definition.load_map(map_path):
		push_error("Harita doğrulanamadı: " + map_path)
		return
	bind_controls()
	wildlife_trust = float(state.quest_flags.get("wolf_trust", 0.0))
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	light_texture = GradientTexture2D.new()
	light_texture.gradient = gradient
	light_texture.fill = GradientTexture2D.FILL_RADIAL
	light_texture.fill_from = Vector2(0.5, 0.5)
	light_texture.fill_to = Vector2(1, 0.5)
	light_texture.width = 256
	light_texture.height = 256
	camp_light = PointLight2D.new()
	camp_light.texture = light_texture
	camp_light.color = Color(1, 0.4, 0.12)
	camp_light.texture_scale = 2
	add_child(camp_light)
	ambient = CanvasModulate.new()
	ambient.color = Color(0.52, 0.58, 0.64)
	add_child(ambient)
	economy.configure(state, {"cook": {"inputs": {"raw_meat": 1, "wood": 1}, "outputs": {"cooked_meat": 1}}, "bandage": {"inputs": {"cloth": 2}, "outputs": {"bandage": 1}}}, {"bread": {"buy": 5, "sell": 2}, "water": {"buy": 4, "sell": 1}, "wood": {"buy": 4, "sell": 1}, "raw_meat": {"buy": 8, "sell": 3}, "medicine": {"buy": 15, "sell": 5}, "wool_cloak": {"buy": 35, "sell": 12}, "potion": {"buy": 12, "sell": 4}, "rust_sword": {"buy": 20, "sell": 8, "repair": 1}, "iron_sword": {"buy": 60, "sell": 20, "repair": 1}, "ember_sword": {"buy": 150, "sell": 50, "repair": 2}, "cloth": {"buy": 3, "sell": 1}})
	journal.configure(state, economy)
	var rng := RandomNumberGenerator.new()
	rng.seed = 741
	for i in range(550):
		terrain.append([Vector2(rng.randf_range(-1700, 1700), rng.randf_range(-1100, 1100)), rng.randf_range(2, 9)])
	for i in range(90):
		var p := Vector2(rng.randf_range(-1500, 1500), rng.randf_range(-950, 950))
		if absf(p.y - p.x * 0.45) < 110 or p.length() < 240:
			continue
		add_scenery("tree", p)
	for prop_data in map_definition.data.props:
		add_scenery(prop_data.kind, Vector2(prop_data.position[0], prop_data.position[1]))
	# Real collision walls for separate shelter and crypt areas.
	for room in [Rect2(-1450, -1000, 500, 350), Rect2(-1450, 400, 500, 500)]:
		for edge in [Rect2(room.position, Vector2(room.size.x, 18)), Rect2(room.position + Vector2(0, room.size.y), Vector2(room.size.x, 18)), Rect2(room.position, Vector2(18, room.size.y)), Rect2(room.position + Vector2(room.size.x, 0), Vector2(18, room.size.y))]:
			var wall := StaticBody2D.new()
			var collision := CollisionShape2D.new()
			var shape := RectangleShape2D.new()
			shape.size = edge.size
			collision.shape = shape
			wall.position = edge.get_center()
			wall.add_child(collision)
			add_child(wall)
	for p in [Vector2(-90, -50), Vector2(130, 80), Vector2(420, 60), Vector2(760, 300)]:
		var torch := PointLight2D.new()
		torch.texture = light_texture
		torch.color = Color(1, 0.52, 0.18)
		torch.energy = 1.4
		torch.texture_scale = 1.5
		torch.position = p
		add_child(torch)
	player = Actor.new()
	player.is_player = true
	player.state = state
	player.world = self
	player.position = state.location
	player.hp = state.hp
	player.died.connect(func(_actor): player_died.emit())
	player.struck.connect(show_damage)
	add_child(player)
	for spawn in map_definition.data.spawns:
		var definition = map_definition.enemy_definition(spawn.definition)
		var id: String = spawn.id
		if state.defeated.has(id):
			if definition.corpse_kind != "none" and not state.party.used_corpses.has(id):
				var corpse = Actor.new()
				corpse.definition = definition
				corpse.dead = true; corpse.hp = 0; corpse.world = self; corpse.spawn_id = id
				var at: Array = state.quest_flags.get("corpses", {}).get(id, spawn.position)
				corpse.position = Vector2(at[0], at[1])
				enemies.append(corpse); add_child(corpse)
				corpse.collision_layer = 0; corpse.collision_mask = 0
			continue
		var enemy = Actor.new()
		enemy.definition = definition
		enemy.spawn_id = id; enemy.world = self; enemy.is_boss = definition.boss
		enemy.hp = definition.hp; enemy.max_health = definition.hp
		var at := Vector2(spawn.position[0], spawn.position[1])
		enemy.position = at if definition.boss else navigation.safe_position(at)
		enemy.died.connect(on_enemy_died); enemy.struck.connect(show_damage)
		enemies.append(enemy); add_child(enemy)
	refresh_companions()
	for entry in state.ground_loot:
		spawn_drop(entry.item, Vector2(entry.x, entry.y), entry.get("instance", {}))
	var effects_layer := CanvasLayer.new()
	effects_layer.layer = 1
	add_child(effects_layer)
	overlay = load("res://scenes/world/weather_overlay.gd").new()
	overlay.model = state.weather
	overlay.lightning.connect(on_lightning)
	effects_layer.add_child(overlay)
	queue_redraw()

func bind_controls() -> void:
	var keys := {"move_left": KEY_A, "move_right": KEY_D, "move_up": KEY_W, "move_down": KEY_S, "power": KEY_1, "interact": KEY_E}
	for action in keys:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
			var event := InputEventKey.new()
			event.physical_keycode = keys[action]
			InputMap.action_add_event(action, event)
	if not InputMap.has_action("attack"):
		InputMap.add_action("attack")
	var mouse := InputEventMouseButton.new()
	mouse.button_index = MOUSE_BUTTON_LEFT
	if not InputMap.action_has_event("attack", mouse): InputMap.action_add_event("attack", mouse)

func add_scenery(kind: String, at: Vector2) -> void:
	var prop = Scenery.new()
	prop.kind = kind
	prop.position = at
	add_child(prop)
	navigation.block_circle(at, 19 if kind == "tree" else (48 if kind == "house" else 15))

func spawn_drop(id: String, at: Vector2, instance: Dictionary = {}) -> bool:
	if not state.ITEMS.has(id): return false
	var normalized: Dictionary = {}
	if not instance.is_empty():
		normalized = state.normalized_instance(instance)
		if normalized.is_empty() or normalized.definition_id != id: return false
		for existing in drops:
			if existing.instance_data.get("id", "") == normalized.id: return false
	var drop = Drop.new()
	drop.item_id = id
	drop.instance_data = normalized
	drop.definition = state.ITEMS[id]
	drop.position = at
	drops.append(drop)
	add_child(drop)
	return true
func on_enemy_died(enemy: Node2D) -> void:
	if audio != null: audio.cue("death")
	state.defeated.append(enemy.spawn_id)
	if not state.quest_flags.has("corpses"): state.quest_flags.corpses = {}
	state.quest_flags.corpses[enemy.spawn_id] = [enemy.position.x, enemy.position.y]
	journal.event("kill", {"id": enemy.spawn_id})
	state.party.reward_xp(25)
	var reward: Dictionary = loot_generator.roll(enemy.definition.loot_table, state.level)
	var gold_reward: int = reward.gold if reward.ok else 8
	state.gold += gold_reward
	state.add_xp(45)
	if reward.ok:
		for i in range(reward.items.size()):
			var item: Dictionary = reward.items[i]
			spawn_drop(item.definition_id, enemy.position + Vector2(i * 24, 0), item)
	else:
		spawn_drop("potion", enemy.position)
	sync_loot()
	notice.emit("+45 XP  ·  +%d altın" % gold_reward)

func sync_loot() -> void:
	state.ground_loot.clear()
	for drop in drops:
		var entry := {"item": drop.item_id, "x": drop.position.x, "y": drop.position.y}
		if not drop.instance_data.is_empty(): entry.instance = drop.instance_data.duplicate(true)
		state.ground_loot.append(entry)

func interact() -> void:
	var closest: Node2D = null
	var distance := 80.0
	for drop in drops:
		var candidate: float = player.position.distance_to(drop.position)
		if candidate < distance:
			closest = drop
			distance = candidate
	if closest:
		if (state.add_instance(closest.instance_data) if not closest.instance_data.is_empty() else state.add_item(closest.item_id)):
			notice.emit(closest.definition.title + " alındı")
			drops.erase(closest)
			closest.queue_free()
			sync_loot()
		else:
			notice.emit("Çanta dolu; eşya yerde kaldı.")
	elif interact_map():
		pass
	elif player.position.distance_to(wildlife_position) < 75 and state.party.find_member("wolf_ash") == null:
		tame_wolf()
	elif player.position.length() < 90:
		state.hp = state.max_hp()
		state.mana = state.max_mana()
		state.changed.emit()
		notice.emit("Külkapı sunağında dinlendin.")
	else:
		notice.emit("Yakında alınabilecek eşya yok.")
	state.location = player.position

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_R: raise_dead()
			KEY_H: rest_at_camp()
	if event.is_action_pressed("interact"):
		interact()
	if event is InputEventMouseButton and event.pressed:
		var camera := player.get_node("Camera2D") as Camera2D
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			camera.zoom = (camera.zoom * 1.1).clamp(Vector2(0.7, 0.7), Vector2(1.8, 1.8))
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			camera.zoom = (camera.zoom / 1.1).clamp(Vector2(0.7, 0.7), Vector2(1.8, 1.8))
	if event is InputEventKey and event.pressed and event.physical_keycode == KEY_O:
		for enemy in enemies:
			enemy.show_health = not enemy.show_health

func show_damage(amount: float, at: Vector2) -> void:
	floating.append({"amount": str(int(amount)), "at": at + Vector2(-8, -55), "life": 0.9})

func _process(delta: float) -> void:
	clock += delta
	camp_light.visible = state.camp.fuel > 0
	camp_light.position = Vector2(state.camp.x, state.camp.y)
	camp_light.energy = 1.0 + sin(clock * 7) * 0.1
	environment_clock += delta
	if environment_clock >= 0.25 and not player.dead:
		var elapsed := environment_clock
		environment_clock = 0
		state.weather.tick(elapsed)
		indoors = Rect2(-1450, -1000, 500, 350).has_point(player.position) or Rect2(-1450, 400, 500, 500).has_point(player.position)
		overlay.sheltered = indoors
		var context: Dictionary = state.weather.exposure(indoors)
		context.fire = 1.0 if near_fire() else 0.0
		context.insulation = 0.7 if not state.bag.equipment.get("cloak", "").is_empty() else 0.1
		var effects: Dictionary = state.survival.tick(elapsed, context)
		if effects.damage > 0: player.take_damage(effects.damage, Vector2.ZERO, "true")
		state.camp.fuel = maxf(0, state.camp.fuel - elapsed)
		var daylight := 0.48 + maxf(0, sin((state.weather.hour - 6) / 24 * TAU)) * 0.32
		ambient.color = Color(daylight, daylight + 0.04, daylight + 0.08)
	for text in floating:
		text.life -= delta
		text.at.y -= delta * 25
	floating = floating.filter(func(text): return text.life > 0)
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(-1800, -1200, 3600, 2400), Color(0.11, 0.15, 0.14))
	for room in [Rect2(-1450, -1000, 500, 350), Rect2(-1450, 400, 500, 500)]:
		draw_rect(room, Color(0.2, 0.2, 0.19))
		draw_rect(room, Color(0.4, 0.38, 0.32), false, 18)
	for tile in terrain:
		draw_line(tile[0], tile[0] + Vector2(tile[1], -tile[1] * 0.4), Color(0.16, 0.2, 0.18), 2)
	for i in range(-27, 28):
		for j in range(-2, 3):
			var p := Vector2(i * 57 + j * 31, i * 25 - j * 16)
			draw_colored_polygon(PackedVector2Array([p, p + Vector2(28, -14), p + Vector2(56, 0), p + Vector2(28, 14)]), Color(0.22 + (i % 3) * 0.008, 0.23, 0.22))
	draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.5))
	draw_circle(Vector2.ZERO, 65, Color(0.26, 0.25, 0.23))
	draw_arc(Vector2.ZERO, 58, 0, TAU, 64, Color(0.62, 0.45, 0.25), 2)
	draw_set_transform(Vector2.ZERO)
	for p in [Vector2(-90, -50), Vector2(130, 80), Vector2(420, 60), Vector2(760, 300)]:
		draw_line(p, p + Vector2(0, -31), Color(0.3, 0.23, 0.17), 5)
		draw_circle(p + Vector2(sin(clock * 7), -34), 5 + sin(clock * 9), Color(1, 0.62, 0.19))
	for text in floating:
		draw_string(ThemeDB.fallback_font, text.at, text.amount, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(1, 0.84, 0.55, text.life))
	for portal in map_definition.data.portals:
		var point := Vector2(portal.source[0], portal.source[1])
		draw_circle(point, 12, Color(0.55, 0.4, 0.2))
		var title: String = "GEÇİT" if not portal.id.contains("exit") else "ÇIKIŞ"
		draw_string(ThemeDB.fallback_font, point + Vector2(-35, -25), "E · " + title, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.9, 0.78, 0.5))
	for landmark in map_definition.data.landmarks:
		var point := Vector2(landmark.position[0], landmark.position[1])
		draw_circle(point, 12, Color(0.55, 0.4, 0.2))
		draw_string(ThemeDB.fallback_font, point + Vector2(-35, -25), "E · " + landmark.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.9, 0.78, 0.5))
	if state.party.find_member("wolf_ash") == null:
		draw_line(wildlife_position + Vector2(-16, -10), wildlife_position + Vector2(12, -10), Color(0.4, 0.46, 0.48), 14)
		draw_circle(wildlife_position + Vector2(17, -17), 9, Color(0.45, 0.5, 0.5))
		draw_string(ThemeDB.fallback_font, wildlife_position + Vector2(-35, -40), "Külkurdu · Güven %d" % wildlife_trust, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.7, 0.85, 0.7))
	if state.camp.fuel > 0:
		var at := Vector2(state.camp.x, state.camp.y)
		draw_arc(at, 22, 0, TAU, 16, Color(0.4, 0.35, 0.3), 5)
		draw_circle(at + Vector2(sin(clock * 6) * 2, -6), 12, Color(1, 0.4, 0.08))

func near_fire() -> bool:
	return state.camp.fuel > 0 and player.position.distance_to(Vector2(state.camp.x, state.camp.y)) < 110

func build_fire() -> bool:
	if not state.remove_material("wood", 1):
		notice.emit("Ateş için kuru odun gerekli."); return false
	state.camp = {"x": player.position.x, "y": player.position.y, "fuel": minf(state.camp.fuel + 240, 960)}
	if audio != null: audio.cue("fire")
	notice.emit("Kamp ateşi yandı; yakında ısınabilirsin.")
	return true

func rest_at_camp() -> void:
	if not indoors and not near_fire(): notice.emit("Uyumak için barınak veya ateş gerekli."); return
	for enemy in enemies:
		if not enemy.dead and enemy.position.distance_to(player.position) < 230:
			notice.emit("Yakında düşman var; uyuyamazsın."); return
	var context: Dictionary = state.weather.exposure(indoors)
	context.fire = 1.0 if near_fire() else 0.0
	var result: Dictionary = state.survival.rest(120, context)
	state.camp.fuel = maxf(0, state.camp.fuel - 120)
	state.weather.tick(120)
	if result.damage > 0: player.take_damage(result.damage, Vector2.ZERO, "true")
	if not player.dead: state.hp = minf(state.max_hp(), state.hp + 20)
	notice.emit("İki saat dinlendin; ihtiyaçlarını kontrol et.")

func refresh_companions() -> void:
	for ally in companions: ally.queue_free()
	companions.clear()
	for i in range(state.party.members.size()):
		var ally = Companion.new()
		ally.world = self; ally.member = state.party.members[i]; ally.slot = i
		ally.position = navigation.safe_position(player.position + Vector2(-45 - i * 25, 45))
		companions.append(ally); add_child(ally)

func raise_dead() -> bool:
	if state.class_id != "necromancer": notice.emit("Ölü diriltme Necromancer'a özgüdür."); return false
	if state.mana < 25: notice.emit("25 mana gerekli."); return false
	for enemy in enemies:
		if enemy.dead and enemy.definition.corpse_kind != "none" and not enemy.is_boss and player.position.distance_to(enemy.position) < 120:
			if state.party.recruit("skeleton", enemy.spawn_id):
				state.mana -= 25; enemy.visible = false; refresh_companions()
				notice.emit("Ceset diriltildi. P: minion emirleri"); return true
	notice.emit("Uygun ceset veya boş ekip slotu yok.")
	return false

func tame_wolf() -> bool:
	if state.party.find_member("wolf_ash") != null: return false
	if state.class_id != "hunter": notice.emit("Külkurdu yalnızca Avcı'ya güvenir."); return false
	if state.party.members.size() >= 3: notice.emit("Ekip dolu."); return false
	if not state.remove_material("raw_meat"): notice.emit("Evcilleştirmek için çiğ et gerekli."); return false
	wildlife_trust += 35
	state.quest_flags.wolf_trust = wildlife_trust
	if wildlife_trust >= 100:
		state.party.recruit("wolf", "wolf_ash"); refresh_companions(); notice.emit("Külkurdu evcilleştirildi.")
	else: notice.emit("Külkurdu yemi aldı. Güven: %d" % wildlife_trust)
	return true

func on_lightning(at: Vector2) -> void:
	if indoors: return
	var viewport_size := get_viewport_rect().size
	var strike: Vector2 = get_canvas_transform().affine_inverse() * (at * viewport_size)
	for actor in [player] + enemies + companions:
		if not actor.dead and actor.position.distance_to(strike) < 50:
			if actor is Actor: actor.take_damage(16, Vector2.ZERO, "lightning")
			else: actor.take_damage(16, Vector2.ZERO)


func interact_map() -> bool:
	for portal in map_definition.data.portals:
		if player.position.distance_to(Vector2(portal.source[0], portal.source[1])) >= portal.radius: continue
		player.position = Vector2(portal.target[0], portal.target[1])
		if portal.id == "crypt_entry":
			journal.event("explore", {"id": "crypt"})
			notice.emit("Kadim Kripta · Muhafızı yen, sandığı ara.")
		elif portal.id == "shelter_entry": notice.emit("Barınak · Yağış maruziyeti kesildi. H: uyu · B: kamp")
		return true
	for landmark in map_definition.data.landmarks:
		if player.position.distance_to(Vector2(landmark.position[0], landmark.position[1])) >= 65: continue
		match landmark.service:
			"trade", "stash": service_requested.emit(landmark.service)
			"recruit":
				if state.party.recruit("guard", "guard_mara"):
					refresh_companions(); notice.emit("Mara ekibe katıldı. P: ekip emirleri")
				else: notice.emit("Mara zaten ekipte veya ekip dolu.")
			"treasure":
				if state.defeated.has("crypt_warden"):
					journal.obtain_clue("crypt_cache"); journal.unlock_treasure("crypt_cache")
					notice.emit("Kripta hazinesi alındı." if journal.open_treasure("crypt_cache") else "Hazine alınmış veya çanta dolu.")
				else: notice.emit("Sandığı kripta muhafızı koruyor.")
			_: notice.emit(landmark.title)
		return true
	return false
