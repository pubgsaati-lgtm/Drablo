extends SceneTree
var failures=0
func check(ok:bool,label:String):
	print(("PASS: " if ok else "FAIL: ")+label)
	if not ok:failures+=1
func _initialize():call_deferred("run")
func run():
	var P=preload("res://systems/skills/skill_presentation.gd")
	var a=P.profile("warrior","cleave",{"type":"attack"});var b=P.profile("priest","renewal",{"type":"heal"})
	check(a.glyph=="slash" and b.glyph=="cross" and a.color!=b.color,"class and effect determine actual visual grammar")
	var first=P.synthesize(a);var second=P.synthesize(b)
	check(first.data==P.synthesize(a).data and first.data!=second.data,"procedural skill PCM deterministic and distinct")
	var energy=0.0
	for i in range(0,first.data.size(),2):energy+=abs(first.data.decode_s16(i))
	check(energy>1000 and first.get_length()<1,"audible bounded one-shot PCM")
	var profiles={};var total=0
	for entry in preload("res://systems/character/class_registry.gd").entries():
		var book=preload("res://systems/skills/skill_book.gd").new(entry.id)
		for skill in book.catalog.values():
			var effect:Dictionary=skill.effects[0] if not skill.effects.is_empty() else {}
			var p=P.profile(entry.id,skill.id,effect);profiles[p.seed]=true;total+=1
	check(total>=480 and profiles.size()==total,"catalog skills receive deterministic distinct identity seeds")
	var audio=preload("res://systems/audio/audio_director.gd").new();root.add_child(audio)
	var definition=preload("res://data/skills/warrior_catalog.gd").build().cleave
	check(audio.play_skill(definition,"warrior") and audio.voices.any(func(v):return v.playing and v.bus=="SFX" and v.stream is AudioStreamWAV),"procedural skill actually triggers SFX voice")
	var path="res://.test-output/skill_audio_fixture.tres";ResourceSaver.save(second,path)
	check(preload("res://systems/skills/skill_definition.gd").valid_sound_path(path),"authored AudioStream validated")
	definition.sound_path=path;check(definition.validate() and audio.play_skill(definition,"warrior"),"authored clip plays through real skill audio route")
	check(audio.voices.any(func(v):return v.playing and v.stream.resource_path==path and v.bus=="SFX"),"authored stream assigned to SFX bus")
	check(not preload("res://systems/skills/skill_definition.gd").valid_sound_path("res://../secret.wav") and not preload("res://systems/skills/skill_definition.gd").valid_sound_path("res://assets/icons/sword.svg"),"invalid audio path and wrong resource rejected")
	var state=preload("res://systems/character/game_state.gd").new();state.new_character("Skill Audio")
	state.skills.ranks.cleave=1;state.skills.catalog.cleave.sound_path=path
	var world=preload("res://scenes/world/world.tscn").instantiate();world.state=state;world.audio=audio;root.add_child(world)
	audio.stop_all()
	check(world.player.skill_runtime.cast("cleave"),"real runtime cast succeeds")
	check(audio.voices.any(func(v):return v.playing and v.stream.resource_path==path),"successful runtime cast dispatches authored sound")
	check(world.player.skill_runtime.visuals.any(func(v):return v.get("glyph","")=="slash"),"real attack receives semantic slash visual")
	var cursor=audio._voice_cursor
	check(not world.player.skill_runtime.cast("cleave") and audio._voice_cursor==cursor,"failed cooldown cast does not play audio")
	var editor=preload("res://addons/drablo_toolkit/skill_editor.gd").new();root.add_child(editor)
	check(editor.fields.has("sound_path"),"skill editor exposes audio authoring field")
	audio.stop_all();await create_timer(.2).timeout
	editor.queue_free();world.queue_free();audio.queue_free();await process_frame;await create_timer(.2).timeout;DirAccess.remove_absolute(path)
	quit(1 if failures else 0)
