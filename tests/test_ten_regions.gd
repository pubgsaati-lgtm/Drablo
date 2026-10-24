extends SceneTree
var failures=0
func check(ok: bool,label: String):
	print(("PASS: " if ok else "FAIL: ")+label)
	if not ok: failures+=1
func _initialize(): call_deferred("run")
func run():
	var regions=["kulkapi","ashwood","mirefen","old_ruins","crypt_depths","cemetery","monastery","ruined_castle","frost_peak","deep_mine"]
	var maps={}
	for id in regions:
		var map=load("res://systems/world/map_definition.gd").new()
		check(map.load_map("res://data/maps/"+id+".json"),id+" map validates with real enemy resources")
		if not map.data.is_empty(): maps[id]=map.data
	if maps.size()!=10: quit(1); return
	check(maps.kulkapi.spawns.size()==10 and maps.kulkapi.props.size()==15,"legacy village population and props preserved")
	for id in regions.slice(5):
		var map: Dictionary=maps[id]
		check(map.spawns.size()>=6 and map.props.size()>=10 and map.walls.size()>=4,id+" has populated encounter layout")
		check(map.npcs.size()>0 and map.containers.size()>0 and map.terrain.size()>0,id+" has NPC service, treasure and authored ground")
		var variants={}
		for enemy in map.spawns: variants[enemy.definition]=true
		check(variants.size()>=2,id+" encounter has distinct enemy roles")
		check(load(map.spawns.back().definition).boss,id+" has an authored boss encounter")
		check(map.has_all(["biome","region_level","climate"]),id+" carries region climate and level")
	var seen={"kulkapi":true}; var queue=["kulkapi"]
	while not queue.is_empty():
		var id=queue.pop_front()
		for portal in maps[id].portals:
			if not portal.has("target_map"): continue
			var target=portal.target_map.get_file().get_basename()
			check(maps.has(target),id+" portal target exists: "+target)
			var reciprocal=false
			for back in maps[target].portals:
				if back.get("target_map","")=="res://data/maps/"+id+".json": reciprocal=true
			check(reciprocal,id+" has return path from "+target)
			if not seen.has(target): seen[target]=true; queue.append(target)
	check(seen.size()==10,"all ten regions reachable from village")
	var quests=JSON.parse_string(FileAccess.get_file_as_string("res://data/quests/chapter_one.json")).quests
	for id in regions.slice(5):
		check(quests.has("explore_"+id) and quests["explore_"+id].match==id,id+" has real exploration quest")
	quit(1 if failures else 0)
