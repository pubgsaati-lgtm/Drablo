extends SceneTree
var failures := 0
func check(ok: bool, message: String):
 print(('PASS: ' if ok else 'FAIL: ') + message)
 if not ok: failures += 1
func _initialize():
 if not FileAccess.file_exists('res://systems/ai/perception.gd'):
  check(false, 'perception implementation exists'); quit(1); return
 var model = load('res://systems/ai/perception.gd')
 check(model.detects(Vector2.ZERO, Vector2.RIGHT, Vector2(150,0), 400, 1, 0, false, false), 'visible target inside view cone detected')
 check(not model.detects(Vector2.ZERO, Vector2.RIGHT, Vector2(-150,0), 400, 1, 0, false, false), 'silent rear target outside view cone unseen')
 check(model.detects(Vector2.ZERO, Vector2.RIGHT, Vector2(-150,0), 400, 1, 1, false, false), 'attack noise heard behind guard')
 check(not model.detects(Vector2.ZERO, Vector2.RIGHT, Vector2(180,0), 400, 0.1, 0, true, false), 'darkness and crouch reduce detection range')
 check(not model.detects(Vector2.ZERO, Vector2.RIGHT, Vector2(100,0), 400, 1, 0, false, true), 'magical stealth blocks distant visual detection')
 check(model.detects(Vector2.ZERO, Vector2.RIGHT, Vector2(20,0), 400, 0.1, 0, true, true), 'close proximity reveals concealed target')
 quit(1 if failures else 0)
