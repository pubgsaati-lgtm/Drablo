extends Node
## Original runtime synthesis. Low drone is intentionally procedural, not an orchestra.
const SAMPLE_RATE: int = 22050
const MAX_VOICES: int = 8
const CUES = {"slash": [0.18, 720.0], "hit": [0.16, 110.0], "death": [0.65, 90.0], "loot": [0.25, 660.0], "rare": [0.75, 440.0], "menu": [0.10, 520.0], "fire": [0.8, 180.0], "rain": [2.0, 0.0], "drone": [4.0, 55.0]}
var voices: Array[AudioStreamPlayer] = []
var rain_player: AudioStreamPlayer
var music_player: AudioStreamPlayer
var wetness: float = 0.0
var settings: RefCounted
var _cache: Dictionary = {}
var _voice_cursor: int = 0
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
	if music_player.stream == null: music_player.stream = synthesize("drone", true)
	if not rain_player.playing: rain_player.play()
	if not music_player.playing: music_player.play()
func set_weather(state: String, indoors: bool = false) -> void:
	wetness = 1.0 if state == "storm" else (0.65 if state == "rain" else 0.0)
	if rain_player != null:
		rain_player.volume_db = -60 if wetness <= 0 else (-27.0 if indoors else -18.0) + linear_to_db(wetness)
func cue(name: String) -> bool:
	return play_cue(name)
func play_cue(name: String) -> bool:
	if not CUES.has(name) or voices.is_empty(): return false
	var voice: AudioStreamPlayer = voices[_voice_cursor]
	for candidate in voices:
		if not candidate.playing:
			voice = candidate
			break
	_voice_cursor = (_voice_cursor + 1) % MAX_VOICES
	voice.stop()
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
