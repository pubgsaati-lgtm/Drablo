extends SceneTree

var failures := 0
func check(ok: bool, label: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + label)
	if not ok:
		failures += 1

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	check(paused and is_instance_valid(main.modal), "main menu pauses simulation")
	main.character_menu()
	await process_frame
	main.state.new_character("Nöbetçi")
	main.start_world()
	await physics_frame
	check(not paused and is_instance_valid(main.hp_orb), "new game opens HUD")
	var old_position: Vector2 = main.world.player.position
	Input.action_press("move_right")
	await create_timer(0.2).timeout
	Input.action_release("move_right")
	check(main.world.player.position.x > old_position.x + 10, "WASD input moves physical player")
	main.inventory_menu()
	await process_frame
	old_position = main.world.player.position
	Input.action_press("move_right")
	await create_timer(0.15).timeout
	Input.action_release("move_right")
	check(main.world.player.position == old_position, "inventory pauses movement")
	main.resume_game()
	await process_frame
	check(not paused, "inventory closes and resumes")
	if DisplayServer.get_name() != "headless":
		# Real viewport mouse routing plus held attack action reproduces GUI click leakage.
		var skill_button = main.ui.find_children("*", "Button", true, false)[0]
		var motion := InputEventMouseMotion.new()
		motion.position = skill_button.get_global_rect().get_center()
		root.push_input(motion)
		await process_frame
		check(root.gui_get_hovered_control() == skill_button, "pointer reaches skill HUD button")
		main.world.player.cooldown = 0
		Input.action_press("attack")
		await create_timer(0.08).timeout
		Input.action_release("attack")
		check(main.world.player.cooldown == 0, "HUD mouse hold does not start melee")
		var mana_before: float = main.state.mana
		skill_button.pressed.emit()
		check(main.state.mana < mana_before, "HUD power button can spend mana")
	else:
		print("NOT TESTED: physical mouse hover tests require rendered viewport")
	main.store.path = "user://drablo_ui_test.json"
	main.state.add_item("iron_sword")
	main.save_game()
	var saved: Dictionary = main.state.to_dict()
	main.state.gold = 999
	main.load_game()
	await physics_frame
	check(main.state.gold == saved.gold and main.state.inventory == saved.inventory, "UI save/load restores actual progress")
	main.world.player.take_damage(10000, Vector2.ZERO)
	await process_frame
	main.show_menu()
	await process_frame
	main.resume_game()
	await process_frame
	check(paused and is_instance_valid(main.modal), "continue after death returns to resurrection screen")
	main.state.hp = main.state.max_hp()
	main.start_world()
	await physics_frame
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(main.store.path + suffix)
	if DisplayServer.get_name() != "headless":
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("user://drablo_render.png")
	for voice in main.audio_director.voices: voice.stop()
	main.audio_director.rain_player.stop()
	main.audio_director.music_player.stop()
	await create_timer(0.2).timeout
	main.queue_free()
	await process_frame
	await create_timer(0.2).timeout
	print("UI failures: ", failures)
	quit(1 if failures else 0)
