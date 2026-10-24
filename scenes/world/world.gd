extends Node2D
signal dialogue_requested(id: String)
var dialogue=preload("res://systems/quests/dialogue_service.gd").new()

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
var current_exposure: Dictionary = {}
var floating_pool=preload("res://systems/world/floating_pool.gd").new()
var performance_hud:CanvasLayer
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
var living = preload("res://systems/world/living_world.gd").new()
var treasure = preload("res://systems/world/treasure_hunt.gd").new()
var camp_shelter=preload("res://systems/survival/camp_shelter.gd").new()
var portable_light = preload("res://systems/survival/portable_light.gd").new()

func _ready() -> void:
	y_sort_enabled = true
	performance_hud=preload("res://scenes/ui/performance_hud.gd").new(); performance_hud.world=self; add_child(performance_hud)
	if map_path == "res://data/maps/kulkapi.json" and state.quest_flags.has("active_region"): map_path = state.quest_flags.active_region
	loot_generator = preload("res://systems/loot/loot_generator.gd").new(state.definitions)
	if not map_definition.load_map(map_path):
		push_error("Harita doğrulanamadı: " + map_path)
		return
	state.weather.configure_region(map_definition.data)
	camp_shelter.configure(self)
	state.quest_flags.active_region = map_path
	preload("res://systems/world/waypoints.gd").mark_visited(self)
	var background = preload("res://scenes/world/terrain_layer.gd").new()
	background.theme = map_definition.data.get("theme", "village")
	add_child(background)
	if audio != null and audio.has_method("set_region"): audio.set_region(map_definition.data.get("theme","village"))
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
	var decoration = preload("res://scenes/world/map_decoration.gd").new()
	add_child(decoration)
	# Geometry and collision should never cover actors in an upper-screen room.
	decoration.z_index = -15
	decoration.configure(map_definition.data, light_texture)
	for obstacle in decoration.navigation_obstacles(map_definition.data): navigation.block_circle(obstacle.position, obstacle.radius)
	preload("res://systems/world/map_geometry.gd").block_navigation(map_definition.data,navigation)
	camp_light = PointLight2D.new()
	camp_light.texture = light_texture
	camp_light.color = Color(1, 0.4, 0.12)
	camp_light.texture_scale = 2
	add_child(camp_light)
	ambient = CanvasModulate.new()
	ambient.color = Color(0.52, 0.58, 0.64)
	add_child(ambient)
	economy.configure(state, {"cook": {"inputs": {"raw_meat": 1, "wood": 1}, "outputs": {"cooked_meat": 1}}, "bandage": {"inputs": {"cloth": 2}, "outputs": {"bandage": 1}}}, {"bread": {"buy": 5, "sell": 2}, "water": {"buy": 4, "sell": 1}, "wood": {"buy": 4, "sell": 1}, "raw_meat": {"buy": 8, "sell": 3}, "medicine": {"buy": 15, "sell": 5}, "wool_cloak": {"buy": 35, "sell": 12}, "potion": {"buy": 12, "sell": 4}, "rust_sword": {"buy": 20, "sell": 8, "repair": 1}, "iron_sword": {"buy": 60, "sell": 20, "repair": 1}, "ember_sword": {"buy": 150, "sell": 50, "repair": 2}, "cloth": {"buy": 3, "sell": 1}})
	economy.fire_available=func(): return near_fire()
	journal.configure(state, economy)
	dialogue.configure(state,economy)
	treasure.configure(state, economy)
	portable_light.configure(state)
	var rng := RandomNumberGenerator.new()
	rng.seed = 741
	for i in range(550):
		terrain.append([Vector2(rng.randf_range(-1700, 1700), rng.randf_range(-1100, 1100)), rng.randf_range(2, 9)])
	for i in range(90 if map_definition.data.id == "kulkapi" else 0):
		var p := Vector2(rng.randf_range(-1500, 1500), rng.randf_range(-950, 950))
		if absf(p.y - p.x * 0.45) < 110 or p.length() < 240:
			continue
		add_scenery("tree", p)
	for prop_data in map_definition.data.props:
		add_scenery(prop_data.kind, Vector2(prop_data.position[0], prop_data.position[1]), prop_data)
	# Real collision walls for separate shelter and crypt areas.
	for room in ([Rect2(-1450, -1000, 500, 350), Rect2(-1450, 400, 500, 500)] if map_definition.data.id == "kulkapi" else []):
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
	for spawn in preload("res://systems/world/map_geometry.gd").expanded_spawns(map_definition.data):
		var definition = map_definition.enemy_definition(spawn.definition)
		var id: String = preload("res://systems/world/respawn_system.gd").spawn_id(state,map_definition.data.id,spawn.id)
		if state.defeated.has(id):
			preload("res://systems/world/respawn_system.gd").on_death(state,map_definition.data.id,spawn.id,definition)
			if definition.corpse_kind != "none" and not state.party.used_corpses.has(id):
				var corpse = Actor.new()
				corpse.definition = definition; corpse.base_id = spawn.id
				corpse.dead = true; corpse.hp = 0; corpse.world = self; corpse.spawn_id = id
				var at: Array = state.quest_flags.get("corpses", {}).get(id, spawn.position)
				corpse.position = Vector2(at[0], at[1])
				enemies.append(corpse); add_child(corpse)
				corpse.collision_layer = 0; corpse.collision_mask = 0
			continue
		var enemy = Actor.new()
		enemy.definition = definition
		enemy.spawn_id = id; enemy.base_id = spawn.id; enemy.world = self; enemy.is_boss = definition.boss
		enemy.hp = definition.hp; enemy.max_health = definition.hp
		var at := Vector2(spawn.position[0], spawn.position[1])
		enemy.position = at if definition.boss else navigation.safe_position(at)
		enemy.died.connect(on_enemy_died); enemy.struck.connect(show_damage)
		enemies.append(enemy); add_child(enemy)
	restore_region_enemies()
	living.configure(self)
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
	if state.quest_flags.has("combat") and player.skill_runtime.has_method("restore_effects"):
		player.skill_runtime.restore_effects(state.quest_flags.combat)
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

