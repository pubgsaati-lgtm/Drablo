extends SceneTree
const Grid = preload("res://systems/inventory/grid_inventory.gd")
class Model extends RefCounted:
	signal changed
	var bag
	var gold := 100
	var quest_flags := {}
var failures := 0
func check(ok: bool, label: String) -> void:
	if ok: print("PASS: ",label)
	else:
		push_error("FAIL: "+label)
		failures += 1
func _initialize() -> void:
	for path in ["res://systems/crafting/economy.gd","res://systems/quests/quest_journal.gd"]:
		if not ResourceLoader.exists(path):
			check(false,"implementation exists: "+path)
			quit(1)
			return
	var model = Model.new()
	var defs := {}
	for id in ["raw_meat","wood","cooked_meat","cloth","bandage","sword"]:
		defs[id] = {"width":1,"height":1,"max_stack":10,"slots":[]}
	defs.sword.slots = ["main_hand"]
	model.bag = Grid.new(defs,3,2)
	var economy = load("res://systems/crafting/economy.gd").new()
	economy.configure(model, {"cook":{"inputs":{"raw_meat":1,"wood":1},"outputs":{"cooked_meat":1}},"bandage":{"inputs":{"cloth":2},"outputs":{"bandage":1}}}, {"wood":{"buy":5,"sell":2},"sword":{"buy":20,"sell":10,"repair":1}})
	model.bag.add_item("raw_meat",2)
	var before: Dictionary = model.bag.serialize()
	check(not economy.craft("cook") and model.bag.serialize() == before,"missing second ingredient rolls back first")
	model.bag.add_item("wood",1)
	check(economy.craft("cook") and economy.count("cooked_meat") == 1 and economy.count("raw_meat") == 1,"recipe consumes both inputs and grants output")
	model.bag.add_item("cloth",2)
	check(economy.craft("bandage") and economy.count("bandage") == 1,"cloth makes bandage")
	check(economy.buy("wood",2) and model.gold == 90 and economy.count("wood") == 2,"shop purchase exact cost")
	var sword: String = model.bag.add_item("sword",1,[],50)
	check(economy.repair(sword) and model.bag.items[sword].durability == 100 and model.gold == 40,"repair consumes gold and restores durability")
	model.bag.set_locked(sword,true)
	check(not economy.sell(sword) and not economy.repair(sword),"locked protection")
	model.bag.set_locked(sword,false)
	check(economy.sell(sword) and model.gold == 50,"sale removes item for gold")
	check(not economy.buy("unknown") and not economy.buy("wood",-1),"invalid trade rejected")
	var quests = load("res://systems/quests/quest_journal.gd").new()
	quests.configure(model,economy)
	quests.event("kill",{"id":"grave_guard_00"})
	quests.event("kill",{"id":"grave_guard_00"})
	check(quests.progress("grave_watch").current == 1,"duplicate kill does not advance quest")
	for i in range(1,9): quests.event("kill",{"id":"grave_guard_%02d" % i})
	var claim_observations: Array = []
	var observer = func(): claim_observations.append(quests.progress("grave_watch").claimed)
	model.changed.connect(observer)
	check(quests.progress("grave_watch").complete and quests.claim("grave_watch"),"nine kills complete claimable quest")
	model.changed.disconnect(observer)
	check(not claim_observations.has(false),"reward observers see committed claim flag")
	check(not quests.claim("grave_watch"),"quest reward one time")
	check(not quests.unlock_treasure("crypt_cache"),"treasure needs clue and location")
	check(quests.obtain_clue("crypt_cache"),"clue discovered")
	quests.event("explore",{"id":"crypt"})
	check(quests.unlock_treasure("crypt_cache"),"clue and exploration unlock treasure")
	# Fill grid, then demonstrate reward transaction leaves treasure unopened.
	for id in model.bag.items:
		if model.bag.items[id].definition_id == "bandage": model.bag.set_locked(id,true)
	while model.bag.add_item("wood") != "": pass
	var old_gold: int = model.gold
	check(not quests.open_treasure("crypt_cache") and model.gold == old_gold,"full bag preserves treasure and gold")
	for id in model.bag.items.keys():
		if model.bag.items[id].definition_id == "wood":
			model.bag.items.erase(id)
			break
	check(quests.open_treasure("crypt_cache") and not quests.open_treasure("crypt_cache"),"treasure opens once after space available")
	check(quests.progress("lost_cache").complete,"treasure objective advances")
	var restored = load("res://systems/quests/quest_journal.gd").new()
	restored.configure(model,economy)
	check(not restored.open_treasure("crypt_cache"),"one time reward persists through service reload")
	quit(1 if failures else 0)
