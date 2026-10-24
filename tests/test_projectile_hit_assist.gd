extends SceneTree
# Validates projectile aim forgiveness and hard obstruction, without gameplay saves.
class Dummy extends StaticBody2D:
	var hp:=100.0
	var max_health:=100.0
	var dead:=false
	var is_player:=false
	var statuses:Dictionary={}
	func take_damage(amount:float,_from:Vector2) -> void:
		hp=maxf(0,hp-amount)
		dead=hp<=0
class Arena extends Node2D:
	var enemies:Array=[]
	var player:Node2D
var failures:=0
func check(ok:bool,label:String) -> void:
	print(("PASS: " if ok else "FAIL: ")+label)
	if not ok:failures+=1
func _initialize() -> void:
	call_deferred("run")
func dummy(arena:Node2D,where:Vector2,layer:int,extent:Vector2) -> Dummy:
	var n:=Dummy.new()
	n.collision_layer=layer
	n.collision_mask=0
	n.position=where
	var collider:=CollisionShape2D.new()
	var shape:=RectangleShape2D.new()
	shape.size=extent
	collider.shape=shape
	n.add_child(collider)
	arena.add_child(n)
	return n
func fire(arena:Arena,from:Dummy) -> Node2D:
	var shot=load("res://systems/combat/projectile.gd").new()
	arena.add_child(shot)
	shot.initialize(arena,from,Vector2.RIGHT,20.0,2000.0,400.0,{"element":"bone"})
	shot.set_physics_process(false)
	return shot
func run() -> void:
	var arena:=Arena.new()
	root.add_child(arena)
	var player:=dummy(arena,Vector2.ZERO,2,Vector2(12,20))
	player.is_player=true
	arena.player=player
	var target:=dummy(arena,Vector2(140,23),4,Vector2(8,18))
	arena.enemies=[target]
	await physics_frame
	await physics_frame
	var shot=fire(arena,player)
	shot._physics_process(0.1)
	check(target.hp==80.0,"visual near miss strikes enemy within 28 units")
	await process_frame
	var wall:=dummy(arena,Vector2(67,0),1,Vector2(10,70))
	await physics_frame
	await physics_frame
	shot=fire(arena,player)
	shot._physics_process(0.1)
	check(target.hp==80.0,"solid wall blocks forgiving aim")
	await process_frame
	arena.queue_free()
	await process_frame
	quit(1 if failures else 0)
