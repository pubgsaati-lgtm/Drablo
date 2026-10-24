extends SceneTree
const Respawn=preload('res://systems/world/respawn_system.gd')
var failures:=0
func check(ok:bool,label:String):
 print(('PASS: ' if ok else 'FAIL: ')+label)
 if not ok: failures+=1
func _initialize():
 var state=preload('res://systems/character/game_state.gd').new(); state.new_character('Respawn')
 var definition=preload('res://systems/ai/enemy_definition.gd').new(); definition.respawn_seconds=1
 var spawns=[{'id':'guard_probe','definition':'res://data/enemies/grave_guard.tres','position':[40,50]}]
 check(Respawn.spawn_id(state,'kulkapi','guard_probe')=='guard_probe','initial ID preserves old saves')
 check(Respawn.on_death(state,'kulkapi','guard_probe',definition),'normal death schedules respawn')
 check(not Respawn.on_death(state,'kulkapi','guard_probe',definition),'duplicate death cannot reset countdown')
 check(Respawn.advance(state,'kulkapi',spawns,0.5).is_empty(),'no early respawn')
 var saved=JSON.parse_string(JSON.stringify(state.quest_flags.respawns))
 check(Respawn.validate(saved),'JSON timer snapshot valid')
 state.quest_flags.respawns=saved
 var events=Respawn.advance(state,'kulkapi',spawns,0.5)
 check(events.size()==1 and events[0].spawn_id!='guard_probe' and events[0].position==Vector2(40,50),'elapsed timer emits fresh generation at authored spawn')
 var seen={}
 for i in range(1100):
  var id=Respawn.spawn_id(state,'kulkapi','guard_probe'); seen[id]=true
  state.defeated.append(id); state.party.used_corpses.append(id)
  state.quest_flags.corpses={id:[0,0]}
  Respawn.on_death(state,'kulkapi','guard_probe',definition)
  Respawn.advance(state,'kulkapi',spawns,1)
 check(seen.size()==1100 and state.defeated.size()==0 and state.party.used_corpses.size()==0,'1100 generations never reuse identities or grow death arrays')
 var id=Respawn.spawn_id(state,'kulkapi','guard_probe'); state.party.recruit('skeleton',id); state.defeated.append(id)
 Respawn.on_death(state,'kulkapi','guard_probe',definition); Respawn.advance(state,'kulkapi',spawns,1)
 check(state.defeated.has(id) and state.party.used_corpses.has(id),'active summon source remains protected')
 definition.boss=true
 check(not Respawn.on_death(state,'kulkapi','boss_probe',definition),'boss permanently dead')
 definition.boss=false; definition.respawn_seconds=0
 check(not Respawn.on_death(state,'kulkapi','disabled',definition),'zero disables respawn')
 definition.patrol={'day':[[100,0],[0,100]],'night':[[-100,0]]}; definition.patrol_interval=8
 check(Respawn.patrol_target(definition,Vector2.ZERO,12,9)==Vector2(0,100) and Respawn.patrol_target(definition,Vector2.ZERO,22,9)==Vector2(-100,0),'day night patrol routes differ')
 definition.patrol={'day':[[2000,0]]}
 check(not definition.validate(),'unbounded patrol rejected')
 quit(1 if failures else 0)
