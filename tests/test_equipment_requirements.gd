extends SceneTree
var failures := 0
func check(ok: bool, label: String) -> void:
	if ok: print("PASS: ",label)
	else: push_error("FAIL: " + label); failures += 1
func _initialize() -> void:
	var S = load("res://systems/character/game_state.gd")
	var state = S.new(); state.new_character("Gear")
	var weapon: String = state.bag.equipment.main_hand
	var damage: float = state.damage()
	state.bag.items[weapon].durability = 0
	check(state.damage() < damage and state.stats().physical_damage == state.strength * 0.6, "broken weapon contributes no weapon power")
	state.add_item("wool_cloak")
	var cloak: String = state.bag_ids()[0]
	state.bag.items[cloak].affixes = [{"flat":{"armor":40.0}}]
	state.equip_instance(cloak)
	var armor: float = state.stats().armor
	state.bag.items[cloak].durability = 0
	check(state.stats().armor < armor - 30, "broken armor loses definition and affix bonuses")
	state = S.new(); state.new_character("Requirement")
	state.add_item("iron_sword")
	var sword: String = state.bag_ids()[0]
	state.ITEMS.iron_sword = state.ITEMS.iron_sword.duplicate()
	state.ITEMS.iron_sword.required_level = 5
	check(not state.equip_instance(sword), "equipment level requirement rejects early equip")
	state.level = 5; state.ITEMS.iron_sword.required_attributes = {"strength":20}
	check(not state.equip_instance(sword), "equipment attribute requirement rejects insufficient strength")
	state.attributes.strength = 20
	check(state.equip_instance(sword), "equipment equips once all requirements met")
	state.add_item("iron_ring")
	var ring: String = state.bag_ids().filter(func(id): return state.bag.items[id].definition_id == "iron_ring")[0]
	check(state.equip_instance(ring, "ring_right") and state.bag.equipment.ring_right == ring, "explicit valid ring slot supported")
	check(not state.equip_instance(sword, "head"), "incompatible explicit equipment slot rejected")
	quit(1 if failures else 0)
