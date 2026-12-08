extends CanvasLayer
## Settings overlay. Esc from the title or the desk.
## Audio, microphone, push-to-talk, and where the second monitor lives.

signal closed

const BG_DIM := Color(0.04, 0.06, 0.08, 0.72)
const PANEL := Color("1e2834")
const PANEL_EDGE := Color("2a3848")
const ACCENT := Color("3dba9c")
const TEXT := Color("e6edf2")
const MUTED := Color("8a9ba8")
const TICKET_BG := Color("161e28")

var _mode_dual: Button
var _mode_single: Button
var _full_check: CheckButton
var _split_check: CheckButton
var _screen_option: OptionButton
var _screen_hint: Label
var _panel_root: Control
var _master: HSlider
var _ring: HSlider
var _music: HSlider
var _voice: HSlider
var _sfx: HSlider
var _minigames: HSlider
var _mic_option: OptionButton
var _mic_hint: Label
var _meter: ProgressBar
const _Speech = preload("res://scripts/speech_to_text.gd")
const _DeskTheme = preload("res://scripts/desk_theme.gd")
const _DeskLayout = preload("res://scripts/desk_layout.gd")
const _Ringtone = preload("res://scripts/ringtone.gd")
const _Voice = preload("res://scripts/call_voice.gd")
const _Live = preload("res://scripts/live_stt.gd")

var _ptt_btn: Button
var _ptt_space: CheckButton
var _python_edit: LineEdit
var _voice_status: Label
var _test_voice_btn: Button
var _test_mic_btn: Button
var _mic_heard: Label
var _tone_buttons: Dictionary = {}
var _tone_preview: AudioStreamPlayer
var _caller_preview: Node
var _mic_live: RefCounted
var _mic_testing: bool = false
var _caller_id: HSlider
var _caller_id_label: Label
var _theme_buttons: Dictionary = {}
var _mic: AudioStreamPlayer
var _capturing_ptt: bool = false
var _ready_sliders: bool = false
var _refreshing: bool = false


func _ready() -> void:
	layer = 64
	_build()
	_refresh_from_settings()
	_ready_sliders = true
	UserSettings.settings_changed.connect(_on_external_settings_changed)


func _process(delta: float) -> void:
	_pump_mic_test(delta)
	if not visible or _meter == null or _mic == null or not _mic.playing:
		return
	var idx := AudioServer.get_bus_index("Record")
	if idx < 0:
		return
	_meter.value = clampf(_mic_level(idx) * 8.0, 0.0, 1.0) * 100.0


func _mic_level(bus_index: int) -> float:
	# 4.2+ reports decibels. 4.1 reports a linear peak. Call so both builds parse.
	if AudioServer.has_method("get_bus_peak_volume_left_db"):
		var db := float(AudioServer.call("get_bus_peak_volume_left_db", bus_index, 0))
		return db_to_linear(db)
	if AudioServer.has_method("get_bus_peak_volume_left"):
		return float(AudioServer.call("get_bus_peak_volume_left", bus_index))
	return 0.0


func _input(event: InputEvent) -> void:
	if not visible or not _capturing_ptt:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var key := event as InputEventKey
		if key.keycode == KEY_ESCAPE or key.physical_keycode == KEY_ESCAPE:
			_capturing_ptt = false
			_refresh_ptt_button()
			get_viewport().set_input_as_handled()
			return
		var code := key.physical_keycode
		if code == 0:
			code = key.keycode
		UserSettings.set_ptt_keycode(code)
		_capturing_ptt = false
		_refresh_ptt_button()
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not visible or _capturing_ptt:
		return
	if event.is_action_pressed("ui_cancel"):
		_close()
		get_viewport().set_input_as_handled()


func open() -> void:
	_refresh_from_settings()
	_skin()
	visible = true
	_start_meter()
	call_deferred("_refresh_voice_status")
	SecondDisplay.set_ui_blocking(true)
	if _mode_dual:
		_mode_dual.grab_focus()


func _close() -> void:
	_capturing_ptt = false
	_stop_meter()
	_stop_tone_preview()
	_end_mic_test(false)
	visible = false
	SecondDisplay.set_ui_blocking(false)
	closed.emit()


