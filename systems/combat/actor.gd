extends CharacterBody2D

signal died(actor)
signal struck(amount, at_position)
var state: RefCounted
var world: Node2D
var is_player := false
var spawn_id := ""
var hp := 65.0
var max_health := 65.0
var facing := Vector2.DOWN
var cooldown := 0.0
var windup := 0.0
var attack_time := 0.0
var empowered := false
var dead := false
var hurt_flash := 0.0
var walk_phase := 0.0
var knockback := Vector2.ZERO
var show_health := true

func _ready() -> void:
	collision_layer = 2 if is_player else 4
	collision_mask = 1 | (4 if is_player else 2 | 4)
	var collider := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 12
	collider.shape = shape
	add_child(collider)
	if is_player:
		var camera := Camera2D.new()
		camera.position_smoothing_enabled = true
		camera.position_smoothing_speed = 7.0
		camera.zoom = Vector2(1.15, 1.15)
		add_child(camera)
		var light := PointLight2D.new()
		light.texture = world.light_texture
		light.color = Color(0.7, 0.78, 1.0)
		light.energy = 0.65
		light.texture_scale = 1.8
		add_child(light)

func _physics_process(delta: float) -> void:
	if dead:
		return
	cooldown = maxf(0, cooldown - delta)
	attack_time = maxf(0, attack_time - delta)
	hurt_flash = maxf(0, hurt_flash - delta)
	if windup > 0:
		windup -= delta
		if windup <= 0:
			impact()
	var movement := Vector2.ZERO
	if is_player:
		movement = Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if movement.length() > 0:
			facing = movement.normalized()
		if Input.is_action_pressed("attack") and get_viewport().gui_get_hovered_control() == null:
			facing = (get_global_mouse_position() - global_position).normalized()
			attack(false)
		if Input.is_action_just_pressed("power"):
			facing = (get_global_mouse_position() - global_position).normalized()
			attack(true)
		state.mana = minf(60, state.mana + delta * 3)
	else:
		var target = world.player
		if is_instance_valid(target) and not target.dead:
			var offset: Vector2 = target.position - position
			if offset.length() < 400:
				facing = offset.normalized()
				if offset.length() > 38:
					movement = facing
				else:
					attack(false)
			# Local separation prevents crowds from occupying the same point.
			for other in world.enemies:
				if other != self and not other.dead:
					var away: Vector2 = position - other.position
					if away.length() > 0.1 and away.length() < 30:
						movement += away.normalized() * (30 - away.length()) / 30.0
	var speed := 190.0 if is_player else 80.0
	velocity = movement.limit_length() * speed * (0.25 if attack_time > 0 else 1.0) + knockback
	knockback = knockback.move_toward(Vector2.ZERO, 700 * delta)
	move_and_slide()
	position = position.clamp(Vector2(-1700, -1100), Vector2(1700, 1100))
	walk_phase += velocity.length() * delta * 0.07
	if is_player:
		state.location = position
	queue_redraw()

func attack(power: bool) -> void:
	if dead or cooldown > 0:
		return
	if is_player and power:
		if state.mana < 18:
			return
		state.mana -= 18
	empowered = power
	cooldown = 0.85 if power else (0.48 if is_player else 1.25)
	windup = 0.15 if is_player else 0.38
	attack_time = 0.38 if is_player else 0.6
	queue_redraw()

func impact() -> void:
	if dead:
		return
	var targets: Array = world.enemies if is_player else [world.player]
	for target in targets:
		if target.dead:
			continue
		var offset: Vector2 = target.position - position
		var reach := 108.0 if empowered else (72.0 if is_player else 55.0)
		if offset.length() <= reach and (empowered or facing.dot(offset.normalized()) > 0.25):
			var amount: float = state.damage() * (1.8 if empowered else 1.0) if is_player else 9.0
			target.take_damage(amount, offset.normalized())

func take_damage(amount: float, direction: Vector2) -> void:
	if dead:
		return
	hurt_flash = 0.15
	knockback = direction * 110
	if is_player:
		state.hp = maxf(0, state.hp - amount)
		hp = state.hp
		state.changed.emit()
	else:
		hp = maxf(0, hp - amount)
	struck.emit(amount, global_position)
	if hp <= 0:
		dead = true
		collision_layer = 0
		collision_mask = 0
		died.emit(self)
	queue_redraw()

func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.48))
	draw_circle(Vector2(0, 2), 19, Color(0, 0, 0, 0.4))
	draw_set_transform(Vector2.ZERO)
	if dead:
		draw_line(Vector2(-16, -3), Vector2(16, 2), Color(0.25, 0.18, 0.16), 12)
		draw_circle(Vector2(13, -3), 6, Color(0.52, 0.48, 0.39))
		return
	var bob := sin(walk_phase) * 2.0 if velocity.length() > 5 else 0.0
	var armor := Color(0.42, 0.47, 0.5) if is_player else Color(0.36, 0.38, 0.3)
	if hurt_flash > 0:
		armor = Color(1, 0.75, 0.6)
	var stride := sin(walk_phase) * 5
	draw_line(Vector2(-6, -13), Vector2(-7 + stride, 0), armor.darkened(0.4), 7)
	draw_line(Vector2(6, -13), Vector2(7 - stride, 0), armor.darkened(0.4), 7)
	if is_player:
		draw_colored_polygon(PackedVector2Array([Vector2(-10, -32), Vector2(11, -30), Vector2(16, -3), Vector2(-14, -6)]), Color(0.3, 0.07, 0.09))
	draw_colored_polygon(PackedVector2Array([Vector2(-11, -32 + bob), Vector2(10, -32 + bob), Vector2(8, -12), Vector2(-7, -12)]), armor)
	draw_line(Vector2(-9, -29 + bob), Vector2(7, -16), armor.lightened(0.25), 2)
	draw_circle(Vector2(0, -40 + bob), 8, Color(0.55, 0.58, 0.56) if is_player else Color(0.67, 0.67, 0.52))
	draw_line(Vector2(-5, -40 + bob), Vector2(6, -40 + bob), Color(0.08, 0.1, 0.11), 3)
	if not is_player:
		draw_circle(Vector2(-3, -40 + bob), 1.4, Color(1, 0.3, 0.13))
		draw_circle(Vector2(4, -40 + bob), 1.4, Color(1, 0.3, 0.13))
	var hand := Vector2(12, -22 + bob)
	var aim := facing
	if attack_time > 0:
		aim = facing.rotated((attack_time / 0.4 - 0.5) * 2)
	var blade_color: Color = state.ITEMS[state.equipment].tint if is_player else Color(0.5, 0.42, 0.32)
	draw_line(hand, hand + aim * 31, blade_color, 4)
	draw_line(hand - aim.orthogonal() * 6, hand + aim.orthogonal() * 6, Color(0.6, 0.43, 0.23), 3)
	if attack_time > 0 and windup <= 0:
		draw_arc(Vector2(0, -18), 85 if empowered else 49, facing.angle() - 0.9, facing.angle() + 0.9, 16, Color(1, 0.7, 0.3, attack_time * 2), 4)
	if not is_player and show_health:
		draw_rect(Rect2(-23, -59, 46, 5), Color(0.08, 0.06, 0.06))
		draw_rect(Rect2(-22, -58, 44 * hp / max_health, 3), Color(0.75, 0.15, 0.12))
		if windup > 0:
			draw_arc(Vector2.ZERO, 25, 0, TAU, 24, Color(1, 0.3, 0.15), 2)
