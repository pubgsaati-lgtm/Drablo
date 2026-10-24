extends RefCounted
var definitions: Dictionary
var state: String = "rain"
var season: String = "autumn"
var day: int = 1
var hour: float = 18.0
var elapsed: float = 0.0
var seed_value: int = 12345
var biome: String = "temperate"
var altitude: float = 0.0
const SEASONS = ["spring", "summer", "autumn", "winter"]
const BASE_TEMPERATURE = {"spring": 14.0, "summer": 25.0, "autumn": 10.0, "winter": -2.0}
func _init(initial_seed: int = 12345) -> void:
	definitions = JSON.parse_string(FileAccess.get_file_as_string("res://data/weather/states.json"))
	seed_value = absi(initial_seed) % 2147483647
func valid_states() -> Array:
	var result: Array = ["clear", "rain", "storm", "fog"]
	if season == "winter" or biome == "mountain" or altitude >= 1500: result.append_array(["snow", "blizzard"])
	if season == "summer": result.append("heatwave")
	return result
func set_weather(value: String) -> bool:
	if not value in valid_states(): return false
	state = value
	return true
func tick(delta: float) -> void:
	if not is_finite(delta) or delta <= 0: return
	var remaining := minf(delta, 86400.0)
	while remaining > 0:
		var step := minf(remaining, 120 - elapsed)
		remaining -= step
		elapsed += step
		hour += step / 60.0
		while hour >= 24:
			hour -= 24
			day += 1
			if day > 30:
				day = 1
				season = SEASONS[(SEASONS.find(season) + 1) % 4]
		if elapsed >= 120:
			elapsed = 0
			seed_value = (seed_value * 48271) % 2147483647
			var allowed := valid_states()
			state = allowed[seed_value % allowed.size()]
		if not state in valid_states(): state = "clear"
func exposure(indoors: bool = false) -> Dictionary:
	var data: Dictionary = definitions[state]
	var night := -4.0 if hour < 6 or hour >= 20 else 0.0
	return {"indoors": indoors, "temperature": 18.0 if indoors else BASE_TEMPERATURE[season] + data.temperature + night - altitude * 0.006,
		"precipitation": 0.0 if indoors else data.precipitation, "wind": 0.0 if indoors else data.wind,
		"visibility": 1.0 if indoors else data.visibility, "label": data.label, "state": state, "snow": state in ["snow", "blizzard"]}
func serialize() -> Dictionary:
	return {"version": 1, "state": state, "season": season, "day": day, "hour": hour, "elapsed": elapsed, "seed": seed_value, "biome": biome, "altitude": altitude}
func validate(data: Dictionary) -> bool:
	if not (data.get("version") is int or data.get("version") is float) or data.version != 1 or not data.get("state", "") in definitions or not data.get("season", "") in SEASONS: return false
	if not data.get("biome", "") in ["temperate", "mountain"]: return false
	for key in ["day", "hour", "elapsed", "seed", "altitude"]:
		var value = data.get(key)
		if not (value is float or value is int) or not is_finite(float(value)): return false
	if data.day < 1 or data.day > 30 or data.day != int(data.day) or data.hour < 0 or data.hour >= 24 or data.elapsed < 0 or data.elapsed >= 120: return false
	if data.seed < 0 or data.seed >= 2147483647 or data.seed != int(data.seed) or data.altitude < 0 or data.altitude > 10000: return false
	if data.state in ["snow", "blizzard"] and data.season != "winter" and data.biome != "mountain" and data.altitude < 1500: return false
	if data.state == "heatwave" and data.season != "summer": return false
	return true
func restore(data: Dictionary) -> bool:
	if not validate(data): return false
	state = data.state; season = data.season; day = int(data.day); hour = float(data.hour)
	elapsed = float(data.elapsed); seed_value = int(data.seed); biome = data.biome; altitude = float(data.altitude)
	return true
