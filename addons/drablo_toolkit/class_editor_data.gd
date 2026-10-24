@tool
extends RefCounted
const Registry = preload('res://systems/character/class_registry.gd')
static func defaults() -> Dictionary:
 var data={'id':'new_class','title':'Yeni sınıf','description':'Sınıf açıklaması','weapon':'rust_sword','attack_type':'melee','caster':false}
 data.merge(Registry.authoring_defaults())
 return data
static func save_entry(entry: Dictionary, overwrite: bool = false, path: String = 'res://data/classes/custom.json') -> Dictionary:
 if not Registry.valid_entry(entry): return {'ok':false,'error':'Sınıf alanları veya başlangıç eşyası geçersiz.'}
 var entries: Array = []
 if FileAccess.file_exists(path):
  var parser := JSON.new()
  if parser.parse(FileAccess.get_file_as_string(path)) != OK or not parser.data is Dictionary or not parser.data.get('classes') is Array: return {'ok':false,'error':'Mevcut sınıf dosyası bozuk; korundu.'}
  entries = parser.data.classes
  for existing in entries:
   if not Registry.valid_entry(existing): return {'ok':false,'error':'Mevcut sınıf kaydı bozuk; korundu.'}
 var exists: bool = entries.any(func(item): return item.get('id') == entry.id)
 if (exists or Registry.has_class(entry.id)) and not overwrite: return {'ok':false,'error':'Mevcut sınıf için üzerine yazmayı etkinleştir.'}
 entries = entries.filter(func(item): return item.get('id') != entry.id)
 entries.append(entry.duplicate(true))
 if DirAccess.make_dir_recursive_absolute(path.get_base_dir()) != OK: return {'ok':false,'error':'Sınıf klasörü açılamadı.'}
 var file := FileAccess.open(path+'.tmp',FileAccess.WRITE)
 if file == null: return {'ok':false,'error':'Sınıf dosyası yazılamadı.'}
 file.store_string(JSON.stringify({'classes':entries},'  ')); file.flush(); file.close()
 if FileAccess.file_exists(path) and DirAccess.copy_absolute(path,path+'.bak') != OK: return {'ok':false,'error':'Yedek korunamadı.'}
 if DirAccess.rename_absolute(path+'.tmp',path) != OK: return {'ok':false,'error':'Sınıf dosyası değiştirilemedi.'}
 return {'ok':true,'error':'','path':path}
