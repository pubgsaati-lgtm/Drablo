extends Node2D

signal notice(message)
signal player_died
const Actor = preload("res://systems/combat/actor.gd")
const Scenery = preload("res://scenes/world/scenery.gd")
const Drop = preload("res://systems/loot/ground_item.gd")
var state: RefCounted
var player: CharacterBody2D
var enemies: Array = []
var drops: Array = []
var light_texture: GradientTexture2D
var terrain: Array = []
var clock := 0.0
var floating: Array = []

func _ready() -> void:
	y_sort_enabled = true
	bind_controls()
	var gradient := Gradient.new()
	gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	light_texture = GradientTexture2D.new()
	light_texture.gradient = gradient
	light_texture.fill = GradientTexture2D.FILL_RADIAL
	light_texture.fill_from = Vector2(0.5, 0.5)
	light_texture.fill_to = Vector2(1, 0.5)
	light_texture.width = 256
	light_texture.height = 256
	var ambient := CanvasModulate.new()
	ambient.color = Color(0.52, 0.58, 0.64)
	add_child(ambient)
	var rng := RandomNumberGenerator.new()
	rng.seed = 741
	for i in range(550):
		terrain.append([Vector2(rng.randf_range(-1700, 1700), rng.randf_range(-1100, 1100)), rng.randf_range(2, 9)])
	for i in range(90):
		var p := Vector2(rng.randf_range(-1500, 1500), rng.randf_range(-950, 950))
		if absf(p.y - p.x * 0.45) < 110 or p.length() < 240:
			continue
		add_scenery("tree", p)
	for p in [Vector2(-210, -150), Vector2(140, -170), Vector2(-340, 40)]:
		add_scenery("house", p)
	for x in range(4):
		for y in range(3):
			add_scenery("grave", Vector2(420 + x * 78, 100 + y * 64))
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
	for i in range(9):
		var id := "grave_guard_%02d" % i
		if state.defeated.has(id):
			continue
		var enemy = Actor.new()
		enemy.spawn_id = id
		enemy.world = self
		enemy.position = Vector2(330 + (i % 3) * 165, 130 + (i / 3) * 155)
		enemy.died.connect(on_enemy_died)
		enemy.struck.connect(show_damage)
		enemies.append(enemy)
		add_child(enemy)
	for entry in state.ground_loot:
		spawn_drop(entry.item, Vector2(entry.x, entry.y))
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
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		InputMap.action_add_event("attack", event)

func add_scenery(kind: String, at: Vector2) -> void:
	var prop = Scenery.new()
	prop.kind = kind
	prop.position = at
	add_child(prop)

func spawn_drop(id: String, at: Vector2) -> void:
	var drop = Drop.new()
	drop.item_id = id
	drop.definition = state.ITEMS[id]
	drop.position = at
	drops.append(drop)
	add_child(drop)

func on_enemy_died(enemy: Node2D) -> void:
	state.defeated.append(enemy.spawn_id)
	state.gold += 8
	state.add_xp(45)
	var index: int = state.defeated.size()
	var item := "ember_sword" if index == 9 else ("iron_sword" if index % 3 == 0 else "potion")
	spawn_drop(item, enemy.position)
	sync_loot()
	notice.emit("+45 XP  ·  +8 altın")

func sync_loot() -> void:
	state.ground_loot.clear()
	for drop in drops:
		state.ground_loot.append({"item": drop.item_id, "x": drop.position.x, "y": drop.position.y})

func interact() -> void:
	var closest: Node2D = null
	var distance := 80.0
	for drop in drops:
		var candidate: float = player.position.distance_to(drop.position)
		if candidate < distance:
			closest = drop
			distance = candidate
	if closest:
		if state.add_item(closest.item_id):
			notice.emit(closest.definition.title + " alındı")
			drops.erase(closest)
			closest.queue_free()
			sync_loot()
		else:
			notice.emit("Çanta dolu; eşya yerde kaldı.")
	elif player.position.length() < 110:
		state.hp = state.max_hp()
		state.mana = 60
		state.changed.emit()
		notice.emit("Külkapı sunağında dinlendin.")
	else:
		notice.emit("Yakında alınabilecek eşya yok.")

func _unhandled_input(event: InputEvent) -> void:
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
	for text in floating:
		text.life -= delta
		text.at.y -= delta * 25
	floating = floating.filter(func(text): return text.life > 0)
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(-1800, -1200, 3600, 2400), Color(0.11, 0.15, 0.14))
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
