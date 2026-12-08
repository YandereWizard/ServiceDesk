extends Control
class_name DeskHud
## Northwave Floor 2 workstation.
## Ring → greet → name check → diagnose → resolve or escalate → close → grade.
## Hold opens a slow stress-relief sorter on the desk. Games live on the second monitor.

signal call_finished(grade: Dictionary)
signal restart_requested
signal break_finished

enum Phase { RING, GREET, NAME_CHECK, INTAKE, DIAGNOSE, RESOLVE, CLOSE, GRADE, BREAK, DONE }

# Preloads, not global class names: a cold Godot 4.1 import has no class cache yet,
# and a failed autoload/main parse makes `godot --import` sit forever.
const _CallVoice = preload("res://scripts/call_voice.gd")
const _PlayerAV = preload("res://scripts/player_av.gd")
const _GradeRules = preload("res://scripts/grade_rules.gd")
const _CallData = preload("res://scripts/call_data.gd")
const _ArtLibrary = preload("res://scripts/art_library.gd")
const _HoldMinigame = preload("res://scripts/hold_minigame.gd")
const _CallSession = preload("res://scripts/call_session.gd")
const _DeskAudio = preload("res://scripts/desk_audio.gd")

const BG := Color("121820")
const PANEL := Color("1e2834")
const PANEL_EDGE := Color("2a3848")
const ACCENT := Color("3dba9c")
const AMBER := Color("e0a030")
const DANGER := Color("d94c4c")
const TEXT := Color("e6edf2")
const MUTED := Color("8a9ba8")
const TICKET_BG := Color("161e28")
const RING_GLOW := Color("e0a030")

var _call: Dictionary = {}
var _phase: Phase = Phase.RING
var _name_attempts: int = 0
var _diagnose_correct: bool = false
var _resolve_ok: bool = false
var _name_ok: bool = false
var _elapsed: float = 0.0
var _timing: bool = false
var _expected_step: int = 0
var _completed_steps: Array[String] = []
var _declines: int = 0
var _ring_pulse: float = 0.0
var _shake_time: float = 0.0
var _cached_grade: Dictionary = {}
var _greet_score: float = 0.0
var _greet_note: String = ""
var _greet_rude: bool = false
var _tone_score: float = 70.0
var _escalated: bool = false
var _order_errors: int = 0
var _busy: bool = false
var _failed: bool = false
var _on_hold: bool = false
var _hold_warned: bool = false
var _patience: float = 100.0
var _patience_max: float = 100.0
var _patience_profile: Dictionary = {}
var _idle_sec: float = 0.0
var _impatience_fired: Array = []
var _hung_up: bool = false
var _call_index: int = 1
var _call_total: int = 1
var _is_last_call: bool = false
var _identity_open: bool = false
var _preidentified: bool = false
var _clues: Array = []
var _asked_ids: Array = []
var _info_relevant: int = 0
var _info_irrelevant: int = 0
var _info_need: int = 3
var _info_skipped: bool = false
var _causes_unlocked: bool = false
var _break_left: float = 0.0
var _break_sent: bool = false
## Smoke and tests can force the caller-id roll. Negative means roll for real.
var caller_id_roll: float = -1.0

## Smoke tests set this so phase beats don't wait on real timers.
var fast_timers: bool = false
var _monitor_btn: Button
var _strip_tick: float = 0.0

var _voice
var _av
var _beds
var _minigame

var _stress_bar: ProgressBar
var _stress_label: Label
var _score_label: Label
var _clock_label: Label
var _floor_label: Label
var _queue_label: Label
var _economy_label: Label
var _phase_label: Label
var _agent_label: Label

var _incoming_panel: PanelContainer
var _incoming_title: Label
var _incoming_sub: Label
var _ring_dot: ColorRect
var _accept_btn: Button
var _decline_btn: Button

var _ticket_id: Label
var _ticket_subject: Label
var _ticket_caller: Label
var _ticket_dept: Label
var _ticket_voice_badge: Label
var _mood_label: Label
var _portrait: TextureRect
var _portrait_fallback: ColorRect
var _portrait_initials: Label
var _incoming_portrait: TextureRect
var _issue_icon: TextureRect
var _sop_view: RichTextLabel

var _dialogue: RichTextLabel
var _voice_status: Label
var _greet_row: HBoxContainer
var _greet_edit: LineEdit
var _name_row: HBoxContainer
var _name_edit: LineEdit
var _ptt_btn: Button
var _choices: VBoxContainer
var _checklist: VBoxContainer
var _escalate_btn: Button
var _grade_panel: PanelContainer
var _next_btn: Button
var _hold_btn: Button
var _hold_panel: PanelContainer
var _day_chip: Label
var _patience_bar: ProgressBar
var _patience_label: Label
var _ask_row: HBoxContainer
var _ask_edit: LineEdit
var _break_panel: PanelContainer
var _break_label: Label
var _ready_btn: Button
var _hold_banner: Label
var _hold_host: Control
var _hold_remote_note: Label

var _cam_preview: TextureRect
var _cam_status: Label
var _mic_status: Label
var _cam_toggle: CheckButton
var _mic_toggle: CheckButton
var _softphone_label: Label

var _settings: CanvasLayer
var _settings_btn: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_voice = _CallVoice.new()
	_av = _PlayerAV.new()
	_beds = _DeskAudio.new()
	add_child(_voice)
	add_child(_av)
	add_child(_beds)
	_build_ui()
	_settings = preload("res://scripts/settings_panel.gd").new()
	_settings.visible = false
	add_child(_settings)
	_av.set_preview_target(_cam_preview)
	_av.camera_status_changed.connect(_on_camera_status)
	_av.mic_status_changed.connect(_on_mic_status)
	_av.mic_transcript_ready.connect(_on_mic_transcript)
	_av.recording_changed.connect(_on_recording_changed)
	_voice.line_started.connect(_on_voice_started)
	_voice.line_finished.connect(_on_voice_finished)
	GameState.stress_changed.connect(_on_stress_changed)
	GameState.score_changed.connect(_on_score_changed)
	GameState.grades_changed.connect(_refresh_economy)
	GameState.clock_changed.connect(_on_clock)
	GameState.shift_failed.connect(_on_shift_failed)
	UserSettings.settings_changed.connect(_on_settings_changed)
	SecondDisplay.hold_surface_lost.connect(_on_hold_surface_lost)
	_on_stress_changed(GameState.stress)
	_on_score_changed(GameState.score)
	_on_clock(GameState.clock_text())
	_refresh_economy()
	if _agent_label:
		_agent_label.text = "%s · Floor 2 · Service Desk" % GameState.day_label
	if _day_chip:
		_day_chip.text = GameState.day_label.to_upper()


func _exit_tree() -> void:
	_failed = true
	_on_hold = false
	if _minigame and is_instance_valid(_minigame):
		_minigame.end_round()
		if _minigame.get_parent():
			_minigame.get_parent().remove_child(_minigame)
		_minigame.queue_free()
		_minigame = null
	SecondDisplay.detach_hold()
	if _av:
		_av.shutdown()
	if _voice:
		_voice.stop()
	if _beds:
		_beds.stop_all()
	SecondDisplay.clear_call_context()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if _settings and _settings.visible:
			return
		_open_settings()
		get_viewport().set_input_as_handled()


func _input(event: InputEvent) -> void:
	if _settings and _settings.visible:
		return
	if not (event is InputEventKey):
		return
	var key := event as InputEventKey
	if key.echo or not UserSettings.is_ptt_event(key):
		return
	var focus := get_viewport().gui_get_focus_owner()
	var is_space := key.keycode == KEY_SPACE or key.physical_keycode == KEY_SPACE
	if focus is LineEdit and is_space:
		return
	get_viewport().set_input_as_handled()
	if key.pressed:
		_note_player_action()
		_av.start_push_to_talk()
	else:
		_av.stop_push_to_talk()


func _process(delta: float) -> void:
	if _shake_time > 0.0:
		_shake_time -= delta
		position = Vector2(randf_range(-3, 3), randf_range(-2, 2))
		if _shake_time <= 0.0:
			position = Vector2.ZERO
	if _failed or not GameState.shift_active:
		return
	_strip_tick += delta
	if _strip_tick >= 0.25:
		_strip_tick = 0.0
		_push_strip()
	if _timing:
		# fast_timers is the smoke hook: keep the call clock near zero so a
		# scripted perfect run is graded on answers, not on frame stalls.
		var tick := 0.02 if fast_timers else delta
		_elapsed += tick
		if _clock_label:
			_clock_label.text = _format_clock(_elapsed)
		if not fast_timers:
			var passive := float(_call.get("stress_passive", 0.0))
			if passive > 0.0:
				GameState.add_stress(passive * delta)
			if not GameState.shift_active:
				return
			var target := float(_call.get("target_seconds", 90))
			if _elapsed > target:
				GameState.add_stress(float(_call.get("overtime_stress", 0.35)) * delta)
			if not GameState.shift_active:
				return
	if _phase == Phase.RING and _ring_dot:
		_ring_pulse += delta * 4.0
		var a := 0.35 + 0.65 * (0.5 + 0.5 * sin(_ring_pulse))
		_ring_dot.color = Color(RING_GLOW.r, RING_GLOW.g, RING_GLOW.b, a)
	if _phase == Phase.BREAK:
		_tick_break(delta)
		return
	if _patience_live():
		_tick_patience(delta)
	if _on_hold:
		_refresh_hold_ui()


func set_queue_info(index: int, total: int, is_last: bool) -> void:
	_call_index = index
	_call_total = total
	_is_last_call = is_last
	if _queue_label:
		_queue_label.text = "%s · Call %d/%d" % [GameState.day_label, index, total]
	if _day_chip:
		_day_chip.text = GameState.day_label.to_upper()


func start_call(path: String) -> void:
	var parsed: Dictionary = _CallData.read_json(path)
	if parsed.is_empty():
		push_error("Could not load call data: %s" % path)
		return
	_call = parsed
	_voice.set_call(str(_call.get("voice_dir", _call.get("id", ""))))
	_av.set_expected_name(str(_call.get("caller_name", "")))
	_silent_end_hold()
	_reset_call_state()
	_populate_ticket()
	_enter_ring()


func _reset_call_state() -> void:
	_phase = Phase.RING
	_name_attempts = 0
	_diagnose_correct = false
	_resolve_ok = false
	_name_ok = false
	_elapsed = 0.0
	_timing = false
	_expected_step = 0
	_completed_steps.clear()
	_declines = 0
	_greet_score = 0.0
	_greet_note = ""
	_greet_rude = false
	_tone_score = 70.0
	_escalated = false
	_order_errors = 0
	_busy = false
	_failed = false
	_on_hold = false
	_hold_warned = false
	_hung_up = false
	_idle_sec = 0.0
	_impatience_fired.clear()
	_identity_open = false
	_preidentified = false
	_clues.clear()
	_asked_ids.clear()
	_info_relevant = 0
	_info_irrelevant = 0
	_info_need = 3
	_info_skipped = false
	_causes_unlocked = false
	_break_left = 0.0
	_break_sent = false
	_cached_grade = {}
	if _grade_panel:
		_grade_panel.visible = false
	if _name_edit:
		_name_edit.text = ""
		_name_edit.editable = true
	if _greet_edit:
		_greet_edit.text = ""
		_greet_edit.editable = true
	if _ask_edit:
		_ask_edit.text = ""
	if _clock_label:
		_clock_label.text = "0:00"
	if _voice_status:
		_voice_status.text = ""
	_set_incoming_ringing(true)
	_show_phase_widgets()


