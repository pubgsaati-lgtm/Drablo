extends RefCounted
var state: RefCounted
var economy: RefCounted
var catalog: Dictionary = {}
var treasures: Dictionary = {}

func configure(model: RefCounted, economy_service: RefCounted, quest_catalog: Dictionary = {}, treasure_catalog: Dictionary = {}) -> void:
	state = model
	economy = economy_service
	var defaults: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/quests/chapter_one.json"))
	catalog = defaults.quests if quest_catalog.is_empty() else quest_catalog.duplicate(true)
	treasures = defaults.treasures if treasure_catalog.is_empty() else treasure_catalog.duplicate(true)

func flags() -> Dictionary:
	if not state.quest_flags.get("journal") is Dictionary:
		state.quest_flags.journal = {"events":{},"claimed":{},"clues":{},"unlocked":{},"opened":{}}
	var journal: Dictionary = state.quest_flags.journal
	for key in ["events","claimed","clues","unlocked","opened"]:
		if not journal.get(key) is Dictionary: journal[key] = {}
	return journal

func event(kind: String, payload: Dictionary) -> void:
	var id = payload.get("id","")
	if not id is String or id.is_empty(): return
	var journal := flags()
	if not journal.events.get(kind) is Dictionary: journal.events[kind] = {}
	journal.events[kind][id] = true
	if state.has_signal("changed"): state.changed.emit()

func progress(id: String) -> Dictionary:
	if not catalog.has(id): return {"current":0,"target":0,"complete":false,"claimed":false}
	var quest: Dictionary = catalog[id]
	var current := 0
	for event_id in flags().events.get(quest.kind,{}):
		if quest.has("match") and event_id != quest.match: continue
		if quest.has("prefix") and not str(event_id).begins_with(quest.prefix): continue
		current += 1
	return {"current":mini(current,int(quest.target)),"target":int(quest.target),"complete":current >= int(quest.target),"claimed":flags().claimed.has(id)}

func claim(id: String) -> bool:
	var status := progress(id)
	if not status.complete or status.claimed: return false
	flags().claimed[id] = true
	if not economy.grant(catalog[id].get("reward",{})):
		flags().claimed.erase(id)
		return false
	if state.has_signal("changed"): state.changed.emit()
	return true

func obtain_clue(id: String) -> bool:
	if not treasures.has(id): return false
	flags().clues[id] = true
	if state.has_signal("changed"): state.changed.emit()
	return true

func unlock_treasure(id: String) -> bool:
	if not treasures.has(id) or not flags().clues.has(id): return false
	if not flags().events.get("explore",{}).has(treasures[id].region): return false
	flags().unlocked[id] = true
	return true

func open_treasure(id: String) -> bool:
	if not treasures.has(id) or not flags().unlocked.has(id) or flags().opened.has(id): return false
	flags().opened[id] = true
	if not economy.grant(treasures[id].get("reward",{})):
		flags().opened.erase(id)
		return false
	event("treasure",{"id":id})
	return true
