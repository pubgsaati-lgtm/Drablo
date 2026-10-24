extends RefCounted
## Book clues lead to fixed world locations; rewards use the inventory transaction service.
const HUNTS = {
	"ash_cache":{"title":"Kuzgunun Gömüsü","region":"ashwood","position":[-700,-470],"knowledge":["ashwood_route"],"guardian":"","trap":12.0,"reward":{"gold":65,"items":{"ancient_tablet":1,"seal_book":1}}},
	"royal_crypt":{"title":"Mühürlü Kraliyet Hazinesi","region":"crypt_depths","position":[1050,700],"knowledge":["crypt_route","ancient_seals"],"guardian":"crypt_depths_boss","trap":22.0,"reward":{"gold":180,"items":{"ember_sword":1,"potion":2}}}
}
var state: RefCounted
var economy: RefCounted
func configure(model: RefCounted,service: RefCounted) -> void:
	state=model; economy=service
static func validate_flags(flags: Variant) -> bool:
	if not flags is Dictionary: return false
	if not flags.has("treasure_hunts"): return true
	var entries=flags.treasure_hunts
	if not entries is Dictionary or entries.size()>HUNTS.size(): return false
	for id in entries:
		if not id is String or not HUNTS.has(id): return false
		var record=entries[id]
		if not record is Dictionary or record.size()!=3 or not record.has_all(["discovered","trap_triggered","opened"]): return false
		for value in record.values():
			if not value is bool: return false
		if (record.opened or record.trap_triggered) and not record.discovered: return false
		if record.opened and not record.trap_triggered: return false
	return true
func known(id: String) -> bool:
	if not HUNTS.has(id): return false
	for clue in HUNTS[id].knowledge:
		if not state.quest_flags.get("knowledge",{}).get(clue,false): return false
	return true
func record(id: String) -> Dictionary:
	if not state.quest_flags.has("treasure_hunts"): state.quest_flags.treasure_hunts={}
	if not state.quest_flags.treasure_hunts.has(id):
		state.quest_flags.treasure_hunts[id]={"discovered":false,"trap_triggered":false,"opened":false}
	return state.quest_flags.treasure_hunts[id]
func markers(region: String) -> Array:
	var result=[]
	for id in state.quest_flags.get("treasure_hunts",{}):
		if HUNTS.has(id) and HUNTS[id].region==region and state.quest_flags.treasure_hunts[id].discovered:
			result.append({"id":id,"title":HUNTS[id].title,"position":HUNTS[id].position.duplicate(),"opened":state.quest_flags.treasure_hunts[id].opened})
	return result
func interact(region: String,at: Vector2,actor) -> Dictionary:
	if state==null or economy==null or actor==null or actor.dead or not at.is_finite(): return {"handled":false,"ok":false,"message":""}
	for id in HUNTS:
		var hunt: Dictionary=HUNTS[id]
		if not known(id) or hunt.region!=region or at.distance_to(Vector2(hunt.position[0],hunt.position[1]))>65: continue
		if not hunt.guardian.is_empty() and not state.defeated.has(hunt.guardian):
			return outcome(false,"Mühür hâlâ muhafızın gücüyle kapalı.")
		var progress=record(id)
		if progress.opened: return outcome(false,"Bu hazine daha önce alındı.")
		if not progress.discovered:
			if state.stamina<8: return outcome(false,"Kazı için 8 dayanıklılık gerekiyor.")
			state.stamina-=8; progress.discovered=true
			if state.has_signal("changed"): state.changed.emit()
			return outcome(true,"Toprağın altında bir sandık buldun. E: mührü aç.")
		if not progress.trap_triggered:
			if actor==null or not actor.has_method("take_damage"): return outcome(false,"Hazine tuzağı çözümlenemedi.")
			progress.trap_triggered=true
			actor.take_damage(hunt.trap,Vector2.ZERO,"poison")
			if actor.dead: return outcome(false,"Mühürden zehir yayıldı; hazine yerinde kaldı.")
		progress.opened=true
		if not economy.grant(hunt.reward):
			progress.opened=false
			return outcome(false,"Hazine için çantada yer aç. Tuzak artık etkisiz.")
		if state.has_signal("changed"): state.changed.emit()
		return outcome(true,hunt.title+" alındı.")
	return {"handled":false,"ok":false,"message":""}
static func outcome(ok: bool,message: String) -> Dictionary:
	return {"handled":true,"ok":ok,"message":message}
