extends RefCounted

const KINDS := {"skeleton":55.0,"skeleton_mage":45.0,"skeleton_beast":70.0,"zombie":110.0,"dead_warrior":160.0,"spirit":55.0,"wolf":85.0,"bear":185.0,"boar":140.0,"raven":60.0,"guard":130.0,"priest":75.0}
static func undead(kind: String) -> bool: return kind.begins_with('skeleton') or kind in ['zombie','dead_warrior','spirit']
var animals: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/companions/animals.json"))
const ORDERS := ["follow", "wait", "defend", "attack", "retreat", "passive", "search"]
var members: Array = []
var used_corpses: Array = []
var order := "follow"

func recruit(kind: String, id: String) -> bool:
	if not KINDS.has(kind) or id.is_empty() or members.size() >= 3 or find_member(id) != null:
		return false
	if undead(kind) and used_corpses.has(id):
		return false
	members.append({"id": id, "kind": kind, "hp": KINDS[kind], "max_hp": KINDS[kind], "level": 1, "xp": 0, "loyalty": 100.0, "hunger": 100.0, "bond":0.0, "training":0})
	if undead(kind): used_corpses.append(id)
	return true
func summon(kind: String,id: String,duration: float) -> bool:
	if not undead(kind) or not is_finite(duration) or duration<=0 or duration>86400 or not recruit(kind,id): return false
	find_member(id).remaining=duration
	return true
func tick_minions(delta: float) -> bool:
	if not is_finite(delta) or delta<=0: return false
	var changed=false
	for member in members.duplicate():
		if not member.has('remaining') or member.get('expired',false): continue
		member.remaining=maxf(0,float(member.remaining)-delta)
		if member.remaining>0: continue
		member.hp=0.0; member.expired=true; changed=true
		var pack=preload('res://systems/party/party_equipment.gd').member_inventory(member)
		if pack!=null and pack.items.is_empty(): members.erase(member)
	return changed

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
	if member != null and is_finite(amount):
		member.hp = maxf(0, member.hp - maxf(amount, 0))
		if amount>=member.max_hp*0.15: member.injury=snappedf(minf(100,float(member.get('injury',0))+amount/member.max_hp*20),0.01)

func heal_member(id: String, amount: float) -> bool:
	var member: Variant = find_member(id)
	if member == null or member.hp <= 0: return false
	member.hp = minf(member.max_hp, member.hp + maxf(amount, 0))
	return true

func revive(id: String) -> bool:
	var member: Variant = find_member(id)
	if member == null or member.hp > 0 or member.get('expired',false): return false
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
		member.training = int(member.get("training",0))
		member.bond = float(member.get("bond",0.0))
		member.level = int(member.level)
		member.xp = int(member.xp)
		if member.has('injury'): member.injury=float(member.injury)
		if member.has('remaining'): member.remaining=float(member.remaining)
		if member.has('inventory'): member.inventory=preload('res://systems/party/party_equipment.gd').member_inventory(member).serialize()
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
		if not _number(member.get("bond",0),0,100) or not _number(member.get("training",0),0,20) or member.get("training",0) != int(member.get("training",0)): return false
		if not _number(member.get('injury',0),0,100): return false
		if member.has('remaining') and (not undead(member.kind) or not _number(member.remaining,0,86400)): return false
		if member.has('expired') and (not member.expired is bool or (member.expired and (not member.has('remaining') or member.remaining!=0 or member.hp!=0))): return false
		for key in ["damage_bonus", "buff_remaining"]:
			if member.has(key) and (not (member[key] is int or member[key] is float) or not is_finite(member[key]) or member[key] < 0 or member[key] > 1000): return false
		if member.level != floor(float(member.level)) or member.xp != floor(float(member.xp)): return false
		ids.append(member.id)
	for id in data.used_corpses:
		if not id is String: return false
	return preload('res://systems/party/party_equipment.gd').valid_members(data.members)

static func _number(value: Variant,low: float,high: float) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and value >= low and value <= high

func diet(kind: String) -> Array:
	if undead(kind): return []
	return animals[kind].diet if animals.has(kind) else ["bread","cooked_meat"]

func tick_needs(seconds: float) -> void:
	if not is_finite(seconds) or seconds <= 0: return
	var elapsed = minf(seconds,3600)
	for member in members:
		if member.hp <= 0 or undead(member.kind): continue
		member.hunger = maxf(0,member.hunger - elapsed * 0.025)
		member.loyalty = clampf(member.loyalty + elapsed * (-0.025 if member.hunger < 20 else 0.002),0,100)

func feed_member(id: String,food: String) -> bool:
	var member = find_member(id)
	if member == null or member.hp <= 0 or member.hunger >= 100 or not food in diet(member.kind): return false
	member.hunger = minf(100,member.hunger+35)
	member.loyalty = minf(100,member.loyalty+5)
	member.bond = minf(100,float(member.get("bond",0))+3)
	return true

func train_member(id: String) -> bool:
	var member = find_member(id)
	if member == null or member.hp <= 0 or member.hunger < 20 or member.get("training",0) >= 20: return false
	member.training = int(member.get("training",0))+1
	member.bond = minf(100,float(member.get("bond",0))+2)
	member.max_hp += 4; member.hp = minf(member.max_hp,member.hp+4)
	return true

func combat_profile(member: Dictionary) -> Dictionary:
	var role = {"guard":"tank","priest":"healer","skeleton_mage":"ranged","skeleton_beast":"striker","zombie":"tank","dead_warrior":"tank","spirit":"ranged"}.get(member.kind,"striker")
	var base_damage := 12.0
	var speed := 165.0
	if member.kind=='zombie': base_damage=9; speed=95
	if member.kind=='dead_warrior': base_damage=24; speed=145
	if member.kind=='spirit': base_damage=17; speed=210
	if animals.has(member.kind):
		role = animals[member.kind].role; base_damage = animals[member.kind].damage; speed = animals[member.kind].speed
	var loyalty_scale = 0.5 + clampf(member.loyalty,0,100) / 200.0
	var training = float(member.get("training",0))
	var gear=preload('res://systems/party/party_equipment.gd').bonuses(member)
	var injury_scale=1.0-clampf(float(member.get('injury',0)),0,100)*0.004
	return {"role":role,"damage":maxf(1,(base_damage+member.level*2+training*1.5+gear.damage)*(1+member.get("damage_bonus",0))*loyalty_scale*injury_scale),"armor":gear.armor,"speed":speed*gear.speed*injury_scale,"range":260.0 if role == "ranged" else 58.0,"cooldown":1.2 if role == "ranged" else 0.9,"heal":14.0+training+gear.heal,"intercept":0.35 if role == "tank" else 0.0}