func _populate_ticket() -> void:
	_roll_caller_id()
	_init_patience()
	_refresh_identity()
	var voice_kind := str(_call.get("voice", "LIVE"))
	_ticket_voice_badge.text = "VO: %s" % voice_kind
	_ticket_voice_badge.add_theme_color_override("font_color", ACCENT if voice_kind == "AI" else MUTED)
	if _softphone_label:
		_softphone_label.text = "Softphone · inbound"


func _apply_portrait() -> void:
	if _portrait == null:
		return
	if not _identity_open:
		_portrait.texture = null
		_portrait.visible = false
		if _incoming_portrait:
			_incoming_portrait.texture = null
			_incoming_portrait.visible = false
		if _portrait_fallback:
			_portrait_fallback.visible = true
			_portrait_fallback.color = Color("2a3340")
		if _portrait_initials:
			_portrait_initials.visible = true
			_portrait_initials.text = "?"
		return
	var caller_id := str(_call.get("caller_id", ""))
	var tex: Texture2D = null
	if caller_id != "":
		tex = _ArtLibrary.load_texture("portraits/%s.png" % caller_id)
	if tex != null:
		_portrait.texture = tex
		_portrait.visible = true
		if _incoming_portrait:
			_incoming_portrait.texture = tex
			_incoming_portrait.visible = true
		if _portrait_fallback:
			_portrait_fallback.visible = false
		if _portrait_initials:
			_portrait_initials.visible = false
	else:
		_portrait.texture = null
		_portrait.visible = false
		if _incoming_portrait:
			_incoming_portrait.texture = null
			_incoming_portrait.visible = false
		if _portrait_fallback:
			_portrait_fallback.visible = true
			_portrait_fallback.color = _ArtLibrary.personality_color(str(_call.get("personality", "calm")))
		if _portrait_initials:
			_portrait_initials.visible = true
			var initials := ""
			for part in str(_call.get("caller_name", "?")).split(" "):
				if str(part) != "":
					initials += str(part).substr(0, 1)
			_portrait_initials.text = initials


func _sync_second_display() -> void:
	if _call.is_empty():
		SecondDisplay.clear_call_context()
		return
	var phase_name := _phase_label.text if _phase_label else "IDLE"
	if _on_hold:
		phase_name = "ON HOLD"
	var sop := ""
	if _sop_view:
		sop = _sop_view.text
	SecondDisplay.update_call_context(
		_public_ticket_id(),
		_public_caller(),
		_public_subject(),
		phase_name,
		_public_department(),
		sop
	)
	_push_strip()


func _enter_ring() -> void:
	_phase = Phase.RING
	_busy = false
	if _phase_label:
		_phase_label.text = "INCOMING"
		_phase_label.add_theme_color_override("font_color", AMBER)
	_set_incoming_ringing(true)
	_show_phase_widgets()
	var ring: Dictionary = _call.get("ring", {})
	var who := "No caller ID. Pick up and ask who it is."
	if _preidentified:
		who = "Caller ID %s suggests %s. You still type the name to confirm." % [
			str(_call.get("phone", "")),
			str(_call.get("caller_name", "someone")),
		]
	_set_dialogue("[color=#e0a030]%s[/color]\n\n%s" % [
		str(ring.get("caption", "*ring*")),
		who,
	])
	if _beds:
		_beds.play_ring()
	_sync_second_display()


func _set_incoming_ringing(ringing: bool) -> void:
	if _incoming_title == null:
		return
	_incoming_title.text = "INCOMING CALL" if ringing else "ON CALL"
	_incoming_sub.text = _public_caller()
	_accept_btn.visible = ringing
	_decline_btn.visible = ringing
	_ring_dot.visible = ringing
	if ringing:
		_accept_btn.text = "Accept"
		_decline_btn.text = "Decline"
		_accept_btn.grab_focus()
	elif _identity_open:
		_incoming_sub.text = "%s · live" % str(_call.get("caller_name", "Caller"))
	else:
		_incoming_sub.text = "Live · unconfirmed"


func _on_accept_pressed() -> void:
	if _phase != Phase.RING or _busy or _failed:
		return
	if _beds:
		_beds.stop_ring()
	_set_incoming_ringing(false)
	_timing = true
	_init_patience()
	_refresh_patience_ui()
	var ring: Dictionary = _call.get("ring", {})
	_speak_line(str(ring.get("line_id", "ring_intro")), str(ring.get("intro", "")))
	_enter_greet()


func _on_decline_pressed() -> void:
	if _phase != Phase.RING or _busy or _failed:
		return
	if _beds:
		_beds.stop_ring()
	_declines += 1
	_busy = true
	GameState.add_stress(8.0)
	_pulse_stress()
	_set_dialogue("[color=#d94c4c]Call declined. The queue will retry.\n(Decline #%d — stress rising.)[/color]" % _declines)
	_set_incoming_ringing(false)
	await _pause(1.0)
	if not _alive():
		return
	if _declines >= 2:
		GameState.add_stress(10.0)
		_pulse_stress()
		_set_dialogue("[color=#e0a030]Queue override — the call is forced onto your headset.[/color]")
		await _pause(0.7)
		if not _alive():
			return
		_busy = false
		_on_accept_pressed()
	else:
		_busy = false
		_enter_ring()


func _apply_issue_icon() -> void:
	if _issue_icon == null:
		return
	var rel := str(_ArtLibrary.issue_icon_rel(str(_call.get("call_type", ""))))
	var tex: Texture2D = _ArtLibrary.load_texture(rel) if rel != "" else null
	_issue_icon.texture = tex
	_issue_icon.visible = tex != null
	if _issue_icon.get_parent():
		_issue_icon.get_parent().visible = tex != null


func _enter_greet() -> void:
	if not _alive():
		return
	var greet: Dictionary = _call.get("greet", {})
	if greet.is_empty():
		_greet_score = 80.0
		_greet_note = "No greeting beat on this ticket."
		_enter_name_check()
		return
	_phase = Phase.GREET
	_busy = false
	_phase_label.text = "GREET"
	_phase_label.add_theme_color_override("font_color", ACCENT)
	var ring: Dictionary = _call.get("ring", {})
	_set_dialogue("[b]%s[/b] %s\n\n[color=#8a9ba8]%s[/color]" % [
		_caller_short(),
		str(ring.get("intro", "")),
		str(greet.get("hint", "Type a greeting.")),
	])
	_show_phase_widgets()
	_sync_second_display()
	if _greet_edit:
		_greet_edit.grab_focus()


func _on_greet_submit() -> void:
	if _phase != Phase.GREET or _busy or _on_hold:
		return
	_busy = true
	_note_player_action()
	var pack: Dictionary = _GradeRules.score_greeting(_greet_edit.text if _greet_edit else "")
	_greet_score = float(pack.get("score", 0.0))
	_greet_note = str(pack.get("note", ""))
	_greet_rude = bool(pack.get("rude", false))
	if _greet_rude:
		GameState.add_stress(10.0)
		_pulse_stress()
	elif _greet_score < 50.0:
		GameState.add_stress(4.0)
		_pulse_stress()
	elif _greet_score >= 95.0:
		GameState.relieve_stress(2.0)
	if not _alive():
		return
	var greet: Dictionary = _call.get("greet", {})
	var bad: bool = _greet_score < 50.0
	var reply_key := "ack_bad" if bad else "ack_good"
	var line_key := "ack_bad_line_id" if bad else "ack_good_line_id"
	var reply := str(greet.get(reply_key, "…"))
	var line_id := str(greet.get(line_key, ""))
	_speak_line(line_id, reply)
	var said := _greet_edit.text.strip_edges() if _greet_edit else ""
	var tint := DANGER if bad else ACCENT
	_set_dialogue("[color=#8a9ba8]You: %s[/color]\n[color=#%s][b]%s[/b] %s[/color]" % [
		said,
		tint.to_html(false),
		_caller_short(),
		reply,
	])
	_show_phase_widgets()
	await _pause(0.75)
	if not _alive():
		return
	_enter_name_check()


func _enter_name_check() -> void:
	if not _alive():
		return
	_phase = Phase.NAME_CHECK
	_busy = false
	_phase_label.text = "NAME CHECK"
	_phase_label.add_theme_color_override("font_color", ACCENT)
	var nc: Dictionary = _call.get("name_check", {})
	_set_dialogue(str(nc.get("hint", "Type the caller name.")))
	_show_phase_widgets()
	_sync_second_display()
	if _name_edit:
		_name_edit.grab_focus()


func _on_name_submit() -> void:
	if _phase != Phase.NAME_CHECK or _busy or _on_hold:
		return
	var nc: Dictionary = _call.get("name_check", {})
	var expected := str(_call.get("caller_name", ""))
	var typed := _name_edit.text if _name_edit else ""
	if _GradeRules.names_match(typed, expected):
		_name_ok = true
		_identity_open = true
		_busy = true
		_note_player_action()
		GameState.relieve_stress(5.0)
		_refresh_identity()
		var reply := str(nc.get("correct_reply", "Got it."))
		_speak_line(str(nc.get("correct_line_id", "name_correct")), reply)
		_set_dialogue("[color=#3dba9c][b]%s[/b] %s[/color]" % [_caller_short(), reply])
		_show_phase_widgets()
		await _pause(0.75)
		if not _alive():
			return
		_enter_intake()
	else:
		_name_attempts += 1
		GameState.add_stress(float(nc.get("stress_wrong", 12.0)))
		_pulse_stress()
		if not _alive():
			return
		var wrong := str(nc.get("wrong_reply", "Wrong name."))
		_speak_line(str(nc.get("wrong_line_id", "name_wrong")), wrong)
		_set_dialogue("[color=#d94c4c][b]%s[/b] %s[/color]" % [_caller_short(), wrong])
		if _name_edit:
			_name_edit.text = ""
			_name_edit.grab_focus()
		var max_attempts := int(nc.get("max_attempts", 2))
		if _name_attempts >= max_attempts:
			_busy = true
			_info_skipped = true
			_causes_unlocked = false
			_set_dialogue(
				"[color=#d94c4c]Name mismatch ×%d. The directory stays locked, and so does the cause list.[/color]"
				% _name_attempts
			)
			_show_phase_widgets()
			await _pause(0.9)
			if not _alive():
				return
			_enter_diagnose()


func _enter_diagnose() -> void:
	if not _alive():
		return
	_phase = Phase.DIAGNOSE
	_busy = false
	_phase_label.text = "DIAGNOSE"
	_phase_label.add_theme_color_override("font_color", ACCENT)
	var diag: Dictionary = _call.get("diagnose", {})
	_set_dialogue(str(diag.get("prompt", "What's going on?")))
	_clear_container(_choices)
	for choice in diag.get("choices", []):
		if typeof(choice) != TYPE_DICTIONARY:
			continue
		var c: Dictionary = choice
		var btn := Button.new()
		var label := str(c.get("text", "…"))
		if not _causes_unlocked:
			label = str(c.get("vague", "Possible cause — still vague"))
		btn.text = label
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.size_flags_horizontal = SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 48)
		_style_choice_button(btn)
		var captured: Dictionary = c
		btn.pressed.connect(func() -> void: _on_diagnose_choice(captured))
		_choices.add_child(btn)
	_show_phase_widgets()
	_sync_second_display()


