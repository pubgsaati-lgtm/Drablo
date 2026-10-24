extends Node
const Data=preload("res://addons/drablo_toolkit/playtest_data.gd")
var request: Dictionary={}
var state
var world
var label: Label
func _ready():
	if request.is_empty():
		var parsed=JSON.parse_string(FileAccess.get_file_as_string(Data.REQUEST_PATH)) if FileAccess.file_exists(Data.REQUEST_PATH) else Data.defaults()
		if parsed is Dictionary:request=parsed
	var error=Data.validate(request)
	if not error.is_empty():push_error(error);return
	state=preload("res://systems/character/game_state.gd").new();state.new_character("Toolkit Test",request["class"])
	state.level=100;state.gold=1000
	world=preload("res://scenes/world/world.tscn").instantiate();world.state=state;world.map_path="res://data/maps/"+request.map+".json";add_child(world)
	if request.item!="":
		var id=state.bag.add_item(request.item)
		if id!="" and not state.ITEMS[request.item].slots.is_empty():state.equip(id,state.ITEMS[request.item].slots[0])
	if request.enemy!="":world.spawn_region_enemy("toolkit_preview_enemy",world.map_definition.enemy_definition("res://data/enemies/"+request.enemy+".tres"),world.player.position+Vector2(160,0))
	if request.skill!="":
		for id in state.skills.catalog:state.skills.ranks[id]=state.skills.catalog[id].max_rank
		state.mana=state.max_mana();state.stamina=state.stats().max_stamina
	if request.weather in state.weather.COLD_STATES:state.weather.season="winter"
	elif request.weather=="heatwave":state.weather.season="summer"
	state.weather.set_weather(request.weather,3600)
	var canvas=CanvasLayer.new();add_child(canvas)
	label=Label.new();label.position=Vector2(20,20);label.mouse_filter=Control.MOUSE_FILTER_IGNORE;canvas.add_child(label)
	world.notice.connect(func(message):label.tooltip_text=message)
func _process(_delta):
	if state==null or label==null:return
	label.text="TOOLKIT · Kayıt dosyalarına erişmeyen test
WASD: hareket · Sol tık: saldırı · 1: seçili skill · F6: kaynakları yenile
HP %.0f / %.0f · Mana %.0f · %s" % [state.hp,state.max_hp(),state.mana,request.map]
func _unhandled_input(event):
	if world==null or not event is InputEventKey or not event.pressed or event.echo:return
	if event.keycode==KEY_1 and request.skill!="":world.player.skill_runtime.cast(request.skill)
	if event.keycode==KEY_F6:
		state.hp=state.max_hp();world.player.hp=state.hp;state.mana=state.max_mana();state.stamina=state.stats().max_stamina;state.skills.cooldowns.clear()