func _build() -> void:
	var dim := ColorRect.new()
	dim.color = BG_DIM
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.gui_input.connect(_on_dim_input)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	_panel_root = PanelContainer.new()
	_panel_root.custom_minimum_size = Vector2(480, 560)
	var sb := StyleBoxFlat.new()
	sb.bg_color = PANEL
	sb.set_border_width_all(1)
	sb.border_color = PANEL_EDGE
	sb.set_corner_radius_all(6)
	_panel_root.add_theme_stylebox_override("panel", sb)
	center.add_child(_panel_root)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	_panel_root.add_child(margin)

	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 8)
	margin.add_child(outer)

	var title_row := HBoxContainer.new()
	var title := Label.new()
	title.text = "Settings"
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", TEXT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(title)
	var close_btn := Button.new()
	close_btn.text = "Close"
	_style_ghost(close_btn)
	close_btn.pressed.connect(_close)
	title_row.add_child(close_btn)
	outer.add_child(title_row)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.custom_minimum_size = Vector2(440, 480)
	outer.add_child(scroll)

	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 8)
	scroll.add_child(v)

	_add_section(v, "APPEARANCE")
	var theme_row := HBoxContainer.new()
	theme_row.add_theme_constant_override("separation", 6)
	v.add_child(theme_row)
	for theme_id in ["dark", "light", "win98"]:
		var theme_btn := Button.new()
		theme_btn.text = _DeskTheme.display_name(theme_id)
		theme_btn.pressed.connect(_on_theme.bind(theme_id))
		theme_row.add_child(theme_btn)
		_theme_buttons[theme_id] = theme_btn
	var theme_note := Label.new()
	theme_note.text = "Light, Dark, and Help Desk '98. Saved in user://settings.cfg."
	theme_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	theme_note.add_theme_font_size_override("font_size", 11)
	v.add_child(theme_note)

	_add_section(v, "LAYOUT")
	var layout_row := HBoxContainer.new()
	layout_row.add_theme_constant_override("separation", 6)
	v.add_child(layout_row)
	var presets := [
		["default", "Default"],
		["caller_left", "Caller left"],
		["caller_right", "Caller right"],
		["compact", "Compact"],
	]
	for preset in presets:
		var preset_btn := Button.new()
		preset_btn.text = str(preset[1])
		preset_btn.pressed.connect(_on_layout_preset.bind(str(preset[0])))
		layout_row.add_child(preset_btn)
	var edit_btn := Button.new()
	edit_btn.text = "Edit layout"
	edit_btn.pressed.connect(_on_edit_layout)
	v.add_child(edit_btn)
	var layout_note := Label.new()
	layout_note.text = "Presets save for the classic desk shell. The shift you play uses one compact layout."
	layout_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout_note.add_theme_font_size_override("font_size", 11)
	v.add_child(layout_note)

	_add_section(v, "AUDIO")
	_master = _add_slider(v, "Master", "_on_master")
	_music = _add_slider(v, "Music (hold music)", "_on_music")
	_sfx = _add_slider(v, "SFX", "_on_sfx")
	_voice = _add_slider(v, "Caller voices", "_on_voice")
	_minigames = _add_slider(v, "Minigames", "_on_minigames")
	_ring = _add_slider(v, "Ring", "_on_ring")
	var tone_row := HBoxContainer.new()
	tone_row.add_theme_constant_override("separation", 8)
	v.add_child(tone_row)
	for tone_id in _Ringtone.ids():
		var tone_btn := Button.new()
		tone_btn.text = _Ringtone.label_for(str(tone_id))
		_style_ghost(tone_btn)
		tone_btn.pressed.connect(_on_ringtone.bind(str(tone_id)))
		tone_row.add_child(tone_btn)
		_tone_buttons[str(tone_id)] = tone_btn
	var tone_tests := HBoxContainer.new()
	tone_tests.add_theme_constant_override("separation", 8)
	v.add_child(tone_tests)
	var test_ring := Button.new()
	test_ring.text = "Test ringtone"
	_style_ghost(test_ring)
	test_ring.pressed.connect(_on_test_ringtone)
	tone_tests.add_child(test_ring)
	var test_click := Button.new()
	test_click.text = "Test click"
	_style_ghost(test_click)
	test_click.pressed.connect(_on_test_click)
	tone_tests.add_child(test_click)

	_add_section(v, "MICROPHONE")
	var mic_lbl := Label.new()
	mic_lbl.text = "Input device"
	mic_lbl.add_theme_font_size_override("font_size", 12)
	mic_lbl.add_theme_color_override("font_color", TEXT)
	v.add_child(mic_lbl)
	_mic_option = OptionButton.new()
	_mic_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mic_option.item_selected.connect(_on_mic_selected)
	v.add_child(_mic_option)
	_mic_hint = Label.new()
	_mic_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_mic_hint.add_theme_font_size_override("font_size", 11)
	_mic_hint.add_theme_color_override("font_color", MUTED)
	v.add_child(_mic_hint)
	var meter_lbl := Label.new()
	meter_lbl.text = "Live level — speak to test"
	meter_lbl.add_theme_font_size_override("font_size", 12)
	meter_lbl.add_theme_color_override("font_color", TEXT)
	v.add_child(meter_lbl)
	_meter = ProgressBar.new()
	_meter.min_value = 0
	_meter.max_value = 100
	_meter.value = 0
	_meter.show_percentage = false
	_meter.custom_minimum_size = Vector2(0, 14)
	var fill := StyleBoxFlat.new()
	fill.bg_color = ACCENT
	fill.set_corner_radius_all(2)
	var track := StyleBoxFlat.new()
	track.bg_color = TICKET_BG
	track.set_corner_radius_all(2)
	_meter.add_theme_stylebox_override("fill", fill)
	_meter.add_theme_stylebox_override("background", track)
	v.add_child(_meter)

	_add_section(v, "PUSH TO TALK")
	_ptt_btn = Button.new()
	_ptt_btn.text = "Push-to-talk: V"
	_style_ghost(_ptt_btn)
	_ptt_btn.pressed.connect(_on_capture_ptt)
	v.add_child(_ptt_btn)
	_ptt_space = CheckButton.new()
	_ptt_space.text = "Also use Space when you are not typing"
	_ptt_space.add_theme_color_override("font_color", TEXT)
	_ptt_space.toggled.connect(_on_ptt_space)
	v.add_child(_ptt_space)
	var ptt_note := Label.new()
	ptt_note.text = "Hold the key to record. It fills the greeting, the name, or the question. Typing always works if speech is missing."
	ptt_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ptt_note.add_theme_font_size_override("font_size", 11)
	ptt_note.add_theme_color_override("font_color", MUTED)
	v.add_child(ptt_note)
	var py_lbl := Label.new()
	py_lbl.text = "Optional Python fallback"
	py_lbl.add_theme_font_size_override("font_size", 12)
	py_lbl.add_theme_color_override("font_color", TEXT)
	v.add_child(py_lbl)
	_python_edit = LineEdit.new()
	_python_edit.placeholder_text = "Leave blank. Windows uses built-in speech."
	_python_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_python_edit.text_submitted.connect(_on_python_submitted)
	_python_edit.focus_exited.connect(_commit_python_path)
	v.add_child(_python_edit)
	_voice_status = Label.new()
	_voice_status.text = "Built-in speech runs on Windows. You can type instead."
	_voice_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_voice_status.add_theme_font_size_override("font_size", 12)
	_voice_status.add_theme_color_override("font_color", TEXT)
	v.add_child(_voice_status)
	var voice_row := HBoxContainer.new()
	voice_row.add_theme_constant_override("separation", 8)
	v.add_child(voice_row)
	_test_voice_btn = Button.new()
	_test_voice_btn.text = "Test voice"
	_style_ghost(_test_voice_btn)
	_test_voice_btn.pressed.connect(_on_test_voice)
	voice_row.add_child(_test_voice_btn)
	_test_mic_btn = Button.new()
	_test_mic_btn.text = "Test microphone"
	_style_ghost(_test_mic_btn)
	_test_mic_btn.pressed.connect(_on_test_mic)
	voice_row.add_child(_test_mic_btn)
	_mic_heard = Label.new()
	_mic_heard.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_mic_heard.add_theme_font_size_override("font_size", 12)
	_mic_heard.add_theme_color_override("font_color", TEXT)
	v.add_child(_mic_heard)

	_add_section(v, "CALLER ID")
	_caller_id_label = Label.new()
	_caller_id_label.text = "Pre-identify 0% of callers"
	_caller_id_label.add_theme_font_size_override("font_size", 12)
	_caller_id_label.add_theme_color_override("font_color", TEXT)
	v.add_child(_caller_id_label)
	_caller_id = HSlider.new()
	_caller_id.min_value = 0
	_caller_id.max_value = 100
	_caller_id.step = 1
	_caller_id.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_caller_id.value_changed.connect(_on_caller_id)
	v.add_child(_caller_id)
	var id_note := Label.new()
	id_note.text = "Campaign default is 0. Above 0, that share of calls shows a number and a likely name. You still type the name to confirm."
	id_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	id_note.add_theme_font_size_override("font_size", 11)
	id_note.add_theme_color_override("font_color", MUTED)
	v.add_child(id_note)

	_add_section(v, "SECOND MONITOR")
	var mode_row := HBoxContainer.new()
	mode_row.add_theme_constant_override("separation", 8)
	v.add_child(mode_row)
	_mode_dual = Button.new()
	_mode_dual.text = "Two screens"
	_style_ghost(_mode_dual)
	_mode_dual.pressed.connect(_on_mode_dual)
	mode_row.add_child(_mode_dual)
	_mode_single = Button.new()
	_mode_single.text = "One window"
	_style_ghost(_mode_single)
	_mode_single.pressed.connect(_on_mode_single)
	mode_row.add_child(_mode_single)
	var dual_lbl := Label.new()
	dual_lbl.text = "Two screens puts the games on another display. One window keeps them here: Tab slides between the desk and the games."
	dual_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dual_lbl.add_theme_font_size_override("font_size", 12)
	dual_lbl.add_theme_color_override("font_color", MUTED)
	v.add_child(dual_lbl)
	_full_check = CheckButton.new()
	_full_check.text = "Fullscreen on the second display"
	_full_check.add_theme_color_override("font_color", TEXT)
	_full_check.toggled.connect(_on_fullscreen)
	v.add_child(_full_check)
	_split_check = CheckButton.new()
	_split_check.text = "Side by side when the window is wide"
	_split_check.tooltip_text = "In one window, at 1500 pixels or wider, the desk and the games sit next to each other."
	_split_check.add_theme_color_override("font_color", TEXT)
	_split_check.toggled.connect(_on_split)
	v.add_child(_split_check)
	var screen_lbl := Label.new()
	screen_lbl.text = "Target display"
	screen_lbl.add_theme_font_size_override("font_size", 12)
	screen_lbl.add_theme_color_override("font_color", TEXT)
	v.add_child(screen_lbl)
	_screen_option = OptionButton.new()
	_screen_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_screen_option.item_selected.connect(_on_screen_selected)
	v.add_child(_screen_option)
	_screen_hint = Label.new()
	_screen_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_screen_hint.add_theme_font_size_override("font_size", 11)
	_screen_hint.add_theme_color_override("font_color", MUTED)
	v.add_child(_screen_hint)

	var footer := Label.new()
	footer.text = "Esc closes Settings. Audio input is enabled in the project (audio/driver/enable_input). The keyboard still finishes every call."
	footer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	footer.add_theme_font_size_override("font_size", 11)
	footer.add_theme_color_override("font_color", Color(MUTED.r, MUTED.g, MUTED.b, 0.85))
	v.add_child(footer)
	_skin()


