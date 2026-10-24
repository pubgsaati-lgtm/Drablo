extends SceneTree
var failures:=0
func check(ok:bool,label:String):
 print(('PASS: ' if ok else 'FAIL: ')+label)
 if not ok: failures+=1
func _initialize(): call_deferred('run')
func run():
 var state=preload('res://systems/character/game_state.gd').new(); state.new_character('World respawn','necromancer')
 var world=preload('res://scenes/world/world.gd').new(); world.state=state; root.add_child(world); world.set_process(false)
 for enemy in world.enemies: enemy.set_physics_process(false)
 world.player.set_physics_process(false); world.player.skill_runtime.set_physics_process(false)
 var enemy=world.enemies.filter(func(value): return not value.is_boss)[0]
 var base=enemy.base_id; enemy.definition=enemy.definition.duplicate(); enemy.definition.respawn_seconds=1
 enemy.take_damage(100000,Vector2.ZERO)
 check(state.quest_flags.has('respawns'),'world death schedules persistent respawn')
 world.process_respawns(1)
 var replacement=world.enemies.filter(func(value): return value.base_id==base and not value.dead)
 check(replacement.size()==1 and replacement[0].spawn_id!=base,'world creates new generation and removes corpse node')
 world.sync_loot()
 var saved=state.to_dict(); var restored=preload('res://systems/character/game_state.gd').new()
 check(restored.restore(saved),'world respawn snapshot validates and restores')
 var second=preload('res://scenes/world/world.gd').new(); second.state=restored; root.add_child(second); second.set_process(false)
 check(second.enemies.filter(func(value): return value.base_id==base and not value.dead).size()==1,'loaded region does not duplicate generated enemy')
 var texture:=GradientTexture2D.new(); texture.width=64; texture.height=128; texture.gradient=Gradient.new()
 var path='res://.test-output/world-enemy-sheet.tres'; ResourceSaver.save(texture,path)
 var definition=preload('res://systems/ai/enemy_definition.gd').new(); definition.sprite_sheet=path; definition.frame_count=4; definition.clips={'idle':{'start':0,'count':4,'loop':true}}
 var visual=second.spawn_region_enemy('visual_probe',definition,Vector2(1300,900))
 check(visual.sprite_animator.texture is Texture2D,'actual actor ready binds authored sprite sheet')
 visual.sprite_animator.tick(0.25,'idle',Vector2.UP)
 check(visual.sprite_animator.direction==6 and visual.sprite_animator.frame()==2,'actual actor animator advances directional clip')
 definition.patrol={'day':[[100,0]],'night':[[-100,0]]}; restored.weather.hour=12
 second.player.position=visual.position+Vector2(-600,0)
 visual._physics_process(0.1)
 check(visual.velocity.length()>0,'unalerted actor follows authored daytime patrol')
 var corpse=world.enemies.filter(func(value): return not value.dead and not value.is_boss)[0]
 corpse.take_damage(100000,Vector2.ZERO); world.player.position=corpse.position; state.mana=100
 check(world.raise_dead() and state.party.members.back().remaining==180.0,'world raise creates timed summon')
 state.quest_flags.respawns={'bad':{}}
 check(not state.valid(state.to_dict()),'malformed respawn save rejected')
 world.free(); second.free(); DirAccess.remove_absolute(path)
 await process_frame
 quit(1 if failures else 0)

