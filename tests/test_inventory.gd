extends SceneTree
var failures := 0
const DEFS = {"gem": {"width":1,"height":1,"max_stack":10}, "sword":{"width":1,"height":2,"slots":["main_hand"]}, "armor":{"width":2,"height":3,"slots":["chest"]}, "shield":{"width":2,"height":2,"slots":["main_hand"]}}
func check(ok: bool, label: String):
	if not ok:
		failures += 1
		push_error(label)
func _initialize():
	if not FileAccess.file_exists("res://systems/inventory/grid_inventory.gd"):
		check(false, "Grid inventory implementation missing")
		quit(1)
		return
	var Model = load("res://systems/inventory/grid_inventory.gd")
	var bag = Model.new(DEFS)
	var sword = bag.add_item("sword")
	check(not sword.is_empty(), "add sword")
	var shield = bag.add_item("shield")
	check(not bag.move_item(shield, 0, 0), "reject overlapping move")
	check(bag.equip(sword, "main_hand"), "equip sword")
	check(bag.equip(shield, "main_hand"), "swap equipment")
	check(bag.equipment.main_hand == shield and bag.items[sword].location == "bag", "swapped sword returns")
	var stack = bag.add_item("gem", 8)
	var split = bag.split_stack(stack, 3)
	check(bag.items[stack].quantity == 5 and bag.items[split].quantity == 3, "split conserves count")
	check(bag.merge_stacks(split, stack) and bag.items[stack].quantity == 8 and not bag.items.has(split), "merge conserves count")
	bag.set_locked(stack, true)
	check(not bag.move_item(stack, 8, 3) and bag.split_stack(stack, 1).is_empty(), "locked item cannot move or split")
	var stash = Model.new(DEFS, 10, 4)
	check(not bag.transfer_to(stack, stash), "locked transfer rejected")
	bag.set_locked(stack, false)
	check(bag.transfer_to(stack, stash) and stash.items.has(stack) and not bag.items.has(stack), "stash transfer preserves ID")
	check(bag.sort_items(), "sorting")
	var geometry = Model.new(DEFS)
	var tall = geometry.add_item("armor", 1, [{"stat":"strength", "value":5}], 42.0)
	check(not geometry.move_item(tall, 9, 0), "reject edge overflow")
	check(geometry.move_item(tall, 7, 2, true), "rotate 2x3 to 3x2")
	geometry.set_locked(tall, true)
	check(geometry.sort_items() and geometry.items[tall].x == 7 and geometry.items[tall].y == 2, "sorting preserves lock")
	var geo_copy = Model.new(DEFS)
	check(geo_copy.restore(JSON.parse_string(JSON.stringify(geometry.serialize()))) and geo_copy.items[tall].affixes[0].value == 5 and geo_copy.items[tall].durability == 42.0, "affixes durability rotation roundtrip")
	var saved = bag.serialize()
	var restored = Model.new(DEFS)
	check(restored.restore(JSON.parse_string(JSON.stringify(saved))), "JSON restore")
	var corrupt = saved.duplicate(true)
	corrupt.items.append(corrupt.items[0].duplicate(true))
	var before = restored.serialize()
	check(not restored.restore(corrupt) and restored.serialize() == before, "duplicate save IDs rejected atomically")
	for mutation in ["quantity", "location", "overlap", "fraction", "unknown"]:
		var bad = saved.duplicate(true)
		match mutation:
			"quantity": bad.items[0].quantity = -1
			"location": bad.items[0].location = "invalid"
			"fraction": bad.items[0].x = 0.5
			"unknown": bad.items[0].definition_id = "missing"
			"overlap":
				var copy = bad.items[0].duplicate(true)
				copy.id = "different"
				bad.items.append(copy)
		check(not restored.restore(bad) and restored.serialize() == before, "invalid save atomic " + mutation)
	var full = Model.new(DEFS, 2, 2)
	var big = full.add_item("shield")
	check(full.equip(big, "main_hand"), "equip big")
	var small = full.add_item("sword")
	full.add_item("gem")
	full.add_item("gem")
	var snapshot = full.serialize()
	check(not full.equip(small, "main_hand") and snapshot == full.serialize(), "failed equip swap rolls back")
	check(full.add_item("gem").is_empty() and snapshot == full.serialize(), "full bag add loses nothing")
	check(not stash.transfer_to(stack, full) and stash.items.has(stack), "full destination transfer rollback")
	check(not full.unequip("main_hand"), "full bag unequip rollback")
	print("INVENTORY_TESTS failures=", failures)
	quit(0 if failures == 0 else 1)
