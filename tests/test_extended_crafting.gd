extends SceneTree
var failures:=0
func check(ok:bool,label:String):
	print(('PASS: ' if ok else 'FAIL: ')+label)
	if not ok: failures+=1
func _initialize():
	var state=preload('res://systems/character/game_state.gd').new(); state.new_character('Smith')
	var service=preload('res://systems/crafting/economy.gd').new(); service.configure(state)
	for recipe_id in ['forge_sword','forge_armor','combine_rune','tent','bedroll','sleeping_bag','healing_stew','vegetable_soup','brew_potion']:
		state.bag=preload('res://systems/inventory/grid_inventory.gd').new(state.definitions)
		var recipe=service.recipes[recipe_id]
		for id in recipe.inputs: state.bag.add_item(id,int(recipe.inputs[id]))
		var before=state.bag.serialize()
		service.fire_available=func():return false
		if recipe.get('requires_fire',false): check(not service.craft(recipe_id) and state.bag.serialize()==before,'fire gate preserves inputs '+recipe_id)
		service.fire_available=func():return true
		check(service.craft(recipe_id),'actual recipe crafts '+recipe_id)
		for id in recipe.outputs: check(service.count(id)==recipe.outputs[id],'recipe output quantity '+id)
	quit(1 if failures else 0)
