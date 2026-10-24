extends CanvasLayer
var world:Node2D
var label:Label
var enabled:=false
var elapsed:=0.0
var frame_ms:=0.0
var refresh:=0.0
func _ready():
 layer=100; process_mode=Node.PROCESS_MODE_ALWAYS
 label=Label.new(); label.position=Vector2(12,12); label.mouse_filter=Control.MOUSE_FILTER_IGNORE
 label.add_theme_color_override('font_color',Color('#a5edb0')); label.add_theme_font_size_override('font_size',14)
 add_child(label); label.visible=false
func _input(event):
 if event is InputEventKey and event.pressed and not event.echo and event.keycode==KEY_F4:
  enabled=not enabled; label.visible=enabled; get_viewport().set_input_as_handled()
func snapshot() -> Dictionary:
 var asleep:=0; var shown:=0; var projectiles:=0
 for enemy in world.enemies:
  if enemy.ai_sleeping: asleep+=1
  if enemy.visible: shown+=1
 for child in world.get_children():
  if child.get_script()==preload('res://systems/combat/projectile.gd'): projectiles+=1
 return {'fps':Engine.get_frames_per_second(),'frame_ms':frame_ms,'process_ms':Performance.get_monitor(Performance.TIME_PROCESS)*1000,'physics_ms':Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)*1000,'nodes':int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),'enemies':world.enemies.size(),'sleeping':asleep,'visible':shown,'projectiles':projectiles,'particles':world.overlay.particles.size(),'labels':world.floating_pool.active.size(),'pool_created':world.floating_pool.created,'pool_reused':world.floating_pool.reused}
func _process(delta):
 frame_ms=lerpf(frame_ms,delta*1000,0.1); refresh+=delta
 if not enabled or not is_instance_valid(world) or refresh<0.25: return
 refresh=0
 var stats=snapshot()
 label.text='F4 Profil · FPS %d · Frame %.2f ms
Process %.2f ms · Physics %.2f ms · Nodes %d
Enemies %d · AI asleep %d · Visible %d
Projectiles %d · Particles %d · Labels %d
Label pool created %d · reused %d' % [stats.fps,stats.frame_ms,stats.process_ms,stats.physics_ms,stats.nodes,stats.enemies,stats.sleeping,stats.visible,stats.projectiles,stats.particles,stats.labels,stats.pool_created,stats.pool_reused]