func _add_section(parent: Node, text: String) -> void:
	var section := Label.new()
	section.text = text
	section.add_theme_font_size_override("font_size", 11)
	section.add_theme_color_override("font_color", MUTED)
	parent.add_child(section)


func _add_slider(parent: Node, label_text: String, method_name: String) -> HSlider:
	var label := Label.new()
	label.text = label_text
	label.add_theme_font_size_override("font_size", 12)
	label.add_theme_color_override("font_color", TEXT)
	parent.add_child(label)
	var slider := HSlider.new()
	slider.min_value = 0
	slider.max_value = 100
	slider.step = 1
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.value_changed.connect(Callable(self, method_name))
	parent.add_child(slider)
	return slider


func _on_dim_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_close()


func _refresh_from_settings() -> void:
	_refreshing = true
	_populate_screens()
	_populate_mics()
	_refresh_mode_buttons()
	_set_slider(_master, UserSettings.master_volume)
	_set_slider(_ring, UserSettings.ring_volume)
	_set_slider(_music, UserSettings.music_volume)
	_set_slider(_voice, UserSettings.voice_volume)
	_set_slider(_sfx, UserSettings.sfx_volume)
	_set_slider(_minigames, UserSettings.minigame_volume)
	if _ptt_space:
		_ptt_space.set_pressed_no_signal(UserSettings.ptt_space)
	if _python_edit:
		_python_edit.text = UserSettings.python_path
	if _caller_id:
		var shown := UserSettings.caller_id_percent if UserSettings.caller_id_override else 0.0
		_caller_id.set_value_no_signal(shown)
		_caller_id_label.text = "Pre-identify %d%% of callers" % int(shown)
	_refresh_ptt_button()
	_mark_tone_buttons()
	_update_picker_enabled()
	_refreshing = false


