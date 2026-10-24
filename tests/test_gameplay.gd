extends SceneTree

var failures := 0
func check(ok: bool, label: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + label)
	if not ok:
		failures += 1

func _initialize() -> void:
	call_deferred("run")

func run() -> void:
	if not ResourceLoader.exists("res://scenes/world/world.tscn"):
		check(false, "playable world exists")
		quit(1)
		return
	var state = load("res://systems/character/game_state.gd").new()
	state.new_character("Test")
	var world = load("res://scenes/world/world.tscn").instantiate()
	world.state = state
	root.add_child(world)
	await physics_frame
	check(is_instance_valid(world.player), "player spawned")
	check(world.enemies.size() >= 6, "enemy encounter populated")
	var enemy = world.enemies[0]
	enemy.position = Vector2(42, 0)
	world.player.facing = Vector2.RIGHT
	var before: float = enemy.hp
	world.player.attack(false)
	check(enemy.hp == before, "melee damage waits for impact frame")
	await create_timer(0.24).timeout
	check(enemy.hp < before, "melee impact damages nearby target")
	enemy.take_damage(1000.0, Vector2.RIGHT)
	check(state.defeated.has(enemy.spawn_id), "death persists world progress")
	check(world.drops.size() == 1, "death creates physical loot")
	check(not world.drops[0].instance_data.is_empty(), "enemy table generates persistent loot instance")
	enemy.take_damage(1000.0, Vector2.RIGHT)
	check(world.drops.size() == 1, "dead enemy cannot duplicate loot")
	world.player.position = world.drops[0].position
	world.interact()
	check(state.inventory.size() == 1 and world.drops.is_empty(), "interaction transfers ground loot to inventory")
	check(state.xp > 0 and state.gold > 0, "kill rewards XP and gold")
	var mana_before: float = state.mana
	world.player.cooldown = 0
	world.player.attack(true)
	check(state.mana < mana_before, "power attack spends mana")
	world.queue_free()
	await process_frame
	print("Gameplay failures: ", failures)
	quit(1 if failures else 0)
