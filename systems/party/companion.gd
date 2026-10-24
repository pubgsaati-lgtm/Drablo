extends CharacterBody2D

var is_player := true # Friendly projectile faction.
var hp: float:
	get: return member.hp
var world: Node2D
var member: Dictionary
var slot := 0
var cooldown := 0.0
var windup := 0.0
var target: Node2D
var path: PackedVector2Array
var route_timer := 0.0
var phase := 0.0
var sprite_animator=preload('res://systems/animation/enemy_sprite.gd').new()
var sprite_facing:=Vector2.DOWN
var dead: bool:
	get: return member.hp <= 0

func _ready() -> void:
	if member.kind=='wolf': sprite_animator.configure(load('res://data/enemies/frost_wolf.tres'))
	elif member.kind in ['skeleton','dead_warrior']: sprite_animator.configure(load('res://data/enemies/grave_guard.tres'))
	collision_layer = 8
	collision_mask = 1
	var collider := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 11
	collider.shape = circle
	add_child(collider)

func take_damage(amount: float, _direction: Vector2) -> void:
	var armor: float=world.state.party.combat_profile(member).armor
	var dealt: float=maxf(0,amount)*100.0/(100.0+armor)
	world.state.party.damage_member(member.id, dealt)
	world.show_damage(dealt, position)
	queue_redraw()

func _physics_process(delta: float) -> void:
	if velocity.length()>1: sprite_facing=velocity.normalized()
	if is_instance_valid(target) and windup>0: sprite_facing=position.direction_to(target.position)
	sprite_animator.tick(delta,'death' if dead else ('attack' if windup>0 else ('walk' if velocity.length()>1 else 'idle')),sprite_facing)
	if dead:
		queue_redraw()
		return
	var profile: Dictionary = world.state.party.combat_profile(member)
	phase += delta
	cooldown = maxf(0, cooldown - delta)
	if windup > 0:
		windup -= delta
		if windup <= 0 and is_instance_valid(target) and not target.dead and position.distance_to(target.position) <= profile.range:
			if profile.role == "ranged":
				var shot = load("res://systems/combat/projectile.gd").new()
				world.add_child(shot)
				shot.initialize(world,self,position.direction_to(target.position),profile.damage,420.0,400.0,{"element":"shadow" if member.kind=='spirit' else ('bone' if member.kind=='skeleton_mage' else 'physical')})
			else: target.take_damage(profile.damage,(target.position-position).normalized())
	var order: String = world.state.party.order if member.loyalty >= 15 else "passive"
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
	if profile.role == "healer" and cooldown <= 0 and heal_nearby(profile.heal):
		cooldown = 4.0
	elif target != null:
		destination = target.position
		if profile.role == "tank" and order == "defend": destination = world.player.position.lerp(target.position,0.25)
		if position.distance_to(target.position) < profile.range and cooldown <= 0:
			windup = 0.2
			cooldown = profile.cooldown
	if position.distance_to(world.player.position) > 850:
		position = world.navigation.safe_position(world.player.position + Vector2(-48, 48))
	if position.distance_to(destination) > (profile.range * 0.75 if target != null else 24):
		route_timer -= delta
		if route_timer <= 0:
			path = world.navigation.path(position, destination)
			route_timer = 0.4 + slot * 0.05
		while path.size() > 0 and position.distance_to(path[0]) < 18: path.remove_at(0)
		var heading: Vector2 = path[0] if not path.is_empty() else destination
		velocity = position.direction_to(heading) * profile.speed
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
	if member.kind=='zombie': color=Color(0.36,0.5,0.22)
	if member.kind=='dead_warrior': color=Color(0.3,0.25,0.42)
	if member.kind=='spirit': color=Color(0.4,0.9,0.85,0.6)
	if dead:
		draw_line(Vector2(-14, 0), Vector2(14, -3), color.darkened(0.5), 9)
		return
	if sprite_animator.draw_on(self): pass
	elif member.kind in ["wolf","bear","boar"]:
		draw_line(Vector2(-14, -13), Vector2(13, -13), color, 22 if member.kind == "bear" else 13)
		draw_circle(Vector2(17, -20), 8, color.lightened(0.1))
		draw_line(Vector2(-12, -12), Vector2(-14, 0), color, 4)
		draw_line(Vector2(10, -12), Vector2(12, 0), color, 4)
		draw_line(Vector2(-16, -13), Vector2(-24, -24), color, 4)
	elif member.kind == "raven":
		draw_line(Vector2(-18,-18-sin(phase*8)*7),Vector2(0,-25),color,5)
		draw_line(Vector2(0,-25),Vector2(18,-18-sin(phase*8)*7),color,5)
		draw_circle(Vector2(0,-25),5,color)
	else:
		draw_line(Vector2(0, -30), Vector2(0, -11), color, 13)
		draw_circle(Vector2(0, -39), 7, color)
		draw_line(Vector2(-5, -12), Vector2(-7, 0), color, 4)
		draw_line(Vector2(5, -12), Vector2(7, 0), color, 4)
		draw_line(Vector2(8, -22), Vector2(23, -34 if windup > 0 else -11), Color(0.7, 0.8, 0.8), 3)
	draw_rect(Rect2(-20, -55, 40, 4), Color(0.08, 0.1, 0.08))
	draw_rect(Rect2(-20, -55, 40 * member.hp / member.max_hp, 4), Color(0.15, 0.7, 0.45))

func heal_nearby(amount: float) -> bool:
	if position.distance_to(world.player.position) < 300 and world.state.hp < world.state.max_hp()*0.7:
		world.state.hp = minf(world.state.max_hp(),world.state.hp+amount)
		world.player.hp = world.state.hp
		world.state.changed.emit()
		world.show_damage(-amount,world.player.position)
		return true
	for ally in world.companions:
		if not ally.dead and position.distance_to(ally.position) < 250 and ally.member.hp < ally.member.max_hp*0.7:
			world.state.party.heal_member(ally.member.id,amount)
			world.show_damage(-amount,ally.position)
			return true
	return false
