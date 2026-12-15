extends Node

static var _cache: Dictionary = {}


static func load_tex(res_path: String) -> Texture2D:
	if _cache.has(res_path):
		return _cache[res_path]
	var abs_path := ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_path):
		var img := Image.load_from_file(abs_path)
		if img != null and not img.is_empty():
			var tex := ImageTexture.create_from_image(img)
			_cache[res_path] = tex
			return tex
	if ResourceLoader.exists(res_path):
		var res := load(res_path) as Texture2D
		if res != null:
			_cache[res_path] = res
			return res
	return null


static func ensure_texture(target: Node, res_path: String) -> void:
	if target == null:
		return
	var tex := load_tex(res_path)
	if tex != null and "texture" in target:
		target.texture = tex
