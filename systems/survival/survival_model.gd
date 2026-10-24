extends RefCounted
## tick uses seconds; context: temperature C, precipitation/wind/fire/insulation 0..1,
## indoors/resting booleans, indoor_temperature C. Returned damage is total for tick.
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
			cold_exposure += dt
		else: cold_exposure = maxf(0, cold_exposure - dt * 2)
		if cold_exposure > rules.disease_exposure_seconds: disease = minf(100, disease + rules.disease_rate * dt)
		if context.get("resting", false) and body_temperature > 36 and body_temperature < 38 and hunger < 70 and thirst < 70:
			disease = maxf(0, disease - dt * 0.006)
		var rate := maxf(rules.cold_threshold - body_temperature, 0) * 0.12 + maxf(body_temperature - rules.heat_threshold, 0) * 0.15
		rate += maxf(hunger - rules.critical_need, 0) * 0.004 + maxf(thirst - rules.critical_need, 0) * 0.009 + injury * 0.001 + disease * 0.0005
		damage += rate * dt
	return effects(damage)
func effects(damage: float = 0.0) -> Dictionary:
	var thermal := maxf(rules.cold_threshold - body_temperature, 0) + maxf(body_temperature - rules.heat_threshold, 0)
	return {"damage": damage, "speed_multiplier": clampf(1 - fatigue * 0.003 - injury * 0.004 - thermal * 0.06, 0.25, 1), "attack_multiplier": clampf(1 - fatigue * 0.004 - disease * 0.002, 0.35, 1), "stamina_multiplier": clampf(1 - thirst * 0.005, 0.3, 1), "hypothermia": body_temperature < rules.cold_threshold, "hyperthermia": body_temperature > rules.heat_threshold}
func eat(amount: float = 30) -> void:
	if is_finite(amount): hunger = maxf(0, hunger - maxf(amount, 0))
func drink(amount: float = 40, clean: bool = true) -> void:
	if is_finite(amount) and amount > 0:
		thirst = maxf(0, thirst - amount)
		if not clean: disease = minf(100, disease + 15)
func rest(seconds: float, context: Dictionary = {}) -> Dictionary:
	var ctx := context.duplicate()
	ctx.resting = true
	return tick(seconds, ctx)
func treat(kind: String) -> bool:
	match kind:
		"bandage": injury = maxf(0, injury - 35)
		"medicine": disease = maxf(0, disease - 40)
		_: return false
	return true
func serialize() -> Dictionary:
	var result := {"version": 1}
	for key in FIELDS: result[key] = get(key)
	return result
func validate(data: Dictionary) -> bool:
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
	return true
