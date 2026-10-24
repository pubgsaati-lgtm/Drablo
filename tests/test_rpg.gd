extends SceneTree
var failures := 0
func check(ok: bool, label: String) -> void:
	if ok: print("PASS: ", label)
	else:
		push_error("FAIL: " + label)
		failures += 1
func _initialize() -> void:
	for path in ["res://systems/skills/skill_book.gd", "res://systems/attributes/stat_calculator.gd"]:
		if not ResourceLoader.exists(path):
			check(false, "RPG implementation exists: " + path)
			quit(1)
			return
	var book = load("res://systems/skills/skill_book.gd").new()
	check(book.catalog.size() == 24, "24 warrior resource definitions")
	check(not book.learn("whirlwind", 1, 10).ok, "level requirement enforced")
	check(not book.learn("whirlwind", 100, 99).ok, "prerequisite enforced independently")
	check(not book.learn("cleave", 1, 0).ok, "skill point required")
	check(book.learn("cleave", 1, 1).ok, "learn first active skill")
	check(not book.cast("cleave", 0.0, 100.0).ok, "mana required")
	check(not book.cast("cleave", 100.0, 0.0).ok, "stamina required")
	var cast: Dictionary = book.cast("cleave", 100.0, 100.0)
	check(cast.ok and cast.mana_cost > 0 and cast.effects.size() > 0, "cast returns paid effects")
	check(not book.cast("cleave", 100.0, 100.0).ok, "cooldown blocks repeated casts")
	book.tick(10.0)
	check(book.cast("cleave", 100.0, 100.0).ok, "cooldown expires")
	check(book.learn("weapon_mastery", 2, 1).ok, "passive learned after prerequisite")
	check(not book.cast("weapon_mastery", 100.0, 100.0).ok, "passives cannot cast")
	check(book.passive_modifiers().size() == 1, "passive modifier available")
	var calc = load("res://systems/attributes/stat_calculator.gd")
	var base: Dictionary = calc.calculate({}, 1, [], 4.0)
	var boosted: Dictionary = calc.calculate({}, 1, book.passive_modifiers(), 4.0)
	check(boosted.physical_damage > base.physical_damage, "passive boosts central damage")
	check(calc.calculate({"vitality": 11}, 1).max_hp > base.max_hp, "vitality increases health")
	check(calc.calculate({}, 1, [{"flat": {"fire_resistance": 200}}]).fire_resistance == 0.75, "resistance capped")
	var payload: Dictionary = book.to_dict()
	var copy = load("res://systems/skills/skill_book.gd").new()
	check(copy.restore(payload, 2, 2) and copy.to_dict() == payload, "skill snapshot roundtrip")
	check(not copy.restore({"ranks": {"whirlwind": 1}}, 100, 99), "missing prerequisites rejected")
	check(not copy.restore({"ranks": {"cleave": 1.5}}, 100, 99), "fractional rank rejected")
	check(copy.to_dict() == payload, "malformed restore atomic")
	check(copy.respec() == 2 and copy.ranks.is_empty(), "respec refunds exact points")
	check(not book.learn("missing", 100, 99).ok, "unknown skill rejected")
	var all_skills = load("res://systems/skills/skill_book.gd").new()
	var trees := {}
	for id in all_skills.catalog:
		var definition = all_skills.catalog[id]
		trees[definition.tree] = int(trees.get(definition.tree, 0)) + 1
		check(definition is Resource and all_skills.learn(id, 100, 99).ok, "resource progression: " + id)
		if not definition.passive:
			check(all_skills.cast(id, 999.0, 999.0).ok, "cast contract: " + id)
	check(trees == {"blade":8, "guardian":8, "warlord":8}, "three complete data trees")
	for key in calc.ATTRIBUTES:
		check(calc.calculate({key: 20}, 1) != calc.calculate({}, 1), "attribute changes derived stats: " + key)
	var merged: Dictionary = calc.calculate({}, 1, [{"flat":{"physical_damage":10}}, {"percent":{"physical_damage":0.5}}], 4)
	check(merged.physical_damage == 30.0, "gear flat and buff percent compose")
	check(not copy.restore({"ranks":{"cleave":1}}, 100, 0), "save cannot exceed earned budget")
	check(not copy.restore({"ranks":{"cleave":4}}, 100, 99), "save cannot exceed max rank")
	check(book.learn("cleave", 100, 99).ok and book.learn("cleave", 100, 99).ok and not book.learn("cleave", 100, 99).ok, "max rank enforced during spending")
	check(book.catalog.cleave.effects_at(3)[0].power > book.catalog.cleave.effects_at(1)[0].power, "rank changes effect power")
	quit(1 if failures else 0)