func add_scenery(kind: String, at: Vector2, properties: Dictionary = {}) -> void:
	var prop = Scenery.new()
	prop.kind = kind
	prop.position = at
	preload("res://scenes/world/map_decoration.gd").apply_prop(prop, properties)
	add_child(prop)
	navigation.block_circle(at, (19 if kind == "tree" else (48 if kind == "house" else 15)) * float(properties.get("scale", 1)))

func spawn_drop(id: String, at: Vector2, instance: Dictionary = {}) -> bool:
	if not state.ITEMS.has(id) or not at.is_finite() or drops.size() >= 128: return false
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
	drop.position = at.clamp(Vector2(-1700,-1100),Vector2(1700,1100))
	drops.append(drop)
	add_child(drop)
	return true
func on_enemy_died(enemy: Node2D) -> void:
	if drops.size()>120 and not preload("res://systems/loot/overflow_store.gd").can_accept_batch(state,8):
		enemy.hp=1; enemy.dead=false; enemy.collision_layer=4; enemy.collision_mask=1|2|4
		enemy.animation=preload("res://systems/animation/animation_state.gd").new()
		notice.emit("Ganimet bekliyor; kasadan yer aç.")
		return
	if audio != null: audio.cue("death")
	state.defeated.append(enemy.spawn_id)
	if not enemy.base_id.is_empty(): preload("res://systems/world/respawn_system.gd").on_death(state,map_definition.data.id,enemy.base_id,enemy.definition)
	if not state.quest_flags.has("corpses"): state.quest_flags.corpses = {}
	state.quest_flags.corpses[enemy.spawn_id] = [enemy.position.x, enemy.position.y]
	preload("res://systems/party/corpse_decay.gd").register(state, enemy.spawn_id, enemy.definition.corpse_kind, enemy.is_boss)
	journal.event("kill", {"id": enemy.base_id if not enemy.base_id.is_empty() else enemy.spawn_id})
	state.party.reward_xp(25)
	var reward: Dictionary = loot_generator.roll(enemy.definition.loot_table, state.level)
	var gold_reward: int = reward.gold if reward.ok else 8
	state.gold += gold_reward
	state.add_xp(45)
	if reward.ok:
		for i in range(reward.items.size()):
			var item: Dictionary = reward.items[i]
			if not spawn_drop(item.definition_id, enemy.position + Vector2(i * 24, 0), item):
				store_overflow_loot(item)
	else:
		if not spawn_drop("potion", enemy.position): store_overflow_loot(loot_generator.roll_item("potion"))
	sync_loot()
	notice.emit("+45 XP  ·  +%d altın" % gold_reward)

func sync_loot() -> void:
	if is_instance_valid(player) and player.skill_runtime != null and player.skill_runtime.has_method("serialize_effects"):
		state.quest_flags.combat = player.skill_runtime.serialize_effects()
	state.ground_loot.clear()
	for drop in drops:
		var entry := {"item": drop.item_id, "x": drop.position.x, "y": drop.position.y}
		if not drop.instance_data.is_empty(): entry.instance = drop.instance_data.duplicate(true)
		state.ground_loot.append(entry)
	sync_region_snapshot()

func interact() -> void:
	if player.has_method("play_animation"): player.play_animation("interact",0.4)
	var discovery: Dictionary = treasure.interact(map_definition.data.id, player.position, player)
	if discovery.handled:
		notice.emit(discovery.message)
		return
	var closest: Node2D = null
	var distance := 80.0
	for drop in drops:
		if not loot_visible(drop,Input.is_key_pressed(KEY_ALT)): continue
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
	elif interact_living():
		pass
	elif interact_map():
		pass
	elif map_definition.data.id == "kulkapi" and player.position.distance_to(wildlife_position) < 75 and state.party.find_member("wolf_ash") == null:
		tame_wolf()
	elif map_definition.data.id == "kulkapi" and player.position.length() < 90:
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
	if not is_finite(amount) or absf(amount) < 0.5: return
	floating_pool.add(amount,at)
	floating=floating_pool.active

