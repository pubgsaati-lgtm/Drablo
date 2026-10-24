extends SceneTree
var failures := 0
func check(ok: bool, label: String):
	print(("PASS: " if ok else "FAIL: ") + label)
	if not ok: failures += 1
func _initialize():
	if not FileAccess.file_exists("res://addons/drablo_toolkit/toolkit_data.gd"):
		check(false,"toolkit validation missing")
		quit(1)
		return
	var helper = load("res://addons/drablo_toolkit/toolkit_data.gd")
	var item = {"id":"test_blade", "title":"Test blade", "kind":"weapon", "rarity":2, "power":10, "width":1,"height":2,"max_stack":1,"slots":["main_hand"],"modifiers":{}}
	check(helper.validate_item(item).is_empty(), "valid item accepted")
	var percent_item = item.duplicate(true)
	percent_item.modifiers = {"percent":{"physical_damage":0.15}}
	check(helper.validate_item(percent_item).is_empty(), "runtime percent modifiers accepted")
	var bad = item.duplicate(true)
	bad.id = "../escape"
	check(not helper.validate_item(bad).is_empty(), "path traversal rejected")
	bad = item.duplicate(true)
	bad.width = 0
	check(not helper.validate_item(bad).is_empty(), "zero dimensions rejected")
	bad = item.duplicate(true)
	bad.modifiers = {"flat":{"strength":"bad"}}
	check(not helper.validate_item(bad).is_empty(), "malformed modifier rejected")
	var states = JSON.parse_string(FileAccess.get_file_as_string("res://data/weather/states.json"))
	check(helper.validate_weather(states).is_empty(), "runtime weather validated")
	for required in ["clear","rain","storm","fog","snow","blizzard","heatwave"]:
		var missing = states.duplicate(true)
		missing.erase(required)
		check(not helper.validate_weather(missing).is_empty(), "missing runtime weather rejected: " + required)
	for primitive in [null,true,7,3.5,"rain",[],{}]:
		check(not helper.validate_weather(primitive).is_empty(), "weather primitive rejected: " + str(primitive))
	for field in ["label","temperature","precipitation","wind","visibility"]:
		var malformed = states.duplicate(true)
		malformed.rain[field] = []
		check(not helper.validate_weather(malformed).is_empty(), "malformed weather field rejected: " + field)
	var original_weather = FileAccess.get_file_as_string("res://data/weather/states.json")
	check(not helper.save_weather("true").is_empty() and FileAccess.get_file_as_string("res://data/weather/states.json") == original_weather, "invalid weather save leaves original unchanged")
	states.clear.visibility = 2
	check(not helper.validate_weather(states).is_empty(), "invalid visibility rejected")
	var root_path = "user://toolkit-tests-" + str(Time.get_ticks_usec())
	var saved = helper.save_item(item, false, root_path)
	check(saved.ok, "save real resource")
	check(not helper.save_item(item, false, root_path).ok, "overwrite requires explicit permission")
	item.title = "Updated blade"
	check(helper.save_item(item,true,root_path).ok, "explicit overwrite saves")
	var resource = ResourceLoader.load(root_path + "/test_blade.tres", "", ResourceLoader.CACHE_MODE_IGNORE)
	check(resource.title == "Updated blade" and resource.power == 10 and resource.height == 2 and resource.slots == ["main_hand"], "saved resource loads actual fields")
	check(FileAccess.file_exists(root_path + "/test_blade.tres.bak"), "overwrite preserves original")
	check(helper.references_to("res://data/items/does_not_exist.tres", "unlikely_unique_test_id").is_empty(), "unused resource reference scan")
	check(not helper.references_to("res://data/items/potion.tres", "potion").is_empty(), "actual runtime item references detected")
	check(not helper.safe_delete("potion").ok and FileAccess.file_exists("res://data/items/potion.tres"), "referenced original cannot be deleted")
	check(not helper.safe_delete("../potion").ok, "delete path traversal rejected")
	item.id = "test_blade_copy"
	check(helper.save_item(item,false,root_path).ok and FileAccess.file_exists(root_path + "/test_blade.tres"), "duplicate retains original")
	var preview = helper.skill_preview("cleave",1)
	check(preview.title == "Yarma" and preview.effects[0].power == 1.5, "real skill catalog available")
	print("TOOLKIT_TESTS failures=",failures)
	quit(0 if failures == 0 else 1)
