extends SceneTree
class Fighter extends CharacterBody2D:
	var facing := Vector2.RIGHT
	var dead := false
	var hp := 100.0
	var max_health := 100.0
	var knockback := Vector2.ZERO
	var statuses := {}
	var shield := 0.0
	var shield_time := 0.0
	func take_damage(amount: float,_direction: Vector2) -> void: hp = maxf(0,hp-amount)
class Model extends RefCounted:
	var skills = load("res://systems/skills/skill_book.gd").new()
	var hp := 100.0
	var mana := 100.0
	var stamina := 100.0
	var temporary_modifiers: Array = []
	var party = load("res://systems/party/party_state.gd").new()
	var survival = load("res://systems/survival/survival_model.gd").new()
	func damage() -> float: return 10.0
	func max_hp() -> float: return 100.0
	func max_mana() -> float: return 100.0
	func derived_stats() -> Dictionary: return {"max_stamina":100.0}
class Arena extends Node2D:
	var enemies: Array = []
	var actions: Array = []
	func can_class_action(action: String,_effect: Dictionary,_actor) -> bool: return action == "reveal"
	func perform_class_action(action: String,_effect: Dictionary,_actor) -> bool:
		actions.append(action)
		return true
var failures := 0
func check(ok: bool,label: String) -> void:
	print(("PASS: " if ok else "FAIL: ")+label)
	if not ok: failures += 1
func _initialize() -> void: call_deferred("run")
func run() -> void:
	if not ResourceLoader.exists("res://systems/skills/archetype_effects.gd"):
		check(false,"class mechanics exist")
		quit(1)
		return
	var state = Model.new()
	var arena = Arena.new(); root.add_child(arena)
	var actor = Fighter.new(); arena.add_child(actor)
	var target = Fighter.new(); target.position = Vector2(40,0); arena.add_child(target); arena.enemies=[target]
	var runtime = load("res://systems/skills/skill_runtime.gd").new(); actor.add_child(runtime); runtime.configure(actor,arena,state); runtime.set_physics_process(false)
	runtime.apply_effect({"type":"resource","resource":"rage","power":25.0,"requires_hit":true,"radius":80.0})
	check(state.skills.resources.rage == 25,"hit generator gains rage")
	var skill = load("res://systems/skills/skill_definition.gd").new()
	skill.id="test_cost"; skill.health_cost=30; skill.resource_cost={"rage":30}; skill.mana_cost=5; skill.cooldown=2; skill.effects.assign([{"type":"heal","power":5.0}])
	state.skills.catalog[skill.id]=skill; state.skills.ranks[skill.id]=1
	check(not runtime.cast(skill.id) and state.hp==100 and state.mana==100,"insufficient class resource no partial charge")
	state.skills.resources.rage=40
	check(runtime.cast(skill.id) and state.hp==75 and state.mana==95 and state.skills.resources.rage==10,"health resource mana costs deducted atomically")
	runtime.apply_effect({"type":"stealth","duration":3.0,"power":0.8})
	check(runtime.stealthed and actor.modulate.a < 1,"stealth has timed observable state")
	runtime.apply_effect({"type":"form","form":"wolf","duration":4.0,"modifiers":{"percent":{"movement_speed":0.3}}})
	check(runtime.form_id=="wolf" and not state.temporary_modifiers.is_empty(),"transformation changes derived modifiers")
	actor.statuses.poison={"remaining":8.0,"power":2.0}; state.survival.disease=40
	runtime.apply_effect({"type":"cleanse","statuses":["poison"],"disease":20.0})
	check(not actor.statuses.has("poison") and state.survival.disease==20,"cleanse treats status and disease")
	runtime.apply_effect({"type":"zone","radius":100.0,"duration":3.0,"interval":1.0,"pulse":[{"type":"attack","power":1.0,"element":"fire"}]})
	var hp: float=target.hp
	runtime._physics_process(1.0)
	check(target.hp < hp,"stationary totem pulses actual damage")
	var second=Fighter.new(); second.position=Vector2(90,0); arena.add_child(second); arena.enemies.append(second)
	runtime.break_stealth()
	runtime.apply_effect({"type":"chain","power":1.0,"radius":60.0,"jump_radius":70.0,"count":2,"falloff":0.5,"element":"lightning"})
	check(second.hp==95,"chain jumps to second target with falloff")
	runtime.apply_effect({"type":"pull","radius":150.0,"power":100.0})
	check(second.knockback.x<0,"pull redirects real actor velocity")
	runtime.apply_effect({"type":"world_action","action":"reveal"})
	check(arena.actions==["reveal"],"world utility dispatches real hook")
	runtime._physics_process(10.0)
	check(not runtime.stealthed and runtime.form_id=="" and actor.modulate.a==1,"stealth form expire cleanly")
	var vanish=load("res://systems/skills/skill_definition.gd").new()
	vanish.id="test_vanish"; vanish.effects.assign([{"type":"attack","power":0.5,"radius":100.0},{"type":"stealth","duration":4.0,"power":0.5}])
	state.skills.catalog[vanish.id]=vanish; state.skills.ranks[vanish.id]=1
	check(runtime.cast(vanish.id) and runtime.stealthed,"offensive escape preserves newly applied stealth")
	state.skills.ranks.erase(vanish.id); state.skills.cooldowns.erase(vanish.id)
	var clone=load("res://systems/skills/skill_book.gd").new()
	state.skills.ranks.erase("test_cost"); state.skills.cooldowns.erase("test_cost")
	check(clone.restore(state.skills.to_dict(),1,1) and clone.resources.rage==10,"class resources save restore")
	arena.free()
	quit(1 if failures else 0)
