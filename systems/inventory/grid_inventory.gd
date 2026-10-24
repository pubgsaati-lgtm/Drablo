extends RefCounted
## Transactional grid inventory. Definitions: width, height, max_stack, slots.
const SLOTS = ["head", "shoulders", "chest", "hands", "waist", "legs", "feet", "neck", "ring_left", "ring_right", "main_hand", "off_hand", "relic", "cloak"]
var definitions: Dictionary
var width: int
var height: int
var items: Dictionary = {}
var equipment: Dictionary = {}

func _init(defs: Dictionary = {}, columns: int = 10, rows: int = 4):
	definitions = defs.duplicate(true)
	width = columns
	height = rows
	for slot in SLOTS:
		equipment[slot] = ""

func dimensions(item: Dictionary) -> Vector2i:
	var d: Dictionary = definitions.get(item.definition_id, {})
	return Vector2i(int(d.get("height", 1)), int(d.get("width", 1))) if item.get("rotated", false) else Vector2i(int(d.get("width", 1)), int(d.get("height", 1)))

func can_place(item: Dictionary, x: int, y: int, ignore_id: String = "") -> bool:
	var size = dimensions(item)
	if size.x < 1 or size.y < 1 or x < 0 or y < 0 or x + size.x > width or y + size.y > height:
		return false
	var rect = Rect2i(Vector2i(x, y), size)
	for id in items:
		var other: Dictionary = items[id]
		if id != ignore_id and other.location == "bag" and rect.intersects(Rect2i(Vector2i(other.x, other.y), dimensions(other))):
			return false
	return true

func _space(item: Dictionary, ignore_id: String = "") -> Vector2i:
	for y in range(height):
		for x in range(width):
			if can_place(item, x, y, ignore_id):
				return Vector2i(x, y)
	return Vector2i(-1, -1)

func add_item(definition_id: String, quantity: int = 1, affixes: Array = [], durability: float = 100.0) -> String:
	if not definitions.has(definition_id) or quantity < 1 or quantity > int(definitions[definition_id].get("max_stack", 1)) or not is_finite(durability) or durability < 0:
		return ""
	var id = Crypto.new().generate_random_bytes(16).hex_encode()
	var item = {"id": id, "definition_id":definition_id, "quantity":quantity, "affixes":affixes.duplicate(true), "durability":durability, "locked":false, "rotated":false, "location":"bag", "x":0, "y":0}
	var pos = _space(item)
	if pos.x < 0:
		return ""
	item.x = pos.x
	item.y = pos.y
	items[id] = item
	return id

func move_item(id: String, x: int, y: int, rotated: bool = false) -> bool:
	if not items.has(id) or items[id].locked or items[id].location != "bag":
		return false
	var candidate: Dictionary = items[id].duplicate(true)
	candidate.rotated = rotated
	if not can_place(candidate, x, y, id):
		return false
	candidate.x = x
	candidate.y = y
	items[id] = candidate
	return true

func set_locked(id: String, value: bool) -> bool:
	if not items.has(id):
		return false
	items[id].locked = value
	return true

func split_stack(id: String, quantity: int) -> String:
	if not items.has(id) or items[id].locked or items[id].location != "bag" or quantity < 1 or quantity >= items[id].quantity:
		return ""
	var original: Dictionary = items[id]
	var new_id = add_item(original.definition_id, quantity, original.affixes, original.durability)
	if not new_id.is_empty():
		original.quantity -= quantity
	return new_id

func merge_stacks(source_id: String, target_id: String) -> bool:
	if source_id == target_id or not items.has(source_id) or not items.has(target_id):
		return false
	var source: Dictionary = items[source_id]
	var target: Dictionary = items[target_id]
	if source.locked or target.locked or source.location != "bag" or target.location != "bag" or source.definition_id != target.definition_id or source.affixes != target.affixes or source.durability != target.durability:
		return false
	var amount = mini(source.quantity, int(definitions[target.definition_id].get("max_stack", 1)) - int(target.quantity))
	if amount <= 0:
		return false
	target.quantity += amount
	source.quantity -= amount
	if source.quantity == 0:
		items.erase(source_id)
	return true

