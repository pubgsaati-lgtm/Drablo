extends Node2D
## Swept point projectile. pierce is the number of EXTRA bodies after the first.
## elemental power is damage per second; freeze power is fractional slow.
signal impacted(at: Vector2, target: Node)
var world: Node2D
var source: Node2D
var direction := Vector2.RIGHT
var damage := 0.0
var speed := 0.0
var remaining_range := 0.0
var options: Dictionary = {}
var exclusions: Array[RID] = []
var struck: Dictionary = {}
var remaining_hits := 1
var active := false
var artwork: Texture2D

func initialize(arena: Node2D, caster: Node2D, heading: Vector2, amount: float, velocity: float, distance: float, settings: Dictionary = {}) -> bool:
	if not is_instance_valid(arena) or not is_instance_valid(caster) or not heading.is_finite() or heading.is_zero_approx(): return false
	if not is_finite(amount) or not is_finite(velocity) or not is_finite(distance) or amount < 0 or velocity <= 0 or distance <= 0: return false
	world = arena
	source = caster
	direction = heading.normalized()
	damage = amount
	speed = velocity
	remaining_range = distance
	options = settings.duplicate(true)
	if not str(options.get("texture", "")).is_empty(): artwork = load(options.texture)
	remaining_hits = 1 + clampi(int(options.get("pierce",0)),0,32)
	exclusions.clear()
	struck.clear()
	if source is CollisionObject2D: exclusions.append(source.get_rid())
	global_position = source.global_position
	rotation = direction.angle()
	active = true
	queue_redraw()
	return true

func is_target(body: Object) -> bool:
	if body == source or not body is Node2D or not body.has_method("take_damage"): return false
	if body.get("dead") == true: return false
	if source.get("is_player") == true:
		var enemies = world.get("enemies")
		return enemies is Array and enemies.has(body)
	var allies = world.get("companions")
	return body == world.get("player") or (allies is Array and allies.has(body))

func hit_target(target: Node2D) -> void:
	var id := target.get_instance_id()
	if struck.has(id): return
	struck[id] = true
	var before = target.get("hp")
	var element: String = str(options.get("element","physical"))
	var model_for_attack = source.get("state")
	if target.has_method("take_attack_damage") and model_for_attack != null and model_for_attack.has_method("stats"):
		target.take_attack_damage(damage,direction,element,model_for_attack.stats().get("armor_penetration",0))
	elif target.has_method("take_elemental_damage"):
		target.take_elemental_damage(damage,direction,element)
	else:
		target.take_damage(damage,direction)
	var after = target.get("hp")
	var numeric_hp := (before is float or before is int) and (after is float or after is int)
	var delivered := not numeric_hp or float(after) < float(before)
	if numeric_hp and source.has_method("on_damage_dealt"): source.on_damage_dealt(maxf(0, float(before) - float(after)))
	if numeric_hp and source.has_method('on_item_hit'): source.on_item_hit(target,maxf(0,float(before)-float(after)))
	var statuses = target.get("statuses")
	var effect: String = {"fire":"burn","poison":"poison","cold":"freeze","ice":"freeze","lightning":"shock"}.get(element,"")
	if delivered and effect != "" and statuses is Dictionary and target.get("dead") != true:
		var power := 0.5 if effect == "freeze" else damage * 0.2
		var duration := 2.0 if effect == "freeze" else 3.0
		var previous: Dictionary = statuses.get(effect,{})
		statuses[effect] = {"remaining":maxf(float(previous.get("remaining",0)),duration),"power":maxf(float(previous.get("power",0)),power)}
	var steal := clampf(float(options.get("life_steal",0)),0,1)
	if steal > 0 and numeric_hp and is_instance_valid(source):
		var healing := maxf(0,float(before)-float(after))*steal
		var model = source.get("state")
		if model != null and model.has_method("max_hp"):
			model.hp = minf(model.max_hp(),model.hp+healing)
			source.hp = model.hp
			if model.has_signal("changed"): model.changed.emit()
		elif source.get("hp") != null and source.get("max_health") != null:
			source.hp = minf(source.max_health,source.hp+healing)

func splash(at: Vector2) -> void:
	var radius := maxf(0,float(options.get("aoe",0)))
	if radius <= 0: return
	var shape := CircleShape2D.new()
	shape.radius = radius
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.transform = Transform2D(0,at)
	query.collision_mask = 2 | 4 | 8
	if source is CollisionObject2D: query.exclude = [source.get_rid()]
	for overlap in get_world_2d().direct_space_state.intersect_shape(query,64):
		var target = overlap.collider
		if not is_target(target) or struck.has(target.get_instance_id()): continue
		var sight := PhysicsRayQueryParameters2D.create(at,target.global_position,1)
		if not get_world_2d().direct_space_state.intersect_ray(sight).is_empty(): continue
		hit_target(target)

func _physics_process(delta: float) -> void:
	if not active or not is_finite(delta) or delta <= 0: return
	if not is_instance_valid(world) or not is_instance_valid(source):
		finish()
		return
	var distance := minf(speed*delta,remaining_range)
	var end := global_position+direction*distance
	var start := global_position
	# Excluding previously hit/friendly bodies guarantees progress through the sweep.
	for iteration in range(128):
		var query := PhysicsRayQueryParameters2D.create(start,end,1 | 2 | 4 | 8,exclusions)
		var collision := get_world_2d().direct_space_state.intersect_ray(query)
		if collision.is_empty():
			global_position = end
			break
		global_position = collision.position
		var body = collision.collider
		if is_target(body):
			hit_target(body)
			splash(collision.position-direction*0.1)
			impacted.emit(collision.position,body)
			remaining_hits -= 1
			if remaining_hits <= 0:
				finish()
				return
		elif body is CollisionObject2D and body.collision_layer & 1:
			splash(collision.position-direction*0.1)
			impacted.emit(collision.position,body)
			finish()
			return
		exclusions.append(collision.rid)
		start = collision.position
	remaining_range -= distance
	if remaining_range <= 0: finish()

func finish() -> void:
	active = false
	queue_free()

func _draw() -> void:
	if artwork != null:
		draw_texture_rect(artwork, Rect2(-16,-16,32,32), false)
		return
	var color: Color = {"fire":Color(1,0.35,0.1),"poison":Color(0.45,0.9,0.2),"cold":Color(0.3,0.7,1),"ice":Color(0.3,0.7,1),"shadow":Color(0.65,0.25,0.9)}.get(str(options.get("element","physical")),Color(0.95,0.85,0.6))
	draw_line(Vector2(-18,0),Vector2.ZERO,Color(color,0.4),6)
	draw_line(Vector2(-10,0),Vector2(5,0),color,3)
	draw_circle(Vector2.ZERO,3,Color.WHITE)
