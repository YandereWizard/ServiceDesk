extends Node
## Persisted player preferences (ConfigFile → user://settings.cfg).

signal settings_changed

const PATH := "user://settings.cfg"
const SECTION := "display"
const AUDIO := "audio"
const INPUT := "input"
const GAME := "game"
const APPEARANCE := "appearance"
const LAYOUT := "layout"
const _DeskTheme = preload("res://scripts/desk_theme.gd")
const _DeskLayout = preload("res://scripts/desk_layout.gd")

var second_window_enabled: bool = false
var second_screen_index: int = 0
## "" until the first-launch prompt. Then "single" or "dual".
var monitor_mode: String = ""
var monitor_fullscreen: bool = false
var monitor_split: bool = false
var monitor_prompted: bool = false
var screen_chosen: bool = false
var master_volume: float = 1.0
var ring_volume: float = 0.8
## softphone, desk, or classic. See scripts/ringtone.gd.
var ringtone_id: String = "softphone"
var music_volume: float = 0.55
var voice_volume: float = 1.0
var sfx_volume: float = 0.9
var minigame_volume: float = 0.8
var input_device: String = ""
var ptt_keycode: int = KEY_V
var ptt_space: bool = true
## Empty means search: Windows py -3, python, python3; elsewhere python3 then python.
var python_path: String = ""
## When false, the shift file's caller_id_percent is the source of truth (0 today).
var caller_id_override: bool = false
var caller_id_percent: float = 0.0
var theme_id: String = "dark"
var layout_preset: String = "default"
var layout_compact: bool = false
var layout_left: String = "call,knowledge"
var layout_center: String = "incident"
var layout_right: String = "stress,queue"


func _ready() -> void:
	load_from_disk()
	ensure_buses()
	apply_audio()


func load_from_disk() -> void:
	var cfg := ConfigFile.new()
	var err := cfg.load(PATH)
	if err != OK:
		return
	second_window_enabled = bool(cfg.get_value(SECTION, "second_window", false))
	second_screen_index = int(cfg.get_value(SECTION, "second_screen", 0))
	monitor_mode = str(cfg.get_value(SECTION, "monitor_mode", ""))
	if monitor_mode != "single" and monitor_mode != "dual":
		monitor_mode = "dual" if second_window_enabled else ""
	monitor_fullscreen = bool(cfg.get_value(SECTION, "monitor_fullscreen", false))
	monitor_split = bool(cfg.get_value(SECTION, "monitor_split", false))
	monitor_prompted = bool(cfg.get_value(SECTION, "monitor_prompted", false))
	screen_chosen = bool(cfg.get_value(SECTION, "screen_chosen", false))
	if monitor_mode == "dual":
		second_window_enabled = true
	elif monitor_mode == "single":
		second_window_enabled = false
	var master_raw: Variant = cfg.get_value(AUDIO, "master", 1.0)
	var ring_raw: Variant = cfg.get_value(AUDIO, "ring", 0.8)
	var music_raw: Variant = cfg.get_value(AUDIO, "music", 0.55)
	var voice_raw: Variant = cfg.get_value(AUDIO, "voice", 1.0)
	var sfx_raw: Variant = cfg.get_value(AUDIO, "sfx", 0.9)
	var minigame_raw: Variant = cfg.get_value(AUDIO, "minigames", 0.8)
	master_volume = _stored_volume(master_raw, 1.0)
	ring_volume = _stored_volume(ring_raw, 0.8)
	ringtone_id = _clean_ringtone(str(cfg.get_value(AUDIO, "ringtone", "softphone")))
	music_volume = _stored_volume(music_raw, 0.55)
	voice_volume = _stored_volume(voice_raw, 1.0)
	sfx_volume = _stored_volume(sfx_raw, 0.9)
	minigame_volume = _stored_volume(minigame_raw, 0.8)
	var repaired := _volume_was_repaired(master_raw, master_volume)
	repaired = repaired or _volume_was_repaired(ring_raw, ring_volume)
	repaired = repaired or _volume_was_repaired(music_raw, music_volume)
	repaired = repaired or _volume_was_repaired(voice_raw, voice_volume)
	repaired = repaired or _volume_was_repaired(sfx_raw, sfx_volume)
	repaired = repaired or _volume_was_repaired(minigame_raw, minigame_volume)
	input_device = str(cfg.get_value(AUDIO, "input_device", ""))
	ptt_keycode = int(cfg.get_value(INPUT, "ptt_keycode", KEY_V))
	ptt_space = bool(cfg.get_value(INPUT, "ptt_space", true))
	python_path = str(cfg.get_value(INPUT, "python_path", ""))
	caller_id_override = bool(cfg.get_value(GAME, "caller_id_override", false))
	caller_id_percent = float(cfg.get_value(GAME, "caller_id_percent", 0.0))
	theme_id = _DeskTheme.normalize(str(cfg.get_value(APPEARANCE, "theme", "dark")))
	layout_preset = str(cfg.get_value(LAYOUT, "preset", "default"))
	layout_compact = bool(cfg.get_value(LAYOUT, "compact", false))
	layout_left = str(cfg.get_value(LAYOUT, "left", "call,knowledge"))
	layout_center = str(cfg.get_value(LAYOUT, "center", "incident"))
	layout_right = str(cfg.get_value(LAYOUT, "right", "stress,queue"))
	_clamp_screen_index()
	_clamp_volumes()
	if repaired:
		save_to_disk()


