extends SceneTree
var failures := 0
func check(ok: bool,label: String) -> void:
	print(("PASS: " if ok else "FAIL: ")+label)
	if not ok: failures += 1
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var state = load("res://systems/character/game_state.gd").new()
	state.new_character("Loot")
	if not state.has_method("add_instance"):
		check(false,"instance pickup API exists")
		quit(1)
		return
	var id: String = state.bag.add_item("cloth",3,[{"stat":"luck","value":2.0}],37.5)
	var instance: Dictionary = state.bag.items[id].duplicate(true)
	var world = load("res://scenes/world/world.tscn").instantiate()
	world.state = state
	root.add_child(world)
	world.set_process(false)
	world.set_physics_process(false)
	check(world.spawn_drop("cloth",Vector2(10,0),instance),"spawn accepts actual instance")
	state.bag.items.erase(id)
	world.sync_loot()
	check(state.ground_loot[0].instance.id == id,"ground serialization retains UUID")
	var payload: Dictionary = JSON.parse_string(JSON.stringify(state.to_dict()))
	var restored = load("res://systems/character/game_state.gd").new()
	check(restored.restore(payload),"instance ground loot saves and loads")
	world.free()
	world = load("res://scenes/world/world.tscn").instantiate()
	world.state = restored
	root.add_child(world)
	world.set_process(false)
	world.player.position = Vector2(10,0)
	for i in range(40): restored.add_item("potion")
	world.interact()
	check(world.drops.size() == 1 and not restored.bag.items.has(id),"full bag preserves ground instance")
	restored.bag.items.erase(restored.bag_ids()[0])
	world.interact()
	check(world.drops.is_empty() and restored.bag.items.has(id),"pickup retains UUID")
	var actual: Dictionary = restored.bag.items[id]
	check(actual.quantity == 3 and actual.durability == 37.5 and actual.affixes == instance.affixes,"pickup retains quantity durability affixes")
	check(not restored.add_instance(actual),"duplicate bag ID rejected")
	var malformed: Dictionary = payload.duplicate(true)
	malformed.ground_loot[0].instance.definition_id = "bread"
	check(not restored.restore(malformed),"ground definition mismatch rejected")
	malformed = payload.duplicate(true)
	malformed.ground_loot.append(malformed.ground_loot[0].duplicate(true))
	check(not restored.restore(malformed),"duplicate ground UUID rejected")
	malformed = payload.duplicate(true)
	malformed.ground_loot[0].instance.quantity = 100000
	check(not restored.restore(malformed),"invalid ground stack rejected")
	var duplicate: Dictionary = restored.to_dict()
	duplicate.ground_loot = payload.ground_loot
	check(not restored.restore(duplicate),"ground and bag duplicate UUID rejected")
	world.free()
	quit(1 if failures else 0)
