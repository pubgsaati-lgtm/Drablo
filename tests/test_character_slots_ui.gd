extends SceneTree
var failures := 0
func check(ok: bool, label: String) -> void:
	if ok: print("PASS: ", label)
	else: push_error("FAIL: " + label); failures += 1
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	main.store.directory = "user://slot_ui_regression"
	DirAccess.make_dir_recursive_absolute(main.store.directory)
	for slot in range(1,9):
		main.store.select_slot(slot)
		for suffix in ["", ".bak", ".dead", ".dead.tmp", ".tmp"]:
			if FileAccess.file_exists(main.store.path + suffix): DirAccess.remove_absolute(main.store.path + suffix)
	main.store.select_slot(1)
	main.character_menu()
	await process_frame
	var choices = main.modal.find_children("*", "OptionButton", true, false)
	check(choices[0].item_count == 20 and choices[1].item_count == 8, "creation UI offers twenty classes and empty slots")
	choices[2].select(2); choices[3].select(3); choices[4].select(4); choices[5].select(1)
	var toggle = main.modal.find_children("*", "CheckButton", true, false)[0]
	toggle.button_pressed = true
	for button in main.modal.find_children("*", "Button", true, false):
		if button.text == "Külkapı'ya Gir": button.pressed.emit(); break
	await process_frame
	check(main.state.hardcore and main.state.appearance == {"skin":2,"hair":3,"cloak":4,"hair_style":1}, "creation applies appearance and hardcore choices")
	check(FileAccess.file_exists(main.store.path), "creation reserves selected slot on disk")
	main.settings.path = "user://slot_ui_hud.cfg"
	main.toggle_hud_editor()
	check(paused and main.hud_composer.editing, "HUD editor pauses combat while dragging")
	main.hud_composer.move_widget("hp", Vector2(80,90))
	main.toggle_hud_editor()
	check(not paused and not main.hud_composer.editing and FileAccess.file_exists(main.settings.path), "HUD editor exit resumes and saves layout")
	main.world.player.take_damage(100000, Vector2.ZERO)
	await process_frame
	check(main.store.is_tombstoned() and main.state.fallen, "actual player death persists hardcore tombstone")
	var resurrect := false
	for button in main.modal.find_children("*", "Button", true, false): resurrect = resurrect or button.text == "Sunakta Diril"
	check(not resurrect, "hardcore death menu offers no resurrection")
	main.character_menu(); await process_frame
	choices = main.modal.find_children("*", "OptionButton", true, false)
	check(choices[1].item_count == 7 and choices[1].get_item_id(0) == 2, "new game excludes occupied fallen slot")
	main.queue_free(); paused = false
	await create_timer(0.2).timeout
	quit(1 if failures else 0)
