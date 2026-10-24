@tool
extends RefCounted
const Definition = preload('res://systems/skills/skill_definition.gd')
const Registry = preload('res://systems/character/class_registry.gd')
static func defaults() -> Dictionary:
 return {'id':'new_skill','title':'Yeni yetenek','tree':'custom','description':'Yakındaki hedeflere silah gücüyle vurur.','required_level':1,'max_rank':3,'point_cost':1,'prerequisites':{},'passive':false,'mana_cost':5.0,'stamina_cost':0.0,'cooldown':2.0,'health_cost':0.0,'resource_cost':{},'required_form':'','requires_stealth':false,'sound_path':'','icon_path':'','animation_path':'','projectile_path':'','animation_frames':1,'animation_fps':12.0,'effects':[{'type':'attack','power':1.0,'radius':80.0,'arc':100.0}],'modifiers':{}}
static func from_resource(resource: Resource) -> Dictionary:
 var data := defaults()
 for key in data: data[key] = resource.get(key)
 return data
static func validate(data: Dictionary) -> String:
 for key in defaults():
  if not data.has(key): return 'Eksik alan: '+key
 for key in ['icon_path','animation_path','projectile_path']:
  if not Definition.valid_texture_path(data[key]): return 'Imported Texture2D required: '+key
 if not Definition.valid_sound_path(data.sound_path): return 'Imported AudioStream of at most30seconds required.'
 for key in ['animation_frames','animation_fps']:
  if not Definition.finite_number(data[key],0.1,64): return 'Invalid animation value: '+key
 if data.animation_frames != floor(float(data.animation_frames)) or data.animation_frames<1 or data.animation_fps>60: return 'Invalid frame count or speed.'
 for key in ['id','tree']:
  if not data[key] is String or not data[key].is_valid_identifier() or data[key].length()>64: return 'Geçersiz kimlik: '+key
 for key in ['title','description']:
  if not data[key] is String or data[key].is_empty(): return 'Metin gerekli: '+key
 for key in ['required_level','max_rank','point_cost','mana_cost','stamina_cost','cooldown','health_cost']:
  var value: Variant = data[key]
  if not (value is float or value is int) or not is_finite(float(value)) or value<0 or value>10000: return 'Geçersiz sayı: '+key
 for key in ['required_level','max_rank','point_cost']:
  if data[key] < 1 or data[key] != floor(float(data[key])): return 'Pozitif tam sayı gerekli: '+key
 if not data.requires_stealth is bool or not data.required_form is String or not data.resource_cost is Dictionary: return 'Yetenek koşulları geçersiz.'
 if not data.passive is bool or not data.prerequisites is Dictionary or not data.modifiers is Dictionary or not data.effects is Array: return 'Yetenek yapısı geçersiz.'
 for effect in data.effects:
  if not effect is Dictionary or not effect.get('type') is String: return 'Efekt türü gerekli.'
 return ''
static func save(class_id: String,data: Dictionary,overwrite: bool = false,root_folder: String = 'res://data/skills/custom') -> Dictionary:
 if not Registry.has_class(class_id) or not class_id.is_valid_identifier(): return {'ok':false,'error':'Geçersiz sınıf.'}
 var problem := validate(data)
 if not problem.is_empty(): return {'ok':false,'error':problem}
 var resource = Definition.new()
 for key in defaults():
  if key == 'effects': resource.effects.assign(data.effects)
  else: resource.set(key,data[key])
 if resource.has_method('validate') and not resource.validate(): return {'ok':false,'error':'Oyun yetenek doğrulaması başarısız.'}
 var folder := root_folder.path_join(class_id)
 var path := folder.path_join(data.id+'.tres')
 if FileAccess.file_exists(path) and not overwrite: return {'ok':false,'error':'Üzerine yazmayı etkinleştir veya yeni kimlik seç.'}
 if not valid_graph(class_id,resource,folder): return {'ok':false,'error':'Ön koşul eksik, rank yetersiz veya bağımlılık döngüsü var.'}
 if DirAccess.make_dir_recursive_absolute(folder) != OK: return {'ok':false,'error':'Klasör açılamadı.'}
 if ResourceSaver.save(resource,folder.path_join(data.id+'.pending.tres')) != OK: return {'ok':false,'error':'Resource kaydedilemedi.'}
 if FileAccess.file_exists(path) and DirAccess.copy_absolute(path,path+'.bak') != OK: return {'ok':false,'error':'Yedek korunamadı.'}
 if DirAccess.rename_absolute(folder.path_join(data.id+'.pending.tres'),path) != OK: return {'ok':false,'error':'Resource değiştirilemedi.'}
 return {'ok':true,'path':path,'error':''}
static func valid_graph(class_id: String,candidate: Resource,folder: String) -> bool:
 var book=preload('res://systems/skills/skill_book.gd').new(class_id)
 var definitions: Dictionary=book.catalog.duplicate()
 # Read disk resources without cache so repeated editor saves see current dependencies.
 if DirAccess.dir_exists_absolute(folder):
  for file in DirAccess.get_files_at(folder):
   if not file.ends_with('.tres') or not Definition.safe_id(file.get_basename()): continue
   if file.get_basename()==candidate.id: continue
   var existing=ResourceLoader.load(folder.path_join(file),'',ResourceLoader.CACHE_MODE_IGNORE)
   if not existing is Resource or existing.get_script()!=Definition or not existing.validate() or existing.id!=file.get_basename(): return false
   definitions[existing.id]=existing
 definitions[candidate.id]=candidate
 for id in definitions:
  if not book.valid_dependency(id,definitions,[]): return false
 return true