func save_to_disk() -> void:
	_clamp_screen_index()
	_clamp_volumes()
	var cfg := ConfigFile.new()
	# Preserve unrelated sections if the file already exists.
	cfg.load(PATH)
	cfg.set_value(SECTION, "second_window", second_window_enabled)
	cfg.set_value(SECTION, "second_screen", second_screen_index)
	cfg.set_value(SECTION, "monitor_mode", monitor_mode)
	cfg.set_value(SECTION, "monitor_fullscreen", monitor_fullscreen)
	cfg.set_value(SECTION, "monitor_split", monitor_split)
	cfg.set_value(SECTION, "monitor_prompted", monitor_prompted)
	cfg.set_value(SECTION, "screen_chosen", screen_chosen)
	cfg.set_value(AUDIO, "master", master_volume)
	cfg.set_value(AUDIO, "ring", ring_volume)
	cfg.set_value(AUDIO, "ringtone", ringtone_id)
	cfg.set_value(AUDIO, "music", music_volume)
	cfg.set_value(AUDIO, "voice", voice_volume)
	cfg.set_value(AUDIO, "sfx", sfx_volume)
	cfg.set_value(AUDIO, "minigames", minigame_volume)
	cfg.set_value(AUDIO, "input_device", input_device)
	cfg.set_value(INPUT, "ptt_keycode", ptt_keycode)
	cfg.set_value(INPUT, "ptt_space", ptt_space)
	cfg.set_value(INPUT, "python_path", python_path)
	cfg.set_value(GAME, "caller_id_override", caller_id_override)
	cfg.set_value(GAME, "caller_id_percent", caller_id_percent)
	cfg.set_value(APPEARANCE, "theme", theme_id)
	cfg.set_value(LAYOUT, "preset", layout_preset)
	cfg.set_value(LAYOUT, "compact", layout_compact)
	cfg.set_value(LAYOUT, "left", layout_left)
	cfg.set_value(LAYOUT, "center", layout_center)
	cfg.set_value(LAYOUT, "right", layout_right)
	cfg.save(PATH)
	apply_audio()
	settings_changed.emit()


func set_second_window_enabled(enabled: bool, persist: bool = true) -> void:
	set_monitor_mode("dual" if enabled else "single", persist)


func set_monitor_mode(mode: String, persist: bool = true) -> void:
	var cleaned := "dual" if mode == "dual" else "single"
	var window_on := cleaned == "dual"
	if monitor_mode == cleaned and second_window_enabled == window_on and monitor_prompted:
		return
	monitor_mode = cleaned
	second_window_enabled = window_on
	monitor_prompted = true
	if persist:
		save_to_disk()
	else:
		settings_changed.emit()


