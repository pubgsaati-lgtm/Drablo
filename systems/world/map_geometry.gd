extends RefCounted
static func polygon(entry: Dictionary) -> PackedVector2Array:
 var points=PackedVector2Array()
 for p in entry.get('points',[]): points.append(Vector2(p[0],p[1]))
 return points
static func valid(entry: Dictionary) -> bool:
 if not entry.get('points') is Array or entry.points.size()<3 or entry.points.size()>64: return false
 var points=PackedVector2Array()
 for p in entry.points:
  if not p is Array or p.size()!=2: return false
  for n in p:
   if not(n is float or n is int) or not is_finite(float(n)) or absf(n)>1000: return false
  var point=Vector2(p[0],p[1])
  if points.has(point): return false
  if absf(point.x+entry.position[0])>1700 or absf(point.y+entry.position[1])>1100: return false
  points.append(point)
 for i in range(points.size()):
  var next=(i+1)%points.size()
  for j in range(i+1,points.size()):
   var last=(j+1)%points.size()
   if i==j or next==j or last==i: continue
   if Geometry2D.segment_intersects_segment(points[i],points[next],points[j],points[last])!=null: return false
 return Geometry2D.triangulate_polygon(points).size()>0
static func sheltered(data: Dictionary,at: Vector2) -> bool:
 for room in data.get('interiors',[]):
  if Geometry2D.is_point_in_polygon(at-Vector2(room.position[0],room.position[1]),polygon(room)): return true
 return false
static func block_navigation(data: Dictionary,navigation) -> void:
 for entry in data.get('collisions',[]):
  var points=polygon(entry); var center=Vector2(entry.position[0],entry.position[1])
  for x in range(navigation.grid.region.position.x,navigation.grid.region.end.x):
   for y in range(navigation.grid.region.position.y,navigation.grid.region.end.y):
    var point=Vector2(x,y)*navigation.CELL-center
    var blocked=Geometry2D.is_point_in_polygon(point,points)
    if not blocked:
     for i in range(points.size()):
      if Geometry2D.get_closest_point_to_segment(point,points[i],points[(i+1)%points.size()]).distance_to(point)<23:
       blocked=true; break
    if blocked: navigation.grid.set_point_solid(Vector2i(x,y))
static func expanded_spawns(data: Dictionary) -> Array:
 var result: Array=data.get('spawns',[]).duplicate(true)
 for zone in data.get('spawn_areas',[]):
  for i in range(int(zone.count)):
   var angle=TAU*float(i)/float(zone.count)
   var offset=Vector2.from_angle(angle)*float(zone.radius)*0.65
   result.append({'id':zone.id+'_'+str(i),'definition':zone.definition,'position':[zone.position[0]+offset.x,zone.position[1]+offset.y]})
 return result
