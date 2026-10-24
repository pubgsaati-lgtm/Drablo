extends SceneTree
var failures := 0
func check(ok: bool, label: String):
	print(('PASS: ' if ok else 'FAIL: ') + label)
	if not ok: failures += 1
func _initialize(): call_deferred("run")
func run():
	var model = preload('res://systems/world/map_definition.gd').new()
	model.load_map()
	var data: Dictionary = model.data.duplicate(true)
	data.terrain = [{'id':'paint_test','position':[0,0],'size':[200,100],'kind':'stone','layer':-2}]
	data.lights = [{'id':'lamp_test','position':[20,30],'color':[1,0.5,0.2],'energy':1.5,'radius':200}]
	check(model.validate(data),'authored map remains valid')
	var bad = data.duplicate(true); bad.terrain[0].size = [-2,100]
	check(not model.validate(bad),'negative terrain dimensions rejected')
	bad = data.duplicate(true); bad.lights[0].energy = 99
	check(not model.validate(bad),'unbounded light rejected')
	bad = data.duplicate(true); bad.props[0].rotation = 'bad'
	check(not model.validate(bad),'invalid prop rotation rejected')
	bad = data.duplicate(true); bad.lights[0].id = data.terrain[0].id
	check(not model.validate(bad),'decoration IDs unique across categories')
	bad = data.duplicate(true); bad.walls=[{'id':'wall_bad','position':[0,0],'length':-2,'thickness':20,'rotation':0}]
	check(not model.validate(bad),'invalid wall length rejected')
	bad = data.duplicate(true); bad.weather_zones=[{'id':'zone_bad','position':[0,0],'radius':-1,'state':'rain','temperature_offset':0,'priority':0}]
	check(not model.validate(bad),'invalid weather zone rejected')
	var document = preload('res://addons/drablo_toolkit/map_document.gd').new()
	check(document.load_data(data),'editor loads authored map')
	check(document.update_entry('props',0,{'rotation':45,'scale':2,'layer':3}),'prop transform edits commit')
	check(document.undo() and document.redo(),'authoring history restores transforms')
	check(document.add_entry('lights',{'id':'second_lamp','position':[0,0],'color':[0.2,0.4,1],'energy':2,'radius':100}),'editor places light')
	var decoration = preload('res://scenes/world/map_decoration.gd').new()
	root.add_child(decoration)
	decoration.configure(document.data,null)
	check(decoration.get_child_count()==3 and decoration.get_node('lamp_test').energy==1.5,'runtime creates terrain and authored light nodes')
	var prop := Node2D.new(); decoration.apply_prop(prop,document.data.props[0])
	check(prop.rotation_degrees==45 and prop.scale==Vector2(2,2) and prop.z_index==3,'runtime applies prop transform')
	prop.free(); decoration.free()
	var editor = preload('res://addons/drablo_toolkit/map_editor.gd').new()
	root.add_child(editor)
	check(editor.canvas != null,'editor controls instantiate headlessly')
	editor.document.load_data(data)
	editor.canvas.size=Vector2(600,400)
	editor.canvas.mode='water'
	var click := InputEventMouseButton.new(); click.button_index=MOUSE_BUTTON_LEFT; click.pressed=true; click.position=editor.canvas.to_screen(Vector2(100,100))
	editor.canvas._gui_input(click)
	check(editor.document.data.terrain.size()==2 and editor.document.data.terrain[1].kind=='water','canvas placement authors real terrain')
	editor.canvas.mode='light'; editor.canvas._gui_input(click)
	check(editor.document.data.lights.size()==2,'canvas places real light entry')
	check(document.save_to('user://map_authoring',true).is_empty(),'authored JSON saves atomically')
	var saved = JSON.parse_string(FileAccess.get_file_as_string('user://map_authoring/'+data.id+'.json'))
	check(model.validate(saved) and saved.props[0].rotation==45 and saved.lights.size()==2,'saved map preserves transforms and lighting')
	editor.canvas.mode='wall'; editor.canvas.prop_rotation=30; editor.canvas._gui_input(click)
	check(editor.document.data.walls.size()==1,'canvas authors rotated wall')
	editor.canvas.mode='portal'; editor.canvas.portal_target=Vector2(500,200); editor.canvas._gui_input(click)
	check(editor.document.data.portals.back().target==[500.0,200.0],'canvas authors portal destination')
	editor.canvas.mode='landmark'; editor.canvas._gui_input(click)
	check(editor.document.data.landmarks.back().service=='shelter','canvas authors landmark service')
	var walls=preload('res://scenes/world/map_decoration.gd').new(); root.add_child(walls); walls.configure(editor.document.data,null)
	var wall=walls.get_node('wall_0')
	check(wall is StaticBody2D and wall.collision_layer==1 and wall.get_child(0).shape.size==Vector2(200,20),'wall creates actual blocking rectangle')
	check(not walls.navigation_obstacles(editor.document.data).is_empty(),'wall supplies navigation obstacle chain')
	walls.free()
	check(editor.document.save_to('user://map_authoring',true).is_empty(),'wall portal landmark persist')
	editor.canvas.mode='zone'; editor.canvas.zone_state='blizzard'; editor.canvas.zone_temperature=-8; editor.canvas._gui_input(click)
	check(editor.document.data.weather_zones.size()==1,'canvas places weather zone')
	var weather=preload('res://systems/weather/weather_model.gd').new()
	var helper=preload('res://systems/world/map_weather.gd')
	var local=helper.exposure(editor.document.data,Vector2(100,100),weather,false)
	check(local.state=='blizzard' and local.snow and local.temperature<weather.exposure().temperature,'zone changes real exposure')
	check(helper.exposure(editor.document.data,Vector2(100,100),weather,true).precipitation==0,'zone preserves indoor shelter')
	check(helper.exposure(editor.document.data,Vector2(1500,1000),weather,false).state==weather.state,'leaving zone restores global weather')
	var region={'climate':{'preferred_weather':'snow','temperature_offset':-12,'indoors':false}}
	check(helper.exposure(region,Vector2.ZERO,weather).snow and helper.exposure(region,Vector2.ZERO,weather).temperature<weather.exposure().temperature,'region climate affects exposure')
	region.climate.indoors=true
	check(helper.exposure(region,Vector2.ZERO,weather).indoors and helper.exposure(region,Vector2.ZERO,weather).wind==0,'interior region provides real shelter')
	bad=data.duplicate(true); bad.region_level=1.5
	check(not model.validate(bad),'fractional region level rejected')
	bad=data.duplicate(true); bad.climate={'temperature_offset':100}
	check(not model.validate(bad),'extreme climate rejected')
	check(editor.canvas.prop_texture('house') is Texture2D,'canvas uses real house texture preview')
	var weather_editor=preload('res://addons/drablo_toolkit/weather_editor.gd').new(); root.add_child(weather_editor)
	weather_editor.fields.temperature.value=-20
	check(weather_editor.apply_selected() and weather_editor.states[weather_editor.picker.get_item_text(0)].temperature==-20,'weather form edits runtime definition')
	check(weather_editor.save_to('user://weather_authoring.json',true).is_empty(),'weather form saves valid runtime JSON')
	weather_editor.free()
	editor.free()
	quit(1 if failures else 0)
