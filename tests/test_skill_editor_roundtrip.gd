extends SceneTree
const Data=preload('res://addons/drablo_toolkit/skill_editor_data.gd')
var failures:=0
func check(ok:bool,label:String):
	print(('PASS: ' if ok else 'FAIL: ')+label)
	if not ok: failures+=1
func _initialize():
	call_deferred('run')
func run():
	var folder='user://skill_editor_regression'
	var data=Data.defaults()
	data.id='fixture_a'; data.health_cost=7.0; data.resource_cost={'rage':12.0}; data.required_form='wolf'; data.requires_stealth=true
	var result=Data.save('warrior',data,true,folder)
	check(result.ok,'valid gated skill saves')
	if result.ok:
		var loaded=ResourceLoader.load(result.path,'',ResourceLoader.CACHE_MODE_IGNORE)
		var copy=Data.from_resource(loaded)
		check(copy.get('health_cost')==7.0 and copy.get('resource_cost')=={'rage':12.0} and copy.get('required_form')=='wolf' and copy.get('requires_stealth')==true,'all four gates roundtrip')
		var original=FileAccess.get_file_as_string(result.path)
		data.prerequisites={'missing_fixture':1}
		check(not Data.save('warrior',data,true,folder).ok,'dangling prerequisite rejected')
		check(FileAccess.get_file_as_string(result.path)==original,'rejected save preserves file')
		data.prerequisites={'cleave':1}
		check(Data.save('warrior',data,true,folder).ok,'builtin prerequisite accepted')
		var other=Data.defaults(); other.id='fixture_b'; other.prerequisites={'fixture_a':1}
		check(Data.save('warrior',other,true,folder).ok,'existing custom prerequisite accepted')
		data.prerequisites={'fixture_b':1}
		check(not Data.save('warrior',data,true,folder).ok,'combined custom cycle rejected')
		var override_skill=Data.defaults(); override_skill.id='cleave'; override_skill.prerequisites={'fixture_a':1}
		check(not Data.save('warrior',override_skill,true,folder).ok,'builtin override cycle rejected')
		data.prerequisites={'cleave':99}
		check(not Data.save('warrior',data,true,folder).ok,'unreachable prerequisite rank rejected')
		for file in DirAccess.get_files_at(folder+'/warrior'): DirAccess.remove_absolute(folder+'/warrior/'+file)
		DirAccess.remove_absolute(folder+'/warrior'); DirAccess.remove_absolute(folder)
	var editor=preload('res://addons/drablo_toolkit/skill_editor.gd').new()
	root.add_child(editor)
	editor.fill(data)
	var ui_data=editor.collect()
	check(ui_data.health_cost==7.0 and ui_data.resource_cost=={'rage':12.0} and ui_data.required_form=='wolf' and ui_data.requires_stealth,'editor controls preserve all gates')
	editor.free()
	quit(1 if failures else 0)
