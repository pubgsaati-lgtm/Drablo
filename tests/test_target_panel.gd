extends SceneTree
var failures=0
func check(ok: bool,label: String):
	print(("PASS: " if ok else "FAIL: ")+label)
	if not ok: failures+=1
func _initialize(): call_deferred("run")
func run():
	if not ResourceLoader.exists("res://scenes/ui/target_panel.gd"):
		check(false,"target panel exists"); quit(1); return
	var state=load("res://systems/character/game_state.gd").new(); state.new_character("Target")
	var world=load("res://scenes/world/world.tscn").instantiate(); world.state=state; root.add_child(world)
	world.set_process(false); world.player.set_physics_process(false)
	for enemy in world.enemies: enemy.set_physics_process(false)
	var panel=load("res://scenes/ui/target_panel.gd").new(); root.add_child(panel)
	var enemy=world.enemies[0]; enemy.position=Vector2(100,0)
	panel.update_target(world,enemy.position,0,true)
	check(panel.target==enemy and panel.visible and panel.name_label.text.contains(enemy.definition.title),"hover selects real enemy name")
	var old=panel.displayed_hp; enemy.hp=enemy.max_health*.5
	panel.update_target(world,enemy.position,.02,true)
	check(panel.displayed_hp<old and panel.displayed_hp>enemy.hp,"health display interpolates actual damage")
	panel.update_target(world,enemy.position,2,true)
	check(absf(panel.displayed_hp-enemy.hp)<.01,"health display converges to real HP")
	enemy.definition=enemy.definition.duplicate(); enemy.definition.armor=12; enemy.definition.resistances={"fire":.25}
	panel.update_target(world,enemy.position,.1,true)
	check(panel.detail_label.text.contains("25%") and panel.detail_label.text.contains("12"),"panel shows actual armor and resistance")
	panel.update_target(world,enemy.position,.1,false)
	check(not panel.visible,"visibility setting hides target panel")
	enemy.dead=true; panel.update_target(world,enemy.position,.1,true)
	check(panel.target!=enemy,"dead target is released")
	var map=load("res://scenes/ui/world_map.gd").new(); map.world=world; root.add_child(map)
	check(map.region_title()==world.map_definition.data.title,"map title uses current region")
	var markers=map.current_markers(); var portals=markers.filter(func(m): return m.kind=="portal")
	check(portals.size()==world.map_definition.data.portals.size(),"map uses actual portal locations")
	world.transition_region("res://data/maps/ashwood.json",Vector2.ZERO)
	check(map.region_title()==world.map_definition.data.title and not map.current_markers().any(func(m): return m.title=="Mara"),"region transition replaces old landmarks")
	world.state.quest_flags.treasure_hunts={"ash_cache":{"discovered":true,"trap_triggered":false,"opened":false}}
	check(map.current_markers().any(func(m): return m.kind=="treasure"),"discovered treasure supplies map marker")
	var settings=load("res://systems/settings/settings_service.gd").new(); settings.path="user://target_settings.cfg"
	check(settings.set_value("enemy_info",false) and settings.save_settings()==OK,"enemy visibility saves")
	var restored=load("res://systems/settings/settings_service.gd").new(); restored.path=settings.path
	check(restored.load_settings()==OK and not restored.values.enemy_info,"enemy visibility survives reload")
	panel.queue_free(); map.queue_free(); world.queue_free(); await process_frame
	quit(1 if failures else 0)
