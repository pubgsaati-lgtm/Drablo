extends SceneTree
var failures := 0
func check(ok: bool, message: String):
 print(('PASS: ' if ok else 'FAIL: ') + message)
 if not ok: failures += 1
func _initialize():
 if not FileAccess.file_exists('res://addons/drablo_toolkit/loot_editor_data.gd'):
  check(false, 'loot authoring implementation exists'); quit(1); return
 var editor = load('res://addons/drablo_toolkit/loot_editor_data.gd').new()
 var state = load('res://systems/character/game_state.gd').new()
 editor.configure(state.definitions)
 check(editor.tables.has('grave_guard'), 'editor reads runtime tables')
 var invalid = editor.tables.grave_guard.duplicate(true)
 invalid.rarity_weights = [0,0,0,0,0]
 check(not editor.put('test_table',invalid), 'zero probability rejected without mutation')
 var valid = editor.tables.grave_guard.duplicate(true)
 valid.entries = [{'item':'iron_sword','weight':1}]
 valid.rarity_weights = [0,0,0,0,1]
 check(editor.put('test_table',valid), 'authored table accepted')
 var result: Dictionary = editor.simulate('test_table',1000,42)
 check(result.ok and result.rarities[4] == 1000 and result.items.iron_sword == 1000, '1000 real rolls honor authored probabilities')
 check(not editor.simulate('test_table',100001,42).ok, 'simulation work bounded')
 var path := 'user://loot-authoring-test.json'
 check(editor.save(path) and FileAccess.file_exists(path), 'table document saved atomically')
 check(not editor.save(path), 'accidental overwrite rejected')
 check(editor.save(path,true) and FileAccess.file_exists(path+'.bak'), 'explicit overwrite keeps backup')
 for suffix in ['', '.bak', '.tmp']: DirAccess.remove_absolute(path+suffix)
 quit(1 if failures else 0)
