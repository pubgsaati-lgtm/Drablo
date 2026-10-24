extends RefCounted
## tick uses seconds; context: temperature C, precipitation/wind/fire/insulation 0..1,
## indoors/resting booleans, indoor_temperature C. Returned damage is total for tick.
const Condition = preload("res://systems/survival/condition_definition.gd")
var catalog: Dictionary = {}
var conditions: Dictionary = {}
var condition_exposure: Dictionary = {}
var rules = preload("res://systems/survival/survival_rules.gd").new()
var hunger: float = 0.0
var thirst: float = 0.0
var fatigue: float = 0.0
var wetness: float = 0.0
var body_temperature: float = 37.0
var disease: float = 0.0
var injury: float = 0.0
var cold_exposure: float = 0.0
const FIELDS = ["hunger", "thirst", "fatigue", "wetness", "body_temperature", "disease", "injury", "cold_exposure"]
func tick(delta: float, context: Dictionary = {}) -> Dictionary:
	var damage := 0.0
	if not is_finite(delta) or delta <= 0: return effects(0.0)
	var remaining := minf(delta, 86400.0)
	while remaining > 0:
		var dt := minf(remaining, 1.0)
		remaining -= dt
		var indoor := bool(context.get("indoors", false))
		var temp := float(context.get("indoor_temperature", 18.0) if indoor else context.get("temperature", 18.0))
		var rain := 0.0 if indoor else clampf(float(context.get("precipitation", 0)), 0, 1)
		var wind := 0.0 if indoor else clampf(float(context.get("wind", 0)), 0, 1)
		var fire := clampf(float(context.get("fire", 0)), 0, 1)
		var insulation := clampf(float(context.get("insulation", 0)), 0, 1)
		wetness = clampf(wetness + (rain * rules.wetting_rate - (1 - rain) * (rules.drying_rate + fire * 0.4)) * dt, 0, 100)
		var felt := temp - wind * 8 - wetness * 0.08 + fire * 25 + insulation * maxf(18 - temp, 0) * 0.8
		var target := clampf(37 + (minf(felt - 10, 0) + maxf(felt - 30, 0)) * 0.22, 25, 43)
		body_temperature = lerpf(body_temperature, target, 1 - exp(-rules.thermal_rate * dt))
		hunger = clampf(hunger + rules.hunger_rate * dt, 0, 100)
		thirst = clampf(thirst + rules.thirst_rate * (1 + maxf(temp - 28, 0) * 0.06) * dt, 0, 100)
		fatigue = clampf(fatigue + (-rules.rest_rate if context.get("resting", false) else rules.fatigue_rate) * dt, 0, 100)
		if body_temperature < rules.cold_threshold and wetness > 30:
			cold_exposure = minf(86400, cold_exposure + dt)
		else: cold_exposure = maxf(0, cold_exposure - dt * 2)
		if cold_exposure > rules.disease_exposure_seconds: disease = minf(100, disease + rules.disease_rate * dt)
		if context.get("resting", false) and body_temperature > 36 and body_temperature < 38 and hunger < 70 and thirst < 70:
			disease = maxf(0, disease - dt * 0.006)
		var rate := maxf(rules.cold_threshold - body_temperature, 0) * 0.12 + maxf(body_temperature - rules.heat_threshold, 0) * 0.15
		rate += maxf(hunger - rules.critical_need, 0) * 0.004 + maxf(thirst - rules.critical_need, 0) * 0.009 + injury * 0.001 + maxf(0, disease - condition_disease()) * 0.0005
		damage += rate * dt + tick_conditions(dt, context)
	return effects(damage)
func effects(damage: float = 0.0) -> Dictionary:
	var thermal := maxf(rules.cold_threshold - body_temperature, 0) + maxf(body_temperature - rules.heat_threshold, 0)
	return {"damage": damage, "speed_multiplier": clampf(1 - fatigue * 0.003 - injury * 0.004 - thermal * 0.06, 0.25, 1), "attack_multiplier": clampf(1 - fatigue * 0.004 - disease * 0.002, 0.35, 1), "stamina_multiplier": clampf(1 - thirst * 0.005, 0.3, 1), "hypothermia": body_temperature < rules.cold_threshold, "hyperthermia": body_temperature > rules.heat_threshold}
func eat(amount: float = 30) -> void:
	if is_finite(amount): hunger = maxf(0, hunger - maxf(amount, 0))
func drink(amount: float = 40, clean: bool = true) -> void:
	if is_finite(amount) and amount > 0:
		thirst = maxf(0, thirst - amount)
		if not clean:
			disease = minf(100, disease + 15)
			for id in catalog:
				if catalog[id].trigger == "dirty_water": apply_condition(id)
func rest(seconds: float, context: Dictionary = {}) -> Dictionary:
	var ctx := context.duplicate()
	ctx.resting = true
	return tick(seconds, ctx)
func treat(kind: String) -> bool:
	match kind:
		"bandage": injury = maxf(0, injury - 35)
		"medicine": disease = maxf(0, disease - 40)
		_:
			if not kind in ["rest","warmth","tea"]: return false
	for id in conditions.keys():
		if catalog[id].treatment == kind:
			conditions[id].severity = maxf(0, conditions[id].severity - 0.65)
			if conditions[id].severity <= 0: conditions.erase(id)
	return true
