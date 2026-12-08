extends RefCounted
## Loose PNGs in the game folder replace atlas placeholders without a code change.
## A sheet is sliced by frame width. See assets/minigames/README.md for filenames.


static func sheet(folder: String, logical: String, frame_w: int, frame_h: int, atlas, fallback: String) -> Array:
	var path := "res://assets/minigames/%s/%s.png" % [folder, logical]
	if FileAccess.file_exists(path):
		var res: Resource = load(path)
		if res is Texture2D:
			return _slice(res as Texture2D, frame_w, frame_h)
	if atlas != null and atlas.has(logical):
		return atlas.frames_of(logical)
	if atlas != null and fallback != "":
		return atlas.frames_of(fallback)
	return []


static func aim_mode(folder: String) -> String:
	var path := "res://assets/minigames/%s/dropin.json" % folder
	if not FileAccess.file_exists(path):
		return "flip"
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(parsed) != TYPE_DICTIONARY:
		return "flip"
	if str((parsed as Dictionary).get("player_aim_mode", "flip")) == "rotate":
		return "rotate"
	return "flip"


static func _slice(tex: Texture2D, frame_w: int, frame_h: int) -> Array:
	var out: Array = []
	var width := tex.get_width()
	var height := tex.get_height()
	if width < 1 or height < 1:
		return out
	var fw := frame_w
	var fh := frame_h
	var n := 1
	if fw > 1 and width >= fw * 2:
		n = int(width / float(fw))
		fh = mini(fh, height)
	else:
		fw = width
		fh = height
		n = 1
	if fh < 1:
		fh = height
	out.resize(n)
	for i in n:
		var region := AtlasTexture.new()
		region.atlas = tex
		region.region = Rect2(i * fw, 0, fw, fh)
		out[i] = region
	return out
