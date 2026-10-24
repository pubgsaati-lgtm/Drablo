extends RefCounted
const DECAYED_AFTER=600.0
const DUST_AFTER=1800.0
static func validate(data: Variant) -> bool:
	if not data is Dictionary or data.size()>1000: return false
	for id in data:
		if not id is String or id.is_empty() or id.length()>128: return false
		var entry=data[id]
		if not entry is Dictionary or not entry.has_all(['age','kind','elite']): return false
		if not (entry.age is int or entry.age is float) or not is_finite(float(entry.age)) or entry.age<0 or entry.age>DUST_AFTER: return false
		if not entry.kind in ['skeleton','mage','beast'] or not entry.elite is bool: return false
	return true
static func register(state,id: String,kind: String,elite: bool=false) -> void:
	if id.is_empty() or not kind in ['skeleton','mage','beast']: return
	if not state.quest_flags.has('corpse_decay'): state.quest_flags.corpse_decay={}
	var entries: Dictionary=state.quest_flags.corpse_decay
	# Registration is idempotent: reloading a dead actor cannot reset its age.
	if entries.has(id) or entries.size()>=1000: return
	entries[id]={'age':0.0,'kind':kind,'elite':elite}
static func tick(state,delta: float) -> void:
	if not is_finite(delta) or delta<=0 or not state.quest_flags.has('corpse_decay'): return
	for entry in state.quest_flags.corpse_decay.values():
		entry.age=minf(DUST_AFTER,float(entry.age)+minf(delta,86400))
static func age(state,id: String) -> float:
	return float(state.quest_flags.get('corpse_decay',{}).get(id,{}).get('age',0))
static func usable(state,id: String) -> bool:
	return age(state,id)<DUST_AFTER and not state.party.used_corpses.has(id)
static func summon_kind(state,id: String,original: String) -> String:
	return 'skeleton' if age(state,id)>=DECAYED_AFTER else original
