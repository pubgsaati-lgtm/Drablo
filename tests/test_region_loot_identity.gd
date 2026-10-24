extends SceneTree
var failures=0
func check(ok: bool,label: String):
	print(("PASS: " if ok else "FAIL: ")+label)
	if not ok: failures+=1
func _initialize():call_deferred("run")
func run():
	var State=load("res://systems/character/game_state.gd")
	var state=State.new();state.new_character("Cache fixture")
	var world=load("res://scenes/world/world.tscn").instantiate();world.state=state;root.add_child(world)
	var item=world.loot_generator.roll_item("iron_sword",1,1)
	world.spawn_drop(item.definition_id,Vector2(40,0),item);world.sync_loot()
	var active=JSON.parse_string(JSON.stringify(state.to_dict()))
	var receiver=State.new();receiver.new_character("Keep me");receiver.gold=123
	check(receiver.restore(active),"matching active-region ground mirror remains valid")
	world.transition_region("res://data/maps/ashwood.json",Vector2.ZERO)
	var corrupted=JSON.parse_string(JSON.stringify(state.to_dict()))
	corrupted.ground_loot=[corrupted.quest_flags.world_regions.kulkapi.loot[0].duplicate(true)]
	var before=receiver.to_dict()
	check(not receiver.restore(corrupted),"inactive region duplicate ground UUID rejected")
	check(receiver.to_dict()==before,"rejected cache duplicate leaves live character unchanged")
	var moved=corrupted.duplicate(true);moved.ground_loot[0].x=600;moved.ground_loot[0].instance.x=3
	check(not receiver.restore(moved),"different drop or inventory coordinates cannot disguise inactive duplicate")
	var altered=active.duplicate(true);altered.ground_loot[0].instance.durability=42
	check(not receiver.restore(altered),"active mirror with conflicting instance metadata rejected")
	check(receiver.restore(active),"valid mirror still restores after rejected loads")
	world.queue_free();await process_frame
	quit(1 if failures else 0)
