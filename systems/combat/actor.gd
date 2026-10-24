extends CharacterBody2D

const CombatRules = preload("res://systems/combat/combat_rules.gd")
const Perception = preload("res://systems/ai/perception.gd")
const Classes = preload("res://systems/character/class_registry.gd")
var attack_stealth_bonus := 0.0
var animation = preload("res://systems/animation/animation_state.gd").new()
var sprinting := false
var footstep_timer := 0.0
var noise_level := 0.0
var crouched := false
var alert_time := 0.0
var ai_sleeping := false
var combat_rng := RandomNumberGenerator.new()
var combat_roll: Callable
var last_hit: Dictionary = {}
signal died(actor)
signal struck(amount, at_position)
var state: RefCounted
var world: Node2D
var is_player := false
var spawn_id := ""
var base_id := ""
var patrol_elapsed := 0.0
var sprite_animator=preload("res://systems/animation/enemy_sprite.gd").new()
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
var statuses: Dictionary = {}
var shield := 0.0
var shield_time := 0.0
var skill_runtime: Node2D
var handheld_light: PointLight2D
var route: PackedVector2Array
var route_timer := 0.0
var definition: Resource = preload("res://data/enemies/grave_guard.tres")
var is_boss := false
var boss_phase := 1
var boss_timer := 5.0
var home_position := Vector2.ZERO
var help_timer := 0.0

func enemy_profile() -> Dictionary:
	return definition.combat_profile(hp / maxf(1, max_health))

func _init() -> void:
	# Stable initial stream; callers may seed/inject independently for replays.
	combat_rng.seed = 741

func roll_combat() -> float:
	return clampf(float(combat_roll.call()), 0.0, 1.0) if combat_roll.is_valid() else combat_rng.randf()

func critical_damage(amount: float) -> float:
	if not is_player or state == null: return amount
	return CombatRules.attack(amount, state.stats(), roll_combat()).damage

func was_last_hit_dodged() -> bool:
	return bool(last_hit.get("dodged", false))

func is_hidden() -> bool:
	return is_player and is_instance_valid(skill_runtime) and skill_runtime.get("stealthed") == true

func play_animation(mode: String, duration: float) -> void:
	animation.play(mode, duration)

func wear_equipment(slot: String, amount: float) -> void:
	if not is_player: return
	var id: String = state.bag.equipment.get(slot, "")
	if state.bag.items.has(id):
		var previous: float = state.bag.items[id].durability
		state.bag.items[id].durability = maxf(0, state.bag.items[id].durability - amount)
		if previous > 0 and state.bag.items[id].durability <= 0:
			var current: Dictionary = state.stats()
			state.hp = minf(state.hp, current.max_hp)
			state.mana = minf(state.mana, current.max_mana)
			state.stamina = minf(state.stamina, current.max_stamina)
			hp = state.hp
			state.changed.emit()

func break_stealth() -> void:
	if is_instance_valid(skill_runtime) and skill_runtime.has_method("break_stealth"):
		skill_runtime.break_stealth()

func take_elemental_damage(amount: float, direction: Vector2, element: String) -> void:
	take_damage(amount, direction, element)

func take_attack_damage(amount: float, direction: Vector2, element: String, penetration: float = 0.0) -> void:
	take_damage(amount, direction, element, penetration)

func on_item_hit(target: Node2D, amount: float) -> void:
	preload("res://systems/combat/item_procs.gd").apply(self,target,amount)

func on_damage_dealt(amount: float) -> void:
	if not is_player or dead or amount <= 0: return
	var values: Dictionary = state.stats()
	state.hp = minf(state.max_hp(), state.hp + amount * values.life_steal)
	state.mana = minf(state.max_mana(), state.mana + amount * values.mana_steal)
	hp = state.hp
	state.changed.emit()

func _ready() -> void:
	home_position = position
	if not is_player: sprite_animator.configure(definition)
	collision_layer = 2 if is_player else 4
	collision_mask = 1 | (4 if is_player else 2 | 4)
	var collider := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 12
	collider.shape = shape
	add_child(collider)
	if is_player:
		skill_runtime = load("res://systems/skills/skill_runtime.gd").new()
		add_child(skill_runtime)
		skill_runtime.configure(self, world, state)
		var camera := Camera2D.new()
		camera.name = "Camera2D"
		camera.position_smoothing_enabled = true
		camera.position_smoothing_speed = 7.0
		camera.zoom = Vector2(1.15, 1.15)
		add_child(camera)
		var light := PointLight2D.new()
		handheld_light = light
		light.texture = world.light_texture
		light.color = Color(0.7, 0.78, 1.0)
		light.energy = 0.0
		light.texture_scale = 1.8
		add_child(light)

