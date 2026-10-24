extends SceneTree
const State = preload("res://systems/character/game_state.gd")
var failures := 0
func check(ok: bool, label: String) -> void:
	if ok: print("PASS: ",label)
	else:
		push_error("FAIL: "+label)
		failures += 1
func _initialize() -> void:
	var model = State.new()
	model.new_character("Legacy")
	var legacy := {"version":1,"class_id":"warrior","name":"Legacy","level":3,"xp":25,"stat_points":2,"strength":14,"hp":90.0,"mana":40.0,"gold":77,"inventory":["potion","iron_sword"],"equipment":"rust_sword","position":[30.0,-20.0],"defeated":["grave_guard_00"],"ground_loot":[{"item":"potion","x":100.0,"y":80.0}]}
	check(model.restore(JSON.parse_string(JSON.stringify(legacy))),"v1 JSON migrates")
	check(model.level == 3 and model.strength == 14 and model.skill_points == 3 and model.inventory == ["potion","iron_sword"] and model.gold == 77,"migration preserves old progression and items")
	model.learn_skill("cleave")
	model.learn_skill("weapon_mastery")
	model.hotbar[3] = "cleave"
	model.survival.hunger = 70
	model.add_item("cooked_meat")
	for id in model.bag_ids():
		if model.bag.items[id].definition_id == "cooked_meat": model.consume_instance(id)
	model.party.recruit("skeleton","grave_guard_00")
	model.party.damage_member("grave_guard_00",13)
	model.camp = {"x":40.0,"y":50.0,"fuel":120.0}
	model.quest_flags = {"journal":{"events":{"explore":{"crypt":true}},"opened":{"crypt_cache":true}}}
	var payload: Dictionary = JSON.parse_string(JSON.stringify(model.to_dict()))
	var restored = State.new()
	check(restored.restore(payload),"v2 JSON round trip accepted")
	for key in model.to_dict():
		if restored.to_dict()[key] != model.to_dict()[key]: print("DIFF ",key, " restored=",restored.to_dict()[key], " original=",model.to_dict()[key])
	check(restored.to_dict() == model.to_dict(),"v2 complete model preserved")
	check(restored.survival.hunger == model.survival.hunger and restored.party.used_corpses == ["grave_guard_00"] and restored.camp.fuel == 120,"consumed food party corpse and camp preserved")
	check(restored.skills.ranks == model.skills.ranks and restored.hotbar == model.hotbar,"learned skills hotbar preserved")
	var before: Dictionary = restored.to_dict()
	for field in ["version","class_id","name","level","xp","stat_points","strength","hp","mana","gold","inventory","equipment","position","defeated","ground_loot","bag","stash","attributes","skills","skill_points","hotbar","stamina","survival","weather","party","camp","quest_flags"]:
		for wrong in [null,[],"invalid"]:
			if field == "name" and wrong is String: continue
			var corrupt := payload.duplicate(true)
			corrupt[field] = wrong
			# Empty arrays are legal for existing lists.
			if wrong is Array and field in ["inventory","defeated","ground_loot"]: continue
			check(not restored.restore(corrupt),"reject malformed "+field+" "+str(wrong))
			check(restored.to_dict() == before,"atomic rejection "+field)
	for section in ["bag","stash","survival","weather"]:
		for wrong in [[],"invalid",{}]:
			var nested := payload.duplicate(true)
			nested[section].version = wrong
			check(not restored.restore(nested),"reject malformed nested version "+section)
	for field in ["width","height"]:
		var malformed_grid := payload.duplicate(true)
		malformed_grid.bag[field] = []
		check(not restored.restore(malformed_grid),"reject malformed grid "+field)
	var duplicate := payload.duplicate(true)
	var entry: Dictionary = duplicate.bag.items[0].duplicate(true)
	entry.location = "bag"; entry.x = 0; entry.y = 0
	duplicate.stash.items.append(entry)
	check(not restored.restore(duplicate),"duplicate instance across stash and bag rejected")
	var fractional := payload.duplicate(true)
	fractional.skill_points = float(payload.skill_points) + 0.5
	check(not restored.restore(fractional),"fractional skill points rejected")
	fractional = payload.duplicate(true)
	fractional.attributes.strength = 10.5
	check(not restored.restore(fractional),"fractional allocated attributes rejected")
	var invalid_party := payload.duplicate(true)
	invalid_party.party.members[0].level = 1.5
	check(not restored.restore(invalid_party),"fractional party level rejected")
	var material_before: Dictionary = model.bag.serialize()
	check(not model.remove_material("potion",-1) and model.bag.serialize() == material_before,"negative material removal cannot duplicate")
	var full = State.new()
	full.new_character("Capacity")
	for i in range(40): check(full.add_item("potion"),"bag cell "+str(i))
	check(not full.add_item("potion"),"bag rejects 41st cell")
	check(State.new().restore(JSON.parse_string(JSON.stringify(full.to_dict()))),"full 40 cell bag reloads")
	print("Save v2 failures: ",failures)
	quit(1 if failures else 0)
