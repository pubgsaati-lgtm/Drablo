extends Resource
class_name SkillDefinition
@export var id := ""
@export var title := ""
@export var tree := ""
@export var description := ""
@export var required_level := 1
@export var max_rank := 3
@export var point_cost := 1
@export var prerequisites: Dictionary = {}
@export var passive := false
@export var mana_cost := 0.0
@export var stamina_cost := 0.0
@export var cooldown := 0.0
@export var effects: Array[Dictionary] = []
@export var modifiers: Dictionary = {}

func effects_at(rank: int) -> Array:
	var result: Array = effects.duplicate(true)
	for effect in result:
		for key in ["power", "duration", "radius", "distance"]:
			if effect.has(key):
				effect[key] = float(effect[key]) * (1.0 + 0.15 * maxi(rank - 1, 0))
	return result
