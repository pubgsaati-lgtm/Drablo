extends SceneTree
var failures := 0
func check(ok: bool, message: String):
 print(('PASS: ' if ok else 'FAIL: ')+message)
 if not ok: failures += 1
func _initialize():
 if not FileAccess.file_exists('res://systems/animation/animation_state.gd'):
  check(false,'animation controller exists'); quit(1); return
 var anim = load('res://systems/animation/animation_state.gd').new()
 var directions := {}
 for i in range(8):
  anim.tick(0.01,Vector2.RIGHT.rotated(i*PI/4),true,false)
  directions[anim.direction] = true
 check(directions.size()==8,'all eight facings distinct')
 anim.play('cast',0.5); anim.tick(0.2,Vector2.DOWN,true,true)
 check(anim.mode=='cast','cast holds over locomotion')
 anim.tick(0.4,Vector2.DOWN,true,true)
 check(anim.mode=='run','finished cast returns to actual locomotion')
 anim.play('death',1); anim.tick(10,Vector2.RIGHT,true,true)
 check(anim.mode=='death','death pose persists')
 check(not anim.play('attack',0.3),'dead animation cannot attack')
 quit(1 if failures else 0)
