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
func number(value: Variant, low: float, high: float) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and value >= low and value <= high
func validate(candidate: Dictionary) -> bool:
	if candidate.get("version") != 1 or not valid_id(candidate.get("id")) or not candidate.get("title") is String: return false
	if candidate.title.is_empty() or candidate.title.length() > 100: return false
	if not number(candidate.get("region_level",1),1,100) or float(candidate.get("region_level",1)) != floor(float(candidate.get("region_level",1))): return false
	if not candidate.get("biome","village") in ["village","forest","swamp","ruins","crypt","cemetery","monastery","castle","mountain","mine"]: return false
	if candidate.has("climate"):
		var climate = candidate.climate
		if not climate is Dictionary or not number(climate.get("temperature_offset",0),-40,40) or not climate.get("indoors",false) is bool: return false
		if climate.has("preferred_weather") and not climate.preferred_weather in JSON.parse_string(FileAccess.get_file_as_string("res://data/weather/states.json")).keys(): return false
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
					if not number(entry.get("rotation",0),-180,180) or not number(entry.get("scale",1),0.25,4): return false
					if not number(entry.get("layer",0),-20,20) or float(entry.get("layer",0)) != floor(float(entry.get("layer",0))): return false
				"spawns":
					if enemy_definition(entry.get("definition", "")) == null: return false
				"portals":
					if not valid_position(entry.get("source")) or not valid_position(entry.get("target")): return false
					if entry.has("target_map") and not preload("res://systems/world/region_state_validator.gd").map_path(entry.target_map): return false
					var radius = entry.get("radius")
					if not (radius is int or radius is float) or not is_finite(float(radius)) or radius < 10 or radius > 200: return false
				"landmarks":
					if not entry.get("title") is String or entry.title.is_empty() or entry.title.length() > 100: return false
					if not entry.get("service", "") in ["trade", "stash", "recruit", "treasure", "shelter", "crypt", "exit", "altar", "tame"]: return false
	for group in ["npcs","containers"]:
		if not candidate.get(group,[]) is Array or candidate.get(group,[]).size() > 100: return false
		for entry in candidate.get(group,[]):
			if not entry is Dictionary or not valid_id(entry.get("id")) or ids.has(entry.id) or not entry.get("title") is String: return false
			ids[entry.id] = true
			if group == "npcs":
				if not valid_position(entry.get("home")) or not valid_position(entry.get("work")) or not entry.get("service") in ["trade","stash","recruit"]: return false
				for key in ["work_start","work_end","stock_gold","awareness"]:
					if not preload("res://systems/world/region_state_validator.gd").number(entry.get(key),0,1000): return false
				if entry.work_start >= entry.work_end or entry.work_end > 24: return false
			else:
				if not valid_position(entry.get("position")) or not entry.get("locked") is bool or not entry.get("reward") is Dictionary: return false
				for key in ["lock_difficulty","trap_damage"]:
					if not preload("res://systems/world/region_state_validator.gd").number(entry.get(key),0,1000): return false
				if not entry.get("hidden",false) is bool: return false
	if not candidate.get("animals",[]) is Array or candidate.get("animals",[]).size() > 100: return false
	for animal in candidate.get("animals",[]):
		if not animal is Dictionary or not valid_id(animal.get("id")) or ids.has(animal.id) or not valid_position(animal.get("position")) or not animal.get("species") in ["wolf","bear","boar","raven"]: return false
		ids[animal.id] = true
	for group in ["terrain","lights","walls","weather_zones"]:
		if not candidate.get(group,[]) is Array or candidate.get(group,[]).size() > 512: return false
		for entry in candidate.get(group,[]):
			if not entry is Dictionary or not valid_id(entry.get("id")) or ids.has(entry.id) or not valid_position(entry.get("position")): return false
			ids[entry.id] = true
			if group == "weather_zones":
				if not entry.get("state") in JSON.parse_string(FileAccess.get_file_as_string("res://data/weather/states.json")).keys(): return false
				if not number(entry.get("radius"),32,1000) or not number(entry.get("temperature_offset",0),-40,40) or not number(entry.get("priority",0),-20,20): return false
				if float(entry.get("priority",0)) != floor(float(entry.get("priority",0))): return false
			elif group == "walls":
				if not number(entry.get("length"),10,1000) or not number(entry.get("thickness"),4,200) or not number(entry.get("rotation",0),-180,180): return false
			elif group == "terrain":
				if not entry.get("kind") in ["grass","dirt","stone","water"] or not entry.get("size") is Array or entry.size.size() != 2: return false
				for dimension in entry.size:
					if not number(dimension,10,1000): return false
				if not number(entry.get("layer",-1),-20,-1) or float(entry.get("layer",-1)) != floor(float(entry.get("layer",-1))): return false
			else:
				if not entry.get("color") is Array or entry.color.size() != 3: return false
				for channel in entry.color:
					if not number(channel,0,1): return false
				if not number(entry.get("energy"),0,4) or not number(entry.get("radius"),32,800): return false
	for group in ['collisions','interiors','spawn_areas']:
		if not candidate.get(group,[]) is Array or candidate.get(group,[]).size()>64: return false
		for entry in candidate.get(group,[]):
			if not entry is Dictionary or not valid_id(entry.get('id')) or ids.has(entry.id) or not valid_position(entry.get('position')): return false
			ids[entry.id]=true
			if group=='spawn_areas':
				if entry.id.length()>55 or not number(entry.get('count'),1,12) or entry.count!=int(entry.count) or not number(entry.get('radius'),32,400) or enemy_definition(entry.get('definition'))==null: return false
				for i in range(int(entry.count)):
					var generated=entry.id+'_'+str(i)
					if ids.has(generated): return false
					ids[generated]=true
				if absf(entry.position[0])+entry.radius>1700 or absf(entry.position[1])+entry.radius>1100: return false
			elif not preload('res://systems/world/map_geometry.gd').valid(entry): return false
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
