extends RefCounted
class_name CallData
## JSON helpers for call graphs and the Monday shift file.


static func read_json(path: String) -> Dictionary:
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_error("Could not read %s" % path)
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Invalid JSON %s" % path)
		return {}
	return parsed as Dictionary


static func sop_bbcode(call: Dictionary) -> String:
	var sop: Dictionary = call.get("sop", {})
	if sop.is_empty():
		return "[color=#8a9ba8]No SOP on this ticket.[/color]"
	var kb := str(sop.get("kb_id", "NW-KB"))
	var title := str(sop.get("title", "SOP"))
	var out := "[color=#3dba9c][b]%s[/b][/color]\n[b]%s[/b]\n\n" % [kb, title]
	var lines: Array = sop.get("lines", [])
	for line in lines:
		out += str(line) + "\n\n"
	var warn := str(sop.get("warn", ""))
	if warn != "":
		out += "[color=#e0a030]%s[/color]" % warn
	return out
