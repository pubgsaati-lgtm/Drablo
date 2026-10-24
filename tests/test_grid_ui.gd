extends SceneTree
var failures := 0
func check(ok: bool, label: String):
	print(("PASS: " if ok else "FAIL: ") + label)
	if not ok: failures += 1
func _initialize():
	call_deferred("run")
func run():
	if not FileAccess.file_exists("res://scenes/ui/grid_bag.gd"):
		check(false, "grid bag UI missing")
		quit(1)
		return
	var model = load("res://systems/inventory/grid_inventory.gd").new({"sword":{"width":1,"height":2}, "armor":{"width":2,"height":3}})
	var sword = model.add_item("sword")
	var armor = model.add_item("armor")
	var ui = load("res://scenes/ui/grid_bag.gd").new()
	root.add_child(ui)
	ui.setup(model, {"sword":{"title":"Iron sword", "tint":Color.CYAN}, "armor":{"title":"Plate", "tint":Color.GRAY}})
	await process_frame
	check(ui.item_buttons[sword].size == Vector2(56,116), "two-cell sword geometry")
	check(ui.item_buttons[armor].size == Vector2(116,176), "six-cell armor geometry")
	var data = ui._get_drag_data(Vector2(12,12))
	check(data is Dictionary and data.id == sword, "drag returns actual instance")
	check(not ui._can_drop_data(Vector2(75,15), data), "occupied drop rejected")
	check(ui._can_drop_data(Vector2(492,12), data), "empty drop accepted")
	ui._drop_data(Vector2(492,12), data)
	check(model.items[sword].x == 8 and model.items[sword].y == 0, "drop moves model")
	check(not ui._can_drop_data(Vector2(612,252), data), "out of bounds rejected")
	model.set_locked(sword,true)
	ui.refresh()
	check(ui._get_drag_data(Vector2(492,12)) == null, "locked item cannot drag")
	check(not ui._can_drop_data(Vector2(12,12), data), "stale locked payload rejected")
	check(not ui._can_drop_data(Vector2(12,12), {"id":armor}), "foreign payload rejected")
	ui.item_buttons[armor].pressed.emit()
	check(ui.selected_id == armor, "button selects instance")
	var activation = []
	ui.item_activated.connect(func(id): activation.append(id))
	var event = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_RIGHT
	event.pressed = true
	ui.item_buttons[armor].gui_input.emit(event)
	check(activation == [armor], "right click activates instance")
	ui.queue_free()
	await process_frame
	print("GRID_UI_TESTS failures=", failures)
	quit(0 if failures == 0 else 1)
