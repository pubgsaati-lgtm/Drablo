extends Node2D
# A player-owned executor. Enemy actor consumes statuses; this executor owns their timers.
var actor: CharacterBody2D
var world: Node2D
var state: RefCounted
var periodic: Array = []
var buffs: Array = []
var visuals: Array = []
var traps: Array = []
var stealthed := false
var stealth_power := 0.0
var form_id := ""
var archetype: RefCounted
var cast_texture: Texture2D
var cast_frames := 1
var cast_fps := 12.0
var cast_elapsed := 0.0
var projectile_asset := ""
const Archetype = preload("res://systems/skills/archetype_effects.gd")
const Projectile = preload("res://systems/combat/projectile.gd")

func configure(owner_actor: CharacterBody2D, arena: Node2D, model: RefCounted) -> void:
	actor = owner_actor
	world = arena
	state = model
	archetype = Archetype.new(self)
	archetype.previous_hp = state.hp

func cast(id: String) -> bool:
	if not is_instance_valid(actor) or actor.dead: return false
	if not state.skills.catalog.has(id): return false
	var definition = state.skills.catalog[id]
	if not archetype.preflight(definition): return false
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
	archetype.pay(definition)
	state.mana -= result.mana_cost
	state.stamina -= result.stamina_cost
	projectile_asset = definition.projectile_path
	if not definition.animation_path.is_empty():
		cast_texture = load(definition.animation_path)
		cast_frames = definition.animation_frames
		cast_fps = definition.animation_fps
		cast_elapsed = 0.0
	for effect in result.effects: apply_effect(with_projectile_asset(effect, definition.projectile_path))
	projectile_asset = ""
	if result.effects.any(func(effect): return effect.type in ["attack","execute","drain","projectile","chain","corpse_explosion"]) and not result.effects.any(func(effect): return effect.type=="stealth"): break_stealth()
	if actor.has_method("play_animation"):
		var casting_speed: float = float(state.derived_stats().get("casting_speed",1.0)) if state.has_method("derived_stats") else 1.0
		actor.play_animation("cast",0.35/maxf(0.1,casting_speed))
	if state.has_signal("changed"): state.changed.emit()
	return true

func with_projectile_asset(effect: Dictionary, path: String) -> Dictionary:
	var result=effect.duplicate(true)
	if result.get("type")=="projectile" and not path.is_empty() and not result.has("texture"): result.texture=path
	if result.get("pulse") is Array:
		for i in range(result.pulse.size()): result.pulse[i]=with_projectile_asset(result.pulse[i],path)
	return result

func targets(effect: Dictionary) -> Array:
	var result: Array = []
	for target in world.enemies:
		if not is_instance_valid(target) or target.dead: continue
		var offset: Vector2 = target.global_position - effect.get("origin",actor.global_position)
		if offset.length() > float(effect.get("radius", 80.0)): continue
		if effect.has("arc") and offset.length() > 0.01:
			if actor.facing.normalized().dot(offset.normalized()) < cos(deg_to_rad(float(effect.arc) / 2.0)): continue
		result.append(target)
	if effect.has("max_targets"):
		result.sort_custom(func(a,b): return a.global_position.distance_squared_to(actor.global_position)<b.global_position.distance_squared_to(actor.global_position))
		return result.slice(0,int(effect.max_targets))
	return result

func break_stealth() -> void:
	if archetype != null: archetype.break_stealth()

func outgoing_damage(power: float, can_crit: bool = true) -> float:
	var amount: float = state.damage() * power * (1.0+stealth_power if stealthed and can_crit else 1.0)
	return actor.critical_damage(amount) if can_crit and actor.has_method("critical_damage") else amount

func damage_target(target: Node2D, power: float, can_crit: bool = true, element: String = "") -> void:
	if not is_instance_valid(target) or target.dead: return
	var amount := outgoing_damage(power, can_crit)
	var heading: Vector2 = (target.global_position - actor.global_position).normalized()
	if element.is_empty(): element = "shadow" if state.get("class_id") == "necromancer" else "physical"
	var before: float = target.hp
	if target.has_method("take_attack_damage") and state.has_method("stats"):
		target.take_attack_damage(amount, heading, element, state.stats().get("armor_penetration", 0))
	elif target.has_method("take_elemental_damage"):
		target.take_elemental_damage(amount, heading, element)
	else:
		target.take_damage(amount, heading)
	if actor.has_method("on_damage_dealt"): actor.on_damage_dealt(maxf(0, before - target.hp))

func apply_effect(effect: Dictionary) -> void:
	var kind: String = effect.type
	if archetype != null and archetype.apply(effect):
		queue_redraw()
		return
	visuals.append({"radius":float(effect.get("radius", 45.0)), "remaining":0.45, "color":Color(0.9,0.55,0.2) if kind in ["attack","execute","whirlwind","bleed"] else Color(0.35,0.65,1.0)})
	match kind:
		"attack", "execute":
			for target in targets(effect):
				var power: float = effect.power
				power *= 1.0 + float(effect.get("missing_health_bonus",0)) * (1.0-state.hp/state.max_hp())
				if kind == "execute" and target.hp / maxf(target.max_health,1.0) <= effect.threshold: power *= effect.bonus
				damage_target(target, power, true, str(effect.get("element","")))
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
				projectile.initialize(world, actor, actor.facing.rotated(angle), outgoing_damage(effect.power), effect.speed, effect.range, {"element": effect.get("element", "physical"), "pierce": effect.get("pierce", 0), "aoe": effect.get("aoe", 0), "life_steal": effect.get("life_steal",0), "texture": effect.get("texture", projectile_asset)})
		"raise":
			var corpses := available_corpses()
			for i in range(mini(int(effect.get("count", 1)), corpses.size())):
				var summon_kind: String = world.skeleton_kind_for(corpses[i]) if world.has_method("skeleton_kind_for") else "skeleton"
				if state.party.recruit(summon_kind, corpses[i].spawn_id): corpses[i].visible = false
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
		if not preload('res://systems/party/corpse_decay.gd').usable(state,enemy.spawn_id): continue
		if not enemy.spawn_id.is_empty() and enemy.dead and not enemy.is_boss and enemy.position.distance_to(actor.position) <= 150 and not state.party.used_corpses.has(enemy.spawn_id): found.append(enemy)
	return found

