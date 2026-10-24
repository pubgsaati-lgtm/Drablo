extends SceneTree
var failures:=0
func check(ok:bool,label:String):
 print(('PASS: ' if ok else 'FAIL: ')+label)
 if not ok: failures+=1
func _initialize(): call_deferred('run')
func run():
 var data=preload('res://addons/drablo_toolkit/enemy_editor_data.gd').defaults()
 check(data.has('sprite_sheet') and data.has('clips'),'enemy animation authoring fields exist')
 var texture:=GradientTexture2D.new(); texture.width=128; texture.height=256; texture.gradient=Gradient.new()
 var path='res://.test-output/enemy-sheet-fixture.tres'; ResourceSaver.save(texture,path)
 data.sprite_sheet=path; data.frame_count=4; data.animation_fps=8; data.clips={'idle':{'start':0,'count':2,'loop':true},'attack':{'start':2,'count':2,'loop':false}}
 var helper=preload('res://addons/drablo_toolkit/enemy_editor_data.gd')
 check(helper.validate(data).is_empty(),'eight direction sheet metadata valid')
 var result=helper.save(data,true,'user://enemy-animation')
 check(result.ok,'sprite enemy resource persists')
 var definition=ResourceLoader.load(result.path,'',ResourceLoader.CACHE_MODE_IGNORE)
 var animator=preload('res://systems/animation/enemy_sprite.gd').new()
 check(animator.configure(definition),'runtime loads actual sheet')
 animator.tick(0.125,'idle',Vector2.UP)
 check(animator.frame()==1 and animator.direction==6 and animator.region()==Rect2(32,192,32,32),'runtime selects north row and timed frame')
 animator.playing=false; animator.tick(1,'idle',Vector2.UP)
 check(animator.frame()==1,'pause freezes animation')
 animator.playing=true; animator.speed=2; animator.tick(0.0625,'idle',Vector2.RIGHT)
 check(animator.frame()==0,'speed and loop applied')
 animator.tick(2,'attack',Vector2.DOWN)
 check(animator.frame()==3 and animator.direction==2,'nonloop attack holds last frame')
 definition.clips.attack.count=8
 check(not definition.validate(),'clip out of sheet rejected')
 definition.clips.attack.count=2; definition.directions=4
 check(not definition.validate(),'non eight direction layout rejected')
 definition.directions=8; definition.sprite_sheet='res://systems/ai/enemy_definition.gd'
 check(not definition.validate(),'nontexture sheet rejected')
 var editor=preload('res://addons/drablo_toolkit/enemy_editor.gd').new(); root.add_child(editor); editor._fill(data); editor._play_preview()
 check(editor.animation_preview.animator.texture is Texture2D,'editor real preview configured headlessly')
 editor.free(); DirAccess.remove_absolute(path)
 quit(1 if failures else 0)
