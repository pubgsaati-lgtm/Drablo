extends SceneTree
var failures=0
func check(ok: bool,label: String):
	print(("PASS: " if ok else "FAIL: ")+label)
	if not ok: failures+=1
func _initialize(): call_deferred("run")
func run():
	var main=load("res://scenes/main.tscn").instantiate(); root.add_child(main); await process_frame
	main.state.new_character("Target UI"); main.start_world(); await process_frame
	check(is_instance_valid(main.target_panel),"actual HUD contains target panel")
	var before=main.settings.values.enemy_info
	var key=InputEventKey.new(); key.physical_keycode=KEY_O; key.pressed=true
	main._unhandled_input(key)
	check(main.settings.values.enemy_info!=before,"O toggles persisted enemy info setting")
	var id=main.state.hotbar[0]
	main.state.skills.catalog[id].icon_path="res://assets/environment/moss_ground.png"
	main._process(.01)
	check(main.hotbar_row.get_child(0).icon!=null and main.hotbar_row.get_child(0).get_theme_constant("icon_max_width")==24,"hotbar loads authored skill icon at bounded width")
	main.state.skills.catalog[id].icon_path=""; main._process(.01)
	check(main.hotbar_row.get_child(0).icon==null,"removing skill icon clears stale texture")
	for voice in main.audio_director.voices: voice.stop()
	main.audio_director.music_player.stop(); main.audio_director.rain_player.stop()
	await create_timer(.15).timeout
	main.queue_free(); await process_frame; await create_timer(.15).timeout
	quit(1 if failures else 0)
