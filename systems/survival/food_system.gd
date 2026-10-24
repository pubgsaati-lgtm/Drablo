extends RefCounted
static var profiles: Dictionary=JSON.parse_string(FileAccess.get_file_as_string('res://data/survival/food_profiles.json'))
static func handles(id: String) -> bool: return profiles.has(id)
static func age(item: Dictionary) -> float:
	for affix in item.get('affixes',[]):
		if affix is Dictionary and affix.get('id')=='freshness': return float(affix.get('age',0))
	return 0.0
static func valid_item(item: Dictionary) -> bool:
	var seen=false
	for affix in item.get('affixes',[]):
		if not affix is Dictionary or affix.get('id')!='freshness': continue
		if seen: return false
		seen=true
		var value=affix.get('age')
		if not (value is float or value is int) or not is_finite(float(value)) or value<0 or value>86400: return false
	return true
static func spoiled(item: Dictionary) -> bool:
	return handles(item.definition_id) and age(item)>=profiles[item.definition_id].lifetime
static func tick_items(items: Dictionary,delta: float) -> void:
	for item in items.values():
		if not handles(item.definition_id): continue
		var current=minf(86400,age(item)+delta)
		item.affixes=item.affixes.filter(func(a): return not(a is Dictionary and a.get('id')=='freshness'))
		item.affixes.append({'id':'freshness','age':current,'title':'Bozulmuş' if current>=profiles[item.definition_id].lifetime else 'Taze'})
static func tick(state,delta: float) -> void:
	if not is_finite(delta) or delta<=0: return
	tick_items(state.bag.items,minf(delta,86400))
	tick_items(state.stash.items,minf(delta,86400))
	for item in state.quest_flags.get('overflow_loot',[]):
		tick_items({item.id:item},minf(delta,86400))
	for member in state.party.members:
		if not member.has('inventory'): continue
		for item in member.inventory.items:
			var single={item.id:item}; tick_items(single,minf(delta,86400))
static func tick_world(world,delta: float) -> void:
	if not is_finite(delta) or delta<=0: return
	tick(world.state,delta)
	for drop in world.drops:
		if not handles(drop.item_id): continue
		if drop.instance_data.is_empty():
			var grid=preload('res://systems/inventory/grid_inventory.gd').new(world.state.definitions)
			var id=grid.add_item(drop.item_id)
			if id.is_empty(): continue
			drop.instance_data=grid.items[id]
		tick_items({drop.instance_data.id:drop.instance_data},minf(delta,86400))
	var active_id: String=world.map_definition.data.id
	for region_id in world.state.quest_flags.get('world_regions',{}):
		if region_id==active_id: continue
		for drop in world.state.quest_flags.world_regions[region_id].get('loot',[]):
			if not handles(drop.item): continue
			if not drop.has('instance'):
				var grid=preload('res://systems/inventory/grid_inventory.gd').new(world.state.definitions)
				var id=grid.add_item(drop.item)
				if id.is_empty(): continue
				drop.instance=grid.items[id]
			tick_items({drop.instance.id:drop.instance},minf(delta,86400))
	# These are mirrors, not separate owners. Copy the live state after aging once.
	var mirror: Array=[]
	for drop in world.drops:
		var entry={'item':drop.item_id,'x':drop.position.x,'y':drop.position.y}
		if not drop.instance_data.is_empty(): entry.instance=drop.instance_data.duplicate(true)
		mirror.append(entry)
	world.state.ground_loot=mirror
	if world.state.quest_flags.get('world_regions',{}).has(active_id):
		world.state.quest_flags.world_regions[active_id].loot=mirror.duplicate(true)
static func consume(state,id: String) -> bool:
	if not state.bag.items.has(id): return false
	var item=state.bag.items[id]
	if item.locked or item.location!='bag' or not handles(item.definition_id): return false
	var profile=profiles[item.definition_id]
	var bad=spoiled(item)
	state.survival.eat(float(profile.get('hunger',0))*(0.25 if bad else 1.0))
	state.survival.drink(float(profile.get('thirst',0)))
	var poison=float(profile.get('poison',0))+(30 if bad else 0)
	if poison>0:
		state.survival.disease=minf(100,state.survival.disease+poison)
		state.survival.apply_condition('food_poisoning')
	elif not bad:
		state.survival.disease=maxf(0,state.survival.disease-float(profile.get('treatment',0)))
		state.hp=minf(state.max_hp(),state.hp+float(profile.get('healing',0)))
		state.survival.body_temperature=minf(38,state.survival.body_temperature+float(profile.get('warmth',0)))
	item.quantity-=1
	if item.quantity<=0: state.bag.items.erase(id)
	state.changed.emit(); return true
