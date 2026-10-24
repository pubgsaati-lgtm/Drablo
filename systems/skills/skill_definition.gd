@tool
extends Resource
class_name SkillDefinition
@export var id := ""
@export var title := ""
@export var tree := ""
@export var description := ""
@export_file var icon_path := ""
@export_file var animation_path := ""
@export_file var sound_path := ""
@export_file var projectile_path := ""
@export var animation_frames := 1
@export var animation_fps := 12.0
@export var required_level := 1
@export var max_rank := 3
@export var point_cost := 1
@export var prerequisites: Dictionary = {}
@export var passive := false
@export var mana_cost := 0.0
@export var stamina_cost := 0.0
@export var cooldown := 0.0
@export var health_cost := 0.0
@export var resource_cost: Dictionary = {}
@export var required_form := ""
@export var requires_stealth := false
@export var effects: Array[Dictionary] = []
@export var modifiers: Dictionary = {}

func effects_at(rank: int) -> Array:
	var result: Array = effects.duplicate(true)
	for effect in result:
		for key in ["power", "duration", "radius", "distance"]:
			if effect.has(key):
				effect[key] = float(effect[key]) * (1.0 + 0.15 * maxi(rank - 1, 0))
	return result


const EFFECT_TYPES := ["attack","execute","bleed","whirlwind","dash","shield","stun","weaken","vulnerable","fear","buff","heal","stamina","knockback","projectile","raise","corpse_explosion","drain","heal_party","summon_buff","trap","resource","stealth","form","cleanse","mana","zone","chain","pull","teleport","world_action","ward","sacrifice","revive_party"]
static func safe_id(value: Variant) -> bool:
	if not value is String or value.is_empty() or value.length()>64: return false
	for character in value:
		if not character in "abcdefghijklmnopqrstuvwxyz0123456789_": return false
	return true
static func finite_number(value: Variant,low: float=0,high: float=100000) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and value>=low and value<=high
static func valid_modifiers(value: Variant) -> bool:
	if not value is Dictionary: return false
	var stats=preload("res://systems/attributes/stat_calculator.gd").calculate()
	for mode in value:
		if not mode in ["flat","percent"] or not value[mode] is Dictionary: return false
		for stat in value[mode]:
			if not stats.has(stat) or not finite_number(value[mode][stat],-10000,10000): return false
	return true
