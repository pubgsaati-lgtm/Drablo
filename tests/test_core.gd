extends SceneTree

var failures := 0

func check(ok: bool, label: String) -> void:
	if ok:
		print("PASS: ", label)
	else:
		push_error("FAIL: " + label)
		failures += 1

func _initialize() -> void:
	if not ResourceLoader.exists("res://systems/character/game_state.gd"):
		check(false, "GameState implementation exists")
		quit(1)
		return
	var model = load("res://systems/character/game_state.gd").new()
	model.new_character("Kara")
	check(model.character_name == "Kara" and model.level == 1, "new character")
	check(model.inventory.size() == 0 and model.equipment == "rust_sword", "starter sword equipped outside bag")
	check(model.add_item("iron_sword"), "pickup sword")
	check(model.equip(0), "equip inventory item")
	check(model.equipment == "iron_sword" and model.inventory == ["rust_sword"], "equipment swaps without duplication")
	check(not model.add_item("missing_item"), "reject unknown item")
	for i in range(39):
		model.add_item("potion")
	check(not model.add_item("potion"), "40 cell capacity enforced")
	model.hp = 20.0
	check(model.consume(1) and model.hp > 20.0, "potion consumed and heals")
	model.add_xp(250)
	check(model.level > 1 and model.stat_points > 0, "XP earns levels and stat points")
	var old_damage = model.damage()
	check(model.spend_strength() and model.damage() > old_damage, "strength changes combat damage")
	var payload: Dictionary = model.to_dict()
	var restored = load("res://systems/character/game_state.gd").new()
	check(restored.restore(payload), "valid snapshot accepted")
	check(restored.to_dict() == payload, "snapshot round trip")
	var before: Dictionary = restored.to_dict()
	check(not restored.restore({"version": 999}), "future save rejected")
	check(restored.to_dict() == before, "invalid save leaves state unchanged")
	var store = load("res://systems/saving/save_store.gd").new()
	store.path = "user://drablo_automated_test.json"
	check(store.write(model), "atomic save")
	check(store.read_into(restored), "load saved character")
	check(restored.to_dict() == model.to_dict(), "disk round trip")
	model.gold = 123
	check(store.write(model), "second save replaces primary and creates backup")
	check(store.read_into(restored) and restored.gold == 123, "updated save loaded")
	var corrupt := FileAccess.open(store.path, FileAccess.WRITE)
	corrupt.store_string("{broken")
	corrupt.close()
	check(store.read_into(restored) and restored.gold == 0, "corrupt primary recovers previous backup")
	check(store.write(restored), "recovered character can save again")
	corrupt = FileAccess.open(store.path, FileAccess.WRITE)
	corrupt.store_string("{broken-again")
	corrupt.close()
	check(store.read_into(restored) and restored.gold == 0, "saving after recovery preserves valid backup")
	for suffix in ["", ".bak", ".tmp"]:
		DirAccess.remove_absolute(store.path + suffix)
	print("Core failures: ", failures)
	quit(1 if failures else 0)
