extends SceneTree
var failures := 0
func check(ok: bool, label: String) -> void:
	if ok: print("PASS: ", label)
	else: push_error("FAIL: " + label); failures += 1
func _initialize() -> void:
	if not ResourceLoader.exists("res://systems/ai/enemy_definition.gd"):
		check(false,"enemy definition exists"); quit(1); return
	var guard = load("res://data/enemies/grave_guard.tres")
	var boss = load("res://data/enemies/crypt_warden.tres")
	check(guard.validate() and boss.validate(), "authored enemy resources validate")
	check(guard.hp == 65 and guard.damage == 9 and guard.speed == 80 and guard.aggro_range == 400 and guard.attack_range == 55 and guard.attack_cooldown == 1.25, "guard balance preserved")
	check(boss.boss and boss.hp == 360 and boss.damage == 13.5 and boss.speed == 65 and boss.phase2_threshold == 0.5, "boss balance preserved")
	var invalid = guard.duplicate(); invalid.hp = -1
	check(not invalid.validate(), "negative enemy health rejected")
	invalid = guard.duplicate(); invalid.speed = NAN
	check(not invalid.validate(), "nonfinite enemy stat rejected")
	var map = load("res://systems/world/map_definition.gd").new()
	check(map.load_map("res://data/maps/kulkapi.json"), "Kulkapi map loads")
	check(map.data.spawns.size() == 10 and map.data.props.size() == 15, "map contains nine guards boss three houses twelve graves")
	var before = map.data.duplicate(true)
	var bad = before.duplicate(true); bad.spawns[1].id = bad.spawns[0].id
	check(not map.validate(bad), "duplicate spawn ids rejected")
	bad = before.duplicate(true); bad.spawns[0].position = [999999,0]
	check(not map.validate(bad), "out of bounds spawn rejected")
	bad = before.duplicate(true); bad.spawns[0].definition = "res://other.gd"
	check(not map.validate(bad), "unrecognized enemy resource path rejected")
	check(not map.load_map("user://../../invalid.json") and map.data == before, "malformed map path rejected atomically")
	quit(1 if failures else 0)