func _on_diagnose_choice(choice: Dictionary) -> void:
	if _phase != Phase.DIAGNOSE or _busy or _on_hold:
		return
	_busy = true
	_note_player_action()
	_diagnose_correct = bool(choice.get("correct", false))
	var stress_hit := float(choice.get("stress", 0.0))
	if stress_hit > 0.0:
		GameState.add_stress(stress_hit)
		_pulse_stress()
	if not _alive():
		return
	var reply := str(choice.get("reply", "…"))
	var line_id := str(choice.get("line_id", "diagnose_%s" % str(choice.get("id", "x"))))
	_speak_line(line_id, reply)
	var tint := ACCENT if _diagnose_correct else DANGER
	_set_dialogue("[color=#%s][b]%s[/b] %s[/color]" % [tint.to_html(false), _caller_short(), reply])
	_show_phase_widgets()
	await _pause(0.8)
	if not _alive():
		return
	_enter_resolve()


func _enter_resolve() -> void:
	if not _alive():
		return
	_phase = Phase.RESOLVE
	_busy = false
	_phase_label.text = "RESOLVE"
	_phase_label.add_theme_color_override("font_color", ACCENT)
	var res: Dictionary = _call.get("resolve", {})
	_set_dialogue(str(res.get("prompt", "Follow the KB.")))
	_clear_container(_checklist)
	_expected_step = 0
	_completed_steps.clear()
	var steps: Array = res.get("steps", [])
	for i in steps.size():
		var step: Variant = steps[i]
		if typeof(step) != TYPE_DICTIONARY:
			continue
		var s: Dictionary = step
		var step_label := str(s.get("text", "Step"))
		var btn := Button.new()
		btn.text = "☐  %s" % step_label
		btn.set_meta("step_label", step_label)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.size_flags_horizontal = SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 40)
		_style_choice_button(btn)
		var idx := i
		var sid := str(s.get("id", str(i)))
		btn.pressed.connect(func() -> void: _on_resolve_step(idx, sid, btn))
		_checklist.add_child(btn)
	var esc: Dictionary = _call.get("escalate", {})
	if _escalate_btn:
		_escalate_btn.text = str(esc.get("label", "Escalate to Tier 2"))
	_show_phase_widgets()
	_sync_second_display()


func _on_resolve_step(index: int, step_id: String, btn: Button) -> void:
	if _phase != Phase.RESOLVE or _busy or _on_hold:
		return
	if step_id in _completed_steps:
		return
	_note_player_action()
	var res: Dictionary = _call.get("resolve", {})
	if index != _expected_step:
		_order_errors += 1
		GameState.add_stress(float(res.get("wrong_order_stress", 8.0)))
		_pulse_stress()
		_set_dialogue("[color=#d94c4c]Out of order. The KB wants the next step, not that one.[/color]")
		return
	_completed_steps.append(step_id)
	_expected_step += 1
	btn.text = "☑  %s" % str(btn.get_meta("step_label", "Done"))
	btn.disabled = true
	var steps: Array = res.get("steps", [])
	if _completed_steps.size() >= steps.size():
		_busy = true
		_finish_local()


func _finish_local() -> void:
	_busy = true
	var esc: Dictionary = _call.get("escalate", {})
	var escalate_correct := bool(esc.get("correct", false))
	var res: Dictionary = _call.get("resolve", {})
	_escalated = false
	var reply := ""
	var line_id := ""
	if escalate_correct:
		_resolve_ok = false
		GameState.add_stress(float(res.get("trap_stress", 10.0)))
		_pulse_stress()
		reply = str(res.get("failure_reply", res.get("success_reply", "Still broken.")))
		line_id = str(res.get("failure_line_id", res.get("success_line_id", "resolve_wrong")))
	else:
		_resolve_ok = true
		GameState.relieve_stress(8.0)
		reply = str(res.get("success_reply", "Done."))
		line_id = str(res.get("success_line_id", "resolve_success"))
	if not _alive():
		return
	_speak_line(line_id, reply)
	var tint := ACCENT if _resolve_ok else DANGER
	_set_dialogue("[color=#%s][b]%s[/b] %s[/color]" % [tint.to_html(false), _caller_short(), reply])
	_show_phase_widgets()
	await _pause(0.8)
	if not _alive():
		return
	_enter_close()


func _on_escalate_pressed() -> void:
	if _phase != Phase.RESOLVE or _busy or _on_hold:
		return
	_busy = true
	_note_player_action()
	var esc: Dictionary = _call.get("escalate", {})
	_escalated = true
	_resolve_ok = bool(esc.get("correct", false))
	if _resolve_ok:
		GameState.relieve_stress(4.0)
	else:
		GameState.add_stress(float(esc.get("stress", 6.0)))
		_pulse_stress()
	if not _alive():
		return
	var reply := str(esc.get("reply", "Okay."))
	_speak_line(str(esc.get("line_id", "escalate")), reply)
	var tint := ACCENT if _resolve_ok else DANGER
	_set_dialogue("[color=#%s][b]%s[/b] %s[/color]" % [tint.to_html(false), _caller_short(), reply])
	_show_phase_widgets()
	await _pause(0.8)
	if not _alive():
		return
	_enter_close()


func _enter_close() -> void:
	if not _alive():
		return
	var close: Dictionary = _call.get("close", {})
	var options: Array = close.get("choices", [])
	if options.is_empty():
		_tone_score = 80.0
		_enter_grade()
		return
	_phase = Phase.CLOSE
	_busy = false
	_phase_label.text = "CLOSE"
	_phase_label.add_theme_color_override("font_color", ACCENT)
	_set_dialogue(str(close.get("prompt", "Close the call.")))
	_clear_container(_choices)
	for choice in options:
		if typeof(choice) != TYPE_DICTIONARY:
			continue
		var c: Dictionary = choice
		var btn := Button.new()
		btn.text = str(c.get("text", "…"))
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.size_flags_horizontal = SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 44)
		_style_choice_button(btn)
		var captured: Dictionary = c
		btn.pressed.connect(func() -> void: _on_close_choice(captured))
		_choices.add_child(btn)
	_show_phase_widgets()
	_sync_second_display()


func _on_close_choice(choice: Dictionary) -> void:
	if _phase != Phase.CLOSE or _busy or _on_hold:
		return
	_busy = true
	_note_player_action()
	_tone_score = float(choice.get("tone", 70.0))
	if _tone_score < 50.0:
		GameState.add_stress(4.0)
		_pulse_stress()
	elif _tone_score >= 90.0 and not _greet_rude:
		GameState.relieve_stress(2.0)
	if not _alive():
		return
	var reply := str(choice.get("reply", "…"))
	_speak_line(str(choice.get("line_id", "")), reply)
	_set_dialogue("[color=#8a9ba8]You: %s[/color]\n[b]%s[/b] %s" % [
		str(choice.get("text", "")),
		_caller_short(),
		reply,
	])
	_show_phase_widgets()
	await _pause(0.7)
	if not _alive():
		return
	_enter_grade()


func _enter_grade() -> void:
	if not _alive():
		return
	_phase = Phase.GRADE
	_busy = false
	_timing = false
	_voice.stop()
	if _beds:
		_beds.stop_all()
	_phase_label.text = "GRADE"
	_phase_label.add_theme_color_override("font_color", AMBER)
	_incoming_title.text = "CALL CLOSED"
	_incoming_sub.text = "Ticket review"
	var grade: Dictionary = _compute_grade()
	GameState.record_grade(grade)
	_show_grade_card(grade)
	_set_dialogue(str(grade.get("roast", "")))
	if _is_last_call:
		_next_btn.text = "  End of day  "
	else:
		_next_btn.text = "  Next call  "
	_show_phase_widgets()
	_sync_second_display()
	_refresh_economy()


func _on_next_pressed() -> void:
	if _failed or _phase != Phase.GRADE:
		return
	call_finished.emit(_cached_grade)


func _compute_grade() -> Dictionary:
	var ratio := 1.0
	if _patience_max > 0.0:
		ratio = clampf(_patience / _patience_max, 0.0, 1.0)
	return _GradeRules.compose(_call, {
		"greet_score": _greet_score,
		"greet_note": _greet_note,
		"greet_rude": _greet_rude,
		"name_ok": _name_ok,
		"name_attempts": _name_attempts,
		"diagnose_correct": _diagnose_correct,
		"resolve_ok": _resolve_ok,
		"escalated": _escalated,
		"order_errors": _order_errors,
		"tone_score": _tone_score,
		"elapsed": _elapsed,
		"info_tracked": true,
		"info_relevant": _info_relevant,
		"info_irrelevant": _info_irrelevant,
		"info_need": _info_need,
		"info_skipped": _info_skipped,
		"patience_ratio": ratio,
		"hung_up": _hung_up,
	})


func _show_grade_card(grade: Dictionary) -> void:
	_cached_grade = grade
	var body: VBoxContainer = _grade_panel.get_node("Margin/VBox")
	_clear_container(body)
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	var badge_rel := str(_ArtLibrary.grade_badge_rel(str(grade.get("letter", ""))))
	var badge_tex: Texture2D = _ArtLibrary.load_texture(badge_rel)
	if badge_tex != null:
		var badge := TextureRect.new()
		badge.texture = badge_tex
		badge.custom_minimum_size = Vector2(72, 72)
		badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		head.add_child(badge)
	var head_text := VBoxContainer.new()
	head_text.size_flags_horizontal = SIZE_EXPAND_FILL
	head_text.alignment = BoxContainer.ALIGNMENT_CENTER
	var title := Label.new()
	title.text = "%s — %s" % [str(grade.get("ticket_id", "")), str(grade.get("title", ""))]
	title.add_theme_font_size_override("font_size", 16)
	title.add_theme_color_override("font_color", TEXT)
	head_text.add_child(title)
	var letter := Label.new()
	var letter_name := str(grade.get("letter", "?"))
	if badge_tex != null:
		letter.text = "QA %d   ·   %s" % [int(grade.get("points", 0)), GameState.money(int(grade.get("bonus", 0)))]
	else:
		letter.text = "%s   ·   QA %d   ·   %s" % [
			letter_name,
			int(grade.get("points", 0)),
			GameState.money(int(grade.get("bonus", 0))),
		]
	letter.add_theme_font_size_override("font_size", 22)
	letter.add_theme_color_override("font_color", AMBER)
	head_text.add_child(letter)
	head.add_child(head_text)
	body.add_child(head)
	var reasons: Array = grade.get("reasons", [])
	for reason in reasons:
		var line := Label.new()
		line.text = str(reason)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.add_theme_font_size_override("font_size", 13)
		line.add_theme_color_override("font_color", TEXT)
		body.add_child(line)
	var roast := Label.new()
	roast.text = str(grade.get("roast", ""))
	roast.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	roast.add_theme_font_size_override("font_size", 13)
	roast.add_theme_color_override("font_color", MUTED)
	body.add_child(roast)


