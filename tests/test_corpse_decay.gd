extends SceneTree
var failures:=0
func check(ok:bool,label:String):
	print(('PASS: ' if ok else 'FAIL: ')+label)
	if not ok: failures+=1
func _initialize(): call_deferred('run')
func run():
	if not ResourceLoader.exists('res://systems/party/corpse_decay.gd'):
		check(false,'corpse decay model exists'); quit(1); return
	var decay=load('res://systems/party/corpse_decay.gd')
	var state=preload('res://systems/character/game_state.gd').new(); state.new_character('Decay','necromancer')
	check(decay.usable(state,'old_save_corpse'),'legacy untracked corpse remains compatible')
	decay.register(state,'mage_corpse','mage')
	check(decay.summon_kind(state,'mage_corpse','skeleton_mage')=='skeleton_mage','fresh mage retains summon type')
	decay.tick(state,650)
	check(decay.usable(state,'mage_corpse') and decay.summon_kind(state,'mage_corpse','skeleton_mage')=='skeleton','decayed mage becomes ordinary skeleton')
	var data=JSON.parse_string(JSON.stringify(state.quest_flags.corpse_decay))
	check(decay.validate(data) and data.mage_corpse.age==650,'corpse age survives JSON')
	decay.tick(state,1200)
	check(not decay.usable(state,'mage_corpse'),'dust corpse no longer usable')
	var invalid=data.duplicate(true); invalid.mage_corpse.age=INF
	check(not decay.validate(invalid),'nonfinite corpse age rejected')
	var world=load('res://scenes/world/world.tscn').instantiate(); world.state=state; root.add_child(world); world.set_process(false)
	var corpse=world.enemies[0]; corpse.definition=corpse.definition.duplicate(true); corpse.definition.corpse_kind='mage'; corpse.dead=true; corpse.position=world.player.position
	decay.register(state,corpse.spawn_id,'mage')
	check(world.player.skill_runtime.available_corpses().has(corpse),'fresh actual corpse available to skills')
	decay.tick(state,1800)
	check(not world.player.skill_runtime.available_corpses().has(corpse),'dust actual corpse excluded from skill preflight')
	world.free(); quit(1 if failures else 0)
