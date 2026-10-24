extends RefCounted
const Grid=preload('res://systems/inventory/grid_inventory.gd')
static var item_resources: Dictionary={}
static var shapes: Dictionary={}
var state
func configure(value) -> void: state=value
static func load_items() -> void:
	if not shapes.is_empty(): return
	for file in DirAccess.get_files_at('res://data/items'):
		if not file.ends_with('.tres'): continue
		var item=load('res://data/items/'+file)
		if item == null or item.get_script()!=preload('res://systems/inventory/item_definition.gd'): continue
		item_resources[item.id]=item
		shapes[item.id]=preload('res://systems/character/class_registry.gd').item_shape(item)
static func member_inventory(member: Dictionary):
	load_items()
	var grid=Grid.new(shapes,5,4)
	if member.has('inventory') and not grid.restore(member.inventory): return null
	for item in grid.items.values():
		for affix in item.affixes:
			if not affix is Dictionary: return null
			for mode in ['flat','percent']:
				if not affix.has(mode): continue
				if not affix[mode] is Dictionary: return null
				for key in affix[mode]:
					var value=affix[mode][key]
					if not key is String or not (value is int or value is float) or not is_finite(float(value)) or absf(value)>100000: return null
	return grid
func inventory(member_id: String):
	var member=state.party.find_member(member_id)
	return member_inventory(member) if member!=null else null
func give(member_id: String,item_id: String) -> bool:
	var member=state.party.find_member(member_id)
	if member==null or member.hp<=0: return false
	var pack=inventory(member_id)
	if pack==null or not state.bag.transfer_to(item_id,pack): return false
	member.inventory=pack.serialize(); state.changed.emit(); return true
func take(member_id: String,item_id: String) -> bool:
	var member=state.party.find_member(member_id)
	if member==null: return false
	var pack=inventory(member_id)
	if pack==null or not pack.transfer_to(item_id,state.bag): return false
	member.inventory=pack.serialize()
	if member.get('expired',false) and pack.items.is_empty(): state.party.members.erase(member)
	state.changed.emit(); return true
func equip(member_id: String,item_id: String,slot: String) -> bool:
	var member=state.party.find_member(member_id)
	if member==null or member.hp<=0 or not member.kind in ['guard','priest','skeleton','skeleton_mage','dead_warrior']: return false
	var pack=inventory(member_id)
	if pack==null or not pack.items.has(item_id): return false
	var definition=item_resources[pack.items[item_id].definition_id]
	if member.level<definition.required_level: return false
	for attribute in definition.required_attributes:
		if 10+member.level*2<definition.required_attributes[attribute]: return false
	if not pack.equip(item_id,slot): return false
	member.inventory=pack.serialize(); state.changed.emit(); return true
func unequip(member_id: String,slot: String) -> bool:
	var member=state.party.find_member(member_id)
	var pack=inventory(member_id)
	if member==null or pack==null or not pack.unequip(slot): return false
	member.inventory=pack.serialize(); state.changed.emit(); return true
func treat(member_id: String,item_id: String) -> bool:
	var member=state.party.find_member(member_id)
	if member==null or member.hp<=0 or not state.bag.items.has(item_id): return false
	var item=state.bag.items[item_id]
	if item.locked or item.location!='bag': return false
	var definition=state.ITEMS[item.definition_id]
	if definition.kind!='consumable' or not definition.use_effect in ['heal','bandage','medicine']: return false
	if member.hp>=member.max_hp and float(member.get('injury',0))<=0: return false
	state.party.heal_member(member_id,maxf(1,definition.power))
	if definition.use_effect in ['bandage','medicine']: member.injury=maxf(0,float(member.get('injury',0))-35)
	item.quantity-=1
	if item.quantity<=0: state.bag.items.erase(item_id)
	state.changed.emit(); return true
static func bonuses(member: Dictionary) -> Dictionary:
	var result={'damage':0.0,'armor':0.0,'speed':1.0,'heal':0.0}
	if not member.has('inventory'): return result
	var pack=member_inventory(member)
	if pack==null: return result
	var modifiers: Array=[]
	for slot in pack.equipment:
		var id=pack.equipment[slot]
		if id.is_empty() or pack.items[id].durability<=0: continue
		var item=pack.items[id]; var definition=item_resources[item.definition_id]
		if slot=='main_hand': result.damage+=definition.power
		modifiers.append(definition.modifiers)
		modifiers.append_array(item.affixes)
	var calculator=preload('res://systems/attributes/stat_calculator.gd')
	var baseline=calculator.calculate()
	var modified=calculator.calculate({},1,modifiers)
	result.damage+=modified.physical_damage-baseline.physical_damage
	result.armor=maxf(0,modified.armor-baseline.armor)
	result.speed=maxf(0.1,modified.movement_speed/baseline.movement_speed)
	result.heal=maxf(0,modified.magical_damage-baseline.magical_damage)
	return result
static func valid_members(members: Array) -> bool:
	var ids: Array=[]
	for member in members:
		var pack=member_inventory(member)
		if pack==null: return false
		for id in pack.items:
			if id in ids: return false
			ids.append(id)
	return true
static func owned_ids(members: Array) -> Array:
	var result: Array=[]
	for member in members:
		var pack=member_inventory(member)
		if pack!=null: result.append_array(pack.items.keys())
	return result
