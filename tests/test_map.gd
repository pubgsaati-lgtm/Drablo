extends SceneTree
var failures := 0
func check(ok: bool, label: String):
	print(("PASS: " if ok else "FAIL: ") + label)
	if not ok: failures += 1
func _initialize():
	call_deferred("run")
func run():
	if not FileAccess.file_exists("res://scenes/ui/world_map.gd"):
		check(false,"map implementation missing")
		quit(1)
		return
	var world = load("res://scenes/world/world.gd").new()
	world.state = load("res://systems/character/game_state.gd").new()
	var map = load("res://scenes/ui/world_map.gd").new()
	map.world = world
	map.size = Vector2(900,640)
	root.add_child(map)
	await process_frame
	for point in [Vector2.ZERO,Vector2(-1200,830),Vector2(900,450),map.world_bounds.position]:
		check(map.screen_to_world(map.world_to_screen(point)).distance_to(point) < 0.01,"world screen transform roundtrip")
	map.update_exploration(Vector2.ZERO)
	check(world.state.quest_flags.map_cells.size() == 1 and map.is_explored(Vector2.ZERO),"only current cell explored")
	map.update_exploration(Vector2(1,1))
	check(world.state.quest_flags.map_cells.size() == 1,"same cell does not expand fog")
	map.update_exploration(Vector2(900,450))
	check(world.state.quest_flags.map_cells.size() == 2 and not map.is_explored(Vector2(-1200,830)),"distant visit does not reveal intervening cells")
	map.update_exploration(Vector2(1000000,1000000))
	check(world.state.quest_flags.map_cells.size() == 2,"out of region cannot expand saved map")
	var json = JSON.parse_string(JSON.stringify(world.state.quest_flags))
	world.state.quest_flags = json
	check(map.is_explored(Vector2(900,450)),"exploration survives JSON persistence")
	var selected: Array = []
	map.marker_selected.connect(func(title): selected.append(title))
	var event = InputEventMouseButton.new()
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	event.position = map.world_to_screen(Vector2(900,450))
	map._gui_input(event)
	check(selected == ["Kripta"],"click visited landmark selects text")
	check(map.screen_to_world(event.position).distance_to(Vector2(900,450)) < 0.01,"marker click leaves world position unchanged")
	var mini = load("res://scenes/ui/world_map.gd").new()
	mini.world = world
	mini.compact = true
	root.add_child(mini)
	await process_frame
	check(mini.custom_minimum_size == Vector2(240,160) and mini.mouse_filter == Control.MOUSE_FILTER_IGNORE,"minimap does not block world clicks")
	mini.free()
	map.free()
	world.free()
	print("MAP_TESTS failures=",failures)
	quit(0 if failures == 0 else 1)
