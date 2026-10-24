extends SceneTree
var failures := 0
func check(ok: bool,label: String):
	print(("PASS: " if ok else "FAIL: ")+label)
	if not ok: failures += 1
func _initialize(): call_deferred("run")
func run():
	var Party = load("res://systems/party/party_state.gd")
	var party = Party.new()
	check(party.recruit("bear","bear_test"),"bear joins as real companion species")
	if not party.has_method("combat_profile"):
		check(false,"companion role mechanics missing")
		quit(1);return
	party.recruit("raven","raven_test");party.recruit("priest","priest_test")
	check(party.combat_profile(party.members[0]).role == "tank" and party.combat_profile(party.members[1]).role == "ranged" and party.combat_profile(party.members[2]).role == "healer","species have distinct combat roles")
	party.members[0].hunger = 10;party.members[0].loyalty = 50
	party.tick_needs(30)
	check(party.members[0].hunger < 10 and party.members[0].loyalty < 50,"starvation affects fullness and loyalty")
	check(not party.feed_member("bear_test","water") and party.feed_member("bear_test","raw_meat"),"diet validated before feeding")
	var damage: float = party.combat_profile(party.members[0]).damage
	check(party.train_member("bear_test") and party.members[0].training == 1 and party.members[0].bond > 0 and party.combat_profile(party.members[0]).damage > damage,"training and bond improve actual combat profile")
	var restored = Party.new()
	check(restored.restore(JSON.parse_string(JSON.stringify(party.to_dict()))) and restored.members[0].training == 1,"training bond needs persist")
	var legacy = party.to_dict()
	for member in legacy.members: member.erase("training");member.erase("bond")
	check(restored.restore(legacy) and restored.members[0].training == 0,"legacy roster migrates training defaults")
	var state = load("res://systems/character/game_state.gd").new();state.new_character("Ecology","hunter")
	var world = load("res://scenes/world/world.tscn").instantiate();world.state = state;root.add_child(world)
	await process_frame
	world.set_process(false);world.player.set_physics_process(false)
	for enemy in world.enemies: enemy.set_physics_process(false)
	for i in range(3): state.add_item("raw_meat")
	world.player.position = world.wildlife_position
	check(world.tame_wolf() and world.tame_wolf() and world.tame_wolf() and state.party.find_member("wolf_ash") != null,"legacy three-feed wolf taming preserved")
	state.party.members.clear();state.party.recruit("bear","tank");state.party.recruit("priest","healer");state.party.recruit("raven","scout")
	world.refresh_companions()
	for ally in world.companions: ally.set_physics_process(false)
	world.companions[0].position = world.player.position + Vector2(20,0)
	var tank_hp: float = state.party.find_member("tank").hp
	check(world.intercept_damage(20) < 20 and state.party.find_member("tank").hp < tank_hp,"nearby tank takes actual intercepted damage")
	state.hp = 25
	world.companions[1].cooldown = 0
	world.companions[1]._physics_process(0.1)
	check(state.hp > 25,"healer actively restores wounded player")
	var before_food: int = world.economy.count("raw_meat")
	check(not world.feed_companion("tank") and world.economy.count("raw_meat") == before_food,"no free feeding when inventory lacks food")
	state.add_item("raw_meat");state.party.find_member("tank").hunger=30
	check(world.feed_companion("tank") and world.economy.count("raw_meat")==0,"feeding consumes actual matching diet item")
	var stamina: float=state.stamina
	check(world.train_companion("tank") and state.stamina==stamina-10,"training consumes player stamina")
	var raven = world.companions[2]
	var target = world.enemies[0]
	target.position = raven.position + Vector2(180,0)
	raven.cooldown = 0
	raven._physics_process(0.01)
	raven._physics_process(0.25)
	var ranged_found := false
	for child in world.get_children():
		if child.get_script() == load("res://systems/combat/projectile.gd") and child.source == raven: ranged_found = child.is_target(target)
	check(ranged_found,"raven launches friendly ranged projectile at enemies")
	state.party.members.clear()
	state.level = 3; state.skill_points = 3
	world.transition_region("res://data/maps/ashwood.json",Vector2(-900,550))
	world.player.set_physics_process(false)
	for enemy in world.enemies: enemy.set_physics_process(false)
	for i in range(4): state.add_item("raw_meat")
	check(world.tame_animal("bear_ashwood") and world.tame_animal("bear_ashwood") and state.quest_flags.animal_trust.bear_ashwood == 50,"bear requires four diet feeds with partial trust")
	world.sync_loot()
	var snapshot = JSON.parse_string(JSON.stringify(state.to_dict()))
	check(state.restore(snapshot) and state.quest_flags.animal_trust.bear_ashwood == 50,"animal trust persists through real state restore")
	check(world.tame_animal("bear_ashwood") and world.tame_animal("bear_ashwood") and state.party.find_member("bear_ashwood").kind == "bear","restored taming finishes without losing paid feeds")
	world.queue_free();await process_frame
	print("COMPANION_ECOLOGY_TESTS failures=",failures)
	quit(0 if failures==0 else 1)
