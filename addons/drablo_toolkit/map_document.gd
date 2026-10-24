@tool
extends RefCounted
const Data = preload("res://addons/drablo_toolkit/toolkit_data.gd")
const CATEGORIES = ["props","spawns","portals","landmarks"]
var data: Dictionary = {}
var undo_stack: Array = []
var redo_stack: Array = []
var error := ""
static func point_ok(value: Variant) -> bool:
	return value is Array and value.size() == 2 and numeric(value[0],-1700,1700) and numeric(value[1],-1100,1100)
static func numeric(value: Variant,low: float,high: float) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and value >= low and value <= high
static func validate(value: Variant) -> String:
	if not value is Dictionary or value.get("version") != 1 or not Data.valid_id(value.get("id")) or not value.get("title") is String or value.title.strip_edges().is_empty(): return "Invalid map header: version 1, safe ID, and title required."
	var ids := {}
	for category in CATEGORIES:
		if not value.get(category) is Array or value[category].size() > 2000: return "Map category must be an array of at most 2000 entries: " + category
		for entry in value[category]:
			if not entry is Dictionary or not Data.valid_id(entry.get("id")) or ids.has(entry.id): return "Every map entry needs a unique safe ID."
			ids[entry.id] = true
			if category != "portals" and not point_ok(entry.get("position")): return "Position must be [x,y] within ±1700 / ±1100."
			match category:
				"props":
					if not entry.get("kind") in ["tree","house","grave"]: return "Prop kind must be tree, house, or grave."
				"spawns":
					var path: Variant = entry.get("definition")
					if not path is String or not path.begins_with("res://data/enemies/") or not path.ends_with(".tres") or not Data.valid_id(path.get_file().get_basename()) or path != "res://data/enemies/" + path.get_file(): return "Spawn must reference data/enemies/<safe_id>.tres."
					if not ResourceLoader.exists(path): return "Enemy resource does not exist: " + path
				"portals":
					if not point_ok(entry.get("source")) or not point_ok(entry.get("target")) or not numeric(entry.get("radius"),1,500): return "Portal source, target, or radius invalid."
				"landmarks":
					if not entry.get("title") is String or entry.title.is_empty() or not entry.get("service","") is String: return "Landmark title/service invalid."
	if ResourceLoader.exists("res://systems/world/map_definition.gd"):
		var runtime = load("res://systems/world/map_definition.gd").new()
		if not runtime.validate(value): return "Map does not satisfy runtime schema limits or referenced enemy validation."
	return ""
func load_data(value: Variant) -> bool:
	error = validate(value)
	if not error.is_empty(): return false
	data = value.duplicate(true)
	undo_stack.clear()
	redo_stack.clear()
	return true
func load_path(path: String) -> bool:
	if not path.begins_with("res://data/maps/") or path != "res://data/maps/" + path.get_file() or not path.ends_with(".json"):
		error = "Choose a JSON map directly inside data/maps."
		return false
	return load_data(JSON.parse_string(FileAccess.get_file_as_string(path)))
func _commit(candidate: Dictionary) -> bool:
	error = validate(candidate)
	if not error.is_empty(): return false
	undo_stack.append(data.duplicate(true))
	if undo_stack.size() > 100: undo_stack.pop_front()
	redo_stack.clear()
	data = candidate
	return true
func add_entry(category: String,entry: Dictionary) -> bool:
	if not category in ["props","spawns","terrain","lights","walls","portals","landmarks","weather_zones","collisions","interiors","spawn_areas"] or data.is_empty(): return false
	var candidate = data.duplicate(true)
	if not candidate.has(category): candidate[category] = []
	candidate[category].append(entry.duplicate(true))
	return _commit(candidate)
func move_entry(category: String,index: int,at: Vector2) -> bool:
	if not category in ["props","spawns","terrain","lights","walls","portals","landmarks","weather_zones","collisions","interiors","spawn_areas"] or data.is_empty() or index < 0 or index >= data[category].size(): return false
	var candidate = data.duplicate(true)
	if category == "portals": candidate[category][index].source = [at.x,at.y]
	else: candidate[category][index].position = [at.x,at.y]
	return _commit(candidate)
func remove_entry(category: String,index: int) -> bool:
	if not category in ["props","spawns","terrain","lights","walls","portals","landmarks","weather_zones","collisions","interiors","spawn_areas"] or data.is_empty() or index < 0 or index >= data[category].size(): return false
	var candidate = data.duplicate(true)
	candidate[category].remove_at(index)
	return _commit(candidate)
func undo() -> bool:
	if undo_stack.is_empty(): return false
	redo_stack.append(data.duplicate(true))
	data = undo_stack.pop_back()
	return true
func redo() -> bool:
	if redo_stack.is_empty(): return false
	undo_stack.append(data.duplicate(true))
	data = redo_stack.pop_back()
	return true
func save_to(folder: String = "res://data/maps",overwrite: bool = false) -> String:
	var problem = validate(data)
	if not problem.is_empty(): return problem
	var path = folder.path_join(data.id + ".json")
	if FileAccess.file_exists(path) and not overwrite: return "Map exists: enable overwrite or choose a new map ID."
	if DirAccess.make_dir_recursive_absolute(folder) != OK: return "Cannot create map folder."
	var file = FileAccess.open(path + ".pending",FileAccess.WRITE)
	if file == null: return "Cannot write map."
	file.store_string(JSON.stringify(data,"\t"))
	file.close()
	if FileAccess.file_exists(path) and DirAccess.copy_absolute(path,path + ".bak") != OK: return "Cannot preserve original map."
	return "" if DirAccess.rename_absolute(path + ".pending",path) == OK else "Cannot replace map."

func update_entry(category: String,index: int,values: Dictionary) -> bool:
	if not category in ["props","spawns","terrain","lights","walls","portals","landmarks","weather_zones","collisions","interiors","spawn_areas"] or index < 0 or index >= data.get(category,[]).size(): return false
	var candidate = data.duplicate(true)
	candidate[category][index].merge(values,true)
	if category == "portals" and candidate[category][index].get("target_map", "") == "": candidate[category][index].erase("target_map")
	return _commit(candidate)
