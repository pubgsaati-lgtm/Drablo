extends RefCounted
## Pure tactical decision; caller applies navigation/collision and ally alert cooldowns.
static func decide(definition: Resource, at: Vector2, home: Vector2, target: Vector2, hp_fraction: float) -> Dictionary:
	var options: Dictionary=definition.ai
	var offset=target-at
	var distance=offset.length()
	var result={"mode":"hold","direction":Vector2.ZERO,"call_help":float(options.get("help_radius",0.0))}
	if at.distance_to(home)>float(options.get("leash_range",4000.0)):
		result.mode="return"; result.direction=at.direction_to(home); result.call_help=0.0
	elif hp_fraction < float(options.get("retreat_below",0.0)):
		result.mode="flee"; result.direction=-offset.normalized()
	elif distance < float(options.get("preferred_range",0.0))*.8:
		result.mode="kite"; result.direction=-offset.normalized()
	elif distance > maxf(float(options.get("preferred_range",0.0)),definition.attack_range*.69):
		result.mode="approach"; result.direction=offset.normalized()
	return result