func serialize() -> Dictionary:
	var result := {"version": 1, "conditions":conditions.duplicate(true), "condition_exposure":condition_exposure.duplicate()}
	for key in FIELDS: result[key] = get(key)
	return result
func validate(data: Dictionary) -> bool:
	if not validate_conditions(data.get("conditions", {}), data.get("condition_exposure", {})): return false
	if not (data.get("version") is int or data.get("version") is float) or data.version != 1: return false
	for key in FIELDS:
		var value = data.get(key)
		if not (value is float or value is int) or not is_finite(float(value)): return false
		if key == "body_temperature":
			if value < 25 or value > 43: return false
		elif value < 0 or value > (86400 if key == "cold_exposure" else 100): return false
	return true
func restore(data: Dictionary) -> bool:
	if not validate(data): return false
	for key in FIELDS: set(key, float(data[key]))
	conditions = data.get("conditions", {}).duplicate(true)
	condition_exposure = data.get("condition_exposure", {}).duplicate()
	return true

func _init() -> void:
	reload_definitions()
func reload_definitions() -> void:
	catalog.clear()
	for file in DirAccess.get_files_at("res://data/survival"):
		if not file.ends_with(".tres") or file.ends_with(".pending.tres"): continue
		var definition = ResourceLoader.load("res://data/survival/" + file, "", ResourceLoader.CACHE_MODE_IGNORE)
		if definition is Condition and definition.validate(): catalog[definition.id] = definition
func apply_condition(id: String) -> bool:
	if not catalog.has(id): return false
	var definition = catalog[id]
	if conditions.has(id):
		conditions[id].remaining = maxf(conditions[id].remaining, definition.duration)
		return true
	conditions[id] = {"remaining":definition.duration,"severity":definition.initial_severity,"elapsed":0.0}
	return true
func triggered(definition: Resource) -> bool:
	match definition.trigger:
		"cold": return body_temperature < definition.trigger_threshold
		"cold_exposure": return cold_exposure >= definition.trigger_threshold
		"injury": return injury >= definition.trigger_threshold
		"fatigue": return fatigue >= definition.trigger_threshold
		"dirty_water": return false
	return false
func tick_conditions(delta: float, context: Dictionary) -> float:
	for id in catalog:
		var definition = catalog[id]
		var exposure: float = condition_exposure.get(id,0.0)
		exposure = minf(86400, exposure + delta) if triggered(definition) else maxf(0, exposure - delta)
		condition_exposure[id] = exposure
		if definition.trigger != "dirty_water" and triggered(definition) and exposure >= definition.trigger_after and not conditions.has(id): apply_condition(id)
	var damage := 0.0
	for id in conditions.keys():
		var status: Dictionary = conditions[id]; var definition = catalog[id]
		status.remaining -= delta; status.elapsed = minf(86400, status.elapsed + delta)
		var recovering: bool = context.get("resting",false) and hunger < 80 and thirst < 80
		if definition.treatment == "warmth": recovering = body_temperature >= 36
		if recovering and not triggered(definition): status.severity = maxf(0, status.severity - definition.recovery_rate * delta)
		else: status.severity = minf(1, status.severity + definition.progression_rate * delta)
		damage += definition.damage_per_second * status.severity * delta
		if status.remaining <= 0 or status.severity <= 0: conditions.erase(id)
	# Disease remains the legacy burden indicator; conditions do not add a second copy.
	disease = maxf(disease, condition_disease())
	return damage
func condition_disease() -> float:
	var burden := 0.0
	for id in conditions:
		if catalog[id].trigger in ["cold_exposure","injury","dirty_water"]: burden = maxf(burden, conditions[id].severity * 100)
	return burden
func modifiers() -> Array:
	var result: Array = []
	for id in conditions:
		var modifier: Dictionary = catalog[id].modifiers.duplicate(true)
		for mode in modifier:
			for stat in modifier[mode]: modifier[mode][stat] *= conditions[id].severity
		result.append(modifier)
	return result
func status_labels() -> Array:
	var result: Array = []
	for id in conditions:
		var status: Dictionary = conditions[id]; var definition = catalog[id]
		result.append({"id":id,"title":definition.title,"stage":"Ağır" if status.severity >= 0.7 else ("Orta" if status.severity >= 0.4 else "Hafif"),"remaining":status.remaining,"severity":status.severity,"icon":definition.icon,"color":definition.vfx_color})
	return result
func validate_conditions(saved: Variant, exposure: Variant) -> bool:
	if not saved is Dictionary or not exposure is Dictionary or saved.size() > catalog.size() or exposure.size() > catalog.size(): return false
	for id in saved:
		if not catalog.has(id) or not saved[id] is Dictionary: return false
		for key in ["remaining","severity","elapsed"]:
			var value = saved[id].get(key)
			if not (value is int or value is float) or not is_finite(float(value)) or value < 0: return false
		if saved[id].remaining > 86400 or saved[id].severity > 1 or saved[id].elapsed > 86400: return false
	for id in exposure:
		var value = exposure[id]
		if not catalog.has(id) or not (value is int or value is float) or not is_finite(float(value)) or value < 0 or value > 86400: return false
	return true
