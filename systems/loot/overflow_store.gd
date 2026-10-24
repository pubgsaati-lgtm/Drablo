extends RefCounted
const MAX_ITEMS=8192
const MAX_BYTES=6*1024*1024
const MAX_ITEM_BYTES=4096
var state
func configure(model) -> void: state=model
static func validate_shape(flags: Dictionary) -> bool:
	if not flags.has("overflow_loot"): return true
	var items=flags.overflow_loot
	if not items is Array or items.size()>MAX_ITEMS: return false
	if JSON.stringify(items).to_utf8_buffer().size()>MAX_BYTES: return false
	for item in items:
		if not item is Dictionary: return false
	return true
static func can_accept_batch(model,count: int=8) -> bool:
	var items: Array=model.quest_flags.get("overflow_loot",[])
	return items.size()+count<=MAX_ITEMS and JSON.stringify(items).to_utf8_buffer().size()+count*MAX_ITEM_BYTES<=MAX_BYTES
static func valid_instance(model,raw: Variant) -> bool:
	if not raw is Dictionary or JSON.stringify(raw).to_utf8_buffer().size()>MAX_ITEM_BYTES: return false
	var candidate: Dictionary=model.normalized_instance(raw)
	if candidate.is_empty(): return false
	for key in ["rarity","item_level"]:
		if not candidate.has(key): continue
		var value=candidate[key]
		if not (value is int or value is float) or not is_finite(float(value)) or value!=floor(float(value)): return false
		if value<(0 if key=="rarity" else 1) or value>(4 if key=="rarity" else 100): return false
	for affix in candidate.affixes:
		if not affix is Dictionary: return false
		for mode in ["flat","percent"]:
			if not affix.has(mode): continue
			if not affix[mode] is Dictionary: return false
			for key in affix[mode]:
				var value=affix[mode][key]
				if not key is String or not (value is int or value is float) or not is_finite(float(value)) or absf(value)>100000: return false
	return true
static func owned_ids(model) -> Dictionary:
	var ids={}
	for id in model.bag.items: ids[id]=true
	for id in model.stash.items: ids[id]=true
	for id in preload("res://systems/party/party_equipment.gd").owned_ids(model.party.members): ids[id]=true
	for item in model.quest_flags.get('camp_gear',{}).get('equipment',{}).values(): ids[item.id]=true
	for drop in model.ground_loot:
		if drop.has("instance"): ids[drop.instance.id]=true
	for region in model.quest_flags.get("world_regions",{}).values():
		for drop in region.get("loot",[]):
			if drop.has("instance"): ids[drop.instance.id]=true
	return ids
static func validate_snapshot(model) -> bool:
	if not validate_shape(model.quest_flags): return false
	var seen=owned_ids(model)
	for item in model.quest_flags.get("overflow_loot",[]):
		if not valid_instance(model,item) or seen.has(item.id): return false
		seen[item.id]=true
	return true
func retain(instance: Dictionary) -> bool:
	if not valid_instance(state,instance): return false
	var items: Array=state.quest_flags.get("overflow_loot",[])
	if items.size()>=MAX_ITEMS or owned_ids(state).has(instance.id): return false
	for item in items:
		if item.id==instance.id: return false
	var candidate: Dictionary=state.normalized_instance(instance)
	if JSON.stringify(items).to_utf8_buffer().size()+JSON.stringify(candidate).to_utf8_buffer().size()+2>MAX_BYTES: return false
	items.append(candidate)
	state.quest_flags.overflow_loot=items
	state.changed.emit()
	return true
func claim(id: String) -> bool:
	var items: Array=state.quest_flags.get("overflow_loot",[])
	for index in range(items.size()):
		if items[index].id!=id: continue
		if not valid_instance(state,items[index]) or owned_ids(state).has(id): return false
		var candidate: Dictionary=state.normalized_instance(items[index])
		for destination in [state.bag,state.stash]:
			var at: Vector2i=destination._space(candidate)
			if at.x<0: continue
			candidate.x=at.x; candidate.y=at.y
			destination.items[id]=candidate
			items.remove_at(index)
			state.quest_flags.overflow_loot=items
			state.changed.emit()
			return true
		return false
	return false
