extends RefCounted
signal changed
const DEFAULTS = {"quality":"high","shadows":2,"particles":1.0,"post_processing":true,"camera_effects":true,"enemy_info": true,"resolution": Vector2i(1280, 720), "fullscreen": false, "vsync": true, "effects": 1.0, "ui_scale": 1.0, "master": 0.8, "music": 0.7, "sfx": 0.8, "ambience": 0.7}
const PRESETS = {"low":{"shadows":0,"particles":0.25,"effects":0.4,"post_processing":false,"camera_effects":false},"medium":{"shadows":1,"particles":0.5,"effects":0.7,"post_processing":true,"camera_effects":true},"high":{"shadows":2,"particles":1.0,"effects":1.0,"post_processing":true,"camera_effects":true},"ultra":{"shadows":3,"particles":1.0,"effects":1.0,"post_processing":true,"camera_effects":true}}
const DEFAULT_BINDINGS = {"move_left": KEY_A, "move_right": KEY_D, "move_up": KEY_W, "move_down": KEY_S, "attack": KEY_SPACE, "power": KEY_Q, "interact": KEY_E}
const RESOLUTIONS = [Vector2i(1280, 720), Vector2i(1600, 900), Vector2i(1920, 1080), Vector2i(2560, 1440)]
const DEFAULT_HUD = {"hp":{"x":0.19,"y":0.82,"scale":1.0,"visible":true},"mana":{"x":0.76,"y":0.82,"scale":1.0,"visible":true},"hotbar":{"x":0.28,"y":0.80,"scale":1.0,"visible":true},"minimap":{"x":0.8,"y":0.14,"scale":1.0,"visible":true}}
var hud_layout: Dictionary = DEFAULT_HUD.duplicate(true)
var values: Dictionary = DEFAULTS.duplicate()
var bindings: Dictionary = DEFAULT_BINDINGS.duplicate()
var path: String = "user://settings.cfg"
func reset_defaults() -> void:
	values = DEFAULTS.duplicate()
	bindings = DEFAULT_BINDINGS.duplicate()
	hud_layout = DEFAULT_HUD.duplicate(true)
	changed.emit()
func valid_value(key: String, value: Variant) -> bool:
	if not DEFAULTS.has(key): return false
	if key == "resolution": return value is Vector2i and value in RESOLUTIONS
	if key == 'quality': return value is String and value in ['low','medium','high','ultra','custom']
	if key == 'shadows': return value is int and value>=0 and value<=3
	if key in ["fullscreen", "vsync", "enemy_info",'post_processing','camera_effects']: return value is bool
	if not (value is float or value is int) or not is_finite(float(value)): return false
	return value >= (0.75 if key == "ui_scale" else 0.0) and value <= (1.5 if key == "ui_scale" else 1.0)
func set_value(key: String, value: Variant) -> bool:
	if not valid_value(key, value): return false
	values[key] = value
	if key in ['shadows','particles','effects','post_processing','camera_effects']: values.quality='custom'
	changed.emit()
	return true
func set_preset(preset: String) -> bool:
	if not PRESETS.has(preset): return false
	values.merge(PRESETS[preset],true); values.quality=preset
	changed.emit()
	return true
func remap(action: String, keycode: int) -> bool:
	if not DEFAULT_BINDINGS.has(action) or keycode <= 0 or keycode > KEY_UNKNOWN - 1 or keycode in [KEY_ESCAPE, KEY_TAB]: return false
	for other in bindings:
		if other != action and bindings[other] == keycode: return false
	bindings[action] = keycode
	changed.emit()
	return true
func key_event(keycode: int) -> InputEventKey:
	var event := InputEventKey.new()
	event.physical_keycode = keycode
	return event
func apply(window: Window = null) -> void:
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if values.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
		if not values.fullscreen: DisplayServer.window_set_size(values.resolution)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if values.vsync else DisplayServer.VSYNC_DISABLED)
	if window != null: window.content_scale_factor = float(values.ui_scale)
	for bus in ["Music", "SFX", "Ambience"]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	for bus in ["Master", "Music", "SFX", "Ambience"]:
		var index := AudioServer.get_bus_index(bus)
		AudioServer.set_bus_volume_linear(index, float(values[bus.to_lower()]))
		AudioServer.set_bus_mute(index, float(values[bus.to_lower()]) <= 0)
	for action in bindings:
		if not InputMap.has_action(action): InputMap.add_action(action)
		for event in InputMap.action_get_events(action):
			if event is InputEventKey: InputMap.action_erase_event(action, event)
		InputMap.action_add_event(action, key_event(bindings[action]))
func save_settings() -> Error:
	var config := ConfigFile.new()
	config.set_value("meta", "version", 1)
	config.set_value("hud", "layout", hud_layout)
	for key in values: config.set_value("settings", key, values[key])
	for key in bindings: config.set_value("bindings", key, bindings[key])
	var error := config.save(path + ".tmp")
	if error != OK: return error
	# Rename within the same filesystem atomically replaces the previous file.
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(path + ".tmp"), ProjectSettings.globalize_path(path))
func load_settings() -> Error:
	var config := ConfigFile.new()
	var error := config.load(path)
	if error != OK: return error
	if config.get_value("meta", "version", 0) != 1: return ERR_INVALID_DATA
	var candidate: Dictionary = {}
	var candidate_bindings: Dictionary = {}
	for key in DEFAULTS:
		var value = config.get_value("settings", key, DEFAULTS[key] if key in ['enemy_info','quality','shadows','particles','post_processing','camera_effects'] else null)
		if not valid_value(key, value): return ERR_INVALID_DATA
		candidate[key] = value
	for action in DEFAULT_BINDINGS:
		var value = config.get_value("bindings", action, null)
		if not value is int or value <= 0 or value > KEY_UNKNOWN - 1 or value in [KEY_ESCAPE, KEY_TAB] or value in candidate_bindings.values(): return ERR_INVALID_DATA
		candidate_bindings[action] = value
	var layout = config.get_value("hud", "layout", DEFAULT_HUD.duplicate(true))
	if not valid_hud_layout(layout): return ERR_INVALID_DATA
	hud_layout = layout.duplicate(true)
	values = candidate
	bindings = candidate_bindings
	changed.emit()
	return OK

func valid_hud_layout(layout: Variant) -> bool:
	if not layout is Dictionary or layout.size() != DEFAULT_HUD.size(): return false
	for id in DEFAULT_HUD:
		if not layout.get(id) is Dictionary: return false
		var entry: Dictionary = layout[id]
		if not entry.get("visible") is bool: return false
		for key in ["x", "y", "scale"]:
			var value = entry.get(key)
			if not (value is float or value is int) or not is_finite(float(value)): return false
		if entry.x < 0 or entry.x > 1 or entry.y < 0 or entry.y > 1 or entry.scale < 0.5 or entry.scale > 1.8: return false
	return true
func set_hud_widget(id: String, entry: Dictionary) -> bool:
	if not DEFAULT_HUD.has(id): return false
	var candidate := hud_layout.duplicate(true); candidate[id] = entry.duplicate(true)
	if not valid_hud_layout(candidate): return false
	hud_layout = candidate
	return true
func reset_hud() -> void:
	hud_layout = DEFAULT_HUD.duplicate(true)
