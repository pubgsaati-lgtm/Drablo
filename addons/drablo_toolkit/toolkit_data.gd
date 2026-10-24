@tool
extends RefCounted
const Item = preload("res://systems/inventory/item_definition.gd")
const Catalog = preload("res://data/skills/warrior_catalog.gd")
const SLOTS = ["head","shoulders","chest","hands","waist","legs","feet","neck","ring_left","ring_right","main_hand","off_hand","relic","cloak"]

static func valid_id(id: Variant) -> bool:
	if not id is String or id.is_empty() or id.length() > 64: return false
	var regex = RegEx.new()
	regex.compile("^[a-z][a-z0-9_]*$")
	return regex.search(id) != null

static func validate_item(data: Dictionary) -> String:
	if data.has('required_classes'):
		if not data.required_classes is Array: return 'Required classes must be an array.'
		for id in data.required_classes:
			if not id is String or not preload('res://systems/character/class_registry.gd').has_class(id): return 'Unknown required class.'
	if data.has('set_id') and (not data.set_id is String or (not data.set_id.is_empty() and not valid_id(data.set_id))): return 'Invalid set ID.'
	if data.has('unique_effect') and not data.unique_effect in ['', 'emberwake','storm_echo']: return 'Unknown unique effect.'
	if data.has('curse_modifiers') and not preload('res://systems/skills/skill_definition.gd').valid_modifiers(data.curse_modifiers): return 'Invalid curse modifiers.'
	if data.has('skill_bonuses'):
		if not data.skill_bonuses is Dictionary or data.skill_bonuses.size()>24: return 'Skill bonuses must be a dictionary with at most 24 entries.'
		for id in data.skill_bonuses:
			var rank=data.skill_bonuses[id]
			if not valid_id(id) or not(rank is int or rank is float) or not is_finite(float(rank)) or rank<1 or rank>5 or rank!=int(rank): return 'Skill bonus ranks must be integers 1–5.'
	if data.has("icon") and data.icon != null and not data.icon is Texture2D: return "Icon must be a texture resource."
	for field in ["required_level", "price", "weight"]:
		if data.has(field):
			var value: Variant = data[field]
			if not (value is int or value is float) or not is_finite(float(value)) or value < 0: return "Invalid " + field
	if data.has("required_attributes"):
		if not data.required_attributes is Dictionary: return "Attribute requirements must be an object."
		for key in data.required_attributes:
			var amount: Variant = data.required_attributes[key]
			if not key in preload("res://systems/attributes/stat_calculator.gd").ATTRIBUTES or not (amount is float or amount is int) or not is_finite(float(amount)) or amount < 0: return "Invalid attribute requirement."
	if not valid_id(data.get("id")): return "ID must start with a-z and contain only a-z, 0-9, underscores (max 64)."
	if not data.get("title") is String or data.title.strip_edges().is_empty(): return "Title is required."
	if not data.get("kind") in ["weapon","consumable","armor","material"]: return "Unsupported item kind."
	for field in ["rarity","power","width","height","max_stack"]:
		var value: Variant = data.get(field)
		if not (value is int or value is float) or not is_finite(float(value)): return field + " must be a finite number."
	for field in ["rarity","width","height","max_stack"]:
		if data[field] != int(data[field]): return field + " must be an integer."
	if data.rarity < 0 or data.rarity > 4 or data.power < 0: return "Rarity must be 0–4 and power nonnegative."
	if not Vector2i(data.width,data.height) in [Vector2i(1,1),Vector2i(1,2),Vector2i(2,2),Vector2i(2,3)]: return "Dimensions must be 1×1, 1×2, 2×2, or 2×3."
	if data.max_stack < 1 or data.max_stack > 9999: return "Stack limit must be 1–9999."
	if not data.get("slots") is Array: return "Slots must be an array."
	for slot in data.slots:
		if not slot in SLOTS: return "Unknown equipment slot: " + str(slot)
	if not data.get("modifiers") is Dictionary: return "Modifiers must be a JSON object."
	for mode in data.modifiers:
		if not mode in ["flat","percent"] or not data.modifiers[mode] is Dictionary: return "Modifiers use flat/percent objects."
		for stat in data.modifiers[mode]:
			var value: Variant = data.modifiers[mode][stat]
			if not (value is int or value is float) or not is_finite(float(value)): return "Modifier values must be finite numbers."
	return ""

static func has_property(resource: Resource, property: String) -> bool:
	for info in resource.get_property_list():
		if info.name == property: return true
	return false

static func item_data(resource: Resource) -> Dictionary:
	var result = {"id":"", "title":"", "kind":"weapon", "rarity":0, "power":0.0, "width":1,"height":1,"max_stack":1,"slots":[],"modifiers":{},"use_effect":"heal","tint":Color.WHITE}
	for key in result:
		if has_property(resource,key): result[key] = resource.get(key)
	result.icon = resource.get("icon") if has_property(resource,"icon") else null
	for key in ["required_level", "required_attributes", "price", "weight", "visual_type",'required_classes','set_id','unique_effect','curse_modifiers','skill_bonuses']:
		result[key] = resource.get(key)
	return result

