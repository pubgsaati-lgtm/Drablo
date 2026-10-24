extends RefCounted
const Grid = preload("res://systems/inventory/grid_inventory.gd")
var state: RefCounted
var recipes: Dictionary = {}
var prices: Dictionary = {}
var books: Dictionary = {}
var fire_available: Callable

func configure(model: RefCounted, recipe_catalog: Dictionary = {}, price_catalog: Dictionary = {}) -> void:
	state = model
	recipes = recipe_catalog.duplicate(true)
	prices = price_catalog.duplicate(true)
	var definitions: Dictionary = state.get("ITEMS") if state.get("ITEMS") is Dictionary else {}
	for id in definitions:
		var item = definitions[id]
		if item.price > 0: prices[id] = {"buy": item.price, "sell": maxi(1, int(item.price * 0.3)), "repair": 1}
	var book_data = JSON.parse_string(FileAccess.get_file_as_string("res://data/books/knowledge.json"))
	if book_data is Dictionary: books = book_data
	var recipe_data = JSON.parse_string(FileAccess.get_file_as_string("res://data/crafting/recipes.json"))
	if recipe_data is Dictionary: recipes.merge(recipe_data, false)
	for id in ["herb", "fish", "dirty_water", "medical_book", "frost_book", "seal_book", "lockpick"]:
		if definitions.has(id) and not prices.has(id): prices[id] = {"buy": 18 if id.ends_with("book") else 4, "sell": 5 if id.ends_with("book") else 1}

func book_pages(id: String) -> Array:
	return books.get(id, {}).get("pages", [])

func read_book(id: String) -> bool:
	if not books.has(id) or count(id) < 1: return false
	if not state.quest_flags.has("knowledge"): state.quest_flags.knowledge = {}
	state.quest_flags.knowledge[books[id].knowledge] = true
	if state.has_signal("changed"): state.changed.emit()
	return true

func count(definition_id: String) -> int:
	var total := 0
	for item in state.bag.items.values():
		if item.definition_id == definition_id and item.location == "bag" and not item.locked: total += int(item.quantity)
	return total

func staged_bag():
	var bag = Grid.new(state.bag.definitions,state.bag.width,state.bag.height)
	if not bag.restore(state.bag.serialize()): return null
	return bag

func commit(bag, gold_delta: int = 0) -> void:
	state.bag.items = bag.items
	state.bag.equipment = bag.equipment
	state.gold += gold_delta
	if state.has_signal("changed"): state.changed.emit()

static func valid_quantity(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and value == floor(float(value)) and value > 0 and value <= 100000

func remove_from(bag, id: String, quantity: int) -> bool:
	var left := quantity
	for instance in bag.items.keys():
		var item: Dictionary = bag.items[instance]
		if item.definition_id != id or item.location != "bag" or item.locked: continue
		var removed := mini(left,int(item.quantity))
		item.quantity -= removed
		left -= removed
		if item.quantity == 0: bag.items.erase(instance)
		if left == 0: return true
	return false

func add_to(bag, id: String, quantity: int) -> bool:
	if not bag.definitions.has(id): return false
	var cap: int = int(bag.definitions[id].get("max_stack",1))
	if cap < 1: return false
	var left := quantity
	for item in bag.items.values():
		if item.definition_id != id or item.location != "bag" or item.locked or item.affixes != [] or item.durability != 100.0: continue
		var amount := mini(left,cap-int(item.quantity))
		item.quantity += amount
		left -= amount
		if left == 0: return true
	while left > 0:
		var amount := mini(left,cap)
		if bag.add_item(id,amount) == "": return false
		left -= amount
	return true

func grant(reward: Dictionary) -> bool:
	var gold = reward.get("gold",0)
	if not (gold is int or gold is float) or not is_finite(float(gold)) or gold < 0 or gold != floor(float(gold)): return false
	var outputs = reward.get("items",{})
	if not outputs is Dictionary: return false
	var bag = staged_bag()
	if bag == null: return false
	for id in outputs:
		if not valid_quantity(outputs[id]) or not add_to(bag,id,int(outputs[id])): return false
	commit(bag,int(gold))
	return true

func craft(id: String) -> bool:
	if not recipes.has(id): return false
	var recipe: Dictionary = recipes[id]
	if recipe.get('requires_fire',false) and (not fire_available.is_valid() or not fire_available.call()): return false
	if not recipe.get("knowledge", "").is_empty() and not state.quest_flags.get("knowledge", {}).get(recipe.knowledge, false): return false
	if not recipe.get("inputs") is Dictionary or not recipe.get("outputs") is Dictionary or recipe.outputs.is_empty(): return false
	var bag = staged_bag()
	if bag == null: return false
	for input in recipe.inputs:
		if not valid_quantity(recipe.inputs[input]) or not remove_from(bag,input,int(recipe.inputs[input])): return false
	for output in recipe.outputs:
		if not valid_quantity(recipe.outputs[output]) or not add_to(bag,output,int(recipe.outputs[output])): return false
	commit(bag)
	return true

func buy(id: String, quantity: int = 1) -> bool:
	if not valid_quantity(quantity) or not prices.has(id): return false
	var unit = prices[id].get("buy",0)
	if not valid_quantity(unit): return false
	var cost := int(unit) * quantity
	if state.gold < cost: return false
	var bag = staged_bag()
	if bag == null or not add_to(bag,id,quantity): return false
	commit(bag,-cost)
	return true

func sell(instance_id: String, quantity: int = 1) -> bool:
	if not valid_quantity(quantity) or not state.bag.items.has(instance_id): return false
	var item: Dictionary = state.bag.items[instance_id]
	if item.locked or item.location != "bag" or quantity > item.quantity or not prices.has(item.definition_id): return false
	var unit = prices[item.definition_id].get("sell",0)
	if not valid_quantity(unit): return false
	var bag = staged_bag()
	if bag == null: return false
	bag.items[instance_id].quantity -= quantity
	if bag.items[instance_id].quantity == 0: bag.items.erase(instance_id)
	commit(bag,int(unit)*quantity)
	return true

func repair(instance_id: String) -> bool:
	if not state.bag.items.has(instance_id): return false
	var item: Dictionary = state.bag.items[instance_id]
	if item.locked or item.durability >= 100 or not prices.has(item.definition_id): return false
	var rate = prices[item.definition_id].get("repair",0)
	if not valid_quantity(rate): return false
	var cost := int(ceil((100.0-float(item.durability))*float(rate)))
	if state.gold < cost: return false
	var bag = staged_bag()
	if bag == null: return false
	bag.items[instance_id].durability = 100.0
	commit(bag,-cost)
	return true
