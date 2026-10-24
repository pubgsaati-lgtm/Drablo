extends SceneTree
func find_button(node:Node,text:String):
	if node is Button and node.text==text:return node
	for child in node.get_children():
		var result=find_button(child,text)
		if result!=null:return result
	return null
func _initialize():call_deferred("run")
func run():
	var main=load("res://scenes/main.tscn").instantiate();root.add_child(main);await process_frame
	main.state.new_character("Recovery");main.start_world();await process_frame
	var item=main.world.loot_generator.roll_item("ember_sword",10,4)
	var store=load("res://systems/loot/overflow_store.gd").new();store.configure(main.state)
	store.retain(item);main.menus.overflow_menu();await process_frame
	var button=find_button(main.ui,main.state.ITEMS[item.definition_id].title+" · Nadirlik 4")
	var ok=button!=null
	if button!=null:button.pressed.emit()
	ok=ok and main.state.bag.items.has(item.id) and main.state.quest_flags.overflow_loot.is_empty()
	print(("PASS: " if ok else "FAIL: ")+"actual overflow button claims unchanged UUID into bag")
	for voice in main.audio_director.voices:voice.stop()
	main.audio_director.music_player.stop();main.audio_director.rain_player.stop()
	await create_timer(.15).timeout
	main.queue_free();await process_frame;await create_timer(.15).timeout
	quit(0 if ok else 1)