func _set_slider(slider: HSlider, linear: float) -> void:
	if slider == null:
		return
	slider.set_value_no_signal(clampf(linear, 0.0, 1.0) * 100.0)


func _on_external_settings_changed() -> void:
	if not visible:
		return
	_refresh_mode_buttons()
	_update_picker_enabled()
	_refresh_ptt_button()


func _populate_screens() -> void:
	_screen_option.clear()
	var count := UserSettings.screen_count()
	if count <= 0:
		_screen_option.add_item("No displays detected", 0)
		_screen_option.disabled = true
		_screen_hint.text = "No displays reported by the OS."
		return
	for i in count:
		_screen_option.add_item(UserSettings.screen_label(i), i)
	var idx := clampi(UserSettings.second_screen_index, 0, count - 1)
	_screen_option.select(idx)
	if count == 1:
		_screen_option.disabled = true
		_screen_hint.text = "Only one display is plugged in. Two screens switches back to one window until another display is connected."
	else:
		_screen_option.disabled = UserSettings.monitor_mode != "dual"
		_screen_hint.text = "Choose which display hosts the games."


func _populate_mics() -> void:
	_mic_option.clear()
	_mic_option.add_item("System default", 0)
	var devices := UserSettings.input_devices()
	var select := 0
	for i in devices.size():
		var name := str(devices[i])
		_mic_option.add_item(name, i + 1)
		if name == UserSettings.input_device:
			select = i + 1
	if devices.is_empty():
		_mic_option.disabled = true
		_mic_hint.text = "No input devices reported. Typing still finishes the call. Enable a mic in the OS, then reopen Settings."
	else:
		_mic_option.disabled = false
		_mic_hint.text = "Uses AudioServer.get_input_device_list(). The project already sets audio/driver/enable_input."
	_mic_option.select(select)


