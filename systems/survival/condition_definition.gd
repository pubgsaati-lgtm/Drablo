@tool
extends Resource
@export var id: String = "new_condition"
@export var title: String = "Yeni durum"
@export var duration: float = 600.0
@export var initial_severity: float = 0.2
@export var progression_rate: float = 0.001
@export var recovery_rate: float = 0.003
@export_enum("cold", "cold_exposure", "injury", "dirty_water", "fatigue") var trigger: String = "injury"
@export var trigger_threshold: float = 35.0
@export var trigger_after: float = 60.0
@export var treatment: String = "medicine"
@export var damage_per_second: float = 0.02
@export var modifiers: Dictionary = {"percent":{"max_stamina":-0.15}}
@export var icon: String = "!"
@export var vfx_color: Color = Color(0.5,0.8,0.4)
func validate() -> bool:
	if not id.is_valid_identifier() or id.length() > 64 or title.is_empty() or title.length() > 100 or icon.length() > 8: return false
	if not trigger in ["cold", "cold_exposure", "injury", "dirty_water", "fatigue"] or not treatment in ["medicine", "bandage", "rest", "warmth", "tea"]: return false
	for value in [duration,initial_severity,progression_rate,recovery_rate,trigger_threshold,trigger_after,damage_per_second]:
		if not is_finite(value): return false
	if duration < 1 or duration > 86400 or initial_severity <= 0 or initial_severity > 1 or progression_rate < 0 or progression_rate > 0.1 or recovery_rate < 0 or recovery_rate > 0.1 or trigger_threshold < 0 or trigger_threshold > 86400 or trigger_after < 0 or trigger_after > 86400 or damage_per_second < 0 or damage_per_second > 10: return false
	var allowed := ["max_hp","max_mana","max_stamina","physical_damage","magical_damage","armor","movement_speed","attack_speed","casting_speed","dodge","critical_chance","cold_resistance","poison_resistance","disease_resistance"]
	for mode in modifiers:
		if not mode in ["flat","percent"] or not modifiers[mode] is Dictionary: return false
		for stat in modifiers[mode]:
			var value = modifiers[mode][stat]
			if not stat in allowed or not (value is float or value is int) or not is_finite(float(value)) or absf(value) > (0.8 if mode == "percent" else 100): return false
	return is_finite(vfx_color.r) and is_finite(vfx_color.g) and is_finite(vfx_color.b) and is_finite(vfx_color.a)
