extends SceneTree
class Fighter extends CharacterBody2D:
 var facing := Vector2.RIGHT
 var dead := false
 var hp := 100.0
 var shield := 0.0
 var shield_time := 0.0
 var statuses := {}
 var is_player := true
class Arena extends Node2D:
 var enemies: Array=[]
 var player
var failures := 0
func check(ok: bool,label: String):
 print(('PASS: ' if ok else 'FAIL: ')+label)
 if not ok: failures+=1
func _initialize(): call_deferred('run')
func run():
 var texture:=GradientTexture2D.new(); texture.width=64; texture.height=16; texture.gradient=Gradient.new()
 var path='res://.test-output/cast-asset-fixture.tres'
 ResourceSaver.save(texture,path)
 var state=preload('res://systems/character/game_state.gd').new(); state.new_character('Asset test')
 var definition=preload('res://systems/skills/skill_definition.gd').new()
 definition.id='asset_probe'; definition.title='Asset'; definition.tree='test'; definition.mana_cost=5
 definition.animation_path=path; definition.projectile_path=path; definition.icon_path=path; definition.animation_frames=4; definition.animation_fps=8
 definition.effects.assign([{'type':'projectile','power':1.0,'speed':100.0,'range':200.0}])
 state.skills.catalog[definition.id]=definition; state.skills.ranks[definition.id]=1
 var arena=Arena.new(); root.add_child(arena)
 var actor=Fighter.new(); arena.add_child(actor); arena.player=actor
 var runtime=preload('res://systems/skills/skill_runtime.gd').new(); actor.add_child(runtime); runtime.configure(actor,arena,state); runtime.set_physics_process(false)
 check(runtime.cast(definition.id),'actual skill cast succeeds')
 check(runtime.cast_texture is Texture2D and runtime.cast_frames==4 and runtime.cast_fps==8 and runtime.cast_elapsed==0,'cast loads authored animation metadata')
 var projectile
 for child in arena.get_children():
  if child.get_script()==preload('res://systems/combat/projectile.gd'): projectile=child
 check(projectile!=null and projectile.artwork is Texture2D and projectile.options.texture==path,'cast projectile receives authored texture')
 check(runtime.projectile_asset=='','temporary projectile assignment cleared after dispatch')
 runtime._physics_process(0.25)
 check(runtime.cast_texture!=null and runtime.cast_elapsed==0.25,'cast animation survives middle frame')
 runtime._physics_process(0.26)
 check(runtime.cast_texture==null,'cast animation releases after final frame')
 state.skills.cooldowns.clear(); definition.requires_stealth=true
 var mana=state.mana
 check(not runtime.cast(definition.id) and state.mana==mana,'custom asset skill still respects stealth gate without payment')
 definition.requires_stealth=false; definition.required_form='bear'
 check(not runtime.cast(definition.id),'custom asset skill respects form gate')
 definition.required_form=''; definition.resource_cost={'rage':50}; state.skills.resources.rage=0
 check(not runtime.cast(definition.id),'custom asset skill respects resource gate')
 definition.resource_cost={}; state.skills.cooldowns.clear()
 definition.effects.assign([{'type':'zone','radius':100.0,'duration':2.0,'interval':0.5,'pulse':[{'type':'projectile','power':1.0,'speed':100.0,'range':200.0}]}])
 check(runtime.cast(definition.id),'delayed zone cast succeeds')
 runtime._physics_process(0.1)
 var delayed: Node
 for child in arena.get_children():
  if child.get_script()==preload('res://systems/combat/projectile.gd') and child!=projectile: delayed=child
 check(delayed!=null and delayed.artwork is Texture2D,'delayed pulse inherits authored projectile texture')
 check(not preload('res://systems/skills/skill_definition.gd').valid_effect({'type':'projectile','power':1,'speed':1,'range':1,'texture':'res://systems/skills/skill_definition.gd'}),'effect texture rejects nontexture resources')
 arena.free(); DirAccess.remove_absolute(path)
 quit(1 if failures else 0)
