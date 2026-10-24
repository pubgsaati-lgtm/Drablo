extends SceneTree
var failures := 0
func check(ok: bool, label: String) -> void:
	if ok: print("PASS: ", label)
	else: push_error("FAIL: " + label); failures += 1
func _initialize() -> void:
	var state = load("res://systems/character/game_state.gd").new()
	var store = load("res://systems/saving/save_store.gd").new()
	if not store.has_method("select_slot"):
		check(false,"save slots API exists"); quit(1); return
	check(store.path == "user://character_01.json" and not store.select_slot(0), "legacy path preserved and invalid slot rejected")
	store.directory = "user://slot_regression"
	DirAccess.make_dir_recursive_absolute(store.directory)
	for slot in range(1,9):
		store.select_slot(slot)
		for suffix in ["", ".bak", ".dead", ".dead.tmp", ".tmp"]:
			if FileAccess.file_exists(store.path + suffix): DirAccess.remove_absolute(store.path + suffix)
	state.new_character("First")
	state.hardcore = true; state.appearance = {"skin":2,"hair":3,"cloak":4,"hair_style":1}
	store.select_slot(1)
	check(store.write(state), "first slot saves")
	var other = load("res://systems/character/game_state.gd").new()
	check(store.read_into(other) and other.hardcore and other.appearance == state.appearance, "hardcore appearance roundtrip")
	check(store.first_empty_slot() == 2, "new character selects first empty slot")
	store.select_slot(2); other.new_character("Second"); check(store.write(other), "second slot saves separately")
	store.select_slot(1); store.read_into(state); state.hp -= 1; store.write(state)
	check(store.mark_permanent_death(state), "hardcore tombstone saved durably")
	check(not store.read_into(other) and other.character_name == "Second", "tombstone blocks primary and alive backup resurrection")
	check(not store.write(state), "fallen hardcore cannot overwrite death marker")
	store.select_slot(2); check(store.read_into(other) and other.character_name == "Second", "another slot remains intact")
	var legacy = other.to_dict(); legacy.erase("hardcore"); legacy.erase("fallen"); legacy.erase("appearance")
	check(other.restore(legacy) and not other.hardcore and other.appearance.skin == 0, "old v2 save defaults safely")
	var bad = other.to_dict(); bad.appearance.skin = 99
	check(not other.restore(bad), "invalid appearance rejected atomically")
	check(store.list_slots().size() == 8 and store.list_slots()[0].fallen, "slot list exposes fallen character")
	store.select_slot(2)
	var pending := FileAccess.open(store.path + ".dead.tmp", FileAccess.WRITE); pending.store_string("partial"); pending.close()
	check(not store.read_into(other), "interrupted tombstone blocks resurrection fail closed")
	var extra = other.to_dict(); extra.appearance.unexpected = {}
	check(not other.restore(extra), "unknown malformed appearance fields rejected")
	quit(1 if failures else 0)
