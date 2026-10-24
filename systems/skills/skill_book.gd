extends RefCounted
const Catalog = preload("res://data/skills/warrior_catalog.gd")
var catalog: Dictionary = Catalog.build()
var ranks: Dictionary = {}
var cooldowns: Dictionary = {}
var resources: Dictionary = {"rage":0.0,"focus":0.0,"spirit":0.0}

func _init(class_id: String = "warrior") -> void:
	match class_id:
		"necromancer": catalog = preload("res://data/skills/necromancer_catalog.gd").build()
		"hunter": catalog = preload("res://data/skills/hunter_catalog.gd").build()
		"warrior": catalog = Catalog.build()
		_: catalog = preload("res://data/skills/extended_catalog.gd").build(class_id)
	load_custom(class_id)

func learn(id: String, level: int, available_points: int) -> Dictionary:
	var error := learning_error(id, level, available_points)
	if error != "": return {"ok":false, "error":error, "cost":0}
	ranks[id] = int(ranks.get(id, 0)) + 1
	return {"ok":true, "cost":catalog[id].point_cost}

func learning_error(id: String, level: int, available_points: int) -> String:
	if not catalog.has(id): return "unknown_skill"
	var skill = catalog[id]
	if level < skill.required_level: return "level_required"
	if int(ranks.get(id, 0)) >= skill.max_rank: return "max_rank"
	if available_points < skill.point_cost: return "skill_points"
	for prerequisite in skill.prerequisites:
		if int(ranks.get(prerequisite, 0)) < skill.prerequisites[prerequisite]: return "prerequisite"
	return ""

func cast(id: String, mana: float, stamina: float, bonus: int = 0) -> Dictionary:
	if not catalog.has(id) or int(ranks.get(id, 0)) < 1: return {"ok":false, "error":"unlearned"}
	var skill = catalog[id]
	if skill.passive: return {"ok":false, "error":"passive"}
	if float(cooldowns.get(id, 0.0)) > 0.0: return {"ok":false, "error":"cooldown"}
	if not is_finite(mana) or mana < skill.mana_cost: return {"ok":false, "error":"mana"}
	if not is_finite(stamina) or stamina < skill.stamina_cost: return {"ok":false, "error":"stamina"}
	cooldowns[id] = skill.cooldown
	return {"ok":true, "id":id, "mana_cost":skill.mana_cost, "stamina_cost":skill.stamina_cost, "effects":skill.effects_at(int(ranks[id])+clampi(bonus,0,5))}

func tick(delta: float) -> void:
	if not is_finite(delta) or delta <= 0: return
	for id in cooldowns.keys():
		cooldowns[id] = maxf(0.0, cooldowns[id] - delta)
		if cooldowns[id] <= 0: cooldowns.erase(id)

func passive_modifiers(bonuses: Dictionary = {}) -> Array:
	var result: Array = []
	for id in ranks:
		if not catalog[id].passive: continue
		var modifier: Dictionary = catalog[id].modifiers.duplicate(true)
		for mode in modifier:
			for stat in modifier[mode]: modifier[mode][stat] *= int(ranks[id])+clampi(int(bonuses.get(id,0)),0,5)
		result.append(modifier)
	return result

func spent_points() -> int:
	var spent := 0
	for id in ranks: spent += int(ranks[id]) * catalog[id].point_cost
	return spent

func respec() -> int:
	var refund := spent_points()
	ranks.clear()
	# Keep cooldowns: respec cannot bypass a running cooldown.
	return refund

func to_dict() -> Dictionary:
	return {"ranks":ranks.duplicate(), "cooldowns":cooldowns.duplicate(), "resources":resources.duplicate()}

func restore(data: Dictionary, level: int, earned_points: int) -> bool:
	if not data.get("ranks") is Dictionary: return false
	var candidate: Dictionary = data.ranks
	var spent := 0
	for id in candidate:
		if not id is String or not catalog.has(id): return false
		var rank = candidate[id]
		if not (rank is int or rank is float) or not is_finite(float(rank)): return false
		if float(rank) != floor(float(rank)) or rank < 1 or rank > catalog[id].max_rank: return false
		if level < catalog[id].required_level: return false
		spent += int(rank) * catalog[id].point_cost
	for id in candidate:
		for prerequisite in catalog[id].prerequisites:
			if float(candidate.get(prerequisite, 0)) < catalog[id].prerequisites[prerequisite]: return false
	if spent > earned_points: return false
	var saved_cooldowns = data.get("cooldowns", {})
	if not saved_cooldowns is Dictionary: return false
	for id in saved_cooldowns:
		if not id is String or not catalog.has(id) or catalog[id].passive: return false
		var remaining = saved_cooldowns[id]
		if not (remaining is int or remaining is float) or not is_finite(float(remaining)): return false
		if remaining < 0 or remaining > catalog[id].cooldown: return false
	var saved_resources = data.get("resources", {"rage":0.0,"focus":0.0,"spirit":0.0})
	if not saved_resources is Dictionary: return false
	for key in saved_resources:
		if not resources.has(key): return false
		var value = saved_resources[key]
		if not (value is int or value is float) or not is_finite(float(value)) or value < 0 or value > 100: return false
	resources = {"rage":0.0,"focus":0.0,"spirit":0.0}
	for key in saved_resources: resources[key] = float(saved_resources[key])
	ranks = {}
	for id in candidate: ranks[id] = int(candidate[id])
	cooldowns.clear()
	for id in saved_cooldowns:
		if saved_cooldowns[id] > 0: cooldowns[id] = float(saved_cooldowns[id])
	return true



func load_custom(class_id: String) -> void:
	var definition_script=preload("res://systems/skills/skill_definition.gd")
	if not definition_script.safe_id(class_id): return
	var directory="res://data/skills/custom/"+class_id
	if not DirAccess.dir_exists_absolute(directory): return
	var candidates: Dictionary=catalog.duplicate()
	for file in DirAccess.get_files_at(directory):
		if not file.ends_with(".tres") or not definition_script.safe_id(file.get_basename()): continue
		var definition=load(directory+"/"+file)
		if definition is Resource and definition.get_script()==definition_script and definition.validate() and definition.id==file.get_basename(): candidates[definition.id]=definition
	# Do not activate dangling requirements or cycles, including overridden baseline skills.
	for id in candidates:
		if not valid_dependency(id,candidates,[]): return
	catalog=candidates
func valid_dependency(id: String,definitions: Dictionary,visiting: Array) -> bool:
	if visiting.has(id) or not definitions.has(id): return false
	var path=visiting.duplicate(); path.append(id)
	for prerequisite in definitions[id].prerequisites:
		if not definitions.has(prerequisite) or definitions[id].prerequisites[prerequisite]>definitions[prerequisite].max_rank: return false
		if not valid_dependency(prerequisite,definitions,path): return false
	return true