func combat_aim_point(cursor: Vector2) -> Vector2:
	# Selection tolerance includes the drawn upper body, not just foot collision.
	var best := 64.0
	var result := cursor
	for enemy in enemies:
		if not is_instance_valid(enemy) or enemy.dead or not enemy.visible: continue
		if player.global_position.distance_to(enemy.global_position) > 750: continue
		var foot: Vector2 = enemy.global_position
		var distance := minf(cursor.distance_to(foot),cursor.distance_to(foot + Vector2(0,-34)))
		if distance < best:
			best = distance
			result = foot
	return result

func _process(delta: float) -> void:
	clock += delta
	if not player.dead: process_respawns(delta)
	for drop in drops: drop.visible = loot_visible(drop,Input.is_key_pressed(KEY_ALT))
	living.tick(delta)
	camp_light.visible = state.camp.fuel > 0
	camp_light.position = Vector2(state.camp.x, state.camp.y)
	camp_light.energy = 1.0 + sin(clock * 7) * 0.1
	environment_clock += delta
	if environment_clock >= 0.25 and not player.dead:
		var elapsed := environment_clock
		environment_clock = 0
		state.weather.tick(elapsed)
		state.party.tick_needs(elapsed)
		preload("res://systems/party/corpse_decay.gd").tick(state, elapsed)
		if audio != null and audio.has_method("set_boss_combat"):
			var boss_active = false
			for enemy in enemies:
				if enemy.is_boss and not enemy.dead and enemy.position.distance_to(player.position) < enemy.definition.aggro_range: boss_active = true
			audio.set_boss_combat(boss_active)
		indoors = map_definition.data.get("theme", "") == "crypt" or (map_definition.data.id == "kulkapi" and (Rect2(-1450, -1000, 500, 350).has_point(player.position) or Rect2(-1450, 400, 500, 500).has_point(player.position)))
		overlay.sheltered = indoors
		var context: Dictionary = preload("res://systems/world/map_weather.gd").exposure(map_definition.data, player.position, state.weather, indoors)
		if camp_shelter.sheltered(player.position):
			context = preload("res://systems/world/map_weather.gd").exposure(map_definition.data,player.position,state.weather,true)
		preload("res://systems/survival/food_system.gd").tick_world(self,elapsed)
		current_exposure = context.duplicate(true)
		overlay.local_exposure = current_exposure
		portable_light.tick(elapsed, context)
		if player.handheld_light != null: player.handheld_light.energy = portable_light.energy()
		indoors = context.indoors
		overlay.sheltered = indoors
		context.fire = 1.0 if near_fire() else 0.0
		context.insulation = 0.7 if not state.bag.equipment.get("cloak", "").is_empty() else 0.1
		var effects: Dictionary = state.survival.tick(elapsed, context)
		var environmental_damage: float = effects.damage+float(context.get("hail_damage",0))*elapsed
		if environmental_damage > 0: player.take_damage(environmental_damage, Vector2.ZERO, "true")
		state.camp.fuel = maxf(0, state.camp.fuel - elapsed)
		var daylight := 0.48 + maxf(0, sin((state.weather.hour - 6) / 24 * TAU)) * 0.32
		ambient.color = Color(daylight, daylight + 0.04, daylight + 0.08)
	floating_pool.tick(delta)
	floating=floating_pool.active
	queue_redraw()

