extends RefCounted

signal changed
const Grid = preload("res://systems/inventory/grid_inventory.gd")
const Stats = preload("res://systems/attributes/stat_calculator.gd")
const Skills = preload("res://systems/skills/skill_book.gd")
const Survival = preload("res://systems/survival/survival_model.gd")
const Weather = preload("res://systems/weather/weather_model.gd")
const Party = preload("res://systems/party/party_state.gd")
var ITEMS: Dictionary = {}
var definitions: Dictionary = {}
var bag: RefCounted
var stash: RefCounted
var skills = Skills.new()
var survival = Survival.new()
var weather = Weather.new()
var party = Party.new()
var temporary_modifiers: Array = []
var attributes: Dictionary = {}
var character_name := "Gezgin"
var class_id := "warrior"
var level := 1
var xp := 0
var stat_points := 0
var skill_points := 1
var strength: int:
	get: return int(attributes.get("strength", 10))
	set(value): attributes.strength = value
var hp := 100.0
var mana := 60.0
var stamina := 100.0
var gold := 0
var location := Vector2.ZERO
var defeated: Array = []
var ground_loot: Array = []
var quest_flags: Dictionary = {}
var camp: Dictionary = {"x": 0.0, "y": 0.0, "fuel": 0.0}
var hotbar: Array = ["cleave", "guard", "war_cry", "", "", "", "", "", ""]
var inventory: Array:
	get:
		var result: Array = []
		for id in bag_ids(): result.append(bag.items[id].definition_id)
		return result
var equipment: String:
	get:
		var id: String = bag.equipment.main_hand
		return bag.items[id].definition_id if not id.is_empty() else "unarmed"

func _init() -> void:
	for file in DirAccess.get_files_at("res://data/items"):
		if file.ends_with(".tres"):
			var item = load("res://data/items/" + file)
			if item != null and not item.id.is_empty(): ITEMS[item.id] = item
	for id in ITEMS:
		var item = ITEMS[id]
		definitions[id] = {"width": item.width, "height": item.height, "max_stack": item.max_stack, "slots": item.slots if not item.slots.is_empty() else (["main_hand"] if item.kind == "weapon" else [])}
	bag = Grid.new(definitions)
	stash = Grid.new(definitions, 10, 8)
	for key in Stats.ATTRIBUTES: attributes[key] = 10

func new_character(value: String, chosen_class: String = "warrior") -> void:
	character_name = value.strip_edges().left(24)
	if character_name.is_empty(): character_name = "Gezgin"
	class_id = chosen_class if chosen_class in ["warrior", "necromancer", "hunter"] else "warrior"
	level = 1; xp = 0; stat_points = 0; skill_points = 1
	for key in Stats.ATTRIBUTES: attributes[key] = 10
	bag = Grid.new(definitions); stash = Grid.new(definitions, 10, 8)
	var sword: String = bag.add_item({"warrior": "rust_sword", "necromancer": "bone_staff", "hunter": "hunting_bow"}[class_id])
	bag.equip(sword, "main_hand")
	skills = Skills.new(class_id); survival = Survival.new(); weather = Weather.new(); party = Party.new()
	temporary_modifiers = []
	hp = max_hp(); mana = max_mana(); stamina = stats().max_stamina; gold = 0
	location = Vector2.ZERO; defeated = []; ground_loot = []; quest_flags = {}
	camp = {"x": 0.0, "y": 0.0, "fuel": 0.0}
	hotbar = ["cleave", "guard", "war_cry", "", "", "", "", "", ""]
	if class_id == "necromancer": hotbar = ["bone_shard", "raise_servant", "frailty", "", "", "", "", "", ""]
	if class_id == "hunter": hotbar = ["aimed_shot", "snare_trap", "pack_command", "", "", "", "", "", ""]
	changed.emit()

func bag_ids() -> Array:
	var ids: Array = []
	for id in bag.items:
		if bag.items[id].location == "bag": ids.append(id)
	ids.sort_custom(func(a, b): return bag.items[a].y * 10 + bag.items[a].x < bag.items[b].y * 10 + bag.items[b].x)
	return ids

