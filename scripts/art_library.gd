extends RefCounted
class_name ArtLibrary
## Optional art under res://assets/art/. Missing files stay on flat placeholders
## so a portrait drop-in does not require a scene edit. See ART_ASSETS.md.


static func load_texture(rel: String) -> Texture2D:
	var path := "res://assets/art/%s" % rel
	if not ResourceLoader.exists(path) and not FileAccess.file_exists(path):
		return null
	var res: Resource = load(path)
	if res is Texture2D:
		return res as Texture2D
	return null


static func make_backdrop(rel: String) -> TextureRect:
	var tex := load_texture(rel)
	if tex == null:
		return null
	var backdrop := TextureRect.new()
	backdrop.texture = tex
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return backdrop


static func issue_icon_rel(call_type: String) -> String:
	if call_type == "password_reset":
		return "icons/icon_password.png"
	if call_type == "printer":
		return "icons/icon_printer.png"
	if call_type == "vpn":
		return "icons/icon_vpn.png"
	if call_type == "software":
		return "icons/icon_software.png"
	if call_type == "outage" or call_type == "badge":
		return "icons/icon_angry.png"
	if call_type == "email":
		return "icons/icon_password.png"
	if call_type == "wifi" or call_type == "fileshare":
		return "icons/icon_vpn.png"
	return ""


static func grade_badge_rel(letter: String) -> String:
	return "grades/grade_%s.png" % letter


static func personality_color(personality: String) -> Color:
	if personality == "angry":
		return Color("8a3d3d")
	if personality == "anxious":
		return Color("8a6a32")
	return Color("2f6f62")
