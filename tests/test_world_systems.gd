extends SceneTree
var failures := 0
const State = preload("res://systems/character/game_state.gd")
const World = preload("res://scenes/world/world.gd")
func check(ok: bool, label: String) -> void:
	if ok: print("PASS: ", label)
	else:
		push_error("FAIL: " + label)
		failures += 1
func fixture(kind: String = "warrior") -> Node2D:
	var world = World.new()
	world.state = State.new(); world.state.new_character("Test", kind)
	root.add_child(world)
	freeze(world)
	return world
func freeze(node: Node) -> void:
	node.set_process(false); node.set_physics_process(false)
	for child in node.get_children(): freeze(child)
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var world = fixture()
	world.state.weather.set_weather("rain")
	for i in range(80): world._process(0.25)
	check(world.state.survival.wetness > 0, "world rain increases actual player wetness")
	world.player.position = Vector2(-1200, -760)
	var wet: float = world.state.survival.wetness
	for i in range(40): world._process(0.25)
	check(world.indoors and world.overlay.sheltered and world.state.survival.wetness < wet, "world shelter suppresses rain and dries player")
	while world.state.remove_material("wood"): pass
	check(not world.build_fire() and world.state.camp.fuel == 0, "camp without wood rejected")
	world.state.add_item("wood")
	check(world.build_fire() and not world.state.remove_material("wood") and world.near_fire(), "camp consumes wood and creates nearby heat")
	world.state.survival.fatigue = 70
	world.enemies[0].position = world.player.position + Vector2(30, 0)
	world.rest_at_camp()
	check(world.state.survival.fatigue == 70, "nearby enemy prevents unsafe sleep")
	world.free()

	world = fixture("necromancer")
	var corpse = world.enemies[0]
	corpse.position = Vector2(35, 0)
	corpse.take_damage(9999, Vector2.ZERO)
	var mana: float = world.state.mana
	check(world.raise_dead() and world.companions.size() == 1 and world.state.mana == mana - 25, "eligible corpse becomes physical summoned companion for mana")
	mana = world.state.mana
	check(not world.raise_dead() and world.state.mana == mana and world.companions.size() == 1, "duplicate corpse cannot charge mana or create duplicate")
	freeze(world)
	await physics_frame
	var ally = world.companions[0]
	var target = world.enemies[1]
	ally.position = Vector2(0, 100); target.position = Vector2(25, 100)
	world.state.party.order = "attack"
	var hp: float = target.hp
	ally._physics_process(0.01)
	check(target.hp == hp, "summon attack waits for windup")
	ally._physics_process(0.25)
	check(target.hp < hp, "summon timed impact deals real enemy damage")
	var restored = State.new()
	check(restored.restore(world.state.to_dict()) and restored.party.members.size() == 1, "summoned roster survives state save/load")
	world.free()

	world = fixture("hunter")
	while world.state.remove_material("raw_meat"): pass
	for i in range(3): world.state.add_item("raw_meat")
	world.player.position = world.wildlife_position
	check(world.tame_wolf() and world.state.party.members.is_empty(), "first feeding builds trust without instant wolf")
	check(world.tame_wolf() and world.tame_wolf() and world.state.party.members.size() == 1 and world.companions.size() == 1, "three feedings create real wolf roster and actor")
	check(not world.state.remove_material("raw_meat"), "taming consumes all three raw meat portions")
	restored = State.new()
	check(restored.restore(world.state.to_dict()) and restored.party.find_member("wolf_ash") != null, "tamed wolf persists through validated save/load")
	world.free()

	world = fixture()
	world.navigation.block_circle(Vector2.ZERO, 60)
	var route: PackedVector2Array = world.navigation.path(Vector2(-192, 0), Vector2(192, 0))
	var safe := not route.is_empty()
	var detour := false
	for point in route:
		safe = safe and point.length() >= 60
		detour = detour or absf(point.y) > 60
	check(safe and detour, "navigation routes around known blocked circle")
	await physics_frame
	var attacker = world.enemies[0]
	attacker.position = Vector2(30, 0); world.player.position = Vector2.ZERO
	attacker.facing = Vector2.LEFT
	hp = world.state.hp
	attacker.attack(false)
	attacker._physics_process(0.15)
	check(world.state.hp == hp, "enemy windup has no premature damage")
	attacker._physics_process(0.25)
	check(world.state.hp < hp, "enemy timed impact reduces actual player health")
	var boss = world.enemies[-1]
	boss.hp = boss.max_health * 0.4
	boss._physics_process(0.01)
	check(boss.is_boss and boss.boss_phase == 2, "damaged boss enters second phase")
	world.free()
	await process_frame
	print("World systems failures: ", failures)
	quit(1 if failures else 0)
