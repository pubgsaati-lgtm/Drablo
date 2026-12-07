extends SceneTree
var failures: Array[String] = []
func check(condition: bool, message: String) -> void:
    if not condition: failures.append(message)
func _initialize() -> void:
    call_deferred("run")
func run() -> void:
    if not ResourceLoader.exists("res://scenes/empty_house.tscn"):
        print("FAIL: playable empty house scene is missing")
        quit(1)
        return
    var world = load("res://scenes/empty_house.tscn").instantiate()
    root.add_child(world)
    await physics_frame
    await physics_frame
    var player = world.get_node("Player")
    player.set_physics_process(false)
    var manager = world.get_node("Interactions")
    check(manager.entries.size()==10,"Expected 9 hinged doors + garage")
    var model = world.get_node("House")
    var glass_count := 0
    for mesh in model.find_children("*","MeshInstance3D",true,false):
        check(mesh.get_meta("drablo_role","") != "furniture","Furniture exported into empty house")
        if str(mesh.name).begins_with("Cam_"):
            glass_count+=1
            var mat=mesh.get_active_material(0)
            check(mat.transparency!=0 and mat.albedo_color.a<0.3,"Glass is opaque")
    check(glass_count==18,"Expected 18 clear window panes")
    # Cast through each real leaf before/after its animated E-key action.
    for idx in manager.entries.size():
        var entry=manager.entries[idx]
        var leaf=null
        for mesh in entry.meshes:
            var material=mesh.get_active_material(0)
            if str(entry.node.name)=="Garaj_Kapisi_Kok" or (material!=null and "Door_Mat" in material.resource_name):
                leaf=mesh
                break
        check(leaf!=null,"Missing leaf for "+str(entry.node.name))
        if leaf==null:continue
        var box: AABB=leaf.global_transform*leaf.get_aabb()
        var normal=Vector3.FORWARD if box.size.x>box.size.z else Vector3.RIGHT
        var center=box.get_center()
        center.y=box.position.y+1.5
        player.global_position=center+normal*0.85-Vector3(0,0.65,0)
        player.get_node("Camera3D").look_at(center)
        await physics_frame
        check(manager.find_target()==idx,"Near door must be targeted: "+str(entry.node.name))
        var key=InputEventKey.new();key.physical_keycode=KEY_E;key.keycode=KEY_E;key.pressed=true
        root.push_input(key)
        manager.advance(3.0)
        await physics_frame
        await physics_frame
        check(entry.on,"E should open "+str(entry.node.name))
        var query=PhysicsRayQueryParameters3D.create(center+normal*.35,center-normal*.35)
        query.exclude=[player.get_rid()]
        check(world.get_world_3d().direct_space_state.intersect_ray(query).is_empty(),"Open passage blocked: "+str(entry.node.name))
        manager.activate(idx);manager.advance(3.0)
        await physics_frame
        await physics_frame
        check(not world.get_world_3d().direct_space_state.intersect_ray(query).is_empty(),"Closed leaf has no collision")
        player.global_position=center+normal*3.0-Vector3(0,.65,0)
        check(manager.find_target()!=idx,"Door reachable from too far away")
    # Adjacent room/garage doors must both be usable while open.
    var door2=model.find_child("Kapi_02_Mentese",true,false)
    var door3=model.find_child("Kapi_03_Mentese",true,false)
    manager.set_open(door2,true);manager.set_open(door3,true);manager.advance(3.0)
    await physics_frame
    player.global_position=Vector3(2.73,.94,-6.35)
    player.rotation=Vector3.ZERO
    player.velocity=Vector3.ZERO
    for frame in 180:
        player.move_player(Vector2(0,-1),false,false,1.0/60.0)
        await physics_frame
    check(player.global_position.z < -8.05,"Adjacent doors obstruct room passage: "+str(player.global_position))
    player.global_position=Vector3(2.95,.94,-8.22)
    player.velocity=Vector3.ZERO
    for frame in 120:
        player.move_player(Vector2(1,0),false,false,1.0/60.0)
        await physics_frame
    check(player.global_position.x > 4.4,"Adjacent doors obstruct garage passage: "+str(player.global_position))
    manager.set_open(door2,false);manager.set_open(door3,false);manager.advance(3.0)
    var garage=model.find_child("Garaj_Kapisi_Kok",true,false)
    manager.set_open(garage,true);manager.advance(3.0)
    await physics_frame
    for mesh in manager.entry_for(garage).meshes:
        var open_box: AABB=mesh.global_transform*mesh.get_aabb()
        check(open_box.end.y < 2.8,"Raised garage panel protrudes through roof")
    manager.set_open(garage,false);manager.advance(3.0)
    # Real controller move_and_slide must climb and descend without jumping.
    player.global_position=Vector3(-2.45,.94,-3.0)
    player.rotation=Vector3.ZERO
    player.get_node("Camera3D").rotation=Vector3.ZERO
    player.velocity=Vector3.ZERO
    for frame in 520:
        player.move_player(Vector2(0,-1),false,false,1.0/60.0)
        await physics_frame
    check(player.global_position.y>3.7 and player.global_position.z < -7.8,"Stair ascent failed: "+str(player.global_position))
    for frame in 520:
        player.move_player(Vector2(0,1),false,false,1.0/60.0)
        await physics_frame
    check(player.global_position.y<1.1 and player.global_position.z > -3.3,"Stair descent failed: "+str(player.global_position))
    player.global_position=world.SPAWN
    player.velocity=Vector3.ZERO
    for frame in 90:
        player.move_player(Vector2.ZERO,false,false,1.0/60.0)
        await physics_frame
    check(player.is_on_floor() and player.global_position.y>0.5,"Spawn falls through ground")
    print("EMPTY_HOUSE_QA failures=",failures.size()," doors=",manager.entries.size()," glass=",glass_count)
    for message in failures:print("FAIL: ",message)
    world.queue_free()
    await process_frame
    quit(0 if failures.is_empty() else 1)
