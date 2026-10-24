extends SceneTree
var failures := 0
func check(ok: bool, label: String) -> void:
	if ok: print("PASS: ", label)
	else:
		push_error("FAIL: " + label); failures += 1
func _initialize() -> void:
	if not ResourceLoader.exists("res://data/skills/necromancer_catalog.gd"):
		check(false, "necromancer catalog exists"); quit(1); return
	var catalog: Dictionary = load("res://data/skills/necromancer_catalog.gd").build()
	check(catalog.size() == 24, "24 necromancer skills")
	var trees := {}; var signatures := {}; var roots := {}; var supported := ["projectile", "raise", "corpse_explosion", "drain", "summon_buff", "heal_party", "fear", "shield", "weaken", "vulnerable", "buff", "heal", "stamina", "stun", "bleed", "knockback"]
	var valid := true; var graph := true; var unique := true
	for id in catalog:
		var skill = catalog[id]
		trees[skill.tree] = trees.get(skill.tree, 0) + 1
		valid = valid and skill is Resource and skill.id == id and skill.description.length() > 25 and skill.max_rank >= 1
		var signature := JSON.stringify(skill.modifiers if skill.passive else skill.effects)
		unique = unique and not signatures.has(signature); signatures[signature] = true
		if skill.required_level == 1: roots[skill.tree] = skill.effects[0].type
		for prerequisite in skill.prerequisites:
			graph = graph and catalog.has(prerequisite)
			if catalog.has(prerequisite): graph = graph and catalog[prerequisite].required_level < skill.required_level and catalog[prerequisite].tree == skill.tree
		for effect in skill.effects: valid = valid and effect.type in supported
		valid = valid and (not skill.modifiers.is_empty() if skill.passive else (not skill.effects.is_empty() and skill.mana_cost > 0 and skill.cooldown > 0))
	check(trees.size() == 3 and trees.values() == [8, 8, 8], "three trees with eight skills each")
	check(valid, "all Resource skills have meaningful descriptions and supported effects")
	check(graph, "prerequisite graph acyclic and stays within tree")
	check(unique, "every skill has a distinct effects or passive modifier signature")
	check(roots.size() == 3 and roots.values().has("projectile") and roots.values().has("raise") and roots.values().has("weaken"), "early roots offer ranged bone summon and curse choices")
	quit(1 if failures else 0)
