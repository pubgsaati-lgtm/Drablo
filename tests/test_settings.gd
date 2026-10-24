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
	if not ResourceLoader.exists("res://systems/settings/settings_service.gd"):
		check(false, "settings service exists"); quit(1); return
	var Service = load("res://systems/settings/settings_service.gd")
	var settings = Service.new()
	settings.path = "user://test_settings.cfg"
	settings.reset_defaults()
	check(settings.set_value("effects", 0.4) and settings.set_value("ui_scale", 1.2), "valid settings accepted")
	check(not settings.set_value("ui_scale", 9) and settings.values.ui_scale == 1.2, "invalid settings rejected without mutation")
	check(settings.remap("interact", KEY_F) and not settings.remap("missing", KEY_G), "known action remap validated")
	check(settings.save_settings() == OK, "settings saved atomically")
	check(settings.save_settings() == OK, "atomic save replaces existing settings")
	var copy = Service.new(); copy.path = settings.path
	check(copy.load_settings() == OK and copy.values == settings.values and copy.bindings == settings.bindings, "settings persistence round trip")
	copy.apply(root)
	check(InputMap.action_has_event("interact", copy.key_event(KEY_F)), "remap applied to InputMap")
	check(AudioServer.get_bus_index("Music") >= 0 and AudioServer.get_bus_index("SFX") >= 0 and AudioServer.get_bus_index("Ambience") >= 0, "separate audio buses exist")
	copy.set_value("music", 0.25); copy.apply(root)
	check(is_equal_approx(AudioServer.get_bus_volume_linear(AudioServer.get_bus_index("Music")), 0.25), "audio setting changes actual bus gain")
	var bad := ConfigFile.new(); bad.set_value("settings", "ui_scale", 99); bad.save(settings.path)
	var before = copy.values.duplicate()
	check(copy.load_settings() != OK and copy.values == before, "invalid config leaves settings unchanged")
	copy.reset_defaults()
	check(copy.values.effects == 1.0 and copy.bindings.interact == KEY_E, "reset restores defaults")
	var panel = load("res://scenes/ui/settings_panel.gd").new()
	panel.service = copy
	root.add_child(panel)
	await process_frame
	check(panel.get_child_count() > 0, "settings panel builds controls")
	var toggles = panel.find_children("*", "CheckButton", true, false)
	if toggles.size() >= 2:
		toggles[1].button_pressed = false
		check(not copy.values.vsync, "panel toggle mutates real service")
	else: check(false, "panel toggle controls present")
	var sliders = panel.find_children("*", "HSlider", true, false)
	if not sliders.is_empty():
		sliders[0].value = 0.3
		check(is_equal_approx(copy.values.effects, 0.3), "panel effects slider mutates real service")
	else: check(false, "panel sliders present")
	panel.queue_free()
	quit(1 if failures else 0)