func _begin_hold() -> void:
	if _on_hold or _busy or _failed or not _phase_can_hold():
		return
	_on_hold = true
	_note_player_action()
	if not _hold_warned:
		_hold_warned = true
		var hold: Dictionary = _call.get("hold", {})
		var warn := str(hold.get("text", "Hello?"))
		_speak_line(str(hold.get("line_id", "")), warn)
	_ensure_minigame()
	_minigame.begin()
	if _beds:
		_beds.play_hold()
	_phase_label.text = "ON HOLD"
	_phase_label.add_theme_color_override("font_color", AMBER)
	_set_dialogue("[color=#e0a030]On hold. Sort the side queue — it eases stress slowly, and the call clock keeps running.[/color]")
	_show_phase_widgets()
	_place_minigame()
	_refresh_hold_ui()
	_sync_second_display()


func _end_hold(forced: bool) -> void:
	if not _on_hold:
		return
	_on_hold = false
	if _beds:
		_beds.stop_hold()
	if _minigame:
		_minigame.end_round()
	SecondDisplay.detach_hold()
	_park_minigame()
	if not _alive():
		return
	_phase_label_for_phase()
	_show_phase_widgets()
	if forced:
		var hold: Dictionary = _call.get("hold", {})
		GameState.add_stress(float(hold.get("snap_stress", 12.0)))
		_pulse_stress()
		_set_dialogue("[color=#d94c4c]They came off hold angry. Patience is gone, and so is a chunk of the stress bar.[/color]")
	else:
		_set_dialogue("[color=#8a9ba8]Back from hold. They're still on the line.[/color]")
	_sync_second_display()


func _silent_end_hold() -> void:
	_on_hold = false
	if _minigame and is_instance_valid(_minigame):
		_minigame.end_round()
	SecondDisplay.detach_hold()
	_park_minigame()
	if _beds:
		_beds.stop_hold()
	if _hold_panel:
		_hold_panel.visible = false


func _ensure_minigame() -> void:
	if _minigame != null and is_instance_valid(_minigame):
		return
	_minigame = _HoldMinigame.new()
	_minigame.sorted_ok.connect(_on_hold_ok)
	_minigame.sorted_bad.connect(_on_hold_bad)
	_park_minigame()


func _park_minigame() -> void:
	if _minigame == null or _hold_host == null or not is_instance_valid(_minigame):
		return
	if _minigame.get_parent() == _hold_host:
		return
	if _minigame.get_parent():
		_minigame.get_parent().remove_child(_minigame)
	_hold_host.add_child(_minigame)
	_minigame.fit_host()


func _place_minigame() -> void:
	if _minigame == null or not _on_hold:
		return
	var remote: bool = SecondDisplay.attach_hold(_minigame)
	if not remote:
		_park_minigame()
	_minigame.fit_host()
	if _hold_remote_note:
		_hold_remote_note.visible = remote
	if _hold_host:
		_hold_host.visible = not remote


func _on_hold_ok() -> void:
	if not _on_hold or not GameState.shift_active:
		return
	GameState.relieve_stress(1.2)


func _on_hold_bad() -> void:
	if not _on_hold or not GameState.shift_active:
		return
	GameState.add_stress(2.0)
	_pulse_stress()


func _on_hold_surface_lost() -> void:
	if _on_hold and is_inside_tree():
		_place_minigame()


func _on_settings_changed() -> void:
	_refresh_monitor_button()
	if _on_hold:
		call_deferred("_place_minigame")


func _push_strip() -> void:
	if not SecondDisplay.has_method("push_strip"):
		return
	var caller := "No caller"
	var phase := "IDLE"
	var patience := 1.0
	var ringing := false
	if not _call.is_empty():
		caller = _public_caller()
		phase = _phase_label.text if _phase_label else "IDLE"
		if _on_hold:
			phase = "ON HOLD"
		if _patience_max > 0.0:
			patience = clampf(_patience / _patience_max, 0.0, 1.0)
		ringing = _phase == Phase.RING
	SecondDisplay.push_strip(caller, phase, patience, ringing, GameState.stress)


func _refresh_monitor_button() -> void:
	if _monitor_btn == null:
		return
	if UserSettings.monitor_mode == "dual":
		_monitor_btn.text = "Two screens"
	else:
		_monitor_btn.text = "One window"


func _toggle_monitor_mode() -> void:
	if SecondDisplay.has_method("toggle_mode"):
		SecondDisplay.toggle_mode()


func _refresh_hold_ui() -> void:
	var secs := 0
	if _patience > 0.0:
		secs = int(_patience)
		if float(secs) < _patience:
			secs += 1
	if _hold_banner:
		_hold_banner.text = "ON HOLD · patience %ds" % secs
	if _minigame:
		var ratio := 0.0
		if _patience_max > 0.0:
			ratio = clampf(_patience / _patience_max, 0.0, 1.0)
		_minigame.set_patience(ratio, secs)


func _phase_can_hold() -> bool:
	return (
		_phase == Phase.GREET
		or _phase == Phase.NAME_CHECK
		or _phase == Phase.INTAKE
		or _phase == Phase.DIAGNOSE
		or _phase == Phase.RESOLVE
	)


func _note_player_action() -> void:
	_idle_sec = 0.0


func _roll_caller_id() -> void:
	var shift: Dictionary = {}
	var shift_path := GameState.shift_file()
	if FileAccess.file_exists(shift_path):
		shift = _CallData.read_json(shift_path)
	var percent := UserSettings.effective_caller_id_percent(shift)
	var roll := caller_id_roll
	if roll < 0.0:
		roll = randf()
	_preidentified = _CallSession.preidentified(percent, roll)


func _init_patience() -> void:
	_patience_profile = _CallSession.patience_of(_call)
	_patience_max = float(_patience_profile.get("max", 100.0))
	_patience = _patience_max
	_idle_sec = 0.0
	_impatience_fired.clear()
	_refresh_patience_ui()


func _patience_live() -> bool:
	if fast_timers or _hung_up or not _timing:
		return false
	return (
		_phase == Phase.GREET
		or _phase == Phase.NAME_CHECK
		or _phase == Phase.INTAKE
		or _phase == Phase.DIAGNOSE
		or _phase == Phase.RESOLVE
		or _phase == Phase.CLOSE
	)


func _tick_patience(delta: float) -> void:
	if not _busy and not _on_hold:
		_idle_sec += delta
	var rate: float = _CallSession.drain_per_sec(_patience_profile, _on_hold, _idle_sec)
	_patience -= rate * delta
	if _patience < 0.0:
		_patience = 0.0
	_check_impatience()
	_refresh_patience_ui()
	if _patience <= 0.0 and bool(_patience_profile.get("hangup", true)):
		_hangup()


func _check_impatience() -> void:
	if _patience_max <= 0.0:
		return
	var ratio := _patience / _patience_max
	var beats: Array = _call.get("impatience", [])
	var worst: Dictionary = {}
	var worst_at := 2.0
	for item in beats:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var beat: Dictionary = item
		var at := float(beat.get("at", 0.0))
		var lid := str(beat.get("line_id", ""))
		if lid == "" or lid in _impatience_fired:
			continue
		if ratio <= at and at < worst_at:
			worst = beat
			worst_at = at
	if worst.is_empty():
		return
	for item2 in beats:
		if typeof(item2) != TYPE_DICTIONARY:
			continue
		var beat2: Dictionary = item2
		if float(beat2.get("at", 1.0)) >= worst_at:
			var lid2 := str(beat2.get("line_id", ""))
			if lid2 != "" and not (lid2 in _impatience_fired):
				_impatience_fired.append(lid2)
	var line := str(worst.get("text", ""))
	_speak_line(str(worst.get("line_id", "")), line)
	GameState.add_stress(3.0)
	_pulse_stress()
	if line != "":
		_set_dialogue("[color=#e0a030][b]%s[/b] %s[/color]" % [_caller_short(), line])


func _hangup() -> void:
	if _hung_up or _phase == Phase.GRADE or _phase == Phase.DONE or _phase == Phase.BREAK:
		return
	_hung_up = true
	_patience = 0.0
	_timing = false
	var snap := float(_patience_profile.get("snap_stress", 10.0))
	if _on_hold:
		_silent_end_hold()
	if _voice:
		_voice.stop()
	if _beds:
		_beds.stop_all()
	GameState.add_stress(snap)
	_pulse_stress()
	if not _alive():
		return
	_set_dialogue("[color=#d94c4c][b]They hung up.[/b] Patience hit zero. This call is a miss.[/color]")
	_enter_grade()


func _refresh_patience_ui() -> void:
	var ratio := 0.0
	if _patience_max > 0.0:
		ratio = clampf(_patience / _patience_max, 0.0, 1.0)
	if _patience_bar:
		_patience_bar.value = ratio * 100.0
		var fill: StyleBoxFlat = _patience_bar.get_theme_stylebox("fill") as StyleBoxFlat
		if fill:
			if ratio <= 0.2:
				fill.bg_color = DANGER
			elif ratio <= 0.45:
				fill.bg_color = AMBER
			else:
				fill.bg_color = ACCENT
	if _patience_label:
		_patience_label.text = "Patience %d" % int(round(ratio * 100.0))
	if _on_hold:
		_refresh_hold_ui()


func _refresh_identity() -> void:
	if _ticket_id == null:
		return
	_ticket_id.text = _public_ticket_id()
	_ticket_caller.text = _public_caller()
	_ticket_dept.text = _public_department()
	_ticket_subject.text = _public_subject()
	if _mood_label:
		if _identity_open:
			var vip := ""
			if bool(_call.get("vip", false)):
				vip = " · VIP"
			_mood_label.text = "%s · %s%s" % [
				str(_call.get("personality", "calm")).to_upper(),
				str(_call.get("mood", "")),
				vip,
			]
		elif _preidentified:
			_mood_label.text = "Caller ID only — confirm the name"
		else:
			_mood_label.text = "Identity hidden"
	_apply_portrait()
	if _identity_open:
		_apply_issue_icon()
	elif _issue_icon:
		_issue_icon.visible = false
		if _issue_icon.get_parent():
			_issue_icon.get_parent().visible = false
	_refresh_knowledge()
	_sync_second_display()


func _refresh_knowledge() -> void:
	if _sop_view == null:
		return
	var body: String = _CallSession.knowledge_bbcode(
		_call,
		_identity_open,
		_preidentified,
		_clues,
		_causes_unlocked,
		_info_relevant,
		_info_need
	)
	if _causes_unlocked:
		body += "\n" + _CallData.sop_bbcode(_call)
	_sop_view.text = body


func _public_ticket_id() -> String:
	if _call.is_empty():
		return "NW-——"
	if not _identity_open:
		return "NW-inbound"
	return str(_call.get("ticket_id", "NW-????"))


func _public_caller() -> String:
	if _call.is_empty():
		return "—"
	if _identity_open:
		return str(_call.get("caller_name", "Caller"))
	if _preidentified:
		return "Likely %s" % str(_call.get("caller_name", "unknown"))
	return "Unknown caller"


