extends Node2D
# A player-owned executor. Enemy actor consumes statuses; this executor owns their timers.
var actor: CharacterBody2D
var world: Node2D
var state: RefCounted
var periodic: Array = []
var buffs: Array = []
var visuals: Array = []
var traps: Array = []
const Projectile = preload("res://systems/combat/projectile.gd")

func configure(owner_actor: CharacterBody2D, arena: Node2D, model: RefCounted) -> void:
	actor = owner_actor
	world = arena
	state = model

func cast(id: String) -> bool:
	if not is_instance_valid(actor) or actor.dead: return false
	if not state.skills.catalog.has(id): return false
	for effect in state.skills.catalog[id].effects:
		if effect.type in ["raise", "corpse_explosion"] and available_corpses().is_empty(): return false
		if effect.type == "raise":
			var required := mini(int(effect.get("count", 1)), 3 - state.party.members.size())
			if required <= 0 or available_corpses().size() < required: return false
		if effect.type in ["heal_party", "summon_buff"] and state.party.members.filter(func(member): return member.hp > 0).is_empty(): return false
		if effect.type == "trap" and traps.size() >= 12: return false
		if effect.type == "projectile" and (not actor.facing.is_finite() or actor.facing.is_zero_approx()): return false
	var result: Dictionary = state.skills.cast(id, state.mana, state.stamina)
	if not result.ok: return false
	state.mana -= result.mana_cost
	state.stamina -= result.stamina_cost
	for effect in result.effects: apply_effect(effect)
	if state.has_signal("changed"): state.changed.emit()
	return true

func targets(effect: Dictionary) -> Array:
	var result: Array = []
	for target in world.enemies:
		if not is_instance_valid(target) or target.dead: continue
		var offset: Vector2 = target.global_position - actor.global_position
		if offset.length() > float(effect.get("radius", 80.0)): continue
		if effect.has("arc") and offset.length() > 0.01:
			if actor.facing.normalized().dot(offset.normalized()) < cos(deg_to_rad(float(effect.arc) / 2.0)): continue
		result.append(target)
	return result

func outgoing_damage(power: float, can_crit: bool = true) -> float:
	var amount: float = state.damage() * power
	return actor.critical_damage(amount) if can_crit and actor.has_method("critical_damage") else amount

func damage_target(target: Node2D, power: float, can_crit: bool = true, element: String = "") -> void:
	if not is_instance_valid(target) or target.dead: return
	var amount := outgoing_damage(power, can_crit)
	var heading: Vector2 = (target.global_position - actor.global_position).normalized()
	if element.is_empty(): element = "shadow" if state.get("class_id") == "necromancer" else "physical"
	if target.has_method("take_elemental_damage"):
		target.take_elemental_damage(amount, heading, element)
	else:
		target.take_damage(amount, heading)

func apply_effect(effect: Dictionary) -> void:
	var kind: String = effect.type
	visuals.append({"radius":float(effect.get("radius", 45.0)), "remaining":0.45, "color":Color(0.9,0.55,0.2) if kind in ["attack","execute","whirlwind","bleed"] else Color(0.35,0.65,1.0)})
	match kind:
		"attack", "execute":
			for target in targets(effect):
				var power: float = effect.power
				if kind == "execute" and target.hp / maxf(target.max_health,1.0) <= effect.threshold: power *= effect.bonus
				damage_target(target, power)
		"bleed":
			for target in targets(effect):
				periodic.append({"type":"bleed", "target":weakref(target), "remaining":effect.duration, "until_tick":1.0, "interval":1.0, "effect":effect.duplicate(true)})
		"whirlwind":
			periodic.append({"type":"whirlwind", "remaining":effect.duration, "until_tick":0.0, "interval":effect.interval, "effect":effect.duplicate(true)})
		"dash":
			actor.move_and_collide(actor.facing.normalized() * effect.distance)
		"shield":
			actor.shield = maxf(actor.shield, effect.power)
			actor.shield_time = maxf(actor.shield_time, effect.duration)
		"stun", "weaken", "vulnerable", "fear":
			for target in targets(effect):
				target.statuses[kind] = {"remaining":effect.duration, "power":effect.get("power",0.0)}
		"buff":
			buffs.append({"remaining":effect.duration, "modifier":effect.modifiers.duplicate(true)})
			state.temporary_modifiers = modifiers()
		"heal":
			state.hp = minf(state.max_hp(), state.hp + effect.power)
			actor.hp = state.hp
		"stamina":
			state.stamina = minf(state.derived_stats().max_stamina, state.stamina + effect.power)
		"knockback":
			for target in targets(effect):
				target.knockback = (target.global_position - actor.global_position).normalized() * effect.distance * 4.0
		"projectile":
			var count := clampi(int(effect.get("count", 1)), 1, 12)
			for i in range(count):
				var angle := deg_to_rad(float(effect.get("spread", 0))) * (float(i) / maxf(1, count - 1) - 0.5)
				var projectile = Projectile.new()
				world.add_child(projectile)
				projectile.initialize(world, actor, actor.facing.rotated(angle), outgoing_damage(effect.power), effect.speed, effect.range, {"element": effect.get("element", "physical"), "pierce": effect.get("pierce", 0), "aoe": effect.get("aoe", 0)})
		"raise":
			var corpses := available_corpses()
			for i in range(mini(int(effect.get("count", 1)), corpses.size())):
				if state.party.recruit("skeleton", corpses[i].spawn_id): corpses[i].visible = false
			world.refresh_companions()
		"corpse_explosion":
			var corpses := available_corpses()
			if not corpses.is_empty():
				var corpse = corpses[0]
				state.party.used_corpses.append(corpse.spawn_id)
				corpse.visible = false
				for target in world.enemies:
					if is_instance_valid(target) and not target.dead and target.position.distance_to(corpse.position) <= effect.radius: damage_target(target, effect.power)
		"drain":
			var healing := 0.0
			for target in targets(effect):
				var before: float = target.hp
				damage_target(target, effect.power)
				healing += maxf(0, before - target.hp) * float(effect.get("heal_fraction", 0.4))
			state.hp = minf(state.max_hp(), state.hp + healing); actor.hp = state.hp
		"heal_party":
			for member in state.party.members: state.party.heal_member(member.id, effect.power)
		"summon_buff":
			for member in state.party.members:
				if member.hp > 0:
					member.damage_bonus = maxf(member.get("damage_bonus", 0), effect.power)
					member.buff_remaining = maxf(member.get("buff_remaining", 0), effect.duration)
		"trap":
			traps.append({"at": actor.global_position + actor.facing * 45, "remaining": effect.duration, "arming": 0.35, "effect": effect.duplicate(true)})
	queue_redraw()

