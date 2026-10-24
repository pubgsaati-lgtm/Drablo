extends SceneTree
var failures=0
func check(ok: bool,label: String):
 print(('PASS: ' if ok else 'FAIL: ')+label)
 if not ok: failures+=1
func _initialize(): call_deferred('run')
func run():
 var main=load('res://scenes/main.tscn').instantiate(); root.add_child(main); await process_frame
 var artworks=main.ui.find_children('*','TextureRect',true,false)
 check(not artworks.is_empty() and artworks[0].texture!=null,'main menu loads bundled original background')
 main.state.new_character('Graphics'); main.start_world(); await process_frame
 check(main.settings.set_preset('low'),'low preset accepted')
 main.graphics_controller.refresh()
 check(not main.world.player.get_node('Camera2D').position_smoothing_enabled,'camera effects toggle changes actual camera')
 var lights=main.world.find_children('*','PointLight2D',true,false)
 check(not lights.is_empty() and lights.all(func(light): return not light.shadow_enabled),'low disables dynamic light shadows')
 check(main.world.overlay.particle_density==0.25 and not main.world.overlay.post_processing,'low applies actual overlay budgets')
 check(main.settings.set_preset('ultra'),'ultra preset accepted')
 main.graphics_controller.refresh()
 check(lights.all(func(light): return light.shadow_enabled and light.shadow_filter==Light2D.SHADOW_FILTER_PCF13),'ultra selects filtered dynamic shadows')
 check(not main.world.find_children('*','LightOccluder2D',true,false).is_empty(),'scenery supplies real shadow occluders')
 main.settings.set_value('particles',0.3)
 check(main.settings.values.quality=='custom' and not main.settings.set_preset('invalid'),'individual changes report custom preset; invalid presets reject')
 main.audio_director.stop_all(); main.queue_free(); await process_frame; await create_timer(.2).timeout
 quit(1 if failures else 0)
