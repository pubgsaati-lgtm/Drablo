extends SceneTree
class Fighter extends CharacterBody2D:
	var dead := false
	var hp := 100.0
	var max_health := 100.0
	var facing := Vector2.RIGHT
	var is_player := true
	var statuses := {}
	var crit_calls := 0
	func critical_damage(amount: float) -> float:
		crit_calls += 1
		return amount*2.0
	func take_damage(amount: float,_dir: Vector2) -> void: hp -= amount
class ElementalTarget extends Fighter:
	var last_element := ""
	var absorb_all := false
	func take_elemental_damage(amount: float,direction: Vector2,element: String) -> void:
		last_element = element
		if not absorb_all: take_damage(amount*0.5,direction)
class Model extends RefCounted:
	var hp := 100.0
	var class_id := "necromancer"
	func damage() -> float: return 10.0
class Arena extends Node2D:
	var enemies: Array = []
	var player
var failures := 0
func check(ok: bool,label: String) -> void:
	print(("PASS: " if ok else "FAIL: ")+label)
	if not ok: failures += 1
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var arena = Arena.new(); root.add_child(arena)
	var actor = Fighter.new(); arena.add_child(actor); arena.player = actor
	var target = ElementalTarget.new(); arena.add_child(target); target.position = Vector2(30,0); arena.enemies = [target]
	var state = Model.new()
	var runtime = load("res://systems/skills/skill_runtime.gd").new(); actor.add_child(runtime); runtime.configure(actor,arena,state); runtime.set_physics_process(false)
	runtime.damage_target(target,1.0)
	check(target.hp == 90 and target.last_element == "shadow" and actor.crit_calls == 1,"direct spell critical goes through elemental damage wrapper")
	var projectile = load("res://systems/combat/projectile.gd").new(); arena.add_child(projectile)
	projectile.initialize(arena,actor,Vector2.RIGHT,10,100,100,{"element":"fire"}); projectile.set_physics_process(false)
	projectile.hit_target(target)
	check(target.hp == 85 and target.last_element == "fire" and actor.crit_calls == 1,"projectile forwards element without second crit roll")
	projectile.free()
	runtime.apply_effect({"type":"projectile","power":1.0,"speed":100.0,"range":100.0,"element":"bone"})
	var spawned = arena.get_child(arena.get_child_count()-1)
	spawned.set_physics_process(false)
	check(spawned.damage == 20 and actor.crit_calls == 2,"skill projectile rolls critical exactly once at launch")
	spawned.free()
	var fallback = Fighter.new(); arena.add_child(fallback)
	runtime.damage_target(fallback,1.0)
	check(fallback.hp == 80,"legacy two argument targets remain supported")
	target.statuses.clear()
	target.absorb_all = true
	var hp_before: float = target.hp
	projectile = load("res://systems/combat/projectile.gd").new(); arena.add_child(projectile)
	projectile.initialize(arena,actor,Vector2.RIGHT,10,100,100,{"element":"poison"}); projectile.set_physics_process(false)
	projectile.hit_target(target)
	check(target.hp == hp_before and target.statuses.is_empty(),"zero damage defended hit does not apply poison")
	projectile.free()
	target.absorb_all = false
	projectile = load("res://systems/combat/projectile.gd").new(); arena.add_child(projectile)
	projectile.initialize(arena,actor,Vector2.RIGHT,10,100,100,{"element":"poison"}); projectile.set_physics_process(false)
	projectile.hit_target(target)
	check(target.hp < hp_before and target.statuses.has("poison"),"damaging hit applies poison")
	projectile.free()
	arena.free()
	quit(1 if failures else 0)
