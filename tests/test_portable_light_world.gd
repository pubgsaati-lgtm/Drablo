extends SceneTree
var failures:=0
func check(ok:bool,label:String):
	print(('PASS: ' if ok else 'FAIL: ')+label)
	if not ok: failures+=1
func _initialize(): call_deferred('run')
func run():
	var state=preload('res://systems/character/game_state.gd').new(); state.new_character('World light')
	var world=load('res://scenes/world/world.tscn').instantiate(); world.state=state; root.add_child(world)
	world.set_process(false); world.player.set_physics_process(false)
	for enemy in world.enemies: enemy.set_physics_process(false)
	world.player.position=Vector2.ZERO; state.weather.set_weather('clear')
	state.bag.add_item('torch'); world.portable_light.refuel('torch'); world.portable_light.toggle('torch')
	world._process(0.25)
	check(world.player.handheld_light.energy>0 and world.portable_light.status().torch_fuel<300,'torch drives actual player PointLight energy and fuel')
	state.weather.set_weather('rain'); world._process(0.25)
	check(world.player.handheld_light.energy==0 and not world.portable_light.status().lit,'rain disables actual PointLight')
	state.bag.add_item('lantern'); state.bag.add_item('lamp_oil'); world.portable_light.refuel('lantern'); world.portable_light.toggle('lantern')
	world._process(0.25)
	check(world.player.handheld_light.energy>0,'actual lantern stays lit in rain')
	world.sync_loot(); var payload=JSON.parse_string(JSON.stringify(state.to_dict()))
	var fuel=world.portable_light.status().lantern_fuel
	world.free()
	var restored=preload('res://systems/character/game_state.gd').new()
	check(restored.restore(payload),'actual world light snapshot restores')
	var next=load('res://scenes/world/world.tscn').instantiate(); next.state=restored; root.add_child(next); next.set_process(false)
	next._process(0.25)
	check(next.player.handheld_light.energy>0 and next.portable_light.status().lantern_fuel<fuel,'new world uses persisted remaining fuel and light')
	var malformed=restored.to_dict(); malformed.quest_flags.lighting.lantern_fuel=-1
	check(not restored.restore(malformed),'state rejects malformed lighting persistence')
	next.free(); quit(1 if failures else 0)
