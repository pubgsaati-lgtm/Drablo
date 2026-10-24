extends SceneTree
var failures=0
func check(ok: bool,label: String):
	print(("PASS: " if ok else "FAIL: ")+label)
	if not ok: failures+=1
func _initialize(): call_deferred("run")
func run():
	var state=load("res://systems/character/game_state.gd").new(); state.new_character("Audio")
	var audio=load("res://systems/audio/audio_director.gd").new(); root.add_child(audio)
	var world=load("res://scenes/world/world.tscn").instantiate(); world.state=state; world.audio=audio; root.add_child(world)
	await process_frame
	world.set_process(false); world.player.set_physics_process(false)
	for enemy in world.enemies: enemy.set_physics_process(false)
	check(audio.current_theme=="village","world selects village arrangement")
	state.weather.state="snow"; check(world.surface_at(Vector2.ZERO)=="snow","snow changes walking surface")
	world.indoors=true; check(world.surface_at(Vector2.ZERO)=="stone","shelter overrides snow surface")
	world.indoors=false; state.weather.state="rain"; check(world.surface_at(Vector2.ZERO)=="mud","rain changes outdoor step")
	world.spawn_drop("iron_sword",Vector2.ZERO)
	var drop=world.drops.back()
	state.quest_flags.loot_filter={"minimum":4,"own_class":false}
	check(not world.loot_visible(drop) and world.loot_visible(drop,true),"Alt reveals loot below filter threshold")
	state.quest_flags.loot_filter={"minimum":0,"own_class":true}; state.class_id="mage"
	check(not world.loot_visible(drop),"caster filter hides melee sword")
	state.class_id="warrior"; check(world.loot_visible(drop),"melee class retains sword")
	world.player.position=Vector2.ZERO; var count=state.bag.items.size(); state.quest_flags.loot_filter.minimum=4
	world.interact(); check(state.bag.items.size()==count,"hidden loot cannot be picked up normally")
	world.player.skill_runtime.apply_effect({"type":"shield","power":20.0,"duration":8.0})
	world.player.skill_runtime.apply_effect({"type":"trap","power":1.0,"radius":50.0,"duration":10.0,"status":"poison"})
	world.sync_loot()
	check(state.quest_flags.combat.traps.size()==1 and state.quest_flags.combat.shield.amount==20,"world save sync captures live combat effects")
	check(world.transition_region("res://data/maps/ashwood.json",Vector2(-1300,0)) and audio.current_theme=="forest","connected forest selects its score")
	check(world.player.shield==20 and world.player.skill_runtime.traps.is_empty(),"region travel preserves personal shield without teleporting traps")
	world.queue_free()
	for voice in audio.voices: voice.stop()
	audio.rain_player.stop(); audio.music_player.stop()
	await create_timer(.15).timeout
	audio.queue_free(); await process_frame; await create_timer(.15).timeout
	quit(1 if failures else 0)
