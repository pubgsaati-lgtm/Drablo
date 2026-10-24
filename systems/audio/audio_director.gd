extends Node
## Original procedural score and effects; no sampled recordings.
const Score = preload("res://systems/audio/score_synth.gd")
const SAMPLE_RATE: int = 22050
const MAX_VOICES: int = 8
const CUES = {"step_stone":[0.12,160.0],"step_wood":[0.14,220.0],"step_mud":[0.19,75.0],"step_grass":[0.16,110.0],"step_snow":[0.2,100.0],"thunder":[3.0,35.0],"wind":[3.0,0.0],"blizzard":[3.0,0.0],"snow":[3.0,0.0],"fog":[3.0,0.0],"storm":[3.0,0.0],"slash": [0.18, 720.0], "hit": [0.16, 110.0], "death": [0.65, 90.0], "loot": [0.25, 660.0], "rare": [0.75, 440.0], "menu": [0.10, 520.0], "fire": [0.8, 180.0], "rain": [2.0, 0.0], "drone": [4.0, 55.0]}
var voices: Array[AudioStreamPlayer] = []
var rain_player: AudioStreamPlayer
var music_player: AudioStreamPlayer
var wetness: float = 0.0
var settings: RefCounted
var _cache: Dictionary = {}
var _voice_cursor: int = 0
var skill_streams: Dictionary = {}
var region_theme: String = "village"
var current_theme: String = ""
var boss_combat: bool = false
var pending_thunder: Array[Dictionary] = []
var weather_key: String = ""
func _exit_tree() -> void:
	stop_all()
func stop_all() -> void:
	for player in voices + [rain_player, music_player]:
		if is_instance_valid(player):
			player.stop()
			player.stream = null
	_cache.clear()
	skill_streams.clear()
	pending_thunder.clear()
func configure(service: RefCounted = null) -> void:
	settings = service
	if settings != null: settings.apply()
func _ready() -> void:
	for bus in ["Music", "SFX", "Ambience"]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	for i in range(MAX_VOICES):
		var voice := AudioStreamPlayer.new()
		voice.bus = "SFX"
		voice.volume_db = -15
		add_child(voice)
		voices.append(voice)
	rain_player = AudioStreamPlayer.new()
	rain_player.bus = "Ambience"
	rain_player.volume_db = -60
	add_child(rain_player)
	music_player = AudioStreamPlayer.new()
	music_player.bus = "Music"
	music_player.volume_db = -27
	add_child(music_player)
func start_ambience() -> void:
	if rain_player == null: return
	if rain_player.stream == null: rain_player.stream = synthesize("rain", true)
	if music_player.stream == null: set_region(region_theme)
	if not rain_player.playing: rain_player.play()
	if not music_player.playing: music_player.play()
func set_weather(state: String, indoors: bool = false) -> void:
	state={"light_rain":"rain","heavy_rain":"storm","electrical_storm":"storm","dense_fog":"fog","light_snow":"snow","snowstorm":"blizzard","coldwave":"wind","hail":"storm","ice":"wind","mud":"rain"}.get(state,state)
	wetness = 1.0 if state == "storm" else (0.65 if state == "rain" else 0.0)
	if rain_player == null: return
	var sound = state if state in ["rain","storm","wind","snow","blizzard","fog"] else "rain"
	if weather_key != sound:
		weather_key = sound
		rain_player.stream = synthesize(sound,true)
		rain_player.play()
	var volume = {"rain":-20.0,"storm":-16.0,"wind":-24.0,"snow":-32.0,"blizzard":-18.0,"fog":-35.0}.get(state,-60.0)
	rain_player.volume_db = volume - (9.0 if indoors and volume > -60 else 0.0)
func score(theme: String) -> AudioStreamWAV:
	var key = "score_" + theme
	if not _cache.has(key): _cache[key] = Score.render(theme)
	return _cache[key]
func set_region(region: String) -> void:
	region_theme = {"swamp":"forest","ruins":"crypt"}.get(region,region)
	if not Score.THEMES.has(region_theme): region_theme = "village"
	_select_music()
func set_boss_combat(active: bool) -> void:
	if boss_combat == active: return
	boss_combat = active
	_select_music()
func _select_music() -> void:
	var selected = "boss" if boss_combat else region_theme
	if current_theme == selected or music_player == null: return
	current_theme = selected
	music_player.stream = score(selected)
	music_player.play()
func footstep(surface: String) -> bool:
	return play_cue("step_" + (surface if surface in ["stone","wood","mud","grass","snow"] else "stone"))
func schedule_thunder(distance: float) -> void:
	if not is_finite(distance) or distance < 0: return
	if pending_thunder.size() >= MAX_VOICES: pending_thunder.pop_front()
	pending_thunder.append({"remaining":clampf(distance/343.0,0,12),"volume":clampf(-8.0-distance/180.0,-32,-8)})
func _process(delta: float) -> void: advance_thunder(delta)
func advance_thunder(delta: float) -> void:
	for i in range(pending_thunder.size()-1,-1,-1):
		pending_thunder[i].remaining -= maxf(0,delta)
		if pending_thunder[i].remaining <= 0:
			play_cue("thunder",pending_thunder[i].volume)
			pending_thunder.remove_at(i)
