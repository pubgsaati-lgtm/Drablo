extends RefCounted
## Additional class mechanics, shared by authored skills; no world hooks are silently faked.
var runtime: Node2D
var zones: Array = []
var stealth_time := 0.0
var form_time := 0.0
var wards: Array = []
var previous_hp := 0.0
func _init(owner_runtime: Node2D) -> void: runtime = owner_runtime
func preflight(skill) -> bool:
	var state = runtime.state
	if state.hp <= skill.health_cost: return false
	for resource in skill.resource_cost:
		if float(state.skills.resources.get(resource,0)) < float(skill.resource_cost[resource]): return false
	if skill.required_form != "" and runtime.form_id != skill.required_form: return false
	if skill.requires_stealth and not runtime.stealthed: return false
	for effect in skill.effects:
		if effect.type == "world_action":
			if not runtime.world.has_method("can_class_action") or not runtime.world.has_method("perform_class_action"): return false
			if not runtime.world.can_class_action(effect.action,effect,runtime.actor): return false
		if effect.type == "revive_party" and state.party.members.filter(func(member): return member.hp <= 0 and not member.get('expired',false)).is_empty(): return false
	return true
func pay(skill) -> void:
	runtime.state.hp -= skill.health_cost
	runtime.actor.hp = runtime.state.hp
	for resource in skill.resource_cost: runtime.state.skills.resources[resource] -= float(skill.resource_cost[resource])
	previous_hp = runtime.state.hp
func break_stealth() -> void:
	stealth_time = 0
	runtime.stealthed = false
	runtime.stealth_power = 0
	runtime.actor.modulate.a = 1.0
func apply(effect: Dictionary) -> bool:
	var state = runtime.state
	match str(effect.type):
		"resource":
			if effect.get("requires_hit",false) and runtime.targets(effect).is_empty(): return true
			var key: String = effect.get("resource","spirit")
			if state.skills.resources.has(key): state.skills.resources[key] = clampf(float(state.skills.resources[key])+float(effect.power),0,100)
		"stealth":
			stealth_time = float(effect.duration)
			runtime.stealthed = true; runtime.stealth_power = float(effect.get("power",0.5))
			runtime.actor.modulate.a = 0.25
		"form":
			form_time = float(effect.duration); runtime.form_id = effect.form
			runtime.buffs = runtime.buffs.filter(func(buff): return not buff.get("form",false))
			runtime.buffs.append({"remaining":effect.duration,"modifier":effect.modifiers.duplicate(true),"form":true})
			state.temporary_modifiers = runtime.modifiers()
		"cleanse":
			for status in effect.get("statuses",["poison","burn","freeze","weaken","vulnerable","fear"]): runtime.actor.statuses.erase(status)
			if state.get("survival") != null:
				state.survival.disease = maxf(0,state.survival.disease-float(effect.get("disease",0)))
				state.survival.injury = maxf(0,state.survival.injury-float(effect.get("injury",0)))
		"mana": state.mana = minf(state.max_mana(),state.mana+float(effect.power))
		"zone":
			if zones.size() >= 12: zones.pop_front()
			zones.append({"at":runtime.actor.global_position+runtime.actor.facing*float(effect.get("distance",0)),"remaining":float(effect.duration),"next":0.0,"effect":effect.duplicate(true)})
		"chain":
			var candidates: Array = runtime.targets(effect)
			var hit: Array = []
			var at: Vector2 = effect.get("origin",runtime.actor.global_position)
			var power: float = effect.power
			for i in range(int(effect.get("count",3))):
				if i > 0:
					candidates = runtime.world.enemies.filter(func(target): return is_instance_valid(target) and not target.dead and not hit.has(target) and target.global_position.distance_to(at) <= float(effect.get("jump_radius",140)))
				candidates.sort_custom(func(a,b): return a.global_position.distance_squared_to(at)<b.global_position.distance_squared_to(at))
				if candidates.is_empty(): break
				var target = candidates[0]; hit.append(target)
				runtime.damage_target(target,power,true,str(effect.get("element","lightning")))
				at = target.global_position; power *= float(effect.get("falloff",0.8))
		"pull":
			for target in runtime.targets(effect): target.knockback = (runtime.actor.global_position-target.global_position).normalized()*float(effect.power)
		"teleport": runtime.actor.move_and_collide(runtime.actor.facing.normalized()*float(effect.distance))
		"world_action": runtime.world.perform_class_action(effect.action,effect,runtime.actor)
		"ward": wards.append({"remaining":float(effect.duration),"power":float(effect.power),"radius":float(effect.get("radius",120))})
		"sacrifice":
			var amount := minf(maxf(0,state.hp-1),float(effect.power))
			state.hp -= amount; runtime.actor.hp = state.hp
			state.mana = minf(state.max_mana(),state.mana+amount*float(effect.get("ratio",1.5)))
			previous_hp = state.hp
		"revive_party":
			for member in state.party.members:
				if member.hp <= 0 and not member.get('expired',false):
					state.party.revive(member.id)
					break
		_: return false
	return true
func tick(delta: float) -> void:
	if runtime.actor.dead:
		zones.clear(); wards.clear(); break_stealth(); runtime.form_id=""; return
	stealth_time = maxf(0,stealth_time-delta)
	if stealth_time == 0 and runtime.stealthed: break_stealth()
	form_time = maxf(0,form_time-delta)
	if form_time == 0: runtime.form_id = ""
	var lost := maxf(0,previous_hp-runtime.state.hp)
	for ward in wards:
		ward.remaining -= delta
		if lost > 0:
			for target in runtime.targets({"radius":ward.radius}):
				target.take_damage(lost*ward.power,(target.global_position-runtime.actor.global_position).normalized())
	wards = wards.filter(func(ward): return ward.remaining > 0)
	previous_hp = runtime.state.hp
	for zone in zones:
		var active_delta := minf(delta,zone.remaining)
		zone.remaining -= delta; zone.next -= active_delta
		if zone.effect.get("follows",false): zone.at = runtime.actor.global_position
		while zone.next < 0:
			zone.next += maxf(0.1,float(zone.effect.get("interval",1)))
			for pulse in zone.effect.pulse:
				var effect: Dictionary = pulse.duplicate(true)
				effect.origin=zone.at; effect.radius=zone.effect.radius
				if effect.type in ["heal","mana","shield","cleanse","resource"] and runtime.actor.global_position.distance_to(zone.at)>float(zone.effect.radius): continue
				runtime.apply_effect(effect)
	zones = zones.filter(func(zone): return zone.remaining > 0)
func draw() -> void:
	for zone in zones:
		var at: Vector2 = runtime.to_local(zone.at)
		runtime.draw_arc(at,float(zone.effect.radius),0,TAU,40,Color(0.45,0.75,0.85,0.35),2)
		if not zone.effect.get("follows",false):
			runtime.draw_line(at,at+Vector2(0,-28),Color(0.6,0.4,0.2),5)
			runtime.draw_circle(at+Vector2(0,-30),5,Color(0.4,0.8,1))
