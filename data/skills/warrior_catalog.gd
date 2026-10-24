extends RefCounted
const Definition = preload("res://systems/skills/skill_definition.gd")
static func build() -> Dictionary:
	var rows := [
		["cleave", "Yarma", "blade", 1, "", 6, 2, [{"type":"attack", "power":1.5, "radius":85.0, "arc":100.0}]],
		["weapon_mastery", "Çelik Ustalığı", "blade", 2, "cleave", 0, 0, [], {"percent":{"physical_damage":0.08}}],
		["rend", "Kanayan Yara", "blade", 3, "cleave", 10, 4, [{"type":"attack", "power":0.8, "radius":85.0}, {"type":"bleed", "power":0.3, "duration":4.0, "radius":85.0}]],
		["lunge", "İleri Atıl", "blade", 4, "rend", 12, 5, [{"type":"dash", "distance":180.0}, {"type":"attack", "power":1.3, "radius":70.0}]],
		["execution", "İnfaz", "blade", 5, "rend", 16, 6, [{"type":"execute", "power":2.2, "radius":80.0, "threshold":0.3, "bonus":2.0}]],
		["whirlwind", "Çelik Kasırga", "blade", 6, "lunge", 22, 8, [{"type":"whirlwind", "power":0.65, "radius":135.0, "duration":2.0, "interval":0.4}]],
		["precision", "Keskin Göz", "blade", 7, "execution", 0, 0, [], {"flat":{"critical_chance":0.04, "critical_damage":0.15}}],
		["blade_storm", "Kılıç Fırtınası", "blade", 8, "whirlwind", 30, 14, [{"type":"whirlwind", "power":0.9, "radius":160.0, "duration":3.0, "interval":0.5}, {"type":"bleed", "power":0.4, "duration":5.0, "radius":160.0}]],
		["guard", "Demir Siper", "guardian", 1, "", 8, 8, [{"type":"shield", "power":25.0, "duration":5.0}]],
		["iron_skin", "Demir Ten", "guardian", 2, "guard", 0, 0, [], {"flat":{"armor":4.0}}],
		["shield_bash", "Kalkan Darbesi", "guardian", 3, "guard", 10, 5, [{"type":"attack", "power":0.8, "radius":75.0}, {"type":"stun", "duration":1.5, "radius":75.0}]],
		["fortify", "Tahkimat", "guardian", 4, "iron_skin", 14, 12, [{"type":"buff", "duration":6.0, "modifiers":{"flat":{"armor":12.0}, "percent":{"movement_speed":-0.2}}}]],
		["defiant_roar", "Meydan Oku", "guardian", 5, "shield_bash", 16, 10, [{"type":"weaken", "power":0.35, "duration":5.0, "radius":220.0}]],
		["second_wind", "İkinci Nefes", "guardian", 6, "fortify", 20, 16, [{"type":"heal", "power":35.0}]],
		["unbroken", "Yılmaz", "guardian", 7, "defiant_roar", 0, 0, [], {"percent":{"max_hp":0.1}, "flat":{"block_chance":0.03}}],
		["last_stand", "Son Direniş", "guardian", 8, "second_wind", 28, 24, [{"type":"shield", "power":60.0, "duration":8.0}, {"type":"heal", "power":20.0}]],
		["war_cry", "Savaş Narası", "warlord", 1, "", 8, 10, [{"type":"buff", "duration":5.0, "modifiers":{"percent":{"physical_damage":0.25}}}]],
		["vigor", "Dinçlik", "warlord", 2, "war_cry", 0, 0, [], {"flat":{"max_stamina":20.0, "max_mana":10.0}}],
		["stomp", "Yer Sarsıntısı", "warlord", 3, "war_cry", 12, 7, [{"type":"stun", "duration":1.0, "radius":150.0}, {"type":"attack", "power":0.6, "radius":150.0}]],
		["battle_march", "Savaş Yürüyüşü", "warlord", 4, "vigor", 10, 10, [{"type":"buff", "duration":6.0, "modifiers":{"percent":{"movement_speed":0.3, "attack_speed":0.15}}}]],
		["sunder", "Zırh Kıran", "warlord", 5, "stomp", 16, 8, [{"type":"attack", "power":1.1, "radius":90.0}, {"type":"vulnerable", "power":0.3, "duration":5.0, "radius":90.0}]],
		["rally", "Toparlan", "warlord", 6, "battle_march", 18, 14, [{"type":"heal", "power":18.0}, {"type":"stamina", "power":40.0}]],
		["resolve", "Çelik İrade", "warlord", 7, "sunder", 0, 0, [], {"flat":{"curse_resistance":0.12, "poison_resistance":0.12, "disease_resistance":0.12}}],
		["earthbreaker", "Yer Yaran", "warlord", 8, "rally", 30, 18, [{"type":"attack", "power":2.5, "radius":230.0}, {"type":"stun", "duration":2.0, "radius":230.0}, {"type":"knockback", "distance":100.0, "radius":230.0}]]
	]
	var result := {}
	for row in rows:
		var skill = Definition.new()
		skill.id = row[0]
		skill.title = row[1]
		skill.tree = row[2]
		skill.required_level = row[3]
		if row[4] != "": skill.prerequisites[row[4]] = 1
		skill.mana_cost = float(row[5])
		skill.cooldown = float(row[6])
		skill.effects.assign(row[7])
		skill.passive = row.size() > 8
		if skill.passive: skill.modifiers = row[8]
		skill.stamina_cost = 0.0 if skill.passive else 5.0
		skill.description = ", ".join(skill.modifiers.keys()) if skill.passive else ", ".join(skill.effects.map(func(e): return e.type))
		result[skill.id] = skill
	return result
