extends RefCounted
## Presets and validation for the movable HelpNow widgets.
## An invalid saved layout falls back to Default.


const IDS := ["call", "knowledge", "incident", "stress", "queue"]


static func default_state() -> Dictionary:
	return {
		"preset": "default",
		"compact": false,
		"left": ["call", "knowledge"],
		"center": ["incident"],
		"right": ["stress", "queue"],
	}


static func preset_state(name: String) -> Dictionary:
	if name == "caller_right":
		return {
			"preset": "caller_right",
			"compact": false,
			"left": ["stress", "queue"],
			"center": ["incident"],
			"right": ["call", "knowledge"],
		}
	if name == "compact":
		return {
			"preset": "compact",
			"compact": true,
			"left": ["call", "knowledge"],
			"center": ["incident"],
			"right": ["stress", "queue"],
		}
	if name == "caller_left":
		var left_preset := default_state()
		left_preset["preset"] = "caller_left"
		return left_preset
	return default_state()


static func split_csv(text: String) -> Array:
	var out: Array = []
	var parts := text.split(",")
	for part in parts:
		var id := str(part).strip_edges()
		if id != "":
			out.append(id)
	return out


static func join_csv(ids: Array) -> String:
	var out := ""
	for id in ids:
		if out != "":
			out += ","
		out += str(id)
	return out


static func sanitize(preset: String, compact: bool, left_text: String, center_text: String, right_text: String) -> Dictionary:
	var left := split_csv(left_text)
	var center := split_csv(center_text)
	var right := split_csv(right_text)
	var seen := {}
	if not _take(left, seen) or not _take(center, seen) or not _take(right, seen):
		return default_state()
	if seen.size() != IDS.size():
		return default_state()
	var matched := _match(left, center, right, compact)
	var pname := preset
	if matched != "":
		pname = matched
		if matched == "default" and preset == "caller_left" and not compact:
			pname = "caller_left"
	else:
		pname = "custom"
	var use_compact := compact if pname == "custom" else pname == "compact"
	return {
		"preset": pname,
		"compact": use_compact,
		"left": left,
		"center": center,
		"right": right,
	}


static func _take(bucket: Array, seen: Dictionary) -> bool:
	for id in bucket:
		var name := str(id)
		if not _known(name) or seen.has(name):
			return false
		seen[name] = true
	return true


static func _known(id: String) -> bool:
	return id == "call" or id == "knowledge" or id == "incident" or id == "stress" or id == "queue"


static func _eq(a: Array, b: Array) -> bool:
	if a.size() != b.size():
		return false
	for i in a.size():
		if str(a[i]) != str(b[i]):
			return false
	return true


static func _match(left: Array, center: Array, right: Array, compact: bool) -> String:
	var base := default_state()
	var flipped := preset_state("caller_right")
	if _eq(left, flipped["left"]) and _eq(center, flipped["center"]) and _eq(right, flipped["right"]):
		return "caller_right"
	if _eq(left, base["left"]) and _eq(center, base["center"]) and _eq(right, base["right"]):
		if compact:
			return "compact"
		return "default"
	return ""