func set_monitor_fullscreen(enabled: bool, persist: bool = true) -> void:
	if monitor_fullscreen == enabled:
		return
	monitor_fullscreen = enabled
	if persist:
		save_to_disk()
	else:
		settings_changed.emit()


func set_monitor_split(enabled: bool, persist: bool = true) -> void:
	if monitor_split == enabled:
		return
	monitor_split = enabled
	if persist:
		save_to_disk()
	else:
		settings_changed.emit()


func set_second_screen_index(index: int, persist: bool = true) -> void:
	var clamped := clampi(index, 0, maxi(DisplayServer.get_screen_count() - 1, 0))
	var changed := second_screen_index != clamped or not screen_chosen
	second_screen_index = clamped
	screen_chosen = true
	if not changed:
		return
	if persist:
		save_to_disk()
	else:
		settings_changed.emit()


func set_volume(which: String, linear: float, persist: bool = true) -> void:
	var value := clampf(linear, 0.0, 1.0)
	if which == "master":
		master_volume = value
	elif which == "ring":
		ring_volume = value
	elif which == "music":
		music_volume = value
	elif which == "voice":
		voice_volume = value
	elif which == "sfx":
		sfx_volume = value
	elif which == "minigames":
		minigame_volume = value
	else:
		return
	if persist:
		save_to_disk()
	else:
		apply_audio()
		settings_changed.emit()


func set_ringtone(id: String, persist: bool = true) -> void:
	var cleaned := _clean_ringtone(id)
	if ringtone_id == cleaned:
		return
	ringtone_id = cleaned
	if persist:
		save_to_disk()
	else:
		settings_changed.emit()


func set_input_device(device: String, persist: bool = true) -> void:
	if input_device == device:
		apply_audio()
		return
	input_device = device
	if persist:
		save_to_disk()
	else:
		apply_audio()
		settings_changed.emit()


func set_ptt_keycode(code: int, persist: bool = true) -> void:
	if code <= 0:
		return
	ptt_keycode = code
	if persist:
		save_to_disk()
	else:
		settings_changed.emit()


func set_python_path(path: String, persist: bool = true) -> void:
	var cleaned := path.strip_edges()
	if python_path == cleaned:
		return
	python_path = cleaned
	if persist:
		save_to_disk()
	else:
		settings_changed.emit()


func set_ptt_space(enabled: bool, persist: bool = true) -> void:
	ptt_space = enabled
	if persist:
		save_to_disk()
	else:
		settings_changed.emit()


func set_theme_id(id: String, persist: bool = true) -> void:
	var cleaned := _DeskTheme.normalize(id)
	if theme_id == cleaned:
		return
	theme_id = cleaned
	if persist:
		save_to_disk()
	else:
		settings_changed.emit()


func set_layout(preset: String, compact: bool, left: String, center: String, right: String, persist: bool = true) -> void:
	layout_preset = preset
	layout_compact = compact
	layout_left = left
	layout_center = center
	layout_right = right
	if persist:
		save_to_disk()
	else:
		settings_changed.emit()


func layout_state() -> Dictionary:
	return _DeskLayout.sanitize(layout_preset, layout_compact, layout_left, layout_center, layout_right)


func set_caller_id_percent(percent: float, persist: bool = true) -> void:
	caller_id_override = true
	caller_id_percent = clampf(percent, 0.0, 100.0)
	if persist:
		save_to_disk()
	else:
		settings_changed.emit()


func effective_caller_id_percent(shift: Dictionary) -> float:
	if caller_id_override:
		return clampf(caller_id_percent, 0.0, 100.0)
	return clampf(float(shift.get("caller_id_percent", 0.0)), 0.0, 100.0)


func is_ptt_event(event: InputEventKey) -> bool:
	var code := event.physical_keycode
	if code == 0:
		code = event.keycode
	if code == ptt_keycode:
		return true
	if ptt_space and (code == KEY_SPACE or event.keycode == KEY_SPACE):
		return true
	return false


