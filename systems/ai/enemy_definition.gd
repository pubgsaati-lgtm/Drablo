@tool
extends Resource
@export var id: String = "grave_guard"
@export var title: String = "Mezar Muhafızı"
@export_file var sprite_sheet := ""
@export var directions := 8
@export var frame_count := 1
@export var animation_fps := 8.0
@export var clips: Dictionary = {"idle":{"start":0,"count":1,"loop":true}}
@export var hp: float = 65.0
@export var damage: float = 9.0
@export var speed: float = 80.0
@export var aggro_range: float = 400.0
@export var attack_range: float = 55.0
@export var attack_cooldown: float = 1.25
@export var corpse_kind: String = "skeleton"
@export var boss: bool = false
@export var phase2_threshold: float = 0.5
@export var loot_table: String = "grave_guard"
@export_enum("melee", "charger", "caster", "summoner") var behavior: String = "melee"
@export var attack_element: String = "physical"
@export var phases: Array = []
@export var ai: Dictionary = {}
@export var respawn_seconds := 600.0
@export var patrol: Dictionary = {"day":[],"night":[]}
@export var patrol_interval := 8.0
@export var armor: float = 0.0
@export var resistances: Dictionary = {}
const PHASE_BOUNDS = {"hp_below":[0.01,0.99],"damage_multiplier":[0.1,10.0],"speed_multiplier":[0.1,4.0],"cooldown_multiplier":[0.1,5.0],"attack_range":[10.0,1500.0],"windup":[0.1,3.0],"special_cooldown":[0.5,120.0],"projectile_speed":[50.0,1500.0],"projectile_range":[50.0,2000.0],"charge_distance":[0.0,400.0]}
const AI_BOUNDS = {"leash_range":[100.0,4000.0],"retreat_below":[0.0,0.8],"preferred_range":[0.0,1000.0],"help_radius":[0.0,1000.0]}
static func bounded(value: Variant, low: float, high: float) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and value >= low and value <= high
static func validate_configuration(phase_data: Variant, ai_data: Variant) -> bool:
	if not phase_data is Array or phase_data.size() > 3 or not ai_data is Dictionary: return false
	var threshold = 1.0
	for phase in phase_data:
		if not phase is Dictionary or not phase.has("hp_below"): return false
		for key in phase:
			if key in ["behavior","attack_element"]:
				var choices = ["melee","charger","caster","summoner"] if key == "behavior" else ["physical","fire","cold","lightning","poison","shadow","bone"]
				if not phase[key] in choices: return false
			elif not PHASE_BOUNDS.has(key) or not bounded(phase[key],PHASE_BOUNDS[key][0],PHASE_BOUNDS[key][1]): return false
		if phase.hp_below >= threshold: return false
		threshold = phase.hp_below
	for key in ai_data:
		if not AI_BOUNDS.has(key) or not bounded(ai_data[key],AI_BOUNDS[key][0],AI_BOUNDS[key][1]): return false
	return true
func combat_profile(hp_fraction: float) -> Dictionary:
	var result = {"phase":1,"behavior":behavior,"attack_element":attack_element,"damage":damage,"speed":speed,"attack_cooldown":attack_cooldown,"attack_range":attack_range,"windup":0.38,"special_cooldown":4.5 if boss else 8.0,"projectile_speed":320.0,"projectile_range":600.0,"charge_distance":90.0}
	if not is_finite(hp_fraction): hp_fraction = 1.0
	if phases.is_empty():
		if boss and hp_fraction < phase2_threshold:
			result.phase=2; result.damage=damage*4.0/3.0; result.special_cooldown=2.8
		return result
	for index in range(phases.size()):
		var phase: Dictionary = phases[index]
		if hp_fraction > phase.hp_below: break
		result.phase=index+2
		for key in phase:
			match key:
				"hp_below": pass
				"damage_multiplier": result.damage=damage*phase[key]
				"speed_multiplier": result.speed=speed*phase[key]
				"cooldown_multiplier": result.attack_cooldown=attack_cooldown*phase[key]
				_: result[key]=phase[key]
	return result
static func validate_animation(path: Variant, direction_count: Variant, frames: Variant, fps: Variant, animations: Variant) -> bool:
	if not path is String or direction_count != 8 or not bounded(frames,1,128) or frames != floor(float(frames)) or not bounded(fps,0.1,60): return false
	if not animations is Dictionary or not animations.has("idle") or animations.size()>12: return false
	for key in animations:
		if not key in ["idle","walk","run","attack","cast","hurt","death","block","dodge","interact","sit","sleep"]: return false
		var clip=animations[key]
		if not clip is Dictionary or not bounded(clip.get("start"),0,frames-1) or not bounded(clip.get("count"),1,frames) or not clip.get("loop") is bool: return false
		if clip.start!=floor(float(clip.start)) or clip.count!=floor(float(clip.count)) or clip.start+clip.count>frames: return false
	if path.is_empty(): return true
	if not path.begins_with("res://") or path.contains("..") or not path.get_extension().to_lower() in ['png','webp','jpg','jpeg','svg','tres','res'] or not FileAccess.file_exists(path): return false
	var texture=preload('res://systems/animation/asset_cache.gd').texture(path)
	return texture is Texture2D and texture.get_width()>=frames and texture.get_height()>=8
static func validate_patrol(points: Variant) -> bool:
	if not points is Dictionary: return false
	for key in points:
		if not key in ["day","night"] or not points[key] is Array or points[key].size()>16: return false
		for point in points[key]:
			if not point is Array or point.size()!=2 or not bounded(point[0],-1000,1000) or not bounded(point[1],-1000,1000): return false
	return true
func validate() -> bool:
	if not bounded(respawn_seconds,0,86400) or not bounded(patrol_interval,1,600) or not validate_patrol(patrol): return false
	if not validate_animation(sprite_sheet,directions,frame_count,animation_fps,clips): return false
	if not bounded(armor, 0, 10000): return false
	for element in resistances:
		if not element in ["fire","cold","lightning","poison","curse","holy"] or not bounded(resistances[element],0,0.75): return false
	if not validate_configuration(phases,ai): return false
	if not behavior in ["melee","charger","caster","summoner"] or not attack_element in ["physical","fire","cold","lightning","poison","shadow","bone"]: return false
	if id.is_empty() or id.length() > 64 or title.is_empty() or title.length() > 100 or loot_table.is_empty() or loot_table.length() > 64: return false
	if not corpse_kind in ["skeleton", "mage", "beast", "none"]: return false
	for stat in [hp, damage, speed, aggro_range, attack_range, attack_cooldown, phase2_threshold]:
		if not is_finite(stat): return false
	return hp >= 1 and hp <= 100000 and damage >= 0 and damage <= 10000 and speed >= 0 and speed <= 1000 and aggro_range >= 1 and aggro_range <= 3000 and attack_range >= 1 and attack_range <= aggro_range and attack_cooldown >= 0.1 and attack_cooldown <= 120 and phase2_threshold > 0 and phase2_threshold < 1
