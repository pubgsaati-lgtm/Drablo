extends RefCounted

const KINDS := {"skeleton": 55.0, "wolf": 85.0, "guard": 130.0, "priest": 75.0}
const ORDERS := ["follow", "wait", "defend", "attack", "retreat", "passive", "search"]
var members: Array = []
var used_corpses: Array = []
var order := "follow"

func recruit(kind: String, id: String) -> bool:
	if not KINDS.has(kind) or id.is_empty() or members.size() >= 3 or find_member(id) != null:
		return false
	if kind == "skeleton" and used_corpses.has(id):
		return false
	members.append({"id": id, "kind": kind, "hp": KINDS[kind], "max_hp": KINDS[kind], "level": 1, "xp": 0, "loyalty": 100.0, "hunger": 100.0})
	if kind == "skeleton": used_corpses.append(id)
	return true

func find_member(id: String) -> Variant:
	for member in members:
		if member.id == id: return member
	return null

func command(value: String) -> bool:
	if not ORDERS.has(value): return false
	order = value
	return true

func damage_member(id: String, amount: float) -> void:
	var member: Variant = find_member(id)
	if member != null: member.hp = maxf(0, member.hp - maxf(amount, 0))

func heal_member(id: String, amount: float) -> bool:
	var member: Variant = find_member(id)
	if member == null or member.hp <= 0: return false
	member.hp = minf(member.max_hp, member.hp + maxf(amount, 0))
	return true

func revive(id: String) -> bool:
	var member: Variant = find_member(id)
	if member == null or member.hp > 0: return false
	member.hp = member.max_hp * 0.5
	return true

func reward_xp(amount: int) -> void:
	for member in members:
		if member.hp <= 0: continue
		member.xp += maxi(0, amount)
		if member.xp >= member.level * 100:
			member.xp -= member.level * 100
			member.level += 1
			member.max_hp += 8
			member.hp = member.max_hp

func to_dict() -> Dictionary:
	return {"members": members.duplicate(true), "used_corpses": used_corpses.duplicate(), "order": order}

func restore(data: Dictionary) -> bool:
	if not valid(data): return false
	members = data.members.duplicate(true)
	for member in members:
		member.level = int(member.level)
		member.xp = int(member.xp)
		for key in ["hp", "max_hp", "loyalty", "hunger"]: member[key] = float(member[key])
	used_corpses = data.used_corpses.duplicate()
	order = data.order
	return true

static func valid(data: Dictionary) -> bool:
	if not data.has_all(["members", "used_corpses", "order"]) or not data.order in ORDERS:
		return false
	if not data.members is Array or data.members.size() > 3 or not data.used_corpses is Array or data.used_corpses.size() > 1000:
		return false
	var ids: Array = []
	for member in data.members:
		if not member is Dictionary or not member.has_all(["id", "kind", "hp", "max_hp", "level", "xp", "loyalty", "hunger"]): return false
		if not member.id is String or member.id.is_empty() or ids.has(member.id) or not member.kind is String or not KINDS.has(member.kind): return false
		for key in ["hp", "max_hp", "level", "xp", "loyalty", "hunger"]:
			if not (member[key] is float or member[key] is int) or not is_finite(member[key]) or member[key] < 0 or member[key] > 100000: return false
		if member.hp > member.max_hp or member.max_hp <= 0 or member.level < 1 or member.level > 100 or member.hunger > 100 or member.loyalty > 100: return false
		for key in ["damage_bonus", "buff_remaining"]:
			if member.has(key) and (not (member[key] is int or member[key] is float) or not is_finite(member[key]) or member[key] < 0 or member[key] > 1000): return false
		if member.level != floor(float(member.level)) or member.xp != floor(float(member.xp)): return false
		ids.append(member.id)
	for id in data.used_corpses:
		if not id is String: return false
	return true