func available_corpses() -> Array:
	var found: Array = []
	for enemy in world.enemies:
		if not is_instance_valid(enemy): continue
		var definition = enemy.get("definition")
		if definition == null or definition.corpse_kind == "none": continue
		if not enemy.spawn_id.is_empty() and enemy.dead and not enemy.is_boss and enemy.position.distance_to(actor.position) <= 150 and not state.party.used_corpses.has(enemy.spawn_id): found.append(enemy)
	return found

func modifiers() -> Array:
	var result: Array = []
	for buff in buffs: result.append(buff.modifier)
	return result

func _physics_process(delta: float) -> void:
	if state == null or not is_instance_valid(actor) or not is_finite(delta) or delta <= 0: return
	state.skills.tick(delta)
	if state.get("party") != null:
		for member in state.party.members:
			member.buff_remaining = maxf(0, member.get("buff_remaining", 0) - delta)
			if member.buff_remaining <= 0: member.damage_bonus = 0.0
	actor.shield_time = maxf(0, actor.shield_time - delta)
	if actor.shield_time <= 0: actor.shield = 0.0
	for target in [actor] + world.enemies:
		if not is_instance_valid(target): continue
		for key in target.statuses.keys():
			target.statuses[key].remaining -= delta
			if target.statuses[key].remaining <= 0: target.statuses.erase(key)
	for buff in buffs: buff.remaining -= delta
	buffs = buffs.filter(func(buff): return buff.remaining > 0)
	state.temporary_modifiers = modifiers()
	if actor.dead:
		periodic.clear()
		traps.clear()
		buffs.clear()
		state.temporary_modifiers = []
	for entry in periodic:
		var active_delta := minf(delta, entry.remaining)
		entry.remaining -= delta
		entry.until_tick -= active_delta
		while entry.until_tick <= 0:
			entry.until_tick += entry.interval
			if entry.type == "bleed":
				var target = entry.target.get_ref()
				if is_instance_valid(target): damage_target(target, entry.effect.power, false, "physical")
			else:
				for target in targets(entry.effect): damage_target(target, entry.effect.power)
				visuals.append({"radius":entry.effect.radius, "remaining":0.25, "color":Color(0.85,0.4,0.15)})
	periodic = periodic.filter(func(entry): return entry.remaining > 0)
	for trap in traps:
		trap.remaining -= delta
		trap.arming -= delta
		if trap.remaining <= 0 or trap.arming > 0: continue
		for target in world.enemies:
			if not is_instance_valid(target) or target.dead or target.global_position.distance_to(trap.at) > trap.effect.radius: continue
			damage_target(target, trap.effect.power, true, "poison" if trap.effect.status == "poison" else "physical")
			var status: String = trap.effect.status
			if status == "slow": status = "freeze"
			target.statuses[status] = {"remaining": 3.0, "power": state.damage() * 0.2 if status == "poison" else 0.5}
			trap.remaining = 0
	traps = traps.filter(func(entry): return entry.remaining > 0)
	for visual in visuals: visual.remaining -= delta
	visuals = visuals.filter(func(visual): return visual.remaining > 0)
	queue_redraw()

func _draw() -> void:
	for trap in traps:
		draw_arc(to_local(trap.at), trap.effect.radius, 0, TAU, 24, Color(0.4, 0.7, 0.3, 0.6), 2)
	for visual in visuals:
		var color: Color = visual.color
		color.a = clampf(visual.remaining * 2, 0, 0.8)
		draw_arc(Vector2.ZERO, visual.radius * (1.0 - visual.remaining * 0.2), 0, TAU, 48, color, 3)
