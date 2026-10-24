extends SceneTree
var failures := 0
func check(ok: bool, label: String) -> void:
	if ok: print("PASS: ",label)
	else: push_error("FAIL: " + label); failures += 1
func _initialize() -> void: call_deferred("run")
func run() -> void:
	var Data = load("res://addons/drablo_toolkit/survival_editor_data.gd")
	var data: Dictionary = Data.defaults(); data.id = "test_condition"
	check(Data.make_resource(data) != null, "editor produces valid runtime Resource")
	var invalid := data.duplicate(true); invalid.progression_rate = NAN
	check(Data.make_resource(invalid) == null, "editor rejects invalid progression")
	var result: Dictionary = Data.save(data,true,"user://condition_editor_test")
	check(result.ok, "editor saves actual condition resource")
	var definition = load(result.path)
	var model = load("res://systems/survival/survival_model.gd").new()
	model.catalog[definition.id] = definition
	check(model.apply_condition(definition.id) and model.status_labels()[0].title == data.title, "authored definition executes in actual runtime")
	var editor = load("res://addons/drablo_toolkit/survival_editor.gd").new()
	root.add_child(editor); await process_frame
	check(editor.fields.size() == Data.KEYS.size(), "editor has controls for every runtime property")
	editor.queue_free(); await process_frame
	quit(1 if failures else 0)
