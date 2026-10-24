extends RefCounted
const ATTRIBUTES := ["strength", "dexterity", "vitality", "intelligence", "wisdom", "willpower", "endurance", "luck"]
const RESISTANCES := ["fire_resistance", "cold_resistance", "lightning_resistance", "poison_resistance", "curse_resistance", "disease_resistance"]
# Modifiers from gear, skills and conditions all use {flat: {stat: amount}, percent: {stat: fraction}}.
static func calculate(attributes: Dictionary = {}, level: int = 1, modifiers: Array = [], weapon_power: float = 4.0) -> Dictionary:
	var a: Dictionary = {}
	for key in ATTRIBUTES:
		a[key] = maxf(0.0, float(attributes.get(key, 10.0)))
	var stats := {
		"max_hp": 50.0 + a.vitality * 5 + maxi(level - 1, 0) * 12,
		"max_mana": 20.0 + a.intelligence * 3 + a.wisdom,
		"max_stamina": 50.0 + a.endurance * 5,
		"physical_damage": weapon_power + a.strength * 0.6,
		"magical_damage": a.intelligence * 0.8 + a.willpower * 0.2,
		"armor": a.endurance * 0.4,
		"block_chance": a.endurance * 0.002,
		"critical_chance": a.dexterity * 0.002 + a.luck * 0.001,
		"critical_damage": 1.5 + a.luck * 0.005,
		"attack_speed": 1.0 + a.dexterity * 0.005,
		"casting_speed": 1.0 + a.wisdom * 0.005,
		"movement_speed": 190.0 + a.dexterity,
		"dodge": a.dexterity * 0.002,
		"life_steal": 0.0,
		"mana_steal": 0.0,
		"armor_penetration": 0.0,
		"fire_resistance": a.willpower * 0.002,
		"cold_resistance": a.endurance * 0.002,
		"lightning_resistance": a.wisdom * 0.002,
		"poison_resistance": a.vitality * 0.002,
		"curse_resistance": a.willpower * 0.003,
		"disease_resistance": a.vitality * 0.003}
	for key in stats:
		var flat := 0.0
		var percent := 0.0
		for modifier in modifiers:
			flat += float(modifier.get("flat", {}).get(key, 0.0))
			percent += float(modifier.get("percent", {}).get(key, 0.0))
		stats[key] = maxf(0.0, (float(stats[key]) + flat) * (1.0 + percent))
	for key in RESISTANCES + ["block_chance", "critical_chance", "dodge", "life_steal", "mana_steal", "armor_penetration"]:
		stats[key] = clampf(stats[key], 0.0, 0.75)
	stats.max_hp = maxf(1.0, stats.max_hp)
	return stats