func _update_picker_enabled() -> void:
	var count := UserSettings.screen_count()
	if count <= 1:
		_screen_option.disabled = true
	else:
		_screen_option.disabled = UserSettings.monitor_mode != "dual"


func _refresh_mode_buttons() -> void:
	var dual := UserSettings.monitor_mode == "dual"
	if _mode_dual:
		_mode_dual.text = "Two screens  ·  on" if dual else "Two screens"
	if _mode_single:
		var single_on := UserSettings.monitor_prompted and not dual
		_mode_single.text = "One window  ·  on" if single_on else "One window"
	if _full_check:
		_full_check.set_pressed_no_signal(UserSettings.monitor_fullscreen)
	if _split_check:
		_split_check.set_pressed_no_signal(UserSettings.monitor_split)


func _on_mode_dual() -> void:
	UserSettings.set_monitor_mode("dual")
	_update_picker_enabled()
	if UserSettings.screen_count() > 1 and _screen_option:
		UserSettings.set_second_screen_index(_screen_option.get_selected_id())


func _on_mode_single() -> void:
	UserSettings.set_monitor_mode("single")
	_update_picker_enabled()


func _on_fullscreen(pressed: bool) -> void:
	UserSettings.set_monitor_fullscreen(pressed)


func _on_split(pressed: bool) -> void:
	UserSettings.set_monitor_split(pressed)


func _on_screen_selected(index: int) -> void:
	var id := _screen_option.get_item_id(index)
	UserSettings.set_second_screen_index(id)


func _on_master(value: float) -> void:
	if not _ready_sliders:
		return
	UserSettings.set_volume("master", value / 100.0)