func _physics_process(delta: float) -> void:
	if not is_player: sprite_animator.tick(delta,"death" if dead else animation.mode,facing)
	if dead and sprite_animator.texture!=null: queue_redraw()
	patrol_elapsed += delta
	if dead:
		if not is_player and is_instance_valid(world) and is_instance_valid(world.player): visible=position.distance_squared_to(world.player.position)<4840000
		return
	help_timer = maxf(0, help_timer - delta)
	noise_level = maxf(0, noise_level - delta * 0.7)
	animation.tick(delta, facing, velocity.length() > 5, sprinting)
	alert_time = maxf(0, alert_time - delta)
	for effect in ["burn", "poison"]:
		if statuses.has(effect): take_damage(statuses[effect].power * delta, Vector2.ZERO, "fire" if effect == "burn" else "poison")
	if dead: return
	if statuses.has("stun"):
		velocity = Vector2.ZERO
		queue_redraw()
		return
	cooldown = maxf(0, cooldown - delta)
	attack_time = maxf(0, attack_time - delta)
	hurt_flash = maxf(0, hurt_flash - delta)
	if windup > 0:
		windup -= delta
		if windup <= 0:
			impact()
	ai_sleeping=can_sleep_ai()
	if not is_player: visible=position.distance_squared_to(world.player.position)<4840000 or not ai_sleeping
	if ai_sleeping:
		velocity=Vector2.ZERO; knockback=knockback.move_toward(Vector2.ZERO,700*delta)
		return
	var movement := Vector2.ZERO
	if is_player:
		crouched = Input.is_physical_key_pressed(KEY_CTRL)
		movement = Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if movement.length() > 0:
			facing = movement.normalized()
		if Input.is_action_pressed("attack") and get_viewport().gui_get_hovered_control() == null:
			facing = (world.combat_aim_point(get_global_mouse_position()) - global_position).normalized()
			attack(false)
		if Input.is_action_just_pressed("power"):
			facing = (world.combat_aim_point(get_global_mouse_position()) - global_position).normalized()
			attack(true)
		state.mana = minf(state.max_mana(), state.mana + delta * 3)
		state.stamina = minf(state.stats().max_stamina, state.stamina + delta * 9 * state.survival.effects().stamina_multiplier)
	else:
		var target = world.player
		for ally in world.companions:
			if not ally.dead and position.distance_to(ally.position) < position.distance_to(target.position): target = ally
		if is_instance_valid(target) and not target.dead:
			var offset: Vector2 = target.position - position
			var light := 0.9
			var noise := 0.4
			var concealed := false
			var sneaking := false
			if target == world.player:
				light = clampf(world.ambient.color.r + 0.25, 0.25, 1.0)
				noise = target.noise_level
				concealed = target.is_hidden()
				sneaking = target.crouched
			var detected := Perception.detects(position, facing, target.position, definition.aggro_range, light, noise, sneaking, concealed)
			if detected: alert_time = 2.5
			if detected or (alert_time > 0 and not concealed):
				facing = offset.normalized()
				if offset.length() > enemy_profile().attack_range * 0.69:
					route_timer -= delta
					if route_timer <= 0:
						route = world.navigation.path(position, target.position)
						route_timer = 0.55
					while route.size() > 0 and position.distance_to(route[0]) < 19: route.remove_at(0)
					movement = position.direction_to(route[0]) if not route.is_empty() else facing
				else:
					attack(false)
			if not detected and alert_time <= 0 and windup <= 0:
				var waypoint=preload("res://systems/world/respawn_system.gd").patrol_target(definition,home_position,world.state.weather.hour,patrol_elapsed)
				if position.distance_to(waypoint)>12:
					route_timer-=delta
					if route_timer<=0: route=world.navigation.path(position,waypoint); route_timer=0.55
					while not route.is_empty() and position.distance_to(route[0])<19: route.remove_at(0)
					movement=position.direction_to(route[0]) if not route.is_empty() else position.direction_to(waypoint)
					facing=movement
			var tactic := preload("res://systems/ai/enemy_tactics.gd").decide(definition, position, home_position, target.position, hp / maxf(1, max_health))
			if tactic.mode == "return" or ((detected or alert_time > 0) and tactic.mode in ["flee", "kite"]):
				movement = tactic.direction
				windup = 0; attack_time = 0
				if tactic.mode == "return": alert_time = 0
			if detected and help_timer <= 0 and tactic.call_help > 0:
				help_timer = 3.0
				for ally in world.enemies:
					if ally != self and not ally.dead and position.distance_to(ally.position) <= tactic.call_help: ally.alert_time = 3.0
			if statuses.has("fear"):
				movement = -facing
				windup = 0; attack_time = 0
			# Local separation prevents crowds from occupying the same point.
			for other in world.enemies:
				if other != self and not other.dead:
					var away: Vector2 = position - other.position
					if away.length() > 0.1 and away.length() < 30:
						movement += away.normalized() * (30 - away.length()) / 30.0
	if is_boss:
		boss_timer -= delta
		boss_phase = int(enemy_profile().phase)
		if boss_timer <= 0:
			boss_timer = enemy_profile().special_cooldown
			empowered = true
			windup = 0.8
			attack_time = 1.2
	elif not is_player and enemy_profile().behavior == "summoner":
		boss_timer -= delta
		if boss_timer <= 0 and alert_time > 0:
			boss_timer = enemy_profile().special_cooldown
			if world.has_method("enemy_special"): world.enemy_special(self)
	var speed: float = state.stats().movement_speed * state.survival.effects().speed_multiplier if is_player else enemy_profile().speed
	if is_player: speed *= clampf(float(world.current_exposure.get("movement_multiplier",1.0)),0.1,1.0)
	if is_player and crouched: speed *= 0.5
	if is_player:
		sprinting = Input.is_physical_key_pressed(KEY_SHIFT) and not crouched and movement.length() > 0 and state.stamina > 1
		if sprinting:
			speed *= 1.5
			state.stamina = maxf(0, state.stamina - delta * 18)
			noise_level = maxf(noise_level, 0.5)
	if statuses.has("freeze"): speed *= 1 - clampf(statuses.freeze.power, 0, 0.9)
	velocity = movement.limit_length() * speed * (0.25 if attack_time > 0 else 1.0) + knockback
	knockback = knockback.move_toward(Vector2.ZERO, 700 * delta)
	move_and_slide()
	if is_player and velocity.length() > 10:
		footstep_timer -= delta
		if footstep_timer <= 0:
			footstep_timer = 0.24 if sprinting else 0.38
			if world.has_method("play_footstep"): world.play_footstep(position)
	position = position.clamp(Vector2(-1700, -1100), Vector2(1700, 1100))
	walk_phase += velocity.length() * delta * 0.07
	if is_player:
		state.location = position
	queue_redraw()

