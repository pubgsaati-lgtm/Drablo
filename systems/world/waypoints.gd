extends RefCounted
const COST=10.0
static func region_path(id: Variant) -> String:
	if not id is String or id.length()>64 or not id.is_valid_identifier(): return ""
	var path="res://data/maps/"+id+".json"
	return path if FileAccess.file_exists(path) else ""
static func validate_flags(flags: Variant) -> bool:
	if not flags is Dictionary: return false
	if not flags.has("waypoints"): return true
	if not flags.waypoints is Dictionary or flags.waypoints.size()>64: return false
	for id in flags.waypoints:
		if region_path(id).is_empty() or not flags.waypoints[id] is bool or not flags.waypoints[id]: return false
	return true
static func points(data: Dictionary) -> Array:
	var result=[]
	for portal in data.get("portals",[]):
		if portal.has("target_map"):
			result.append({"id":"waystone_"+data.id,"title":"Yol Taşı · "+data.title,"position":portal.source.duplicate()})
			break
	for landmark in data.get("landmarks",[]):
		if landmark.service=="altar": result.append({"id":landmark.id,"title":landmark.title,"position":landmark.position.duplicate()})
	return result
static func mark_visited(world) -> void:
	if not world.state.quest_flags.has("waypoints"): world.state.quest_flags.waypoints={}
	if not points(world.map_definition.data).is_empty(): world.state.quest_flags.waypoints[world.map_definition.data.id]=true
static func destinations(world) -> Array:
	var result=[]
	for id in world.state.quest_flags.get("waypoints",{}):
		if id==world.map_definition.data.id: continue
		var map=load("res://systems/world/map_definition.gd").new()
		if map.load_map(region_path(id)) and not points(map.data).is_empty(): result.append({"id":id,"title":map.data.title})
	result.sort_custom(func(a,b):return a.title<b.title)
	return result
static func departure_error(world) -> String:
	if not is_instance_valid(world) or not is_instance_valid(world.player) or world.player.dead: return "Yolculuk için hayatta olmalısın."
	var nearby=false
	for point in points(world.map_definition.data):
		if world.player.position.distance_to(Vector2(point.position[0],point.position[1]))<=160: nearby=true
	if not nearby: return "Bir yol taşına veya sunağa yaklaş (haritadaki mavi işaret)."
	for enemy in world.enemies:
		if is_instance_valid(enemy) and not enemy.dead and enemy.position.distance_to(world.player.position)<300: return "Yakında düşman var; güvenli yolculuk mümkün değil."
	if world.state.stamina<COST: return "Yolculuk için 10 dayanıklılık gerekiyor."
	return ""
static func travel(world,destination: String) -> Dictionary:
	var error=departure_error(world)
	if not error.is_empty(): return {"ok":false,"message":error}
	if destination==world.map_definition.data.id or not world.state.quest_flags.get("waypoints",{}).get(destination,false):
		return {"ok":false,"message":"Hedef bölgenin yol taşını önce ziyaret et."}
	var map=load("res://systems/world/map_definition.gd").new()
	var path=region_path(destination)
	if path.is_empty() or not map.load_map(path) or points(map.data).is_empty(): return {"ok":false,"message":"Geçersiz yolculuk hedefi."}
	var point=points(map.data)[0].position
	var arrival=Vector2(point[0],point[1]).move_toward(Vector2.ZERO,90)
	if not world.transition_region(path,arrival): return {"ok":false,"message":"Yolculuk başlatılamadı."}
	world.state.stamina-=COST
	world.state.changed.emit()
	return {"ok":true,"message":map.data.title+" bölgesine ulaştın. −10 dayanıklılık."}
