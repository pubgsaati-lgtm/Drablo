extends Control
## Add beneath HUD in a CanvasLayer. Positions are viewport-normalized.
## This node emits lightning only; world collision/damage belongs to its owner.
signal lightning(at: Vector2)
var model: RefCounted
var sheltered: bool = false
var local_exposure: Dictionary = {}
var intensity: float = 1.0
var particle_density: float = 1.0
var post_processing: bool = true
var _hazard_rng := RandomNumberGenerator.new()
const MAX_PARTICLES: int = 360
var particles: Array[Dictionary] = []
var fog_alpha: float = 0.0
var lightning_count: int = 0
var _rng := RandomNumberGenerator.new()
var _spawn_budget: float = 0.0
var _storm_clock: float = 0.0
var _warning: float = 0.0
var _flash: float = 0.0
var _strike := Vector2(0.5, 0.4)
var _last_state: String = ""
func _ready() -> void:
	_rng.seed = 827361
	_hazard_rng.seed = 927361
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	resized.connect(queue_redraw)
func _process(delta: float) -> void:
	advance(delta)
func advance(delta: float) -> void:
	if not is_finite(delta) or delta <= 0: return
	var dt := minf(delta, 1.0)
	var strength := clampf(intensity, 0, 1)
	_flash = maxf(0, _flash - dt * 2.5)
	if model == null or sheltered:
		particles.clear()
		fog_alpha = 0
		_storm_clock = 0
		_warning = 0
		_spawn_budget = 0
		queue_redraw()
		return
	var exposure: Dictionary = local_exposure if not local_exposure.is_empty() else model.exposure(false)
	var state: String = exposure.state
	if state != _last_state:
		particles.clear()
		_warning = 0
		_storm_clock = 0
		_spawn_budget = 0
		_last_state = state
	var snow := bool(exposure.snow)
	var cap: int = int(MAX_PARTICLES*clampf(particle_density,0,1))
	if strength<=0 or cap==0: particles.clear()
	elif particles.size()>cap: particles.resize(cap)
	fog_alpha = (1.0 - float(exposure.visibility)) * 0.35 * strength
	for index in range(particles.size() - 1, -1, -1):
		var particle: Dictionary = particles[index]
		particle.age += dt
		particle.position += particle.velocity * dt
		if particle.position.y > 1.08 or particle.position.x > 1.2 or particle.age > 12:
			particles.remove_at(index)
	_spawn_budget += float(exposure.precipitation) * strength * clampf(particle_density,0,1) * (65 if snow else 120) * dt
	while _spawn_budget >= 1:
		_spawn_budget -= 1
		if particles.size() >= cap: continue
		var speed := _rng.randf_range(0.10, 0.24) if snow else _rng.randf_range(0.65, 1.2)
		particles.append({"position": Vector2(_rng.randf_range(-0.2, 1.0), -0.05), "velocity": Vector2(float(exposure.wind) * (0.12 if snow else 0.20), speed), "age": 0.0, "snow": snow, "size": _rng.randf_range(1.1, 2.8)})
	if exposure.get("lightning",state in ["storm","electrical_storm"]):
		if _warning > 0:
			_warning -= dt
			if _warning <= 0:
				_flash = 0.65 * strength
				lightning_count += 1
				lightning.emit(_strike)
		else:
			_storm_clock += dt
			if _storm_clock >= 9:
				_storm_clock = 0
				_warning = 1.2
				_strike = Vector2(_hazard_rng.randf_range(0.15, 0.85), _hazard_rng.randf_range(0.2, 0.7))
	queue_redraw()
func _draw() -> void:
	if size.x <= 0 or size.y <= 0: return
	if post_processing and fog_alpha > 0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.33, 0.39, 0.41, fog_alpha))
		for band in range(5):
			var center := Vector2(size.x * (0.15 + band * 0.20), size.y * (0.3 + sin(Time.get_ticks_msec() * 0.00015 + band) * 0.2))
			draw_circle(center, size.x * 0.23, Color(0.49, 0.54, 0.55, fog_alpha * 0.12))
	for particle in particles:
		var pos: Vector2 = particle.position * size
		if particle.snow:
			draw_circle(pos, particle.size, Color(0.81, 0.87, 0.90, 0.65))
		else:
			var direction: Vector2 = particle.velocity.normalized()
			draw_line(pos, pos - direction * 17, Color(0.53, 0.68, 0.78, 0.4), 1.0, true)
	if _warning > 0:
		var point := _strike * size
		draw_arc(point, 28 + _warning * 14, 0, TAU, 32, Color(0.78, 0.85, 1, 0.6), 2, true)
		draw_circle(point, 5, Color(0.8, 0.88, 1, 0.45))
	if post_processing and _flash > 0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.75, 0.85, 1, _flash * 0.5))
		var end := _strike * size
		var points := PackedVector2Array([Vector2(end.x - 30, 0), Vector2(end.x + 12, end.y * 0.35), Vector2(end.x - 15, end.y * 0.6), end])
		draw_polyline(points, Color(0.85, 0.93, 1, _flash), 3, true)
