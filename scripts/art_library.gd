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


static func personality_color(personality: String) -> Color:
	if personality == "angry":
		return Color("8a3d3d")
	if personality == "anxious":
		return Color("8a6a32")
	return Color("2f6f62")