func equip(id: String, slot: String) -> bool:
	if not equipment.has(slot) or not items.has(id):
		return false
	var item: Dictionary = items[id]
	if item.locked or item.location != "bag" or item.quantity != 1 or not slot in definitions[item.definition_id].get("slots", []):
		return false
	var old_id: String = equipment[slot]
	if old_id != "" and items[old_id].locked:
		return false
	# Temporarily free the candidate's cells, then roll back if the old item cannot fit.
	item.location = slot
	if old_id != "":
		var old: Dictionary = items[old_id]
		var pos = _space(old)
		if pos.x < 0:
			item.location = "bag"
			return false
		old.location = "bag"
		old.x = pos.x
		old.y = pos.y
	equipment[slot] = id
	return true

func unequip(slot: String) -> bool:
	if not equipment.has(slot) or equipment[slot] == "":
		return false
	var item: Dictionary = items[equipment[slot]]
	if item.locked:
		return false
	var pos = _space(item)
	if pos.x < 0:
		return false
	item.location = "bag"
	item.x = pos.x
	item.y = pos.y
	equipment[slot] = ""
	return true

func transfer_to(id: String, destination) -> bool:
	if destination == self or not items.has(id) or destination.items.has(id):
		return false
	var item: Dictionary = items[id]
	if item.locked or item.location != "bag" or not destination.definitions.has(item.definition_id) or destination.definitions[item.definition_id] != definitions[item.definition_id]:
		return false
	var pos: Vector2i = destination._space(item)
	if pos.x < 0:
		return false
	var moved = item.duplicate(true)
	moved.x = pos.x
	moved.y = pos.y
	destination.items[id] = moved
	items.erase(id)
	return true

func sort_items() -> bool:
	var before = items.duplicate(true)
	var movable: Array = []
	for id in items.keys():
		if items[id].location == "bag" and not items[id].locked:
			movable.append(items[id])
			items.erase(id)
	movable.sort_custom(func(a, b):
		var da = dimensions(a)
		var db = dimensions(b)
		return da.x * da.y > db.x * db.y if da.x * da.y != db.x * db.y else a.definition_id < b.definition_id)
	for item in movable:
		var pos = _space(item)
		if pos.x < 0:
			items = before
			return false
		item.x = pos.x
		item.y = pos.y
		items[item.id] = item
	return true

func serialize() -> Dictionary:
	return {"version":1, "width":width, "height":height, "items":items.values().duplicate(true)}

func restore(data: Variant) -> bool:
	if not data is Dictionary:
		return false
	for key in ["version", "width", "height"]:
		if not (data.get(key) is int or data.get(key) is float) or not is_finite(float(data[key])): return false
	if data.version != 1 or data.width != width or data.height != height or not data.get("items") is Array:
		return false
	var staged = get_script().new(definitions, width, height)
	for raw in data.items:
		if not raw is Dictionary:
			return false
		for key in ["id", "definition_id", "quantity", "affixes", "durability", "locked", "rotated", "location", "x", "y"]:
			if not raw.has(key):
				return false
		if not raw.id is String or raw.id.is_empty() or staged.items.has(raw.id) or not raw.definition_id is String or not definitions.has(raw.definition_id) or not raw.affixes is Array or not raw.locked is bool or not raw.rotated is bool or not raw.location is String:
			return false
		for key in ["quantity", "durability", "x", "y"]:
			if not (raw[key] is int or raw[key] is float) or not is_finite(float(raw[key])):
				return false
		if raw.quantity != int(raw.quantity) or raw.quantity < 1 or raw.quantity > definitions[raw.definition_id].get("max_stack", 1) or raw.durability < 0 or raw.x != int(raw.x) or raw.y != int(raw.y):
			return false
		var item: Dictionary = raw.duplicate(true)
		if not preload('res://systems/survival/food_system.gd').valid_item(item): return false
		item.quantity = int(item.quantity)
		item.x = int(item.x)
		item.y = int(item.y)
		if item.location == "bag":
			if not staged.can_place(item, item.x, item.y):
				return false
		else:
			if not staged.equipment.has(item.location) or staged.equipment[item.location] != "" or item.quantity != 1 or not item.location in definitions[item.definition_id].get("slots", []):
				return false
			staged.equipment[item.location] = item.id
		staged.items[item.id] = item
	items = staged.items
	equipment = staged.equipment
	return true
