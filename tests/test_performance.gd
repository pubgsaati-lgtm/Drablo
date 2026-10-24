extends SceneTree
var failures:=0
func check(ok:bool,label:String):
 print(('PASS: ' if ok else 'FAIL: ')+label)
 if not ok: failures+=1
func _initialize(): call_deferred('run')
func run():
 var pool=preload('res://systems/world/floating_pool.gd').new()
 for i in range(1000): pool.add(i,Vector2.ZERO)
 check(pool.active.size()==128 and pool.created==128 and pool.reused==872,'damage label pool is bounded and reuses records')
 pool.tick(1)
 check(pool.active.is_empty() and pool.spare.size()==128,'expired labels return to pool')
 pool.add(1,Vector2.ZERO)
 check(pool.created==128,'new damage reuses expired record')
 var state=preload('res://systems/character/game_state.gd').new(); state.new_character('Performance')
 var world=preload('res://scenes/world/world.gd').new(); world.state=state; root.add_child(world); world.set_process(false)
 world.player.set_physics_process(false); world.player.skill_runtime.set_physics_process(false)
 for target in world.enemies: target.set_physics_process(false)
 var enemy=world.enemies.filter(func(value):return not value.is_boss)[0]
 world.player.position=Vector2(-1600,-1000); enemy.position=Vector2(1600,1000); enemy.cooldown=2
 enemy._physics_process(0.5)
 check(enemy.ai_sleeping and enemy.cooldown==1.5 and enemy.velocity==Vector2.ZERO,'far idle AI sleeps while cooldown advances')
 check(not enemy.visible,'distant idle actor is culled')
 enemy.statuses={'poison':{'remaining':2,'power':1}}; var hp=enemy.hp; enemy._physics_process(0.5)
 check(not enemy.ai_sleeping and enemy.hp<hp,'far damage status still executes and wakes AI')
 enemy.statuses.clear(); enemy.alert_time=0; enemy.position=world.player.position+Vector2(150,0); enemy._physics_process(0.1)
 check(not enemy.ai_sleeping and enemy.visible,'near enemy wakes and becomes visible')
 check(world.player.get_node_or_null('Camera2D')!=null,'named gameplay camera available to graphics settings')
 var key:=InputEventKey.new(); key.pressed=true; key.keycode=KEY_F4; world.performance_hud._input(key)
 var counters=world.performance_hud.snapshot()
 check(world.performance_hud.enabled and counters.enemies==world.enemies.size() and counters.nodes>0,'F4 profiler exposes actual runtime counts')
 world.performance_hud._input(key)
 check(not world.performance_hud.enabled,'F4 toggles profiler off')
 world.player.position=Vector2.ZERO; world.current_exposure={'movement_multiplier':0.5}
 Input.action_press('move_right'); world.player._physics_process(0.1); Input.action_release('move_right')
 check(is_equal_approx(world.player.velocity.length(),state.stats().movement_speed*state.survival.effects().speed_multiplier*0.5),'weather surface slows actual player velocity')
 state.weather.set_weather('hail',30); state.hp=state.max_hp(); var old_hp=state.hp
 world._process(0.5)
 check(state.hp<old_hp and world.current_exposure.hail_damage>0,'world applies actual timed hail damage')
 check(state.weather.forced_seconds>29,'weather duration override remains active')
 enemy.dead=true; enemy.visible=false; enemy.position=world.player.position+Vector2(30,0); enemy._physics_process(0.1)
 check(enemy.visible,'previously culled corpse becomes visible on approach')
 world.free(); await process_frame
 quit(1 if failures else 0)
