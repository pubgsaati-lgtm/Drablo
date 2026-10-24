extends RefCounted
var definitions: Dictionary
var state: String = "rain"
var season: String = "autumn"
var day: int = 1
var hour: float = 18.0
var elapsed: float = 0.0
var seed_value: int = 12345
var forced_seconds: float = 0.0
var previous_state: String = "rain"
var preferred_state: String = ""
var region_id: String = ""
var biome: String = "temperate"
var altitude: float = 0.0
const SEASONS = ["spring", "summer", "autumn", "winter"]
const BASE_TEMPERATURE = {"spring": 14.0, "summer": 25.0, "autumn": 10.0, "winter": -2.0}
func _init(initial_seed: int = 12345) -> void:
	definitions = JSON.parse_string(FileAccess.get_file_as_string("res://data/weather/states.json"))
	seed_value = absi(initial_seed) % 2147483647
const COLD_STATES = ["snow","blizzard","light_snow","snowstorm","coldwave","ice"]
func valid_states() -> Array:
	var result: Array = []
	for id in definitions:
		if id in COLD_STATES and season != "winter" and biome != "mountain" and altitude < 1500: continue
		if id == "heatwave" and season != "summer": continue
		result.append(id)
	return result
func set_weather(value: String, duration: float = 120.0) -> bool:
	if not value in valid_states() or not is_finite(duration) or duration<0 or duration>86400: return false
	previous_state = state; state = value; forced_seconds = duration
	return true
func configure_region(data: Dictionary) -> void:
	region_id=str(data.get("id",""))
	biome="mountain" if data.get("biome","")=="mountain" else "temperate"
	altitude=1800.0 if biome=="mountain" else 0.0
	preferred_state=data.get("climate",{}).get("preferred_weather","")
	if not state in valid_states(): state="clear"; forced_seconds=0
func select_weather() -> String:
	var weighted: Array = []
	for id in valid_states():
		var weight: int = maxi(1,int(definitions[id].get("weight",1)))
		if id == state: weight *= 2
		if id == preferred_state: weight *= 3
		if id in ["fog","dense_fog"] and (hour<8 or hour>19): weight *= 3
		if id in ["rain","light_rain","heavy_rain","mud"] and season in ["spring","autumn"]: weight *= 2
		if id=="mud" and definitions[state].precipitation<0.3: weight=1
		if id in COLD_STATES and (biome=="mountain" or altitude>=1500): weight *= 2
		for i in range(weight): weighted.append(id)
	return weighted[seed_value % weighted.size()]
func tick(delta: float) -> void:
	if not is_finite(delta) or delta <= 0: return
	var remaining := minf(delta, 86400.0)
	while remaining > 0:
		var step := minf(remaining, 120 - elapsed)
		remaining -= step
		elapsed += step
		forced_seconds=maxf(0,forced_seconds-step)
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
			if forced_seconds<=0:
				previous_state=state; state = select_weather()
		if not state in valid_states(): state = "clear"; forced_seconds=0
func exposure(indoors: bool = false) -> Dictionary:
	var data: Dictionary = definitions[state]
	var night := -4.0 if hour < 6 or hour >= 20 else 0.0
	return {"indoors": indoors, "temperature": 18.0 if indoors else BASE_TEMPERATURE[season] + data.temperature + night - altitude * 0.006,
		"precipitation": 0.0 if indoors else data.precipitation, "wind": 0.0 if indoors else data.wind,
		"visibility": 1.0 if indoors else data.visibility, "label": data.label, "state": state, "snow": state in ["snow", "blizzard", "light_snow", "snowstorm"],
		"movement_multiplier":1.0 if indoors else data.get("movement_multiplier",1.0), "hail_damage":0.0 if indoors else data.get("hail_damage",0.0),
		"surface":"dry" if indoors else data.get("surface","dry"),"lightning":not indoors and data.get("lightning",false)}
func serialize() -> Dictionary:
	return {"version": 1, "forced_seconds":forced_seconds,"previous_state":previous_state,"preferred_state":preferred_state,"region_id":region_id, "state": state, "season": season, "day": day, "hour": hour, "elapsed": elapsed, "seed": seed_value, "biome": biome, "altitude": altitude}
func validate(data: Dictionary) -> bool:
	if not (data.get("version") is int or data.get("version") is float) or data.version != 1 or not data.get("state", "") in definitions or not data.get("season", "") in SEASONS: return false
	if not data.get("biome", "") in ["temperate", "mountain"]: return false
	for key in ["day", "hour", "elapsed", "seed", "altitude"]:
		var value = data.get(key)
		if not (value is float or value is int) or not is_finite(float(value)): return false
	if data.day < 1 or data.day > 30 or data.day != int(data.day) or data.hour < 0 or data.hour >= 24 or data.elapsed < 0 or data.elapsed >= 120: return false
	if data.seed < 0 or data.seed >= 2147483647 or data.seed != int(data.seed) or data.altitude < 0 or data.altitude > 10000: return false
	if data.state in COLD_STATES and data.season != "winter" and data.biome != "mountain" and data.altitude < 1500: return false
	if data.state == "heatwave" and data.season != "summer": return false
	var forced=data.get("forced_seconds",0.0)
	if not (forced is int or forced is float) or not is_finite(float(forced)) or forced<0 or forced>86400: return false
	if not data.get("previous_state",data.state) is String or not definitions.has(data.get("previous_state",data.state)): return false
	if not data.get("preferred_state","") is String or (data.get("preferred_state","")!="" and not definitions.has(data.preferred_state)): return false
	if not data.get("region_id","") is String or data.get("region_id","").length()>64: return false
	return true
func restore(data: Dictionary) -> bool:
	if not validate(data): return false
	preferred_state=data.get("preferred_state",""); region_id=data.get("region_id","")
	forced_seconds=float(data.get("forced_seconds",0)); previous_state=data.get("previous_state",data.state)
	state = data.state; season = data.season; day = int(data.day); hour = float(data.hour)
	elapsed = float(data.elapsed); seed_value = int(data.seed); biome = data.biome; altitude = float(data.altitude)
	return true
