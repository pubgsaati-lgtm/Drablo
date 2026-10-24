extends SceneTree
var failures := 0
func check(ok: bool, label: String) -> void:
	print(("PASS: " if ok else "FAIL: ") + label)
	if not ok: failures += 1
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var state = load("res://systems/character/game_state.gd").new()
	state.new_character("Avcı", "hunter")
	var settings = load("res://systems/settings/settings_service.gd").new()
	settings.apply()
	var world = load("res://scenes/world/world.tscn").instantiate()
	world.state = state
	root.add_child(world)
	await process_frame
	var mouse := InputEventMouseButton.new(); mouse.button_index = MOUSE_BUTTON_LEFT
	check(InputMap.action_has_event("attack", mouse), "settings before new game preserves mouse attack")
	for i in range(3): state.add_item("raw_meat")
	world.tame_wolf(); world.tame_wolf()
	var saved: Dictionary = state.to_dict()
	check(saved.quest_flags.wolf_trust == 70, "wolf trust saved with paid food")
	world.queue_free(); await process_frame
	check(state.restore(saved), "partial tame save restored")
	world = load("res://scenes/world/world.tscn").instantiate(); world.state = state
	root.add_child(world); await process_frame
	check(world.wildlife_trust == 70 and world.tame_wolf() and state.party.members.size() == 1, "third feed after load finishes taming")
	state.add_item("raw_meat")
	var count: int = state.inventory.count("raw_meat")
	check(not world.tame_wolf() and state.inventory.count("raw_meat") == count, "already tamed wolf cannot consume food")
	world.player.position = Vector2(-1200, -800); world.indoors = true
	state.camp.fuel = 240; state.survival.fatigue = 70
	state.add_item('bedroll')
	check(world.camp_shelter.deploy('bedroll'),'sleep fixture supplies required bedroll')
	world.rest_at_camp()
	check(state.camp.fuel == 120 and state.survival.fatigue < 70, "sleep advances fuel and actual recovery")
	var good: Dictionary = state.to_dict()
	for bad in [[], {"grave_guard_00": []}, {"grave_guard_00": [0, "wrong"]}]:
		var broken: Dictionary = good.duplicate(true)
		broken.quest_flags.corpses = bad
		check(not state.restore(broken), "malformed corpse metadata rejected")
	check(state.to_dict() == good, "bad corpse metadata leaves live game untouched")
	world.queue_free(); await process_frame
	quit(1 if failures else 0)
