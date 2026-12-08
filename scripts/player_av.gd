extends Node
class_name PlayerAV
## Opt-in webcam + mic scaffolding. Never blocks play if devices are missing.
## Push-to-talk records locally. SpeechToText fills the line when a model is installed. Typing always works.

signal camera_status_changed(active: bool, message: String)
signal mic_status_changed(active: bool, message: String)
signal mic_transcript_ready(text: String)  # stub / future STT
signal partial_heard(text: String)
signal mic_unavailable
signal recording_changed(is_recording: bool)

const MIC_BUS := "Record"
const EXPECTED_NAME_SOFT_MATCH := true
const _Speech = preload("res://scripts/speech_to_text.gd")

var camera_opt_in: bool = false
var mic_opt_in: bool = false

var _feed_active: bool = false
var _feed_id: int = -1
var _camera_tex: CameraTexture
var _preview: TextureRect

var _recording: bool = false
var _record_effect: AudioEffectRecord
var _mic_player: AudioStreamPlayer
var _recorded_buffer: AudioStreamWAV
var _expected_name: String = ""
var _live: RefCounted
var _sent_pcm: int = 0
var _capture_wait: float = 0.0
var _capture_dead: bool = false


func _ready() -> void:
	_live = preload("res://scripts/live_stt.gd").new()
	_ensure_record_bus()


func _process(delta: float) -> void:
	if not _recording or _live == null or not _live.active or _capture_dead:
		return
	_live.pump(delta)
	if _live.unavailable:
		mic_unavailable.emit()
		_capture_dead = true
		return
	if bool(_live.call("wants_pcm")):
		_capture_wait += delta
		if _capture_wait >= 0.2 and _record_effect != null and DisplayServer.get_name() != "headless":
			var wav: AudioStreamWAV = _record_effect.get_recording()
			if wav == null:
				_capture_dead = true
				return
			var mono := _mono_pcm(wav)
			if mono.size() > _sent_pcm:
				var chunk := mono.slice(_sent_pcm)
				if _live.send_pcm(chunk, int(wav.mix_rate)):
					_sent_pcm = mono.size()
	var partial := str(_live.take_partial())
	if partial != "":
		partial_heard.emit(partial)


func set_preview_target(rect: TextureRect) -> void:
	_preview = rect
	if _preview:
		_preview.texture = null
		_preview.visible = camera_opt_in and _feed_active


func set_expected_name(name: String) -> void:
	_expected_name = name.strip_edges()


func set_camera_enabled(enabled: bool) -> void:
	camera_opt_in = enabled
	if enabled:
		_start_camera()
	else:
		_stop_camera()


func set_mic_enabled(enabled: bool) -> void:
	mic_opt_in = enabled
	if not enabled:
		stop_push_to_talk()
		mic_status_changed.emit(false, "Mic off — type the name instead")
	else:
		var ok: bool = _mic_available()
		if ok:
			mic_status_changed.emit(true, "Mic ready — hold Push-to-Talk")
		else:
			mic_status_changed.emit(false, "No mic — keyboard name entry still works")


func camera_available() -> bool:
	if not ClassDB.class_exists("CameraServer"):
		return false
	_ensure_camera_monitoring()
	return CameraServer.get_feed_count() > 0


func _mic_available() -> bool:
	# Soft-check input devices when the API exists; otherwise allow opt-in and fail soft on record.
	if AudioServer.has_method("get_input_device_list"):
		var inputs: PackedStringArray = AudioServer.get_input_device_list()
		return inputs.size() > 0
	return true


## monitoring_feeds landed after 4.2 — call dynamically so 4.1 can still parse this script.
func _ensure_camera_monitoring() -> void:
	if CameraServer.has_method("set_monitoring_feeds"):
		CameraServer.call("set_monitoring_feeds", true)


func _start_camera() -> void:
	_stop_camera()
	if not ClassDB.class_exists("CameraServer"):
		camera_status_changed.emit(false, "CameraServer unavailable")
		return
	_ensure_camera_monitoring()
	var count := CameraServer.get_feed_count()
	if count <= 0:
		camera_status_changed.emit(false, "No webcam — preview offline")
		if _preview:
			_preview.texture = null
		return
	var feed: CameraFeed = CameraServer.get_feed(0)
	if feed == null:
		camera_status_changed.emit(false, "Webcam feed failed")
		return
	feed.set_active(true)
	_feed_id = feed.get_id()
	_camera_tex = CameraTexture.new()
	_camera_tex.camera_feed_id = _feed_id
	_camera_tex.camera_is_active = true
	_feed_active = true
	if _preview:
		_preview.texture = _camera_tex
		_preview.visible = true
	camera_status_changed.emit(true, "On camera — Floor 2 softphone")