func _public_department() -> String:
	if not _identity_open:
		if _preidentified:
			return "Ext %s · unconfirmed" % str(_call.get("phone", "—"))
		return "Directory locked"
	var profile: Dictionary = _call.get("profile", {})
	var title := str(profile.get("title", ""))
	var dept := str(_call.get("department", "—"))
	if title == "":
		return dept
	return "%s · %s" % [dept, title]


func _public_subject() -> String:
	if not _identity_open:
		return "Issue hidden until you confirm the name"
	if _clues.is_empty() and not _causes_unlocked:
		return "Gathering details — %s" % str(_call.get("title", "call"))
	return str(_call.get("subject", ""))


func _enter_intake() -> void:
	if not _alive():
		return
	var intake: Dictionary = _call.get("intake", {})
	var questions: Array = intake.get("questions", [])
	if questions.is_empty() or not _name_ok:
		_info_skipped = not _name_ok
		_causes_unlocked = questions.is_empty() and _name_ok
		_enter_diagnose()
		return
	_phase = Phase.INTAKE
	_busy = false
	_info_need = int(intake.get("need", 3))
	_phase_label.text = "INTAKE"
	_phase_label.add_theme_color_override("font_color", ACCENT)
	_set_dialogue("Ask what you need. Relevant answers fill the KB. A question that doesn't help costs patience.\n\n[color=#8a9ba8]%d relevant answer%s unlock the cause list.[/color]" % [
		_info_need,
		"" if _info_need == 1 else "s",
	])
	_rebuild_intake_choices()
	_show_phase_widgets()
	_refresh_knowledge()
	_sync_second_display()
	if _ask_edit:
		_ask_edit.grab_focus()


func _rebuild_intake_choices() -> void:
	_clear_container(_choices)
	var intake: Dictionary = _call.get("intake", {})
	var questions: Array = intake.get("questions", [])
	for item in questions:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var q: Dictionary = item
		var qid := str(q.get("id", ""))
		if qid in _asked_ids:
			continue
		var btn := Button.new()
		btn.text = str(q.get("prompt", "Ask"))
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.size_flags_horizontal = SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 36)
		_style_choice_button(btn)
		var captured: Dictionary = q
		btn.pressed.connect(func() -> void: _on_intake_question(captured))
		_choices.add_child(btn)
	var done := Button.new()
	done.alignment = HORIZONTAL_ALIGNMENT_LEFT
	done.size_flags_horizontal = SIZE_EXPAND_FILL
	done.custom_minimum_size = Vector2(0, 36)
	_style_ghost_button(done)
	if _causes_unlocked:
		done.text = "Causes unlocked — diagnose"
	else:
		done.text = "Diagnose anyway (cause list stays vague)"
	done.pressed.connect(_finish_intake)
	_choices.add_child(done)


func _on_ask_submit() -> void:
	if _phase != Phase.INTAKE or _busy or _on_hold:
		return
	var intake: Dictionary = _call.get("intake", {})
	var questions: Array = intake.get("questions", [])
	var matched: Dictionary = _CallSession.match_question(_ask_edit.text if _ask_edit else "", questions, _asked_ids)
	if matched.is_empty():
		_note_player_action()
		_patience -= float(_patience_profile.get("irrelevant_hit", 8.0)) * 0.5
		if _patience < 0.0:
			_patience = 0.0
		_refresh_patience_ui()
		_set_dialogue("[color=#e0a030]They didn't catch that. Try one of the questions, or type something closer.[/color]")
		if _ask_edit:
			_ask_edit.text = ""
		if _patience <= 0.0:
			_hangup()
		return
	_on_intake_question(matched)


func _on_intake_question(question: Dictionary) -> void:
	if _phase != Phase.INTAKE or _busy or _on_hold or _hung_up:
		return
	var qid := str(question.get("id", ""))
	if qid in _asked_ids:
		return
	_busy = true
	_note_player_action()
	_asked_ids.append(qid)
	var relevant := bool(question.get("relevant", false))
	var reply := str(question.get("answer", "…"))
	var line_id := str(question.get("line_id", ""))
	if relevant:
		_info_relevant += 1
		var clue := str(question.get("clue", ""))
		if clue != "":
			_clues.append(clue)
		if _info_relevant >= _info_need:
			_causes_unlocked = true
	else:
		_info_irrelevant += 1
		var hit := float(question.get("patience_cost", 0.0))
		if hit <= 0.0:
			hit = float(_patience_profile.get("irrelevant_hit", 12.0))
		_patience -= hit
		if _patience < 0.0:
			_patience = 0.0
		GameState.add_stress(2.0)
		_pulse_stress()
	_speak_line(line_id, reply)
	var tint := ACCENT if relevant else AMBER
	_set_dialogue("[color=#%s][b]%s[/b] %s[/color]" % [tint.to_html(false), _caller_short(), reply])
	_refresh_patience_ui()
	_refresh_knowledge()
	_show_phase_widgets()
	await _pause(0.65)
	if not _alive() or _hung_up:
		return
	if _patience <= 0.0:
		_hangup()
		return
	_busy = false
	if _ask_edit:
		_ask_edit.text = ""
	_rebuild_intake_choices()
	_show_phase_widgets()
	_sync_second_display()


func _finish_intake() -> void:
	if _phase != Phase.INTAKE or _busy or _on_hold:
		return
	_note_player_action()
	_enter_diagnose()


func start_break() -> void:
	_phase = Phase.BREAK
	_busy = false
	_timing = false
	_break_sent = false
	_silent_end_hold()
	if _voice:
		_voice.stop()
	if _beds:
		_beds.stop_all()
	if fast_timers:
		GameState.relieve_stress(_CallSession.BREAK_STRESS_PER_SEC)
		_break_left = 0.0
		call_deferred("_finish_break")
	else:
		_break_left = _CallSession.BREAK_SECONDS
	if _phase_label:
		_phase_label.text = "BREAK"
		_phase_label.add_theme_color_override("font_color", ACCENT)
	_set_dialogue("[color=#8a9ba8]The queue is quiet. Stress eases a little while you wait. Ready skips the rest.[/color]")
	_show_break_text()
	_show_phase_widgets()
	_sync_second_display()


func _tick_break(delta: float) -> void:
	if _break_sent:
		return
	var step := delta
	if step > _break_left:
		step = _break_left
	_break_left -= delta
	if step > 0.0:
		GameState.relieve_stress(_CallSession.BREAK_STRESS_PER_SEC * step)
	_show_break_text()
	if _break_left <= 0.0:
		_finish_break()


func _show_break_text() -> void:
	var secs := 0
	if _break_left > 0.0:
		secs = int(ceil(_break_left))
	if _break_label:
		_break_label.text = "Next call in %ds" % secs


func _finish_break() -> void:
	if _break_sent:
		return
	_break_sent = true
	_break_left = 0.0
	break_finished.emit()


func _on_ready_pressed() -> void:
	if _phase != Phase.BREAK or _break_sent:
		return
	_finish_break()


func _phase_label_for_phase() -> void:
	if _phase_label == null:
		return
	match _phase:
		Phase.RING:
			_phase_label.text = "INCOMING"
		Phase.GREET:
			_phase_label.text = "GREET"
		Phase.NAME_CHECK:
			_phase_label.text = "NAME CHECK"
		Phase.INTAKE:
			_phase_label.text = "INTAKE"
		Phase.DIAGNOSE:
			_phase_label.text = "DIAGNOSE"
		Phase.RESOLVE:
			_phase_label.text = "RESOLVE"
		Phase.CLOSE:
			_phase_label.text = "CLOSE"
		Phase.GRADE:
			_phase_label.text = "GRADE"
		Phase.BREAK:
			_phase_label.text = "BREAK"
		_:
			_phase_label.text = "DONE"


func _show_phase_widgets() -> void:
	var live := not _on_hold and not _failed and GameState.shift_active
	if _greet_row:
		_greet_row.visible = live and _phase == Phase.GREET and not _busy
	if _name_row:
		_name_row.visible = live and _phase == Phase.NAME_CHECK and not _busy
	if _ask_row:
		_ask_row.visible = live and _phase == Phase.INTAKE and not _busy
	if _choices:
		_choices.visible = live and not _busy and (
			_phase == Phase.DIAGNOSE or _phase == Phase.CLOSE or _phase == Phase.INTAKE
		)
	if _checklist:
		_checklist.visible = live and _phase == Phase.RESOLVE and not _busy
	if _escalate_btn:
		_escalate_btn.visible = live and _phase == Phase.RESOLVE and not _busy
	if _grade_panel:
		_grade_panel.visible = _phase == Phase.GRADE and not _failed
	if _next_btn:
		_next_btn.visible = _phase == Phase.GRADE and not _failed
	if _break_panel:
		_break_panel.visible = _phase == Phase.BREAK and not _failed
	if _ready_btn:
		_ready_btn.visible = _phase == Phase.BREAK and not _failed
	if _hold_btn:
		_hold_btn.visible = live and not _busy and _phase_can_hold()
	if _hold_panel:
		_hold_panel.visible = _on_hold and not _failed
	if _ptt_btn and _mic_toggle and _name_row:
		_ptt_btn.visible = _name_row.visible and _mic_toggle.button_pressed


func _alive() -> bool:
	return is_inside_tree() and GameState.shift_active and not _failed


func _pause(seconds: float) -> void:
	if not is_inside_tree():
		return
	if fast_timers:
		await get_tree().process_frame
		return
	await get_tree().create_timer(seconds).timeout


func _caller_short() -> String:
	var name := str(_call.get("caller_name", "Caller"))
	var parts := name.split(" ")
	if parts.is_empty():
		return name
	return str(parts[0])


func _speak_line(line_id: String, text: String) -> void:
	if line_id == "" or text == "":
		return
	var baked: bool = _voice.speak(line_id, text)
	if _voice_status == null:
		return
	if baked:
		_voice_status.text = "♪ %s" % line_id
	elif _voice.has_clip(line_id):
		_voice_status.text = "♪ %s" % line_id
	else:
		_voice_status.text = "Caption only · %s" % line_id


func _on_voice_started(line_id: String) -> void:
	if _voice_status:
		_voice_status.text = "♪ %s" % line_id


func _on_voice_finished(_line_id: String) -> void:
	if _voice_status:
		_voice_status.text = ""


func _on_camera_status(active: bool, message: String) -> void:
	_cam_status.text = message
	if _cam_preview:
		_cam_preview.modulate = Color.WHITE if active else Color(0.5, 0.55, 0.6, 1)
		if _cam_preview.has_meta("placeholder"):
			var ph: Label = _cam_preview.get_meta("placeholder")
			if ph:
				ph.visible = not active


func _on_mic_status(_active: bool, message: String) -> void:
	_mic_status.text = message


func _on_mic_transcript(text: String) -> void:
	var heard := text.strip_edges()
	if heard == "":
		return
	if _phase == Phase.GREET and _greet_edit:
		_greet_edit.text = heard
		_greet_edit.grab_focus()
	elif _phase == Phase.NAME_CHECK and _name_edit:
		_name_edit.text = heard
		_name_edit.grab_focus()
	elif _phase == Phase.INTAKE and _ask_edit:
		_ask_edit.text = heard
		_ask_edit.grab_focus()


func _on_recording_changed(is_recording: bool) -> void:
	if _ptt_btn:
		_ptt_btn.text = "Recording…" if is_recording else "Push-to-Talk"


