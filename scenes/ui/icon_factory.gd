@tool
extends RefCounted
# Original procedural item icons. Pure presentation; resource and save schema unchanged.
const SIZE := 56
static var cache: Dictionary = {}

static func icon(id:String,kind:String,visual:String,tint:Color) -> Texture2D:
	var key := "%s/%s/%s/%s" % [id,kind,visual,tint.to_html()]
	if cache.has(key): return cache[key]
	var img := Image.create(SIZE,SIZE,false,Image.FORMAT_RGBA8)
	img.fill(Color(0,0,0,0))
	var light := Color("#d7c79f")
	var iron := Color("#8496a4")
	var shadow := Color("#303944")
	var gold := Color("#c7a15b")
	var glass := Color("#76b2c4")
	var outline := tint.darkened(0.60)
	_disc(img,Vector2i(28,29),24,Color(tint,0.10))
	_stroke(img,Vector2i(7,48),Vector2i(49,48),1,Color(tint,0.34))
	var subject:=id.to_lower()+" "+kind.to_lower()+" "+visual.to_lower()
	if "sword" in subject or "blade" in subject or "kılıç" in subject:
		_stroke(img,Vector2i(15,42),Vector2i(40,13),5,shadow)
		_stroke(img,Vector2i(16,41),Vector2i(40,13),3,iron)
		_stroke(img,Vector2i(21,33),Vector2i(35,18),1,light)
		_stroke(img,Vector2i(13,34),Vector2i(26,45),3,gold)
		_stroke(img,Vector2i(12,47),Vector2i(19,40),3,iron)
	elif "staff" in subject or "wand" in subject or "asa" in subject:
		_stroke(img,Vector2i(18,48),Vector2i(35,13),4,shadow)
		_stroke(img,Vector2i(18,48),Vector2i(35,13),2,gold)
		_disc(img,Vector2i(36,12),9,Color(tint,0.27))
		_disc(img,Vector2i(36,12),5,glass)
		_stroke(img,Vector2i(30,12),Vector2i(42,12),1,light)
	elif "bow" in subject or "yay" in subject:
		for i in range(28):
			var a:float=-1.2+float(i)/27*2.4
			_point(img,Vector2i(roundi(25+sin(a)*15),roundi(28+cos(a)*19)),gold)
		_stroke(img,Vector2i(11,35),Vector2i(39,35),1,light)
		_stroke(img,Vector2i(22,35),Vector2i(43,17),2,iron)
	elif "ring" in subject or "yüzük" in subject:
		_disc(img,Vector2i(28,30),14,gold)
		_disc(img,Vector2i(28,30),9,Color(0,0,0,0))
		_box(img,Rect2i(24,12,8,9),tint)
		_disc(img,Vector2i(28,15),3,light)
	elif "potion" in subject or "water" in subject or "tea" in subject or "iksir" in subject or "medicine" in subject or "su " in subject:
		_box(img,Rect2i(21,13,14,7),gold)
		_box(img,Rect2i(17,20,22,27),Color(glass,0.75))
		_box(img,Rect2i(19,31,18,14),Color(tint,0.83))
		_stroke(img,Vector2i(21,24),Vector2i(21,40),1,light)
	elif "shield" in subject or "kalkan" in subject:
		for i in range(27):
			_stroke(img,Vector2i(14+i%2,14+i),Vector2i(42-i%2,14+i),1,shadow if i<12 else iron)
		_stroke(img,Vector2i(28,13),Vector2i(28,44),3,gold)
		_disc(img,Vector2i(28,28),5,tint)
	elif "helmet" in subject or "helm" in subject or "miğfer" in subject:
		_disc(img,Vector2i(28,29),17,iron)
		_box(img,Rect2i(12,28,32,8),shadow)
		_stroke(img,Vector2i(28,12),Vector2i(28,43),3,light)
	elif "book" in subject or "map" in subject or "scroll" in subject or "kitap" in subject or "harita" in subject:
		_box(img,Rect2i(13,14,30,30),Color("#8a6943"))
		_stroke(img,Vector2i(18,18),Vector2i(18,41),2,gold)
		_stroke(img,Vector2i(23,22),Vector2i(37,22),1,light)
		_stroke(img,Vector2i(23,29),Vector2i(36,29),1,light)
		_stroke(img,Vector2i(23,36),Vector2i(34,36),1,light)
	elif "rune" in subject or "gem" in subject or "ruby" in subject or "sapphire" in subject or "taş" in subject:
		for i in range(13):
			_stroke(img,Vector2i(28,8+i*2),Vector2i(12+i if i<7 else 12+(12-i),21+i*2),1,tint)
		_stroke(img,Vector2i(28,8),Vector2i(44,28),2,light)
		_stroke(img,Vector2i(44,28),Vector2i(28,48),2,tint)
		_stroke(img,Vector2i(28,48),Vector2i(12,28),2,tint)
		_stroke(img,Vector2i(12,28),Vector2i(28,8),2,light)
	elif kind=="skill":
		var seed_value:=absi(id.hash())
		_disc(img,Vector2i(28,28),17,Color(tint,0.24))
		_disc(img,Vector2i(28,28),10,Color(tint,0.55))
		_disc(img,Vector2i(28,28),5,light)
		var blades:=4+int(seed_value%5)
		for i in range(blades):
			var angle:=TAU*float(i)/blades + float(seed_value%29)*0.04
			var direction:=Vector2.from_angle(angle)
			var inner:=Vector2i(28,28)+Vector2i(roundi(direction.x*10),roundi(direction.y*10))
			var outer:=Vector2i(28,28)+Vector2i(roundi(direction.x*22),roundi(direction.y*22))
			_stroke(img,inner,outer,2,tint)
			_disc(img,outer,2,light)
	elif "wood" in subject or "odun" in subject:
		for i in range(3):
			_stroke(img,Vector2i(13,21+i*7),Vector2i(42,30+i*5),5,shadow)
			_stroke(img,Vector2i(13,21+i*7),Vector2i(42,30+i*5),3,Color("#977049"))
	else:
		# A heraldic icon for armor, supplies, herbs and other items.
		_box(img,Rect2i(15,15,26,30),Color(outline,0.75))
		_box(img,Rect2i(18,18,20,24),Color(tint,0.55))
		_stroke(img,Vector2i(28,19),Vector2i(28,40),2,light)
		_stroke(img,Vector2i(20,29),Vector2i(36,29),2,light)
	var result:=ImageTexture.create_from_image(img)
	cache[key]=result
	return result

