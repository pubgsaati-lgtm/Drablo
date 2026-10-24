extends SceneTree
func _initialize(): call_deferred('run')
func run():
 var main = load('res://scenes/main.tscn').instantiate(); root.add_child(main)
 await process_frame
 main.request_quit()
 if main.audio_director.music_player.playing or main.audio_director.rain_player.playing:
  push_error('FAIL: graceful exit stops audio'); quit(1); return
 print('PASS: graceful exit stops music and weather before shutdown')
