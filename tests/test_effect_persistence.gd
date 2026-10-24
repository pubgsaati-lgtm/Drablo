extends SceneTree
var failures:=0
func check(ok:bool,label:String)->void:
	print(("PASS: " if ok else "FAIL: ")+label)
	if not ok: failures+=1
func _initialize()->void: call_deferred("run")
func run()->void:
	var state=preload("res://systems/character/game_state.gd").new(); state.new_character("Effects","mage")
	var world=load("res://scenes/world/world.tscn").instantiate(); world.state=state; root.add_child(world)
	world.set_process(false); world.set_physics_process(false)
	var runtime=world.player.skill_runtime; runtime.set_physics_process(false)
	if not runtime.has_method("serialize_effects"):
		check(false,"runtime effects persistence exists"); world.free(); quit(1); return
	runtime.apply_effect({"type":"buff","duration":8.0,"modifiers":{"flat":{"armor":12.0}}})
	runtime.apply_effect({"type":"shield","power":35.0,"duration":7.0})
	runtime.apply_effect({"type":"stealth","power":0.6,"duration":6.0})
	runtime.apply_effect({"type":"form","form":"wolf","duration":9.0,"modifiers":{"percent":{"movement_speed":0.2}}})
	runtime.apply_effect({"type":"trap","power":1.0,"radius":50.0,"duration":10.0,"status":"poison"})
	runtime.apply_effect({"type":"zone","radius":100.0,"duration":10.0,"interval":1.0,"pulse":[{"type":"heal","power":3.0}]})
	runtime.apply_effect({"type":"ward","power":0.5,"duration":8.0,"radius":100.0})
	world.enemies[0].statuses={"poison":{"remaining":4.0,"power":2.0}}
	world.player.statuses={"freeze":{"remaining":3.0,"power":0.4}}
	runtime.periodic.append({"type":"bleed","target":weakref(world.enemies[0]),"remaining":5.0,"until_tick":0.4,"interval":1.0,"effect":{"type":"bleed","power":0.2,"radius":80.0,"duration":5.0}})
	state.skills.resources.spirit=32.0
	var payload:Dictionary=JSON.parse_string(JSON.stringify(runtime.serialize_effects()))
	check(load("res://systems/skills/effect_snapshot.gd").validate(payload),"JSON effect snapshot validates")
	check(runtime.restore_effects(payload),"all active effects restore atomically")
	check(runtime.stealthed and runtime.form_id=="wolf" and world.player.shield==35 and runtime.buffs.size()==2,"stealth form shield buffs preserved")
	check(runtime.traps.size()==1 and runtime.archetype.zones.size()==1 and runtime.archetype.wards.size()==1,"trap zone ward preserved")
	check(runtime.periodic.size()==1 and runtime.periodic[0].target.get_ref()==world.enemies[0],"periodic target resolved by spawn ID")
	check(world.enemies[0].statuses.has("poison") and world.player.statuses.has("freeze") and state.skills.resources.spirit==32,"statuses and resources preserved")
	var before:Dictionary=runtime.serialize_effects()
	var malformed=payload.duplicate(true); malformed.shield.amount=-5
	check(not runtime.restore_effects(malformed) and runtime.serialize_effects()==before,"malformed effect restore is atomic")
	malformed=payload.duplicate(true); malformed.traps[0].at=[INF,0]
	check(not runtime.restore_effects(malformed),"nonfinite trap location rejected")
	runtime._physics_process(12.0)
	check(runtime.buffs.is_empty() and runtime.traps.is_empty() and not runtime.stealthed and runtime.form_id=="" and world.player.shield==0,"restored timers expire rather than reset")
	world.free(); quit(1 if failures else 0)
