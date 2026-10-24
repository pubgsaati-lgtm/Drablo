extends RefCounted
## Deterministic when supplied an RNG. Never mutates the player's inventory.
## roll() => {ok, items:Array[instance dictionary], gold, error}.
const RARITY_NAMES = ["Common","Rare","Epic","Legendary","Mythic"]
const DEFAULT_RARITY_WEIGHTS = [70.0,23.0,6.0,0.9,0.1]
var definitions: Dictionary
var rng: RandomNumberGenerator
var tables: Dictionary = {}
var affix_pool: Array = []
func _init(item_definitions: Dictionary = {}, random_source: RandomNumberGenerator = null, table_override: Dictionary = {}):
	definitions = item_definitions.duplicate(true)
	rng = random_source
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var loaded: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/loot/tables.json"))
	if loaded is Dictionary: tables = loaded
	if not table_override.is_empty(): tables = table_override.duplicate(true)
	var affixes: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/loot/affixes.json"))
	if affixes is Array: affix_pool = affixes
static func _number(value: Variant,low: float,high: float) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and value >= low and value <= high
static func _weights_valid(weights: Variant) -> bool:
	if not weights is Array or weights.is_empty(): return false
	var total := 0.0
	for value in weights:
		if not _number(value,0,1000000): return false
		total += value
	return total > 0
func _weighted(weights: Array) -> int:
	var total := 0.0
	for weight in weights: total += float(weight)
	var pick = rng.randf() * total
	var last := 0
	for index in range(weights.size()):
		if weights[index] <= 0: continue
		last = index
		pick -= float(weights[index])
		if pick < 0: return index
	return last
func _valid_table(table: Variant) -> bool:
	if not table is Dictionary or not _number(table.get("rolls"),1,8) or table.rolls != int(table.rolls): return false
	if not table.get("gold") is Array or table.gold.size() != 2: return false
	for value in table.gold:
		if not _number(value,0,100000) or value != int(value): return false
	if table.gold[0] > table.gold[1]: return false
	if not _weights_valid(table.get("rarity_weights")) or table.rarity_weights.size() != 5: return false
	if not table.get("entries") is Array or table.entries.is_empty(): return false
	var weights: Array = []
	for entry in table.entries:
		if not entry is Dictionary or not entry.get("item") is String or not definitions.has(entry.item): return false
		weights.append(entry.get("weight"))
	return _weights_valid(weights)
func roll(table_id: String,level: int = 1) -> Dictionary:
	var failure = {"ok":false,"items":[],"gold":0,"error":"Unknown or invalid loot table: " + table_id}
	if not tables.has(table_id) or not _valid_table(tables[table_id]): return failure
	var table: Dictionary = tables[table_id]
	var weights: Array = []
	for entry in table.entries: weights.append(entry.weight)
	var items: Array = []
	for _index in range(int(table.rolls)):
		var entry: Dictionary = table.entries[_weighted(weights)]
		var rarity = _weighted(table.rarity_weights)
		var item = roll_item(entry.item,level,rarity)
		if item.is_empty(): return failure
		items.append(item)
	return {"ok":true,"items":items,"gold":rng.randi_range(int(table.gold[0]),int(table.gold[1])),"error":""}
func roll_item(definition_id: String,level: int = 1,rarity: int = -1) -> Dictionary:
	if not definitions.has(definition_id) or rarity < -1 or rarity > 4: return {}
	var bounded_level = clampi(level,1,100)
	if rarity < 0: rarity = _weighted(DEFAULT_RARITY_WEIGHTS)
	if not str(definitions[definition_id].get('unique_effect','')).is_empty(): rarity=maxi(rarity,int(definitions[definition_id].get('rarity',0)))
	var slots: Variant = definitions[definition_id].get("slots",[])
	if not slots is Array or slots.is_empty(): rarity = 0
	var affixes: Array = []
	var available = affix_pool.duplicate(true)
	for _index in range(rarity):
		if available.is_empty(): return {}
		var index = rng.randi_range(0,available.size()-1)
		var rule: Dictionary = available.pop_at(index)
		var base: float = float(rule.base) + float(rule.per_level) * (bounded_level - 1)
		var cap: float = minf(float(rule.cap),0.3 if rule.mode == "percent" else 150.0)
		var value = snappedf(clampf(base * rng.randf_range(0.85,1.15) * (1 + 0.12 * rarity),0.0001,cap),0.0001)
		var affix = {"id":rule.id,"title":rule.title}
		affix[rule.mode] = {rule.stat:value}
		affixes.append(affix)
	var instance_id = "loot_%08x%08x%08x%08x" % [rng.randi(),rng.randi(),rng.randi(),rng.randi()]
	if rarity >= 3 and not affixes.is_empty():
		affixes[0].proc = "storm_echo" if rarity == 4 else "emberwake"
		affixes[0].title += " · Fırtına Yankısı" if rarity == 4 else " · Köz İzi"
	return {"id":instance_id,"definition_id":definition_id,"quantity":1,"affixes":affixes,"durability":0.0 if definition_id=='antique_blade' else 100.0,"locked":false,"rotated":false,"location":"bag","x":0,"y":0,"rarity":rarity,"item_level":bounded_level}
