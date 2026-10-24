extends SceneTree
var failures := 0
func _initialize() -> void:
	var State = load("res://systems/character/game_state.gd")
	for entry in State.Classes.entries():
		var state = State.new(); state.new_character(entry.title, entry.id)
		state.hardcore = true; state.appearance.skin = 3
		var copy = State.new()
		var ok: bool = copy.restore(state.to_dict()) and copy.class_id == entry.id and copy.equipment == entry.weapon and copy.hardcore and copy.appearance.skin == 3
		print(("PASS: " if ok else "FAIL: ") + entry.id + " character persistence")
		if not ok: failures += 1
	quit(1 if failures else 0)
