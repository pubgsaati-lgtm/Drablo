extends RefCounted
## Independent save validation; no GameState dependency.
static func number(value: Variant,low: float,high: float) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and value >= low and value <= high
static func identifier(value: Variant) -> bool:
	return value is String and value.length() <= 64 and value.is_valid_identifier()
static func position(value: Variant) -> bool:
	return value is Array and value.size() == 2 and number(value[0],-1700,1700) and number(value[1],-1100,1100)
static func map_path(value: Variant) -> bool:
	return value is String and value.begins_with("res://data/maps/") and value.ends_with(".json") and identifier(value.trim_prefix("res://data/maps/").trim_suffix(".json")) and FileAccess.file_exists(value)
static func validate(flags: Dictionary) -> bool:
	if not preload("res://systems/world/waypoints.gd").validate_flags(flags): return false
	if flags.has("animal_trust"):
		if not flags.animal_trust is Dictionary or flags.animal_trust.size() > 1000: return false
		for id in flags.animal_trust:
			if not identifier(id) or not number(flags.animal_trust[id],0,100): return false
	if flags.has("active_region") and not map_path(flags.active_region): return false
	if not flags.has("world_regions"): return true
	if not flags.world_regions is Dictionary or flags.world_regions.size() > 64: return false
	for region_id in flags.world_regions:
		if not identifier(region_id): return false
		var region: Variant = flags.world_regions[region_id]
		if not region is Dictionary: return false
		for group in ["enemies","npcs","containers","map_cells"]:
			if not region.get(group) is Dictionary or region[group].size() > 2000: return false
		if not region.get("loot") is Array or region.loot.size() > 128: return false
		for loot in region.loot:
			if not loot is Dictionary or not loot.get("item") is String or not number(loot.get("x"),-1700,1700) or not number(loot.get("y"),-1100,1100): return false
			if loot.has("instance") and not loot.instance is Dictionary: return false
		for id in region.enemies:
			var enemy: Variant = region.enemies[id]
			if not identifier(id) or not enemy is Dictionary or not number(enemy.get("hp"),0,100000) or not position(enemy.get("position")): return false
			if not enemy.get("definition") is String or not enemy.definition.begins_with("res://data/enemies/") or not identifier(enemy.definition.trim_prefix("res://data/enemies/").trim_suffix(".tres")) or not enemy.definition.ends_with(".tres"): return false
			if not enemy.get("statuses") is Dictionary or enemy.statuses.size() > 32: return false
			for status in enemy.statuses:
				var value: Variant = enemy.statuses[status]
				if not status in ["stun","weaken","vulnerable","shock","poison","burn","slow","freeze","fear"] or not value is Dictionary or not number(value.get("remaining"),0,86400) or not number(value.get("power"),0,100000): return false
			for timer in ["cooldown","windup","attack_time","boss_timer"]:
				if not number(enemy.get(timer),0,86400): return false
			if not number(enemy.get("boss_phase"),1,4) or enemy.boss_phase != int(enemy.boss_phase) or not position(enemy.get("facing")): return false
			if enemy.has("empowered") and not enemy.empowered is bool: return false
			if not number(enemy.get("attack_stealth_bonus",0),0,1000): return false
		for id in region.npcs:
			var npc: Variant = region.npcs[id]
			if not identifier(id) or not npc is Dictionary or not position(npc.get("position")) or not number(npc.get("alert"),0,86400) or not npc.get("stolen") is bool: return false
		for id in region.containers:
			var container: Variant = region.containers[id]
			if not identifier(id) or not container is Dictionary: return false
			for key in ["unlocked","disarmed","opened","revealed"]:
				if not container.get(key) is bool: return false
		for key in region.map_cells:
			if not key is String or key.split(",").size() != 2 or not region.map_cells[key] is bool: return false
		var camp: Variant = region.get("camp")
		if not camp is Dictionary or not number(camp.get("x"),-1700,1700) or not number(camp.get("y"),-1100,1100) or not number(camp.get("fuel"),0,10000): return false
	if not validate_cached_loot(flags): return false
	return true

static func validate_cached_loot(flags: Dictionary) -> bool:
	var definitions := {}
	for file in DirAccess.get_files_at("res://data/items"):
		if not file.ends_with(".tres") or file.ends_with(".pending.tres"): continue
		var item = load("res://data/items/"+file)
		definitions[item.id] = {"width":item.width,"height":item.height,"max_stack":item.max_stack,"slots":item.slots}
	var seen := {}
	for region in flags.get("world_regions",{}).values():
		for loot in region.loot:
			if not definitions.has(loot.item): return false
			if not loot.has("instance"): continue
			var instance: Dictionary = loot.instance.duplicate(true)
			instance.location = "bag"; instance.x = 0; instance.y = 0
			var grid = preload("res://systems/inventory/grid_inventory.gd").new(definitions)
			if not grid.restore({"version":1,"width":10,"height":4,"items":[instance]}) or instance.definition_id != loot.item or seen.has(instance.id): return false
			seen[instance.id] = true
			for affix in instance.affixes:
				if not affix is Dictionary: return false
				for mode in ["flat","percent"]:
					if not affix.has(mode): continue
					if not affix[mode] is Dictionary: return false
					for key in affix[mode]:
						if not key is String or not number(affix[mode][key],-100000,100000): return false
	return true

static func validate_owned(flags: Dictionary,bag_ids: Array,stash_ids: Array) -> bool:
	for region in flags.get("world_regions",{}).values():
		for loot in region.get("loot",[]):
			if loot.has("instance") and (loot.instance.id in bag_ids or loot.instance.id in stash_ids): return false
	return true
