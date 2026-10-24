extends SceneTree
var failures=0
func check(ok:bool,label:String):
	print(("PASS: " if ok else "FAIL: ")+label)
	if not ok:failures+=1
func _initialize():call_deferred("run")
func run():
	if not ResourceLoader.exists("res://addons/drablo_toolkit/playtest_data.gd"):check(false,"playtest helper exists");quit(1);return
	var Data=load("res://addons/drablo_toolkit/playtest_data.gd")
	var request={"map":"kulkapi","class":"warrior","item":"iron_sword","enemy":"grave_guard","skill":"cleave","weather":"rain"}
	check(Data.validate(request).is_empty(),"valid saved content can be playtested")
	var bad=request.duplicate();bad.map="../save";check(not Data.validate(bad).is_empty(),"playtest rejects traversal")
	var runner=load("res://addons/drablo_toolkit/playtest_runner.gd").new();runner.request=request;root.add_child(runner);await process_frame
	check(runner.state!=null and runner.world!=null and runner.state.character_name=="Toolkit Test","playtest creates isolated fresh runtime")
	var item_found=false
	for instance in runner.state.bag.items.values():
		if instance.definition_id=="iron_sword":item_found=true
	check(item_found,"selected saved item enters actual inventory")
	var found=false
	for enemy in runner.world.enemies:
		if enemy.spawn_id=="toolkit_preview_enemy":found=true
	check(found,"selected enemy spawns with actual runtime AI")
	check(runner.label!=null and runner.state.skills.ranks.get("cleave",0)>0,"skill test initializes learned rank and playable HUD")
	var Enemy=load("res://addons/drablo_toolkit/enemy_editor_data.gd")
	check(not Enemy.archive("../grave_guard").ok,"enemy archive rejects traversal")
	check(not Enemy.archive("grave_guard").ok,"referenced runtime enemy cannot be archived")
	var temporary=Enemy.defaults();temporary.id="toolkit_archive_fixture"
	var saved=Enemy.save(temporary)
	check(saved.ok,"unused enemy fixture saved")
	if saved.ok:
		var archived=Enemy.archive(temporary.id)
		check(archived.ok and FileAccess.file_exists(archived.get("path","")) and not FileAccess.file_exists(saved.path),"unused enemy archived with original preserved")
		if archived.ok:DirAccess.remove_absolute(archived.path)
	var panel=load("res://addons/drablo_toolkit/playtest_panel.gd").new();root.add_child(panel)
	check(panel.fields.size()==6,"playtest dock form instantiates headlessly")
	panel.queue_free();runner.queue_free();await process_frame
	quit(1 if failures else 0)
