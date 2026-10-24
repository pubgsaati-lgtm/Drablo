extends SceneTree
var failures=0
func check(ok: bool,label: String):
	print(("PASS: " if ok else "FAIL: ")+label)
	if not ok: failures+=1
func _initialize(): call_deferred("run")
func run():
	var state=load("res://systems/character/game_state.gd").new(); state.new_character("Regions")
	var world=load("res://scenes/world/world.tscn").instantiate(); world.state=state; root.add_child(world)
	await process_frame
	for id in ["cemetery","monastery","ruined_castle","frost_peak","deep_mine"]:
		check(world.transition_region("res://data/maps/"+id+".json",Vector2(-1350,0)),id+" transitions into real world")
		world.set_process(false); world.player.set_physics_process(false)
		for enemy in world.enemies: enemy.set_physics_process(false)
		check(world.enemies.size()==7 and world.enemies.back().is_boss,id+" instantiates six enemies and boss")
		var boss=world.enemies.back(); boss.hp=boss.max_health*.2
		check(boss.enemy_profile().phase==3,id+" boss activates authored third phase")
		check(world.journal.progress("explore_"+id).complete,id+" arrival completes actual quest")
		world.sync_loot()
		check(load("res://systems/world/region_state_validator.gd").validate(state.quest_flags),id+" live snapshot validates")
	check(world.transition_region("res://data/maps/kulkapi.json",Vector2.ZERO),"return to unchanged village")
	world.queue_free(); await process_frame
	quit(1 if failures else 0)
