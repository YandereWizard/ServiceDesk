extends RefCounted
class_name SpeechToText
## Offline transcript hook. The game always records; a local helper may transcribe.
## No paid API. An empty text plus a detail string means "type it instead."
##
## The clip is always user://stt_last.wav, globalized for the OS. Nothing is written to /tmp.


const CLIP_PATH := "user://stt_last.wav"

static var _resolved_key := ""
static var _resolved: Dictionary = {}


static func interpreter_attempts(os_name: String, override_path: String) -> Array:
	var attempts: Array = []
	var custom := override_path.strip_edges()
	if custom != "":
		attempts.append({"program": custom, "lead": PackedStringArray()})
	if os_name == "Windows":
		attempts.append({"program": "py", "lead": PackedStringArray(["-3"])})
		attempts.append({"program": "python", "lead": PackedStringArray()})
		attempts.append({"program": "python3", "lead": PackedStringArray()})
	else:
		attempts.append({"program": "python3", "lead": PackedStringArray()})
		attempts.append({"program": "python", "lead": PackedStringArray()})
	return attempts


## Windows bare names go through cmd.exe so PATH works the same way as PowerShell.
## A full path, including one ending in .exe, is launched directly.
static func launch_spec(os_name: String, program: String, args: PackedStringArray) -> Dictionary:
	var bare := program.find("/") == -1 and program.find("\\") == -1
	if program.to_lower().ends_with(".exe"):
		bare = false
	if os_name == "Windows" and bare:
		var pieces := PackedStringArray()
		pieces.append(program)
		for arg in args:
			pieces.append(str(arg))
		return {
			"program": "cmd.exe",
			"args": PackedStringArray(["/d", "/s", "/c", _windows_command(pieces)]),
		}
	return {"program": program, "args": args}


static func describe(force: bool = false) -> Dictionary:
	if force:
		_resolved_key = ""
		_resolved = {}
	var found := _resolve()
	if not bool(found.get("ok", false)):
		return {
			"python": false,
			"model": false,
			"backend": "",
			"line": "Python not found. Model not found. Typing still works.",
		}
	var helper := _helper_path()
	var args := _lead_args(found)
	args.append(helper)
	args.append("--status")
	var ran := _execute(str(found.get("program", "")), args)
	var fields := _status_fields(ran.get("output", []))
	var vosk: bool = str(fields.get("vosk_import", "")) == "yes" and str(fields.get("vosk_model", "")) == "found"
	var whisper: bool = str(fields.get("whisper_bin", "")) == "found" and str(fields.get("whisper_model", "")) == "found"
	var backend := ""
	if vosk:
		backend = "Vosk"
	elif whisper:
		backend = "whisper.cpp"
	var model: bool = backend != ""
	var py_line := "Python found (%s)." % str(found.get("label", "python"))
	var model_line := ("Model found (%s)." % backend) if model else "Model not found."
	return {
		"python": true,
		"model": model,
		"backend": backend,
		"line": "%s %s Typing still works." % [py_line, model_line],
	}


