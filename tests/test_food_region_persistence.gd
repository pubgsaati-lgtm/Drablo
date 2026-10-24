extends SceneTree
const Food=preload('res://systems/survival/food_system.gd')
var failures:=0
func check(ok:bool,label:String):
	print(('PASS: ' if ok else 'FAIL: ')+label)
	if not ok: failures+=1
func _initialize(): call_deferred('run')
func run():
	var state=preload('res://systems/character/game_state.gd').new(); state.new_character('Food regions')
	var world=load('res://scenes/world/world.tscn').instantiate(); world.state=state; root.add_child(world); world.set_process(false)
	world.spawn_drop('fruit',Vector2.ZERO); world.sync_loot()
	state.quest_flags.world_regions.inactive_food={'enemies':{},'npcs':{},'containers':{},'map_cells':{},'camp':{'x':0,'y':0,'fuel':0},'loot':[{'item':'bread','x':0,'y':0}]}
	var grid=preload('res://systems/inventory/grid_inventory.gd').new(state.definitions); var id=grid.add_item('cooked_meat')
	var overflow=preload('res://systems/loot/overflow_store.gd').new(); overflow.configure(state); overflow.retain(grid.items[id])
	Food.tick_world(world,30)
	var inactive=state.quest_flags.world_regions.inactive_food.loot[0]
	check(inactive.has('instance') and Food.age(inactive.instance)==30,'inactive generic food acquires UUID and ages')
	check(Food.age(state.quest_flags.overflow_loot[0])==30,'overflow food ages')
	check(Food.age(world.drops.back().instance_data)==30,'active food ages once')
	var active=state.quest_flags.world_regions[world.map_definition.data.id].loot.back()
	check(active.has('instance') and active.instance==world.drops.back().instance_data and state.ground_loot.back().instance==active.instance,'active world and both snapshot mirrors match exactly')
	Food.tick_world(world,15)
	check(Food.age(world.drops.back().instance_data)==45 and Food.age(state.quest_flags.overflow_loot[0])==45 and Food.age(inactive.get('instance',{}))==45,'second tick does not double age active mirror')
	var restored=preload('res://systems/character/game_state.gd').new()
	check(restored.restore(JSON.parse_string(JSON.stringify(state.to_dict()))),'aged region and overflow ownership restores')
	var tent=state.bag.add_item('tent'); var original=state.bag.items[tent].duplicate(true)
	world.camp_shelter.deploy('tent')
	check(not overflow.retain(original),'overflow cannot duplicate deployed camp instance')
	check(not state.add_instance(original),'pickup API rejects deployed camp owner UUID')
	check(not state.add_instance(state.quest_flags.overflow_loot[0]),'pickup API rejects overflow owner UUID')
	state.party.recruit('guard','fixture_guard')
	var blade=state.bag.add_item('iron_sword'); var blade_instance=state.bag.items[blade].duplicate(true)
	var gear=preload('res://systems/party/party_equipment.gd').new(); gear.configure(state); gear.give('fixture_guard',blade)
	check(not state.add_instance(blade_instance),'pickup API rejects companion owner UUID')
	var invalid=state.to_dict(); invalid.quest_flags.overflow_loot.append(original)
	check(not restored.restore(invalid),'save rejects overflow camp UUID collision')
	world.free(); quit(1 if failures else 0)
