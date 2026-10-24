extends SceneTree
class Fighter extends CharacterBody2D:
	var facing := Vector2.RIGHT
	var dead := false
	var hp := 1000.0
	var max_health := 1000.0
	var knockback := Vector2.ZERO
	var statuses := {}
	var shield := 0.0
	var shield_time := 0.0
	func take_damage(amount: float, _direction: Vector2) -> void: hp -= amount
class Model extends RefCounted:
	var skills = load("res://systems/skills/skill_book.gd").new()
	var mana := 999.0
	var stamina := 0.0
	var hp := 20.0
	var temporary_modifiers: Array = []
	func damage() -> float: return 10.0
	func max_hp() -> float: return 100.0
	func derived_stats() -> Dictionary: return {"max_stamina":100.0}
class Arena extends Node2D:
	var enemies: Array = []
	signal notice(text)
var failures := 0
func check(ok: bool, text: String) -> void:
	if ok: print("PASS: ", text)
	else:
		push_error("FAIL: " + text)
		failures += 1
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	if not ResourceLoader.exists("res://systems/skills/skill_runtime.gd"):
		check(false, "runtime exists")
		quit(1)
		return
	var arena = Arena.new()
	root.add_child(arena)
	var player = Fighter.new()
	arena.add_child(player)
	var target = Fighter.new()
	target.position = Vector2(40,0)
	arena.add_child(target)
	arena.enemies = [target]
	var state = Model.new()
	for id in state.skills.catalog: state.skills.learn(id,100,99)
	var runtime = load("res://systems/skills/skill_runtime.gd").new()
	player.add_child(runtime)
	runtime.configure(player,arena,state)
	runtime.set_physics_process(false)
	state.stamina = 100
	check(runtime.cast("cleave") and target.hp == 985, "cone damage and paid cast")
	target.position = Vector2(-40,0)
	var behind_hp: float = target.hp
	runtime.apply_effect({"type":"attack","power":1.0,"radius":85.0,"arc":100.0})
	check(target.hp == behind_hp, "cone rejects targets behind owner")
	target.position = Vector2(40,0)
	target.hp = 200.0
	runtime.apply_effect({"type":"execute","power":2.0,"radius":80.0,"threshold":0.3,"bonus":2.0})
	check(target.hp == 160.0, "execute doubles damage below threshold")
	runtime.cast("rend")
	var hp: float = target.hp
	runtime._physics_process(1.0)
	check(target.hp < hp, "bleed ticks damage")
	runtime.cast("whirlwind")
	hp = target.hp
	runtime._physics_process(0.5)
	check(target.hp < hp, "whirlwind scheduled hit")
	runtime.cast("guard")
	check(player.shield > 0, "shield pool applied")
	runtime.cast("shield_bash")
	check(target.statuses.has("stun"), "stun status applied")
	runtime.cast("defiant_roar")
	runtime.cast("sunder")
	check(target.statuses.has("weaken") and target.statuses.has("vulnerable"), "damage debuffs applied")
	runtime.cast("war_cry")
	check(not state.temporary_modifiers.is_empty(), "buff reaches stat modifiers")
	runtime.cast("second_wind")
	check(state.hp == 55, "healing affects HP")
	runtime.cast("rally")
	check(state.stamina > 45, "rally restores stamina")
	runtime.cast("earthbreaker")
	check(target.knockback.length() > 0, "knockback applied")
	runtime.cast("lunge")
	check(player.position.x > 100, "dash moves physical owner")
	runtime._physics_process(30)
	check(player.shield == 0 and target.statuses.is_empty() and state.temporary_modifiers.is_empty(), "timed effects expire")
	player.dead = true
	check(not runtime.cast("cleave"), "dead owner cannot cast")
	arena.free()
	quit(1 if failures else 0)
