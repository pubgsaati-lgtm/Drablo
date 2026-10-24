@tool
extends RefCounted
## Rows: E, SE, S, SW, W, NW, N, NE. Columns hold named clip frames.
var definition: Resource
var texture: Texture2D
var mode := "idle"
var elapsed := 0.0
var direction := 0
var playing := true
var speed := 1.0
var requested_mode := 'idle'
var pose_elapsed := 0.0
func configure(value: Resource) -> bool:
 if value==null or not value.validate() or value.sprite_sheet.is_empty(): return false
 definition=value; texture=preload('res://systems/animation/asset_cache.gd').texture(value.sprite_sheet); mode="idle"; elapsed=0; direction=0
 return texture!=null
func tick(delta: float,state: String,facing: Vector2) -> void:
 if definition==null: return
 if requested_mode!=state: requested_mode=state; pose_elapsed=0
 pose_elapsed+=maxf(0,delta)
 var selected=state if definition.clips.has(state) else "idle"
 if selected!=mode: mode=selected; elapsed=0
 if facing.is_finite() and not facing.is_zero_approx(): direction=posmod(roundi(facing.angle()/(PI/4)),8)
 if playing and is_finite(delta) and delta>0: elapsed=minf(86400,elapsed+delta*clampf(speed,0.1,4))
func frame() -> int:
 if definition==null: return 0
 var clip:Dictionary=definition.clips[mode]
 var index=int(elapsed*definition.animation_fps)
 return int(clip.start)+(index%int(clip.count) if clip.loop else mini(index,int(clip.count)-1))
func region() -> Rect2:
 if texture==null: return Rect2()
 var cell=Vector2(float(texture.get_width())/definition.frame_count,float(texture.get_height())/8)
 return Rect2(Vector2(frame(),direction)*cell,cell)
func draw_on(node: CanvasItem, destination: Rect2 = Rect2(-32,-64,64,64)) -> bool:
 if texture==null: return false
 if requested_mode=='death' and not definition.clips.has('death'):
  node.draw_set_transform(Vector2(0,-8),PI*0.5,Vector2(0.75,0.75))
  node.draw_texture_rect_region(texture,Rect2(-32,-32,64,64),region(),Color(0.5,0.5,0.5,0.8))
  node.draw_set_transform(Vector2.ZERO)
  return true
 var offset=Vector2.ZERO
 if requested_mode in ['attack','cast'] and not definition.clips.has(requested_mode): offset=Vector2.from_angle(direction*PI/4)*sin(minf(1,pose_elapsed/.4)*PI)*8
 if requested_mode=='hurt' and not definition.clips.has('hurt'): offset=-Vector2.from_angle(direction*PI/4)*4
 destination.position+=offset
 # Quadrupeds need a wider, higher drawing rectangle than humanoids.
 # Keep their feet at the actor origin instead of burying the body in ground.
 if definition != null and "wolf" in str(definition.id):
  destination=Rect2(-52,-86,104,90)
  destination.position+=offset
 node.draw_texture_rect_region(texture,destination,region())
 return true
