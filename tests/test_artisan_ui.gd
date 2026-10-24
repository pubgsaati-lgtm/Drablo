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
	main.menus.trade_menu();await process_frame
	var button=find_button(main.ui,"İşleme / Rün / Soket")
	var ok=button!=null
	if button!=null:button.pressed.emit()
	await process_frame
	var back=find_button(main.ui,"Tüccara dön")
	ok=ok and back!=null and get_tree_paused()
	if back!=null:back.pressed.emit()
	ok=ok and find_button(main.ui,"İşleme / Rün / Soket")!=null
	print(("PASS: " if ok else "FAIL: ")+"actual shop opens artisan and returns to shop")
	for voice in main.audio_director.voices:voice.stop()
	main.audio_director.music_player.stop();main.audio_director.rain_player.stop()
	await create_timer(.15).timeout
	main.queue_free();await process_frame;await create_timer(.15).timeout
	quit(0 if ok else 1)

func get_tree_paused() -> bool:return paused
