extends SceneTree
var failures := 0
func check(ok: bool,label: String):
	print(("PASS: " if ok else "FAIL: ") + label)
	if not ok: failures += 1
func _initialize():
	if not FileAccess.file_exists("res://data/skills/hunter_catalog.gd"):
		check(false,"hunter catalog missing")
		quit(1)
		return
	var catalog = load("res://data/skills/hunter_catalog.gd").build()
	check(catalog.size() == 24,"24 distinct hunter skills")
	var titles: Array = []
	var counts = {"archery":0,"traps":0,"beast":0}
	var valid := true
	var edges := true
	for id in catalog:
		var skill = catalog[id]
		valid = valid and skill is Resource and skill.id == id and not titles.has(skill.title) and skill.description.length() > 45 and counts.has(skill.tree)
		titles.append(skill.title)
		counts[skill.tree] += 1
		for prior in skill.prerequisites:
			edges = edges and catalog.has(prior) and catalog[prior].required_level < skill.required_level and catalog[prior].tree == skill.tree and skill.prerequisites[prior] <= catalog[prior].max_rank
		valid = valid and ((skill.passive and not skill.modifiers.is_empty() and skill.effects.is_empty()) or (not skill.passive and not skill.effects.is_empty() and skill.mana_cost > 0 and skill.cooldown > 0))
	check(valid,"resources have unique titles descriptions and meaningful active/passive data")
	check(counts == {"archery":8,"traps":8,"beast":8},"eight skills per tree")
	check(edges,"prerequisites form lower-level same-tree DAG")
	check(catalog.aimed_shot.effects[0].type == "projectile" and catalog.aimed_shot.required_level == 1,"archery starts with real projectile")
	check(catalog.snare_trap.effects[0].type == "trap" and catalog.snare_trap.effects[0].status == "stun","traps start with control placement")
	check(catalog.pack_command.effects[0].type == "summon_buff","beast starts with companion support")
	check(catalog.arrow_fan.effects[0].count == 3 and catalog.arrow_fan.effects[0].spread > 0,"fan fires distinct spread projectiles")
	check(catalog.venom_arrow.effects[0].element == "poison" and catalog.fire_arrow.effects[0].element == "fire","elemental arrows differentiated")
	check(catalog.mend_pack.effects[0].type == "heal_party","beast healing targets party")
	var shot = catalog.aimed_shot
	check(shot.effects_at(3)[0].power > shot.effects[0].power and shot.effects[0].power == 1.25,"rank scaling preserves base resource")
	var second = load("res://data/skills/hunter_catalog.gd").build()
	catalog.snare_trap.effects[0].power = 99
	check(second.snare_trap.effects[0].power != 99,"catalog builds independent resources")
	print("HUNTER_CATALOG_TESTS failures=",failures)
	quit(0 if failures == 0 else 1)