func stats() -> Dictionary:
	var modifiers: Array = skills.passive_modifiers() + temporary_modifiers
	for slot in bag.equipment:
		var id: String = bag.equipment[slot]
		if not id.is_empty():
			modifiers.append(ITEMS[bag.items[id].definition_id].modifiers)
			for affix in bag.items[id].affixes:
				if not affix is Dictionary: continue
				var safe_modifier := {}
				for mode in ["flat", "percent"]:
					if not affix.get(mode) is Dictionary: continue
					var values := {}
					for stat in affix[mode]:
						var value: Variant = affix[mode][stat]
						if stat is String and (value is int or value is float) and is_finite(float(value)):
							values[stat] = float(value)
					safe_modifier[mode] = values
				modifiers.append(safe_modifier)
	return Stats.calculate(attributes, level, modifiers, ITEMS[equipment].power)
func derived_stats() -> Dictionary: return stats()
func max_hp() -> float: return stats().max_hp
func max_mana() -> float: return stats().max_mana
func damage() -> float:
	return (stats().magical_damage + ITEMS[equipment].power if class_id == "necromancer" else stats().physical_damage) * survival.effects().attack_multiplier
func xp_needed() -> int: return level * 100

func add_xp(amount: int) -> void:
	xp += maxi(amount, 0)
	while level < 100 and xp >= xp_needed():
		xp -= xp_needed(); level += 1; stat_points += 3; skill_points += 1
		hp = max_hp()
	changed.emit()
func spend_attribute(key: String) -> bool:
	if stat_points <= 0 or not attributes.has(key): return false
	stat_points -= 1; attributes[key] += 1
	changed.emit()
	return true
func spend_strength() -> bool: return spend_attribute("strength")
func learn_skill(id: String) -> bool:
	var result: Dictionary = skills.learn(id, level, skill_points)
	if not result.ok: return false
	skill_points -= result.cost
	changed.emit()
	return true
func respec() -> void:
	skill_points += skills.respec()
	hp = minf(hp, max_hp()); mana = minf(mana, max_mana())
	changed.emit()

func add_item(id: String) -> bool:
	if not ITEMS.has(id): return false
	var added: String = bag.add_item(id)
	if added.is_empty(): return false
	changed.emit()
	return true
func equip(index: int) -> bool:
	var ids := bag_ids()
	if index < 0 or index >= ids.size(): return false
	return equip_instance(ids[index])
func equip_instance(id: String) -> bool:
	if not bag.items.has(id): return false
	var slots: Array = definitions[bag.items[id].definition_id].slots
	if slots.is_empty() or not bag.equip(id, slots[0]): return false
	hp = minf(hp, max_hp()); mana = minf(mana, max_mana()); stamina = minf(stamina, stats().max_stamina)
	changed.emit()
	return true
func unequip_slot(slot: String) -> bool:
	if not bag.unequip(slot): return false
	hp = minf(hp, max_hp())
	mana = minf(mana, max_mana())
	stamina = minf(stamina, stats().max_stamina)
	changed.emit()
	return true
func consume(index: int) -> bool:
	var ids := bag_ids()
	return consume_instance(ids[index]) if index >= 0 and index < ids.size() else false
func consume_instance(id: String) -> bool:
	if not bag.items.has(id) or bag.items[id].locked: return false
	var item = ITEMS[bag.items[id].definition_id]
	if item.kind != "consumable": return false
	match item.use_effect:
		"heal":
			if hp >= max_hp(): return false
			hp = minf(max_hp(), hp + item.power)
		"food": survival.eat(item.power)
		"water": survival.drink(item.power)
		"bandage", "medicine": survival.treat(item.use_effect)
		_: return false
	bag.items[id].quantity -= 1
	if bag.items[id].quantity <= 0: bag.items.erase(id)
	changed.emit()
	return true
func remove_material(definition: String, quantity: int = 1) -> bool:
	if quantity <= 0: return false
	var count := 0
	for id in bag_ids():
		if bag.items[id].definition_id == definition and not bag.items[id].locked: count += bag.items[id].quantity
	if count < quantity: return false
	for id in bag_ids():
		if bag.items[id].definition_id != definition or bag.items[id].locked: continue
		var take := mini(quantity, bag.items[id].quantity)
		bag.items[id].quantity -= take; quantity -= take
		if bag.items[id].quantity <= 0: bag.items.erase(id)
		if quantity <= 0: break
	changed.emit()
	return true

