extends RefCounted
const REQUEST_PATH="user://drablo_toolkit_playtest.json"
static func defaults() -> Dictionary:return {"map":"kulkapi","class":"warrior","item":"","enemy":"","skill":"","weather":"rain"}
static func validate(request: Variant) -> String:
	if not request is Dictionary or request.size()!=6: return "Invalid playtest request."
	for key in defaults():
		if not request.get(key) is String: return "Missing selection: "+key
		if request[key]!="" and not preload("res://addons/drablo_toolkit/toolkit_data.gd").valid_id(request[key]): return "Unsafe selection: "+key
	if not preload("res://systems/character/class_registry.gd").has_class(request["class"]): return "Unknown class."
	var map=preload("res://systems/world/map_definition.gd").new()
	if not map.load_map("res://data/maps/"+request.map+".json"): return "Save a valid map before testing."
	var state=preload("res://systems/character/game_state.gd").new();state.new_character("Toolkit Test",request["class"])
	if request.item!="" and not state.ITEMS.has(request.item): return "Save the item before testing."
	if request.enemy!="" and map.enemy_definition("res://data/enemies/"+request.enemy+".tres")==null: return "Save a valid enemy before testing."
	if request.skill!="" and not state.skills.catalog.has(request.skill): return "Skill is not in the selected class."
	if not state.weather.definitions.has(request.weather): return "Unknown weather."
	return ""
static func save_request(request: Dictionary) -> String:
	var error=validate(request)
	if not error.is_empty(): return error
	var file=FileAccess.open(REQUEST_PATH,FileAccess.WRITE)
	if file==null:return "Cannot write isolated playtest request."
	file.store_string(JSON.stringify(request));file.close();return ""
