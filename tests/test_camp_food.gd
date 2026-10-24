extends SceneTree
var failures:=0
func check(ok:bool,label:String):
	print(('PASS: ' if ok else 'FAIL: ')+label)
	if not ok: failures+=1
func _initialize(): call_deferred('run')
func run():
	var state=preload('res://systems/character/game_state.gd').new(); state.new_character('Camp')
	var food=preload('res://systems/survival/food_system.gd')
	var fruit=state.bag.add_item('fruit'); state.survival.hunger=50; state.survival.thirst=50
	check(state.consume_instance(fruit) and state.survival.hunger==30 and state.survival.thirst==38,'fruit nutrition reaches hunger and thirst')
	var meat=state.bag.add_item('cooked_meat'); food.tick(state,1500)
	check(food.spoiled(state.bag.items[meat]),'food ages into spoiled state')
	check(state.consume_instance(meat) and state.survival.disease>=30 and state.survival.conditions.has('food_poisoning'),'spoiled food causes actual disease')
	var bad=state.bag.add_item('bread'); state.bag.items[bad].affixes=[{'id':'freshness','age':INF}]
	check(not state.valid(state.to_dict()),'invalid freshness save rejected')
	state.bag.items.erase(bad)
	if not ResourceLoader.exists('res://systems/survival/camp_shelter.gd'):
		check(false,'camp shelter exists'); quit(1); return
	var world=load('res://scenes/world/world.tscn').instantiate(); world.state=state; root.add_child(world); world.set_process(false)
	for enemy in world.enemies: enemy.set_physics_process(false); enemy.position=Vector2(1500,1000)
	world.player.position=Vector2.ZERO
	var camp=load('res://systems/survival/camp_shelter.gd').new(); camp.configure(world)
	state.bag.add_item('tent'); state.bag.add_item('bedroll')
	check(camp.deploy('tent') and camp.deploy('bedroll') and camp.sheltered(Vector2.ZERO),'deployed tent creates actual shelter')
	state.weather.set_weather('rain'); state.survival.wetness=50
	var ration=state.bag.add_item('bread')
	world._process(0.25)
	check(state.survival.wetness<50 and food.age(state.bag.items[ration])>0,'world tick applies tent weather shelter and food aging')
	world.spawn_drop('fruit',Vector2(300,0))
	world._process(0.25)
	check(not world.drops.back().instance_data.is_empty() and food.age(world.drops.back().instance_data)>0,'ground food receives persistent instance and ages')
	var snapshot=JSON.parse_string(JSON.stringify(state.to_dict())); var restored=preload('res://systems/character/game_state.gd').new()
	check(restored.restore(snapshot),'camp gear instances persist')
	var duplicate=snapshot.duplicate(true); duplicate.bag.items.append(duplicate.quest_flags.camp_gear.equipment.tent)
	check(not restored.restore(duplicate),'deployed camp duplicate UUID rejected')
	state.survival.fatigue=70; state.survival.hunger=10; state.survival.thirst=10; state.survival.disease=0; state.survival.conditions.clear(); state.survival.injury=0; state.survival.body_temperature=37
	world.player.statuses={"poison":{"remaining":5,"power":3}}
	check(not camp.rest("sleep"),"active poison prevents rest damage bypass")
	world.player.statuses.clear()
	var runtime=world.player.skill_runtime
	runtime.buffs=[{"remaining":5.0,"modifier":{"flat":{"armor":5}}},{"remaining":300.0,"modifier":{"flat":{"armor":2}}}]
	world.player.shield=50; world.player.shield_time=5
	runtime.form_id="bear"; runtime.archetype.form_time=5
	runtime.stealthed=true; runtime.archetype.stealth_time=5
	state.skills.cooldowns["cleave"]=200.0
	var hour=state.weather.hour
	check(camp.rest('sleep') and state.survival.fatigue<70 and state.weather.hour!=hour and world.player.animation.mode=='sleep','sleep advances time restores fatigue and sets animation')
	check(runtime.buffs.size()==1 and runtime.buffs[0].remaining==180 and world.player.shield==0 and runtime.form_id=="" and not runtime.stealthed,"rest advances buff shield form stealth timers")
	check(state.skills.cooldowns.cleave==80,"rest cooldown advances exactly once")
	check(camp.rest('sit') and world.player.animation.mode=='sit','sit interaction has real animation')
	check(camp.rest('lie') and world.player.animation.mode=='lie','lie interaction has real animation')
	world.enemies[0].position=world.player.position+Vector2(40,0); var fatigue=state.survival.fatigue
	check(not camp.rest('sleep') and state.survival.fatigue==fatigue,'nearby enemy prevents unsafe free rest')
	check(camp.pack('bedroll') and camp.pack('tent') and not camp.sheltered(Vector2.ZERO),'camp packs back into inventory')
	world.free(); quit(1 if failures else 0)
