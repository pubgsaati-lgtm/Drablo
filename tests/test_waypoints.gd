extends SceneTree
var failures=0
func check(ok: bool,label: String):
	print(("PASS: " if ok else "FAIL: ")+label)
	if not ok: failures+=1
func _initialize(): call_deferred("run")
func run():
	if not ResourceLoader.exists("res://systems/world/waypoints.gd"):
		check(false,"waypoint service exists"); quit(1); return
	var Travel=load("res://systems/world/waypoints.gd")
	var state=load("res://systems/character/game_state.gd").new(); state.new_character("Travel")
	var world=load("res://scenes/world/world.tscn").instantiate(); world.state=state; root.add_child(world)
	world.set_process(false)
	check(state.quest_flags.waypoints.get("kulkapi",false),"entering region discovers waypoint")
	check(not Travel.travel(world,"ashwood").ok,"unvisited region cannot fast travel")
	world.transition_region("res://data/maps/ashwood.json",Vector2.ZERO); world.set_process(false)
	check(Travel.destinations(world).any(func(d):return d.id=="kulkapi"),"visited destination appears")
	var stamina=state.stamina
	check(not Travel.travel(world,"kulkapi").ok and state.stamina==stamina,"travel away from waypoint rejected without cost")
	var at: Array=Travel.points(world.map_definition.data)[0].position
	world.player.position=Vector2(at[0],at[1])
	var enemy=world.enemies[0]; var old=enemy.position; enemy.position=world.player.position+Vector2(100,0)
	check(not Travel.travel(world,"kulkapi").ok,"nearby living enemy blocks departure")
	enemy.position=old
	state.stamina=9; check(not Travel.travel(world,"kulkapi").ok and state.stamina==9,"insufficient stamina rejected without charge")
	state.stamina=50
	check(not Travel.travel(world,"../bad").ok and state.stamina==50,"invalid destination rejected atomically")
	check(Travel.travel(world,"kulkapi").ok and state.stamina==40 and world.map_definition.data.id=="kulkapi","successful travel changes real region and charges once")
	check(Travel.validate_flags(JSON.parse_string(JSON.stringify(state.quest_flags))),"waypoint discovery survives JSON")
	var copy=load("res://systems/character/game_state.gd").new()
	check(copy.restore(JSON.parse_string(JSON.stringify(state.to_dict()))) and copy.quest_flags.waypoints.ashwood,"full character save restores discoveries")
	var bad={"waypoints":{"unknown":true}}; check(not Travel.validate_flags(bad),"unknown saved region rejected")
	bad={"waypoints":{"kulkapi":"true"}}; check(not Travel.validate_flags(bad),"malformed saved flag rejected")
	var snapshot=state.to_dict(); snapshot.quest_flags.waypoints={"unknown":true}
	check(not copy.restore(snapshot),"full save rejects invalid discovered region")
	world.queue_free(); await process_frame
	quit(1 if failures else 0)
