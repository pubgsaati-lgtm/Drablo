extends RefCounted
var world: Node2D
var npcs: Array = []
var containers: Array = []
func configure(arena: Node2D):
	world = arena
	npcs = world.map_definition.data.get("npcs",[])
	containers = world.map_definition.data.get("containers",[])
	var saved = world.region_record()
	for npc in npcs:
		if not saved.npcs.has(npc.id): saved.npcs[npc.id] = {"position":npc.home.duplicate(),"alert":0.0,"stolen":false}
	for container in containers:
		if not saved.containers.has(container.id): saved.containers[container.id] = {"unlocked":not container.locked,"disarmed":container.trap_damage <= 0,"opened":false,"revealed":not container.get("hidden",false)}
func npc_position(id: String) -> Vector2:
	var at: Array = world.region_record().npcs[id].position
	return Vector2(at[0],at[1])
func find_npc(id: String) -> Dictionary:
	for npc in npcs:
		if npc.id == id: return npc
	return {}
func find_container(id: String) -> Dictionary:
	for container in containers:
		if container.id == id: return container
	return {}
func working(npc: Dictionary) -> bool:
	return world.state.weather.hour >= npc.work_start and world.state.weather.hour < npc.work_end
func service_available(id: String) -> bool:
	var npc = find_npc(id)
	if npc.is_empty(): return false
	return working(npc) and world.region_record().npcs[id].alert <= 0 and npc_position(id).distance_to(Vector2(npc.work[0],npc.work[1])) < 40
func tick(delta: float):
	var saved = world.region_record()
	for npc in npcs:
		var state: Dictionary = saved.npcs[npc.id]
		state.alert = maxf(0,state.alert-delta)
		var target: Array = npc.work if working(npc) else npc.home
		var moved = npc_position(npc.id).move_toward(Vector2(target[0],target[1]),delta*55)
		state.position = [moved.x,moved.y]
	for container in containers:
		if world.player.position.distance_to(Vector2(container.position[0],container.position[1])) < 90: saved.containers[container.id].revealed = true
func nearest_npc(at: Vector2,radius: float) -> Dictionary:
	var result := {}
	for npc in npcs:
		var distance = at.distance_to(npc_position(npc.id))
		if distance < radius: result = npc; radius = distance
	return result
func nearest_container(at: Vector2,radius: float,flag: String = "") -> Dictionary:
	var result := {}
	for container in containers:
		var entry: Dictionary = world.region_record().containers[container.id]
		if entry.opened or (flag != "" and entry.get(flag,false)): continue
		var distance = at.distance_to(Vector2(container.position[0],container.position[1]))
		if distance < radius: result = container; radius = distance
	return result
func draw_nodes():
	var font = ThemeDB.fallback_font
	for npc in npcs:
		var at = npc_position(npc.id)
		world.draw_circle(at+Vector2(0,-24),8,Color("bba58c"))
		world.draw_line(at+Vector2(0,-16),at,Color("5c8492"),12)
		# Only nearby NPCs display interaction hints. Keep their labels short
		# to avoid painting text across the HUD and out of the screen.
		if world.player.position.distance_to(at)<235:
			world.draw_string(font,at+Vector2(-42,-40),npc.title,HORIZONTAL_ALIGNMENT_LEFT,125,12,Color("b7d3c8"))
			if world.player.position.distance_to(at)<110:
				world.draw_string(font,at+Vector2(-42,-54),"E · Konuş / Shift+E · Çal" if service_available(npc.id) else "Dinleniyor",HORIZONTAL_ALIGNMENT_LEFT,175,10,Color("a8a294"))
	for container in containers:
		var saved: Dictionary = world.region_record().containers[container.id]
		if not saved.revealed: continue
		var at = Vector2(container.position[0],container.position[1])
		world.draw_rect(Rect2(at-Vector2(12,8),Vector2(24,16)),Color("514b3c") if saved.opened else Color("a17d42"))
		world.draw_string(font,at+Vector2(-50,-20),"Açıldı" if saved.opened else ("E: kilidi aç" if not saved.unlocked else "E: sandığı aç"),HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color("dac591"))
