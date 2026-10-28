extends Node3D
## DRABLO dynamic weather prototype: 0 clear, 1 rain, 2 snow, 3 blizzard, 4 storm.
## No external assets or addons required. All particle materials and sounds are built at runtime.
signal weather_changed

enum Weather { CLEAR, RAIN, SNOW, BLIZZARD, STORM }
const SAMPLE_RATE: int = 16000

var current_weather: int = Weather.CLEAR
var tracked_player: CharacterBody3D
var scene_environment: WorldEnvironment
var scene_sun: DirectionalLight3D
var rain_particles: GPUParticles3D
var snow_particles: GPUParticles3D
var lightning: DirectionalLight3D
var rain_sound: AudioStreamPlayer
var wind_sound: AudioStreamPlayer
var thunder_sound: AudioStreamPlayer
var indoor: bool = false
var indoor_check: float = 0.0
var lightning_wait: float = 5.0
var flash_remaining: float = 0.0
var thunder_wait: float = -1.0
var clock: float = 0.0
var wind_update: float = 0.0
var rng := RandomNumberGenerator.new()

func _ready() -> void:
    rng.randomize()
    rain_particles = _make_particles(false)
    rain_particles.name = "RainStreaks"
    add_child(rain_particles)
    snow_particles = _make_particles(true)
    snow_particles.name = "SnowFlakes"
    add_child(snow_particles)
    lightning = DirectionalLight3D.new()
    lightning.name = "LightningFlash"
    lightning.rotation = Vector3(-1.06, 0.24, 0.0)
    lightning.light_color = Color(0.76, 0.86, 1.0)
    lightning.light_energy = 0.0
    lightning.shadow_enabled = false
    add_child(lightning)
    rain_sound = _make_player("RainAudio", 0)
    wind_sound = _make_player("WindAudio", 1)
    thunder_sound = _make_player("ThunderAudio", 2)
    rain_particles.emitting = false
    snow_particles.emitting = false

func configure(player_node: CharacterBody3D, environment_node: WorldEnvironment, sun_node: DirectionalLight3D) -> void:
    tracked_player = player_node
    scene_environment = environment_node
    scene_sun = sun_node
    change_weather(Weather.CLEAR)

func get_weather_name() -> String:
    match current_weather:
        Weather.RAIN: return "YAGMUR"
        Weather.SNOW: return "KAR"
        Weather.BLIZZARD: return "TIPI"
        Weather.STORM: return "FIRTINA"
        _: return "ACIK"

func _unhandled_input(event: InputEvent) -> void:
    if not (event is InputEventKey):
        return
    if not event.pressed or event.echo:
        return
    match event.physical_keycode:
        KEY_0: change_weather(Weather.CLEAR)
        KEY_1: change_weather(Weather.RAIN)
        KEY_2: change_weather(Weather.SNOW)
        KEY_3: change_weather(Weather.BLIZZARD)
        KEY_4: change_weather(Weather.STORM)

func change_weather(next_weather: int) -> void:
    if next_weather < Weather.CLEAR or next_weather > Weather.STORM:
        return
    current_weather = next_weather
    rain_particles.emitting = next_weather == Weather.RAIN or next_weather == Weather.STORM
    snow_particles.emitting = next_weather == Weather.SNOW or next_weather == Weather.BLIZZARD
    if rain_particles.emitting:
        rain_particles.amount = 3400 if next_weather == Weather.STORM else 2000
        rain_particles.restart()
    if snow_particles.emitting:
        snow_particles.amount = 3400 if next_weather == Weather.BLIZZARD else 1700
        snow_particles.restart()
    var env: Environment = scene_environment.environment if scene_environment != null else null
    if env != null:
        env.fog_enabled = next_weather != Weather.CLEAR
        match next_weather:
            Weather.RAIN:
                env.fog_density = 0.017
                env.fog_light_color = Color(0.27, 0.31, 0.37)
            Weather.SNOW:
                env.fog_density = 0.024
                env.fog_light_color = Color(0.56, 0.61, 0.66)
            Weather.BLIZZARD:
                env.fog_density = 0.085
                env.fog_light_color = Color(0.65, 0.69, 0.74)
            Weather.STORM:
                env.fog_density = 0.042
                env.fog_light_color = Color(0.22, 0.27, 0.35)
    flash_remaining = 0.0
    lightning.light_energy = 0.0
    lightning_wait = rng.randf_range(3.5, 7.0)
    thunder_wait = -1.0
    if rain_sound != null:
        _refresh_sound(true)
    weather_changed.emit()

