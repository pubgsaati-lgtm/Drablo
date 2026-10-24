extends CharacterBody2D

var world: Node2D
var member: Dictionary
var slot := 0
var cooldown := 0.0
var windup := 0.0
var target: Node2D
var path: PackedVector2Array
var route_timer := 0.0
var phase := 0.0
var dead: bool:
	get: return member.hp <= 0

func _ready() -> void:
	collision_layer = 8
	collision_mask = 1
	var collider := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 11
	collider.shape = circle
	add_child(collider)

func take_damage(amount: float, _direction: Vector2) -> void:
	world.state.party.damage_member(member.id, amount)
	world.show_damage(amount, position)
	queue_redraw()

func _physics_process(delta: float) -> void:
	if dead:
		queue_redraw()
		return
	phase += delta
	cooldown = maxf(0, cooldown - delta)
	if windup > 0:
		windup -= delta
		if windup <= 0 and is_instance_valid(target) and not target.dead and position.distance_to(target.position) < 65:
			target.take_damage((12 + member.level * 2) * (1 + member.get("damage_bonus", 0)), (target.position - position).normalized())
	var order: String = world.state.party.order
	if order == "wait":
		velocity = Vector2.ZERO
		queue_redraw()
		return
	var destination: Vector2 = world.player.position + Vector2(-45 - slot * 23, 42 + slot * 16)
	target = null
	var closest := 330.0 if order in ["attack", "search"] else 200.0
	if order not in ["passive", "retreat"]:
		for enemy in world.enemies:
			if enemy.dead: continue
			var distance: float = position.distance_to(enemy.position)
			if distance < closest:
				target = enemy
				closest = distance
	if member.kind == "priest" and world.state.hp < world.state.max_hp() * 0.7 and cooldown <= 0:
		world.state.hp = minf(world.state.max_hp(), world.state.hp + 14)
		cooldown = 4.0
	elif target != null:
		destination = target.position
		if position.distance_to(destination) < 44 and cooldown <= 0:
			windup = 0.2
			cooldown = 0.9
	if position.distance_to(world.player.position) > 850:
		position = world.navigation.safe_position(world.player.position + Vector2(-48, 48))
	if position.distance_to(destination) > (38 if target != null else 24):
		route_timer -= delta
		if route_timer <= 0:
			path = world.navigation.path(position, destination)
			route_timer = 0.4 + slot * 0.05
		while path.size() > 0 and position.distance_to(path[0]) < 18: path.remove_at(0)
		var heading: Vector2 = path[0] if not path.is_empty() else destination
		velocity = position.direction_to(heading) * (170 if target == null else 120)
	else:
		velocity = Vector2.ZERO
	move_and_slide()
	queue_redraw()

func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0, Vector2(1, 0.5))
	draw_circle(Vector2.ZERO, 17, Color(0.03, 0.1, 0.08, 0.6))
	draw_arc(Vector2.ZERO, 20, 0, TAU, 24, Color(0.25, 0.8, 0.65), 1)
	draw_set_transform(Vector2.ZERO)
	var color := Color(0.7, 0.72, 0.6) if member.kind == "skeleton" else Color(0.4, 0.48, 0.5)
	if dead:
		draw_line(Vector2(-14, 0), Vector2(14, -3), color.darkened(0.5), 9)
		return
	if member.kind == "wolf":
		draw_line(Vector2(-14, -13), Vector2(13, -13), color, 13)
		draw_circle(Vector2(17, -20), 8, color.lightened(0.1))
		draw_line(Vector2(-12, -12), Vector2(-14, 0), color, 4)
		draw_line(Vector2(10, -12), Vector2(12, 0), color, 4)
		draw_line(Vector2(-16, -13), Vector2(-24, -24), color, 4)
	else:
		draw_line(Vector2(0, -30), Vector2(0, -11), color, 13)
		draw_circle(Vector2(0, -39), 7, color)
		draw_line(Vector2(-5, -12), Vector2(-7, 0), color, 4)
		draw_line(Vector2(5, -12), Vector2(7, 0), color, 4)
		draw_line(Vector2(8, -22), Vector2(23, -34 if windup > 0 else -11), Color(0.7, 0.8, 0.8), 3)
	draw_rect(Rect2(-20, -55, 40, 4), Color(0.08, 0.1, 0.08))
	draw_rect(Rect2(-20, -55, 40 * member.hp / member.max_hp, 4), Color(0.15, 0.7, 0.45))