func _draw() -> void:
	if camp_shelter.world != null: camp_shelter.draw(self)
	for point in preload("res://systems/world/waypoints.gd").points(map_definition.data):
		var at := Vector2(point.position[0], point.position[1])
		draw_arc(at, 28, 0, TAU, 32, Color(0.3,0.75,0.85,0.75), 2)
	for marker in treasure.markers(map_definition.data.get("id", "")):
		if marker.opened: continue
		var at := Vector2(marker.position[0], marker.position[1])
		draw_arc(at, 18, 0, TAU, 24, Color("bf9c59"), 2)
		draw_string(ThemeDB.fallback_font, at + Vector2(-40,-22), marker.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("e8d7a1"))
	if living.world != null: living.draw_nodes()
	for room in ([Rect2(-1450, -1000, 500, 350), Rect2(-1450, 400, 500, 500)] if map_definition.data.id == "kulkapi" else []):
		draw_rect(room, Color(0.17,0.145,0.115))
		for py in range(int(room.position.y)+18,int(room.end.y)-16,32):
			draw_line(Vector2(room.position.x+18,py),Vector2(room.end.x-18,py),Color(0.28,0.23,0.18,0.8),2)
		for px in range(int(room.position.x)+20,int(room.end.x)-16,90):
			draw_line(Vector2(px,room.position.y+18),Vector2(px,room.end.y-18),Color(0.21,0.18,0.14,0.6),1)
		draw_rect(room, Color(0.46,0.33,0.19), false, 12)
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
		var title: String = portal.get("target_map", "GEÇİT").get_file().get_basename().to_upper() if portal.has("target_map") else ("GEÇİT" if not portal.id.contains("exit") else "ÇIKIŞ")
		draw_string(ThemeDB.fallback_font, point + Vector2(-35, -25), "E · " + title, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.9, 0.78, 0.5))
	for landmark in map_definition.data.landmarks:
		var point := Vector2(landmark.position[0], landmark.position[1])
		draw_circle(point, 12, Color(0.55, 0.4, 0.2))
		draw_string(ThemeDB.fallback_font, point + Vector2(-35, -25), "E · " + landmark.title, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(0.9, 0.78, 0.5))
	draw_wildlife()
	if state.camp.fuel > 0:
		var at := Vector2(state.camp.x,state.camp.y)
		var flicker := sin(clock*13)*4.0 + sin(clock*7)*2.0
		draw_set_transform(at,0,Vector2.ONE)
		draw_line(Vector2(-23,-2),Vector2(20,7),Color(0.30,0.18,0.10),8,true)
		draw_line(Vector2(22,-2),Vector2(-19,8),Color(0.39,0.22,0.12),8,true)
		draw_circle(Vector2(0,2),14,Color(0.95,0.26,0.04,0.30))
		draw_colored_polygon(PackedVector2Array([Vector2(-16,2),Vector2(-8,-23-flicker),Vector2(-2,-12),Vector2(3,-36-flicker),Vector2(15,2)]),Color(0.98,0.38,0.08,0.87))
		draw_colored_polygon(PackedVector2Array([Vector2(-7,1),Vector2(-3,-10),Vector2(1,-21-flicker*.5),Vector2(8,1)]),Color(1.0,0.82,0.24,0.95))
		for i in range(5):
			var t := fmod(clock*(17.0+i*2)+float(i)*5.7,31.0)
			var spark := Vector2(sin(float(i)*2.1+t*.12)*10,-10-t)
			draw_circle(spark,1.4,Color(1.0,0.67,0.22,1.0-t/34.0))
		draw_set_transform(Vector2.ZERO)

func near_fire() -> bool:
	return state.camp.fuel > 0 and player.position.distance_to(Vector2(state.camp.x, state.camp.y)) < 110

func build_fire() -> bool:
	if not state.remove_material("wood", 1):
		notice.emit("Ateş için kuru odun gerekli."); return false
	state.camp = {"x": player.position.x, "y": player.position.y, "fuel": minf(state.camp.fuel + 240, 960)}
	if audio != null: audio.cue("fire")
	if player.has_method("play_animation"): player.play_animation("sit",0.7)
	notice.emit("Kamp ateşi yandı; yakında ısınabilirsin.")
	return true

func rest_at_camp() -> void:
	camp_shelter.rest("sleep")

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
		if enemy.dead and enemy.definition.corpse_kind != "none" and not enemy.is_boss and preload("res://systems/party/corpse_decay.gd").usable(state, enemy.spawn_id) and player.position.distance_to(enemy.position) < 120:
			if state.party.summon(skeleton_kind_for(enemy), enemy.spawn_id, 180.0):
				state.mana -= 25; enemy.visible = false; refresh_companions()
				notice.emit("Ceset diriltildi. P: minion emirleri"); return true
	notice.emit("Uygun ceset veya boş ekip slotu yok.")
	return false

func tame_wolf() -> bool:
	return tame_animal("wolf_ash",false)

func on_lightning(at: Vector2) -> void:
	if indoors: return
	var viewport_size := get_viewport_rect().size
	var strike: Vector2 = get_canvas_transform().affine_inverse() * (at * viewport_size)
	if audio != null and audio.has_method("schedule_thunder"): audio.schedule_thunder(player.position.distance_to(strike))
	for actor in [player] + enemies + companions:
		if not actor.dead and actor.position.distance_to(strike) < 50:
			if actor is Actor: actor.take_damage(16, Vector2.ZERO, "lightning")
			else: actor.take_damage(16, Vector2.ZERO)


func interact_map() -> bool:
	for portal in map_definition.data.portals:
		if player.position.distance_to(Vector2(portal.source[0], portal.source[1])) >= portal.radius: continue
		if portal.has("target_map"):
			return transition_region(portal.target_map, Vector2(portal.target[0], portal.target[1]))
		player.position = Vector2(portal.target[0], portal.target[1])
		if portal.id == "crypt_entry":
			journal.event("explore", {"id": "crypt"})
			notice.emit("Kadim Kripta · Muhafızı yen, sandığı ara.")
		elif portal.id == "shelter_entry": notice.emit("Barınak · Yağış maruziyeti kesildi. H: uyu · B: kamp")
		return true
	for landmark in map_definition.data.landmarks:
		if player.position.distance_to(Vector2(landmark.position[0], landmark.position[1])) >= 65: continue
		if dialogue.has_speaker(landmark.id):
			dialogue_requested.emit(landmark.id); return true
		match landmark.service:
			"trade", "stash": service_requested.emit(landmark.service)
			"altar": state.hp = state.max_hp(); state.mana = state.max_mana(); state.changed.emit()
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


