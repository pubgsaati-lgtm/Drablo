extends SceneTree
var failures := 0
func check(ok: bool,label: String):
	print(("PASS: " if ok else "FAIL: ") + label)
	if not ok: failures += 1
func _initialize(): call_deferred("run")
func run():
	if not FileAccess.file_exists("res://data/maps/ashwood.json"):
		check(false,"connected forest region missing")
		quit(1); return
	var State = load("res://systems/character/game_state.gd")
	var World = load("res://scenes/world/world.tscn")
	var state = State.new(); state.new_character("Regions")
	var world = World.instantiate(); world.state = state; root.add_child(world)
	await process_frame
	world.set_process(false); world.player.set_physics_process(false)
	for enemy in world.enemies: enemy.set_physics_process(false)
	var guard = world.enemies[0]
	guard.hp = 31.0; guard.position = Vector2(330,120); guard.statuses = {"weaken":{"remaining":4.0,"power":0.2}}
	world.spawn_drop("potion",Vector2(40,40))
	check(world.transition_region("res://data/maps/ashwood.json",Vector2(-1300,0)),"village to populated forest")
	check(world.map_definition.data.id == "ashwood" and world.enemies.size() >= 4,"forest has real enemy population")
	check(state.ground_loot.is_empty(),"village loot not duplicated into forest")
	check(world.transition_region("res://data/maps/kulkapi.json",Vector2.ZERO),"return to village")
	var restored_guard
	for enemy in world.enemies:
		if enemy.spawn_id == guard.spawn_id: restored_guard = enemy
	check(restored_guard != null and restored_guard.hp == 31.0 and restored_guard.position == Vector2(330,120) and restored_guard.statuses.weaken.remaining == 4.0,"enemy HP position and status survive region return")
	check(world.drops.size() == 1,"region loot restored once")
	world.transition_region("res://data/maps/mirefen.json",Vector2(-1300,0))
	world.sync_loot()
	var save = JSON.parse_string(JSON.stringify(state.to_dict()))
	var restored = State.new()
	check(restored.restore(save),"region snapshot accepted by real save model")
	world.queue_free(); await process_frame
	var loaded = World.instantiate(); loaded.state = restored; root.add_child(loaded)
	await process_frame
	check(loaded.map_definition.data.id == "mirefen","save loads active swamp region")
	loaded.set_process(false)
	loaded.player.set_physics_process(false)
	for enemy in loaded.enemies: enemy.set_physics_process(false)
	var chest: Dictionary = loaded.map_definition.data.containers[0]
	loaded.player.position = Vector2(chest.position[0],chest.position[1])
	var hp_before: float = restored.hp
	check(not loaded.can_class_action("unlock",{"radius":100,"power":0},loaded.player),"impossible lock preflight rejects without costs")
	check(loaded.can_class_action("disarm",{"radius":100,"power":50},loaded.player) and loaded.perform_class_action("disarm",{"radius":100,"power":50},loaded.player),"class disarm hook changes persistent trap")
	check(loaded.perform_class_action("unlock",{"radius":100,"power":50},loaded.player),"class lockpick unlocks real container")
	check(loaded.open_container(chest.id) and restored.hp == hp_before,"disarmed treasure grants reward without trap damage")
	var gold_before: int = restored.gold
	check(not loaded.open_container(chest.id) and restored.gold == gold_before,"treasure cannot duplicate rewards")
	loaded.transition_region("res://data/maps/ashwood.json",Vector2(-1300,0))
	loaded.state.weather.hour = 12
	loaded.living.tick(100)
	var npc: Dictionary = loaded.map_definition.data.npcs[0]
	loaded.player.position = loaded.living.npc_position(npc.id)
	check(loaded.living.service_available(npc.id),"NPC offers daytime scheduled service")
	loaded.state.weather.hour = 23; loaded.living.tick(100)
	check(not loaded.living.service_available(npc.id),"NPC closes service at night")
	loaded.player.position = loaded.living.npc_position(npc.id)
	check(loaded.perform_class_action("steal",{"radius":100,"power":50},loaded.player),"steal transfers persistent NPC purse once")
	check(not loaded.perform_class_action("steal",{"radius":100,"power":50},loaded.player),"NPC purse cannot be stolen twice")
	var Validator = load("res://systems/world/region_state_validator.gd")
	var invalid = restored.quest_flags.duplicate(true)
	invalid.world_regions.mirefen.enemies = {"bad":{"hp":"oops"}}
	check(not Validator.validate(invalid),"malformed living enemy save rejected")
	loaded.queue_free(); await process_frame
	print("LIVING_WORLD_TESTS failures=",failures)
	quit(0 if failures == 0 else 1)
