extends Node
class_name CallVoice
## Baked clips under audio/calls/<id>/, then OS text-to-speech.
## Captions stay the caller's job. This node only makes the line audible.
## TTS does not pass through AudioServer, so the Voice bus volume is applied
## as the tts_speak volume argument. Clips use the Voice bus directly.

signal line_started(line_id: String)
signal line_finished(line_id: String)

const AUDIO_ROOT := "res://audio/calls"
const EXT_CANDIDATES := [".ogg", ".wav", ".mp3"]

## Pitch and rate are multipliers around 1.0. A little name-hash wobble keeps
## two people with the same archetype from sounding identical.
const ARCHETYPE_TUNE := {
	"calm": {"pitch": 1.0, "rate": 1.0},
	"apologetic": {"pitch": 1.14, "rate": 0.90},
	"anxious": {"pitch": 1.20, "rate": 1.16},
	"impatient_vp": {"pitch": 0.80, "rate": 1.26},
	"already_restarted": {"pitch": 0.94, "rate": 1.10},
	"repeat_caller": {"pitch": 0.86, "rate": 0.94},
	"angry": {"pitch": 0.84, "rate": 1.18},
	"vip": {"pitch": 0.82, "rate": 1.20},
}

const FEMALE_HINTS := ["female", "zira", "hazel", "susan", "eva", "aria", "jenny", "sonia", "libby", "natasha"]
const MALE_HINTS := ["male", "david", "mark", "george", "guy", "ryan", "james", "tony"]

static var _logged_no_voices: bool = false

var _player: AudioStreamPlayer
var _call_id: String = ""
var _os_tts_enabled: bool = true
var _current_line: String = ""
var _tts_utterance_id: int = -1
var _os_tts_started: bool = false
var _caller_name: String = ""
var _personality: String = "calm"
var _pitch: float = 1.0
var _rate: float = 1.0
var _utter_rate: float = 1.0
var _voice_id: String = ""
var _voice_ready: bool = false
var _has_voices: bool = false
## "clip", "tts", or "caption". The desk uses this for the voice badge.
var last_route: String = "caption"


func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_player.bus = "Voice"
	add_child(_player)
	_player.finished.connect(_on_stream_finished)
	if not UserSettings.settings_changed.is_connected(_on_settings):
		UserSettings.settings_changed.connect(_on_settings)


func set_call(call_id: String) -> void:
	stop()
	_call_id = call_id


func set_speaker(caller_name: String, personality: String) -> void:
	_caller_name = caller_name
	_personality = personality if personality != "" else "calm"
	var tune := tune_for(_caller_name, _personality)
	_pitch = float(tune.get("pitch", 1.0))
	_rate = float(tune.get("rate", 1.0))
	_voice_id = ""
	_voice_ready = false
	_has_voices = false


func set_os_tts_enabled(enabled: bool) -> void:
	_os_tts_enabled = enabled


func _exit_tree() -> void:
	stop()


func stop() -> void:
	if _player != null:
		_player.stream_paused = false
		if _player.playing:
			_player.stop()
	_halt_os_tts()
	_current_line = ""
	_tts_utterance_id = -1


## Hold the current line without dropping it. Pause and hold both use this.
func hold_speech(paused: bool) -> void:
	if _player != null and _player.playing:
		_player.stream_paused = paused
	if not _os_tts_started or not _engine_tts_enabled():
		return
	if DisplayServer.get_name() == "headless":
		return
	if paused and DisplayServer.has_method("tts_pause"):
		DisplayServer.tts_pause()
	elif not paused and DisplayServer.has_method("tts_resume"):
		DisplayServer.tts_resume()


## Project setting audio/general/text_to_speech defaults off. Calling tts_stop
## (or any tts_* method) while it is off prints a non-fatal engine error.
func _engine_tts_enabled() -> bool:
	if not ProjectSettings.has_setting("audio/general/text_to_speech"):
		return false
	return bool(ProjectSettings.get_setting("audio/general/text_to_speech"))


func _halt_os_tts() -> void:
	var started := _os_tts_started
	_os_tts_started = false
	if not started:
		return
	if not _engine_tts_enabled():
		return
	if DisplayServer.get_name() == "headless":
		return
	if DisplayServer.has_method("tts_stop"):
		DisplayServer.tts_stop()


## Play baked clip for line_id. Returns true only when a clip started.
## OS TTS and captions both return false. Check last_route to tell them apart.
## rate_scale slows a repeat (the caller spelling their name) without retuning the person.
func speak(line_id: String, text: String, rate_scale: float = 1.0) -> bool:
	stop()
	_current_line = line_id
	_utter_rate = clampf(_rate * rate_scale, 0.55, 1.45)
	last_route = "caption"
	line_started.emit(line_id)

	var stream := _load_clip(line_id)
	if stream != null:
		_player.pitch_scale = clampf(rate_scale, 0.75, 1.25)
		_player.stream = stream
		_player.play()
		last_route = "clip"
		return true

	if _os_tts_enabled and text.strip_edges() != "" and _try_os_tts(text):
		last_route = "tts"
		call_deferred("_emit_finished")
		return false

	call_deferred("_emit_finished")
	return false