func apply_lighting(base_sun: float, base_ambient: float) -> void:
    if scene_environment == null or scene_sun == null:
        return
    var factor: float = 1.0
    match current_weather:
        Weather.RAIN: factor = 0.66
        Weather.SNOW: factor = 0.85
        Weather.BLIZZARD: factor = 0.48
        Weather.STORM: factor = 0.37
    scene_sun.light_energy = base_sun * factor
    scene_environment.environment.ambient_light_energy = base_ambient * (0.64 if current_weather == Weather.STORM else 0.86 if current_weather == Weather.BLIZZARD else 1.0)

func _process(delta: float) -> void:
    if tracked_player == null:
        return
    clock += delta
    # World-space particles spawn in a moving volume around the player, not at the map origin.
    rain_particles.global_position = tracked_player.global_position + Vector3(0.0, 7.5, 0.0)
    snow_particles.global_position = tracked_player.global_position + Vector3(0.0, 2.0, 0.0)
    indoor_check -= delta
    if indoor_check <= 0.0:
        indoor_check = 0.35
        _update_indoor()
    wind_update -= delta
    if wind_update <= 0.0:
        wind_update = 0.22
        _update_wind()
    if current_weather == Weather.STORM:
        lightning_wait -= delta
        if lightning_wait <= 0.0:
            flash_remaining = rng.randf_range(0.09, 0.22)
            lightning_wait = rng.randf_range(4.0, 9.5)
            thunder_wait = rng.randf_range(0.5, 2.0)
        if flash_remaining > 0.0:
            flash_remaining -= delta
            lightning.light_energy = rng.randf_range(2.8, 5.7)
        else:
            lightning.light_energy = 0.0
        if thunder_wait > 0.0:
            thunder_wait -= delta
            if thunder_wait <= 0.0:
                thunder_sound.play()
    else:
        lightning.light_energy = 0.0
    if rain_sound != null:
        _refresh_sound(false)

func _update_indoor() -> void:
    var p: Vector3 = tracked_player.global_position
    # The simple demo house has no full roof when roof visibility is off.
    # Protect it as an interior even during that early testing stage.
    var in_demo: bool = not get_parent().get("imported_house") and absf(p.x) < 3.7 and absf(p.z) < 3.7 and p.y < 3.2
    var space := get_world_3d().direct_space_state
    var ray := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.8, p + Vector3.UP * 32.0)
    ray.exclude = [tracked_player.get_rid()]
    var ceiling: Dictionary = space.intersect_ray(ray)
    indoor = in_demo or not ceiling.is_empty()
    # Particle meshes have no true wet-surface collisions yet; suppress close precipitation under cover.
    rain_particles.amount_ratio = 0.025 if indoor else 1.0
    snow_particles.amount_ratio = 0.025 if indoor else 1.0

func _update_wind() -> void:
    var rain_mat := rain_particles.process_material as ParticleProcessMaterial
    var snow_mat := snow_particles.process_material as ParticleProcessMaterial
    if rain_mat == null or snow_mat == null:
        return
    var gust: float = sin(clock * 0.81) * 1.8 + sin(clock * 2.27) * 0.9
    if current_weather == Weather.STORM:
        rain_mat.gravity = Vector3(7.0 + gust, -24.0, 1.8 + gust * 0.4)
    else:
        rain_mat.gravity = Vector3(1.2 + gust * 0.4, -24.0, 0.2)
    if current_weather == Weather.BLIZZARD:
        snow_mat.gravity = Vector3(10.0 + gust * 1.6, -2.8, 2.4 + gust * 0.8)
    else:
        snow_mat.gravity = Vector3(1.2 + gust * 0.45, -2.1, 0.4)