func _on_cam_toggled(pressed: bool) -> void:
	_av.set_camera_enabled(pressed)


func _on_mic_toggled(pressed: bool) -> void:
	_av.set_mic_enabled(pressed)
	_show_phase_widgets()


func _on_ptt_down() -> void:
	_av.start_push_to_talk()


func _on_ptt_up() -> void:
	_av.stop_push_to_talk()


func _open_settings() -> void:
	if _settings and _settings.has_method("open"):
		_settings.open()


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = BG
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	bg.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(bg)
	var backdrop: TextureRect = _ArtLibrary.make_backdrop("bg_office_desk.png")
	if backdrop != null:
		add_child(backdrop)
	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	root.offset_left = 14
	root.offset_top = 8
	root.offset_right = -14
	root.offset_bottom = -10
	root.add_theme_constant_override("separation", 8)
	add_child(root)
	root.add_child(_build_top_bar())
	root.add_child(_build_workspace())


func _build_top_bar() -> Control:
	var wrap := VBoxContainer.new()
	wrap.add_theme_constant_override("separation", 4)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.custom_minimum_size = Vector2(0, 36)
	var brand_box := VBoxContainer.new()
	brand_box.add_theme_constant_override("separation", 0)
	var brand := Label.new()
	brand.text = "NORTHWAVE DESK"
	brand.add_theme_font_size_override("font_size", 16)
	brand.add_theme_color_override("font_color", ACCENT)
	brand_box.add_child(brand)
	_agent_label = Label.new()
	_agent_label.text = "Floor 2 · Service Desk"
	_agent_label.add_theme_font_size_override("font_size", 11)
	_agent_label.add_theme_color_override("font_color", MUTED)
	brand_box.add_child(_agent_label)
	row.add_child(brand_box)
	var mid := HBoxContainer.new()
	mid.size_flags_horizontal = SIZE_EXPAND_FILL
	mid.alignment = BoxContainer.ALIGNMENT_CENTER
	mid.add_theme_constant_override("separation", 14)
	_day_chip = Label.new()
	_day_chip.text = "MONDAY"
	_day_chip.add_theme_font_size_override("font_size", 14)
	_day_chip.add_theme_color_override("font_color", ACCENT)
	mid.add_child(_day_chip)
	_queue_label = Label.new()
	_queue_label.text = "Call 1/8"
	_queue_label.add_theme_font_size_override("font_size", 14)
	_queue_label.add_theme_color_override("font_color", TEXT)
	mid.add_child(_queue_label)
	_floor_label = Label.new()
	_floor_label.text = "9:00 AM"
	_floor_label.add_theme_font_size_override("font_size", 14)
	_floor_label.add_theme_color_override("font_color", TEXT)
	mid.add_child(_floor_label)
	_try_icon(mid, "icons/icon_money.png", 18)
	_economy_label = Label.new()
	_economy_label.text = "Bonus $0 · Bank $0"
	_economy_label.add_theme_font_size_override("font_size", 13)
	_economy_label.add_theme_color_override("font_color", AMBER)
	mid.add_child(_economy_label)
	row.add_child(mid)
	_monitor_btn = Button.new()
	_monitor_btn.text = "One window"
	_monitor_btn.tooltip_text = "Switch the games between this window and a second display. Tab still slides the page."
	_monitor_btn.custom_minimum_size = Vector2(108, 34)
	_style_ghost_button(_monitor_btn)
	_monitor_btn.pressed.connect(_toggle_monitor_mode)
	row.add_child(_monitor_btn)
	_refresh_monitor_button()
	_settings_btn = Button.new()
	_settings_btn.text = "Settings"
	_settings_btn.custom_minimum_size = Vector2(84, 34)
	_style_ghost_button(_settings_btn)
	_settings_btn.pressed.connect(_open_settings)
	row.add_child(_settings_btn)
	row.add_child(_build_incoming_control())
	wrap.add_child(row)
	wrap.add_child(_build_stress_row())
	return wrap


func _build_stress_row() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	_phase_label = Label.new()
	_phase_label.text = "IDLE"
	_phase_label.custom_minimum_size = Vector2(110, 0)
	_phase_label.add_theme_font_size_override("font_size", 13)
	_phase_label.add_theme_color_override("font_color", MUTED)
	row.add_child(_phase_label)
	_clock_label = Label.new()
	_clock_label.text = "0:00"
	_clock_label.add_theme_font_size_override("font_size", 16)
	_clock_label.add_theme_color_override("font_color", TEXT)
	row.add_child(_clock_label)
	_score_label = Label.new()
	_score_label.text = "QA 0"
	_score_label.add_theme_font_size_override("font_size", 14)
	_score_label.add_theme_color_override("font_color", TEXT)
	row.add_child(_score_label)
	_try_icon(row, "icons/icon_stress.png", 16)
	_stress_label = Label.new()
	_stress_label.text = "Stress 16"
	_stress_label.add_theme_font_size_override("font_size", 12)
	_stress_label.add_theme_color_override("font_color", MUTED)
	row.add_child(_stress_label)
	var gauge := Control.new()
	gauge.size_flags_horizontal = SIZE_EXPAND_FILL
	gauge.custom_minimum_size = Vector2(240, 36)
	_stress_bar = ProgressBar.new()
	_stress_bar.min_value = 0
	_stress_bar.max_value = 100
	_stress_bar.value = 16
	_stress_bar.show_percentage = false
	var fill := StyleBoxFlat.new()
	fill.bg_color = ACCENT
	fill.set_corner_radius_all(1)
	var bg_sb := StyleBoxFlat.new()
	bg_sb.bg_color = Color("121820")
	bg_sb.set_corner_radius_all(1)
	_stress_bar.add_theme_stylebox_override("fill", fill)
	_stress_bar.add_theme_stylebox_override("background", bg_sb)
	var frame_tex: Texture2D = _ArtLibrary.load_texture("stress_meter_frame.png")
	if frame_tex != null:
		# Hollow measured from the frame: ~2% sides, 22% top, fill ends above the tick rail.
		_stress_bar.anchor_left = 0.02
		_stress_bar.anchor_right = 0.98
		_stress_bar.anchor_top = 0.22
		_stress_bar.anchor_bottom = 0.70
		_stress_bar.offset_left = 0
		_stress_bar.offset_top = 0
		_stress_bar.offset_right = 0
		_stress_bar.offset_bottom = 0
		gauge.add_child(_stress_bar)
		var frame := TextureRect.new()
		frame.texture = frame_tex
		frame.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		frame.stretch_mode = TextureRect.STRETCH_SCALE
		frame.mouse_filter = MOUSE_FILTER_IGNORE
		gauge.add_child(frame)
	else:
		_stress_bar.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		_stress_bar.offset_top = 10
		_stress_bar.offset_bottom = -10
		gauge.add_child(_stress_bar)
	row.add_child(gauge)
	return row


func _build_incoming_control() -> Control:
	_incoming_panel = _panel_container()
	_incoming_panel.custom_minimum_size = Vector2(230, 52)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_top", 4)
	margin.add_theme_constant_override("margin_bottom", 4)
	_incoming_panel.add_child(margin)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	margin.add_child(h)
	_ring_dot = ColorRect.new()
	_ring_dot.custom_minimum_size = Vector2(10, 10)
	_ring_dot.color = RING_GLOW
	_ring_dot.size_flags_vertical = SIZE_SHRINK_CENTER
	h.add_child(_ring_dot)
	_incoming_portrait = TextureRect.new()
	_incoming_portrait.custom_minimum_size = Vector2(36, 36)
	_incoming_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_incoming_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_incoming_portrait.size_flags_vertical = SIZE_SHRINK_CENTER
	_incoming_portrait.visible = false
	h.add_child(_incoming_portrait)
	var text_col := VBoxContainer.new()
	text_col.size_flags_horizontal = SIZE_EXPAND_FILL
	text_col.add_theme_constant_override("separation", 0)
	_incoming_title = Label.new()
	_incoming_title.text = "INCOMING CALL"
	_incoming_title.add_theme_font_size_override("font_size", 11)
	_incoming_title.add_theme_color_override("font_color", AMBER)
	text_col.add_child(_incoming_title)
	_incoming_sub = Label.new()
	_incoming_sub.text = "—"
	_incoming_sub.add_theme_font_size_override("font_size", 12)
	_incoming_sub.add_theme_color_override("font_color", TEXT)
	text_col.add_child(_incoming_sub)
	h.add_child(text_col)
	var btns := VBoxContainer.new()
	btns.add_theme_constant_override("separation", 4)
	_accept_btn = Button.new()
	_accept_btn.text = "Accept"
	_accept_btn.custom_minimum_size = Vector2(72, 22)
	_style_primary_button(_accept_btn)
	_accept_btn.add_theme_font_size_override("font_size", 12)
	_accept_btn.pressed.connect(_on_accept_pressed)
	btns.add_child(_accept_btn)
	_decline_btn = Button.new()
	_decline_btn.text = "Decline"
	_decline_btn.custom_minimum_size = Vector2(72, 22)
	_style_ghost_button(_decline_btn)
	_decline_btn.pressed.connect(_on_decline_pressed)
	btns.add_child(_decline_btn)
	h.add_child(btns)
	return _incoming_panel


func _build_workspace() -> Control:
	var split := HBoxContainer.new()
	split.size_flags_vertical = SIZE_EXPAND_FILL
	split.add_theme_constant_override("separation", 10)
	split.add_child(_build_ticket_panel())
	split.add_child(_build_call_panel())
	split.add_child(_build_av_panel())
	return split