func ptt_label() -> String:
	var name := OS.get_keycode_string(ptt_keycode)
	if name == "":
		name = "V"
	if ptt_space and ptt_keycode != KEY_SPACE:
		return "%s (Space when not typing)" % name
	return name


func screen_count() -> int:
	return DisplayServer.get_screen_count()


func screen_label(index: int) -> String:
	var count := screen_count()
	if count <= 0:
		return "No displays detected"
	if index < 0 or index >= count:
		return "Display ?"
	var size := DisplayServer.screen_get_size(index)
	var primary := ""
	if index == DisplayServer.get_primary_screen():
		primary = " (primary)"
	return "Display %d — %d×%d%s" % [index + 1, size.x, size.y, primary]


func input_devices() -> PackedStringArray:
	if AudioServer.has_method("get_input_device_list"):
		return AudioServer.get_input_device_list()
	return PackedStringArray()


func ensure_buses() -> void:
	_ensure_bus("Ring")
	_ensure_bus("Music")
	_ensure_bus("Voice")
	_ensure_bus("SFX")
	_ensure_bus("Minigames")
	var idx := AudioServer.get_bus_index("Record")
	if idx == -1:
		AudioServer.add_bus()
		idx = AudioServer.bus_count - 1
		AudioServer.set_bus_name(idx, "Record")
		AudioServer.set_bus_send(idx, "Master")
	AudioServer.set_bus_mute(idx, true)


func apply_audio() -> void:
	ensure_buses()
	_set_linear("Master", master_volume)
	_set_linear("Ring", ring_volume)
	_set_linear("Music", music_volume)
	_set_linear("Voice", voice_volume)
	_set_linear("SFX", sfx_volume)
	_set_linear("Minigames", minigame_volume)
	if input_device == "":
		return
	var devices := input_devices()
	var known := false
	for device in devices:
		if str(device) == input_device:
			known = true
			break
	if known or input_device == "Default":
		AudioServer.input_device = input_device


func _ensure_bus(bus_name: String) -> void:
	if AudioServer.get_bus_index(bus_name) != -1:
		return
	AudioServer.add_bus()
	var idx := AudioServer.bus_count - 1
	AudioServer.set_bus_name(idx, bus_name)
	AudioServer.set_bus_send(idx, "Master")


func _set_linear(bus_name: String, linear: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx < 0:
		return
	var value := clampf(linear, 0.0, 1.0)
	if value <= 0.001:
		AudioServer.set_bus_volume_db(idx, -60.0)
	else:
		AudioServer.set_bus_volume_db(idx, linear_to_db(value))


func _clamp_screen_index() -> void:
	var count := screen_count()
	if count <= 0:
		second_screen_index = 0
		return
	second_screen_index = clampi(second_screen_index, 0, count - 1)


## Linear 0–1. A saved -80 (or any decibel leftover) is silence, so it becomes the fallback.
func _stored_volume(raw: Variant, fallback: float) -> float:
	var value := float(raw)
	if is_nan(value) or is_inf(value) or value < 0.0:
		if value <= -40.0 or is_nan(value) or is_inf(value):
			return fallback
		return clampf(db_to_linear(value), 0.05, 1.0)
	if value > 1.0:
		return fallback
	return value


func _volume_was_repaired(raw: Variant, cleaned: float) -> bool:
	return absf(float(raw) - cleaned) > 0.001


func _clean_ringtone(id: String) -> String:
	if id == "desk" or id == "classic":
		return id
	return "softphone"


func _clamp_volumes() -> void:
	master_volume = clampf(master_volume, 0.0, 1.0)
	ring_volume = clampf(ring_volume, 0.0, 1.0)
	music_volume = clampf(music_volume, 0.0, 1.0)
	voice_volume = clampf(voice_volume, 0.0, 1.0)
	sfx_volume = clampf(sfx_volume, 0.0, 1.0)
	minigame_volume = clampf(minigame_volume, 0.0, 1.0)
	caller_id_percent = clampf(caller_id_percent, 0.0, 100.0)
	if ptt_keycode <= 0:
		ptt_keycode = KEY_V
