extends RefCounted
const PATH = "res://data/dialogues/chapter.json"
const Party = preload("res://systems/party/party_state.gd")
var state
var economy
var catalog: Dictionary = {}
func configure(model, trade) -> bool:
	state = model; economy = trade
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not parsed is Dictionary or not parsed.get("speakers") is Dictionary or not parsed.get("quests") is Dictionary: return false
	catalog = parsed
	return true
func has_speaker(id: String) -> bool: return catalog.get("speakers", {}).has(id)
func flags() -> Dictionary:
	return state.quest_flags.get("dialogue", {"nodes":{}, "used":{}, "accepted":{}, "claimed":{}, "relationships":{}, "reputation":0, "branch":""}).duplicate(true)
func progress(id: String) -> Dictionary:
	var result = {"accepted":false,"complete":false,"claimed":false,"current":0,"target":0}
	if not catalog.quests.has(id): return result
	var quest: Dictionary = catalog.quests[id]
	var f = flags()
	result.accepted = f.accepted.get(id,false); result.claimed = f.claimed.get(id,false)
	for region in quest.visited:
		result.target += 1
		if state.quest_flags.get("waypoints",{}).get(region,false): result.current += 1
	for enemy in quest.defeated:
		result.target += 1
		if enemy in state.defeated: result.current += 1
	result.complete = result.current == result.target
	return result
func reason(speaker: String, node: String, choice: Dictionary) -> String:
	var f = flags()
	if int(f.reputation) < int(choice.get("min_reputation",-100)): return "Bu bilgi için güven kazanmalısın."
	if choice.has("classes") and not state.class_id in choice.classes: return "Bu seçenek sınıfına uygun değil."
	if choice.has("branch") and f.branch != "": return "Yolunu zaten seçtin."
	if choice.get("once",false) and f.used.has(speaker+":"+node+":"+choice.id): return "Bu konu tamamlandı."
	if choice.has("requires_claim") and not f.claimed.get(choice.requires_claim,false): return "Önceki bölüm tamamlanmalı."
	if choice.has("claim"):
		var p = progress(choice.claim)
		if not p.accepted or not p.complete or p.claimed: return "Görev tamamlanmadı veya ödül alındı."
	return ""
func open(speaker: String, requested: String = "") -> Dictionary:
	if not has_speaker(speaker): return {}
	var person: Dictionary = catalog.speakers[speaker]
	var node: String = flags().nodes.get(speaker, person.start)
	if requested != "" and requested != node: return {}
	var result = {"title":person.title,"node":node,"text":person.nodes[node].text,"choices":[]}
	for original in person.nodes[node].choices:
		var choice: Dictionary = original.duplicate(true)
		choice.reason = reason(speaker,node,choice); choice.enabled = choice.reason.is_empty()
		result.choices.append(choice)
	return result
func choose(speaker: String, node: String, id: String) -> Dictionary:
	var fail = {"ok":false,"next":node,"service":"","message":"Seçim geçerli değil."}
	var view = open(speaker,node)
	if view.is_empty(): return fail
	var choice: Dictionary = {}
	for candidate in view.choices:
		if candidate.id == id: choice = candidate; break
	if choice.is_empty() or not choice.enabled: return fail
	var bag = economy.staged_bag()
	if bag == null: return fail
	var party = Party.new()
	if not party.restore(state.party.to_dict()): return fail
	var all_flags: Dictionary = state.quest_flags.duplicate(true)
	var f = flags()
	var gold: int = state.gold
	for item in choice.get("items",{}):
		if not economy.add_to(bag,item,int(choice.items[item])):
			fail.message = "Ödül için çantada yer aç."; return fail
	if choice.has("claim"):
		f.claimed[choice.claim] = true; gold += int(catalog.quests[choice.claim].get("branch_gold",{}).get(f.branch,catalog.quests[choice.claim].gold))
	if choice.has("accept"): f.accepted[choice.accept] = true
	if choice.has("branch"): f.branch = choice.branch
	if choice.has("knowledge"):
		if not all_flags.has("knowledge"): all_flags.knowledge = {}
		all_flags.knowledge[choice.knowledge] = true
	if choice.has("recruit") and not party.recruit(choice.recruit,choice.get("recruit_id",speaker)):
		fail.message = "Yoldaş grubunda yer yok veya bu kişi zaten grupta."; return fail
	f.reputation = clampi(int(f.reputation)+int(choice.get("reputation",0)),-100,100)
	if not f.used.has(speaker+":"+node+":"+id): f.relationships[speaker] = clampi(int(f.relationships.get(speaker,0))+1,-100,100)
	f.used[speaker+":"+node+":"+id] = true
	f.nodes[speaker] = choice.get("next",node)
	all_flags.dialogue = f
	state.bag.items = bag.items; state.bag.equipment = bag.equipment
	state.party = party; state.gold = gold; state.quest_flags = all_flags
	state.changed.emit()
	return {"ok":true,"next":f.nodes[speaker],"service":choice.get("service",""),"message":"Konuşma kaydedildi."}
static func validate_flags(all_flags: Variant) -> bool:
	if not all_flags is Dictionary: return false
	if not all_flags.has("dialogue"): return true
	var f = all_flags.dialogue
	if not f is Dictionary or not f.has_all(["nodes","used","accepted","claimed","relationships","reputation","branch"]) or f.size()!=7: return false
	var data = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not data is Dictionary: return false
	if not (f.reputation is int or f.reputation is float) or not is_finite(float(f.reputation)) or f.reputation != floor(float(f.reputation)) or abs(f.reputation)>100: return false
	if not f.branch is String or not f.branch in ["","guardian","mercenary"]: return false
	for field in ["nodes","used","accepted","claimed","relationships"]:
		if not f[field] is Dictionary or f[field].size()>256: return false
	for speaker in f.nodes:
		if not data.speakers.has(speaker) or not f.nodes[speaker] is String or not data.speakers[speaker].nodes.has(f.nodes[speaker]): return false
	for field in ["accepted","claimed"]:
		for id in f[field]:
			if not data.quests.has(id) or not f[field][id] is bool or not f[field][id]: return false
	for id in f.claimed:
		if not f.accepted.get(id,false): return false
	for speaker in f.relationships:
		var value = f.relationships[speaker]
		if not data.speakers.has(speaker) or not (value is int or value is float) or not is_finite(float(value)) or value!=floor(float(value)) or abs(value)>100: return false
	var valid_choices: Dictionary = {}
	for speaker in data.speakers:
		for node in data.speakers[speaker].nodes:
			for choice in data.speakers[speaker].nodes[node].choices: valid_choices[speaker+":"+node+":"+choice.id] = true
	for key in f.used:
		if not valid_choices.has(key) or not f.used[key] is bool or not f.used[key]: return false
	return true