func region_record() -> Dictionary:
	if not state.quest_flags.get("world_regions") is Dictionary: state.quest_flags.world_regions = {}
	var id: String = map_definition.data.id
	if not state.quest_flags.world_regions.has(id):
		state.quest_flags.world_regions[id] = {"enemies":{},"loot":[],"npcs":{},"containers":{},"map_cells":{},"camp":{"x":0.0,"y":0.0,"fuel":0.0}}
	return state.quest_flags.world_regions[id]

func sync_region_snapshot() -> void:
	if map_definition.data.is_empty(): return
	var saved = region_record()
	var actors := {}
	for enemy in enemies:
		if not is_instance_valid(enemy) or enemy.dead: continue
		actors[enemy.spawn_id] = {"definition":enemy.definition.resource_path,"hp":enemy.hp,"position":[enemy.position.x,enemy.position.y],"statuses":enemy.statuses.duplicate(true),"cooldown":maxf(0,enemy.cooldown),"windup":maxf(0,enemy.windup),"attack_time":maxf(0,enemy.attack_time),"boss_timer":maxf(0,enemy.boss_timer),"boss_phase":enemy.boss_phase,"empowered":enemy.empowered,"attack_stealth_bonus":enemy.attack_stealth_bonus,"facing":[enemy.facing.x,enemy.facing.y]}
	saved.enemies = actors
	saved.loot = state.ground_loot.duplicate(true)
	saved.map_cells = state.quest_flags.get("map_cells",{}).duplicate(true)
	saved.camp = state.camp.duplicate(true)
	state.quest_flags.active_region = map_path

func restore_region_enemies() -> void:
	var saved = region_record()
	var known := {}
	for enemy in enemies: known[enemy.spawn_id] = enemy
	for id in saved.enemies:
		if state.defeated.has(id): continue
		var record: Dictionary = saved.enemies[id]
		var enemy = known.get(id)
		if enemy == null:
			var definition = map_definition.enemy_definition(record.definition)
			if definition == null: continue
			enemy = spawn_region_enemy(id,definition,Vector2(record.position[0],record.position[1]))
		if enemy == null or enemy.dead: continue
		enemy.hp = minf(record.hp,enemy.max_health)
		enemy.position = Vector2(record.position[0],record.position[1])
		enemy.statuses = record.statuses.duplicate(true)
		for field in ["cooldown","windup","attack_time","boss_timer","boss_phase"]: enemy.set(field,record[field])
		enemy.facing = Vector2(record.facing[0],record.facing[1])
		enemy.empowered = record.get("empowered",false)
		enemy.attack_stealth_bonus = float(record.get("attack_stealth_bonus",0))
		if not record.has("empowered"): enemy.windup = 0; enemy.attack_time = 0

func spawn_region_enemy(id: String,definition: Resource,at: Vector2):
	var enemy = Actor.new()
	enemy.definition = definition; enemy.spawn_id = id; enemy.world = self; enemy.is_boss = definition.boss
	enemy.hp = definition.hp; enemy.max_health = definition.hp; enemy.position = navigation.safe_position(at)
	enemy.died.connect(on_enemy_died); enemy.struck.connect(show_damage)
	enemies.append(enemy); add_child(enemy)
	return enemy

func transition_region(destination: String,at: Vector2) -> bool:
	var candidate = preload("res://systems/world/map_definition.gd").new()
	if not candidate.load_map(destination) or not candidate.valid_position([at.x,at.y]) or player.dead: return false
	sync_loot()
	# Positional effects belong to the source region; personal timed effects travel.
	if state.quest_flags.has("combat"):
		var combat: Dictionary = state.quest_flags.combat
		combat.traps = []; combat.periodic = []; combat.enemies = []
		combat.archetype.zones = []
	var records: Dictionary = state.quest_flags.world_regions
	var next: Dictionary = records.get(candidate.data.id,{})
	if state.quest_flags.has("combat"):
		for enemy_id in next.get("enemies",{}):
			state.quest_flags.combat.enemies.append({"id":enemy_id,"statuses":next.enemies[enemy_id].statuses.duplicate(true)})
	state.ground_loot = next.get("loot",[]).duplicate(true)
	state.quest_flags.map_cells = next.get("map_cells",{}).duplicate(true)
	state.camp = next.get("camp",{"x":0.0,"y":0.0,"fuel":0.0}).duplicate(true)
	state.quest_flags.active_region = destination
	state.location = at
	map_path = destination
	for child in get_children():
		remove_child(child)
		child.queue_free()
	enemies.clear(); drops.clear(); companions.clear(); terrain.clear(); floating_pool.clear(); floating=floating_pool.active
	navigation = preload("res://systems/ai/world_navigation.gd").new()
	environment_clock = 0; indoors = false
	_ready()
	journal.event("explore",{"id":map_definition.data.id})
	notice.emit(map_definition.data.title + " · E: geçit / etkileşim")
	return true

