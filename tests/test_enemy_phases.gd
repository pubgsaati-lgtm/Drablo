extends SceneTree
var failures=0
func check(ok: bool,label: String):
	print(("PASS: " if ok else "FAIL: ")+label)
	if not ok: failures+=1
func _initialize(): call_deferred("run")
func run():
	var Definition=load("res://systems/ai/enemy_definition.gd")
	var enemy=Definition.new()
	check(enemy.has_method("combat_profile"),"enemy phase profile API exists")
	if not enemy.has_method("combat_profile"): quit(1); return
	enemy.boss=true
	check(enemy.combat_profile(1).phase==1 and enemy.combat_profile(.2).damage>enemy.damage,"legacy bosses retain enrage damage")
	enemy.phases=[{"hp_below":0.7,"behavior":"caster","damage_multiplier":1.5,"attack_element":"fire"},{"hp_below":0.3,"behavior":"charger","speed_multiplier":1.4,"special_cooldown":1.8}]
	check(enemy.validate(),"ordered authored phases validate")
	check(enemy.combat_profile(.7).behavior=="caster" and enemy.combat_profile(.7).damage==enemy.damage*1.5,"threshold selects authored caster phase")
	check(enemy.combat_profile(.2).phase==3 and enemy.combat_profile(.2).speed==enemy.speed*1.4,"lowest threshold selects third phase")
	enemy.phases[1].hp_below=.8; check(not enemy.validate(),"out of order phase thresholds rejected"); enemy.phases[1].hp_below=.3
	enemy.phases[0].damage_multiplier=INF; check(not enemy.validate(),"nonfinite phase multiplier rejected"); enemy.phases[0].damage_multiplier=1.5
	enemy.phases[0].unsupported=2; check(not enemy.validate(),"unsupported phase keys rejected"); enemy.phases[0].erase("unsupported")
	var Tactics=load("res://systems/ai/enemy_tactics.gd")
	enemy.ai={"leash_range":500.0,"retreat_below":.2,"preferred_range":120.0,"help_radius":200.0}
	check(enemy.validate(),"authored tactical constraints validate")
	check(Tactics.decide(enemy,Vector2(600,0),Vector2.ZERO,Vector2(700,0),1).mode=="return","leash returns enemy home")
	var fleeing=Tactics.decide(enemy,Vector2.ZERO,Vector2.ZERO,Vector2(50,0),.1)
	check(fleeing.mode=="flee" and fleeing.direction.x<0,"injured enemy retreats away from target")
	check(Tactics.decide(enemy,Vector2.ZERO,Vector2.ZERO,Vector2(50,0),1).mode=="kite","ranged preferred distance retreats from close attacker")
	check(Tactics.decide(enemy,Vector2.ZERO,Vector2.ZERO,Vector2(400,0),1).mode=="approach","far target is pursued")
	var Editor=load("res://addons/drablo_toolkit/enemy_editor_data.gd")
	var data=Editor.from_resource(enemy)
	check(data.has_all(["phases","ai"]) and Editor.validate(data).is_empty(),"editor preserves phase and AI configuration")
	data.id="phase_test"; var saved=Editor.save(data,true,"user://enemy_phase_tests")
	var reloaded=load(saved.path) if saved.ok else null
	check(reloaded!=null and reloaded.phases.size()==2 and reloaded.combat_profile(.2).phase==3,"editor resource roundtrip preserves real phases")
	var broken=data.duplicate(true); broken.ai="bad"
	check(not Editor.validate(broken).is_empty(),"malformed AI primitive rejected safely")
	quit(1 if failures else 0)
