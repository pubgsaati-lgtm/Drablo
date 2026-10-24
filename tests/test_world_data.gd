extends SceneTree
var failures := 0
func check(ok: bool, label: String) -> void:
	if ok: print("PASS: ", label)
	else: push_error("FAIL: " + label); failures += 1
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var world = load("res://scenes/world/world.gd").new()
	world.state = load("res://systems/character/game_state.gd").new()
	world.state.new_character("Data")
	root.add_child(world)
	freeze(world)
	check(world.map_definition.data.spawns.size() == world.enemies.size(), "world spawns authored enemy count")
	var guard = world.enemies[0]; var boss = world.enemies[-1]
	check(guard.hp == guard.definition.hp and boss.hp == boss.definition.hp and boss.is_boss, "actors consume authored health and boss state")
	world.map_definition.data.portals[0].source = [1000, -1000]
	world.map_definition.data.portals[0].target = [800, -800]
	world.player.position = Vector2(1000, -1000)
	world.interact()
	check(world.player.position == Vector2(800, -800), "interaction reads authored portal coordinates")
	world.player.position = Vector2.ZERO; boss.position = Vector2(30, 0); boss.facing = Vector2.LEFT
	var hp: float = world.state.hp
	boss.impact()
	var expected: float = boss.definition.damage * 100.0 / (100.0 + world.state.stats().armor)
	check(is_equal_approx(hp - world.state.hp, expected), "boss phase one definition damage not multiplied twice")
	boss.hp = boss.max_health * 0.4; hp = world.state.hp; boss.impact()
	check(is_equal_approx(hp - world.state.hp, expected * 4.0 / 3.0), "boss phase two scales correctly")
	var map = world.map_definition
	check(map.enemy_definition("res://data/enemies/../grave_guard.tres") == null, "enemy definition traversal rejected")
	check(map.enemy_definition("res://data/enemies/grave_guard.tres") != null, "safe authored resource accepted")
	world.free()
	await process_frame
	quit(1 if failures else 0)
func freeze(node: Node) -> void:
	node.set_process(false); node.set_physics_process(false)
	for child in node.get_children(): freeze(child)
