extends RefCounted
## Pure hit math. Callers provide random rolls, making every boundary testable.
static func _stat(stats: Dictionary,key: String,fallback: float = 0.0) -> float:
	var value: Variant = stats.get(key,fallback)
	return float(value) if (value is int or value is float) and is_finite(float(value)) else fallback
static func succeeds(chance: float,roll: float) -> bool:
	if not is_finite(chance) or not is_finite(roll): return false
	var bounded = clampf(chance,0,1)
	return bounded > 0 and (bounded >= 1 or clampf(roll,0,1) < bounded)
static func attack(amount: float,stats: Dictionary,roll: float) -> Dictionary:
	var damage = maxf(0,amount) if is_finite(amount) else 0.0
	var critical = damage > 0 and succeeds(_stat(stats,"critical_chance"),roll)
	if critical: damage *= maxf(1,_stat(stats,"critical_damage",1.5))
	return {"damage":damage,"critical":critical}
static func defend(amount: float,stats: Dictionary,element: String,dodge_roll: float,block_roll: float) -> Dictionary:
	var damage = maxf(0,amount) if is_finite(amount) else 0.0
	if element == "true" or damage <= 0: return {"damage":damage,"dodged":false,"blocked":false}
	if succeeds(_stat(stats,"dodge"),dodge_roll): return {"damage":0.0,"dodged":true,"blocked":false}
	var blocked = element == "physical" and succeeds(_stat(stats,"block_chance"),block_roll)
	if element == "physical":
		if blocked: damage *= 0.5
		damage *= 100.0 / (100.0 + maxf(0,_stat(stats,"armor")))
	else:
		var resistance = "curse" if element in ["bone","shadow","blood"] else element
		damage *= 1.0 - clampf(_stat(stats,resistance + "_resistance"),0,0.75)
	return {"damage":damage,"dodged":false,"blocked":blocked}
