extends PanelContainer
var target: Node2D
var displayed_hp:=0.0
var name_label: Label
var detail_label: Label
var health: ProgressBar
var health_label: Label
func _ready():
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	custom_minimum_size=Vector2(350,84)
	var frame:=StyleBoxFlat.new()
	frame.bg_color=Color(0.032,0.026,0.027,0.95)
	frame.border_color=Color("#86634a")
	frame.set_border_width_all(2)
	frame.set_corner_radius_all(4)
	add_theme_stylebox_override("panel",frame)
	var box=VBoxContainer.new(); box.mouse_filter=Control.MOUSE_FILTER_IGNORE; add_child(box)
	name_label=Label.new(); name_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; name_label.add_theme_font_size_override("font_size",18); box.add_child(name_label)
	health=ProgressBar.new(); health.custom_minimum_size.y=13; health.show_percentage=false; health.mouse_filter=Control.MOUSE_FILTER_IGNORE
	var dark_frame:=StyleBoxFlat.new()
	dark_frame.bg_color=Color("#100b0c")
	dark_frame.border_color=Color("#655443")
	dark_frame.set_border_width_all(1)
	var blood:=StyleBoxFlat.new()
	blood.bg_color=Color("#a42931")
	blood.border_color=Color("#dc6551")
	blood.set_border_width_all(1)
	health.add_theme_stylebox_override("background",dark_frame)
	health.add_theme_stylebox_override("fill",blood)
	box.add_child(health)
	health_label=Label.new(); health_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; box.add_child(health_label)
	detail_label=Label.new(); detail_label.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER; detail_label.add_theme_font_size_override("font_size",12); detail_label.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART; box.add_child(detail_label)
	for child in box.get_children(): child.mouse_filter=Control.MOUSE_FILTER_IGNORE
	visible=false
func eligible(enemy,world) -> bool:
	return is_instance_valid(enemy) and not enemy.dead and enemy.visible and enemy.position.distance_to(world.player.position)<=700
func update_target(world,cursor: Vector2,delta: float,enabled: bool=true) -> void:
	if not is_instance_valid(world) or not is_instance_valid(world.player): target=null; visible=false; return
	var chosen: Node2D=null
	var best=75.0
	for enemy in world.enemies:
		if not eligible(enemy,world): continue
		var distance: float=enemy.position.distance_to(cursor)
		if distance<best: best=distance; chosen=enemy
	if chosen==null and eligible(target,world): chosen=target
	if chosen==null:
		best=300.0
		for enemy in world.enemies:
			if eligible(enemy,world) and enemy.position.distance_to(world.player.position)<best:
				best=enemy.position.distance_to(world.player.position); chosen=enemy
	if chosen!=target:
		target=chosen
		if target!=null: displayed_hp=target.hp
	visible=enabled and target!=null and not world.player.dead
	if target==null: return
	displayed_hp=lerpf(displayed_hp,float(target.hp),1-exp(-maxf(0,delta)*12))
	health.max_value=maxf(1,target.max_health); health.value=displayed_hp
	health_label.text="%.0f / %.0f" % [maxf(0,target.hp),target.max_health]
	var profile: Dictionary=target.enemy_profile()
	name_label.text=target.definition.title+ (" · BOSS · Faz %d" % profile.phase if target.is_boss else "")
	name_label.modulate=Color("e9b761") if target.is_boss else Color("e4d5c4")
	var info: Array[String]=[]
	info.append({"melee":"Yakın dövüş","caster":"Büyücü / menzilli","charger":"Hücumcu","summoner":"Çağırıcı"}.get(profile.behavior,profile.behavior))
	info.append("Zırh %.0f" % target.definition.armor)
	for element in target.definition.resistances:
		info.append("%s %d%%" % [element,int(target.definition.resistances[element]*100)])
	if target.definition.resistances.is_empty(): info.append("Element direnci yok")
	for status in target.statuses: info.append(status)
	detail_label.text=" · ".join(info)
