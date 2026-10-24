extends SceneTree
var failures := 0
func check(ok: bool, label: String):
 print(('PASS: ' if ok else 'FAIL: ')+label)
 if not ok: failures+=1
func _initialize(): call_deferred('run')
func run():
 var data=preload('res://addons/drablo_toolkit/skill_editor_data.gd').defaults()
 check(data.has('icon_path') and data.has('animation_path') and data.has('projectile_path'),'skill asset fields present')
 var texture:=GradientTexture2D.new(); texture.width=64; texture.height=16; texture.gradient=Gradient.new()
 var path='res://.test-output/skill-preview-fixture.tres'; ResourceSaver.save(texture,path)
 data.icon_path=path; data.animation_path=path; data.projectile_path=path; data.animation_frames=4; data.animation_fps=8
 data.health_cost=7; data.resource_cost={'rage':9}; data.required_form='bear'; data.requires_stealth=true
 var definition=preload('res://systems/skills/skill_definition.gd').new()
 for key in data:
  if key=='effects': definition.effects.assign(data.effects)
  else: definition.set(key,data[key])
 check(definition.validate(),'valid Texture2D asset assignment')
 var preview=preload('res://addons/drablo_toolkit/skill_preview.gd').new(); root.add_child(preview)
 check(preview.configure(definition) and preview.icon is Texture2D and preview.icon.get_width()==64,'preview loads actual assigned texture')
 preview.playing=true; preview.advance(0.25)
 check(preview.frame==2 and preview.projectile_progress>0,'play advances frames and projectile')
 preview.playing=false; preview.advance(1)
 check(preview.frame==2 and preview.elapsed==0.25,'pause freezes timeline')
 preview.playing=true; preview.playback_speed=2; preview.advance(0.125)
 check(preview.frame==0 and preview.elapsed==0.5,'speed scales frame clock')
 definition.animation_frames=3
 check(not definition.validate(),'invalid sprite sheet division rejected')
 definition.animation_frames=4; definition.icon_path='res://systems/skills/skill_definition.gd'
 check(not definition.validate(),'nontexture asset rejected')
 var helper=preload('res://addons/drablo_toolkit/skill_editor_data.gd')
 var saved=helper.save('warrior',data,true,'user://skill-preview')
 check(saved.ok,'asset skill saves through DAG validation')
 var restored=ResourceLoader.load(saved.path,'',ResourceLoader.CACHE_MODE_IGNORE)
 check(restored.icon_path==path and restored.animation_frames==4 and restored.health_cost==7 and restored.requires_stealth and restored.required_form=='bear' and restored.resource_cost.rage==9,'asset and gate fields survive roundtrip')
 var editor=preload('res://addons/drablo_toolkit/skill_editor.gd').new(); root.add_child(editor)
 check(editor.timeline!=null and editor.fields.has('projectile_path'),'editor instantiates asset controls and preview')
 editor.free(); preview.free()
 DirAccess.remove_absolute(path)
 quit(1 if failures else 0)
