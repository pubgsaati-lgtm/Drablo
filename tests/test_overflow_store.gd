extends SceneTree
var failures=0
func check(ok: bool,label: String):
	print(("PASS: " if ok else "FAIL: ")+label)
	if not ok: failures+=1
func _initialize(): call_deferred("run")
func run():
	if not ResourceLoader.exists("res://systems/loot/overflow_store.gd"):
		check(false,"overflow retention service exists");quit(1);return
	var state=load("res://systems/character/game_state.gd").new();state.new_character("Overflow")
	var store=load("res://systems/loot/overflow_store.gd").new();store.configure(state)
	var item=load("res://systems/loot/loot_generator.gd").new(state.definitions).roll_item("ember_sword",10,4)
	var gold=state.gold
	check(store.retain(item) and state.gold==gold and state.quest_flags.overflow_loot[0].id==item.id,"mythic retains UUID affixes and rarity without gold conversion")
	check(not store.retain(item),"duplicate queued UUID rejected")
	var saved=load("res://systems/character/game_state.gd").new()
	check(saved.restore(JSON.parse_string(JSON.stringify(state.to_dict()))) and saved.quest_flags.overflow_loot[0].affixes==JSON.parse_string(JSON.stringify(item.affixes)),"full save preserves queued affixes")
	check(store.claim(item.id) and state.bag.items.has(item.id) and state.quest_flags.overflow_loot.is_empty(),"claim prefers player bag and removes queue entry atomically")
	check(not store.retain(item),"retention rejects UUID already owned")
	var second=item.duplicate(true);second.id="overflow_second"
	while not state.bag.add_item("bread",1).is_empty():pass
	check(store.retain(second) and store.claim(second.id) and state.stash.items.has(second.id),"full bag claim falls back to stash")
	var third=item.duplicate(true);third.id="overflow_third";store.retain(third)
	while not state.stash.add_item("bread",1).is_empty():pass
	check(not store.claim(third.id) and state.quest_flags.overflow_loot[0].id==third.id,"full bag and stash retain original queue item")
	var data=state.to_dict();data.quest_flags.overflow_loot.append(state.bag.items.values()[0].duplicate(true))
	check(not saved.restore(data),"save rejects queued UUID also in bag")
	data=state.to_dict();data.quest_flags.overflow_loot[0].affixes=[{"flat":{"armor":"bad"}}]
	check(not saved.restore(data),"save rejects malformed queued affixes")
	data=state.to_dict();data.quest_flags.overflow_loot[0].rarity=999
	check(not saved.restore(data),"save rejects invalid queued rarity")
	data=state.to_dict();data.ground_loot=[{"item":third.definition_id,"x":0,"y":0,"instance":third.duplicate(true)}]
	check(not saved.restore(data),"save rejects queued UUID also on ground")
	data=state.to_dict();data.quest_flags.world_regions={"kulkapi":{"enemies":{},"npcs":{},"containers":{},"map_cells":{},"camp":{"x":0,"y":0,"fuel":0},"loot":[{"item":third.definition_id,"x":0,"y":0,"instance":third.duplicate(true)}]}}
	check(not saved.restore(data),"save rejects queued UUID also in cached region")
	state.party.recruit("guard","overflow_guard")
	data=state.to_dict();var pack=load("res://systems/inventory/grid_inventory.gd").new(state.definitions,5,4);pack.items[third.id]=third.duplicate(true)
	data.party.members[0].inventory=pack.serialize()
	check(not saved.restore(data),"save rejects queued UUID also in companion inventory")
	quit(1 if failures else 0)
