extends SceneTree
var failures:=0
func check(ok:bool,label:String):
	print(('PASS: ' if ok else 'FAIL: ')+label)
	if not ok: failures+=1
func _initialize(): call_deferred('run')
func run():
	var state=preload('res://systems/character/game_state.gd').new(); state.new_character('Minions','necromancer'); state.level=100; state.skill_points=100
	for id in state.skills.catalog: state.learn_skill(id)
	var world=load('res://scenes/world/world.tscn').instantiate(); world.state=state; root.add_child(world); world.set_process(false)
	var runtime=world.player.skill_runtime; runtime.set_physics_process(false)
	for enemy in world.enemies: enemy.set_physics_process(false); enemy.position=Vector2(1200,1000)
	var corpse=world.enemies[0]; corpse.definition=corpse.definition.duplicate(true); corpse.definition.corpse_kind='skeleton'; corpse.dead=true; corpse.hp=0; corpse.position=world.player.position; corpse.is_boss=false
	var decay=preload('res://systems/party/corpse_decay.gd'); decay.register(state,corpse.spawn_id,'skeleton')
	state.party.recruit('guard','ally_one'); state.party.recruit('wolf','ally_two')
	state.mana=500
	var wrong_before=state.mana
	check(not runtime.cast('grave_sentence') and state.mana==wrong_before and not state.skills.cooldowns.has('grave_sentence'),'spirit rejects nonmage corpse without costs')
	check(runtime.cast('bone_company'),'fresh corpse raises zombie')
	check(state.party.members.size()==3 and state.party.members.back().kind=='zombie','zombie real party type')
	state.party.members.clear(); state.party.used_corpses.clear(); state.skills.cooldowns.clear()
	corpse.is_boss=true; state.quest_flags.corpse_decay[corpse.spawn_id].elite=true
	state.mana=state.skills.catalog.lord_of_graves.mana_cost
	var before=state.mana
	check(not runtime.cast('lord_of_graves') and state.mana==before and state.party.members.is_empty(),'elite surcharge failure charges nothing')
	state.mana=500
	check(runtime.cast('lord_of_graves') and state.party.members[0].kind=='dead_warrior','elite corpse raises dead warrior')
	check(state.mana<500-state.skills.catalog.lord_of_graves.mana_cost,'elite costs additional mana')
	var equipment=preload('res://systems/party/party_equipment.gd').new(); equipment.configure(state)
	var sword=state.bag.add_item('iron_sword')
	check(equipment.give(corpse.spawn_id,sword) and equipment.equip(corpse.spawn_id,sword,'main_hand'),'dead warrior equips real instance')
	state.party.tick_minions(10000)
	check(state.party.members.size()==1 and state.party.members[0].get('expired',false) and not state.party.revive(corpse.spawn_id),'expired equipped minion retained for recovery and cannot revive')
	check(equipment.unequip(corpse.spawn_id,'main_hand') and equipment.take(corpse.spawn_id,sword) and state.party.members.is_empty() and state.bag.items.has(sword),'recovering last item dismisses expired minion without loss')
	state.party.members.clear(); state.party.used_corpses.clear(); state.skills.cooldowns.clear()
	corpse.is_boss=false; corpse.definition.corpse_kind='mage'; state.quest_flags.corpse_decay[corpse.spawn_id]={'age':0.0,'kind':'mage','elite':false}
	state.mana=500
	check(runtime.cast('grave_sentence') and state.party.members[0].kind=='spirit','mage corpse binds actual spirit')
	var member=state.party.members[0]
	check(member.get('remaining',0)>0 and state.party.combat_profile(member).role=='ranged','spirit lifetime and ranged role')
	var snapshot=state.party.to_dict(); var copy=preload('res://systems/party/party_state.gd').new()
	check(copy.restore(JSON.parse_string(JSON.stringify(snapshot))),'timed minion save restores')
	var malformed=snapshot.duplicate(true); malformed.members[0].remaining=INF
	check(not copy.restore(malformed) and copy.members[0].remaining==member.remaining,'malformed minion duration rejected atomically')
	if copy.has_method('tick_minions'):
		copy.tick_minions(10000)
		check(copy.members.is_empty() and copy.used_corpses.has(corpse.spawn_id),'expired minion removed without restoring consumed corpse')
	else: check(false,'timed minion ticking exists')
	world.free(); quit(1 if failures else 0)
