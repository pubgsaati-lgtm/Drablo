extends SceneTree
var failures = 0
func check(value: bool, label: String):
	if value: print("PASS: " + label)
	else: failures += 1; push_error(label)
func _initialize(): call_deferred("run")
func energy(data: PackedByteArray) -> float:
	var total = 0.0
	for i in range(0,data.size(),64): total += absf(data.decode_s16(i))
	return total / maxf(1,data.size()/64)
func run():
	var director = load("res://systems/audio/audio_director.gd").new()
	root.add_child(director)
	check(director.has_method("set_region"),"region score API exists")
	if not director.has_method("set_region"): quit(1); return
	var hashes = []
	for region in ["village","forest","crypt","boss"]:
		var wave = director.score(region)
		check(wave != null and wave.get_length() >= 16 and wave.loop_end*2 == wave.data.size(),region + " has complete looping phrase")
		check(energy(wave.data)>200,region+" score has audible PCM energy")
		hashes.append(hash(wave.data))
	check(hashes[0]!=hashes[1] and hashes[1]!=hashes[2] and hashes[2]!=hashes[3],"four original arrangements differ")
	director.set_region("forest"); director.set_boss_combat(true)
	check(director.current_theme == "boss","boss encounter selects boss score")
	director.set_boss_combat(false)
	check(director.current_theme == "forest","boss ending restores region score")
	for surface in ["stone","wood","mud","grass","snow"]:
		check(director.footstep(surface) and energy(director.synthesize("step_"+surface).data)>100,surface+" step contains energy")
	director.schedule_thunder(686)
	check(absf(director.pending_thunder[0].remaining-2)<.001,"thunder delay follows distance")
	director.advance_thunder(1)
	check(director.pending_thunder.size()==1,"distant thunder remains queued before arrival")
	director.advance_thunder(1.01)
	check(director.pending_thunder.is_empty(),"thunder resolves after propagation delay")
	for i in range(60): director.schedule_thunder(1000)
	check(director.pending_thunder.size()<=8,"thunder queue is bounded")
	for weather in ["rain","wind","storm","snow","blizzard","fog"]:
		director.set_weather(weather)
		check(director.rain_player.stream != null and director.rain_player.stream.loop_mode==AudioStreamWAV.LOOP_FORWARD,weather+" ambience loops")
	check(director.get_child_count()==10,"all layers retain eight SFX plus two loop voices")
	var editor=load("res://addons/drablo_toolkit/enemy_editor_data.gd")
	var data=editor.defaults(); data.corpse_kind="mage"; data.behavior="caster"; data.attack_element="fire"
	check(editor.validate(data).is_empty(),"enemy editor accepts runtime mage caster fields")
	data.behavior="unknown"
	check(not editor.validate(data).is_empty(),"enemy editor rejects unknown behavior")
	for voice in director.voices: voice.stop()
	director.rain_player.stop(); director.music_player.stop()
	await create_timer(.15).timeout
	director.queue_free(); await process_frame
	await create_timer(.15).timeout
	quit(1 if failures else 0)
