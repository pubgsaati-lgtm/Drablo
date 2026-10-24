extends SceneTree
var failures := 0
func check(ok: bool,label: String) -> void:
	print(("PASS: " if ok else "FAIL: ")+label)
	if not ok: failures += 1
func _initialize() -> void:
	if not ResourceLoader.exists("res://systems/character/class_registry.gd"):
		check(false,"twenty class registry exists")
		quit(1)
		return
	var registry = load("res://systems/character/class_registry.gd")
	check(registry.entries().size() == 20,"twenty registered classes")
	var ids := {}
	var supported := ["attack","execute","bleed","whirlwind","dash","shield","stun","weaken","vulnerable","fear","buff","heal","stamina","knockback","projectile","raise","corpse_explosion","drain","heal_party","summon_buff","trap","resource","stealth","form","cleanse","mana","zone","chain","pull","teleport","world_action","ward","sacrifice","revive_party"]
	for entry in registry.entries():
		check(not ids.has(entry.id) and registry.has_class(entry.id) and ResourceLoader.exists("res://data/items/"+entry.weapon+".tres"),"valid registry "+entry.id)
		ids[entry.id] = true
		var book = load("res://systems/skills/skill_book.gd").new(entry.id)
		check(book.catalog.size() == 24,"24 resource skills: "+entry.id)
		var trees := {}
		for id in book.catalog:
			var skill = book.catalog[id]
			check(skill.validate(),"resource schema valid: "+id)
			trees[skill.tree] = int(trees.get(skill.tree,0))+1
			check(book.learn(id,100,100).ok,"learn valid prerequisite order: "+id)
			for effect in skill.effects:
				check(effect.type in supported,"runtime supports "+id+":"+effect.type)
		check(trees.size() == 3 and trees.values().all(func(count): return count == 8),"three eight-skill trees: "+entry.id)
	quit(1 if failures else 0)
