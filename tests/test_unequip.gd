extends SceneTree
var failures := 0
func check(ok: bool, label: String) -> void:
	if ok: print("PASS: ", label)
	else: push_error("FAIL: " + label); failures += 1
func _initialize() -> void:
	var state = load("res://systems/character/game_state.gd").new()
	state.new_character("Clamp")
	if not state.has_method("unequip_slot"):
		check(false, "state has safe unequip action"); quit(1); return
	state.add_item("wool_cloak")
	var id: String = state.bag_ids()[0]
	state.bag.items[id].affixes = [{"flat":{"max_hp":100.0,"max_mana":100.0,"max_stamina":100.0}}]
	check(state.equip_instance(id), "resource boost item equips")
	state.hp = state.max_hp(); state.mana = state.max_mana(); state.stamina = state.stats().max_stamina
	var calls := [0]
	state.changed.connect(func(): calls[0] += 1)
	check(state.unequip_slot("cloak"), "resource boost item unequips")
	check(state.hp == state.max_hp() and state.mana == state.max_mana() and state.stamina == state.stats().max_stamina, "unequip clamps all resource maxima")
	check(calls[0] == 1, "successful unequip emits changed once")
	var before = state.to_dict()
	check(not state.unequip_slot("cloak") and state.to_dict() == before and calls[0] == 1, "failed unequip preserves state and emits nothing")
	state.equip_instance(id)
	state.stamina = state.stats().max_stamina
	state.add_item("wool_cloak")
	var plain: String = state.bag_ids()[0]
	check(state.equip_instance(plain) and state.stamina == state.stats().max_stamina, "equipment swap clamps stamina too")
	quit(1 if failures else 0)