func stealth_level() -> float:
	if not is_instance_valid(player) or player.skill_runtime == null: return 0.0
	var runtime = player.skill_runtime
	if runtime.get("stealthed") == true: return float(runtime.get("stealth_power")) if runtime.get("stealth_power") != null else 1.0
	return 0.0

func interact_living() -> bool:
	var animal = nearest_animal(player.position,75)
	if not animal.is_empty():
		tame_animal(animal.id); return true
	var npc = living.nearest_npc(player.position,75)
	if not npc.is_empty():
		if Input.is_key_pressed(KEY_SHIFT):
			attempt_steal(npc.id)
		elif living.service_available(npc.id):
			if dialogue.has_speaker(npc.id): dialogue_requested.emit(npc.id)
			elif npc.service == "recruit":
				if state.party.recruit(npc.get("companion_kind","guard"),npc.id): refresh_companions(); notice.emit(npc.title + " ekibe katıldı.")
				else: notice.emit("Ekip dolu veya bu yoldaş zaten ekipte.")
			else: service_requested.emit(npc.service)
		else: notice.emit(npc.title + ": Şimdi hizmet veremem. Gündüz iş yerime gel.")
		return true
	var container = living.nearest_container(player.position,70)
	if container.is_empty(): return false
	var flags: Dictionary = region_record().containers[container.id]
	if Input.is_key_pressed(KEY_SHIFT): attempt_disarm(container.id)
	elif not flags.unlocked: attempt_lockpick(container.id)
	else: open_container(container.id)
	return true

func attempt_lockpick(id: String,power: float = 0.0,charge_stamina: bool = true) -> bool:
	var container = living.find_container(id)
	if container.is_empty() or player.position.distance_to(Vector2(container.position[0],container.position[1])) > 160: return false
	var flags: Dictionary = region_record().containers[id]
	if flags.opened or flags.unlocked: return false
	if charge_stamina:
		if state.stamina < 8: notice.emit("Kilit için 8 dayanıklılık gerekli."); return false
		if state.class_id != "rogue" and not state.remove_material("lockpick"):
			notice.emit("Kilit maymuncuğu gerekli; tüccardan al veya üret."); return false
		state.stamina -= 8
	if float(state.attributes.dexterity) + power + knowledge_lock_bonus() < container.lock_difficulty:
		notice.emit("Kilit açılamadı. Çeviklik veya kilit açma yeteneği gerekli.")
		trigger_container_trap(container)
		return false
	flags.unlocked = true
	notice.emit("Kilit açıldı. E ile sandığı ara; Shift+E tuzağı sökmeyi dener.")
	return true

func attempt_disarm(id: String,power: float = 0.0) -> bool:
	var container = living.find_container(id)
	if container.is_empty(): return false
	var flags: Dictionary = region_record().containers[id]
	if flags.opened or flags.disarmed or player.position.distance_to(Vector2(container.position[0],container.position[1])) > 160: return false
	if float(state.attributes.dexterity) + power + knowledge_lock_bonus() < container.lock_difficulty:
		notice.emit("Tuzak mekanizması çözülemedi."); trigger_container_trap(container); return false
	flags.disarmed = true
	notice.emit("Tuzak güvenle söküldü.")
	return true

func trigger_container_trap(container: Dictionary) -> void:
	var flags: Dictionary = region_record().containers[container.id]
	if flags.disarmed: return
	flags.disarmed = true
	player.take_damage(float(container.trap_damage),Vector2.ZERO,"poison")
	notice.emit("Zehirli iğne tuzağı tetiklendi!")

func open_container(id: String) -> bool:
	var container = living.find_container(id)
	if container.is_empty() or player.position.distance_to(Vector2(container.position[0],container.position[1])) > 160: return false
	var flags: Dictionary = region_record().containers[id]
	if flags.opened or not flags.unlocked: return false
	trigger_container_trap(container)
	if player.dead: return false
	if not economy.grant(container.reward): notice.emit("Çanta dolu; hazine sandıkta kaldı."); return false
	flags.opened = true
	journal.event("treasure",{"id":id})
	notice.emit("Hazine alındı.")
	return true

func attempt_steal(id: String,power: float = 0.0) -> bool:
	var npc = living.find_npc(id)
	if npc.is_empty() or player.position.distance_to(living.npc_position(id)) > 160: return false
	var flags: Dictionary = region_record().npcs[id]
	if flags.stolen or flags.alert > 0: return false
	if float(state.attributes.dexterity) + stealth_level() * 10 + power < npc.awareness:
		flags.alert = 45.0
		for enemy in enemies:
			if not enemy.dead and enemy.position.distance_to(player.position) < 600: enemy.facing = enemy.position.direction_to(player.position)
		notice.emit(npc.title + ": Hırsız! Bir süre hizmet vermiyorum.")
		return false
	flags.stolen = true
	state.gold += int(npc.stock_gold)
	state.changed.emit()
	notice.emit("Kese çalındı: %d altın." % npc.stock_gold)
	return true

