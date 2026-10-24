@tool
extends RefCounted
const Generator = preload('res://systems/loot/loot_generator.gd')
var definitions: Dictionary = {}
var tables: Dictionary = {}
var error := ''
func configure(defs: Dictionary):
 definitions = defs
 var parsed = JSON.parse_string(FileAccess.get_file_as_string('res://data/loot/tables.json'))
 if parsed is Dictionary: tables = parsed
func put(id: String, data: Dictionary) -> bool:
 if not id.is_valid_identifier() or id.length() > 64: error = 'Geçersiz tablo kimliği.'; return false
 var validator = Generator.new(definitions)
 if not validator._valid_table(data): error = 'Eşya, oran veya adet geçersiz.'; return false
 tables[id] = data.duplicate(true)
 error = ''
 return true
func simulate(id: String, count: int = 1000, seed_value: int = 741) -> Dictionary:
 if count < 1 or count > 10000 or not tables.has(id): return {'ok':false}
 var rng := RandomNumberGenerator.new(); rng.seed = seed_value
 var generator = Generator.new(definitions,rng,tables)
 var result := {'ok':true,'rarities':[0,0,0,0,0],'items':{},'gold':0,'rolls':count}
 for i in range(count):
  var roll: Dictionary = generator.roll(id,10)
  if not roll.ok: return {'ok':false}
  result.gold += roll.gold
  for item in roll.items:
   result.rarities[item.rarity] += 1
   result.items[item.definition_id] = result.items.get(item.definition_id,0)+1
 return result
func save(path: String = 'res://data/loot/tables.json', overwrite: bool = false) -> bool:
 if FileAccess.file_exists(path) and not overwrite: error = 'Üzerine yazmayı açıkça etkinleştir.'; return false
 for id in tables:
  if not put(id,tables[id]): return false
 var file := FileAccess.open(path+'.tmp',FileAccess.WRITE)
 if file == null: error = 'Dosya yazılamadı.'; return false
 file.store_string(JSON.stringify(tables,'  ')); file.flush(); file.close()
 if FileAccess.file_exists(path) and DirAccess.copy_absolute(path,path+'.bak') != OK: error = 'Yedek alınamadı.'; return false
 if DirAccess.rename_absolute(path+'.tmp',path) != OK: error = 'Dosya değiştirilemedi.'; return false
 error = ''
 return true
