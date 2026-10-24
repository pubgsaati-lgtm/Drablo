extends SceneTree
var failures := 0
func check(ok: bool, label: String) -> void:
	if ok: print("PASS: ", label)
	else:
		push_error("FAIL: " + label)
		failures += 1
func _initialize() -> void: call_deferred("run")
func run() -> void:
	if not ResourceLoader.exists("res://systems/audio/audio_director.gd"):
		check(false, "audio director exists"); quit(1); return
	var director = load("res://systems/audio/audio_director.gd").new()
	root.add_child(director)
	await process_frame
	var wave: AudioStreamWAV = director.synthesize("hit")
	check(wave.format == AudioStreamWAV.FORMAT_16_BITS and not wave.stereo and wave.mix_rate == 22050, "generated WAV uses mono PCM16 at 22050 Hz")
	check(wave.data.size() > 1000 and wave.data.size() % 2 == 0 and wave.get_length() > 0, "generated WAV contains whole samples")
	check(wave.data.decode_s16(0) == 0 and absi(wave.data.decode_s16(wave.data.size() - 2)) < 10, "cue envelope starts and ends at silence")
	var positive := false; var negative := false
	for i in range(0, wave.data.size(), 2):
		positive = positive or wave.data.decode_s16(i) > 0
		negative = negative or wave.data.decode_s16(i) < 0
	check(positive and negative, "signed little endian samples include both polarities")
	director.start_ambience()
	check(director.rain_player.stream.loop_end * 2 == director.rain_player.stream.data.size() and director.rain_player.stream.loop_begin == 0, "rain loop boundaries match sample count")
	check(director.music_player.bus == "Music" and director.rain_player.bus == "Ambience", "ambience and drone use separate buses")
	for i in range(50): director.play_cue("slash")
	check(director.voices.size() == director.MAX_VOICES and director.get_child_count() == director.MAX_VOICES + 2, "rapid cues use bounded voice pool")
	director.set_weather("storm", false)
	var outside: float = director.rain_player.volume_db
	director.set_weather("storm", true)
	check(director.rain_player.volume_db < outside and director.wetness == 1.0, "indoor rain is quieter with wetness retained")
	director.set_weather("clear", false)
	check(director.rain_player.volume_db <= -60 and director.wetness == 0, "clear weather silences rain")
	check(not director.play_cue("invalid"), "unknown cue safely rejected")
	for voice in director.voices: voice.stop()
	director.rain_player.stop(); director.music_player.stop()
	await create_timer(0.15).timeout
	director.queue_free()
	await process_frame
	await create_timer(0.15).timeout
	quit(1 if failures else 0)
