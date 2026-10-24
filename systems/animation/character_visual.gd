extends RefCounted
## Eight-facing articulated drawing; gameplay timings drive attacks and hit reactions.
const SKIN = [Color('#b9977e'),Color('#8e6450'),Color('#d8b9a0'),Color('#634a40'),Color('#bd8f68')]
const HAIR = [Color('#302621'),Color('#79604a'),Color('#bca475'),Color('#b9b9b5'),Color('#7d3628')]
const CLOAK = [Color('#642d38'),Color('#304f45'),Color('#303e61'),Color('#66532b'),Color('#514366'),Color('#292c32')]
static func draw_body(a: Node2D) -> void:
 var anim: Variant = a.get('animation')
 var pose: String = anim.mode if anim != null else 'idle'
 var facing: Vector2 = a.facing
 var direction := roundi(facing.angle() / (PI / 4))
 var aim := Vector2.RIGHT.rotated(direction * PI / 4)
 var moving: bool = a.velocity.length() > 5
 var phase: float = a.walk_phase
 var bob: float = sin(phase * 2) * 1.2 if moving else sin(Time.get_ticks_msec() * 0.0018) * 0.5
 var stride: float = sin(phase) * 5 if moving else 0
 var appearance: Dictionary = a.state.get('appearance') if a.is_player and a.state.get('appearance') is Dictionary else {}
 var skin: Color = SKIN[clampi(int(appearance.get('skin',0)),0,4)] if a.is_player else Color('#96987d')
 var cloth: Color = CLOAK[clampi(int(appearance.get('cloak',0)),0,5)] if a.is_player else Color('#383e36')
 var steel := Color('#606c74') if a.is_player else Color('#4c5045')
 var class_id: String = a.state.class_id if a.is_player else ""
 if a.is_player:
  var palette := {
   "warrior":Color("#5a6573"),"barbarian":Color("#794d3c"),"paladin":Color("#d6b46a"),
   "dark_knight":Color("#302e42"),"assassin":Color("#272e38"),"rogue":Color("#56623e"),
   "archer":Color("#3e6047"),"hunter":Color("#3e674e"),"mage":Color("#38547e"),
   "elementalist":Color("#477682"),"necromancer":Color("#624965"),"shaman":Color("#6d6a47"),
   "druid":Color("#4d693d"),"priest":Color("#a0a099"),"plague_doctor":Color("#626a49"),
   "blood_mage":Color("#8b2e35"),"monk":Color("#a18b65"),"witch":Color("#503a61"),
   "guardian":Color("#6d7279"),"spirit_caller":Color("#547c86")}
  cloth=cloth.lerp(palette.get(class_id,cloth),0.72)
 if a.is_player:
  var chest=gear(a,'chest')
  if chest!=null: steel=chest.tint.darkened(0.2)
  elif a.state.class_id in ['mage','witch','necromancer','priest','blood_mage','spirit_caller']: steel=cloth.darkened(0.15)
 var hidden: bool = a.is_hidden() if a.is_player else false
 a.modulate.a = 0.38 if hidden else 1.0
 a.draw_set_transform(Vector2.ZERO,0,Vector2(1,0.46))
 a.draw_circle(Vector2.ZERO,21,Color(0,0,0,0.45))
 a.draw_set_transform(Vector2.ZERO)
 if a.dead or pose in ['sleep','lie']:
  a.draw_line(Vector2(-18,-3),Vector2(14,-6),cloth.darkened(0.4),12)
  a.draw_circle(Vector2(17,-7),7,skin.darkened(0.3))
  a.draw_line(Vector2(-10,0),Vector2(-21,5),steel.darkened(0.4),6)
  return
 var form: String = str(a.skill_runtime.get('form_id')) if is_instance_valid(a.skill_runtime) and a.skill_runtime.get('form_id') != null else ''
 if form != '':
  var beast := Color('#745b3e') if form.contains('bear') else Color('#777f81')
  a.draw_line(Vector2(-13,-18+bob),Vector2(12,-18+bob),beast,22 if form.contains('bear') else 14)
  a.draw_circle(aim*19+Vector2(0,-22),10,beast.lightened(0.1))
  for side in [-1,1]:
   a.draw_line(Vector2(side*11,-15),Vector2(side*13+stride*side,0),beast.darkened(0.2),5)
  a.draw_circle(aim*24+Vector2(2,-24),2,Color('#e8cc6b'))
  return
 if a.hurt_flash > 0: steel = Color('#d4a78a')
 if pose == 'sit': bob += 12
 if pose == 'dodge': bob += 5
 var hip := Vector2(0,-15+bob)
 var shoulder := Vector2(0,-32+bob)
 var lean := aim * (sin(clampf(a.attack_time,0,0.4)/0.4*PI)*5)
 if pose == 'dodge': lean -= aim * 10
 if pose == 'interact': lean += aim * 8
 shoulder += lean
 a.draw_line(hip+Vector2(-5,0),Vector2(-7+stride,0),steel.darkened(0.45),7)
 a.draw_line(hip+Vector2(5,0),Vector2(7-stride,0),steel.darkened(0.5),7)
 a.draw_line(Vector2(-8+stride,1),Vector2(-2+stride,1),Color('#272626'),6)
 a.draw_line(Vector2(5-stride,1),Vector2(11-stride,1),Color('#272626'),6)
 if a.is_player:
  a.draw_colored_polygon(PackedVector2Array([shoulder+Vector2(-11,-1),shoulder+Vector2(10,-1),Vector2(16+sin(phase)*2,-4),Vector2(-16,-5)]),cloth)
  for i in range(4): a.draw_line(shoulder+Vector2(-7+i*4,1),Vector2(-11+i*7,-6),cloth.lightened(0.06),1)
 a.draw_colored_polygon(PackedVector2Array([shoulder+Vector2(-10,0),shoulder+Vector2(10,0),hip+Vector2(8,0),hip+Vector2(-8,0)]),steel)
 if a.is_player:
  if class_id in ["warrior","paladin","dark_knight","guardian"]:
   for side in [-1,1]:
    a.draw_colored_polygon(PackedVector2Array([shoulder+Vector2(side*8,-7),shoulder+Vector2(side*18,-2),shoulder+Vector2(side*15,9),shoulder+Vector2(side*8,4)]),steel.lightened(0.23))
    a.draw_circle(shoulder+Vector2(side*13,1),2,Color("#bd9960"))
  elif class_id in ["barbarian","druid","hunter","shaman"]:
   for side in [-1,1]:
    a.draw_line(shoulder+Vector2(side*8,-3),shoulder+Vector2(side*18,5),cloth.lightened(0.28),8)
    a.draw_circle(shoulder+Vector2(side*12,-2),2.5,Color("#b7a27d"))
  elif class_id in ["mage","elementalist","necromancer","witch","blood_mage","spirit_caller"]:
   a.draw_arc(shoulder+Vector2(0,-3),16,PI,TAU,20,cloth.lightened(0.36),2)
 a.draw_line(shoulder+Vector2(-7,3),hip+Vector2(-5,-1),steel.lightened(0.28),2)
 for i in range(3): a.draw_line(hip+Vector2(-7,-2-i*4),hip+Vector2(7,-2-i*4),steel.darkened(0.3),1)
 a.draw_line(hip+Vector2(-9,-1),hip+Vector2(9,-1),Color('#352b24'),4)
 a.draw_rect(Rect2(hip+Vector2(-2,-3),Vector2(4,4)),Color('#b39862'))
 var head := shoulder+Vector2(aim.x*2,-10)
 a.draw_circle(head,7.5,skin)
 var hair: Color = HAIR[clampi(int(appearance.get('hair',0)),0,4)]
 a.draw_arc(head,7,-PI,0,12,hair,5)
 if a.is_player:
  if class_id in ["necromancer","witch","mage","priest","spirit_caller","blood_mage"]:
   var hood := PackedVector2Array([head+Vector2(-11,3),head+Vector2(-10,-9),head+Vector2(0,-17),head+Vector2(10,-9),head+Vector2(11,3),head+Vector2(6,-8),head+Vector2(-6,-8)])
   a.draw_colored_polygon(hood,cloth.darkened(0.30))
   a.draw_arc(head,10,0,PI,16,cloth.lightened(0.3),2)
  elif class_id in ["warrior","paladin","dark_knight","guardian"]:
   a.draw_arc(head+Vector2(0,-2),10,PI,TAU,16,steel.lightened(0.20),7)
   a.draw_line(head+Vector2(0,-12),head+Vector2(0,4),steel.lightened(0.45),2)
  elif class_id in ["hunter","archer","rogue","assassin"]:
   a.draw_line(head+Vector2(-10,-6),head+Vector2(9,-6),cloth.lightened(0.18),5)
   a.draw_line(head+Vector2(7,-8),head+Vector2(15,-16),cloth,3)
  elif class_id == "plague_doctor":
   a.draw_colored_polygon(PackedVector2Array([head+Vector2(-5,0),head+Vector2(15,3),head+Vector2(-5,7)]),Color("#b5b09b"))
   a.draw_circle(head+Vector2(-2,-1),3,Color("#9cc9a3"))
  elif class_id in ["barbarian","shaman"]:
   for side in [-1,1]:
    a.draw_line(head+Vector2(side*6,-7),head+Vector2(side*13,-16),Color("#e4d1a1"),4)
  elif class_id == "monk":
   a.draw_arc(head,8,PI,TAU,18,Color("#b89c65"),2)
 if a.is_player and gear(a,'head')!=null:
  var helmet=gear(a,'head').tint.darkened(0.2)
  a.draw_arc(head,9,-PI,0,12,helmet,7)
  a.draw_line(head+Vector2(-8,-1),head+Vector2(-7,6),helmet,3)
  a.draw_line(head+Vector2(8,-1),head+Vector2(7,6),helmet,3)
 if a.is_player and gear(a,'shoulders')!=null:
  var color=gear(a,'shoulders').tint
  a.draw_circle(shoulder+Vector2(-11,2),6,color.darkened(0.2)); a.draw_circle(shoulder+Vector2(11,2),6,color)
 if a.is_player and gear(a,'feet')!=null:
  var color=gear(a,'feet').tint.darkened(0.35)
  a.draw_line(Vector2(-9+stride,-2),Vector2(-2+stride,1),color,7)
  a.draw_line(Vector2(5-stride,-2),Vector2(12-stride,1),color,7)
 if int(appearance.get('hair_style',0)) == 1: a.draw_line(head+Vector2(-6,0),head+Vector2(-7,10),hair,5)
 if int(appearance.get('hair_style',0)) == 2: a.draw_line(head+Vector2(0,-7),head+Vector2(0,-12),hair,5)
 var eye := head+aim*4+Vector2(0,-1)
 a.draw_line(eye+Vector2(-2,0),eye+Vector2(2,0),Color('#272526') if a.is_player else Color('#e56838'),2)
 var hand := shoulder+Vector2(11,10)+lean
 a.draw_line(shoulder+Vector2(9,2),hand,steel.darkened(0.1),6)
 a.draw_circle(hand,3,skin)
 var swing: float = (a.attack_time / 0.4 - 0.5) * 2.4 if a.attack_time > 0 else 0
 var weapon_aim := aim.rotated(swing)
 var weapon_type: String = a.state.ITEMS[a.state.equipment].visual_type if a.is_player else 'sword'
 var bow: bool = weapon_type == 'bow'
 var caster: bool = weapon_type == 'staff'
 var blade: Color = a.state.ITEMS[a.state.equipment].tint if a.is_player else Color('#8e8676')
 if bow:
  a.draw_arc(hand,20,aim.angle()-PI/2,aim.angle()+PI/2,18,Color('#9f7c4c'),3)
  a.draw_line(hand+aim.orthogonal()*20,hand-aim.orthogonal()*20,Color('#c3b392'),1)
  a.draw_line(hand-aim*8,hand+aim*28,Color('#b8b9af'),2)
 elif caster:
  a.draw_line(hand+Vector2(-8,17),hand+Vector2(4,-24),Color('#766046'),4)
  var jewel := hand+Vector2(4,-24)
  a.draw_circle(jewel,6,blade)
  a.draw_arc(jewel,10,0,TAU,16,Color(blade,0.3),2)
 elif weapon_type == 'fists':
  a.draw_circle(hand+weapon_aim*7,5,Color('#c0ad7c'))
 else:
  a.draw_line(hand-weapon_aim*5,hand+weapon_aim*30,blade.darkened(0.3),5)
  a.draw_line(hand,hand+weapon_aim*32,blade.lightened(0.25),2)
  a.draw_line(hand-weapon_aim.orthogonal()*6,hand+weapon_aim.orthogonal()*6,Color('#ac8c50'),3)
  if class_id in ['barbarian','assassin']:
   var other := shoulder+Vector2(-13,11)
   a.draw_line(other,other+weapon_aim.rotated(-0.5)*24,blade,3)
 var offhand: String = a.state.bag.equipment.off_hand if a.is_player else ''
 if not offhand.is_empty():
  var center := shoulder+Vector2(-14,12)
  a.draw_colored_polygon(PackedVector2Array([center+Vector2(-8,-10),center+Vector2(8,-10),center+Vector2(6,6),center+Vector2(0,12),center+Vector2(-7,6)]),cloth.lightened(0.12))
  a.draw_line(center+Vector2(0,-8),center+Vector2(0,8),Color('#ba9b62'),2)
 if a.attack_time > 0 and a.windup <= 0:
  a.draw_arc(Vector2(0,-18),85 if a.empowered else 49,aim.angle()-0.9,aim.angle()+0.9,18,Color(1,0.72,0.35,a.attack_time*2),3)
 if pose == 'cast':
  var pulse := sin(Time.get_ticks_msec()*0.012)
  var cast_color:Color={"necromancer":Color("#91d6ba"),"mage":Color("#71b3ff"),"blood_mage":Color("#e55a61"),"paladin":Color("#ffe4a3"),"elementalist":Color("#86cbec"),"druid":Color("#a5e694")}.get(class_id,Color("#aab9fa"))
  a.draw_circle(hand,8+pulse*2,Color(cast_color,0.2))
  a.draw_arc(hand,11+pulse*2,0,TAU,20,Color(cast_color,0.72),2)
  for i in range(5):
   var ray := Vector2.from_angle(TAU*i/5+Time.get_ticks_msec()*0.001)*15
   a.draw_circle(hand+ray,1.4,cast_color)
  a.draw_circle(hand,3,Color(0.92,0.97,1))
static func gear(actor: Node2D,slot: String):
 var id: String=actor.state.bag.equipment.get(slot,'')
 if id.is_empty() or not actor.state.bag.items.has(id): return null
 return actor.state.ITEMS[actor.state.bag.items[id].definition_id]
