@tool
extends RefCounted
const Data = preload("res://addons/drablo_toolkit/toolkit_data.gd")
const Document = preload("res://addons/drablo_toolkit/map_document.gd")
static func defaults() -> Dictionary:
	return {"id":"new_enemy","title":"Yeni düşman","hp":65.0,"damage":9.0,"speed":80.0,"aggro_range":400.0,"attack_range":55.0,"attack_cooldown":1.25,"corpse_kind":"skeleton","behavior":"melee","attack_element":"physical","boss":false,"phase2_threshold":0.5,"loot_table":"grave_guard","phases":[],"ai":{},"armor":0.0,"resistances":{}}
static func validate(data: Variant) -> String:
	if not data is Dictionary or not Data.valid_id(data.get("id")) or not data.get("title") is String or data.title.strip_edges().is_empty() or data.title.length() > 100: return "Enemy needs a safe ID and title (1–100 characters)."
	var bounds = {"hp":[1,100000],"damage":[0,10000],"speed":[0,1000],"aggro_range":[1,3000],"attack_range":[1,3000],"attack_cooldown":[0.1,120],"phase2_threshold":[0.0001,0.9999]}
	for key in bounds:
		if not Document.numeric(data.get(key),bounds[key][0],bounds[key][1]): return key + " is outside the supported range."
	if data.attack_range > data.aggro_range: return "Attack range cannot exceed aggro range."
	if not data.get("boss") is bool or not data.get("corpse_kind") in ["skeleton","mage","beast","none"] or not Data.valid_id(data.get("loot_table")): return "Boss flag, corpse kind, or loot table ID invalid."
	if not data.get("behavior","melee") in ["melee","charger","caster","summoner"]: return "Unknown enemy behavior."
	if not data.get("attack_element","physical") in ["physical","fire","cold","lightning","poison","shadow","bone"]: return "Unknown attack element."
	if not preload("res://systems/ai/enemy_definition.gd").validate_configuration(data.get("phases",[]),data.get("ai",{})): return "Phases must have descending HP thresholds and supported bounded values; AI configuration is invalid."
	return ""
static func from_resource(resource: Resource) -> Dictionary:
	var result = defaults()
	for key in result:
		if Data.has_property(resource,key): result[key] = resource.get(key)
	return result
static func save(data: Dictionary,overwrite: bool = false,folder: String = "res://data/enemies") -> Dictionary:
	var problem = validate(data)
	if not problem.is_empty(): return {"ok":false,"error":problem}
	var path = folder.path_join(data.id + ".tres")
	if FileAccess.file_exists(path) and not overwrite: return {"ok":false,"error":"Enemy exists: enable overwrite or duplicate with a new ID."}
	if not ResourceLoader.exists("res://systems/ai/enemy_definition.gd"): return {"ok":false,"error":"EnemyDefinition schema is unavailable."}
	var resource = load("res://systems/ai/enemy_definition.gd").new()
	for key in data:
		if not Data.has_property(resource,key): return {"ok":false,"error":"Unsupported enemy field: " + key}
		resource.set(key,data[key])
	if not resource.validate(): return {"ok":false,"error":"EnemyDefinition runtime validation failed."}
	if DirAccess.make_dir_recursive_absolute(folder) != OK: return {"ok":false,"error":"Cannot create enemy folder."}
	var code = ResourceSaver.save(resource,folder.path_join(data.id + ".pending.tres"))
	if code != OK: return {"ok":false,"error":"Enemy resource write failed: " + str(code)}
	if FileAccess.file_exists(path) and DirAccess.copy_absolute(path,path + ".bak") != OK: return {"ok":false,"error":"Cannot preserve original enemy."}
	code = DirAccess.rename_absolute(folder.path_join(data.id + ".pending.tres"),path)
	return {"ok":code == OK,"error":"" if code == OK else "Cannot replace enemy resource.","path":path}
