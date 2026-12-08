extends RefCounted
## One atlas texture, pre-sliced into AtlasTextures. Frames are reused, never allocated per draw.


var _frames: Dictionary = {}


func load_atlas(png_path: String, json_path: String) -> bool:
	if not FileAccess.file_exists(png_path) or not FileAccess.file_exists(json_path):
		push_error("Missing atlas %s" % png_path)
		return false
	var res: Resource = load(png_path)
	if not (res is Texture2D):
		push_error("Atlas is not a texture %s" % png_path)
		return false
	var atlas := res as Texture2D
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(json_path))
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Bad atlas json %s" % json_path)
		return false
	var sprites: Dictionary = (parsed as Dictionary).get("sprites", {})
	for key in sprites.keys():
		var entry: Variant = sprites[key]
		if typeof(entry) != TYPE_DICTIONARY:
			continue
		var info: Dictionary = entry
		var x := int(info.get("x", 0))
		var y := int(info.get("y", 0))
		var fw := int(info.get("frame_w", info.get("w", 0)))
		var fh := int(info.get("frame_h", info.get("h", 0)))
		var cols := int(info.get("frames_per_row", 0))
		var rows := int(info.get("rows", 0))
		var n := int(info.get("frames", 0))
		if cols > 0:
			if rows < 1:
				rows = 1
			n = cols * rows
		else:
			if n < 1:
				n = 1
			cols = n
			rows = 1
		if fw < 1 or fh < 1:
			continue
		var arr: Array = []
		arr.resize(n)
		var slot := 0
		for grid_y in rows:
			for col in cols:
				var region := AtlasTexture.new()
				region.atlas = atlas
				region.region = Rect2(x + col * fw, y + grid_y * fh, fw, fh)
				arr[slot] = region
				slot += 1
		_frames[str(key)] = arr
	return not _frames.is_empty()


func has(sprite_name: String) -> bool:
	return _frames.has(sprite_name)


func frames_of(sprite_name: String) -> Array:
	return _frames.get(sprite_name, [])


func count(sprite_name: String) -> int:
	return frames_of(sprite_name).size()


func tex(sprite_name: String, frame: int = 0) -> Texture2D:
	var arr := frames_of(sprite_name)
	if arr.is_empty():
		return null
	var i := frame % arr.size()
	if i < 0:
		i += arr.size()
	return arr[i] as Texture2D
