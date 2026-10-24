extends SceneTree
const State=preload('res://systems/character/game_state.gd')
class Arena extends Node2D:
	var state
	func show_damage(_amount,_position): pass
var failures:=0
func check(ok:bool,label:String):
	print(('PASS: ' if ok else 'FAIL: ')+label)
	if not ok: failures+=1
func _initialize():
	if not ResourceLoader.exists('res://systems/party/party_equipment.gd'):
		check(false,'party equipment service exists'); quit(1); return
	var state=State.new(); state.new_character('Party')
	state.party.recruit('guard','guard_one')
	var service=load('res://systems/party/party_equipment.gd').new(); service.configure(state)
	var id=state.bag.add_item('iron_sword',1,[{'flat':{'physical_damage':7}}],73)
	var before=state.bag.items[id].duplicate(true)
	check(service.give('guard_one',id),'give existing instance to companion')
	var pack=service.inventory('guard_one')
	check(not state.bag.items.has(id) and pack.items[id].affixes==before.affixes and pack.items[id].durability==73,'UUID affixes durability preserved')
	var member=state.party.find_member('guard_one')
	var base=state.party.combat_profile(member).damage
	check(service.equip('guard_one',id,'main_hand'),'companion equips weapon')
	check(state.party.combat_profile(member).damage>base,'equipment and affixes increase actual combat profile')
	var duplicate=state.party.to_dict()
	var second=duplicate.members[0].duplicate(true); second.id='duplicate_owner'; duplicate.members.append(second)
	check(not state.party.valid(duplicate),'duplicate UUID across companion inventories rejected')
	var armor=state.bag.add_item('chain_mail')
	check(service.give('guard_one',armor) and service.equip('guard_one',armor,'chest'),'companion equips armor')
	var arena=Arena.new(); arena.state=state
	var actor=preload('res://systems/party/companion.gd').new(); actor.world=arena; actor.member=member
	var hp_before=member.hp
	actor.take_damage(10,Vector2.ZERO)
	check(hp_before-member.hp<10,'real companion damage applies equipment armor')
	actor.free(); arena.free()
	var snapshot=state.to_dict(); var restored=State.new()
	var saved_ok=restored.restore(JSON.parse_string(JSON.stringify(snapshot)))
	check(saved_ok,'party gear saves and restores')
	var malformed=snapshot.duplicate(true)
	var cloned=service.inventory('guard_one').items[id].duplicate(true)
	cloned.location='bag'; cloned.x=0; cloned.y=0
	malformed.bag.items.append(cloned)
	var unchanged=restored.to_dict()
	check(not restored.restore(malformed) and restored.to_dict()==unchanged,'player companion duplicate UUID rejected atomically')
	malformed=snapshot.duplicate(true)
	malformed.quest_flags.world_regions={'test_region':{'enemies':{},'npcs':{},'containers':{},'map_cells':{},'camp':{'x':0,'y':0,'fuel':0},'loot':[{'item':cloned.definition_id,'x':0,'y':0,'instance':cloned}]}}
	check(not restored.restore(malformed) and restored.to_dict()==unchanged,'cached region companion UUID rejected atomically')
	check(service.unequip('guard_one','main_hand') and service.take('guard_one',id),'item returns without UUID regeneration')
	check(state.bag.items.has(id) and state.bag.items[id].durability==73,'returned original metadata')
	state.bag.items[id].locked=true
	check(not service.give('guard_one',id),'locked item cannot transfer')
	state.bag.items[id].locked=false
	check(service.give('guard_one',id),'second transfer succeeds')
	while not state.bag.add_item('potion').is_empty(): pass
	var full_snapshot=state.bag.serialize()
	check(not service.take('guard_one',id) and state.bag.serialize()==full_snapshot and service.inventory('guard_one').items.has(id),'full player bag rejects transfer without loss')
	for bag_id in state.bag.items.keys():
		if state.bag.items[bag_id].location=='bag': state.bag.items.erase(bag_id)
	member.injury=40.0; member.hp=50.0
	var bandage=state.bag.add_item('bandage')
	check(service.treat('guard_one',bandage) and member.injury<40 and member.hp>50,'bandage consumes item and treats injury')
	quit(1 if failures else 0)