func _make_particles(snow: bool) -> GPUParticles3D:
    var node := GPUParticles3D.new()
    node.amount = 1600 if snow else 2200
    node.lifetime = 5.1 if snow else 1.3
    node.local_coords = false
    node.explosiveness = 0.0
    node.preprocess = 0.8 if snow else 0.5
    node.visibility_aabb = AABB(Vector3(-28, -32, -28), Vector3(56, 52, 56))
    var process := ParticleProcessMaterial.new()
    process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
    process.emission_box_extents = Vector3(13.0, 5.0, 13.0) if snow else Vector3(13.0, 3.5, 13.0)
    process.direction = Vector3(0.0, -1.0, 0.0)
    process.spread = 30.0 if snow else 7.0
    process.initial_velocity_min = 0.5 if snow else 12.0
    process.initial_velocity_max = 2.2 if snow else 19.0
    process.gravity = Vector3(1.0, -2.1, 0.2) if snow else Vector3(1.2, -24.0, 0.2)
    process.scale_min = 0.55
    process.scale_max = 1.65 if snow else 1.12
    node.process_material = process
    var mesh := QuadMesh.new()
    mesh.size = Vector2(0.075, 0.075) if snow else Vector2(0.012, 0.53)
    var material := StandardMaterial3D.new()
    material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
    material.albedo_color = Color(0.91, 0.96, 1.0, 0.78) if snow else Color(0.70, 0.81, 0.96, 0.35)
    material.cull_mode = BaseMaterial3D.CULL_DISABLED
    mesh.material = material
    node.draw_pass_1 = mesh
    return node

func _make_player(node_name: String, sound_type: int) -> AudioStreamPlayer:
    var output := AudioStreamPlayer.new()
    output.name = node_name
    output.stream = _build_audio(sound_type)
    output.volume_db = -70.0
    add_child(output)
    if sound_type != 2:
        output.play()
    return output

func _refresh_sound(force: bool) -> void:
    var rain_target: float = -70.0
    var wind_target: float = -70.0
    match current_weather:
        Weather.RAIN:
            rain_target = -13.0
            wind_target = -29.0
        Weather.SNOW:
            wind_target = -33.0
        Weather.BLIZZARD:
            wind_target = -8.0
        Weather.STORM:
            rain_target = -7.0
            wind_target = -12.0
    if indoor:
        rain_target -= 11.0
        wind_target -= 15.0
    rain_sound.volume_db = rain_target if force else lerpf(rain_sound.volume_db, rain_target, 0.035)
    wind_sound.volume_db = wind_target if force else lerpf(wind_sound.volume_db, wind_target, 0.035)

func _build_audio(sound_type: int) -> AudioStreamWAV:
    # Temporary synthetic environmental audio, continuous rain/wind and thunder burst.
    var seconds: float = 2.8 if sound_type != 2 else 3.5
    var count: int = int(seconds * float(SAMPLE_RATE))
    var bytes := PackedByteArray()
    bytes.resize(count * 2)
    var slow: float = 0.0
    var low: float = 0.0
    var previous: float = 0.0
    for i in range(count):
        var t: float = float(i) / float(SAMPLE_RATE)
        var noise: float = rng.randf_range(-1.0, 1.0)
        slow = lerpf(slow, noise, 0.005)
        low = lerpf(low, noise, 0.065)
        var value: float = 0.0
        match sound_type:
            0: # Pattering rain, broadband hiss and small random droplets.
                value = (noise - slow) * 0.24 + (0.28 if rng.randf() < 0.004 else 0.0)
            1: # Low wind with changing gust intensity.
                var gust: float = 0.48 + 0.30 * sin(t * 2.3) + 0.16 * sin(t * 5.1)
                value = low * gust * 1.2 + (slow * 0.8)
            2: # A lightning crack followed by decaying low thunder.
                var crack: float = exp(-t * 11.0) * noise * 0.72
                var rumble: float = exp(-t * 0.85) * (slow * 3.5 + low * 0.30)
                value = crack + rumble
        var fade: float = 1.0
        if sound_type != 2:
            fade = minf(1.0, minf(float(i) / 900.0, float(count - 1 - i) / 900.0))
        value = clampf(value * fade, -0.95, 0.95)
        bytes.encode_s16(i * 2, int(value * 32767.0))
        previous = value
    var wave := AudioStreamWAV.new()
    wave.format = AudioStreamWAV.FORMAT_16_BITS
    wave.mix_rate = SAMPLE_RATE
    wave.stereo = false
    wave.data = bytes
    if sound_type != 2:
        wave.loop_mode = AudioStreamWAV.LOOP_FORWARD
        wave.loop_end = count
    return wave
