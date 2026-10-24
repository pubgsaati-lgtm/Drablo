extends RefCounted

signal changed
const Item = preload("res://systems/inventory/item_definition.gd")
const CLASS = preload("res://data/classes/warrior.tres")
const ITEMS = {
	"rust_sword": preload("res://data/items/rust_sword.tres"),
	"iron_sword": preload("res://data/items/iron_sword.tres"),
	"ember_sword": preload("res://data/items/ember_sword.tres"),
	"potion": preload("res://data/items/potion.tres")
}
var character_name := "Gezgin"
var level := 1
var xp := 0
var stat_points := 0
var strength := 10
var hp := 100.0
var mana := 60.0
var gold := 0
var inventory: Array = []
var equipment := "rust_sword"
var location := Vector2.ZERO
var defeated: Array = []
var ground_loot: Array = []

func new_character(value: String) -> void:
	character_name = value.strip_edges().left(24)
	if character_name.is_empty():
		character_name = "Gezgin"
	level = 1
	xp = 0
	stat_points = 0
	strength = 10
	hp = CLASS.base_hp
	mana = CLASS.base_mana
	gold = 0
	inventory = []
	equipment = CLASS.starting_weapon
	location = Vector2.ZERO
	defeated = []
	ground_loot = []
	changed.emit()

func max_hp() -> float:
	return CLASS.base_hp + (level - 1) * 12.0

func damage() -> float:
	return ITEMS[equipment].power + strength * 0.6

func xp_needed() -> int:
	return level * 100

func add_xp(amount: int) -> void:
	xp += maxi(amount, 0)
	while level < 100 and xp >= xp_needed():
		xp -= xp_needed()
		level += 1
		stat_points += 3
		hp = max_hp()
	changed.emit()

func spend_strength() -> bool:
	if stat_points <= 0:
		return false
	stat_points -= 1
	strength += 1
	changed.emit()
	return true

func add_item(id: String) -> bool:
	if inventory.size() >= 40 or not ITEMS.has(id):
		return false
	inventory.append(id)
	changed.emit()
	return true

func equip(index: int) -> bool:
	if index < 0 or index >= inventory.size() or ITEMS[inventory[index]].kind != "weapon":
		return false
	var previous := equipment
	equipment = inventory[index]
	inventory[index] = previous
	changed.emit()
	return true

func consume(index: int) -> bool:
	if index < 0 or index >= inventory.size() or ITEMS[inventory[index]].kind != "consumable" or hp >= max_hp():
		return false
	hp = minf(max_hp(), hp + ITEMS[inventory[index]].power)
	inventory.remove_at(index)
	changed.emit()
	return true

func to_dict() -> Dictionary:
	return {"version": 1, "class_id": "warrior", "name": character_name,
		"level": level, "xp": xp, "stat_points": stat_points, "strength": strength,
		"hp": hp, "mana": mana, "gold": gold, "inventory": inventory.duplicate(),
		"equipment": equipment, "position": [location.x, location.y],
		"defeated": defeated.duplicate(), "ground_loot": ground_loot.duplicate(true)}

func restore(data: Dictionary) -> bool:
	if not valid(data):
		return false
	character_name = data.name
	level = int(data.level)
	xp = int(data.xp)
	stat_points = int(data.stat_points)
	strength = int(data.strength)
	hp = float(data.hp)
	mana = float(data.mana)
	gold = int(data.gold)
	inventory = data.inventory.duplicate()
	equipment = data.equipment
	location = Vector2(data.position[0], data.position[1])
	defeated = data.defeated.duplicate()
	ground_loot = data.ground_loot.duplicate(true)
	changed.emit()
	return true

static func number(value: Variant, low: float, high: float) -> bool:
	return (value is float or value is int) and is_finite(float(value)) and value >= low and value <= high

static func valid(data: Dictionary) -> bool:
	for key in ["version", "class_id", "name", "level", "xp", "stat_points", "strength", "hp", "mana", "gold", "inventory", "equipment", "position", "defeated", "ground_loot"]:
		if not data.has(key):
			return false
	if data.version != 1 or data.class_id != "warrior" or not data.name is String or data.name.is_empty() or data.name.length() > 24:
		return false
	for key in ["level", "xp", "stat_points", "strength", "gold"]:
		if not number(data[key], 0, 10000000) or float(data[key]) != floor(float(data[key])):
			return false
	if not number(data.level, 1, 100) or not number(data.hp, 0, 100 + (data.level - 1) * 12) or not number(data.mana, 0, 60):
		return false
	if not data.inventory is Array or data.inventory.size() > 40 or not data.equipment is String or not ITEMS.has(data.equipment) or ITEMS[data.equipment].kind != "weapon":
		return false
	for id in data.inventory:
		if not id is String or not ITEMS.has(id):
			return false
	if not data.position is Array or data.position.size() != 2:
		return false
	for coordinate in data.position:
		if not number(coordinate, -1800, 1800):
			return false
	if not data.defeated is Array or data.defeated.size() > 64 or not data.ground_loot is Array or data.ground_loot.size() > 128:
		return false
	for id in data.defeated:
		if not id is String:
			return false
	for loot in data.ground_loot:
		if not loot is Dictionary or not loot.has_all(["item", "x", "y"]) or not loot.item is String or not ITEMS.has(loot.item):
			return false
		if not number(loot.x, -1800, 1800) or not number(loot.y, -1800, 1800):
			return false
	return true