static func valid_effect(effect: Variant,depth: int=0) -> bool:
	if depth>3 or not effect is Dictionary or not effect.get("type") is String or not effect.type in EFFECT_TYPES: return false
	if effect.has("texture") and not valid_texture_path(effect.texture): return false
	for key in ["power","duration","radius","distance","range","speed","interval","jump_radius","falloff","spread","aoe","life_steal","heal_fraction","bonus","threshold","missing_health_bonus","ratio","disease","injury"]:
		if effect.has(key) and not finite_number(effect[key]): return false
	for key in ["count","pierce","max_targets"]:
		if effect.has(key) and (not finite_number(effect[key],0,32) or effect[key]!=floor(float(effect[key]))): return false
	for key in ["follows","requires_hit"]:
		if effect.has(key) and not effect[key] is bool: return false
	if effect.has("element") and not effect.element in ["physical","fire","cold","ice","lightning","poison","curse","blood","shadow","holy","bone","true"]: return false
	if effect.has("modifiers") and not valid_modifiers(effect.modifiers): return false
	var required: Array=[]
	match effect.type:
		"attack": required=["power","radius"]
		"execute": required=["power","radius","threshold","bonus"]
		"bleed","corpse_explosion","weaken","vulnerable": required=["power","radius"]
		"whirlwind": required=["power","radius","duration","interval"]
		"stun","fear": required=["duration","radius"]
		"dash","teleport": required=["distance"]
		"shield","stealth","ward": required=["power","duration"]
		"buff": required=["duration","modifiers"]
		"heal","heal_party","mana","stamina","sacrifice": required=["power"]
		"knockback": required=["distance","radius"]
		"projectile": required=["power","speed","range"]
		"drain": required=["power","radius","heal_fraction"]
		"summon_buff": required=["power","duration"]
		"trap": required=["power","duration","radius","status"]
		"resource": required=["resource","power"]
		"form": required=["form","duration","modifiers"]
		"zone": required=["radius","duration","interval","pulse"]
		"chain": required=["power","radius","count","jump_radius","falloff"]
		"pull": required=["power","radius"]
		"world_action": required=["action"]
	if not effect.has_all(required): return false
	if effect.type=='raise':
		if not effect.get('kind','skeleton') in ['skeleton','zombie','dead_warrior','spirit']: return false
		if effect.has('duration') and not finite_number(effect.duration,0.1,86400): return false
		if effect.has('max_age') and not finite_number(effect.max_age,0,1800): return false
		if effect.has('elite_mana_cost') and not finite_number(effect.elite_mana_cost,0,1000): return false
		if effect.has('allow_elite') and not effect.allow_elite is bool: return false
		if effect.has('corpse_kinds'):
			if not effect.corpse_kinds is Array or effect.corpse_kinds.is_empty(): return false
			for kind in effect.corpse_kinds:
				if not kind in ['skeleton','mage','beast']: return false
	for key in ["duration","interval","range","speed","count"]:
		if key in required and float(effect[key])<=0: return false
	if effect.type in ["weaken","vulnerable"] and not effect.has("duration"): return false
	if effect.type=="bleed" and not effect.has("duration"): return false
	if effect.type=="trap" and not effect.status in ["stun","slow","poison","freeze","fear"]: return false
	if effect.type=="resource" and not effect.resource in ["rage","focus","spirit"]: return false
	if effect.type=="form" and not safe_id(effect.form): return false
	if effect.type=="world_action" and not effect.action in ["steal","unlock","disarm","reveal","weather"]: return false
	if effect.type=="world_action" and effect.action=="weather" and not effect.get("weather", "clear") in ["clear","rain","storm","fog","snow","blizzard","heatwave"]: return false
	if effect.has("statuses"):
		if not effect.statuses is Array: return false
		for status in effect.statuses:
			if not status in ["poison","burn","freeze","weaken","vulnerable","fear","stun"]: return false
	if effect.type=="zone":
		if not effect.pulse is Array or effect.pulse.is_empty() or effect.pulse.size()>12: return false
		for pulse in effect.pulse:
			if not valid_effect(pulse,depth+1): return false
			if pulse.type in ["zone","world_action","raise","revive_party","form","stealth","sacrifice"]: return false
	return true
static func valid_texture_path(path: Variant) -> bool:
	if not path is String: return false
	if path.is_empty(): return true
	if not path.begins_with("res://") or path.contains("..") or not ResourceLoader.exists(path): return false
	return ResourceLoader.load(path) is Texture2D
static func valid_sound_path(path: Variant) -> bool:
	if not path is String:return false
	if path.is_empty():return true
	if not path.begins_with("res://") or path.contains("..") or path.contains("\\") or not ResourceLoader.exists(path):return false
	var stream=ResourceLoader.load(path)
	return stream is AudioStream and stream.get_length()>0 and stream.get_length()<=30
func validate() -> bool:
	if not valid_sound_path(sound_path):return false
	for path in [icon_path,animation_path,projectile_path]:
		if not valid_texture_path(path): return false
	if animation_frames < 1 or animation_frames > 64 or not finite_number(animation_fps,0.1,60): return false
	if not animation_path.is_empty():
		var texture: Texture2D = load(animation_path)
		if texture.get_width() < animation_frames or texture.get_width() % animation_frames != 0: return false
	if not safe_id(id) or not safe_id(tree) or title.is_empty() or title.length()>100 or description.length()>6000: return false
	if required_level<1 or required_level>100 or max_rank<1 or max_rank>20 or point_cost<1 or point_cost>100: return false
	for value in [mana_cost,stamina_cost,health_cost,cooldown]:
		if not finite_number(value): return false
	if not required_form.is_empty() and not safe_id(required_form): return false
	for resource in resource_cost:
		if not resource in ["rage","focus","spirit"] or not finite_number(resource_cost[resource],0,100): return false
	for prerequisite in prerequisites:
		if not safe_id(prerequisite) or prerequisite==id or not finite_number(prerequisites[prerequisite],1,20) or prerequisites[prerequisite]!=floor(float(prerequisites[prerequisite])): return false
	if not valid_modifiers(modifiers): return false
	if passive: return effects.is_empty() and not modifiers.is_empty()
	if effects.is_empty() or effects.size()>16: return false
	for effect in effects:
		if not valid_effect(effect): return false
	return true