func _build_ticket_panel() -> Control:
	var panel := _panel_container()
	panel.custom_minimum_size = Vector2(300, 0)
	panel.size_flags_vertical = SIZE_EXPAND_FILL
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	panel.add_child(margin)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	margin.add_child(v)
	var header_row := HBoxContainer.new()
	var header := Label.new()
	header.text = "ACTIVE TICKET"
	header.add_theme_font_size_override("font_size", 11)
	header.add_theme_color_override("font_color", MUTED)
	header.size_flags_horizontal = SIZE_EXPAND_FILL
	header_row.add_child(header)
	_ticket_voice_badge = Label.new()
	_ticket_voice_badge.text = "VO: —"
	_ticket_voice_badge.add_theme_font_size_override("font_size", 11)
	_ticket_voice_badge.add_theme_color_override("font_color", MUTED)
	header_row.add_child(_ticket_voice_badge)
	v.add_child(header_row)
	var who := HBoxContainer.new()
	who.add_theme_constant_override("separation", 8)
	var frame := Control.new()
	frame.custom_minimum_size = Vector2(72, 72)
	who.add_child(frame)
	_portrait_fallback = ColorRect.new()
	_portrait_fallback.color = _ArtLibrary.personality_color("calm")
	_portrait_fallback.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	frame.add_child(_portrait_fallback)
	_portrait = TextureRect.new()
	_portrait.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	frame.add_child(_portrait)
	_portrait_initials = Label.new()
	_portrait_initials.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_portrait_initials.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_portrait_initials.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_portrait_initials.add_theme_font_size_override("font_size", 18)
	_portrait_initials.add_theme_color_override("font_color", TEXT)
	_portrait_initials.mouse_filter = MOUSE_FILTER_IGNORE
	frame.add_child(_portrait_initials)
	var who_text := VBoxContainer.new()
	who_text.size_flags_horizontal = SIZE_EXPAND_FILL
	_ticket_caller = Label.new()
	_ticket_caller.text = "Caller"
	_ticket_caller.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ticket_caller.add_theme_font_size_override("font_size", 15)
	_ticket_caller.add_theme_color_override("font_color", TEXT)
	who_text.add_child(_ticket_caller)
	_mood_label = Label.new()
	_mood_label.add_theme_font_size_override("font_size", 11)
	_mood_label.add_theme_color_override("font_color", MUTED)
	who_text.add_child(_mood_label)
	who.add_child(who_text)
	v.add_child(who)
	var id_row := HBoxContainer.new()
	id_row.add_theme_constant_override("separation", 8)
	var icon_plate := PanelContainer.new()
	icon_plate.size_flags_vertical = SIZE_SHRINK_CENTER
	var icon_sb := StyleBoxFlat.new()
	icon_sb.bg_color = Color("243044")
	icon_sb.set_corner_radius_all(4)
	icon_sb.content_margin_left = 3
	icon_sb.content_margin_right = 3
	icon_sb.content_margin_top = 3
	icon_sb.content_margin_bottom = 3
	icon_plate.add_theme_stylebox_override("panel", icon_sb)
	_issue_icon = TextureRect.new()
	_issue_icon.custom_minimum_size = Vector2(32, 32)
	_issue_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_issue_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_issue_icon.visible = false
	icon_plate.add_child(_issue_icon)
	id_row.add_child(icon_plate)
	_ticket_id = Label.new()
	_ticket_id.text = "NW-——"
	_ticket_id.size_flags_horizontal = SIZE_EXPAND_FILL
	_ticket_id.add_theme_font_size_override("font_size", 22)
	_ticket_id.add_theme_color_override("font_color", ACCENT)
	id_row.add_child(_ticket_id)
	v.add_child(id_row)
	_ticket_dept = Label.new()
	_ticket_dept.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ticket_dept.add_theme_font_size_override("font_size", 12)
	_ticket_dept.add_theme_color_override("font_color", MUTED)
	v.add_child(_ticket_dept)
	_ticket_subject = Label.new()
	_ticket_subject.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ticket_subject.add_theme_font_size_override("font_size", 13)
	_ticket_subject.add_theme_color_override("font_color", TEXT)
	v.add_child(_ticket_subject)
	_patience_label = Label.new()
	_patience_label.text = "Patience"
	_patience_label.add_theme_font_size_override("font_size", 11)
	_patience_label.add_theme_color_override("font_color", MUTED)
	v.add_child(_patience_label)
	_patience_bar = ProgressBar.new()
	_patience_bar.min_value = 0
	_patience_bar.max_value = 100
	_patience_bar.value = 100
	_patience_bar.show_percentage = false
	_patience_bar.custom_minimum_size = Vector2(0, 10)
	var pfill := StyleBoxFlat.new()
	pfill.bg_color = ACCENT
	pfill.set_corner_radius_all(2)
	var ptrack := StyleBoxFlat.new()
	ptrack.bg_color = Color("121820")
	ptrack.set_corner_radius_all(2)
	_patience_bar.add_theme_stylebox_override("fill", pfill)
	_patience_bar.add_theme_stylebox_override("background", ptrack)
	v.add_child(_patience_bar)
	var kb := Label.new()
	kb.text = "KB / SOP"
	kb.add_theme_font_size_override("font_size", 11)
	kb.add_theme_color_override("font_color", MUTED)
	v.add_child(kb)
	_sop_view = RichTextLabel.new()
	_sop_view.bbcode_enabled = true
	_sop_view.scroll_active = true
	_sop_view.size_flags_vertical = SIZE_EXPAND_FILL
	_sop_view.custom_minimum_size = Vector2(0, 140)
	_sop_view.add_theme_color_override("default_color", TEXT)
	_sop_view.add_theme_font_size_override("normal_font_size", 13)
	_sop_view.text = "[color=#8a9ba8]SOP appears with the ticket. The second window mirrors it.[/color]"
	v.add_child(_sop_view)
	return panel


func _build_call_panel() -> Control:
	var panel := _panel_container()
	panel.size_flags_horizontal = SIZE_EXPAND_FILL
	panel.size_flags_vertical = SIZE_EXPAND_FILL
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	panel.add_child(margin)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	margin.add_child(v)
	var call_hdr := HBoxContainer.new()
	call_hdr.add_theme_constant_override("separation", 8)
	var ch := Label.new()
	ch.text = "CALL"
	ch.add_theme_font_size_override("font_size", 11)
	ch.add_theme_color_override("font_color", MUTED)
	ch.size_flags_horizontal = SIZE_EXPAND_FILL
	call_hdr.add_child(ch)
	_voice_status = Label.new()
	_voice_status.add_theme_font_size_override("font_size", 11)
	_voice_status.add_theme_color_override("font_color", ACCENT)
	call_hdr.add_child(_voice_status)
	_hold_btn = Button.new()
	_hold_btn.text = "Hold"
	_hold_btn.visible = false
	_hold_btn.tooltip_text = "Caller waits. Sort the side queue to ease stress. The call clock keeps running."
	_style_ghost_button(_hold_btn)
	_hold_btn.pressed.connect(_begin_hold)
	call_hdr.add_child(_hold_btn)
	v.add_child(call_hdr)
	_dialogue = RichTextLabel.new()
	_dialogue.bbcode_enabled = true
	_dialogue.scroll_active = true
	_dialogue.size_flags_vertical = SIZE_EXPAND_FILL
	_dialogue.custom_minimum_size = Vector2(0, 72)
	_dialogue.add_theme_color_override("default_color", TEXT)
	_dialogue.add_theme_font_size_override("normal_font_size", 15)
	v.add_child(_dialogue)
	_greet_row = HBoxContainer.new()
	_greet_row.visible = false
	_greet_row.add_theme_constant_override("separation", 8)
	_greet_edit = LineEdit.new()
	_greet_edit.placeholder_text = "Hi, how can I help?"
	_greet_edit.size_flags_horizontal = SIZE_EXPAND_FILL
	_greet_edit.text_submitted.connect(func(_t: String) -> void: _on_greet_submit())
	_style_line_edit(_greet_edit)
	_greet_row.add_child(_greet_edit)
	var greet_btn := Button.new()
	greet_btn.text = "Say it"
	_style_primary_button(greet_btn)
	greet_btn.pressed.connect(_on_greet_submit)
	_greet_row.add_child(greet_btn)
	v.add_child(_greet_row)
	_name_row = HBoxContainer.new()
	_name_row.visible = false
	_name_row.add_theme_constant_override("separation", 8)
	var name_lbl := Label.new()
	name_lbl.text = "Name"
	name_lbl.add_theme_color_override("font_color", MUTED)
	_name_row.add_child(name_lbl)
	_name_edit = LineEdit.new()
	_name_edit.placeholder_text = "Type the ticket name"
	_name_edit.size_flags_horizontal = SIZE_EXPAND_FILL
	_name_edit.text_submitted.connect(func(_t: String) -> void: _on_name_submit())
	_style_line_edit(_name_edit)
	_name_row.add_child(_name_edit)
	_ptt_btn = Button.new()
	_ptt_btn.text = "Push-to-Talk"
	_ptt_btn.visible = false
	_style_ghost_button(_ptt_btn)
	_ptt_btn.button_down.connect(_on_ptt_down)
	_ptt_btn.button_up.connect(_on_ptt_up)
	_name_row.add_child(_ptt_btn)
	var submit := Button.new()
	submit.text = "Confirm"
	_style_primary_button(submit)
	submit.pressed.connect(_on_name_submit)
	_name_row.add_child(submit)
	v.add_child(_name_row)
	_ask_row = HBoxContainer.new()
	_ask_row.visible = false
	_ask_row.add_theme_constant_override("separation", 8)
	_ask_edit = LineEdit.new()
	_ask_edit.placeholder_text = "Or type a question"
	_ask_edit.size_flags_horizontal = SIZE_EXPAND_FILL
	_ask_edit.text_submitted.connect(func(_t: String) -> void: _on_ask_submit())
	_style_line_edit(_ask_edit)
	_ask_row.add_child(_ask_edit)
	var ask_btn := Button.new()
	ask_btn.text = "Ask"
	_style_primary_button(ask_btn)
	ask_btn.pressed.connect(_on_ask_submit)
	_ask_row.add_child(ask_btn)
	v.add_child(_ask_row)
	_choices = VBoxContainer.new()
	_choices.visible = false
	_choices.add_theme_constant_override("separation", 6)
	v.add_child(_choices)
	_checklist = VBoxContainer.new()
	_checklist.visible = false
	_checklist.add_theme_constant_override("separation", 6)
	v.add_child(_checklist)
	_escalate_btn = Button.new()
	_escalate_btn.visible = false
	_escalate_btn.text = "Escalate to Tier 2"
	_style_ghost_button(_escalate_btn)
	_escalate_btn.pressed.connect(_on_escalate_pressed)
	v.add_child(_escalate_btn)
	_hold_panel = _panel_container()
	_hold_panel.visible = false
	_hold_panel.size_flags_vertical = SIZE_EXPAND_FILL
	var hold_margin := MarginContainer.new()
	hold_margin.add_theme_constant_override("margin_left", 8)
	hold_margin.add_theme_constant_override("margin_right", 8)
	hold_margin.add_theme_constant_override("margin_top", 8)
	hold_margin.add_theme_constant_override("margin_bottom", 8)
	_hold_panel.add_child(hold_margin)
	var hold_col := VBoxContainer.new()
	hold_col.add_theme_constant_override("separation", 6)
	hold_margin.add_child(hold_col)
	var hold_head := HBoxContainer.new()
	_hold_banner = Label.new()
	_hold_banner.text = "ON HOLD"
	_hold_banner.size_flags_horizontal = SIZE_EXPAND_FILL
	_hold_banner.add_theme_color_override("font_color", AMBER)
	hold_head.add_child(_hold_banner)
	var resume := Button.new()
	resume.text = "Resume call"
	_style_primary_button(resume)
	resume.pressed.connect(func() -> void: _end_hold(false))
	hold_head.add_child(resume)
	hold_col.add_child(hold_head)
	_hold_remote_note = Label.new()
	_hold_remote_note.text = "Sorter is on the KB window. Resume before their patience runs out."
	_hold_remote_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hold_remote_note.visible = false
	_hold_remote_note.add_theme_font_size_override("font_size", 12)
	_hold_remote_note.add_theme_color_override("font_color", MUTED)
	hold_col.add_child(_hold_remote_note)
	_hold_host = Control.new()
	_hold_host.custom_minimum_size = Vector2(0, 180)
	_hold_host.size_flags_vertical = SIZE_EXPAND_FILL
	hold_col.add_child(_hold_host)
	v.add_child(_hold_panel)
	_grade_panel = _panel_container()
	_grade_panel.visible = false
	var gmargin := MarginContainer.new()
	gmargin.name = "Margin"
	gmargin.add_theme_constant_override("margin_left", 12)
	gmargin.add_theme_constant_override("margin_right", 12)
	gmargin.add_theme_constant_override("margin_top", 8)
	gmargin.add_theme_constant_override("margin_bottom", 8)
	_grade_panel.add_child(gmargin)
	var gv := VBoxContainer.new()
	gv.name = "VBox"
	gv.add_theme_constant_override("separation", 4)
	gmargin.add_child(gv)
	v.add_child(_grade_panel)
	_next_btn = Button.new()
	_next_btn.visible = false
	_next_btn.custom_minimum_size = Vector2(0, 40)
	_style_primary_button(_next_btn)
	_next_btn.pressed.connect(_on_next_pressed)
	v.add_child(_next_btn)
	_break_panel = _panel_container()
	_break_panel.visible = false
	var bmargin := MarginContainer.new()
	bmargin.add_theme_constant_override("margin_left", 12)
	bmargin.add_theme_constant_override("margin_right", 12)
	bmargin.add_theme_constant_override("margin_top", 10)
	bmargin.add_theme_constant_override("margin_bottom", 10)
	_break_panel.add_child(bmargin)
	var break_box := VBoxContainer.new()
	break_box.add_theme_constant_override("separation", 6)
	bmargin.add_child(break_box)
	var break_title := Label.new()
	break_title.text = "BETWEEN CALLS"
	break_title.add_theme_font_size_override("font_size", 12)
	break_title.add_theme_color_override("font_color", ACCENT)
	break_box.add_child(break_title)
	_break_label = Label.new()
	_break_label.text = "Next call in 15s"
	_break_label.add_theme_font_size_override("font_size", 20)
	_break_label.add_theme_color_override("font_color", TEXT)
	break_box.add_child(_break_label)
	var break_note := Label.new()
	break_note.text = "Stress eases while you wait."
	break_note.add_theme_font_size_override("font_size", 12)
	break_note.add_theme_color_override("font_color", MUTED)
	break_box.add_child(break_note)
	v.add_child(_break_panel)
	_ready_btn = Button.new()
	_ready_btn.visible = false
	_ready_btn.text = "  Ready  "
	_ready_btn.custom_minimum_size = Vector2(0, 40)
	_style_primary_button(_ready_btn)
	_ready_btn.pressed.connect(_on_ready_pressed)
	v.add_child(_ready_btn)
	return panel


