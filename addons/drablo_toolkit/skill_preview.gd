@tool
extends Control
var definition: Resource
var playing := false
var playback_speed := 1.0
var elapsed := 0.0
var frame := 0
var projectile_progress := 0.0
var icon: Texture2D
var animation_texture: Texture2D
var projectile_texture: Texture2D
func _init():
 custom_minimum_size=Vector2(280,180)
 mouse_filter=Control.MOUSE_FILTER_IGNORE
func configure(value: Resource) -> bool:
 if value==null or not value.validate(): return false
 definition=value
 icon=load(value.icon_path) if not value.icon_path.is_empty() else null
 animation_texture=load(value.animation_path) if not value.animation_path.is_empty() else null
 projectile_texture=load(value.projectile_path) if not value.projectile_path.is_empty() else null
 elapsed=0; frame=0; projectile_progress=0; queue_redraw()
 return true
func advance(delta: float):
 if not playing or definition==null or not is_finite(delta) or delta<=0: return
 elapsed=fmod(elapsed+delta*clampf(playback_speed,0.1,4),3600)
 frame=int(elapsed*definition.animation_fps)%definition.animation_frames
 projectile_progress=fmod(elapsed,1.5)/1.5
 queue_redraw()
func _process(delta: float): advance(delta)
func _draw():
 draw_rect(Rect2(Vector2.ZERO,size),Color('#171b20'))
 if definition==null: return
 if icon!=null: draw_texture_rect(icon,Rect2(8,8,40,40),false)
 if animation_texture!=null:
  var width=float(animation_texture.get_width())/definition.animation_frames
  draw_texture_rect_region(animation_texture,Rect2(55,35,100,100),Rect2(frame*width,0,width,animation_texture.get_height()))
 else:
  draw_circle(Vector2(85,100),18,Color('#65798d'))
 var at=Vector2(110+projectile_progress*maxf(1,size.x-150),100)
 if projectile_texture!=null: draw_texture_rect(projectile_texture,Rect2(at-Vector2(12,12),Vector2(24,24)),false)
 else:
  for effect in definition.effects:
   if effect.type=='projectile': draw_circle(at,5,Color('#bf9c67'))
 var pulse=0.5+0.5*sin(elapsed*TAU)
 for effect in definition.effects:
  if effect.has('radius'): draw_arc(Vector2(size.x*0.65,100),clampf(float(effect.radius)*0.2,8,65)*pulse,0,TAU,32,Color(0.4,0.7,1,0.7),2)
