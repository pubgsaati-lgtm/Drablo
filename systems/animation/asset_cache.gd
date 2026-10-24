extends RefCounted
static var textures: Dictionary = {}
static func texture(path: String) -> Texture2D:
 if textures.has(path): return textures[path]
 if ResourceLoader.exists(path):
  var imported = load(path)
  if imported is Texture2D:
   textures[path] = imported
   return imported
 var image := Image.load_from_file(path)
 if image == null or image.is_empty(): return null
 var result := ImageTexture.create_from_image(image)
 textures[path] = result
 return result
