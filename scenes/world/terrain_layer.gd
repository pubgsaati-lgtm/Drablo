extends Node2D
var theme := "village"
var ground: Texture2D
func _ready() -> void:
	z_index=-100
	ground=preload("res://systems/animation/asset_cache.gd").texture("res://assets/environment/moss_ground.png")
	queue_redraw()
func _draw() -> void:
	var tint: Color={"village":Color(0.7,0.75,0.7),"forest":Color(0.55,0.72,0.57),"swamp":Color(0.48,0.61,0.45),"ruins":Color(0.72,0.69,0.63),"crypt":Color(0.46,0.48,0.52)}.get(theme,Color.WHITE)
	draw_rect(Rect2(-1800,-1200,3600,2400),Color("#252d27"))
	if ground!=null:
		for x in range(-7,7):
			for y in range(-5,5):
				draw_texture_rect(ground,Rect2(x*256,y*256,256,256),false,tint)
	if theme=="crypt":
		for x in range(-18,18):
			for y in range(-12,12):
				var stone:=Rect2(x*100+posmod(y,2)*50,y*100,98,98)
				draw_rect(stone,Color(0.24,0.25,0.27,0.72))
				draw_rect(stone,Color(0.08,0.09,0.1,0.4),false)
		return
	# Continuous, irregular paths replace disconnected repeating diamond tiles.
	var half_width:=57.0 if theme=="village" else 38.0
	var perpendicular:=Vector2(-0.39,0.92).normalized()
	var ground_color:=Color("#3b3124") if theme=="village" else Color("#2b3427")
	for i in range(-34,34):
		var start:=Vector2(i*57,i*25+sin(float(i)*0.33)*8)
		var finish:=Vector2((i+1)*57,(i+1)*25+sin(float(i+1)*0.33)*8)
		draw_colored_polygon(PackedVector2Array([start+perpendicular*half_width,finish+perpendicular*half_width,finish-perpendicular*half_width,start-perpendicular*half_width]),ground_color)
		for lane in range(-2,3):
			var jitter:=sin(float(i*17+lane*13))*5
			var lane_at:Vector2=start.lerp(finish,0.4+sin(float(i+lane))*0.08)+perpendicular*(lane*17+jitter)
			var width:=11.0+float(posmod(i+lane*3,5))
			var height:=7.0+float(posmod(i+lane*5,4))
			var tone:=0.14+float(posmod(i*7+lane*3,8))*0.012
			var cobble:=Color(tone+0.06,tone+0.04,tone,0.61)
			draw_colored_polygon(PackedVector2Array([lane_at+Vector2(-width,-height),lane_at+Vector2(width*0.65,-height*0.8),lane_at+Vector2(width,height*0.5),lane_at+Vector2(-width*0.8,height)]),cobble)
