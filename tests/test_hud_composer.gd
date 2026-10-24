extends SceneTree
var failures := 0
func check(ok: bool, label: String) -> void:
	if ok: print("PASS: ", label)
	else: push_error("FAIL: " + label); failures += 1
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var settings = load("res://systems/settings/settings_service.gd").new()
	if not settings.has_method("set_hud_widget"):
		check(false,"HUD layout settings API exists"); quit(1); return
	settings.path = "user://hud_test.cfg"
	check(settings.set_hud_widget("hp", {"x":0.1,"y":0.2,"scale":1.3,"visible":false}), "valid HUD layout accepted")
	check(not settings.set_hud_widget("hp", {"x":4,"y":0,"scale":1,"visible":true}), "offscreen HUD layout rejected")
	check(settings.save_settings() == OK, "HUD settings saved")
	var copy = load("res://systems/settings/settings_service.gd").new(); copy.path = settings.path
	check(copy.load_settings() == OK and copy.hud_layout == settings.hud_layout, "HUD layout persisted")
	var composer = load("res://scenes/ui/hud_composer.gd").new(); composer.settings = copy
	root.add_child(composer)
	var widget := Label.new(); widget.text = "HP"; composer.register_widget("hp", widget, Vector2(100,80))
	await process_frame
	check(not composer.widgets.hp.visible and composer.widgets.hp.scale == Vector2(1.3,1.3), "saved scale and visibility affect real widget")
	composer.set_editing(true)
	check(composer.widgets.hp.visible and composer.handles.hp.visible, "editor reveals hidden widget for editing")
	composer.move_widget("hp", Vector2(200,160))
	check(copy.hud_layout.hp.x >= 0 and copy.hud_layout.hp.x <= 1, "drag placement stored normalized")
	composer.reset_layout()
	check(copy.hud_layout.hp.visible and copy.hud_layout.hp.scale == 1.0, "reset restores visible default size")
	composer.queue_free(); await process_frame
	quit(1 if failures else 0)
