extends SceneTree
# All referenced UI scripts must load without parse/type-inference errors.
var failures := 0
func check(value:bool,label:String) -> void:
	print(("PASS: " if value else "FAIL: ")+label)
	if not value: failures+=1
func _initialize() -> void:
	var paths := [
		"res://scenes/ui/expansion_menus.gd",
		"res://scenes/main.gd",
		"res://scenes/ui/icon_factory.gd",
		"res://scenes/ui/grid_bag.gd",
		"res://scenes/ui/world_map.gd",
		"res://scenes/ui/target_panel.gd",
		"res://systems/combat/projectile.gd",
		"res://systems/animation/character_visual.gd"
	]
	for script_path in paths:
		var script: Script = load(script_path)
		check(script != null and script.can_instantiate(),"loads UI/combat source: "+script_path)
	quit(1 if failures else 0)
