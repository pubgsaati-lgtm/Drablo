extends SceneTree
var failures := 0
func check(ok: bool, label: String) -> void:
	if ok: print("PASS: ", label)
	else:
		push_error("FAIL: " + label)
		failures += 1
func _initialize() -> void:
	for path in ["res://systems/survival/survival_model.gd", "res://systems/weather/weather_model.gd"]:
		if not ResourceLoader.exists(path):
			check(false, "model exists: " + path)
			quit(1)
			return
	var S = load("res://systems/survival/survival_model.gd")
	var W = load("res://systems/weather/weather_model.gd")
	var s = S.new()
	var effects = s.tick(1800.0, {"temperature": -15.0, "precipitation": 1.0, "wind": 1.0})
	check(s.wetness > 80 and s.body_temperature < 35 and effects.damage > 0, "long freezing rain causes wetness hypothermia damage")
	check(s.disease > 0 and effects.speed_multiplier < 1, "sustained cold exposure causes disease and slowing")
	var indoor = S.new()
	indoor.tick(1800, {"temperature": -15, "precipitation": 1, "wind": 1, "indoors": true})
	check(indoor.wetness == 0 and indoor.body_temperature > 36, "indoor shelter blocks direct exposure")
	var old_temp = s.body_temperature
	s.tick(1800, {"indoors": true, "fire": 1.0, "resting": true})
	check(s.wetness < 1 and s.body_temperature > old_temp and s.body_temperature > 36, "fire dries clothes and warms body")
	s.hunger = 80; s.thirst = 80; s.fatigue = 80
	s.eat(30); s.drink(40)
	check(s.hunger == 50 and s.thirst == 40, "food and water reduce needs by amount")
	s.rest(120)
	check(s.hunger < 55 and s.thirst < 45 and s.fatigue < 80, "food water rest recover needs")
	s.injury = 40; s.disease = 40
	check(s.treat("bandage") and s.injury < 40 and s.disease == 40, "bandage treats injury only")
	check(s.treat("medicine") and s.disease < 40 and not s.treat("unknown"), "medicine treats disease and invalid treatment rejected")
	var copy = S.new()
	check(copy.restore(s.serialize()) and copy.serialize() == s.serialize(), "survival state round trip")
	var before = copy.serialize()
	var corrupt = before.duplicate(); corrupt.hunger = -1
	check(not copy.restore(corrupt) and copy.serialize() == before, "invalid survival save rejected atomically")
	var hot = S.new()
	hot.tick(1800, {"temperature": 55.0})
	check(hot.body_temperature > 39 and hot.thirst > indoor.thirst, "heat causes hyperthermia and extra dehydration")
	var a = W.new(123); var b = W.new(123)
	for i in range(100):
		a.tick(120); b.tick(120)
	check(a.serialize() == b.serialize(), "weather sequence deterministic")
	a.day = 10; a.season = "summer"
	check(not a.set_weather("blizzard") and a.set_weather("rain"), "temperate summer forbids blizzard")
	a.season = "winter"
	check(a.set_weather("blizzard") and a.exposure(false).temperature < 0, "winter supports cold blizzard")
	check(a.exposure(true).precipitation == 0 and a.exposure(true).wind == 0, "indoor weather exposure suppressed")
	var wc = W.new()
	check(wc.restore(a.serialize()), "weather restore")
	a.tick(700); wc.tick(700)
	check(a.serialize() == wc.serialize(), "weather save preserves future random sequence")
	var bad = wc.serialize(); bad.state = "invalid"
	var wbefore = wc.serialize()
	check(not wc.restore(bad) and wc.serialize() == wbefore, "invalid weather restore atomic")
	var starving = S.new()
	var starvation = starving.tick(7200, {"indoors": true})
	check(starving.hunger == 100 and starving.thirst == 100 and starvation.damage > 0, "prolonged unmet needs cause damage")
	var chunked = S.new(); var continuous = S.new()
	var total_damage := 0.0
	for i in range(120): total_damage += chunked.tick(1, {"temperature": -12, "precipitation": 1}).damage
	var whole = continuous.tick(120, {"temperature": -12, "precipitation": 1})
	check(chunked.serialize() == continuous.serialize() and is_equal_approx(total_damage, whole.damage), "exposure independent of tick batching")
	var recovery = S.new(); recovery.disease = 20
	recovery.rest(600, {"indoors": true})
	check(recovery.disease < 20, "safe nourished rest slowly recovers disease")
	var boundary = W.new(); boundary.season = "spring"; boundary.day = 30; boundary.hour = 23.0
	boundary.tick(60)
	check(boundary.day == 1 and boundary.hour == 0 and boundary.season == "summer", "calendar advances season at day boundary")
	quit(1 if failures else 0)
