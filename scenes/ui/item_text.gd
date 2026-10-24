extends RefCounted

const COLORS = [Color("c7c1b5"), Color("70b0ff"), Color("be78ed"), Color("e7ce64"), Color("ef525b")]
const RARITIES = ["Sıradan", "Nadir", "Epik", "Efsanevi", "Mitik"]
const STATS = {"physical_damage":"Fiziksel hasar", "magical_damage":"Büyü hasarı", "armor":"Zırh", "max_hp":"Azami can", "max_mana":"Azami mana", "max_stamina":"Azami dayanma", "critical_chance":"Kritik şansı", "critical_damage":"Kritik hasarı", "movement_speed":"Hareket hızı", "attack_speed":"Saldırı hızı", "cold_resistance":"Soğuk direnci", "fire_resistance":"Ateş direnci", "poison_resistance":"Zehir direnci", "curse_resistance":"Lanet direnci", "disease_resistance":"Hastalık direnci", "block_chance":"Blok şansı", "dodge_chance":"Kaçınma şansı"}

static func rarity(item: Dictionary, fallback: int = 0) -> int:
	return clampi(int(item.get("rarity", fallback)), 0, 4)

static func describe(item: Dictionary, definition: Resource) -> String:
	var lines: Array[String] = [definition.title, RARITIES[rarity(item, definition.rarity)], "Güç: %.0f · Dayanıklılık: %.0f" % [definition.power, item.durability]]
	lines.append('Eşya seviyesi: %d · Gerekli seviye: %d' % [item.get('item_level',1),definition.required_level])
	if definition.unique_effect=='emberwake': lines.append('Eşsiz: Kor izi — isabet edilen hedef yanar.')
	if definition.unique_effect=='storm_echo': lines.append('Eşsiz: Fırtına yankısı — yakındaki düşmana yıldırım sıçrar.')
	for skill in definition.skill_bonuses: lines.append('Yetenek +%d: %s (öğrenilmiş olmalı)' % [definition.skill_bonuses[skill],skill])
	for affix in item.get("affixes", []):
		if not affix is Dictionary: continue
		if affix.has("title"): lines.append(str(affix.title))
		if affix.get("proc") == "emberwake": lines.append("Kor izi: isabetler hedefi yakar.")
		if affix.get("proc") == "storm_echo": lines.append("Fırtına yankısı: yakındaki düşmana yıldırım sıçrar.")
		for mode in ["flat", "percent"]:
			if not affix.get(mode) is Dictionary: continue
			for stat in affix[mode]:
				var value: Variant = affix[mode][stat]
				if not (value is float or value is int): continue
				lines.append(("%s: %+.0f%%" % [STATS.get(stat, stat), value * 100]) if mode == "percent" else ("%s: %+.1f" % [STATS.get(stat, stat), value]))
	if definition.set_id == "pilgrim": lines.append("Gezgin seti · 2: soğuk direnci, dayanma, hız · 3: can, hastalık direnci")
	if not definition.curse_modifiers.is_empty() and not item.affixes.any(func(a): return a is Dictionary and a.get('id') == 'purified'):
		lines.append('Lanetli · Mühür bilgisiyle arındırılabilir.')
		for mode in definition.curse_modifiers:
			for stat in definition.curse_modifiers[mode]:
				var amount=float(definition.curse_modifiers[mode][stat])
				lines.append(('%s: %+.0f%%' % [STATS.get(stat,stat),amount*100]) if mode=='percent' else ('%s: %+.1f' % [STATS.get(stat,stat),amount]))
	if not definition.required_classes.is_empty(): lines.append("Sınıflar: " + ', '.join(definition.required_classes))
	lines.append("Kilitli" if item.locked else "Sürükle: taşı · Sağ tık: kullan/kuşan")
	return "\n".join(lines)
