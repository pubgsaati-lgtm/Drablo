extends RefCounted
const Definition=preload("res://systems/ai/enemy_definition.gd")
static func key(region: String,base: String) -> String:
 return "r_"+(region+"/"+base).sha256_text().left(32)
static func spawn_id(state: RefCounted,region: String,base: String) -> String:
 var record: Dictionary=state.quest_flags.get("respawns",{}).get(key(region,base),{})
 var generation=int(record.get("generation",0))
 return base if generation==0 else key(region,base)+"_g"+str(generation)
static func on_death(state: RefCounted,region: String,base: String,definition: Resource) -> bool:
 if definition.boss or definition.respawn_seconds<=0: return false
 if not state.quest_flags.has("respawns"): state.quest_flags.respawns={}
 var id=key(region,base)
 var records:Dictionary=state.quest_flags.respawns
 if not records.has(id) and records.size()>=1000: return false
 var record:Dictionary=records.get(id,{"region":region,"base":base,"generation":0,"remaining":0.0,"dead":false})
 if record.dead or int(record.generation)>=1000000000: return false
 record.dead=true; record.remaining=definition.respawn_seconds; records[id]=record
 return true
static func advance(state: RefCounted,region: String,spawns: Array,delta: float) -> Array:
 var events:Array=[]
 if not is_finite(delta) or delta<=0: return events
 var records:Dictionary=state.quest_flags.get("respawns",{})
 for spawn in spawns:
  var id=key(region,spawn.id)
  if not records.has(id): continue
  var record:Dictionary=records[id]
  if not record.dead: continue
  record.remaining=maxf(0,float(record.remaining)-minf(delta,86400))
  if record.remaining>0: continue
  var definition=load(spawn.definition)
  if definition==null or definition.boss or definition.respawn_seconds<=0: continue
  var previous=spawn_id(state,region,spawn.id)
  record.generation=int(record.generation)+1; record.dead=false
  var current=spawn_id(state,region,spawn.id)
  prune(state,id,spawn.id,current)
  events.append({"base_id":spawn.id,"spawn_id":current,"previous_id":previous,"definition":definition,"position":Vector2(spawn.position[0],spawn.position[1])})
 return events
static func tick(world: Node,delta: float) -> Array:
 return advance(world.state,world.map_definition.data.id,preload("res://systems/world/map_geometry.gd").expanded_spawns(world.map_definition.data),delta)
static func prune(state: RefCounted,prefix: String,base: String,current: String) -> void:
 # World must remove previous corpse nodes when consuming respawn events.
 var protected:Array=[]
 for member in state.party.members: protected.append(member.id)
 var retired:Array=[]
 for id in state.defeated:
  if (id==base or id.begins_with(prefix+"_g")) and id!=current and not id in protected: retired.append(id)
 for id in retired:
  state.defeated.erase(id); state.party.used_corpses.erase(id)
  for field in ["corpses","corpse_decay"]:
   if state.quest_flags.get(field) is Dictionary: state.quest_flags[field].erase(id)
static func validate(records: Variant) -> bool:
 if not records is Dictionary or records.size()>1000: return false
 for id in records:
  var item=records[id]
  if not item is Dictionary or not item.has_all(["region","base","generation","remaining","dead"]): return false
  if not item.region is String or not item.base is String or item.region.length()>64 or item.base.length()>64 or not item.region.is_valid_identifier() or not item.base.is_valid_identifier(): return false
  if id!=key(item.region,item.base) or not item.dead is bool: return false
  if not Definition.bounded(item.generation,0,1000000000) or item.generation!=floor(float(item.generation)) or not Definition.bounded(item.remaining,0,86400): return false
 return true
static func patrol_target(definition: Resource,origin: Vector2,hour: float,elapsed: float) -> Vector2:
 var points:Array=definition.patrol.get("day" if hour>=6 and hour<20 else "night",[])
 if points.is_empty(): return origin
 var index=posmod(int(maxf(0,elapsed)/definition.patrol_interval),points.size())
 return (origin+Vector2(points[index][0],points[index][1])).clamp(Vector2(-1700,-1100),Vector2(1700,1100))