static func _point(img:Image,at:Vector2i,tint:Color) -> void:
	if at.x>=0 and at.y>=0 and at.x<SIZE and at.y<SIZE:img.set_pixelv(at,tint)
static func _box(img:Image,r:Rect2i,tint:Color) -> void:
	img.fill_rect(r,tint)
static func _disc(img:Image,c:Vector2i,r:int,tint:Color) -> void:
	for y in range(maxi(0,c.y-r),mini(SIZE,c.y+r+1)):
		for x in range(maxi(0,c.x-r),mini(SIZE,c.x+r+1)):
			if (x-c.x)*(x-c.x)+(y-c.y)*(y-c.y)<=r*r:_point(img,Vector2i(x,y),tint)
static func _stroke(img:Image,a:Vector2i,b:Vector2i,r:int,tint:Color) -> void:
	var steps:=maxi(1,maxi(absi(b.x-a.x),absi(b.y-a.y)))
	for i in range(steps+1):
		var q:=Vector2i(roundi(lerpf(a.x,b.x,float(i)/steps)),roundi(lerpf(a.y,b.y,float(i)/steps)))
		for yy in range(-r,r+1):
			for xx in range(-r,r+1):
				if xx*xx+yy*yy<=r*r:_point(img,q+Vector2i(xx,yy),tint)