func attack(power: bool) -> void:
	if dead or cooldown > 0:
		return
	if is_player and world.audio != null: world.audio.cue("slash")
	if is_player and power:
		if state.mana < 18:
			return
		state.mana -= 18
	empowered = power
	noise_level = 1.0
	attack_stealth_bonus = float(skill_runtime.get("stealth_power")) if is_hidden() else 0.0
	break_stealth()
	cooldown = 0.85 if power else (0.48 if is_player else enemy_profile().attack_cooldown)
	if is_player: cooldown /= maxf(0.2, state.stats().attack_speed)
	windup = 0.15 if is_player else enemy_profile().windup
	attack_time = 0.38 if is_player else 0.6
	play_animation("attack", attack_time)
	queue_redraw()

func impact() -> void:
	if dead:
		return
	if is_player: wear_equipment("main_hand", 0.12)
	var class_info: Dictionary = Classes.get_definition(state.class_id) if is_player else {}
	if (is_player and class_info.get("attack_type") == "ranged" and not empowered) or (not is_player and enemy_profile().behavior == "caster"):
		var projectile = load("res://systems/combat/projectile.gd").new()
		world.add_child(projectile)
		var amount: float = critical_damage(state.damage() * (1 + attack_stealth_bonus)) if is_player else enemy_profile().damage
		if statuses.has("weaken"): amount *= 1 - statuses.weaken.power
		var element: String = {"necromancer":"bone","mage":"fire","elementalist":"lightning","plague_doctor":"poison","witch":"shadow","blood_mage":"blood","spirit_caller":"shadow","priest":"holy"}.get(state.class_id,"physical") if is_player else enemy_profile().attack_element
		projectile.initialize(world, self, facing, amount, 600.0 if is_player else enemy_profile().projectile_speed, 600.0 if is_player else enemy_profile().projectile_range, {"element": element})
		return
	if not is_player and enemy_profile().behavior == "charger": move_and_collide(facing * enemy_profile().charge_distance)
	if not is_player and empowered and world.has_method("enemy_special") and world.enemy_special(self): return
	var targets: Array = world.enemies if is_player else [world.player] + world.companions
	for target in targets:
		if target.dead:
			continue
		var offset: Vector2 = target.position - position
		var reach: float = 108.0 if empowered else (72.0 if is_player else enemy_profile().attack_range)
		if offset.length() <= reach and (empowered or facing.dot(offset.normalized()) > 0.25):
			var amount: float = state.damage() * (1.8 if empowered else 1.0) if is_player else enemy_profile().damage
			if is_player: amount = critical_damage(amount * (1 + attack_stealth_bonus))
			if statuses.has("weaken"): amount *= 1 - statuses.weaken.power
			var before: float = target.hp
			var element: String = "physical" if is_player else enemy_profile().attack_element
			if target.has_method("take_attack_damage"):
				target.take_attack_damage(amount, offset.normalized(), element, state.stats().armor_penetration if is_player else 0.0)
			elif target.has_method("take_elemental_damage"): target.take_elemental_damage(amount, offset.normalized(), element)
			else: target.take_damage(amount, offset.normalized())
			on_damage_dealt(maxf(0, before - target.hp))
			on_item_hit(target,maxf(0,before-target.hp))

