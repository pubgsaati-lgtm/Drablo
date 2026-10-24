extends SceneTree
class Fighter extends StaticBody2D:
	var hp := 100.0
	var max_health := 100.0
	var dead := false
	var is_player := false
	var statuses := {}
	func take_damage(amount: float,_direction: Vector2) -> void:
		hp = maxf(0,hp-amount)
		dead = hp <= 0
class Arena extends Node2D:
	var enemies: Array = []
	var player
var failures := 0
func check(ok: bool,label: String) -> void:
	print(("PASS: " if ok else "FAIL: ")+label)
	if not ok: failures += 1
func _initialize() -> void: call_deferred("run")
func body(arena: Node2D,at: Vector2,wall: bool = false):
	var node = StaticBody2D.new() if wall else Fighter.new()
	node.collision_layer = 1 if wall else 4
	node.position = at
	var collision := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(8,40)
	collision.shape = shape
	node.add_child(collision)
	arena.add_child(node)
	return node
func shot(arena,source,options: Dictionary = {}):
	var projectile = load("res://systems/combat/projectile.gd").new()
	arena.add_child(projectile)
	projectile.initialize(arena,source,Vector2.RIGHT,20,10000,1000,options)
	projectile.set_physics_process(false)
	return projectile
func run() -> void:
	if not ResourceLoader.exists("res://systems/combat/projectile.gd"):
		check(false,"projectile implementation exists")
		quit(1)
		return
	var arena = Arena.new()
	root.add_child(arena)
	var source = body(arena,Vector2.ZERO)
	source.is_player = true
	arena.player = source
	var target = body(arena,Vector2(100,0))
	arena.enemies = [target]
	await physics_frame
	await physics_frame
	var projectile = shot(arena,source,{"element":"fire","life_steal":0.5})
	source.hp = 50
	projectile._physics_process(0.1)
	check(target.hp == 80 and source.hp == 60,"swept fast shot damages target and life steals")
	check(target.statuses.has("burn"),"elemental burn status applied")
	check(projectile.is_queued_for_deletion(),"non piercing projectile ends on impact")
	await process_frame
	var wall = body(arena,Vector2(50,0),true)
	await physics_frame
	await physics_frame
	projectile = shot(arena,source)
	projectile._physics_process(0.1)
	check(target.hp == 80 and projectile.is_queued_for_deletion(),"thin wall blocks fast projectile without tunneling")
	wall.free()
	await process_frame
	var second = body(arena,Vector2(200,0))
	var third = body(arena,Vector2(300,0))
	arena.enemies.append_array([second,third])
	await physics_frame
	await physics_frame
	projectile = shot(arena,source,{"pierce":1})
	projectile._physics_process(0.1)
	check(target.hp == 60 and second.hp == 80 and third.hp == 100,"pierce one hits exactly two targets once")
	await process_frame
	second.position = Vector2(110,25)
	await physics_frame
	await physics_frame
	projectile = shot(arena,source,{"aoe":50,"element":"cold"})
	projectile._physics_process(0.1)
	check(target.hp == 40 and second.hp == 60 and third.hp == 100,"impact AoE hits nearby target once")
	check(second.statuses.has("freeze"),"AoE applies elemental status")
	await process_frame
	projectile = load("res://systems/combat/projectile.gd").new()
	arena.add_child(projectile)
	check(not projectile.initialize(arena,source,Vector2.ZERO,20,100,50),"zero direction rejected")
	projectile.initialize(arena,source,Vector2.UP,20,10000,25)
	projectile.set_physics_process(false)
	projectile._physics_process(1.0)
	check(projectile.is_queued_for_deletion() and projectile.position.distance_to(source.position) <= 25.01,"range expires without overshooting")
	await process_frame
	arena.free()
	quit(1 if failures else 0)