func to_dict() -> Dictionary:
	return {"version": 2, "class_id": class_id, "name": character_name, "level": level,
		"xp": xp, "stat_points": stat_points, "skill_points": skill_points, "strength": strength,
		"attributes": attributes.duplicate(), "skills": skills.to_dict(), "hotbar": hotbar.duplicate(),
		"hp": hp, "mana": mana, "stamina": stamina, "gold": gold,
		"inventory": inventory, "equipment": equipment, "bag": bag.serialize(), "stash": stash.serialize(),
		"position": [location.x, location.y], "defeated": defeated.duplicate(), "ground_loot": ground_loot.duplicate(true),
		"survival": survival.serialize(), "weather": weather.serialize(), "party": party.to_dict(),
		"camp": camp.duplicate(), "quest_flags": quest_flags.duplicate(true)}
func restore(data: Dictionary) -> bool:
	var staged = get_script().new()
	if not staged.apply_snapshot(data): return false
	for key in ["character_name", "class_id", "level", "xp", "stat_points", "skill_points", "attributes", "skills", "hotbar", "hp", "mana", "stamina", "gold", "bag", "stash", "location", "defeated", "ground_loot", "survival", "weather", "party", "camp", "quest_flags"]:
		set(key, staged.get(key))
	temporary_modifiers.clear()
	changed.emit()
	return true
func valid(data: Dictionary) -> bool:
	return get_script().new().apply_snapshot(data)
static func number(value: Variant, low: float, high: float) -> bool:
	return (value is float or value is int) and is_finite(float(value)) and value >= low and value <= high
func apply_snapshot(data: Dictionary) -> bool:
	if not data.has_all(["version", "class_id", "name", "level", "xp", "stat_points", "strength", "hp", "mana", "gold", "inventory", "equipment", "position", "defeated", "ground_loot"]): return false
	if not number(data.version, 1, 2) or (data.version != 1 and data.version != 2) or not data.class_id in ["warrior", "necromancer", "hunter"] or not data.name is String or data.name.is_empty() or data.name.length() > 24: return false
	for key in ["level", "xp", "stat_points", "strength", "gold"]:
		if not number(data[key], 0, 10000000) or data[key] != floor(float(data[key])): return false
	if not number(data.level, 1, 100) or not number(data.hp, 0, 100000) or not number(data.mana, 0, 100000): return false
	if not data.inventory is Array or data.inventory.size() > 40 or not data.equipment is String or not ITEMS.has(data.equipment): return false
	if not data.position is Array or data.position.size() != 2: return false
	for value in data.position:
		if not number(value, -1800, 1800): return false
	if not data.defeated is Array or data.defeated.size() > 1000 or not data.ground_loot is Array or data.ground_loot.size() > 128: return false
	for id in data.defeated:
		if not id is String: return false
	for loot in data.ground_loot:
		if not loot is Dictionary or not loot.has_all(["item", "x", "y"]) or not loot.item is String or not ITEMS.has(loot.item): return false
		if not number(loot.x, -1800, 1800) or not number(loot.y, -1800, 1800): return false
	new_character(data.name, data.class_id)
	level = int(data.level); xp = int(data.xp); stat_points = int(data.stat_points); strength = int(data.strength)
	hp = float(data.hp); mana = float(data.mana); gold = int(data.gold)
	location = Vector2(data.position[0], data.position[1]); defeated = data.defeated.duplicate(); ground_loot = data.ground_loot.duplicate(true)
	if data.version == 1:
		bag = Grid.new(definitions)
		var weapon: String = bag.add_item(data.equipment)
		if weapon.is_empty() or not bag.equip(weapon, "main_hand"): return false
		for id in data.inventory:
			if not id is String or not add_item(id): return false
		skill_points = level
	else:
		if not data.has_all(["bag", "stash", "attributes", "skills", "skill_points", "hotbar", "stamina", "survival", "weather", "party", "camp", "quest_flags"]): return false
		if not data.attributes is Dictionary: return false
		for key in Stats.ATTRIBUTES:
			if not number(data.attributes.get(key), 0, 10000) or data.attributes[key] != floor(float(data.attributes[key])): return false
		if not number(data.skill_points, 0, 100) or data.skill_points != floor(float(data.skill_points)) or not number(data.stamina, 0, 100000): return false
		if not data.hotbar is Array or data.hotbar.size() != 9: return false
		for id in data.hotbar:
			if not id is String or (not id.is_empty() and not skills.catalog.has(id)): return false
		for key in ["skills", "survival", "weather", "party", "camp", "quest_flags"]:
			if not data[key] is Dictionary: return false
		if not valid_quest_flags(data.quest_flags): return false
		if not bag.restore(data.bag) or not stash.restore(data.stash): return false
		for id in stash.items:
			if bag.items.has(id): return false
		if not skills.restore(data.skills, level, level) or skills.spent_points() + int(data.skill_points) != level: return false
		if not survival.restore(data.survival) or not weather.restore(data.weather) or not party.restore(data.party): return false
		if not data.camp.has_all(["x", "y", "fuel"]) or not number(data.camp.x, -1800, 1800) or not number(data.camp.y, -1800, 1800) or not number(data.camp.fuel, 0, 10000): return false
		for key in Stats.ATTRIBUTES: attributes[key] = int(data.attributes[key])
		skill_points = int(data.skill_points); stamina = float(data.stamina)
		hotbar = data.hotbar.duplicate(); camp = data.camp.duplicate(); quest_flags = data.quest_flags.duplicate(true)
	var ground_ids := {}
	for loot in ground_loot:
		if not loot.has("instance"): continue
		if not loot.instance is Dictionary: return false
		var instance := normalized_instance(loot.instance)
		if instance.is_empty() or instance.definition_id != loot.item: return false
		if ground_ids.has(instance.id) or bag.items.has(instance.id) or stash.items.has(instance.id): return false
		ground_ids[instance.id] = true
		loot.instance = instance
	hp = minf(hp, max_hp()); mana = minf(mana, max_mana()); stamina = minf(stamina, stats().max_stamina)
	return true

