extends SceneTree
var failures:=0
func check(ok:bool,label:String):
	print(('PASS: ' if ok else 'FAIL: ')+label)
	if not ok: failures+=1
func _initialize():
	if not ResourceLoader.exists('res://systems/survival/portable_light.gd'):
		check(false,'portable light system exists'); quit(1); return
	var state=preload('res://systems/character/game_state.gd').new(); state.new_character('Light')
	var light=load('res://systems/survival/portable_light.gd').new(); light.configure(state)
	check(not light.toggle('torch') and light.energy()==0,'empty fuel cannot light')
	var torch=state.bag.add_item('torch',2)
	check(light.refuel('torch') and state.bag.items[torch].quantity==1,'torch refuel consumes exactly one item')
	check(light.toggle('torch') and light.energy()>0,'fueled torch produces light energy')
	light.tick(10,{'precipitation':0.0,'indoors':false,'snow':false})
	check(light.status().torch_fuel==290,'fuel decreases with elapsed time')
	light.tick(1,{'precipitation':1.0,'indoors':false,'snow':false})
	check(not light.status().lit and light.energy()==0,'unprotected rain extinguishes torch')
	light.toggle('torch'); light.tick(1,{'precipitation':1.0,'indoors':true,'snow':false})
	check(light.status().lit,'sheltered torch stays lit')
	state.bag.add_item('lantern'); var oil=state.bag.add_item('lamp_oil',2)
	check(light.refuel('lantern') and state.bag.items[oil].quantity==1,'lantern consumes one oil')
	check(light.toggle('lantern'),'switch to lantern')
	light.tick(5,{'precipitation':1.0,'indoors':false,'snow':false})
	check(light.status().lit and light.energy()>0,'lantern withstands rain')
	var encoded=JSON.parse_string(JSON.stringify(state.to_dict()))
	var restored=preload('res://systems/character/game_state.gd').new()
	check(restored.restore(encoded),'lighting flags save and restore')
	var second=load('res://systems/survival/portable_light.gd').new(); second.configure(restored)
	check(second.status().lantern_fuel==595 and second.status().lit,'restored fuel and lit state preserved')
	second.tick(600,{'precipitation':0.0})
	check(second.energy()==0 and not second.status().lit,'fuel depletion extinguishes light')
	var invalid=light.status().duplicate(true); invalid.torch_fuel=INF
	check(not light.validate(invalid),'nonfinite persisted fuel rejected')
	invalid=light.status().duplicate(true); invalid.lit='yes'
	check(not light.validate(invalid),'malformed lighting type rejected')
	state.bag.items[torch].locked=true
	var snapshot=light.status()
	check(not light.refuel('torch') and light.status()==snapshot and state.bag.items[torch].quantity==1,'locked fuel refused without loss')
	state.quest_flags.lighting.lantern_fuel=1800.0
	check(not light.refuel('lantern') and state.bag.items[oil].quantity==1,'full tank does not waste oil')
	for id in state.bag.items.keys():
		if state.bag.items[id].definition_id=='lantern': state.bag.items.erase(id)
	light.tick(1,{})
	check(not light.status().lit and light.energy()==0,'selling or transferring lantern extinguishes it')
	quit(1 if failures else 0)