func can_class_action(action: String,effect: Dictionary,actor) -> bool:
	if actor != player or player.dead: return false
	var radius = clampf(float(effect.get("radius",120)),1,160)
	var power = maxf(0,float(effect.get("power",0)))
	if action == "weather": return effect.get("weather","clear") in state.weather.valid_states()
	if action == "steal":
		var npc = living.nearest_npc(actor.position,radius)
		return not npc.is_empty() and not region_record().npcs[npc.id].stolen and region_record().npcs[npc.id].alert <= 0 and float(state.attributes.dexterity) + stealth_level()*10 + power >= npc.awareness
	if action in ["unlock","disarm","reveal"]:
		var key = {"unlock":"unlocked","disarm":"disarmed","reveal":"revealed"}[action]
		var container = living.nearest_container(actor.position,radius,key)
		return not container.is_empty() and (action == "reveal" or float(state.attributes.dexterity)+power+knowledge_lock_bonus() >= container.lock_difficulty)
	return false

func perform_class_action(action: String,effect: Dictionary,actor) -> bool:
	if not can_class_action(action,effect,actor): return false
	var radius = clampf(float(effect.get("radius",120)),1,160)
	var power = maxf(0,float(effect.get("power",0)))
	match action:
		"weather": return state.weather.set_weather(effect.get("weather","clear"),float(effect.get("duration",120)))
		"steal": return attempt_steal(living.nearest_npc(actor.position,radius).id,power)
		"unlock": return attempt_lockpick(living.nearest_container(actor.position,radius,"unlocked").id,power,false)
		"disarm": return attempt_disarm(living.nearest_container(actor.position,radius,"disarmed").id,power)
		"reveal":
			var container = living.nearest_container(actor.position,radius,"revealed")
			region_record().containers[container.id].revealed = true
			notice.emit("Gizli sandık ortaya çıktı."); return true
	return false

func enemy_special(actor) -> bool:
	if actor == null or actor.dead or actor.enemy_profile().behavior != "summoner": return false
	var prefix: String = actor.spawn_id + "_summon_"
	var count := 0
	for enemy in enemies:
		if not enemy.dead and enemy.spawn_id.begins_with(prefix): count += 1
	if count >= 3: return false
	var serial := 0
	var ids: Array = state.defeated.duplicate()
	for enemy in enemies: ids.append(enemy.spawn_id)
	while ids.has(prefix+str(serial)): serial += 1
	if serial >= 12: return false
	var definition = map_definition.enemy_definition("res://data/enemies/mire_husk.tres" if actor.definition.attack_element == "poison" else "res://data/enemies/grave_guard.tres")
	spawn_region_enemy(prefix+str(serial),definition,actor.position+Vector2(65,40).rotated(serial*1.8))
	notice.emit(actor.definition.title + " yardım çağırdı!")
	return true

func knowledge_lock_bonus() -> float:
	return 6.0 if state.quest_flags.get("knowledge",{}).get("ancient_seals",false) else 0.0

func skeleton_kind_for(enemy) -> String:
	var original: String = {"mage":"skeleton_mage","beast":"skeleton_beast"}.get(enemy.definition.corpse_kind,"skeleton")
	return preload("res://systems/party/corpse_decay.gd").summon_kind(state, enemy.spawn_id, original)

func nearest_animal(at: Vector2,radius: float) -> Dictionary:
	var result := {}
	for animal in map_definition.data.get("animals",[]):
		if state.party.find_member(animal.id) != null: continue
		var distance = at.distance_to(Vector2(animal.position[0],animal.position[1]))
		if distance < radius: result = animal; radius = distance
	return result

func tame_animal(id: String,check_distance: bool = true) -> bool:
	var animal := {}
	for entry in map_definition.data.get("animals",[]):
		if entry.id == id: animal = entry; break
	if animal.is_empty() or state.party.find_member(id) != null: return false
	if check_distance and player.position.distance_to(Vector2(animal.position[0],animal.position[1])) > 80: return false
	if state.class_id not in ["hunter","druid"]: notice.emit("Hayvanı sakinleştirmek için Avcı veya Druid olmalısın."); return false
	if state.party.members.size() >= 3: notice.emit("Ekip dolu."); return false
	var definition: Dictionary = state.party.animals[animal.species]
	if state.level < definition.required_level: notice.emit("Bu hayvan için seviye %d gerekli." % definition.required_level); return false
	var food := ""
	for diet_item in definition.diet:
		if state.remove_material(diet_item): food = diet_item; break
	if food.is_empty(): notice.emit("Yem gerekli: " + ", ".join(definition.diet)); return false
	if not state.quest_flags.get("animal_trust") is Dictionary: state.quest_flags.animal_trust = {}
	var trust = minf(100,float(state.quest_flags.animal_trust.get(id,state.quest_flags.get("wolf_trust",0) if id == "wolf_ash" else 0))+definition.trust_gain)
	state.quest_flags.animal_trust[id] = trust
	if id == "wolf_ash": wildlife_trust = trust; state.quest_flags.wolf_trust = trust
	if trust >= 100:
		if state.party.recruit(animal.species,id): refresh_companions(); notice.emit(definition.title + " ekibe katıldı.")
	else: notice.emit("%s güveni: %.0f / 100" % [definition.title,trust])
	return true

