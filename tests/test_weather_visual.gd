extends SceneTree
var failures := 0
func check(ok: bool, label: String) -> void:
	if ok: print("PASS: ", label)
	else:
		push_error("FAIL: " + label)
		failures += 1
func _initialize() -> void:
	call_deferred("run")
func run() -> void:
	if not ResourceLoader.exists("res://scenes/world/weather_overlay.gd"):
		check(false, "weather overlay exists")
		quit(1)
		return
	var weather = load("res://systems/weather/weather_model.gd").new(42)
	var overlay = load("res://scenes/world/weather_overlay.gd").new()
	overlay.model = weather
	root.add_child(overlay)
	await process_frame
	overlay.set_process(false)
	weather.set_weather("storm")
	for i in range(600): overlay.advance(0.1)
	check(overlay.particles.size() > 0 and overlay.particles.size() <= overlay.MAX_PARTICLES, "storm particles bounded after long simulation")
	check(overlay.lightning_count > 0, "storm produces telegraphed lightning")
	var strikes: int = overlay.lightning_count
	overlay.sheltered = true
	for i in range(200): overlay.advance(0.1)
	check(overlay.particles.is_empty() and overlay.lightning_count == strikes, "shelter blocks particles and strikes")
	overlay.sheltered = false
	weather.season = "winter"; weather.set_weather("blizzard")
	for i in range(100): overlay.advance(0.1)
	check(overlay.particles.size() > 0 and overlay.particles[0].snow, "blizzard uses snow particles")
	overlay.intensity = 0
	overlay.advance(1)
	check(overlay.particles.is_empty(), "zero intensity clears particles")
	overlay.intensity = 1; weather.set_weather("fog"); overlay.advance(1)
	check(overlay.fog_alpha > 0 and overlay.mouse_filter == Control.MOUSE_FILTER_IGNORE, "fog drawn without intercepting input")
	weather.set_weather("clear")
	weather.forced_seconds = 0 # Regional default resumes only after explicit spell expires.
	var regional = preload("res://systems/world/map_weather.gd").exposure({"climate":{"preferred_weather":"blizzard","temperature_offset":-10}},Vector2.ZERO,weather)
	overlay.local_exposure = regional
	for i in range(30): overlay.advance(0.1)
	check(overlay.particles.size() > 0 and overlay.particles[0].snow, "regional climate drives actual snow particles while global weather is clear")
	await process_frame
	overlay.queue_free()
	quit(1 if failures else 0)