static func transcribe(wav: AudioStreamWAV) -> Dictionary:
	var result := {
		"text": "",
		"backend": "stub",
		"detail": "No offline speech model. Type instead. See README, voice input.",
	}
	if wav == null:
		result["detail"] = "No audio captured. Type instead."
		return result
	if not wav.has_method("save_to_wav"):
		result["detail"] = "This Godot build cannot write the recording. Type instead."
		return result
	var err := int(wav.call("save_to_wav", CLIP_PATH))
	if err != OK:
		result["detail"] = "Could not save the recording. Type instead."
		return result
	var helper := _helper_path()
	if not FileAccess.file_exists(helper):
		result["detail"] = "STT helper missing. Type instead."
		return result
	var found := _resolve()
	if not bool(found.get("ok", false)):
		result["detail"] = "Python not found. Type instead. On Windows, install Python from python.org and check Add to PATH."
		return result
	var clip := ProjectSettings.globalize_path(CLIP_PATH)
	var args := _lead_args(found)
	args.append(helper)
	args.append(clip)
	var ran := _execute(str(found.get("program", "")), args)
	var code := int(ran.get("code", -1))
	var transcript := ""
	for line in ran.get("output", []):
		var piece := str(line).strip_edges()
		if piece == "" or piece.begins_with("STT_UNAVAILABLE") or piece.begins_with("backend="):
			continue
		if piece.find("=") != -1 and (piece.begins_with("vosk_") or piece.begins_with("whisper_")):
			continue
		if transcript != "":
			transcript += " "
		transcript += piece
	transcript = transcript.strip_edges()
	if code == 0 and transcript != "":
		result["text"] = transcript
		result["backend"] = "local"
		result["detail"] = "Local transcript. Read it, then confirm."
		return result
	result["backend"] = "stub"
	result["detail"] = "Recording saved. No Vosk or whisper.cpp model yet, so type the line. See README."
	return result


static func _resolve() -> Dictionary:
	var override_path := str(UserSettings.python_path)
	var key := OS.get_name() + "|" + override_path.strip_edges()
	if _resolved_key == key and not _resolved.is_empty():
		return _resolved
	var found := {"ok": false, "program": "", "lead": PackedStringArray(), "label": ""}
	for attempt in interpreter_attempts(OS.get_name(), override_path):
		if typeof(attempt) != TYPE_DICTIONARY:
			continue
		var row: Dictionary = attempt
		var program := str(row.get("program", ""))
		var lead := _as_packed(row.get("lead", PackedStringArray()))
		var probe := _lead_from(lead)
		probe.append("-c")
		probe.append("import sys; print(sys.executable)")
		var ran := _execute(program, probe)
		if int(ran.get("code", -1)) == 0:
			var label := program
			if lead.size() > 0:
				label = "%s %s" % [program, " ".join(lead)]
			found = {"ok": true, "program": program, "lead": lead, "label": label}
			break
	_resolved_key = key
	_resolved = found
	return found


static func _execute(program: String, args: PackedStringArray) -> Dictionary:
	var spec := launch_spec(OS.get_name(), program, args)
	var output: Array = []
	var launch_args := _as_packed(spec.get("args", PackedStringArray()))
	var code := OS.execute(str(spec.get("program", "")), launch_args, output, true, false)
	return {"code": code, "output": output}


static func _lead_args(found: Dictionary) -> PackedStringArray:
	return _lead_from(_as_packed(found.get("lead", PackedStringArray())))


static func _lead_from(lead: PackedStringArray) -> PackedStringArray:
	var args := PackedStringArray()
	for item in lead:
		args.append(str(item))
	return args


static func _as_packed(value: Variant) -> PackedStringArray:
	if value is PackedStringArray:
		return value
	var packed := PackedStringArray()
	if value is Array:
		for item in value:
			packed.append(str(item))
	return packed


static func _helper_path() -> String:
	return ProjectSettings.globalize_path("res://tools/stt_helper.py")


static func _status_fields(output: Variant) -> Dictionary:
	var fields := {}
	if typeof(output) != TYPE_ARRAY:
		return fields
	for line in output:
		for raw in str(line).split("\n"):
			_store_status(fields, raw)
	return fields


static func _store_status(fields: Dictionary, raw: String) -> void:
	var piece := raw.strip_edges()
	var split_at := piece.find("=")
	if split_at <= 0:
		return
	fields[piece.substr(0, split_at)] = piece.substr(split_at + 1).strip_edges()


static func _windows_command(pieces: PackedStringArray) -> String:
	var parts := PackedStringArray()
	for piece in pieces:
		var text := str(piece)
		if text.find(" ") != -1 or text.find("\t") != -1 or text.find("\"") != -1:
			parts.append("\"" + text.replace("\"", "\\\"") + "\"")
		else:
			parts.append(text)
	return " ".join(parts)
