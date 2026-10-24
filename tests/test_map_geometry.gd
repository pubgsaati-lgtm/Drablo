extends SceneTree
var failures:=0
func check(ok:bool,label:String):
 print(('PASS: ' if ok else 'FAIL: ')+label)
 if not ok: failures+=1
func _initialize(): call_deferred('run')
func run():
 var geometry=preload('res://systems/world/map_geometry.gd')
 var model=preload('res://systems/world/map_definition.gd').new(); model.load_map()
 var data=model.data.duplicate(true)
 var shape={'id':'polygon_probe','position':[0,0],'points':[[-100,-100],[100,-100],[100,100],[-100,100]]}
 data.collisions=[shape]; data.interiors=[{'id':'room_probe','position':[300,0],'points':shape.points}]
 data.spawn_areas=[{'id':'area_probe','position':[500,500],'radius':100,'count':3,'definition':'res://data/enemies/grave_guard.tres'}]
 check(model.validate(data),'geometry map validates')
 var bad=shape.duplicate(true); bad.points=[[-100,-100],[100,100],[100,-100],[-100,100]]
 check(not geometry.valid(bad),'self intersection rejected')
 check(geometry.sheltered(data,Vector2(300,0)) and not geometry.sheltered(data,Vector2.ZERO),'interior polygon bounds shelter')
 var navigation=preload('res://systems/ai/world_navigation.gd').new(); geometry.block_navigation(data,navigation)
 check(navigation.grid.is_point_solid(Vector2i.ZERO),'polygon blocks navigation grid')
 var route=navigation.path(Vector2(-200,0),Vector2(200,0)); var outside=true
 for point in route:
  if absf(point.x)<100 and absf(point.y)<100: outside=false
 check(not route.is_empty() and outside,'route avoids polygon interior')
 check(geometry.expanded_spawns(data).size()==data.spawns.size()+3,'spawn area expands deterministic actors')
 var decor=preload('res://scenes/world/map_decoration.gd').new(); root.add_child(decor); decor.configure(data,null)
 check(decor.get_node('polygon_probe').get_child(0) is CollisionPolygon2D,'actual polygon collider created')
 var document=preload('res://addons/drablo_toolkit/map_document.gd').new(); document.load_data(data)
 var canvas=preload('res://addons/drablo_toolkit/map_canvas.gd').new(); canvas.document=document; root.add_child(canvas)
 canvas.polygon_mode='interior'; canvas.polygon_points.assign([Vector2(700,0),Vector2(800,0),Vector2(800,100)])
 check(canvas.finish_polygon() and document.data.interiors.size()==2,'canvas completes authored polygon')
 check(document.move_entry('interiors',1,Vector2(600,0)) and document.undo() and document.redo(),'polygon move undo redo')
 check(document.remove_entry('interiors',1),'polygon deletion')
 var state=preload('res://systems/character/game_state.gd').new(); state.new_character('Geometry')
 var world=preload('res://scenes/world/world.gd').new(); world.state=state
 # Exercise exact expanded-spawn lookup used by both world ready and respawn tick.
 world.map_definition.data=data
 var spawn=geometry.expanded_spawns(data).back(); var definition=load(spawn.definition)
 preload('res://systems/world/respawn_system.gd').on_death(state,data.id,spawn.id,definition)
 check(preload('res://systems/world/respawn_system.gd').tick(world,600).size()==1,'respawn resolves generated area spawn')
 world.free()
 var path='res://data/maps/geometry_runtime_probe.json'
 var file=FileAccess.open(path,FileAccess.WRITE); file.store_string(JSON.stringify(data)); file.close()
 var live=preload('res://scenes/world/world.gd').new(); live.state=state; live.map_path=path; root.add_child(live); live.set_process(false)
 check(live.enemies.size()==geometry.expanded_spawns(data).size(),'actual world ready creates expanded spawn actors')
 check(live.navigation.grid.is_point_solid(Vector2i.ZERO),'actual world navigation incorporates geometry')
 var context=preload('res://systems/world/map_weather.gd').exposure(data,Vector2(300,0),state.weather,false)
 check(context.indoors and context.precipitation==0,'interior integration suppresses actual exposure')
 live.free(); DirAccess.remove_absolute(path)
 canvas.free(); decor.free()
 quit(1 if failures else 0)
