extends RefCounted
const GEAR=['tent','bedroll','sleeping_bag']
var world
var state
func configure(arena) -> void: world=arena; state=world.state
static func validate(data: Variant) -> bool:
	if not data is Dictionary or not data.get('region') is String or not data.get('position') is Array or data.position.size()!=2 or not data.get('equipment') is Dictionary: return false
	if not data.region.is_valid_identifier() or data.region.length()>64: return false
	for n in data.position:
		if not (n is float or n is int) or not is_finite(float(n)) or absf(n)>1700: return false
	if absf(data.position[1])>1100 or data.equipment.size()>3: return false
	var shapes={}; var items: Array=[]
	for kind in data.equipment:
		if not kind in GEAR or not data.equipment[kind] is Dictionary: return false
		var item=data.equipment[kind]
		if item.get('definition_id')!=kind or item.get('quantity')!=1: return false
		var definition=load('res://data/items/'+kind+'.tres')
		shapes[kind]=preload('res://systems/character/class_registry.gd').item_shape(definition)
		var grid=preload('res://systems/inventory/grid_inventory.gd').new(shapes)
		if not grid.restore({'version':1,'width':10,'height':4,'items':[item]}): return false
		if items.has(item.id): return false
		items.append(item.id)
	return true
func record() -> Dictionary: return state.quest_flags.get('camp_gear',{})
func current() -> bool: return record().get('region','')==world.map_definition.data.id
func sheltered(at: Vector2) -> bool:
	var data=record()
	return current() and data.equipment.has('tent') and at.distance_to(Vector2(data.position[0],data.position[1]))<=100
func near() -> bool:
	return current() and world.player.position.distance_to(Vector2(record().position[0],record().position[1]))<=100
func deploy(kind: String) -> bool:
	if not kind in GEAR or world.player.dead: return false
	var data=record().duplicate(true)
	if not data.is_empty() and (not near() or data.equipment.has(kind)): return false
	for id in state.bag.items:
		var item=state.bag.items[id]
		if item.definition_id!=kind or item.locked or item.location!='bag': continue
		if data.is_empty(): data={'region':world.map_definition.data.id,'position':[clampf(world.player.position.x,-1700,1700),clampf(world.player.position.y,-1100,1100)],'equipment':{}}
		var instance=item.duplicate(true); instance.x=0; instance.y=0
		data.equipment[kind]=instance; state.bag.items.erase(id)
		state.quest_flags.camp_gear=data; world.queue_redraw(); state.changed.emit(); return true
	return false
func pack(kind: String) -> bool:
	if not near() or not record().equipment.has(kind): return false
	var instance=state.normalized_instance(record().equipment[kind])
	if instance.is_empty() or state.bag.items.has(instance.id) or state.stash.items.has(instance.id): return false
	var room: Vector2i=state.bag._space(instance)
	if room.x<0: return false
	instance.x=room.x; instance.y=room.y; state.bag.items[instance.id]=instance
	record().equipment.erase(kind)
	if record().equipment.is_empty(): state.quest_flags.erase('camp_gear')
	world.queue_redraw(); state.changed.emit(); return true
func rest(action: String) -> bool:
	if not action in ['sit','lie','rest','sleep'] or world.player.dead: return false
	for status in ['poison','burn']:
		if world.player.statuses.has(status):
			world.notice.emit('Hasar etkisi devam ederken dinlenemezsin.'); return false
	for enemy in world.enemies:
		if not enemy.dead and enemy.position.distance_to(world.player.position)<300:
			world.notice.emit('Yakında düşman var; dinlenmek güvenli değil.'); return false
	var bed=near() and (record().equipment.has('bedroll') or record().equipment.has('sleeping_bag'))
	if action in ['lie','sleep'] and not bed:
		world.notice.emit('Yatak veya uyku tulumu kurmalısın.'); return false
	var context=preload('res://systems/world/map_weather.gd').exposure(world.map_definition.data,world.player.position,state.weather,world.indoors or sheltered(world.player.position))
	context.indoors=bool(context.indoors) or sheltered(world.player.position)
	context.fire=1.0 if world.near_fire() else 0.0
	context.insulation=0.8 if near() and record().equipment.has('sleeping_bag') else 0.2
	var seconds: float={'sit':15.0,'lie':30.0,'rest':60.0,'sleep':120.0}[action]
	var exposed=action=='sleep' and not context.indoors
	if exposed: seconds=60; state.survival.injury=minf(100,state.survival.injury+3)
	world.player.play_animation('sit' if action=='rest' else action,2.0)
	var result=state.survival.rest(seconds,context)
	state.weather.tick(seconds); state.party.tick_needs(seconds); state.skills.tick(seconds)
	if world.player.skill_runtime!=null: world.player.skill_runtime.advance_rest_time(seconds)
	preload('res://systems/survival/food_system.gd').tick_world(world,seconds)
	preload('res://systems/party/corpse_decay.gd').tick(state,seconds)
	if state.party.tick_minions(seconds): world.refresh_companions()
	world.portable_light.tick(seconds,context)
	state.camp.fuel=maxf(0,state.camp.fuel-seconds)
	if result.damage>0: world.player.take_damage(result.damage,Vector2.ZERO,'true')
	if not world.player.dead:
		state.hp=minf(state.max_hp(),state.hp+seconds*0.1); world.player.hp=state.hp
	state.changed.emit()
	world.notice.emit('Açık kamp huzursuzdu; erken uyandın ve incindin.' if exposed else 'Dinlendin; zaman geçti ve ihtiyaçların değişti.')
	return true
func draw(canvas: Node2D) -> void:
	if not current(): return
	var data=record(); var at=Vector2(data.position[0],data.position[1])
	if data.equipment.has('tent'):
		canvas.draw_colored_polygon(PackedVector2Array([at+Vector2(-60,20),at+Vector2(0,-65),at+Vector2(60,20)]),Color(0.36,0.25,0.16))
		canvas.draw_line(at+Vector2(0,-55),at+Vector2(0,20),Color(0.12,0.08,0.05),5)
	if data.equipment.has('bedroll') or data.equipment.has('sleeping_bag'):
		canvas.draw_rect(Rect2(at+Vector2(-24,25),Vector2(48,22)),Color(0.3,0.4,0.27))
