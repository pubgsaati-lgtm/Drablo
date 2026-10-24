extends SceneTree
var failures := 0
func check(ok: bool, label: String) -> void:
	if ok: print("PASS: ", label)
	else: push_error("FAIL: " + label); failures += 1
func _initialize() -> void:
	var S = load("res://systems/survival/survival_model.gd")
	var s = S.new()
	if not s.has_method("status_labels"):
		check(false,"condition system API exists"); quit(1); return
	s.tick(1800,{"temperature":-15,"precipitation":1,"wind":1})
	check(s.conditions.has("cold") and s.conditions.has("flu"), "sustained cold progresses to cold and flu conditions")
	check(not s.modifiers().is_empty() and not s.status_labels().is_empty(), "conditions expose real stat modifiers and Turkish labels")
	var infected = S.new(); infected.injury = 60
	var effects = infected.tick(240,{"indoors":true})
	check(infected.conditions.has("infection") and effects.damage > 0, "untreated injury develops damaging infection")
	var sick = S.new(); sick.drink(20,false)
	check(sick.conditions.has("food_poisoning"), "dirty water triggers food poisoning")
	var severity: float = sick.conditions.food_poisoning.severity
	sick.tick(30,{})
	check(sick.conditions.food_poisoning.severity > severity, "untreated poisoning progresses")
	sick.treat("medicine")
	check(not sick.conditions.has("food_poisoning"), "matching medicine cures early poisoning")
	var tired = S.new(); tired.fatigue = 95; tired.tick(90,{})
	check(tired.conditions.has("exhaustion"), "sustained fatigue triggers exhaustion")
	tired.rest(1200,{"indoors":true})
	check(not tired.conditions.has("exhaustion"), "safe sleep recovers exhaustion")
	var copy = S.new()
	check(copy.restore(s.serialize()) and copy.serialize() == s.serialize(), "condition timers severity exposure roundtrip")
	var old = s.serialize(); old.erase("conditions"); old.erase("condition_exposure")
	check(copy.restore(old) and copy.conditions.is_empty(), "legacy survival save remains loadable")
	var bad = s.serialize(); bad.conditions.cold.severity = NAN
	check(not copy.restore(bad), "invalid condition state rejected")
	var state = load("res://systems/character/game_state.gd").new(); state.new_character("Sick")
	var baseline: float = state.stats().max_stamina
	state.survival.drink(20,false)
	check(state.stats().max_stamina < baseline, "condition modifiers reach actual character stats")
	var timed = S.new()
	timed.catalog.food_poisoning = timed.catalog.food_poisoning.duplicate()
	timed.catalog.food_poisoning.duration = 2.0
	timed.drink(10,false)
	timed.tick(3,{})
	check(not timed.conditions.has("food_poisoning"), "condition expires after authored duration")
	var wrong = S.new(); wrong.drink(10,false)
	wrong.treat("bandage")
	check(wrong.conditions.has("food_poisoning"), "unrelated bandage does not cure poisoning")
	quit(1 if failures else 0)
