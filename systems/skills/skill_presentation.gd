extends RefCounted
const RATE=22050
static func profile(class_id: String, skill_id: String, effect: Dictionary = {}) -> Dictionary:
	var seed_value: int=0
	for code in (class_id+":"+skill_id).to_utf32_buffer():seed_value=(seed_value*31+code)%2147483647
	var kind: String=effect.get("type","buff")
	var element: String=effect.get("element","")
	if element=="" and effect.get("pulse") is Array and not effect.pulse.is_empty(): element=effect.pulse[0].get("element","")
	if element=="":element={"necromancer":"shadow","paladin":"holy","priest":"holy","druid":"nature","hunter":"nature","shaman":"nature","assassin":"poison","pyromancer":"fire","cryomancer":"cold","plague_doctor":"poison","witch":"shadow","blood_mage":"fire","dark_knight":"shadow","spirit_caller":"cold","mage":"lightning","elementalist":"lightning","monk":"holy","archer":"nature","rogue":"poison"}.get(class_id,"physical")
	var colors={"physical":Color(.85,.65,.35),"fire":Color(1,.25,.08),"cold":Color(.4,.8,1),"lightning":Color(.8,.75,1),"poison":Color(.45,.8,.15),"shadow":Color(.65,.25,.85),"bone":Color(.8,.85,.65),"holy":Color(1,.9,.5),"nature":Color(.25,.8,.5)}
	var glyph="rune"
	if kind in ["attack","execute","bleed","dash"]:glyph="slash"
	elif kind in ["projectile","chain","drain"]:glyph="spokes"
	elif kind in ["heal","heal_party","revive_party"]:glyph="cross"
	elif kind in ["trap","zone","mark"]:glyph="polygon"
	var base={"physical":130,"fire":190,"cold":620,"lightning":880,"poison":240,"shadow":95,"bone":160,"holy":520,"nature":330}.get(element,220)
	return {"seed":seed_value,"element":element,"color":colors.get(element,Color(.6,.7,1)),"glyph":glyph,"points":3+seed_value%6,"frequency":float(base)*(1.0+float(seed_value%37)/60.0),"duration":.24+float(seed_value%17)/100.0,"harmonic":2+seed_value%4,"noise":.35 if glyph=="slash" else .08,"bend":-.4 if glyph=="slash" else .2}
static func synthesize(p: Dictionary) -> AudioStreamWAV:
	var count=int(RATE*p.duration)
	var bytes=PackedByteArray();bytes.resize(count*2)
	var rng=RandomNumberGenerator.new();rng.seed=int(p.seed)
	var phase=0.0
	for i in range(count):
		var t=float(i)/RATE;var fraction=float(i)/count
		phase+=TAU*p.frequency*(1+p.bend*fraction)/RATE
		var envelope=sin(PI*fraction)*exp(-3*fraction)
		var sample=(sin(phase)*.65+sin(phase*p.harmonic)*.2+rng.randf_range(-1,1)*p.noise)*envelope*.7
		bytes.encode_s16(i*2,int(clampf(sample,-1,1)*32767))
	var stream=AudioStreamWAV.new();stream.mix_rate=RATE;stream.format=AudioStreamWAV.FORMAT_16_BITS;stream.data=bytes
	return stream
