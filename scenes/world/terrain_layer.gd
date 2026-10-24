extends Node2D
var theme := 'village'
var ground: Texture2D
func _ready():
 z_index = -100
 ground = preload('res://systems/animation/asset_cache.gd').texture('res://assets/environment/moss_ground.png')
 queue_redraw()
func _draw():
 var tint: Color = {'village':Color(0.7,0.75,0.7),'forest':Color(0.55,0.72,0.57),'swamp':Color(0.48,0.61,0.45),'ruins':Color(0.72,0.69,0.63),'crypt':Color(0.46,0.48,0.52)}.get(theme,Color.WHITE)
 draw_rect(Rect2(-1800,-1200,3600,2400),Color('#252d27'))
 if ground != null:
  for x in range(-7,7):
   for y in range(-5,5): draw_texture_rect(ground,Rect2(x*256,y*256,256,256),false,tint)
 if theme == 'crypt':
  for x in range(-18,18):
   for y in range(-12,12):
    var stone := Rect2(x*100+posmod(y,2)*50,y*100,98,98)
    draw_rect(stone,Color(0.24,0.25,0.27,0.72)); draw_rect(stone,Color(0.08,0.09,0.1,0.4),false)
 else:
  for i in range(-27,28):
   for j in range(-2,3):
    var at := Vector2(i*57+j*31,i*25-j*16)
    draw_colored_polygon(PackedVector2Array([at,at+Vector2(28,-14),at+Vector2(56,0),at+Vector2(28,14)]),Color(0.24,0.25,0.24,0.8))
