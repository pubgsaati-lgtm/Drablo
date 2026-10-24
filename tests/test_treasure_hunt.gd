extends SceneTree
var failures=0
class Victim extends RefCounted:
	var hp=100.0
	var dead=false
	func take_damage(amount: float,_direction: Vector2,_element: String="physical"):
		hp-=amount; dead=hp<=0
func check(ok: bool,label: String):
	print(("PASS: " if ok else "FAIL: ")+label)
	if not ok: failures+=1
func _initialize(): call_deferred("run")
func run():
	if not ResourceLoader.exists("res://systems/world/treasure_hunt.gd"):
		check(false,"treasure discovery helper exists"); quit(1); return
	var Model=load("res://systems/world/treasure_hunt.gd")
	var state=load("res://systems/character/game_state.gd").new(); state.new_character("Treasure")
	var economy=load("res://systems/crafting/economy.gd").new(); economy.configure(state)
	var hunt=Model.new(); hunt.configure(state,economy)
	var victim=Victim.new(); var at=Vector2(-700,-470)
	check(not hunt.interact("ashwood",at,victim).handled,"unread map cannot reveal hidden cache")
	check(state.add_item("old_map") and economy.read_book("old_map"),"real old map item teaches forest clue")
	check(not hunt.interact("kulkapi",at,victim).handled and not hunt.interact("ashwood",Vector2.ZERO,victim).handled,"region and distance both required")
	var stamina=state.stamina
	check(hunt.interact("ashwood",at,victim).ok and state.stamina==stamina-8,"dig costs stamina and discovers buried chest")
	check(hunt.markers("ashwood").size()==1,"only discovered treasure gets map marker")
	while not state.bag.add_item("rust_sword").is_empty(): pass
	var gold=state.gold
	check(not hunt.interact("ashwood",at,victim).ok and state.gold==gold,"full inventory prevents reward without opening cache")
	check(victim.hp==88 and state.quest_flags.treasure_hunts.ash_cache.trap_triggered,"trap damages once and persists after failed reward")
	hunt.interact("ashwood",at,victim)
	check(victim.hp==88,"repeated full-bag opening does not retrigger trap")
	for id in state.bag.items.keys():
		if state.bag.items[id].location=="bag" and state.bag.items[id].definition_id=="rust_sword": state.bag.items.erase(id)
	check(hunt.interact("ashwood",at,victim).ok and state.gold==gold+65 and economy.count("ancient_tablet")==1,"real reward granted after freeing bag")
	gold=state.gold; hunt.interact("ashwood",at,victim)
	check(state.gold==gold,"opened cache cannot duplicate reward")
	check(economy.read_book("ancient_tablet") and economy.read_book("seal_book"),"recovered tablet and seal book unlock next clue")
	var deep=Vector2(1050,700)
	check(not hunt.interact("crypt_depths",deep,victim).ok,"guarded crypt cache requires real boss defeat")
	state.defeated.append("crypt_depths_boss")
	check(hunt.interact("crypt_depths",deep,victim).ok,"boss defeat allows excavation")
	check(hunt.interact("crypt_depths",deep,victim).ok and economy.count("ember_sword")==1,"second hunt grants equipment reward")
	check(Model.validate_flags(JSON.parse_string(JSON.stringify(state.quest_flags))),"treasure state survives JSON serialization")
	var bad=state.quest_flags.duplicate(true); bad.treasure_hunts.ash_cache.opened="true"
	check(not Model.validate_flags(bad),"malformed opened flag rejected")
	bad=state.quest_flags.duplicate(true); bad.treasure_hunts.ash_cache.discovered=false
	check(not Model.validate_flags(bad),"opened-but-undiscovered contradiction rejected")
	quit(1 if failures else 0)