func cue(name: String) -> bool:
	return play_cue(name)
func play_cue(name: String, volume: float = -15.0) -> bool:
	if not CUES.has(name) or voices.is_empty(): return false
	var voice: AudioStreamPlayer = voices[_voice_cursor]
	for candidate in voices:
		if not candidate.playing:
			voice = candidate
			break
	_voice_cursor = (_voice_cursor + 1) % MAX_VOICES
	voice.stop()
	voice.volume_db = volume
	voice.stream = synthesize(name)
	voice.play()
	return true
func synthesize(name: String, loop: bool = false) -> AudioStreamWAV:
	if not CUES.has(name): return null
	var cache_key := name + ("_loop" if loop else "")
	if _cache.has(cache_key): return _cache[cache_key]
	var duration: float = CUES[name][0]
	var frequency: float = CUES[name][1]
	var count := int(duration * SAMPLE_RATE)
	var data := PackedByteArray()
	data.resize(count * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9831 + name.hash()
	var low_noise := 0.0
	for i in range(count):
		var t := float(i) / SAMPLE_RATE
		var phase := float(i) / maxi(count - 1, 1)
		var noise := rng.randf_range(-1, 1)
		low_noise = lerpf(low_noise, noise, 0.12)
		var sample := 0.0
		match name:
			"step_stone": sample = sin(TAU*frequency*t)*.35 + noise*.28
			"step_wood": sample = (sin(TAU*frequency*t)+sin(TAU*frequency*1.7*t)*.4)*.4
			"step_mud": sample = low_noise*.8 + sin(TAU*frequency*t)*.2
			"step_grass": sample = noise*.3 + low_noise*.4
			"step_snow": sample = noise*.45*(.7+.3*sin(TAU*40*t))
			"thunder": sample = low_noise*.9 + sin(TAU*(frequency*t-3*t*t))*.15
			"wind", "snow", "fog": sample = low_noise*(.35+.2*sin(TAU*t/3)) + sin(TAU*130*t)*.015
			"blizzard": sample = noise*.16+low_noise*.6*(.7+.3*sin(TAU*t/3))
			"storm": sample = noise*.28+low_noise*.5
			"slash": sample = noise * 0.55 + sin(TAU * frequency * t * (1 - phase * 0.5)) * 0.15
			"hit": sample = sin(TAU * frequency * t) * 0.55 + noise * 0.25
			"death": sample = sin(TAU * frequency * t * (1 - phase * 0.4)) * 0.45 + low_noise * 0.35
			"loot", "menu": sample = sin(TAU * frequency * t) * 0.35 + sin(TAU * frequency * 2 * t) * 0.1
			"rare": sample = (sin(TAU * 440 * t) + sin(TAU * 550 * t) + sin(TAU * 660 * t)) * 0.18
			"fire": sample = low_noise * 0.5 + (noise * 0.3 if absf(noise) > 0.98 else 0.0)
			"rain": sample = noise * 0.23 + low_noise * 0.35
			"drone": sample = (sin(TAU * 55 * t) + sin(TAU * 82.5 * t) * 0.35) * (0.2 + 0.06 * sin(TAU * 0.25 * t))
		var envelope: float
		if loop:
			# Quiet seam guards avoid clicks on periodic wrap, including noise.
			envelope = minf(1, minf(phase, 1 - phase) * 100)
		else:
			envelope = minf(1, phase * 30) * pow(1 - phase, 1.6)
		var pcm := int(clampf(sample * envelope, -1, 1) * 32767)
		# PackedByteArray encode_s16 explicitly stores signed little-endian PCM.
		data.encode_s16(i * 2, pcm)
	var wave := AudioStreamWAV.new()
	wave.format = AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate = SAMPLE_RATE
	wave.stereo = false
	wave.data = data
	if loop:
		wave.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wave.loop_begin = 0
		wave.loop_end = count
	_cache[cache_key] = wave
	return wave

func play_skill(definition: Resource, class_id: String) -> bool:
	if voices.is_empty():return false
	var stream: AudioStream
	if not definition.sound_path.is_empty():
		if not preload("res://systems/skills/skill_definition.gd").valid_sound_path(definition.sound_path):return false
		stream=load(definition.sound_path)
	else:
		var key=class_id+":"+definition.id
		if not skill_streams.has(key):
			if skill_streams.size()>=64:skill_streams.erase(skill_streams.keys()[0])
			var effect: Dictionary=definition.effects[0] if not definition.effects.is_empty() else {}
			var profile=preload("res://systems/skills/skill_presentation.gd").profile(class_id,definition.id,effect)
			skill_streams[key]=preload("res://systems/skills/skill_presentation.gd").synthesize(profile)
		stream=skill_streams[key]
	var voice: AudioStreamPlayer=voices[_voice_cursor]
	for candidate in voices:
		if not candidate.playing:voice=candidate;break
	_voice_cursor=(_voice_cursor+1)%MAX_VOICES
	voice.stop();voice.stream=stream;voice.bus="SFX";voice.volume_db=-15;voice.play()
	return true