func _on_ring(value: float) -> void:
	if not _ready_sliders:
		return
	UserSettings.set_volume("ring", value / 100.0)


func _on_music(value: float) -> void:
	if not _ready_sliders:
		return
	UserSettings.set_volume("music", value / 100.0)


func _on_voice(value: float) -> void:
	if not _ready_sliders:
		return
	UserSettings.set_volume("voice", value / 100.0)


func _on_sfx(value: float) -> void:
	if not _ready_sliders:
		return
	UserSettings.set_volume("sfx", value / 100.0)


func _on_minigames(value: float) -> void:
	if not _ready_sliders:
		return
	UserSettings.set_volume("minigames", value / 100.0)


func _on_mic_selected(index: int) -> void:
	if _refreshing or not _ready_sliders:
		return
	var id := _mic_option.get_item_id(index)
	if id <= 0:
		UserSettings.set_input_device("")
		return
	UserSettings.set_input_device(_mic_option.get_item_text(index))
	_restart_meter()


func _on_capture_ptt() -> void:
	_capturing_ptt = true
	_ptt_btn.text = "Press a key… (Esc cancels)"


func _on_python_submitted(_text: String) -> void:
	_commit_python_path()


func _commit_python_path() -> void:
	if _refreshing or _python_edit == null:
		return
	UserSettings.set_python_path(_python_edit.text)
	_refresh_voice_status()


func _refresh_voice_status() -> void:
	if _voice_status == null:
		return
	var status: Dictionary = _Speech.describe(true)
	_voice_status.text = str(status.get("line", "Built-in speech runs on Windows. You can type instead."))


func _on_ringtone(id: String) -> void:
	UserSettings.set_ringtone(id)
	_mark_tone_buttons()
	_play_tone(id, false)


func _mark_tone_buttons() -> void:
	for id in _tone_buttons.keys():
		var btn: Button = _tone_buttons[id]
		btn.theme_type_variation = "PrimaryButton" if str(id) == UserSettings.ringtone_id else "GhostButton"


func _on_test_ringtone() -> void:
	_play_tone(UserSettings.ringtone_id, false)


func _on_test_click() -> void:
	_stop_tone_preview()
	UserSettings.ensure_buses()
	_tone_preview = AudioStreamPlayer.new()
	_tone_preview.bus = "SFX"
	var click = load("res://audio/sfx/click.wav")
	if click is AudioStream:
		_tone_preview.stream = click
	add_child(_tone_preview)
	_tone_preview.play()
	var idx := AudioServer.get_bus_index("SFX")
	var vol := -80.0
	if idx >= 0:
		vol = AudioServer.get_bus_volume_db(idx)
	print("SFX click test bus=SFX vol=%.1f dB" % vol)


func _play_tone(id: String, looping: bool) -> void:
	_stop_tone_preview()
	UserSettings.ensure_buses()
	var stream := _Ringtone.make(id)
	if not looping:
		stream.loop_mode = AudioStreamWAV.LOOP_DISABLED
	_tone_preview = AudioStreamPlayer.new()
	var bus_name := "Ring"
	if AudioServer.get_bus_index(bus_name) < 0:
		bus_name = "Minigames"
	_tone_preview.bus = bus_name
	_tone_preview.volume_db = 0.0
	_tone_preview.stream = stream
	add_child(_tone_preview)
	_tone_preview.play()
	var idx := AudioServer.get_bus_index(bus_name)
	var vol := -80.0
	var muted := true
	if idx >= 0:
		vol = AudioServer.get_bus_volume_db(idx)
		muted = AudioServer.is_bus_mute(idx)
	print("Ring test ringtone=%s bus=%s vol=%.1f dB mute=%s loop_end=%d frames=%d" % [
		id, bus_name, vol, muted, stream.loop_end, int(stream.data.size() / 2)
	])


func _stop_tone_preview() -> void:
	if _tone_preview != null and is_instance_valid(_tone_preview):
		_tone_preview.stop()
		_tone_preview.queue_free()
	_tone_preview = null


