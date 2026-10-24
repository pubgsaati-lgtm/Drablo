extends RefCounted
const EnemyDefinition = preload("res://systems/ai/enemy_definition.gd")
var data: Dictionary = {}
func valid_position(value: Variant) -> bool:
	if not value is Array or value.size() != 2: return false
	for coordinate in value:
		if not (coordinate is float or coordinate is int) or not is_finite(float(coordinate)): return false
	return absf(value[0]) <= 1700 and absf(value[1]) <= 1100
func valid_id(value: Variant) -> bool:
	return value is String and not value.is_empty() and value.length() <= 64 and value.is_valid_identifier()
func validate(candidate: Dictionary) -> bool:
	if candidate.get("version") != 1 or not valid_id(candidate.get("id")) or not candidate.get("title") is String: return false
	if candidate.title.is_empty() or candidate.title.length() > 100: return false
	var ids := {}
	for group in ["props", "spawns", "portals", "landmarks"]:
		if not candidate.get(group) is Array or candidate[group].size() > 1000: return false
		for entry in candidate[group]:
			if not entry is Dictionary or not valid_id(entry.get("id")) or ids.has(entry.id): return false
			ids[entry.id] = true
			if group != "portals" and not valid_position(entry.get("position")): return false
			match group:
				"props":
					if not entry.get("kind", "") in ["house", "grave", "tree"]: return false
				"spawns":
					if enemy_definition(entry.get("definition", "")) == null: return false
				"portals":
					if not valid_position(entry.get("source")) or not valid_position(entry.get("target")): return false
					var radius = entry.get("radius")
					if not (radius is int or radius is float) or not is_finite(float(radius)) or radius < 10 or radius > 200: return false
				"landmarks":
					if not entry.get("title") is String or entry.title.is_empty() or entry.title.length() > 100: return false
					if not entry.get("service", "") in ["trade", "stash", "recruit", "treasure", "shelter", "crypt", "exit", "altar", "tame"]: return false
	return true
func load_map(path: String = "res://data/maps/kulkapi.json") -> bool:
	if not path.begins_with("res://data/maps/") or not path.ends_with(".json") or path.contains("..") or path.contains("\\"): return false
	if not FileAccess.file_exists(path): return false
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null or file.get_length() > 1048576: return false
	var parsed = JSON.parse_string(file.get_as_text())
	if not parsed is Dictionary or not validate(parsed): return false
	data = parsed.duplicate(true)
	return true

func enemy_definition(path: Variant) -> Resource:
	if not path is String or not path.begins_with("res://data/enemies/") or not path.ends_with(".tres"): return null
	var stem: String = path.trim_prefix("res://data/enemies/").trim_suffix(".tres")
	if not valid_id(stem) or not ResourceLoader.exists(path): return null
	var resource = load(path)
	if not resource is EnemyDefinition or not resource.validate(): return null
	return resource
