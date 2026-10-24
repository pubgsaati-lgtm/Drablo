extends Node2D
# Short-lived original procedural collision feedback, independent of gameplay.
var element: String="physical"
var lifetime:=0.32
var elapsed:=0.0
var tint: Color
func _ready() -> void:
	z_index=12
	tint={"fire":Color("#ff713e"),"poison":Color("#9de369"),"cold":Color("#87d2f9"),"ice":Color("#87d2f9"),"lightning":Color("#cad1ff"),"bone":Color("#cbe0b6"),"shadow":Color("#b888ee")}.get(element,Color("#e7dcb4"))
func _process(delta:float) -> void:
	elapsed+=delta
	if elapsed>=lifetime:
		queue_free()
	else:queue_redraw()
func _draw() -> void:
	var f:=clampf(elapsed/lifetime,0,1)
	var alpha:float=1-f
	draw_circle(Vector2.ZERO,18+f*13,Color(tint,alpha*0.11))
	draw_arc(Vector2.ZERO,8+f*15,0,TAU,28,Color(tint,alpha*0.75),2,true)
	for i in range(9):
		var angle:=TAU*float(i)/9+float(i%3)*0.23
		var direction:=Vector2.from_angle(angle)
		var at:=direction*(5+f*(14+i%4*3))
		draw_line(at-direction*(5*(1-f)),at+direction*(3*(1-f)),Color(tint,alpha),2,true)
		draw_circle(at,1.5,Color(1,0.96,0.80,alpha))