func _on_test_voice() -> void:
	if _caller_preview != null and is_instance_valid(_caller_preview):
		if _caller_preview.has_method("stop"):
			_caller_preview.call("stop")
		_caller_preview.queue_free()
	_caller_preview = _Voice.new()
	add_child(_caller_preview)
	_caller_preview.speak("settings_test", "Hello, this is the service desk. How can I help?")
	var route := str(_caller_preview.get("last_route"))
	if _voice_status:
		if route == "tts" or route == "clip":
			_voice_status.text = "Caller voice: speaking a test line."
		else:
			_voice_status.text = str(_Speech.describe().get("line", "You can type instead."))


func _on_test_mic() -> void:
	if _mic_testing:
		_end_mic_test(true)
		return
	_mic_live = _Live.new()
	_mic_live.call("use_port", "user://stt_port_test.txt")
	var started := bool(_mic_live.call("begin"))
	if not started:
		if _mic_heard:
			_mic_heard.text = str(_Speech.describe().get("line", "You can type instead."))
		_mic_live = null
		return
	_mic_live.call("note_recording", true)
	_mic_testing = true
	if _test_mic_btn:
		_test_mic_btn.text = "Stop mic test"
	if _mic_heard:
		_mic_heard.text = "Listening…"


func _pump_mic_test(delta: float) -> void:
	if not _mic_testing or _mic_live == null:
		return
	_mic_live.pump(delta)
	if bool(_mic_live.get("unavailable")):
		if _mic_heard:
			_mic_heard.text = str(_Speech.describe().get("line", "You can type instead."))
		_end_mic_test(false)
		return
	var partial := str(_mic_live.take_partial())
	if partial != "" and _mic_heard:
		_mic_heard.text = partial


func _end_mic_test(read_final: bool) -> void:
	if _mic_live != null and read_final and bool(_mic_live.get("active")):
		var heard := str(_mic_live.finish())
		if heard != "" and _mic_heard:
			_mic_heard.text = heard
	if _mic_live != null and _mic_live.has_method("shutdown"):
		_mic_live.shutdown()
	_mic_live = null
	_mic_testing = false
	if _test_mic_btn:
		_test_mic_btn.text = "Test microphone"


func _on_ptt_space(pressed: bool) -> void:
	if not _ready_sliders:
		return
	UserSettings.set_ptt_space(pressed)


func _on_caller_id(value: float) -> void:
	if not _ready_sliders:
		return
	UserSettings.set_caller_id_percent(value)
	_caller_id_label.text = "Pre-identify %d%% of callers" % int(value)


func _refresh_ptt_button() -> void:
	if _ptt_btn == null:
		return
	_ptt_btn.text = "Push-to-talk: %s" % UserSettings.ptt_label()


func _start_meter() -> void:
	UserSettings.ensure_buses()
	if _mic == null:
		_mic = AudioStreamPlayer.new()
		_mic.bus = "Record"
		add_child(_mic)
	_mic.stream = AudioStreamMicrophone.new()
	_mic.play()


func _restart_meter() -> void:
	_stop_meter()
	_start_meter()


func _stop_meter() -> void:
	if _mic != null and _mic.playing:
		_mic.stop()


func _style_ghost(btn: Button) -> void:
	btn.theme_type_variation = "GhostButton"
	btn.add_theme_font_size_override("font_size", 12)


func _on_theme(id: String) -> void:
	UserSettings.set_theme_id(id)


func _on_layout_preset(name: String) -> void:
	var state: Dictionary = _DeskLayout.preset_state(name)
	UserSettings.set_layout(
		str(state.get("preset", name)),
		bool(state.get("compact", false)),
		_DeskLayout.join_csv(state.get("left", [])),
		_DeskLayout.join_csv(state.get("center", [])),
		_DeskLayout.join_csv(state.get("right", []))
	)


func _on_edit_layout() -> void:
	_close()
	var host := get_parent()
	if host and host.has_method("open_edit_layout"):
		host.open_edit_layout()


func _skin() -> void:
	if _panel_root == null:
		return
	_panel_root.theme = _DeskTheme.build(UserSettings.theme_id)
	_panel_root.remove_theme_stylebox_override("panel")
	_clear_label_colors(_panel_root)
	for id in _theme_buttons.keys():
		var btn: Button = _theme_buttons[id]
		btn.theme_type_variation = "PrimaryButton" if id == UserSettings.theme_id else "GhostButton"


func _clear_label_colors(node: Node) -> void:
	if node is Control:
		node.remove_theme_color_override("font_color")
	for child in node.get_children():
		_clear_label_colors(child)