func feed_companion(id: String) -> bool:
	var member = state.party.find_member(id)
	if member == null or member.hp <= 0 or member.hunger >= 100: return false
	for food in state.party.diet(member.kind):
		if state.remove_material(food):
			return state.party.feed_member(id,food)
	return false

func train_companion(id: String) -> bool:
	if state.stamina < 10: return false
	if not state.party.train_member(id): return false
	state.stamina -= 10
	state.changed.emit()
	return true

func intercept_damage(amount: float) -> float:
	if not is_finite(amount) or amount <= 0 or state.party.order in ["passive","retreat","wait"]: return amount
	for ally in companions:
		if ally.dead or ally.position.distance_to(player.position) > 100 or ally.member.loyalty < 20: continue
		var profile: Dictionary = state.party.combat_profile(ally.member)
		if profile.intercept <= 0: continue
		var absorbed = minf(ally.member.hp,amount*profile.intercept)
		ally.take_damage(absorbed,Vector2.ZERO)
		return amount-absorbed
	return amount

func draw_wildlife() -> void:
	for animal in map_definition.data.get("animals",[]):
		if state.party.find_member(animal.id) != null: continue
		var at = Vector2(animal.position[0],animal.position[1])
		var definition: Dictionary = state.party.animals[animal.species]
		var color = {"wolf":Color("858e91"),"bear":Color("876544"),"boar":Color("5c514c"),"raven":Color("59617b")}[animal.species]
		if animal.species == "raven":
			draw_line(at+Vector2(-18,-18),at+Vector2(0,-28),color,5);draw_line(at+Vector2(0,-28),at+Vector2(18,-18),color,5)
		else:
			draw_line(at+Vector2(-16,-10),at+Vector2(12,-10),color,24 if animal.species == "bear" else 14)
			draw_circle(at+Vector2(17,-17),9,color)
		var trust = state.quest_flags.get("animal_trust",{}).get(animal.id,state.quest_flags.get("wolf_trust",0) if animal.id == "wolf_ash" else 0)
		draw_string(ThemeDB.fallback_font,at+Vector2(-45,-42),"E · %s · Güven %.0f" % [definition.title,trust],HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("abc8a3"))


func surface_at(at: Vector2) -> String:
	if indoors: return "stone"
	if current_exposure.get("state", state.weather.state) in ["snow","blizzard"]: return "snow"
	var theme = map_definition.data.get("theme","village")
	if theme in ["ruins","crypt"]: return "stone"
	if theme == "swamp" or current_exposure.get("state", state.weather.state) in ["rain","storm"]: return "mud"
	for prop in map_definition.data.props:
		if prop.kind == "house" and at.distance_to(Vector2(prop.position[0],prop.position[1])) < 90: return "wood"
	return "grass"
func play_footstep(at: Vector2) -> void:
	if audio != null and audio.has_method("footstep"): audio.footstep(surface_at(at))

func loot_visible(drop: Node, reveal: bool = false) -> bool:
	if reveal: return true
	var options: Dictionary = state.quest_flags.get("loot_filter",{})
	var rarity = int(drop.instance_data.get("rarity",drop.definition.rarity))
	if rarity < int(options.get("minimum",0)): return false
	if not options.get("own_class",false) or drop.definition.kind != "weapon": return true
	var class_data = preload("res://systems/character/class_registry.gd").get_definition(state.class_id)
	if class_data.is_empty(): return true
	var weapon: String = class_data.weapon
	if weapon == "bone_staff": return drop.item_id.contains("staff")
	if class_data.attack_type == "ranged": return drop.item_id.contains("bow")
	return not drop.item_id.contains("staff") and not drop.item_id.contains("bow")

func store_overflow_loot(item: Dictionary) -> bool:
	var candidate: Dictionary = state.normalized_instance(item)
	if candidate.is_empty(): return false
	var room: Vector2i = state.stash._space(candidate)
	if room.x >= 0:
		candidate.x = room.x; candidate.y = room.y
		state.stash.items[candidate.id] = candidate
		notice.emit("Yerde yer kalmadı; ganimet kasaya gönderildi.")
		state.changed.emit()
		return true
	var overflow=preload("res://systems/loot/overflow_store.gd").new()
	overflow.configure(state)
	if overflow.retain(candidate):
		notice.emit("Ganimet güvenle bekletiliyor; kasadan teslim al.")
		return true
	notice.emit("Ganimet deposu dolu; eşya dönüştürülmedi. Yer açmalısın.")
	return false

func process_respawns(delta: float) -> void:
	for event in preload("res://systems/world/respawn_system.gd").tick(self,delta):
		for previous in enemies.duplicate():
			if previous.spawn_id==event.previous_id and previous.dead:
				enemies.erase(previous); remove_child(previous); previous.queue_free()
		var enemy=spawn_region_enemy(event.spawn_id,event.definition,event.position)
		enemy.base_id=event.base_id
