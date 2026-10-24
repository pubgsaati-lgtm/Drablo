extends SceneTree
var failures := 0
func check(ok: bool, label: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + label)
	if not ok: failures += 1
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.state.new_character("Kara")
	for id in ["wood", "bread", "water", "wool_cloak", "iron_sword", "bandage"]: main.state.add_item(id)
	main.start_world()
	await physics_frame
	for method in ["inventory_menu", "stash_menu", "skills_menu", "camp_menu", "camp_equipment_menu", "party_menu", "trade_menu", "quests_menu"]:
		main.menus.call(method)
		await process_frame
		await process_frame
		check(paused and is_instance_valid(main.modal), method + " opens a working modal")
		var rect: Rect2 = main.modal.get_global_rect()
		if DisplayServer.get_name() != "headless":
			check(rect.position.x >= 0 and rect.position.y >= 0 and rect.end.x <= root.size.x + 1 and rect.end.y <= root.size.y + 1, method + " fits viewport")
		else: print("NOT TESTED: ", method, " rendered layout (headless)")
		if DisplayServer.get_name() != "headless":
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("user://" + method + ".png")
		main.resume_game()
		await process_frame
	main.state.learn_skill("guard")
	var mana_before: float = main.state.mana
	check(main.world.player.skill_runtime.cast("guard") and main.world.player.shield > 0 and main.state.mana < mana_before, "learned shield works on actual player")
	main.map_menu()
	await process_frame
	check(paused, "world map pauses safely")
	main.settings_menu()
	await process_frame
	check(main.ui.get_child_count() >= 1, "settings panel opens")
	for voice in main.audio_director.voices: voice.stop()
	main.audio_director.rain_player.stop(); main.audio_director.music_player.stop()
	await create_timer(0.2).timeout
	main.queue_free()
	await process_frame
	await create_timer(0.2).timeout
	quit(1 if failures else 0)
