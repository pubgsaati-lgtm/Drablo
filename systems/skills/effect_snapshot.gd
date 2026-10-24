extends RefCounted
const Definition=preload("res://systems/skills/skill_definition.gd")
static func num(value:Variant,low:float=0,high:float=100000)->bool: return Definition.finite_number(value,low,high)
static func point(value:Variant)->bool: return value is Array and value.size()==2 and num(value[0],-100000,100000) and num(value[1],-100000,100000)
static func identity(value:Variant)->bool: return value is String and not value.is_empty() and value.length()<=128
static func json_safe(value:Variant,depth:int=0)->bool:
	if depth>16: return false
	if value==null or value is String or value is bool: return true
	if value is int or value is float: return is_finite(float(value))
	if value is Array:
		if value.size()>512: return false
		for child in value:
			if not json_safe(child,depth+1): return false
		return true
	if value is Dictionary:
		if value.size()>512: return false
		for key in value:
			if not key is String or not json_safe(value[key],depth+1): return false
		return true
	return false
static func statuses(value:Variant)->bool:
	if not value is Dictionary or value.size()>16: return false
	for key in value:
		if not key in ["shock","poison","burn","freeze","weaken","vulnerable","fear","stun"]: return false
		if not value[key] is Dictionary or not num(value[key].get("remaining")) or not num(value[key].get("power")): return false
	return true
static func entries(value:Variant,limit:int=128)->bool: return value is Array and value.size()<=limit
static func validate(data:Variant)->bool:
	if not data is Dictionary or not json_safe(data): return false
	if not num(data.get("version"),1,1) or not data.has_all(["buffs","shield","statuses","enemies","traps","periodic","archetype","resources"]): return false
	if not entries(data.buffs) or not entries(data.enemies,1000) or not entries(data.traps,12) or not entries(data.periodic): return false
	for buff in data.buffs:
		if not buff is Dictionary or not num(buff.get("remaining")) or not Definition.valid_modifiers(buff.get("modifier")): return false
		if buff.has("form") and not buff.form is bool: return false
	if not data.shield is Dictionary or not num(data.shield.get("amount")) or not num(data.shield.get("remaining")): return false
	if not statuses(data.statuses): return false
	var ids:Dictionary={}
	for enemy in data.enemies:
		if not enemy is Dictionary or not identity(enemy.get("id")) or ids.has(enemy.id) or not statuses(enemy.get("statuses")): return false
		ids[enemy.id]=true
	for trap in data.traps:
		if not trap is Dictionary or not point(trap.get("at")) or not num(trap.get("remaining")) or not num(trap.get("arming"),-100000,100000): return false
		if not Definition.valid_effect(trap.get("effect")) or trap.effect.type!="trap": return false
	for periodic in data.periodic:
		if not periodic is Dictionary or not periodic.get("type") in ["bleed","whirlwind"]: return false
		for key in ["remaining","until_tick","interval"]:
			if not num(periodic.get(key)): return false
		if periodic.interval<=0 or not Definition.valid_effect(periodic.get("effect")) or periodic.effect.type!=periodic.type: return false
		if periodic.type=="bleed" and not identity(periodic.get("target_id")): return false
		if periodic.effect.has("origin") and not point(periodic.effect.origin): return false
	if not data.resources is Dictionary: return false
	for key in data.resources:
		if not key in ["rage","focus","spirit"] or not num(data.resources[key],0,100): return false
	var extra=data.archetype
	if not extra is Dictionary or not extra.has_all(["zones","wards","stealth_time","stealth_power","form_time","form_id"]): return false
	for key in ["stealth_time","stealth_power","form_time"]:
		if not num(extra[key]): return false
	if not extra.form_id is String or (extra.form_id!="" and not Definition.safe_id(extra.form_id)): return false
	if not entries(extra.zones,12) or not entries(extra.wards): return false
	for zone in extra.zones:
		if not zone is Dictionary or not point(zone.get("at")) or not num(zone.get("remaining")) or not num(zone.get("next")): return false
		if not Definition.valid_effect(zone.get("effect")) or zone.effect.type!="zone": return false
	for ward in extra.wards:
		if not ward is Dictionary: return false
		for key in ["remaining","radius","power"]:
			if not num(ward.get(key)): return false
	return true
static func encode(value:Variant)->Variant:
	if value is Vector2: return [value.x,value.y]
	if value is Array:
		var result:Array=[]
		for child in value: result.append(encode(child))
		return result
	if value is Dictionary:
		var result:Dictionary={}
		for key in value: result[key]=encode(value[key])
		return result
	return value