func has_clip(line_id: String) -> bool:
	return _clip_path(line_id) != ""


static func tune_for(caller_name: String, personality: String) -> Dictionary:
	var row: Dictionary = ARCHETYPE_TUNE.get(personality, ARCHETYPE_TUNE["calm"])
	var wobble := absi(caller_name.hash())
	var pitch := float(row.get("pitch", 1.0)) + (float(wobble % 7) - 3.0) * 0.02
	var rate := float(row.get("rate", 1.0)) + (float(int(wobble / 7) % 5) - 2.0) * 0.015
	return {
		"pitch": clampf(pitch, 0.65, 1.55),
		"rate": clampf(rate, 0.75, 1.45),
	}


func _load_clip(line_id: String) -> AudioStream:
	var path := _clip_path(line_id)
	if path == "":
		return null
	var res: Resource = load(path)
	if res is AudioStream:
		return res as AudioStream
	return null


func _clip_path(line_id: String) -> String:
	if _call_id == "" or line_id == "":
		return ""
	for ext in EXT_CANDIDATES:
		var path := "%s/%s/%s%s" % [AUDIO_ROOT, _call_id, line_id, ext]
		if ResourceLoader.exists(path) or FileAccess.file_exists(path):
			return path
	return ""


func _tts_volume() -> int:
	var linear := 1.0
	if UserSettings != null:
		linear = clampf(UserSettings.voice_volume, 0.0, 1.0)
	return int(round(linear * 100.0))


func _on_settings() -> void:
	if _tts_volume() <= 0 and _os_tts_started:
		_halt_os_tts()


func _try_os_tts(text: String) -> bool:
	if _tts_volume() <= 0:
		return false
	if not _engine_tts_enabled():
		_log_no_voices("audio/general/text_to_speech is off")
		return false
	if DisplayServer.get_name() == "headless":
		_log_no_voices("headless display server has no TTS voices")
		return false
	if not DisplayServer.has_method("tts_speak") or not DisplayServer.has_method("tts_get_voices"):
		_log_no_voices("this display server has no tts_speak")
		return false
	if not _voice_ready:
		_resolve_voice()
	if not _has_voices:
		return false
	_tts_utterance_id = int(Time.get_ticks_msec())
	_os_tts_started = true
	DisplayServer.tts_speak(text, _voice_id, _tts_volume(), _pitch, _utter_rate, _tts_utterance_id, true)
	return true


func _resolve_voice() -> void:
	_voice_ready = true
	_voice_id = ""
	_has_voices = false
	var voices: Array = DisplayServer.tts_get_voices()
	if voices.is_empty():
		_log_no_voices("DisplayServer.tts_get_voices() returned none")
		return
	_has_voices = true
	var english: Array = []
	for voice in voices:
		if typeof(voice) != TYPE_DICTIONARY:
			continue
		var row: Dictionary = voice
		var lang := str(row.get("language", "")).to_lower()
		if lang == "" or lang.begins_with("en"):
			english.append(row)
	if english.is_empty():
		for voice in voices:
			if typeof(voice) == TYPE_DICTIONARY:
				english.append(voice)
	if english.is_empty():
		_has_voices = false
		_log_no_voices("DisplayServer.tts_get_voices() returned none")
		return
	var pool := _gender_pool(english, _personality)
	if pool.is_empty():
		pool = english
	var pick: Variant = pool[absi(_caller_name.hash()) % pool.size()]
	if typeof(pick) == TYPE_DICTIONARY:
		_voice_id = str((pick as Dictionary).get("id", ""))


func _gender_pool(voices: Array, personality: String) -> Array:
	var want := ""
	if personality == "apologetic" or personality == "anxious":
		want = "female"
	elif personality == "impatient_vp" or personality == "already_restarted" or personality == "angry" or personality == "vip":
		want = "male"
	if want == "":
		return voices
	var hints: Array = FEMALE_HINTS if want == "female" else MALE_HINTS
	var matched: Array = []
	for voice in voices:
		if typeof(voice) != TYPE_DICTIONARY:
			continue
		var blob := ("%s %s" % [str(voice.get("name", "")), str(voice.get("id", ""))]).to_lower()
		for hint in hints:
			if blob.find(str(hint)) >= 0:
				matched.append(voice)
				break
	return matched


func _log_no_voices(reason: String) -> void:
	if _logged_no_voices:
		return
	_logged_no_voices = true
	var line := "CallVoice: no TTS voices (%s). Caller lines stay on screen as captions." % reason
	print(line)
	push_warning(line)


func _on_stream_finished() -> void:
	_emit_finished()


func _emit_finished() -> void:
	var lid := _current_line
	_current_line = ""
	if lid != "":
		line_finished.emit(lid)
