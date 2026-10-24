extends SceneTree
const Definition=preload("res://systems/skills/skill_definition.gd")
var failures:=0
func check(ok:bool,label:String)->void:
	print(("PASS: " if ok else "FAIL: ")+label)
	if not ok: failures+=1
func _initialize()->void:
	var skill=Definition.new(); skill.id="fixture_bolt"; skill.title="Fixture"; skill.tree="fixture"
	skill.effects.assign([{"type":"projectile","power":1.0,"speed":200.0,"range":300.0,"element":"fire"}])
	check(skill.validate(),"authorable valid resource")
	var invalid=skill.duplicate(true); invalid.effects[0].speed=0
	check(not invalid.validate(),"zero projectile speed rejected")
	check(not Definition.valid_effect({"type":"unknown"}),"unknown effect rejected")
	check(not Definition.valid_effect({"type":"zone","radius":50,"duration":5,"interval":0,"pulse":[{"type":"heal","power":2}]}),"zero pulse interval rejected")
	check(not Definition.valid_modifiers({"flat":{"unknown_stat":2}}),"unknown modifier rejected")
	var directory="res://data/skills/custom/qa_fixture"
	var path=directory+"/fixture_bolt.tres"
	if FileAccess.file_exists(path):
		check(false,"test refuses overwrite existing fixture")
		quit(1); return
	DirAccess.make_dir_recursive_absolute(directory)
	check(ResourceSaver.save(skill,path)==OK,"resource saved using production editor format")
	var book=preload("res://systems/skills/skill_book.gd").new("qa_fixture")
	check(book.catalog.has("fixture_bolt") and book.catalog.fixture_bolt.validate(),"custom class folder loads valid resource")
	DirAccess.remove_absolute(path)
	DirAccess.remove_absolute(directory)
	check(preload("res://systems/character/class_registry.gd").valid_entry({"id":"qa_custom","title":"QA","description":"Authorable","weapon":"bone_staff","attack_type":"ranged","caster":true}),"custom class schema accepted")
	check(not preload("res://systems/character/class_registry.gd").valid_entry({"id":"../bad"}),"unsafe custom class rejected")
	check(not preload("res://systems/character/class_registry.gd").valid_entry({"id":"qa_potion","title":"QA","description":"Invalid weapon","weapon":"potion","attack_type":"melee","caster":false}),"consumable rejected as class weapon")
	quit(1 if failures else 0)