func take_damage(amount: float, direction: Vector2, element: String = "physical", penetration: float = 0.0) -> void:
	last_hit = {}
	if dead:
		return
	if not is_finite(amount) or amount <= 0: return
	alert_time = 4.0
	if element != "true" and statuses.has("vulnerable"): amount *= 1 + statuses.vulnerable.power
	if element != "true" and statuses.has("shock"): amount *= 1.15
	if not is_player and element != "true":
		if element == "physical": amount *= 100.0 / (100.0 + definition.armor * (1.0 - clampf(penetration, 0, 1)))
		else: amount *= 1.0 - float(definition.resistances.get("curse" if element in ["shadow","bone","blood"] else element, 0))
	if is_player:
		last_hit = CombatRules.defend(amount, state.stats(), element, roll_combat(), roll_combat())
		if last_hit.dodged:
			play_animation("dodge", 0.25)
			queue_redraw()
			return
		amount = last_hit.damage
		if last_hit.blocked: play_animation("block", 0.3)
		if element != "true":
			var absorbed := minf(shield, amount)
			shield -= absorbed
			amount = maxf(0, amount - absorbed)
	# Small continuous environmental damage changes HP but must not retrigger
	# hit audio, animation and knockback four times a second.
	var reactive_hit: bool = amount >= 0.5 and element != "true"
	if reactive_hit and world.audio != null: world.audio.cue("hit")
	if reactive_hit:
		hurt_flash = 0.15
		if not last_hit.get("blocked", false): play_animation("hurt", 0.15)
		knockback = direction * 110
	if is_player:
		if amount > 0 and element == "physical":
			if world.has_method("intercept_damage"): amount = world.intercept_damage(amount)
			wear_equipment("chest", 0.2)
		state.hp = maxf(0, state.hp - amount)
		if amount > 0: break_stealth()
		if amount >= 12: state.survival.injury = minf(100, state.survival.injury + amount * 0.15)
		hp = state.hp
		state.changed.emit()
	else:
		hp = maxf(0, hp - amount)
	if element != "true": struck.emit(amount, global_position)
	if hp <= 0:
		dead = true
		play_animation("death", 1.0)
		collision_layer = 0
		collision_mask = 0
		died.emit(self)
	queue_redraw()

func _draw() -> void:
	if is_player or not sprite_animator.draw_on(self): preload("res://systems/animation/character_visual.gd").draw_body(self)
	if not is_player and show_health:
		draw_rect(Rect2(-23, -59, 46, 5), Color(0.08, 0.06, 0.06))
		draw_rect(Rect2(-22, -58, 44 * hp / max_health, 3), Color(0.75, 0.15, 0.12))
		if windup > 0:
			draw_arc(Vector2.ZERO, 108 if is_boss and empowered else 25, 0, TAU, 32, Color(1, 0.3, 0.15), 2)
	if shield > 0: draw_arc(Vector2(0, -20), 29, 0, TAU, 32, Color(0.4, 0.7, 1, 0.6), 2)

func can_sleep_ai() -> bool:
	if is_player or is_boss or dead or alert_time>0 or windup>0 or attack_time>0 or not statuses.is_empty() or knockback.length()>1: return false
	if not is_instance_valid(world) or not is_instance_valid(world.player): return false
	var distance=maxf(1200,definition.aggro_range+250)
	if position.distance_squared_to(world.player.position)<distance*distance: return false
	for companion in world.companions:
		if not companion.dead and position.distance_squared_to(companion.position)<distance*distance: return false
	return true
