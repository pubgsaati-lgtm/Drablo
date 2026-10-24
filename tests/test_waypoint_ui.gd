extends SceneTree
var failures=0
func check(ok: bool,label: String):
	print(("PASS: " if ok else "FAIL: ")+label)
	if not ok: failures+=1
func _initialize(): call_deferred("run")
func run():
	var main=load("res://scenes/main.tscn").instantiate(); root.add_child(main); await process_frame
	main.state.new_character("Travel UI"); main.start_world(); await process_frame
	main.world.transition_region("res://data/maps/ashwood.json",Vector2.ZERO)
	main.map_menu(); await process_frame
	var map
	for control in main.ui.get_children():
		if control.has_signal("travel_requested"): map=control
	check(map!=null and map.travel_destinations.item_count==1,"map lists visited region destinations")
	map.travel_requested.emit("kulkapi")
	check(paused and main.world.map_definition.data.id=="ashwood" and not map.travel_status.text.is_empty(),"unsafe departure remains in map with explanation")
	var point=load("res://systems/world/waypoints.gd").points(main.world.map_definition.data)[0].position
	main.world.player.position=Vector2(point[0],point[1]); main.state.stamina=50
	map.travel_requested.emit("kulkapi")
	check(not paused and main.world.map_definition.data.id=="kulkapi" and main.state.stamina==40,"map travel signal performs real journey and resumes HUD")
	for voice in main.audio_director.voices: voice.stop()
	main.audio_director.music_player.stop(); main.audio_director.rain_player.stop()
	await create_timer(.15).timeout
	main.queue_free(); await process_frame; await create_timer(.15).timeout
	quit(1 if failures else 0)