static func save_item(data: Dictionary, overwrite: bool = false, root_path: String = "res://data/items") -> Dictionary:
	var error = validate_item(data)
	if not error.is_empty(): return {"ok":false,"error":error}
	var path = root_path.path_join(data.id + ".tres")
	if FileAccess.file_exists(path) and not overwrite: return {"ok":false,"error":"File exists. Enable explicit overwrite or duplicate with a new ID."}
	var resource = Item.new()
	var unsupported: Array = []
	for key in data:
		if has_property(resource,key):
			if key in ["slots",'required_classes']:
				var typed_slots: Array[String] = []
				typed_slots.assign(data[key])
				resource.set(key,typed_slots)
			else:
				resource.set(key,data[key])
		else: unsupported.append(key)
	var mkdir = DirAccess.make_dir_recursive_absolute(root_path)
	if mkdir != OK: return {"ok":false,"error":"Cannot create destination: " + str(mkdir)}
	var pending = root_path.path_join(data.id + ".pending.tres")
	var code = ResourceSaver.save(resource,pending)
	if code != OK: return {"ok":false,"error":"ResourceSaver failed: " + str(code)}
	if FileAccess.file_exists(path):
		code = DirAccess.copy_absolute(path,path + ".bak")
		if code != OK: return {"ok":false,"error":"Could not preserve backup; original unchanged."}
	code = DirAccess.rename_absolute(pending,path)
	if code != OK: return {"ok":false,"error":"Could not replace resource: " + str(code)}
	return {"ok":true,"path":path,"unsupported":unsupported}

static func validate_weather(data: Variant) -> String:
	if not data is Dictionary or data.is_empty(): return "Weather states must be a nonempty JSON object."
	for required in ["clear","rain","storm","fog","snow","blizzard","heatwave"]:
		if not data.has(required): return "Missing runtime weather state: " + required
	for id in data:
		if not valid_id(id) or not data[id] is Dictionary: return "Invalid weather state ID/object."
		var state: Dictionary = data[id]
		if not state.get("label") is String or state.label.is_empty(): return id + ": label required."
		for key in ["temperature","precipitation","wind","visibility"]:
			var value: Variant = state.get(key)
			if not (value is int or value is float) or not is_finite(float(value)): return id + ": " + key + " must be numeric."
			if key != "temperature" and (value < 0 or value > 1): return id + ": " + key + " must be 0–1."
		for key in ["movement_multiplier","hail_damage","weight"]:
			if not state.has(key): continue
			var value = state[key]
			if not (value is int or value is float) or not is_finite(float(value)): return id+": invalid "+key
			if key=="movement_multiplier" and (value<0.1 or value>1): return id+": movement must be 0.1–1"
			if key=="hail_damage" and (value<0 or value>5): return id+": hail damage must be 0–5"
			if key=="weight" and (value<1 or value>20 or value!=floor(float(value))): return id+": weight must be integral 1–20"
		if state.has("surface") and (not state.surface is String or not state.surface in ["dry","wet","mud","ice","snow"]): return id+": invalid surface"
		if state.has("lightning") and not state.lightning is bool: return id+": invalid lightning"
	return ""

static func save_weather(text: String) -> String:
	var parser = JSON.new()
	if parser.parse(text) != OK: return "JSON line %d: %s" % [parser.get_error_line(),parser.get_error_message()]
	var error = validate_weather(parser.data)
	if not error.is_empty(): return error
	var path = "res://data/weather/states.json"
	if DirAccess.copy_absolute(path,path + ".bak") != OK: return "Could not preserve weather backup."
	var file = FileAccess.open(path + ".pending",FileAccess.WRITE)
	if file == null: return "Could not write weather."
	file.store_string(JSON.stringify(parser.data,"\t"))
	file.close()
	return "" if DirAccess.rename_absolute(path + ".pending",path) == OK else "Could not replace weather file."

static func references_to(path: String, id: String) -> Array:
	var references: Array = []
	for folder in ["res://data","res://scenes","res://systems"]:
		_scan_references(folder,path,id,references)
	return references

static func _scan_references(folder: String, path: String, id: String, found: Array):
	var dir = DirAccess.open(folder)
	if dir == null: return
	for sub in dir.get_directories():
		if not sub.begins_with("."): _scan_references(folder.path_join(sub),path,id,found)
	for file in dir.get_files():
		var candidate = folder.path_join(file)
		if candidate == path or not file.get_extension() in ["gd","json","tres","tscn"]: continue
		var text = FileAccess.get_file_as_string(candidate)
		if path in text or ('"' + id + '"') in text or ("'" + id + "'") in text: found.append(candidate)

static func safe_delete(id: String) -> Dictionary:
	if not valid_id(id): return {"ok":false,"error":"Invalid ID."}
	var path = "res://data/items/" + id + ".tres"
	if not FileAccess.file_exists(path): return {"ok":false,"error":"Item does not exist."}
	var refs = references_to(path,id)
	if not refs.is_empty(): return {"ok":false,"error":"Referenced by:\n" + "\n".join(refs)}
	var trash = "res://data/items/.trash"
	DirAccess.make_dir_recursive_absolute(trash)
	var destination = trash.path_join(id + "_" + str(Time.get_unix_time_from_system()) + ".tres.disabled")
	var code = DirAccess.rename_absolute(path,destination)
	return {"ok":code == OK,"error":"" if code == OK else "Could not archive item.","path":destination}

static func skill_ids() -> Array:
	return Catalog.build().keys()

static func skill_preview(id: String, rank: int) -> Dictionary:
	var catalog = Catalog.build()
	if not catalog.has(id): return {}
	var skill = catalog[id]
	return {"id":id,"title":skill.title,"tree":skill.tree,"description":skill.description,"required_level":skill.required_level,"rank":clampi(rank,1,skill.max_rank),"max_rank":skill.max_rank,"mana_cost":skill.mana_cost,"stamina_cost":skill.stamina_cost,"cooldown":skill.cooldown,"effects":skill.effects_at(clampi(rank,1,skill.max_rank)),"modifiers":skill.modifiers,"prerequisites":skill.prerequisites}
