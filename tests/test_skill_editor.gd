extends SceneTree
var failures := 0
func check(ok: bool, message: String):
 print(('PASS: ' if ok else 'FAIL: ')+message)
 if not ok: failures += 1
func _initialize():
 if not FileAccess.file_exists('res://addons/drablo_toolkit/skill_editor_data.gd'):
  check(false,'skill maker implementation exists'); quit(1); return
 var helper = load('res://addons/drablo_toolkit/skill_editor_data.gd')
 var data: Dictionary = helper.defaults()
 data.id = 'toolkit_probe'
 check(not helper.save('../unsafe',data).ok,'class path traversal rejected')
 var folder := 'user://skill-editor-test'
 check(helper.save('warrior',data,false,folder).ok,'skill resource authored')
 check(not helper.save('warrior',data,false,folder).ok,'overwrite requires explicit checkbox')
 data.title = 'Düzenlenmiş yetenek'
 check(helper.save('warrior',data,true,folder).ok,'skill edited with backup')
 var resource = ResourceLoader.load(folder+'/warrior/toolkit_probe.tres','',ResourceLoader.CACHE_MODE_IGNORE)
 check(resource.title == data.title and resource.effects[0].power == 1.0,'actual runtime Resource contents retained')
 data.mana_cost = -1
 check(not helper.save('warrior',data,true,folder).ok,'invalid resource cost rejected')
 for suffix in ['','.bak','.pending.tres']:
  var path = folder+'/warrior/toolkit_probe.tres'+suffix
  if FileAccess.file_exists(path): DirAccess.remove_absolute(path)
 quit(1 if failures else 0)