func modifiers() -> Array:
	var result: Array = []
	for buff in buffs: result.append(buff.modifier)
	return result

func _physics_process(delta: float) -> void:
	if state == null or not is_instance_valid(actor) or not is_finite(delta) or delta <= 0: return
	state.skills.tick(delta)
	cast_elapsed += delta
	if cast_elapsed * cast_fps >= cast_frames: cast_texture = null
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
	if archetype != null: archetype.tick(delta)
	for visual in visuals: visual.remaining -= delta
	visuals = visuals.filter(func(visual): return visual.remaining > 0)
	queue_redraw()

func _draw() -> void:
	if cast_texture != null:
		var width: float = cast_texture.get_width() / float(cast_frames)
		var frame := mini(cast_frames - 1, int(cast_elapsed * cast_fps))
		draw_texture_rect_region(cast_texture, Rect2(-48,-70,96,96), Rect2(frame * width,0,width,cast_texture.get_height()))
	if archetype != null: archetype.draw()
	for trap in traps:
		draw_arc(to_local(trap.at), trap.effect.radius, 0, TAU, 24, Color(0.4, 0.7, 0.3, 0.6), 2)
	for visual in visuals:
		var color: Color = visual.color
		color.a = clampf(visual.remaining * 2, 0, 0.8)
		draw_arc(Vector2.ZERO, visual.radius * (1.0 - visual.remaining * 0.2), 0, TAU, 48, color, 3)



func serialize_effects() -> Dictionary:
	var snapshot=preload("res://systems/skills/effect_snapshot.gd")
	var enemy_states:Array=[]
	for enemy in world.enemies:
		if is_instance_valid(enemy) and not enemy.spawn_id.is_empty() and not enemy.statuses.is_empty(): enemy_states.append({"id":enemy.spawn_id,"statuses":enemy.statuses.duplicate(true)})
	var scheduled:Array=[]
	for entry in periodic:
		var copy:Dictionary=entry.duplicate(true)
		if entry.type=="bleed":
			var target=entry.target.get_ref()
			if not is_instance_valid(target) or target.get("spawn_id")==null or target.spawn_id.is_empty(): continue
			copy.erase("target"); copy.target_id=target.spawn_id
		scheduled.append(copy)
	return snapshot.encode({"version":1,"buffs":buffs,"shield":{"amount":actor.shield,"remaining":actor.shield_time},"statuses":actor.statuses,
		"enemies":enemy_states,"traps":traps,"periodic":scheduled,"resources":state.skills.resources,
		"archetype":{"zones":archetype.zones,"wards":archetype.wards,"stealth_time":archetype.stealth_time,"stealth_power":stealth_power,"form_time":archetype.form_time,"form_id":form_id}})

func restore_effects(data:Dictionary) -> bool:
	if not preload("res://systems/skills/effect_snapshot.gd").validate(data): return false
	var by_id:Dictionary={}
	for enemy in world.enemies:
		if is_instance_valid(enemy): by_id[enemy.spawn_id]=enemy
	var scheduled:Array=[]
	for entry in data.periodic:
		var copy:Dictionary=entry.duplicate(true)
		if entry.type=="bleed":
			if not by_id.has(entry.target_id): continue
			copy.target=weakref(by_id[entry.target_id]); copy.erase("target_id")
		if copy.effect.has("origin"): copy.effect.origin=Vector2(copy.effect.origin[0],copy.effect.origin[1])
		scheduled.append(copy)
	var restored_traps:Array=data.traps.duplicate(true)
	for trap in restored_traps: trap.at=Vector2(trap.at[0],trap.at[1])
	var restored_zones:Array=data.archetype.zones.duplicate(true)
	for zone in restored_zones: zone.at=Vector2(zone.at[0],zone.at[1])
	buffs=data.buffs.duplicate(true); periodic=scheduled; traps=restored_traps
	actor.shield=float(data.shield.amount); actor.shield_time=float(data.shield.remaining); actor.statuses=data.statuses.duplicate(true)
	for enemy in by_id.values(): enemy.statuses.clear()
	for entry in data.enemies:
		if by_id.has(entry.id): by_id[entry.id].statuses=entry.statuses.duplicate(true)
	archetype.zones=restored_zones; archetype.wards=data.archetype.wards.duplicate(true)
	archetype.stealth_time=float(data.archetype.stealth_time); stealth_power=float(data.archetype.stealth_power)
	archetype.form_time=float(data.archetype.form_time); form_id=data.archetype.form_id
	stealthed=archetype.stealth_time>0; actor.modulate.a=0.25 if stealthed else 1.0
	archetype.previous_hp=state.hp
	state.skills.resources={"rage":0.0,"focus":0.0,"spirit":0.0}
	for key in data.resources: state.skills.resources[key]=float(data.resources[key])
	state.temporary_modifiers=modifiers()
	queue_redraw()
	return true
