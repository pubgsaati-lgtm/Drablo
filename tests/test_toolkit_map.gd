extends SceneTree
var failures := 0
func check(ok: bool,label: String):
	print(("PASS: " if ok else "FAIL: ") + label)
	if not ok: failures += 1
func _initialize():
	call_deferred("run")
func run():
	if not FileAccess.file_exists("res://addons/drablo_toolkit/map_document.gd"):
		check(false,"map document missing")
		quit(1)
		return
	var Document = load("res://addons/drablo_toolkit/map_document.gd")
	var doc = Document.new()
	var source = {"version":1,"id":"editor_test","title":"Test map","props":[],"spawns":[],"portals":[],"landmarks":[]}
	check(doc.load_data(source),"load valid map")
	check(doc.add_entry("props",{"id":"tree_0","kind":"tree","position":[10,20]}),"place actual prop")
	check(doc.move_entry("props",0,Vector2(90,80)),"move actual prop")
	check(doc.undo() and doc.data.props[0].position == [10,20],"undo drag restores coordinates")
	check(doc.redo() and doc.data.props[0].position == [90.0,80.0],"redo restores move")
	check(doc.remove_entry("props",0) and doc.data.props.is_empty(),"delete selection")
	check(doc.undo() and doc.data.props.size() == 1,"undo delete")
	var before = doc.data.duplicate(true)
	check(not doc.add_entry("props",{"id":"tree_0","kind":"tree","position":[0,0]}) and doc.data == before,"duplicate ids rejected atomically")
	check(not doc.move_entry("props",0,Vector2(2000,0)) and doc.data == before,"bounds rejected atomically")
	for malformed in [null,true,7,"map",[],{"version":1}]:
		check(not doc.load_data(malformed) and doc.data == before,"malformed map cannot replace document")
	var root_path = "user://toolkit-map-tests-" + str(Time.get_ticks_usec())
	check(doc.save_to(root_path,false).is_empty(),"save JSON map")
	check(not doc.save_to(root_path,false).is_empty(),"map collision requires overwrite")
	doc.move_entry("props",0,Vector2(50,60))
	check(doc.save_to(root_path,true).is_empty() and FileAccess.file_exists(root_path + "/editor_test.json.bak"),"overwrite map preserves original")
	var saved = JSON.parse_string(FileAccess.get_file_as_string(root_path + "/editor_test.json"))
	check(saved.props[0].position == [50.0,60.0],"disk map matches editor state")
	var Enemy = load("res://addons/drablo_toolkit/enemy_editor_data.gd")
	var enemy = Enemy.defaults()
	enemy.id = "editor_test_enemy"
	check(Enemy.validate(enemy).is_empty(),"valid enemy data")
	var bad = enemy.duplicate(true)
	bad.id = "../enemy"
	check(not Enemy.validate(bad).is_empty(),"enemy path traversal rejected")
	bad = enemy.duplicate(true)
	bad.hp = -1
	check(not Enemy.validate(bad).is_empty(),"negative health rejected")
	check(Enemy.save(enemy,false,root_path).ok,"save real enemy resource")
	check(not Enemy.save(enemy,false,root_path).ok,"enemy overwrite explicit")
	enemy.hp = 125
	check(Enemy.save(enemy,true,root_path).ok,"enemy overwrite succeeds")
	var resource = ResourceLoader.load(root_path + "/editor_test_enemy.tres","",ResourceLoader.CACHE_MODE_IGNORE)
	check(resource != null and resource.hp == 125,"enemy fields survive resource roundtrip")
	var canvas = load("res://addons/drablo_toolkit/map_canvas.gd").new()
	canvas.document = doc
	canvas.size = Vector2(600,420)
	root.add_child(canvas)
	await process_frame
	canvas.mode = "tree"
	var click = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	click.position = canvas.to_screen(Vector2(-500,-400))
	canvas._gui_input(click)
	check(doc.data.props.size() == 2 and doc.data.props[1].position == [-500.0,-400.0],"canvas click places real map prop")
	canvas.mode = "select"
	canvas._gui_input(click)
	var motion = InputEventMouseMotion.new()
	motion.position = canvas.to_screen(Vector2(-300,-200))
	canvas._gui_input(motion)
	click.pressed = false
	click.position = motion.position
	canvas._gui_input(click)
	check(doc.data.props[1].position == [-300.0,-200.0],"canvas drag commits coordinates")
	canvas.delete_selection()
	check(doc.data.props.size() == 1 and doc.undo() and doc.data.props.size() == 2,"canvas delete has working undo")
	canvas.queue_free()
	var map_panel = load("res://addons/drablo_toolkit/map_editor.gd").new()
	var enemy_panel = load("res://addons/drablo_toolkit/enemy_editor.gd").new()
	root.add_child(map_panel)
	root.add_child(enemy_panel)
	await process_frame
	check(map_panel.document.data.id + ".json" == map_panel.maps.get_item_text(map_panel.maps.selected) and enemy_panel.fields.has("loot_table"),"headless editor panels load runtime map and enemy form")
	map_panel.queue_free()
	enemy_panel.queue_free()
	await process_frame
	print("TOOLKIT_MAP_TESTS failures=",failures)
	quit(0 if failures == 0 else 1)