static func valid_quest_flags(flags: Dictionary) -> bool:
	if flags.has("wolf_trust") and not number(flags.wolf_trust, 0, 105): return false
	if flags.has("corpses"):
		if not flags.corpses is Dictionary or flags.corpses.size() > 1000: return false
		for id in flags.corpses:
			var coordinates: Variant = flags.corpses[id]
			if not id is String or not coordinates is Array or coordinates.size() != 2: return false
			for value in coordinates:
				if not number(value, -1800, 1800): return false
	if flags.has("map_cells"):
		if not flags.map_cells is Dictionary or flags.map_cells.size() > 1000: return false
		for key in flags.map_cells:
			if not key is String or not flags.map_cells[key] is bool: return false
	if flags.has("journal"):
		if not flags.journal is Dictionary: return false
		for key in ["events", "claimed", "clues", "unlocked", "opened"]:
			if not flags.journal.get(key, {}) is Dictionary: return false
		for kind in flags.journal.get("events", {}):
			if not kind is String or not flags.journal.events[kind] is Dictionary: return false
	return true



# Validate an item independently of its old bag/equipment coordinates.
func normalized_instance(instance: Dictionary) -> Dictionary:
	var candidate: Dictionary = instance.duplicate(true)
	candidate.location = "bag"
	candidate.x = 0
	candidate.y = 0
	var validator = Grid.new(definitions)
	if not validator.restore({"version":1,"width":10,"height":4,"items":[candidate]}): return {}
	return validator.items[candidate.id].duplicate(true)

func add_instance(instance: Dictionary) -> bool:
	var candidate := normalized_instance(instance)
	if candidate.is_empty() or bag.items.has(candidate.id) or stash.items.has(candidate.id): return false
	var position_in_bag: Vector2i = bag._space(candidate)
	if position_in_bag.x < 0: return false
	candidate.x = position_in_bag.x
	candidate.y = position_in_bag.y
	bag.items[candidate.id] = candidate
	changed.emit()
	return true
