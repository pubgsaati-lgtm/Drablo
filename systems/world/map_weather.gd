extends RefCounted
static func exposure(data: Dictionary, point: Vector2, weather: RefCounted, indoors: bool = false) -> Dictionary:
	var climate: Dictionary = data.get("climate",{})
	var sheltered: bool = indoors or climate.get("indoors",false)
	var result: Dictionary = weather.exposure(sheltered)
	var climate_state: String = climate.get("preferred_weather",weather.state)
	var climate_definition: Dictionary = weather.definitions[climate_state]
	result.state=climate_state; result.label=climate_definition.label; result.snow=climate_state in ["snow","blizzard"]
	if not sheltered:
		result.temperature += float(climate_definition.temperature)-float(weather.definitions[weather.state].temperature)+float(climate.get("temperature_offset",0))
		result.precipitation=climate_definition.precipitation; result.wind=climate_definition.wind; result.visibility=climate_definition.visibility
	var selected: Dictionary = {}
	for zone in data.get("weather_zones",[]):
		if point.distance_to(Vector2(zone.position[0],zone.position[1])) > zone.radius: continue
		if selected.is_empty() or zone.get("priority",0) >= selected.get("priority",0): selected = zone
	if selected.is_empty(): return result
	var definition: Dictionary = weather.definitions[selected.state]
	result.state = selected.state
	result.label = definition.label
	result.snow = selected.state in ["snow","blizzard"]
	result.zone_id = selected.id
	if not sheltered:
		result.temperature += float(definition.temperature) - float(climate_definition.temperature) + float(selected.get("temperature_offset",0))
		result.precipitation = definition.precipitation
		result.wind = definition.wind
		result.visibility = definition.visibility
	return result
