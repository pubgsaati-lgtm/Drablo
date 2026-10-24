extends RefCounted

const COLORS = [Color("c7c1b5"), Color("70b0ff"), Color("be78ed"), Color("e7ce64"), Color("ef525b")]
const RARITIES = ["Sıradan", "Nadir", "Epik", "Efsanevi", "Mitik"]
const STATS = {"physical_damage":"Fiziksel hasar", "magical_damage":"Büyü hasarı", "armor":"Zırh", "max_hp":"Azami can", "max_mana":"Azami mana", "max_stamina":"Azami dayanma", "critical_chance":"Kritik şansı", "critical_damage":"Kritik hasarı", "movement_speed":"Hareket hızı", "attack_speed":"Saldırı hızı", "cold_resistance":"Soğuk direnci", "fire_resistance":"Ateş direnci", "poison_resistance":"Zehir direnci", "curse_resistance":"Lanet direnci", "disease_resistance":"Hastalık direnci", "block_chance":"Blok şansı", "dodge_chance":"Kaçınma şansı"}

static func rarity(item: Dictionary, fallback: int = 0) -> int:
	return clampi(int(item.get("rarity", fallback)), 0, 4)

static func describe(item: Dictionary, definition: Resource) -> String:
	var lines: Array[String] = [definition.title, RARITIES[rarity(item, definition.rarity)], "Güç: %.0f · Dayanıklılık: %.0f" % [definition.power, item.durability]]
	for affix in item.get("affixes", []):
		if not affix is Dictionary: continue
		for mode in ["flat", "percent"]:
			if not affix.get(mode) is Dictionary: continue
			for stat in affix[mode]:
				var value: Variant = affix[mode][stat]
				if not (value is float or value is int): continue
				lines.append(("%s: %+.0f%%" % [STATS.get(stat, stat), value * 100]) if mode == "percent" else ("%s: %+.1f" % [STATS.get(stat, stat), value]))
	lines.append("Kilitli" if item.locked else "Sürükle: taşı · Sağ tık: kullan/kuşan")
	return "\n".join(lines)
