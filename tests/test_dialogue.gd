extends SceneTree
var failures=0
func check(ok:bool,label:String):
	print(("PASS: " if ok else "FAIL: ")+label)
	if not ok:failures+=1
func _initialize():call_deferred("run")
func run():
	if not ResourceLoader.exists("res://systems/quests/dialogue_service.gd"):
		check(false,"dialogue service exists");quit(1);return
	var Service=load("res://systems/quests/dialogue_service.gd")
	var state=load("res://systems/character/game_state.gd").new();state.new_character("Dialogue")
	var economy=load("res://systems/crafting/economy.gd").new();economy.configure(state)
	var service=Service.new();check(service.configure(state,economy),"authored chapter validates")
	check(service.open("priest_selin").choices.size()>=3,"NPC opens branching dialogue")
	var before=state.to_dict()
	check(not service.choose("priest_selin","greeting","ranger_secret").ok and state.to_dict()==before,"class prerequisite rejects without changing state")
	while not state.bag.add_item("bread").is_empty():pass
	before=state.to_dict()
	check(not service.choose("priest_selin","greeting","guardian").ok and state.to_dict()==before,"full-bag reward rolls back oath acceptance and reputation")
	for id in state.bag.items.keys():
		if state.bag.items[id].definition_id=="bread":state.bag.items.erase(id)
	check(service.choose("priest_selin","greeting","guardian").ok,"guardian oath accepts first story quest")
	check(service.progress("roads").accepted and economy.count("old_map")==1,"acceptance grants actual map")
	check(not service.choose("priest_selin","greeting","mercenary").ok,"cannot choose opposing branch or stale node")
	service.choose("priest_selin","guardian_oath","return")
	check(not service.choose("priest_selin","greeting","claim_roads").ok,"unfinished real-world objective cannot reward")
	state.quest_flags.waypoints={"kulkapi":true,"ashwood":true,"mirefen":true,"old_ruins":true,"cemetery":true};state.defeated.append("cemetery_boss")
	var gold=state.gold
	check(service.choose("priest_selin","greeting","claim_roads").ok and state.gold>gold,"visited regions and boss defeat unlock reward")
	gold=state.gold;check(not service.choose("priest_selin","greeting","claim_roads").ok and state.gold==gold,"reward cannot repeat")
	check(service.choose("monastery_npc","greeting","accept_oath").ok,"claimed first chapter unlocks next chapter")
	var serialized=JSON.parse_string(JSON.stringify(state.quest_flags))
	check(Service.validate_flags(serialized),"dialogue flags survive JSON")
	serialized.dialogue.reputation="bad";check(not Service.validate_flags(serialized),"malformed reputation rejected")
	var copy=load("res://systems/character/game_state.gd").new()
	check(copy.restore(JSON.parse_string(JSON.stringify(state.to_dict()))),"full character save restores story progression")
	var malformed_save=JSON.parse_string(JSON.stringify(state.to_dict()))
	malformed_save.quest_flags.dialogue.reputation="corrupt"
	var live_before=copy.to_dict()
	check(not copy.restore(malformed_save) and copy.to_dict()==live_before,"malformed saved dialogue rejects atomically")
	for region in ["monastery","ruined_castle"]:state.quest_flags.waypoints[region]=true
	for enemy in ["monastery_boss","ruined_castle_boss"]:state.defeated.append(enemy)
	check(service.choose("monastery_npc","greeting","claim_oath").ok,"second chapter rewards actual monastery and castle victories")
	check(service.choose("frost_peak_npc","greeting","accept_descent").ok,"last chapter unlocks after broken oath")
	for region in ["frost_peak","deep_mine","crypt_depths"]:state.quest_flags.waypoints[region]=true
	for enemy in ["frost_peak_boss","deep_mine_boss","crypt_depths_boss"]:state.defeated.append(enemy)
	check(service.choose("frost_peak_npc","greeting","claim_descent").ok,"final story chapter covers all ten regions")
	check(service.choose("trader","greeting","trade").service=="trade","dialogue selects real shop service")
	check(service.choose("mara","greeting","recruit").ok and state.party.find_member("guard_mara")!=null,"dialogue recruits persistent guard")
	check(not service.choose("mara","greeting","recruit").ok,"recruit choice cannot duplicate companion")
	for malformed in [null,[],true,12,"bad",{"dialogue":[]},{"dialogue":{}}]:check(not Service.validate_flags(malformed),"malformed primitive dialogue rejected")
	quit(1 if failures else 0)