func _build_av_panel() -> Control:
	var panel := _panel_container()
	panel.custom_minimum_size = Vector2(196, 0)
	panel.size_flags_vertical = SIZE_EXPAND_FILL
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	panel.add_child(margin)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	margin.add_child(v)
	var hdr := Label.new()
	hdr.text = "AGENT AV"
	hdr.add_theme_font_size_override("font_size", 11)
	hdr.add_theme_color_override("font_color", MUTED)
	v.add_child(hdr)
	_softphone_label = Label.new()
	_softphone_label.text = "Softphone · —"
	_softphone_label.add_theme_font_size_override("font_size", 11)
	_softphone_label.add_theme_color_override("font_color", ACCENT)
	v.add_child(_softphone_label)
	var cam_frame := PanelContainer.new()
	var cam_sb := StyleBoxFlat.new()
	cam_sb.bg_color = TICKET_BG
	cam_sb.set_border_width_all(1)
	cam_sb.border_color = PANEL_EDGE
	cam_sb.set_corner_radius_all(4)
	cam_frame.add_theme_stylebox_override("panel", cam_sb)
	cam_frame.custom_minimum_size = Vector2(0, 96)
	v.add_child(cam_frame)
	var cam_stack := Control.new()
	cam_stack.custom_minimum_size = Vector2(160, 90)
	cam_frame.add_child(cam_stack)
	var cam_bg := ColorRect.new()
	cam_bg.color = Color("0e141c")
	cam_bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	cam_stack.add_child(cam_bg)
	_cam_preview = TextureRect.new()
	_cam_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_cam_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_cam_preview.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	cam_stack.add_child(_cam_preview)
	var cam_placeholder := Label.new()
	cam_placeholder.text = "WEBCAM\nOFFLINE"
	cam_placeholder.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cam_placeholder.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cam_placeholder.add_theme_font_size_override("font_size", 12)
	cam_placeholder.add_theme_color_override("font_color", MUTED)
	cam_placeholder.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	cam_placeholder.mouse_filter = MOUSE_FILTER_IGNORE
	cam_stack.add_child(cam_placeholder)
	_cam_preview.set_meta("placeholder", cam_placeholder)
	_cam_status = Label.new()
	_cam_status.text = "Camera off — opt in below"
	_cam_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_cam_status.add_theme_font_size_override("font_size", 10)
	_cam_status.add_theme_color_override("font_color", MUTED)
	v.add_child(_cam_status)
	_cam_toggle = CheckButton.new()
	_cam_toggle.text = "Enable camera"
	_cam_toggle.add_theme_color_override("font_color", TEXT)
	_cam_toggle.toggled.connect(_on_cam_toggled)
	v.add_child(_cam_toggle)
	_mic_status = Label.new()
	_mic_status.text = "Mic off — type names"
	_mic_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_mic_status.add_theme_font_size_override("font_size", 10)
	_mic_status.add_theme_color_override("font_color", MUTED)
	v.add_child(_mic_status)
	_mic_toggle = CheckButton.new()
	_mic_toggle.text = "Enable mic (PTT)"
	_mic_toggle.add_theme_color_override("font_color", TEXT)
	_mic_toggle.toggled.connect(_on_mic_toggled)
	v.add_child(_mic_toggle)
	var note := Label.new()
	note.text = "Camera and mic are optional. The keyboard always works. Hold V to talk, or Space when you are not typing."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 10)
	note.add_theme_color_override("font_color", MUTED)
	v.add_child(note)
	return panel


func _try_icon(parent: Node, rel: String, size: float) -> void:
	var tex: Texture2D = _ArtLibrary.load_texture(rel)
	if tex == null:
		return
	var rect := TextureRect.new()
	rect.texture = tex
	rect.custom_minimum_size = Vector2(size, size)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.size_flags_vertical = SIZE_SHRINK_CENTER
	parent.add_child(rect)


func _panel_container() -> PanelContainer:
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(PANEL.r, PANEL.g, PANEL.b, 0.90)
	sb.set_border_width_all(1)
	sb.border_color = PANEL_EDGE
	sb.set_corner_radius_all(4)
	panel.add_theme_stylebox_override("panel", sb)
	return panel


func _style_primary_button(btn: Button) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = ACCENT
	normal.set_corner_radius_all(3)
	normal.content_margin_left = 12
	normal.content_margin_right = 12
	normal.content_margin_top = 6
	normal.content_margin_bottom = 6
	var hover: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	hover.bg_color = ACCENT.lightened(0.1)
	var pressed: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	pressed.bg_color = ACCENT.darkened(0.1)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_color_override("font_color", BG)
	btn.add_theme_color_override("font_hover_color", BG)
	btn.add_theme_color_override("font_pressed_color", BG)
	btn.add_theme_font_size_override("font_size", 14)


func _style_ghost_button(btn: Button) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = TICKET_BG
	normal.set_border_width_all(1)
	normal.border_color = PANEL_EDGE
	normal.set_corner_radius_all(3)
	normal.content_margin_left = 10
	normal.content_margin_right = 10
	normal.content_margin_top = 4
	normal.content_margin_bottom = 4
	var hover: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	hover.border_color = AMBER
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", hover)
	btn.add_theme_color_override("font_color", TEXT)
	btn.add_theme_font_size_override("font_size", 12)


func _style_choice_button(btn: Button) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = TICKET_BG
	normal.set_border_width_all(1)
	normal.border_color = PANEL_EDGE
	normal.set_corner_radius_all(3)
	normal.content_margin_left = 12
	normal.content_margin_right = 12
	normal.content_margin_top = 8
	normal.content_margin_bottom = 8
	var hover: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	hover.border_color = ACCENT
	hover.bg_color = Color(0.14, 0.22, 0.28)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", hover)
	btn.add_theme_stylebox_override("disabled", normal)
	btn.add_theme_color_override("font_color", TEXT)
	btn.add_theme_color_override("font_hover_color", TEXT)
	btn.add_theme_color_override("font_disabled_color", MUTED)
	btn.add_theme_font_size_override("font_size", 14)


func _style_line_edit(edit: LineEdit) -> void:
	var sb := StyleBoxFlat.new()
	sb.bg_color = TICKET_BG
	sb.set_border_width_all(1)
	sb.border_color = PANEL_EDGE
	sb.set_corner_radius_all(3)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	edit.add_theme_stylebox_override("normal", sb)
	var focus: StyleBoxFlat = sb.duplicate() as StyleBoxFlat
	focus.border_color = ACCENT
	edit.add_theme_stylebox_override("focus", focus)
	edit.add_theme_color_override("font_color", TEXT)
	edit.add_theme_color_override("font_placeholder_color", MUTED)


func _set_dialogue(bbcode: String) -> void:
	if _dialogue:
		_dialogue.text = bbcode


func _clear_container(node: Node) -> void:
	if node == null:
		return
	# free() now, not queue_free(): a queued child still occupies index 0
	# for the rest of the frame and would swallow the next click.
	var kids: Array = node.get_children()
	for child in kids:
		node.remove_child(child)
		child.free()


func _format_clock(seconds: float) -> String:
	var s := int(seconds)
	return "%d:%02d" % [int(s / 60.0), s % 60]


func _on_stress_changed(value: float) -> void:
	if _stress_bar == null:
		return
	_stress_bar.value = value
	_stress_label.text = "Stress %d" % int(value)
	var fill: StyleBoxFlat = _stress_bar.get_theme_stylebox("fill") as StyleBoxFlat
	if fill:
		if value >= 80.0:
			fill.bg_color = DANGER
		elif value >= 50.0:
			fill.bg_color = AMBER
		else:
			fill.bg_color = ACCENT


func _on_score_changed(value: int) -> void:
	if _score_label:
		_score_label.text = "QA %d" % value


func _on_clock(text: String) -> void:
	if _floor_label:
		_floor_label.text = text


func _refresh_economy() -> void:
	if _economy_label:
		_economy_label.text = "Bonus %s · Bank %s" % [
			GameState.money(GameState.unbanked_bonus()),
			GameState.money(GameState.bank),
		]


func _pulse_stress() -> void:
	_shake_time = 0.28


func _on_shift_failed() -> void:
	_failed = true
	_timing = false
	_on_hold = false
	_phase = Phase.DONE
	if _voice:
		_voice.stop()
	if _beds:
		_beds.stop_all()
	if _minigame and is_instance_valid(_minigame):
		_minigame.end_round()
	SecondDisplay.detach_hold()
	_show_phase_widgets()
	if _incoming_title:
		_incoming_title.text = "FLATLINE"
		_incoming_sub.text = "Stress 100"
	if _accept_btn:
		_accept_btn.visible = false
	if _decline_btn:
		_decline_btn.visible = false
	if _phase_label:
		_phase_label.text = "FAILED"
		_phase_label.add_theme_color_override("font_color", DANGER)
	_set_dialogue("[color=#d94c4c][b]Stress 100.[/b] The morning is about to rewind.[/color]")
	_sync_second_display()
