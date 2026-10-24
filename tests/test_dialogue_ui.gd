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
	var npc=main.world.map_definition.data.npcs[0]
	main.world.region_record().npcs[npc.id].position=npc.work.duplicate()
	main.world.player.position=main.world.living.npc_position(npc.id)
	main.state.weather.hour=12
	main.world.interact_living();await process_frame
	var button=find_button(main.ui,"Köyü koruyacağıma yemin ederim.")
	var ok=button!=null
	if button!=null:button.pressed.emit()
	ok=ok and main.state.quest_flags.get("dialogue",{}).get("branch","")=="guardian" and main.world.economy.count("old_map")==1
	print(("PASS: " if ok else "FAIL: ")+"actual dialogue choice grants map and persists oath")
	for voice in main.audio_director.voices:voice.stop()
	main.audio_director.music_player.stop();main.audio_director.rain_player.stop()
	await create_timer(.15).timeout
	main.queue_free();await process_frame;await create_timer(.15).timeout
	quit(0 if ok else 1)
