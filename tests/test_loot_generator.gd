extends SceneTree
var failures := 0
func check(ok: bool,label: String):
	print(("PASS: " if ok else "FAIL: ") + label)
	if not ok: failures += 1
func _initialize():
	var State = load("res://systems/character/game_state.gd")
	var state = State.new()
	state.new_character("Loot test")
	var sword_id: String = state.bag.equipment.main_hand
	var before: float = state.stats().physical_damage
	state.bag.items[sword_id].affixes = [{"flat":{"physical_damage":7.0}}]
	check(is_equal_approx(state.stats().physical_damage,before + 7),"equipped affix changes derived damage")
	if not FileAccess.file_exists("res://systems/loot/loot_generator.gd"):
		check(false,"loot generator missing")
		quit(1)
		return
	var Generator = load("res://systems/loot/loot_generator.gd")
	var rng_a = RandomNumberGenerator.new(); rng_a.seed = 741
	var rng_b = RandomNumberGenerator.new(); rng_b.seed = 741
	var a = Generator.new(state.definitions,rng_a)
	var b = Generator.new(state.definitions,rng_b)
	var first = a.roll("grave_guard",10)
	check(first == b.roll("grave_guard",10),"injected seed reproduces item IDs affixes rarity and gold")
	check(first.ok and first.items.size() == 1 and first.gold >= 4 and first.gold <= 10,"guard guaranteed roll and bounded gold")
	var boss = a.roll("crypt_warden",20)
	check(boss.ok and boss.items.size() == 2 and boss.items[0].rarity >= 1 and boss.items[1].rarity >= 1,"boss guarantees two noncommon equipment drops")
	var ids := {}
	var valid := true
	for rarity in range(5):
		var rolled: Dictionary = a.roll_item("iron_sword",40,rarity)
		valid = valid and rolled.rarity == rarity and rolled.affixes.size() == rarity and not state.normalized_instance(rolled).is_empty()
		for affix in rolled.affixes:
			for mode in ["flat","percent"]:
				for stat in affix.get(mode,{}): valid = valid and affix[mode][stat] > 0 and affix[mode][stat] <= (0.3 if mode == "percent" else 150)
		check(not ids.has(rolled.id),"roll instance IDs unique")
		ids[rolled.id] = true
	check(valid,"all five rarities produce bounded grid-valid affixes")
	var low_rng = RandomNumberGenerator.new(); low_rng.seed = 91
	var high_rng = RandomNumberGenerator.new(); high_rng.seed = 91
	var low = Generator.new(state.definitions,low_rng).roll_item("iron_sword",1,4)
	var high = Generator.new(state.definitions,high_rng).roll_item("iron_sword",1000,4)
	check(high.item_level == 100,"level scaling capped at 100")
	var growing := true
	for i in range(low.affixes.size()):
		var mode = "flat" if low.affixes[i].has("flat") else "percent"
		var stat: String = low.affixes[i][mode].keys()[0]
		growing = growing and high.affixes[i][mode][stat] >= low.affixes[i][mode][stat]
	check(growing,"same seeded affixes scale with level")
	check(a.roll_item("missing",1).is_empty() and not a.roll("missing",1).ok,"unknown table and item rejected")
	var potion = a.roll_item("potion",50,4)
	check(potion.rarity == 0 and potion.affixes.is_empty(),"consumables do not receive equipment affixes")
	var instance = a.roll_item("iron_sword",10,4)
	check(state.add_instance(instance),"rolled item enters actual game bag")
	check(state.equip_instance(instance.id),"rolled item equips")
	var json = JSON.parse_string(JSON.stringify(state.to_dict()))
	var restored = State.new()
	check(restored.restore(json) and restored.bag.items[instance.id].affixes == instance.affixes and restored.bag.items[instance.id].rarity == 4,"rarity and affixes survive actual save restore")
	state.bag.items[instance.id].affixes = [null,7,{"flat":"bad"},{"percent":{"physical_damage":"bad"}}]
	check(is_finite(state.stats().physical_damage),"malformed affix values do not break stats")
	print("LOOT_GENERATOR_TESTS failures=",failures)
	quit(0 if failures == 0 else 1)
