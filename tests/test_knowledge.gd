extends SceneTree
var failures := 0
func check(ok: bool, message: String):
 print(('PASS: ' if ok else 'FAIL: ')+message)
 if not ok: failures += 1
func _initialize():
 var state = load('res://systems/character/game_state.gd').new(); state.new_character('Reader')
 var economy = load('res://systems/crafting/economy.gd').new(); economy.configure(state)
 if not economy.has_method('read_book'):
  check(false,'readable knowledge implemented'); quit(1); return
 check(not economy.read_book('medical_book'),'book must actually be owned')
 state.add_item('medical_book'); state.add_item('cloth'); state.add_item('herb'); state.add_item('water')
 check(not economy.craft('field_dressing'),'unlearned recipe blocked')
 check(economy.read_book('medical_book'),'reading owned book unlocks knowledge')
 check(economy.book_pages('medical_book').size() >= 2,'book contains actual readable pages')
 check(economy.craft('field_dressing'),'learned recipe consumes ingredients and produces medicine')
 check(economy.count('medicine') == 1 and economy.count('herb') == 0,'craft outputs and consumption are real')
 var other = load('res://systems/character/game_state.gd').new()
 check(other.restore(state.to_dict()) and other.quest_flags.knowledge.field_medicine,'knowledge survives save restore')
 quit(1 if failures else 0)
