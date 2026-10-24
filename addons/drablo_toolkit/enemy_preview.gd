@tool
extends Control
var animator=preload("res://systems/animation/enemy_sprite.gd").new()
var mode := "idle"
var facing := Vector2.RIGHT
func _init(): custom_minimum_size=Vector2(280,180)
func _process(delta: float):
 animator.tick(delta,mode,facing); queue_redraw()
func _draw():
 draw_rect(Rect2(Vector2.ZERO,size),Color('#171b20'))
 animator.draw_on(self,Rect2(size*0.5-Vector2(48,64),Vector2(96,128)))
