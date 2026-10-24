extends SceneTree
var failures := 0
func check(ok: bool,label: String):
	print(("PASS: " if ok else "FAIL: ") + label)
	if not ok: failures += 1
func _initialize():
	call_deferred("run")
func run():
	if not FileAccess.file_exists("res://systems/combat/combat_rules.gd"):
		check(false,"combat rules missing")
		quit(1)
		return
	var Rules = load("res://systems/combat/combat_rules.gd")
	check(Rules.attack(10,{"critical_chance":0.0,"critical_damage":2.0},0).damage == 10,"zero crit chance never procs at roll zero")
	check(Rules.attack(10,{"critical_chance":0.5,"critical_damage":2.0},0).damage == 20,"low roll produces real critical damage")
	check(Rules.attack(10,{"critical_chance":0.5,"critical_damage":2.0},1).damage == 10,"roll one misses partial crit chance")
	check(Rules.attack(10,{"critical_chance":1.0,"critical_damage":2.0},1).damage == 20,"guaranteed crit includes roll one boundary")
	var stats = {"dodge":0.5,"block_chance":0.5,"armor":100.0,"fire_resistance":0.5,"curse_resistance":0.25}
	check(Rules.defend(100,stats,"physical",0,1).damage == 0,"dodge prevents hit")
	check(Rules.defend(100,stats,"physical",1,0).damage == 25,"block halves hit then armor mitigates")
	check(Rules.defend(100,stats,"physical",1,1).damage == 50,"ordinary physical hit uses armor")
	check(Rules.defend(100,stats,"fire",1,0).damage == 50,"fire uses resistance without physical block or armor")
	check(Rules.defend(100,stats,"bone",1,1).damage == 75,"bone uses curse resistance")
	check(Rules.defend(100,stats,"true",0,0).damage == 100,"survival damage bypasses avoidance")
	check(Rules.defend(100,{"dodge":0.0,"block_chance":0.0},"physical",0,0).damage == 100,"zero defense chance never procs")
	var world = load("res://scenes/world/world.tscn").instantiate()
	world.state = load("res://systems/character/game_state.gd").new()
	world.state.new_character("Combat test")
	root.add_child(world)
	await process_frame
	world.set_process(false)
	for enemy in world.enemies: enemy.set_physics_process(false)
	world.player.set_physics_process(false)
	world.player.skill_runtime.set_physics_process(false)
	world.player.combat_roll = func(): return 0.0
	var old_hp: float = world.state.hp
	world.player.shield = 20
	world.player.take_damage(10,Vector2.ZERO)
	check(world.state.hp == old_hp and world.player.shield == 20,"actual dodge preserves HP and shield")
	world.player.take_damage(5,Vector2.ZERO,"true")
	check(world.state.hp == old_hp - 5 and world.player.shield == 20 and not world.player.was_last_hit_dodged(),"actual survival hit bypasses shield and clears dodge result")
	world.state.hp = old_hp
	world.player.shield = 0
	var rolls = [1.0,0.0]
	world.player.combat_roll = func(): return rolls.pop_front()
	world.player.take_damage(10,Vector2.ZERO)
	check(world.player.last_hit.blocked and is_equal_approx(world.state.hp,old_hp - 5 * 100.0 / 104.0),"actual block reduces physical damage without cancelling hit")
	world.state.hp = old_hp
	world.player.combat_roll = func(): return 1.0
	world.player.shield = 0
	world.state.temporary_modifiers = [{"flat":{"fire_resistance":0.48}}]
	world.player.take_elemental_damage(20,Vector2.ZERO,"fire")
	check(is_equal_approx(world.state.hp,old_hp - 10),"actor elemental hit applies derived resistance")
	world.state.temporary_modifiers = []
	world.player.combat_roll = func(): return 0.0
	var target = world.enemies[0]
	target.position = world.player.position + Vector2(30,0)
	for i in range(1,world.enemies.size()): world.enemies[i].position = Vector2(1600,1000)
	world.player.facing = Vector2.RIGHT
	world.player.empowered = false
	var target_hp: float = target.hp
	var expected: float = world.state.damage() * world.state.stats().critical_damage
	world.player.impact()
	check(is_equal_approx(target.hp,target_hp - expected),"player melee applies actual critical multiplier")
	world.state.class_id = "hunter"
	world.player.impact()
	var projectile
	for child in world.get_children():
		if child.get_script() == load("res://systems/combat/projectile.gd"): projectile = child
	check(projectile != null and is_equal_approx(projectile.damage,expected),"basic ranged projectile carries rolled critical damage")
	world.queue_free()
	await process_frame
	print("COMBAT_RULES_TESTS failures=",failures)
	quit(0 if failures == 0 else 1)