func _stop_camera() -> void:
	if _feed_active and _feed_id >= 0 and ClassDB.class_exists("CameraServer"):
		# get_feed expects index; fall back to iterating.
		for i in CameraServer.get_feed_count():
			var f: CameraFeed = CameraServer.get_feed(i)
			if f and f.get_id() == _feed_id:
				f.set_active(false)
				break
	_feed_active = false
	_feed_id = -1
	_camera_tex = null
	if _preview:
		_preview.texture = null
	camera_status_changed.emit(false, "Camera off")


func _ensure_record_bus() -> void:
	var idx := AudioServer.get_bus_index(MIC_BUS)
	if idx == -1:
		AudioServer.add_bus()
		idx = AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, MIC_BUS)
		AudioServer.set_bus_send(idx, "Master")
		# Mute so mic doesn't feed speakers during PTT.
		AudioServer.set_bus_mute(idx, true)
	# Attach / reuse record effect
	var effect_count := AudioServer.get_bus_effect_count(idx)
	_record_effect = null
	for i in effect_count:
		var fx: AudioEffect = AudioServer.get_bus_effect(idx, i)
		if fx is AudioEffectRecord:
			_record_effect = fx as AudioEffectRecord
			break
	if _record_effect == null:
		_record_effect = AudioEffectRecord.new()
		AudioServer.add_bus_effect(idx, _record_effect)

	if _mic_player == null:
		_mic_player = AudioStreamPlayer.new()
		_mic_player.bus = MIC_BUS
		_mic_player.stream = AudioStreamMicrophone.new()
		add_child(_mic_player)


func start_push_to_talk() -> void:
	if _recording:
		return
	if _record_effect == null:
		_ensure_record_bus()
	_ensure_input_enabled()
	_apply_selected_device()
	mic_opt_in = true
	_recording = true
	_recorded_buffer = null
	_sent_pcm = 0
	_capture_wait = 0.0
	_capture_dead = false
	if not _mic_player.playing:
		_mic_player.play()
	_record_effect.set_recording_active(true)
	recording_changed.emit(true)
	mic_status_changed.emit(true, "Recording… release to submit")
	var live_ok := false
	if _live != null:
		live_ok = bool(_live.call("begin"))
	if not live_ok:
		mic_unavailable.emit()
		_capture_dead = true


func stop_push_to_talk() -> void:
	if not _recording:
		return
	_recording = false
	if _record_effect:
		_record_effect.set_recording_active(false)
		# Headless has no capture buffer. get_recording() logs an engine error when it is empty.
		# Windows speech is text lines, so that path does not pull a PCM buffer either.
		var pull := DisplayServer.get_name() != "headless"
		if _live != null and _live.has_method("wants_pcm") and not bool(_live.call("wants_pcm")):
			pull = false
		if pull:
			_recorded_buffer = _record_effect.get_recording()
		else:
			_recorded_buffer = null
	if _mic_player and _mic_player.playing:
		_mic_player.stop()
	var heard := ""
	if _live != null and _live.active:
		heard = str(_live.finish())
	recording_changed.emit(false)
	if heard != "":
		mic_status_changed.emit(true, "Heard: %s" % heard)
		mic_transcript_ready.emit(heard)
		return
	_finish_name_from_recording()


func is_recording() -> bool:
	return _recording


func live_is_down() -> bool:
	return _live == null or bool(_live.get("unavailable")) or not bool(_live.get("active"))


func _ensure_input_enabled() -> void:
	# Best-effort: enable mic input if the project setting exists.
	if ProjectSettings.has_setting("audio/driver/enable_input"):
		if not bool(ProjectSettings.get_setting("audio/driver/enable_input")):
			ProjectSettings.set_setting("audio/driver/enable_input", true)


func _apply_selected_device() -> void:
	var wanted := str(UserSettings.input_device)
	if wanted == "":
		return
	AudioServer.input_device = wanted


## Records locally, then asks SpeechToText. A missing model returns empty text.
## The HUD never blocks on this — the line edit stays editable.
func _finish_name_from_recording() -> void:
	var frames := 0
	if _recorded_buffer:
		frames = _recorded_buffer.get_data().size()
	if frames <= 0:
		mic_status_changed.emit(mic_opt_in, "No audio captured — type it instead")
		mic_transcript_ready.emit("")
		return
	var heard: Dictionary = _Speech.transcribe(_recorded_buffer)
	var text := str(heard.get("text", "")).strip_edges()
	var detail := str(heard.get("detail", ""))
	if text == "":
		mic_status_changed.emit(true, detail)
		mic_transcript_ready.emit("")
		return
	mic_status_changed.emit(true, "Heard: %s" % text)
	mic_transcript_ready.emit(text)


func shutdown() -> void:
	stop_push_to_talk()
	if _live:
		_live.shutdown()
	_stop_camera()


func _mono_pcm(wav: AudioStreamWAV) -> PackedByteArray:
	var data := wav.data
	if not wav.stereo:
		return data
	var frames := int(data.size() / 4)
	var out := PackedByteArray()
	out.resize(frames * 2)
	for i in frames:
		out[i * 2] = data[i * 4]
		out[i * 2 + 1] = data[i * 4 + 1]
	return out
