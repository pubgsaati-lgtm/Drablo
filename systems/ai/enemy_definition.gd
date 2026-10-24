extends Resource
@export var id: String = "grave_guard"
@export var title: String = "Mezar Muhafızı"
@export var hp: float = 65.0
@export var damage: float = 9.0
@export var speed: float = 80.0
@export var aggro_range: float = 400.0
@export var attack_range: float = 55.0
@export var attack_cooldown: float = 1.25
@export var corpse_kind: String = "skeleton"
@export var boss: bool = false
@export var phase2_threshold: float = 0.5
@export var loot_table: String = "grave_guard"
func validate() -> bool:
	if id.is_empty() or id.length() > 64 or title.is_empty() or title.length() > 100 or loot_table.is_empty() or loot_table.length() > 64: return false
	if not corpse_kind in ["skeleton", "none"]: return false
	for stat in [hp, damage, speed, aggro_range, attack_range, attack_cooldown, phase2_threshold]:
		if not is_finite(stat): return false
	return hp >= 1 and hp <= 100000 and damage >= 0 and damage <= 10000 and speed >= 0 and speed <= 1000 and aggro_range >= 1 and aggro_range <= 3000 and attack_range >= 1 and attack_range <= aggro_range and attack_cooldown >= 0.1 and attack_cooldown <= 120 and phase2_threshold > 0 and phase2_threshold < 1
