extends Node
var main
var elapsed:=0.0
func _process(delta):
 elapsed+=delta
 if elapsed>=0.5: elapsed=0; refresh()
func refresh():
 if main==null or not is_instance_valid(main.world): return
 var world=main.world; var values=main.settings.values
 if is_instance_valid(world.overlay):
  world.overlay.intensity=values.effects
  if world.overlay.get('particle_density')!=null: world.overlay.particle_density=values.particles
  if world.overlay.get('post_processing')!=null: world.overlay.post_processing=values.post_processing
 var camera=world.player.get_node_or_null('Camera2D') if is_instance_valid(world.player) else null
 if camera!=null: camera.position_smoothing_enabled=values.camera_effects
 for light in world.find_children('*','PointLight2D',true,false):
  light.shadow_enabled=values.shadows>0
  light.shadow_filter=[Light2D.SHADOW_FILTER_NONE,Light2D.SHADOW_FILTER_NONE,Light2D.SHADOW_FILTER_PCF5,Light2D.SHADOW_FILTER_PCF13][values.shadows]
