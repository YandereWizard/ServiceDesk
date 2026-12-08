extends RefCounted
class_name SpeechToText
## Offline transcript hook. The game always records; a local helper may transcribe.
## No paid API. An empty text plus a detail string means "type it instead."


static func transcribe(wav: AudioStreamWAV) -> Dictionary:
	var result := {
		"text": "",
		"backend": "stub",
		"detail": "No offline speech model. Type instead. See README, voice input.",
	}
	if wav == null:
		result["detail"] = "No audio captured. Type instead."
		return result
	var rel := "user://stt_last.wav"
	if not wav.has_method("save_to_wav"):
		result["detail"] = "This Godot build cannot write the recording. Type instead."
		return result
	var err := int(wav.call("save_to_wav", rel))
	if err != OK:
		result["detail"] = "Could not save the recording. Type instead."
		return result
	var helper := ProjectSettings.globalize_path("res://tools/stt_helper.py")
	if not FileAccess.file_exists(helper):
		result["detail"] = "STT helper missing. Type instead."
		return result
	var clip := ProjectSettings.globalize_path(rel)
	var output: Array = []
	var code: int = OS.execute("python3", PackedStringArray([helper, clip]), output, true, false)
	var transcript := ""
	for line in output:
		var piece := str(line).strip_edges()
		if piece == "" or piece.begins_with("STT_UNAVAILABLE") or piece.begins_with("backend="):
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
