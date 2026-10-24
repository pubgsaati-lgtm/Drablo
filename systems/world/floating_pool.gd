extends RefCounted
const CAPACITY=128
var active:Array=[]
var spare:Array=[]
var created:=0
var reused:=0
func add(amount:float,at:Vector2) -> void:
 # Sub-pixel survival damage must not generate a floating zero every tick.
 if not is_finite(amount) or absf(amount)<0.5 or not at.is_finite(): return
 if active.size()>=CAPACITY: spare.append(active.pop_front())
 var entry:Dictionary
 if spare.is_empty(): entry={}; created+=1
 else: entry=spare.pop_back(); reused+=1
 entry.amount=str(int(round(amount))); entry.at=at+Vector2(-8,-55); entry.life=0.9
 active.append(entry)
func tick(delta:float) -> void:
 for i in range(active.size()-1,-1,-1):
  var entry:Dictionary=active[i]; entry.life-=delta; entry.at.y-=delta*25
  if entry.life<=0: active.remove_at(i); spare.append(entry)
func clear() -> void:
 spare.append_array(active); active.clear()
