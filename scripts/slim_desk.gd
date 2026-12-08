extends Control
class_name SlimDesk
## Compact Floor 2 desk. Caller card, the open ticket, stress, pay, goals, and the phone.
## Calls run Verify → Ask → (KB on a complex one) → Fix → Close.

signal day_finished(metrics: Dictionary)
signal quit_to_menu

const _DeskTheme = preload("res://scripts/desk_theme.gd")
const _Meter = preload("res://scripts/meter_bar.gd")

var fast_timers: bool = false
var phase: String = "boot"

var _queue: Array = []
var _index: int = 0
var _call: Dictionary = {}
var _name_ok: bool = false
var _name_attempts: int = 0
var _name_repeats: int = 0
var _deliberate_edit: Control
var _bad_verify: bool = false
var _verified_action: String = ""
var _relevant: int = 0
var _kb_done: bool = false
var _walk_at: int = 0
var _fix: Dictionary = {}
var _elapsed: float = 0.0
var _timing: bool = false
var _patience: float = 100.0
var _patience_max: float = 100.0
var _paused: bool = false
var _on_hold: bool = false
var _idle: float = 0.0
var _failed: bool = false
var _handle_sum: float = 0.0
var _fcr_hits: int = 0
var _fcr_total: int = 0
var _rating_sum: int = 0
var _rating_n: int = 0
var _incidents: Array = []
var _clean_calls: int = 0
var _break_left: float = 0.0
var _shown_pay: int = -1
var _picks: Array = []
var _declines: int = 0
var _greet_hit: int = 0
var _close_hit: int = 0
var greeting_passed: bool = false
var checkpoint_misses: int = 0

var _voice: CallVoice
var _av: PlayerAV
var _beds: DeskAudio
var _sfx: DeskSfx
var _hold: HoldMinigame
var _settings: CanvasLayer
var _ring_tween: Tween
var _pay_tween: Tween
var _looked_up: bool = false
var _answer_btn: Button
var _answer_wrap: Control
var _answer_buzz: bool = false
var _answer_buzz_t: float = 0.0
var _notes_caption: Label
var _notes_panel: PanelContainer
var _notes_scroll: ScrollContainer
var _notes_box: VBoxContainer
var _note_keys: Dictionary = {}
var _you_bubble: PanelContainer
var _you_label: Label
var _stt_hinted: bool = false

var _bg: ColorRect
var _day: Label
var _pay: Label
var _combo: Label
var _stress_meter: Control
var _stress_label: Label
var _monitor: Button
var _phone: Button
var _badge: Label
var _caller_panel: PanelContainer
var _incoming_label: Label
var _softphone_row: HBoxContainer
var _caller_name: Label
var _caller_mark: Label
var _duration: Label
var _patience_meter: Control
var _ticket_id: Label
var _subject: Label
var _steps: HBoxContainer
var _quote: Label
var _actions: VBoxContainer
var _name_edit: LineEdit
var _greet_edit: LineEdit
var _close_edit: LineEdit
var _search_edit: LineEdit
var _toast: PanelContainer
var _toast_label: Label
var _toast_token: int = 0
var _goals: PanelContainer
var _goals_body: VBoxContainer
var _stamp: Label
var _hold_layer: PanelContainer
var _pause_layer: CanvasLayer
var _save_row: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_voice = CallVoice.new()
	_av = PlayerAV.new()
	_beds = DeskAudio.new()
	_sfx = DeskSfx.new()
	add_child(_voice)
	add_child(_av)
	add_child(_beds)
	add_child(_sfx)
	_build()
	_settings = preload("res://scripts/settings_panel.gd").new()
	_settings.visible = false
	add_child(_settings)
	_av.set_expected_name("")
	_av.mic_transcript_ready.connect(_on_transcript)
	_av.partial_heard.connect(_on_partial)
	_av.mic_unavailable.connect(_on_mic_unavailable)
	_av.recording_changed.connect(_on_recording)
	GameState.stress_changed.connect(_on_stress)
	GameState.grades_changed.connect(_refresh_pay)
	UserSettings.settings_changed.connect(_on_settings)
	_on_stress(GameState.stress)
	_refresh_pay()
	_on_settings()


func _exit_tree() -> void:
	_failed = true
	_timing = false
	if _voice:
		_voice.stop()
	if _beds:
		_beds.stop_all()
	if _av:
		_av.shutdown()
	SecondDisplay.reserve_tab = false
	if _hold and is_instance_valid(_hold):
		_hold.end_round()
	SecondDisplay.clear_call_context()


func _process(delta: float) -> void:
	_buzz_answer(delta)
	if _failed or _paused or not GameState.shift_active:
		return
	if phase == "break":
		_tick_break(delta)
		return
	if not _timing:
		return
	var tick := 0.02 if fast_timers else delta
	_elapsed += tick
	_idle += tick
	if _duration:
		_duration.text = _clock(_elapsed)
	if not fast_timers:
		var passive := float(_call.get("stress_passive", 0.04))
		if passive > 0.0:
			GameState.add_stress(passive * delta)
		if _elapsed > float(_call.get("target_seconds", 60)):
			GameState.add_stress(float(_call.get("overtime_stress", 0.22)) * delta)
		if not GameState.shift_active:
			return
		_tick_patience(delta)
	_push_strip()


func _unhandled_input(event: InputEvent) -> void:
	if _settings and _settings.visible:
		return
	if event.is_action_pressed("ui_cancel"):
		if _goals and _goals.visible:
			_goals.visible = false
			get_viewport().set_input_as_handled()
			return
		if _paused:
			_set_paused(false)
		else:
			_set_paused(true)
		get_viewport().set_input_as_handled()


func _input(event: InputEvent) -> void:
	if _settings and _settings.visible:
		return
	if _paused:
		return
	if not (event is InputEventKey):
		return
	var key := event as InputEventKey
	if UserSettings.is_ptt_event(key):
		if _typing_on_purpose():
			return
		get_viewport().set_input_as_handled()
		_release_auto_focus()
		if key.echo:
			return
		if key.pressed:
			_idle = 0.0
			_av.start_push_to_talk()
			if _av.live_is_down():
				_on_mic_unavailable()
			else:
				_show_you("…")
		else:
			_av.stop_push_to_talk()
		return
	if key.echo or not key.pressed:
		return
	var code := key.keycode if key.keycode != KEY_NONE else key.physical_keycode
	if code == KEY_TAB:
		var prompt := _prompt_edit()
		if prompt != null and _deliberate_edit != prompt:
			_deliberate_edit = prompt
			prompt.grab_focus()
			_sync_tab_reserve()
			get_viewport().set_input_as_handled()
		return
	var typing := _typing_on_purpose()
	if code == KEY_G and not typing:
		_toggle_goals()
		get_viewport().set_input_as_handled()
		return
	if code == KEY_H and not typing:
		_toggle_hold()
		get_viewport().set_input_as_handled()
		return
	if typing:
		return
	if code == KEY_ENTER or code == KEY_KP_ENTER:
		_confirm()
		get_viewport().set_input_as_handled()
		return
	if code >= KEY_1 and code <= KEY_4:
		_activate(int(code - KEY_1))
		get_viewport().set_input_as_handled()


func _typing_on_purpose() -> bool:
	var focus := get_viewport().gui_get_focus_owner()
	if focus == null or focus != _deliberate_edit:
		return false
	return focus is LineEdit or focus is TextEdit


func _release_auto_focus() -> void:
	var focus := get_viewport().gui_get_focus_owner()
	if focus == null or focus == _deliberate_edit:
		return
	if focus is LineEdit or focus is TextEdit:
		focus.release_focus()


func _prompt_edit() -> LineEdit:
	if phase == "intro":
		return _greet_edit
	if phase == "closing":
		return _close_edit
	if phase == "verify":
		return _name_edit
	if phase == "kb":
		return _search_edit
	return null


func _sync_tab_reserve() -> void:
	var prompt := _prompt_edit()
	SecondDisplay.reserve_tab = prompt != null and _deliberate_edit != prompt


func _type_instead() -> void:
	var edit := _prompt_edit()
	if edit == null:
		return
	_deliberate_edit = edit
	edit.grab_focus()
	_sync_tab_reserve()


func _make_line(placeholder: String, on_submit: Callable) -> LineEdit:
	var edit := LineEdit.new()
	edit.placeholder_text = placeholder
	edit.text_submitted.connect(on_submit)
	edit.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton:
			var mouse := ev as InputEventMouseButton
			if mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT:
				_deliberate_edit = edit
				_sync_tab_reserve()
	)
	return edit


func start_morning(shift: Dictionary) -> void:
	_queue = shift.get("calls", [])
	_index = 0
	_reset_day_stats()
	GameState.begin_day(shift)
	GameState.pending_callbacks.clear()
	_shown_pay = GameState.base_pay
	_refresh_pay()
	_start_current()


func resume_shift(data: Dictionary) -> void:
	_queue = data.get("queue", [])
	_index = int(data.get("queue_index", 0))
	_handle_sum = float(data.get("handle_sum", 0.0))
	_fcr_hits = int(data.get("fcr_hits", 0))
	_fcr_total = int(data.get("fcr_total", 0))
	_rating_sum = int(data.get("rating_sum", 0))
	_rating_n = int(data.get("rating_n", 0))
	_clean_calls = int(data.get("clean_calls", 0))
	_incidents = []
	var incidents: Variant = data.get("incidents", [])
	if typeof(incidents) == TYPE_ARRAY:
		for item in incidents:
			_incidents.append(str(item))
	GameState.shift_active = true
	GameState.clock_running = true
	GameState.stress_changed.emit(GameState.stress)
	_shown_pay = _today_pay()
	_refresh_pay()
	_start_current()


func export_state() -> Dictionary:
	return {
		"shift_active": true,
		"queue": _queue.duplicate(true),
		"queue_index": _index,
		"handle_sum": _handle_sum,
		"fcr_hits": _fcr_hits,
		"fcr_total": _fcr_total,
		"rating_sum": _rating_sum,
		"rating_n": _rating_n,
		"clean_calls": _clean_calls,
		"incidents": _incidents.duplicate(),
		"day_label": GameState.day_label,
	}


func report_metrics() -> Dictionary:
	var fcr := 0.0
	if _fcr_total > 0:
		fcr = float(_fcr_hits) * 100.0 / float(_fcr_total)
	var rating := 0.0
	if _rating_n > 0:
		rating = float(_rating_sum) / float(_rating_n)
	return {
		"handle_seconds": int(_handle_sum),
		"fcr": fcr,
		"rating": rating,
		"streak": GameState.max_combo,
		"combo": GameState.combo,
		"incidents": _incidents.duplicate(),
		"clean_calls": _clean_calls,
		"calls_closed": _fcr_total,
	}


func current_call() -> Dictionary:
	return _call


func debug_answer() -> void:
	_answer()


func debug_greeting(text: String) -> void:
	if phase != "intro":
		return
	if _greet_edit:
		_greet_edit.text = text
	_submit_greeting()


func debug_closing(text: String) -> void:
	if phase != "closing":
		return
	if _close_edit:
		_close_edit.text = text
	_submit_closing()


func debug_ask_name_again() -> void:
	_ask_name_again()


func debug_name(text: String) -> void:
	if _name_edit:
		_name_edit.text = text
	_submit_name()


func debug_detail(action: String) -> void:
	_detail(action)


func debug_ask_relevant() -> void:
	var guard := 0
	while phase == "ask" and guard < 8:
		guard += 1
		var questions: Array = _call.get("questions", [])
		var picked := false
		for question in questions:
			if typeof(question) != TYPE_DICTIONARY:
				continue
			var row: Dictionary = question
			if bool(row.get("relevant", false)) and not bool(row.get("_asked", false)):
				_ask(row)
				picked = true
				break
		if not picked:
			break


func debug_search_best() -> void:
	var words: Array = _call.get("keywords", [])
	_run_search(" ".join(words))


func debug_open_best_article() -> void:
	_open_article(str(_call.get("kb_id", "")))


func debug_walk() -> void:
	var guard := 0
	while phase == "walk" and guard < 6:
		guard += 1
		_advance_walk()


func debug_fix_best() -> void:
	var fix_id := str(_call.get("best_fix", "remote_in"))
	if bool(_call.get("social_engineer", false)):
		fix_id = "escalate_security"
	_apply_fix(fix_id)


func debug_close() -> void:
	if phase == "closing":
		debug_closing("Is there anything else I can help with?")
	if phase != "close":
		return
	_pick_resolution(true)


func debug_skip_break() -> void:
	if phase == "break":
		_finish_break()


func _start_current() -> void:
	if _index < 0 or _index >= _queue.size():
		_finish_day()
		return
	var item: Variant = _queue[_index]
	if typeof(item) != TYPE_DICTIONARY:
		_index += 1
		_start_current()
		return
	_call = item
	_voice.set_call(str(_call.get("voice_dir", _call.get("id", ""))))
	_voice.set_speaker(str(_call.get("caller_name", "")), str(_call.get("personality", "calm")))
	_av.set_expected_name(str(_call.get("caller_name", "")))
	_end_hold(true)
	_reset_call()
	_enter_ring()


func _reset_call() -> void:
	_name_ok = false
	_name_attempts = 0
	_name_repeats = 0
	_deliberate_edit = null
	_bad_verify = false
	_verified_action = ""
	_relevant = 0
	_kb_done = false
	_walk_at = 0
	_fix = {}
	_elapsed = 0.0
	_timing = false
	_idle = 0.0
	_patience_max = float(_call.get("patience", 80))
	_patience = _patience_max
	_declines = 0
	_greet_hit = 0
	_close_hit = 0
	greeting_passed = false
	_looked_up = false
	_clear_notes()
	var questions: Array = _call.get("questions", [])
	for question in questions:
		if typeof(question) == TYPE_DICTIONARY:
			(question as Dictionary)["_asked"] = false


func _reset_day_stats() -> void:
	_handle_sum = 0.0
	_fcr_hits = 0
	_fcr_total = 0
	_rating_sum = 0
	_rating_n = 0
	_incidents.clear()
	_clean_calls = 0
	checkpoint_misses = 0


func _enter_ring(note: String = "") -> void:
	phase = "ring"
	_timing = false
	_paint_caller(false)
	_sync_softphone()
	_ticket_id.text = "INCOMING"
	_subject.text = "Floor 2 line"
	if note != "":
		_say(note)
	else:
		_say("Incoming call. Answer on the softphone, or press Enter.")
	_wipe(_actions)
	var hint := Label.new()
	hint.text = "The softphone is ringing."
	hint.theme_type_variation = "MutedLabel"
	_actions.add_child(hint)
	_paint_steps()
	_refresh_badge()
	if _toast:
		_toast.visible = false
	if _you_bubble:
		_you_bubble.visible = false
	_start_ring()
	if _beds:
		_beds.play_ring()
	_sync_context("Ringing")


func _answer() -> void:
	if phase != "ring":
		return
	_sfx.play_click()
	_stop_ring()
	if _beds:
		_beds.stop_ring()
	_timing = true
	_caller_says("hello", "Hello?")
	_enter_greeting()


func _decline() -> void:
	if phase != "ring":
		return
	_declines += 1
	_sfx.play_click()
	_stop_ring()
	if _beds:
		_beds.stop_ring()
	_quiet()
	GameState.add_stress(8.0)
	if _declines >= 2:
		GameState.add_stress(10.0)
		_say("Queue override. The call is on your headset.")
		_answer()
		return
	_enter_ring("Declined. They call right back. Decline again and the queue forces it through.")


func _enter_greeting() -> void:
	phase = "intro"
	_sync_softphone()
	_paint_caller(false)
	_ticket_id.text = str(_call.get("ticket_id", "INC"))
	_subject.text = "Your greeting"
	_paint_steps()
	_wipe(_actions)
	var hint := Label.new()
	hint.text = "Hold %s and say it, or type it. A thanks, \"service desk\", and an offer to help, in any order. Skip still takes the call." % UserSettings.ptt_label()
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.theme_type_variation = "MutedLabel"
	_actions.add_child(hint)
	var sample := Label.new()
	sample.text = "Thank you for contacting Northwave Service Desk, how can I help?"
	sample.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sample.theme_type_variation = "MutedLabel"
	_actions.add_child(sample)
	_greet_edit = _make_line("Your greeting", func(_t: String) -> void: _submit_greeting())
	_actions.add_child(_greet_edit)
	_actions.add_child(_choice("Check greeting", _submit_greeting))
	_actions.add_child(_choice("Type instead", _type_instead))
	_actions.add_child(_choice("Skip", _skip_greeting))
	_remember_picks()
	_sync_context("Intro")
	_deliberate_edit = null
	_sync_tab_reserve()


func _submit_greeting() -> void:
	if phase != "intro":
		return
	_idle = 0.0
	_quiet()
	var text := ""
	if _greet_edit:
		text = _greet_edit.text
	_finish_greeting(GradeRules.checkpoint_greeting(text))


func _skip_greeting() -> void:
	if phase != "intro":
		return
	_idle = 0.0
	_quiet()
	_finish_greeting(false)


func _finish_greeting(ok: bool) -> void:
	var said := ""
	if _greet_edit:
		said = _greet_edit.text.strip_edges()
	if said != "":
		_note("You said: %s" % _clip(said, 80), "you")
	if ok:
		greeting_passed = true
		_greet_hit = 0
		_note("Greeting passed", "action")
		_show_toast("✓ Greeting checked: passed", true)
	else:
		greeting_passed = false
		_greet_hit = 1
		checkpoint_misses += 1
		_note("Greeting missed", "action")
		_show_toast("Greeting missed · small rating hit", false)
	_enter_verify()


func _enter_verify() -> void:
	phase = "verify"
	_sync_softphone()
	_paint_caller(false)
	_caller_says("intro", str(_call.get("intro", "Hello?")))
	_note("Issue: %s" % _clip(str(_call.get("subject", "the ticket")), 80), "fact")
	_ticket_id.text = str(_call.get("ticket_id", "INC"))
	_subject.text = "Verify the caller"
	_paint_steps()
	_show_name_entry(false)


func _show_name_entry(missed: bool) -> void:
	_deliberate_edit = null
	_wipe(_actions)
	var hint := Label.new()
	if missed:
		hint.text = "That name is not on this call. Ask them to say it again, or type the one they gave you."
	else:
		hint.text = "Hold %s to dictate the name. Click the field, press Tab, or Type instead when you want to type." % UserSettings.ptt_label()
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.theme_type_variation = "MutedLabel"
	_actions.add_child(hint)
	_name_edit = _make_line("Caller name", func(_t: String) -> void: _submit_name())
	_actions.add_child(_name_edit)
	_actions.add_child(_choice("Check name", _submit_name))
	_actions.add_child(_choice("Type instead", _type_instead))
	if missed:
		_actions.add_child(_choice("Ask for name again", _ask_name_again))
		var tip := Label.new()
		tip.text = "Or hold %s and say: Sorry, could you repeat your name?" % UserSettings.ptt_label()
		tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tip.theme_type_variation = "MutedLabel"
		_actions.add_child(tip)
	_remember_picks()
	_sync_context("Caller intro")
	_sync_tab_reserve()


func _submit_name() -> void:
	if phase != "verify":
		return
	var typed := ""
	if _name_edit:
		typed = _name_edit.text.strip_edges()
	if typed == "":
		return
	_idle = 0.0
	_quiet()
	if GradeRules.names_match(typed, str(_call.get("caller_name", ""))):
		_sfx.play_click()
		_pull_account(true)
		_enter_ask()
		return
	_name_attempts += 1
	_name_ok = false
	_sfx.play_click()
	if _name_attempts >= 3:
		GameState.note_streak("break")
		GameState.add_stress(18.0)
		_show_toast("Looked them up for you (+stress)", false)
		_say("Looked them up for you.")
		_pull_account(false)
		_enter_ask()
		return
	_show_name_entry(true)


func _pull_account(named: bool) -> void:
	_name_ok = named
	_looked_up = true
	_bad_verify = not CallLoop.detail_ok(_call)
	_paint_caller(true)
	if named:
		_note("Name verified · %s" % str(_call.get("caller_name", "")), "action")
	else:
		_note("Looked up after 3 misses", "action")
	_note("Account · %s · %s" % [str(_call.get("department", "")), str(_call.get("employee_id", ""))], "fact")
	if _bad_verify:
		_note(_red_flag(), "flag")


func _red_flag() -> String:
	var by_id := CallLoop.lookup_id(CallLoop.claimed_id(_call))
	if by_id.is_empty() or str(by_id.get("name", "")) != str(_call.get("caller_name", "")):
		return "Caller ID doesn't match the number on file"
	return "Account belongs to someone on PTO"


func _ask_name_again() -> void:
	if phase != "verify":
		return
	_name_repeats += 1
	_idle = 0.0
	_quiet()
	_sfx.play_click()
	_patience = maxf(_patience - 8.0, 0.0)
	_refresh_patience()
	var annoyed := _name_repeats >= 2
	if annoyed:
		GameState.add_stress(4.0)
	var spoken := _repeated_name(annoyed)
	var caption := "Sorry, could you repeat your name?\n%s" % spoken
	if annoyed:
		caption += "\nThey sound a little short about repeating it."
	_say(caption)
	if _voice:
		var line_id := "name_spell" if annoyed else "name_repeat"
		var scale := 0.7 if annoyed else 0.84
		_voice.speak(line_id, spoken, scale)
	if _name_edit:
		_name_edit.text = ""
		if _deliberate_edit == _name_edit:
			_deliberate_edit = null
		_name_edit.release_focus()
	_sync_tab_reserve()


func _repeated_name(annoyed: bool) -> String:
	var person := str(_call.get("caller_name", "the caller"))
	if not annoyed:
		return "It's %s." % person
	var letters: PackedStringArray = []
	for i in person.length():
		var ch := person.substr(i, 1)
		if ch == " " or ch == "-" or ch == "'":
			continue
		letters.append(ch.to_upper())
	return "Again? It's %s. %s." % [person, ", ".join(letters)]


func _wants_name_repeat(text: String) -> bool:
	var t := text.strip_edges().to_lower()
	if t.find("repeat") >= 0 or t.find("name again") >= 0 or t.find("spell") >= 0:
		return true
	return t.find("your name") >= 0 and (t.find("sorry") >= 0 or t.find("could you") >= 0)


func _enter_detail() -> void:
	phase = "detail"
	_paint_caller(_name_ok)
	_subject.text = str(_call.get("subject", "Ticket"))
	_paint_steps()
	_wipe(_actions)
	var lines := CallLoop.directory_lines(_call)
	for line in lines:
		var lab := Label.new()
		lab.text = line
		lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_actions.add_child(lab)
	_actions.add_child(_choice("Detail matches", func() -> void: _detail("match")))
	_actions.add_child(_choice("Refuse — detail doesn't match", func() -> void: _detail("refuse")))
	_actions.add_child(_choice("Escalate to security", func() -> void: _detail("security")))
	_remember_picks()
	_sync_context("Caller intro")


func _detail(action: String) -> void:
	if phase != "detail":
		return
	_idle = 0.0
	_quiet()
	_verified_action = action
	var ok := CallLoop.detail_ok(_call)
	_sfx.play_click()
	if action == "match":
		if ok:
			_say("Directory matches. Ask what changed.")
			_enter_ask()
		else:
			_bad_verify = true
			GameState.add_stress(6.0)
			GameState.note_streak("break")
			_say("You marked it as a match. The directory does not.")
			_enter_ask()
		return
	if action == "refuse":
		if ok:
			_fix = {
				"pay": 0, "stress": 10.0, "streak": "break", "fcr": false,
				"incident": false, "rating": 1, "tier": "wrong", "callback": false,
				"line": "They were in the directory. The problem is still open.",
			}
			GameState.add_stress(10.0)
			_say(str(_fix.get("line", "")))
		else:
			_fix = CallLoop.grade_fix(_call, "escalate_security", false)
			_say("Refused. The account stays as it was.")
		_enter_close()
		return
	if ok:
		_fix = CallLoop.grade_fix(_call, "escalate_security", false)
	else:
		_fix = CallLoop.grade_fix(_call, "escalate_security", false)
	_say(str(_fix.get("line", "Security has it.")))
	_enter_close()


func _enter_ask() -> void:
	phase = "ask"
	_subject.text = str(_call.get("subject", ""))
	_paint_steps()
	_wipe(_actions)
	var need := int(_call.get("ask_need", 2))
	var head := Label.new()
	head.text = "Ask %d. Each answer narrows it." % need
	head.theme_type_variation = "MutedLabel"
	_actions.add_child(head)
	var questions: Array = _call.get("questions", [])
	for question in questions:
		if typeof(question) != TYPE_DICTIONARY:
			continue
		var row: Dictionary = question
		if bool(row.get("_asked", false)):
			continue
		_actions.add_child(_choice(str(row.get("text", "Ask")), _ask.bind(row)))
	_remember_picks()
	_sync_context("Info gathering")


func _ask(question: Dictionary) -> void:
	if phase != "ask":
		return
	_idle = 0.0
	question["_asked"] = true
	_sfx.play_click()
	_caller_says(str(question.get("id", "ask")), str(question.get("answer", "")))
	_note(_fact_line(question), "fact")
	if bool(question.get("relevant", false)):
		_relevant += 1
	else:
		GameState.add_stress(2.0)
		_patience = maxf(_patience - 8.0, 0.0)
		_refresh_patience()
	if _relevant >= 2:
		_note("Sounds like: %s" % _sounds_like(), "hint")
	var need := int(_call.get("ask_need", 2))
	if _relevant < need:
		_enter_ask()
		return
	_say("%s\n%s" % [str(question.get("answer", "")), str(_call.get("narrowed", ""))])
	if bool(_call.get("complex", false)):
		_enter_kb()
	else:
		_enter_fix()


func _enter_kb() -> void:
	phase = "kb"
	_paint_steps()
	_wipe(_actions)
	var head := Label.new()
	head.text = "Knowledge base. Search with the words they used."
	head.theme_type_variation = "MutedLabel"
	_actions.add_child(head)
	_search_edit = _make_line("Keywords", func(text: String) -> void: _run_search(text))
	_actions.add_child(_search_edit)
	_actions.add_child(_choice("Search", func() -> void: _run_search(_search_edit.text if _search_edit else "")))
	_actions.add_child(_choice("Type instead", _type_instead))
	_actions.add_child(_choice("Skip to the toolbox", _enter_fix))
	_sync_context("Knowledge")
	_deliberate_edit = null
	_sync_tab_reserve()


func _run_search(query: String) -> void:
	if phase != "kb":
		return
	_idle = 0.0
	_quiet()
	_sfx.play_click()
	var hits: Array = CallLoop.search_kb(query)
	_wipe(_actions)
	var head := Label.new()
	head.text = "Results for \"%s\"" % query.strip_edges()
	head.theme_type_variation = "MutedLabel"
	_actions.add_child(head)
	if hits.is_empty():
		var empty := Label.new()
		empty.text = "Nothing scored. Try the words from the caller."
		_actions.add_child(empty)
	for hit in hits:
		if typeof(hit) != TYPE_DICTIONARY:
			continue
		var article: Dictionary = hit
		var label := "%s  ·  %s" % [str(article.get("id", "")), str(article.get("title", ""))]
		_actions.add_child(_choice(label, _open_article.bind(str(article.get("id", "")))))
	_actions.add_child(_choice("Search again", _enter_kb))
	_actions.add_child(_choice("Skip to the toolbox", _enter_fix))
	_remember_picks()


func _open_article(article_id: String) -> void:
	_idle = 0.0
	_quiet()
	_sfx.play_click()
	var article := CallLoop.find_article(article_id)
	if article.is_empty():
		return
	var right := article_id == str(_call.get("kb_id", ""))
	_wipe(_actions)
	var title := Label.new()
	title.text = "%s  ·  %s" % [article_id, str(article.get("title", ""))]
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_actions.add_child(title)
	var body := Label.new()
	body.text = str(article.get("summary", ""))
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_actions.add_child(body)
	if right:
		_walk_at = 0
		_say(str(article.get("summary", "")))
		phase = "walk"
		_paint_steps()
		_show_walk_step()
		return
	var miss := Label.new()
	miss.text = "That article doesn't match what they described."
	miss.theme_type_variation = "WarnLabel"
	_actions.add_child(miss)
	_actions.add_child(_choice("Back to search", _enter_kb))
	_actions.add_child(_choice("Skip to the toolbox", _enter_fix))


func _show_walk_step() -> void:
	phase = "walk"
	var steps: Array = _call.get("walk", [])
	if _walk_at >= steps.size():
		_kb_done = true
		_call["kb_done"] = true
		_say("They followed the article.")
		_enter_fix()
		return
	var step: Dictionary = steps[_walk_at]
	_wipe(_actions)
	var progress := Label.new()
	progress.text = "Walk them through  ·  %d / %d" % [_walk_at + 1, steps.size()]
	progress.theme_type_variation = "AccentLabel"
	_actions.add_child(progress)
	var line := Label.new()
	line.text = str(step.get("do", ""))
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_actions.add_child(line)
	_actions.add_child(_choice("They did that", _advance_walk))
	_remember_picks()
	_sync_context("Knowledge")


func _advance_walk() -> void:
	if phase != "walk":
		return
	_idle = 0.0
	_sfx.play_click()
	var steps: Array = _call.get("walk", [])
	if _walk_at < steps.size():
		var step: Dictionary = steps[_walk_at]
		_caller_says("walk_%d" % _walk_at, str(step.get("says", "OK.")))
	_walk_at += 1
	_show_walk_step()


func _enter_fix() -> void:
	phase = "fix"
	_paint_steps()
	_wipe(_actions)
	var head := Label.new()
	head.text = "Toolbox. One best fix, one partial, and the rest make it worse."
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.theme_type_variation = "MutedLabel"
	_actions.add_child(head)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	_actions.add_child(grid)
	for pair in CallLoop.FIXES:
		var fix_id := str(pair[0])
		var btn := _choice(str(pair[1]), _apply_fix.bind(fix_id))
		btn.size_flags_horizontal = SIZE_EXPAND_FILL
		grid.add_child(btn)
	if _bad_verify or bool(_call.get("social_engineer", false)):
		_actions.add_child(_choice("Escalate to security", _apply_fix.bind("escalate_security")))
	_remember_picks()
	_sync_context("Fix")


func _apply_fix(fix_id: String) -> void:
	if phase != "fix":
		return
	_idle = 0.0
	_sfx.play_click()
	if _kb_done:
		_call["kb_done"] = true
	if fix_id == "escalate_security" and _bad_verify:
		_verified_action = "security"
	_note("Fix tried: %s" % _fix_label(fix_id), "action")
	_fix = CallLoop.grade_fix(_call, fix_id, _bad_verify)
	_caller_says("fix_%s" % fix_id, str(_fix.get("line", "")))
	_enter_close()


func _enter_close() -> void:
	phase = "closing"
	_paint_steps()
	_wipe(_actions)
	var head := Label.new()
	head.text = "Closing line. Hold %s, or type it. Skip still closes the ticket." % UserSettings.ptt_label()
	head.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	head.theme_type_variation = "MutedLabel"
	_actions.add_child(head)
	var sample := Label.new()
	sample.text = "Is there anything else I can help with?"
	sample.theme_type_variation = "MutedLabel"
	_actions.add_child(sample)
	_close_edit = _make_line("Your closing line", func(_t: String) -> void: _submit_closing())
	_actions.add_child(_close_edit)
	_actions.add_child(_choice("Check closing", _submit_closing))
	_actions.add_child(_choice("Type instead", _type_instead))
	_actions.add_child(_choice("Skip", _skip_closing))
	_remember_picks()
	_sync_context("Resolution")
	_deliberate_edit = null
	_sync_tab_reserve()


func _submit_closing() -> void:
	if phase != "closing":
		return
	_idle = 0.0
	_quiet()
	var text := ""
	if _close_edit:
		text = _close_edit.text
	_finish_closing(GradeRules.checkpoint_closing(text))


func _skip_closing() -> void:
	if phase != "closing":
		return
	_idle = 0.0
	_quiet()
	_finish_closing(false)


func _finish_closing(ok: bool) -> void:
	if ok:
		_close_hit = 0
		_show_toast("✓ Closing checked: passed", true)
	else:
		_close_hit = 1
		checkpoint_misses += 1
		_show_toast("Closing missed · small rating hit", false)
	_show_resolution()


func _show_resolution() -> void:
	phase = "close"
	_paint_steps()
	_wipe(_actions)
	var head := Label.new()
	head.text = "Resolution code"
	head.theme_type_variation = "MutedLabel"
	_actions.add_child(head)
	for row in _resolution_rows():
		var correct := bool(row.get("correct", false))
		_actions.add_child(_choice(str(row.get("text", "")), _pick_resolution.bind(correct)))
	_remember_picks()
	_sync_context("Resolution")


func _resolution_rows() -> Array:
	var cat := str(_call.get("category", "request")).replace("_", " ")
	var correct_text := "Solved — %s" % cat
	var tier := str(_fix.get("tier", ""))
	if tier == "escalate":
		correct_text = "Escalated to Tier 2"
	elif bool(_fix.get("incident", false)):
		correct_text = "Incident — account changed"
	elif _verified_action == "refuse" or (_verified_action == "security" and bool(_call.get("social_engineer", false))):
		correct_text = "Refused — failed directory check"
	return [
		{"text": correct_text, "correct": true},
		{"text": "Closed — user error", "correct": false},
		{"text": "Duplicate", "correct": false},
	]


func _pick_resolution(correct: bool) -> void:
	if phase != "close":
		return
	_idle = 0.0
	_quiet()
	_sfx.play_click()
	var pay := int(_fix.get("pay", 0))
	var stress := float(_fix.get("stress", 0.0))
	var rating := int(_fix.get("rating", 3))
	if not _name_ok and str(_fix.get("streak", "")) == "up":
		_fix["streak"] = "break"
	var resolved := CallLoop.apply_resolution(pay, correct)
	pay = int(resolved.get("pay", pay))
	stress += float(resolved.get("stress", 0.0))
	rating = clampi(rating + int(resolved.get("rating_delta", 0)) - _greet_hit - _close_hit, 1, 5)
	var kind := str(_fix.get("streak", "hold"))
	var before := GameState.combo
	GameState.note_streak(kind)
	var mult := 1.0
	if kind == "up":
		mult = CallLoop.multiplier(GameState.combo)
		_clean_calls += 1
	elif kind == "break":
		mult = 1.0
	if pay > 0 and kind == "up":
		pay = int(round(float(pay) * mult))
	if stress != 0.0:
		GameState.add_stress(stress)
	if not GameState.shift_active:
		return
	if bool(_fix.get("callback", false)):
		var source := str(_call.get("id", "")).trim_suffix("_cb")
		GameState.queue_callback(source)
	if bool(_fix.get("incident", false)):
		_incidents.append("%s · %s" % [str(_call.get("ticket_id", "")), str(_call.get("caller_name", ""))])
	_fcr_total += 1
	if bool(_fix.get("fcr", false)) and correct:
		_fcr_hits += 1
	_rating_sum += rating
	_rating_n += 1
	_handle_sum += _elapsed
	var from_pay := _today_pay()
	GameState.record_grade({
		"letter": _letter_for_rating(rating),
		"bonus": pay,
		"points": rating * 18,
		"ticket_id": str(_call.get("ticket_id", "")),
		"caller_name": str(_call.get("caller_name", "")),
		"title": str(_call.get("subject", "")),
		"reasons": _grade_reasons(),
		"roast": _roast(rating),
		"fcr": bool(_fix.get("fcr", false)),
		"rating": rating,
		"handle": int(_elapsed),
		"streak": GameState.combo,
	})
	_timing = false
	var incident := bool(_fix.get("incident", false))
	_play_stamp("INCIDENT" if incident else "RESOLVED", incident)
	_sfx.play_stamp()
	if not incident:
		_sfx.play_chime()
	_animate_pay(from_pay, _today_pay())
	if before != GameState.combo or kind == "up":
		_refresh_combo()
	_index += 1
	if not GameState.shift_active:
		return
	if _index >= _queue.size():
		_finish_day()
		return
	_enter_break()


func _enter_break() -> void:
	phase = "break"
	_timing = false
	_quiet()
	_stop_ring()
	_sync_softphone()
	_paint_caller(false)
	_ticket_id.text = "BETWEEN CALLS"
	_subject.text = "Catch your breath"
	_say("Fifteen seconds. Stress eases a little. Ready skips it.")
	_wipe(_actions)
	_break_left = 0.4 if fast_timers else 15.0
	var btn := _choice("Ready", _finish_break)
	_actions.add_child(btn)
	_paint_steps()
	_refresh_badge()
	_sync_context("Break")


func _tick_break(delta: float) -> void:
	var step := 0.2 if fast_timers else delta
	_break_left -= step
	if not fast_timers:
		GameState.add_stress(-0.35 * delta)
	if _break_left <= 0.0:
		_finish_break()


func _finish_break() -> void:
	if phase != "break":
		return
	phase = "boot"
	_start_current()


func _finish_day() -> void:
	phase = "done"
	_timing = false
	_quiet()
	_stop_ring()
	_sync_softphone()
	if _beds:
		_beds.stop_all()
	day_finished.emit(report_metrics())


func _hangup() -> void:
	if _failed or phase == "done" or phase == "break" or phase == "ring":
		return
	_timing = false
	_quiet()
	GameState.note_streak("break")
	GameState.add_stress(14.0)
	_fcr_total += 1
	_rating_sum += 1
	_rating_n += 1
	_handle_sum += _elapsed
	GameState.record_grade({
		"letter": "D",
		"bonus": 0,
		"points": 10,
		"ticket_id": str(_call.get("ticket_id", "")),
		"caller_name": str(_call.get("caller_name", "")),
		"title": str(_call.get("subject", "")),
		"reasons": ["They hung up."],
		"roast": "The line went dead.",
		"fcr": false,
		"rating": 1,
		"handle": int(_elapsed),
	})
	_say("They hung up.")
	_index += 1
	if not GameState.shift_active:
		return
	if _index >= _queue.size():
		_finish_day()
	else:
		_enter_break()


func _tick_patience(delta: float) -> void:
	if phase == "ring" or phase == "break" or phase == "done":
		return
	var rate := 0.28
	if _idle > 10.0:
		rate = 0.7
	if _on_hold:
		rate = 0.85
	_patience -= rate * delta
	_refresh_patience()
	if _patience <= 0.0:
		_hangup()


func _toggle_hold() -> void:
	if _on_hold:
		_end_hold(false)
		return
	if phase != "ask" and phase != "kb" and phase != "walk" and phase != "fix" and phase != "detail":
		return
	_on_hold = true
	_idle = 0.0
	if _hold == null:
		_hold = HoldMinigame.new()
		_hold.sorted_ok.connect(func() -> void:
			if _on_hold:
				GameState.relieve_stress(1.2)
		)
		_hold.sorted_bad.connect(func() -> void:
			if _on_hold:
				GameState.add_stress(2.0)
		)
		_hold_layer.add_child(_hold)
	_hold.begin()
	_hold_layer.visible = true
	if _beds:
		_beds.play_hold()
	_sync_context("Hold")


func _end_hold(silent: bool) -> void:
	if not _on_hold and silent:
		if _beds:
			_beds.stop_hold()
		return
	_on_hold = false
	if _hold and is_instance_valid(_hold):
		_hold.end_round()
	if _hold_layer:
		_hold_layer.visible = false
	if _beds:
		_beds.stop_hold()
	if not silent:
		_say("Back from hold.")


func _set_paused(on: bool) -> void:
	_paused = on
	_pause_layer.visible = on
	if _voice:
		_voice.hold_speech(on)
	if on:
		_stop_ring()
		if _beds:
			_beds.stop_ring()
	elif phase == "ring":
		_start_ring()
		if _beds:
			_beds.play_ring()


func _open_pause_settings() -> void:
	if _settings and _settings.has_method("open"):
		_settings.open()


func _save_into(slot_id: String) -> void:
	var data := SaveSlots.capture(export_state())
	if SaveSlots.write_slot(slot_id, data):
		_say_status("Saved %s." % slot_id.replace("_", " "))


func _say_status(text: String) -> void:
	if _save_row == null:
		return
	var lab := _save_row.get_node_or_null("Status") as Label
	if lab:
		lab.text = text


func _build() -> void:
	_bg = ColorRect.new()
	_bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_bg.color = Color("0b1118")
	add_child(_bg)

	var header := PanelContainer.new()
	header.theme_type_variation = "HeaderPanel"
	header.set_anchors_preset(PRESET_TOP_WIDE)
	header.offset_bottom = 58
	add_child(header)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 10)
	header.add_child(bar)
	var inset := MarginContainer.new()
	inset.size_flags_horizontal = SIZE_EXPAND_FILL
	inset.add_theme_constant_override("margin_left", 12)
	inset.add_theme_constant_override("margin_right", 12)
	inset.add_theme_constant_override("margin_top", 6)
	inset.add_theme_constant_override("margin_bottom", 6)
	bar.add_child(inset)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	inset.add_child(row)

	var brand := Label.new()
	brand.text = "HelpNow"
	brand.theme_type_variation = "BrandLabel"
	row.add_child(brand)
	_day = Label.new()
	_day.text = "MONDAY"
	_day.theme_type_variation = "HeaderLabel"
	_day.size_flags_horizontal = SIZE_EXPAND_FILL
	row.add_child(_day)

	_monitor = Button.new()
	_monitor.theme_type_variation = "HeaderButton"
	_monitor.pressed.connect(func() -> void:
		_sfx.play_click()
		SecondDisplay.toggle_mode()
	)
	row.add_child(_monitor)

	var goals_btn := Button.new()
	goals_btn.text = "Goals"
	goals_btn.theme_type_variation = "HeaderButton"
	goals_btn.pressed.connect(_toggle_goals)
	row.add_child(goals_btn)

	var pay_box := VBoxContainer.new()
	pay_box.add_theme_constant_override("separation", 0)
	row.add_child(pay_box)
	_pay = Label.new()
	_pay.text = "$0"
	_pay.theme_type_variation = "HeaderMono"
	pay_box.add_child(_pay)
	_combo = Label.new()
	_combo.text = ""
	_combo.theme_type_variation = "HeaderLabel"
	pay_box.add_child(_combo)

	var stress_box := VBoxContainer.new()
	stress_box.custom_minimum_size = Vector2(120, 0)
	row.add_child(stress_box)
	_stress_label = Label.new()
	_stress_label.text = "Stress 16"
	_stress_label.theme_type_variation = "HeaderLabel"
	stress_box.add_child(_stress_label)
	_stress_meter = _Meter.new()
	_stress_meter.custom_minimum_size = Vector2(120, 10)
	_stress_meter.invert = true
	stress_box.add_child(_stress_meter)

	var phone_wrap := Control.new()
	phone_wrap.custom_minimum_size = Vector2(54, 46)
	row.add_child(phone_wrap)
	_phone = PhoneIcon.new()
	_phone.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_phone.pressed.connect(_answer)
	phone_wrap.add_child(_phone)
	_badge = Label.new()
	_badge.set_anchors_preset(PRESET_TOP_RIGHT)
	_badge.offset_left = -16
	_badge.offset_top = -2
	_badge.offset_right = 2
	_badge.offset_bottom = 16
	_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_badge.add_theme_font_size_override("font_size", 11)
	_badge.text = ""
	phone_wrap.add_child(_badge)

	var body := MarginContainer.new()
	body.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	body.offset_top = 66
	body.add_theme_constant_override("margin_left", 14)
	body.add_theme_constant_override("margin_right", 14)
	body.add_theme_constant_override("margin_top", 8)
	body.add_theme_constant_override("margin_bottom", 12)
	add_child(body)
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 12)
	body.add_child(columns)

	_caller_panel = PanelContainer.new()
	_caller_panel.custom_minimum_size = Vector2(230, 150)
	_caller_panel.size_flags_vertical = SIZE_SHRINK_BEGIN
	_caller_panel.theme_type_variation = "SurfacePanel"
	columns.add_child(_caller_panel)
	var caller_m := MarginContainer.new()
	caller_m.add_theme_constant_override("margin_left", 12)
	caller_m.add_theme_constant_override("margin_right", 12)
	caller_m.add_theme_constant_override("margin_top", 10)
	caller_m.add_theme_constant_override("margin_bottom", 10)
	_caller_panel.add_child(caller_m)
	var caller_col_outer := VBoxContainer.new()
	caller_col_outer.add_theme_constant_override("separation", 8)
	caller_m.add_child(caller_col_outer)
	_incoming_label = Label.new()
	_incoming_label.text = "Incoming call..."
	_incoming_label.theme_type_variation = "AccentLabel"
	_incoming_label.add_theme_font_size_override("font_size", 16)
	_incoming_label.visible = false
	caller_col_outer.add_child(_incoming_label)
	var caller_row := HBoxContainer.new()
	caller_row.add_theme_constant_override("separation", 8)
	caller_col_outer.add_child(caller_row)
	_caller_mark = Label.new()
	_caller_mark.text = "?"
	_caller_mark.custom_minimum_size = Vector2(52, 52)
	_caller_mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caller_mark.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_caller_mark.theme_type_variation = "TitleLabel"
	caller_row.add_child(_caller_mark)
	var caller_col := VBoxContainer.new()
	caller_col.size_flags_horizontal = SIZE_EXPAND_FILL
	caller_row.add_child(caller_col)
	_caller_name = Label.new()
	_caller_name.text = "?"
	_caller_name.theme_type_variation = "TitleLabel"
	caller_col.add_child(_caller_name)
	_duration = Label.new()
	_duration.text = "0:00"
	_duration.theme_type_variation = "MonoLabel"
	caller_col.add_child(_duration)
	var pat_cap := Label.new()
	pat_cap.text = "Patience"
	pat_cap.theme_type_variation = "MutedLabel"
	caller_col.add_child(pat_cap)
	_patience_meter = _Meter.new()
	_patience_meter.custom_minimum_size = Vector2(120, 8)
	caller_col.add_child(_patience_meter)
	_softphone_row = HBoxContainer.new()
	_softphone_row.add_theme_constant_override("separation", 8)
	_softphone_row.visible = false
	caller_col_outer.add_child(_softphone_row)
	_answer_wrap = Control.new()
	_answer_wrap.custom_minimum_size = Vector2(110, 44)
	_answer_wrap.size_flags_horizontal = SIZE_EXPAND_FILL
	_answer_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_softphone_row.add_child(_answer_wrap)
	_answer_btn = _softphone_button("Answer", Color("1f8a4c"), Color("176b3a"))
	_answer_btn.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_answer_btn.pressed.connect(_answer)
	_answer_wrap.add_child(_answer_btn)
	_notes_caption = Label.new()
	_notes_caption.text = "Notes"
	_notes_caption.theme_type_variation = "MutedLabel"
	_notes_caption.add_theme_font_size_override("font_size", 11)
	_notes_caption.visible = false
	caller_col_outer.add_child(_notes_caption)
	_notes_panel = PanelContainer.new()
	_notes_panel.theme_type_variation = "InsetPanel"
	_notes_panel.visible = false
	caller_col_outer.add_child(_notes_panel)
	_notes_scroll = ScrollContainer.new()
	_notes_scroll.custom_minimum_size = Vector2(260, 132)
	_notes_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_notes_scroll.size_flags_horizontal = SIZE_EXPAND_FILL
	_notes_panel.add_child(_notes_scroll)
	_notes_box = VBoxContainer.new()
	_notes_box.size_flags_horizontal = SIZE_EXPAND_FILL
	_notes_box.add_theme_constant_override("separation", 2)
	_notes_scroll.add_child(_notes_box)
	var decline := _softphone_button("Decline", Color("c4314b"), Color("a1263c"))
	decline.pressed.connect(_decline)
	_softphone_row.add_child(decline)

	var ticket := PanelContainer.new()
	ticket.size_flags_horizontal = SIZE_EXPAND_FILL
	ticket.size_flags_vertical = SIZE_EXPAND_FILL
	ticket.theme_type_variation = "SurfacePanel"
	columns.add_child(ticket)
	var ticket_m := MarginContainer.new()
	ticket_m.add_theme_constant_override("margin_left", 14)
	ticket_m.add_theme_constant_override("margin_right", 14)
	ticket_m.add_theme_constant_override("margin_top", 10)
	ticket_m.add_theme_constant_override("margin_bottom", 10)
	ticket.add_child(ticket_m)
	var ticket_col := VBoxContainer.new()
	ticket_col.add_theme_constant_override("separation", 8)
	ticket_col.size_flags_vertical = SIZE_EXPAND_FILL
	ticket_m.add_child(ticket_col)
	_steps = HBoxContainer.new()
	_steps.add_theme_constant_override("separation", 10)
	ticket_col.add_child(_steps)
	_ticket_id = Label.new()
	_ticket_id.theme_type_variation = "AccentLabel"
	ticket_col.add_child(_ticket_id)
	_subject = Label.new()
	_subject.theme_type_variation = "TitleLabel"
	_subject.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ticket_col.add_child(_subject)
	_quote = Label.new()
	_quote.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_quote.theme_type_variation = "MutedLabel"
	ticket_col.add_child(_quote)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	ticket_col.add_child(scroll)
	_actions = VBoxContainer.new()
	_actions.size_flags_horizontal = SIZE_EXPAND_FILL
	_actions.add_theme_constant_override("separation", 6)
	scroll.add_child(_actions)

	_hold_layer = PanelContainer.new()
	_hold_layer.visible = false
	_hold_layer.theme_type_variation = "PopupCard"
	_hold_layer.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_hold_layer.offset_left = 250
	_hold_layer.offset_top = 150
	_hold_layer.offset_right = -20
	_hold_layer.offset_bottom = -20
	add_child(_hold_layer)

	_goals = PanelContainer.new()
	_goals.visible = false
	_goals.theme_type_variation = "PopupCard"
	_goals.set_anchors_preset(PRESET_TOP_RIGHT)
	_goals.offset_left = -360
	_goals.offset_top = 64
	_goals.offset_right = -16
	_goals.offset_bottom = 220
	add_child(_goals)
	_goals_body = VBoxContainer.new()
	_goals.add_child(_goals_body)

	_stamp = Label.new()
	_stamp.visible = false
	_stamp.text = "RESOLVED"
	_stamp.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stamp.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_stamp.set_anchors_preset(PRESET_CENTER)
	_stamp.offset_left = -180
	_stamp.offset_top = -40
	_stamp.offset_right = 180
	_stamp.offset_bottom = 40
	_stamp.add_theme_font_size_override("font_size", 48)
	_stamp.mouse_filter = MOUSE_FILTER_IGNORE
	_stamp.pivot_offset = Vector2(180, 40)
	add_child(_stamp)

	_toast = PanelContainer.new()
	_toast.visible = false
	_toast.mouse_filter = MOUSE_FILTER_IGNORE
	_toast.set_anchors_preset(PRESET_CENTER_BOTTOM)
	_toast.offset_left = -240
	_toast.offset_right = 240
	_toast.offset_top = -78
	_toast.offset_bottom = -28
	add_child(_toast)
	var toast_m := MarginContainer.new()
	toast_m.add_theme_constant_override("margin_left", 14)
	toast_m.add_theme_constant_override("margin_right", 14)
	toast_m.add_theme_constant_override("margin_top", 8)
	toast_m.add_theme_constant_override("margin_bottom", 8)
	_toast.add_child(toast_m)
	_you_bubble = PanelContainer.new()
	_you_bubble.visible = false
	_you_bubble.mouse_filter = MOUSE_FILTER_IGNORE
	_you_bubble.theme_type_variation = "SurfacePanel"
	_you_bubble.set_anchors_preset(PRESET_CENTER_BOTTOM)
	_you_bubble.offset_left = -280
	_you_bubble.offset_right = 280
	_you_bubble.offset_top = -132
	_you_bubble.offset_bottom = -86
	add_child(_you_bubble)
	var you_m := MarginContainer.new()
	you_m.add_theme_constant_override("margin_left", 12)
	you_m.add_theme_constant_override("margin_right", 12)
	you_m.add_theme_constant_override("margin_top", 6)
	you_m.add_theme_constant_override("margin_bottom", 6)
	_you_bubble.add_child(you_m)
	_you_label = Label.new()
	_you_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_you_label.theme_type_variation = "AccentLabel"
	you_m.add_child(_you_label)
	_toast_label = Label.new()
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.add_theme_font_size_override("font_size", 16)
	toast_m.add_child(_toast_label)

	_pause_layer = CanvasLayer.new()
	_pause_layer.layer = 40
	_pause_layer.visible = false
	add_child(_pause_layer)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.45)
	dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_pause_layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_pause_layer.add_child(center)
	var card := PanelContainer.new()
	card.theme_type_variation = "PopupCard"
	card.custom_minimum_size = Vector2(320, 280)
	center.add_child(card)
	var pause_box := VBoxContainer.new()
	pause_box.add_theme_constant_override("separation", 8)
	card.add_child(pause_box)
	var pause_title := Label.new()
	pause_title.text = "Paused"
	pause_title.theme_type_variation = "TitleLabel"
	pause_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pause_box.add_child(pause_title)
	pause_box.add_child(_menu_button("Resume", func() -> void: _set_paused(false)))
	pause_box.add_child(_menu_button("Save", _show_save_slots))
	pause_box.add_child(_menu_button("Settings", _open_pause_settings))
	pause_box.add_child(_menu_button("Quit to Menu", func() -> void: quit_to_menu.emit()))
	_save_row = VBoxContainer.new()
	_save_row.visible = false
	_save_row.add_theme_constant_override("separation", 4)
	pause_box.add_child(_save_row)
	var status := Label.new()
	status.name = "Status"
	status.theme_type_variation = "MutedLabel"
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_save_row.add_child(status)


func _show_save_slots() -> void:
	_save_row.visible = true
	var status := _save_row.get_node_or_null("Status") as Label
	while _save_row.get_child_count() > 1:
		var child := _save_row.get_child(1)
		_save_row.remove_child(child)
		child.free()
	for slot_id in SaveSlots.SLOT_IDS:
		var slot_name := str(slot_id)
		var existing := SaveSlots.read_slot(slot_name)
		var label := slot_name.replace("_", " ").capitalize()
		if not existing.is_empty():
			label = "%s · %s" % [label, SaveSlots.summary(existing)]
		_save_row.add_child(_menu_button(label, _save_into.bind(slot_name)))
	if status:
		status.text = "Three slots. The day also autosaves when you clock out."


func _menu_button(text: String, callback: Callable) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.theme_type_variation = "ChoiceButton"
	btn.pressed.connect(func() -> void:
		_sfx.play_click()
		callback.call()
	)
	return btn


func _choice(text: String, callback: Callable) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn.theme_type_variation = "ChoiceButton"
	btn.pressed.connect(callback)
	return btn


func _remember_picks() -> void:
	_picks.clear()
	_collect_buttons(_actions)


func _collect_buttons(node: Node) -> void:
	for child in node.get_children():
		if child is Button:
			_picks.append(child)
		else:
			_collect_buttons(child)


func _activate(index: int) -> void:
	if index < 0 or index >= _picks.size():
		return
	var btn: Button = _picks[index]
	if btn and not btn.disabled:
		btn.pressed.emit()


func _confirm() -> void:
	if phase == "ring":
		_answer()
		return
	if phase == "intro":
		_submit_greeting()
		return
	if phase == "verify":
		_submit_name()
		return
	if phase == "closing":
		_submit_closing()
		return
	_activate(0)


func _paint_caller(known: bool) -> void:
	if known:
		var person := str(_call.get("caller_name", "?"))
		_caller_name.text = person
		var parts := person.split(" ")
		var initials := ""
		for part in parts:
			if part != "":
				initials += part.substr(0, 1)
		_caller_mark.text = initials.substr(0, mini(2, initials.length()))
	else:
		_caller_name.text = "?"
		_caller_mark.text = "?"
	_duration.text = _clock(_elapsed)
	_refresh_patience()
	if _day:
		_day.text = "%s  ·  %d / %d" % [GameState.day_label.to_upper(), mini(_index + 1, maxi(_queue.size(), 1)), maxi(_queue.size(), 1)]


func _paint_steps() -> void:
	_wipe(_steps)
	var names: PackedStringArray = ["Intro", "Caller Intro", "Info Gathering", "Fix", "Resolution"]
	var current := _step_index()
	for i in names.size():
		var lab := Label.new()
		lab.add_theme_font_size_override("font_size", 12)
		if i < current:
			lab.text = "✓ %s" % names[i]
			lab.theme_type_variation = "OkLabel"
		elif i == current:
			lab.text = names[i]
			lab.theme_type_variation = "AccentLabel"
		else:
			lab.text = names[i]
			lab.theme_type_variation = "MutedLabel"
		_steps.add_child(lab)


func _step_index() -> int:
	match phase:
		"intro":
			return 0
		"verify", "detail":
			return 1
		"ask", "kb", "walk":
			return 2
		"fix":
			return 3
		"closing", "close":
			return 4
		"break", "done":
			return 5
		_:
			return -1


func _grade_reasons() -> Array:
	var reasons: Array = [str(_fix.get("line", ""))]
	if _greet_hit > 0:
		reasons.append("Greeting missed.")
	if _close_hit > 0:
		reasons.append("Closing line missed.")
	return reasons


func _refresh_badge() -> void:
	var left := _queue.size() - _index
	if phase != "ring" and phase != "break" and phase != "boot" and phase != "done":
		left -= 1
	left = maxi(left, 0)
	if _badge:
		_badge.visible = left > 0
		_badge.text = str(left)
	if _phone is PhoneIcon:
		(_phone as PhoneIcon).ringing = phase == "ring"
		_phone.queue_redraw()


func _refresh_patience() -> void:
	if _patience_meter and _patience_meter.has_method("set_ratio"):
		var ratio := 1.0
		if _patience_max > 0.0:
			ratio = clampf(_patience / _patience_max, 0.0, 1.0)
		_patience_meter.set_ratio(ratio)


func _refresh_pay() -> void:
	var total := _today_pay()
	if _shown_pay < 0:
		_shown_pay = total
	if _pay and (_pay_tween == null or not _pay_tween.is_valid()):
		_pay.text = "Pay %s" % GameState.money(_shown_pay)
	_refresh_combo()


func _today_pay() -> int:
	return GameState.base_pay + GameState.unbanked_bonus()


func _animate_pay(from_value: int, to_value: int) -> void:
	_shown_pay = to_value
	if fast_timers or _pay == null:
		if _pay:
			_pay.text = "Pay %s" % GameState.money(to_value)
		return
	if _pay_tween and _pay_tween.is_valid():
		_pay_tween.kill()
	_pay_tween = create_tween()
	_pay_tween.tween_method(func(value: float) -> void:
		if _pay:
			_pay.text = "Pay %s" % GameState.money(int(value))
	, float(from_value), float(to_value), 0.45)


func _refresh_combo() -> void:
	if _combo == null:
		return
	var mult := CallLoop.multiplier(GameState.combo)
	if GameState.combo >= 2:
		_combo.text = "×%.2f" % mult
	else:
		_combo.text = ""


func _on_stress(value: float) -> void:
	if _stress_label:
		_stress_label.text = "Stress %d" % int(round(value))
	if _stress_meter and _stress_meter.has_method("set_ratio"):
		_stress_meter.set_ratio(clampf(value / 100.0, 0.0, 1.0))


func _say(text: String) -> void:
	if _quote:
		_quote.text = text


func _show_toast(text: String, ok: bool) -> void:
	if _toast == null or _toast_label == null:
		return
	_toast_token += 1
	var token := _toast_token
	_toast_label.text = text
	_toast.visible = true
	var fill := Color("1f8a4c") if ok else Color("8a4b16")
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.corner_radius_top_left = 8
	box.corner_radius_top_right = 8
	box.corner_radius_bottom_right = 8
	box.corner_radius_bottom_left = 8
	_toast.add_theme_stylebox_override("panel", box)
	_toast_label.add_theme_color_override("font_color", Color.WHITE)
	if ok and _sfx:
		_sfx.play_chime()
	var tw := create_tween()
	tw.tween_interval(1.6)
	tw.tween_callback(func() -> void:
		if token == _toast_token and _toast:
			_toast.visible = false
	)


func _caller_says(line_id: String, text: String) -> void:
	_say(text)
	if _voice:
		_voice.speak(line_id, text)


func _quiet() -> void:
	if _voice:
		_voice.stop()


func _sync_softphone() -> void:
	var ringing := phase == "ring"
	if _incoming_label:
		_incoming_label.visible = ringing
	if _softphone_row:
		_softphone_row.visible = ringing
	if _caller_panel == null:
		return
	_fit_caller_card()
	if not ringing:
		_caller_panel.remove_theme_stylebox_override("panel")
		return
	var pack := _DeskTheme.tokens(UserSettings.theme_id)
	var box := StyleBoxFlat.new()
	box.bg_color = _DeskTheme.col(pack, "surface")
	box.border_color = Color("1f8a4c")
	box.border_width_left = 2
	box.border_width_top = 2
	box.border_width_right = 2
	box.border_width_bottom = 2
	box.corner_radius_top_left = 10
	box.corner_radius_top_right = 10
	box.corner_radius_bottom_right = 10
	box.corner_radius_bottom_left = 10
	box.content_margin_left = 2
	box.content_margin_right = 2
	box.content_margin_top = 2
	box.content_margin_bottom = 2
	_caller_panel.add_theme_stylebox_override("panel", box)


func _softphone_button(text: String, fill: Color, hover: Color) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(0, 36)
	btn.size_flags_horizontal = SIZE_EXPAND_FILL
	btn.focus_mode = Control.FOCUS_NONE
	var normal := _softphone_box(fill)
	var hot := _softphone_box(hover)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hot)
	btn.add_theme_stylebox_override("pressed", hot)
	btn.add_theme_stylebox_override("focus", hot)
	btn.add_theme_color_override("font_color", Color.WHITE)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color.WHITE)
	return btn


func _softphone_box(fill: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.corner_radius_top_left = 6
	box.corner_radius_top_right = 6
	box.corner_radius_bottom_right = 6
	box.corner_radius_bottom_left = 6
	box.content_margin_top = 6
	box.content_margin_bottom = 6
	return box


func _start_ring() -> void:
	_stop_ring()
	if _phone == null:
		return
	_phone.pivot_offset = _phone.size * 0.5
	if _phone.pivot_offset == Vector2.ZERO:
		_phone.pivot_offset = Vector2(27, 23)
	_ring_tween = create_tween().set_loops()
	_ring_tween.tween_property(_phone, "rotation", deg_to_rad(8), 0.07)
	_ring_tween.tween_property(_phone, "rotation", deg_to_rad(-8), 0.07)
	_ring_tween.tween_property(_phone, "rotation", 0.0, 0.05)
	_set_answer_buzz(true)


func _stop_ring() -> void:
	if _ring_tween and _ring_tween.is_valid():
		_ring_tween.kill()
	_ring_tween = null
	if _phone:
		_phone.rotation = 0.0
	_set_answer_buzz(false)


func _play_stamp(text: String, incident: bool) -> void:
	if _stamp == null:
		return
	_stamp.text = text
	_stamp.visible = true
	_stamp.scale = Vector2(1.4, 1.4)
	_stamp.rotation = deg_to_rad(-14)
	_stamp.modulate = Color(1, 1, 1, 0)
	var pack := _DeskTheme.tokens(UserSettings.theme_id)
	var col := _DeskTheme.col(pack, "danger") if incident else _DeskTheme.col(pack, "ok")
	_stamp.add_theme_color_override("font_color", col)
	if fast_timers:
		_stamp.scale = Vector2.ONE
		_stamp.modulate = Color(1, 1, 1, 1)
		_stamp.rotation = deg_to_rad(-8)
		return
	var tw := create_tween()
	tw.tween_property(_stamp, "scale", Vector2.ONE, 0.16).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(_stamp, "modulate:a", 1.0, 0.08)
	tw.parallel().tween_property(_stamp, "rotation", deg_to_rad(-8), 0.16)
	tw.tween_interval(0.45)
	tw.tween_property(_stamp, "modulate:a", 0.0, 0.2)
	tw.tween_callback(func() -> void:
		if _stamp:
			_stamp.visible = false
	)


func _toggle_goals() -> void:
	_goals.visible = not _goals.visible
	if _goals.visible:
		_fill_goals()


func _fill_goals() -> void:
	_wipe(_goals_body)
	var title := Label.new()
	title.text = "Today"
	title.theme_type_variation = "TitleLabel"
	_goals_body.add_child(title)
	_goals_body.add_child(_goal_line("Clean closes", _clean_calls, 3))
	var stress_ok := GameState.stress < 70.0
	var stress_line := Label.new()
	stress_line.text = "Under 70 stress  ·  %s" % ("on track" if stress_ok else "over")
	_goals_body.add_child(stress_line)
	var left := maxi(_queue.size() - _index, 0)
	var queue_line := Label.new()
	queue_line.text = "Calls still ahead  ·  %d" % left
	_goals_body.add_child(queue_line)
	var note := Label.new()
	note.text = "Goals are a readout. Pay is the calls."
	note.theme_type_variation = "MutedLabel"
	_goals_body.add_child(note)


func _goal_line(caption: String, have: int, need: int) -> Label:
	var lab := Label.new()
	lab.text = "%s  ·  %d / %d" % [caption, mini(have, need), need]
	return lab


func _on_settings() -> void:
	_apply_theme()
	_sync_softphone()
	if _monitor:
		_monitor.text = "Two screens" if UserSettings.monitor_mode == "dual" else "One window"
	if _settings and _settings.has_method("_skin"):
		_settings._skin()


func _apply_theme() -> void:
	var pack := _DeskTheme.tokens(UserSettings.theme_id)
	theme = _DeskTheme.build(UserSettings.theme_id)
	if _bg:
		_bg.color = _DeskTheme.col(pack, "bg")
	if _phone is PhoneIcon:
		(_phone as PhoneIcon).accent = _DeskTheme.col(pack, "accent")
		(_phone as PhoneIcon).ink = _DeskTheme.col(pack, "header-text")
		_phone.queue_redraw()
	if _stress_meter:
		_stress_meter.segmented = UserSettings.theme_id == "win98"
		if _stress_meter.has_method("touch"):
			_stress_meter.touch()
	if _patience_meter:
		_patience_meter.segmented = UserSettings.theme_id == "win98"
		if _patience_meter.has_method("touch"):
			_patience_meter.touch()


func _sync_context(phase_name: String) -> void:
	var caller := "?"
	if _name_ok:
		caller = str(_call.get("caller_name", "?"))
	SecondDisplay.update_call_context(
		str(_call.get("ticket_id", "")),
		caller,
		str(_call.get("subject", "")),
		phase_name,
		str(_call.get("department", "")) if _name_ok else "",
		str(_call.get("narrowed", ""))
	)
	_push_strip()
	_refresh_badge()
	_sync_tab_reserve()


func _push_strip() -> void:
	var caller := "?"
	if _name_ok:
		caller = str(_call.get("caller_name", "?"))
	var ratio := 1.0
	if _patience_max > 0.0:
		ratio = clampf(_patience / _patience_max, 0.0, 1.0)
	SecondDisplay.push_strip(caller, phase, ratio, phase == "ring", GameState.stress)


func debug_show_you(text: String) -> void:
	_show_you(text)
	var cleaned := text.strip_edges()
	if cleaned != "":
		_note("You said: %s" % _clip(cleaned, 80), "you")


func debug_notes_text() -> String:
	var bits := PackedStringArray()
	if _notes_box == null:
		return ""
	for child in _notes_box.get_children():
		if child is Label:
			bits.append((child as Label).text)
	return "\n".join(bits)


func _on_transcript(text: String) -> void:
	var cleaned := text.strip_edges()
	if cleaned == "":
		return
	_show_you(cleaned)
	_note("You said: %s" % _clip(cleaned, 80), "you")
	if phase == "intro" and _greet_edit:
		_greet_edit.text = cleaned
		_submit_greeting()
	elif phase == "closing" and _close_edit:
		_close_edit.text = cleaned
		_submit_closing()
	elif phase == "verify" and _name_edit:
		if _name_attempts > 0 and _wants_name_repeat(cleaned):
			_ask_name_again()
		else:
			_name_edit.text = cleaned
	elif phase == "kb" and _search_edit:
		_search_edit.text = cleaned


func _on_partial(text: String) -> void:
	if text.strip_edges() == "":
		return
	_show_you(text)


func _on_recording(on: bool) -> void:
	if on and not _stt_hinted:
		_show_you("…")


func _on_mic_unavailable() -> void:
	if _stt_hinted:
		return
	_stt_hinted = true
	if _you_label == null or _you_bubble == null:
		return
	_you_label.text = "mic transcription unavailable"
	_you_bubble.visible = true


func _show_you(text: String) -> void:
	if _you_label == null or _you_bubble == null:
		return
	var body := text.strip_edges()
	if body == "":
		body = "…"
	_you_label.text = "You: %s" % body
	_you_bubble.visible = true


func _note(text: String, tone: String = "note") -> void:
	if _notes_box == null:
		return
	var key := "%s|%s" % [tone, text]
	if _note_keys.has(key):
		return
	_note_keys[key] = true
	var lab := Label.new()
	lab.text = "· %s  %s" % [_clock(_elapsed), text]
	lab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lab.add_theme_font_size_override("font_size", 12)
	lab.size_flags_horizontal = SIZE_EXPAND_FILL
	if tone == "flag":
		lab.theme_type_variation = "WarnLabel"
	elif tone == "you":
		lab.theme_type_variation = "AccentLabel"
	else:
		lab.theme_type_variation = "MutedLabel"
	_notes_box.add_child(lab)
	if _notes_caption:
		_notes_caption.visible = true
	if _notes_panel:
		_notes_panel.visible = true
	_fit_caller_card()
	call_deferred("_scroll_notes")


func _clear_notes() -> void:
	_note_keys.clear()
	_wipe(_notes_box)
	if _notes_caption:
		_notes_caption.visible = false
	if _notes_panel:
		_notes_panel.visible = false
	_fit_caller_card()


func _scroll_notes() -> void:
	if _notes_scroll == null:
		return
	var bar := _notes_scroll.get_v_scroll_bar()
	if bar:
		_notes_scroll.scroll_vertical = int(bar.max_value)


func _fit_caller_card() -> void:
	if _caller_panel == null:
		return
	var ringing := phase == "ring"
	var noted := _notes_panel != null and _notes_panel.visible
	var width := 320.0 if (ringing or noted) else 230.0
	var height := 188.0 if ringing else 150.0
	if noted and not ringing:
		height = 0.0
	_caller_panel.custom_minimum_size = Vector2(width, height)


func _fact_line(question: Dictionary) -> String:
	var answer := str(question.get("answer", "")).strip_edges()
	var lower := answer.to_lower()
	var qid := str(question.get("id", ""))
	if qid == "vpn" or lower.find("vpn") >= 0:
		if lower.begins_with("no") or lower.find("not on") >= 0 or lower.find("no vpn") >= 0 or lower.find("doesn't matter") >= 0 or lower.find("does not matter") >= 0:
			return "VPN: no"
		if lower.find("yes") >= 0 or lower.find(" on vpn") >= 0 or lower.find("connected") >= 0:
			return "VPN: yes"
		if qid == "vpn":
			return "VPN: %s" % _clip(answer, 48)
	if qid == "restart" or lower.find("restart") >= 0 or lower.find("rebooted") >= 0:
		if lower.find("already") >= 0 or lower.find("did restart") >= 0 or lower.find("i restarted") >= 0 or lower.find("yes") >= 0:
			return "Already restarted: yes"
		return "Already restarted: no"
	if qid == "error" or lower.find("error") >= 0:
		return "Error: %s" % _clip(answer, 72)
	return _clip(answer, 72)


func _sounds_like() -> String:
	var cat := str(_call.get("category", "this ticket")).replace("_", " ")
	if cat == "lockout":
		return "account lockout"
	return cat


func _fix_label(fix_id: String) -> String:
	if fix_id == "escalate_security":
		return "Escalate to security"
	for pair in CallLoop.FIXES:
		if str(pair[0]) == fix_id:
			return str(pair[1])
	return fix_id.replace("_", " ")


func _clip(text: String, limit: int) -> String:
	var one := text.replace("\n", " ").strip_edges()
	if one.length() <= limit:
		return one
	return one.substr(0, limit - 1) + "…"


func _set_answer_buzz(on: bool) -> void:
	_answer_buzz = on
	_answer_buzz_t = 0.0
	if _answer_btn == null:
		return
	if on:
		_answer_btn.set_anchors_preset(Control.PRESET_TOP_LEFT)
		_answer_btn.offset_left = 0
		_answer_btn.offset_top = 0
		_answer_btn.offset_right = 0
		_answer_btn.offset_bottom = 0
		return
	_answer_btn.rotation = 0.0
	_answer_btn.position = Vector2.ZERO
	_answer_btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func debug_pose_answer() -> void:
	_answer_buzz = false
	_apply_answer_pose(-1.0)


func _buzz_answer(delta: float) -> void:
	if not _answer_buzz or _answer_btn == null or _answer_wrap == null:
		return
	_answer_buzz_t += delta
	var cycle := fmod(_answer_buzz_t, 0.64)
	var swing := 0.0
	if cycle < 0.2:
		var step := int(cycle / 0.04)
		swing = 1.0 if step % 2 == 0 else -1.0
	_apply_answer_pose(swing)


func _apply_answer_pose(swing: float) -> void:
	if _answer_btn == null or _answer_wrap == null:
		return
	var bounds := _answer_wrap.size
	if bounds.x < 8.0:
		bounds = _answer_wrap.custom_minimum_size
	var pad := Vector2(4, 4)
	var btn_size := bounds - pad * 2.0
	if btn_size.x < 40.0:
		btn_size = bounds
		pad = Vector2.ZERO
	var angle := 0.0
	var jitter := Vector2.ZERO
	if swing != 0.0:
		angle = deg_to_rad(8.0 * swing)
		jitter = Vector2(3.0 * swing, -1.0 * swing)
	_answer_btn.size = btn_size
	_answer_btn.pivot_offset = btn_size * 0.5
	_answer_btn.rotation = angle
	_answer_btn.position = pad + jitter


func _wipe(node: Node) -> void:
	if node == null:
		return
	var kids: Array = []
	for child in node.get_children():
		kids.append(child)
	for child in kids:
		node.remove_child(child)
		child.queue_free()


func _clock(seconds: float) -> String:
	var total := int(seconds)
	return "%d:%02d" % [int(total / 60), total % 60]


func _letter_for_rating(rating: int) -> String:
	if rating >= 5:
		return "S"
	if rating == 4:
		return "A"
	if rating == 3:
		return "B"
	if rating == 2:
		return "C"
	return "D"


func _roast(rating: int) -> String:
	if rating >= 5:
		return "Clean close."
	if rating == 4:
		return "Solid enough."
	if rating == 3:
		return "It'll do. They may call back."
	if rating == 2:
		return "That annoyed them."
	return "The ticket looks worse than when it rang."


class PhoneIcon extends Button:
	var ringing: bool = false
	var accent: Color = Color("3dba9c")
	var ink: Color = Color("e6edf2")

	func _ready() -> void:
		flat = true
		text = ""
		custom_minimum_size = Vector2(54, 46)
		mouse_filter = MOUSE_FILTER_STOP

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var body := r.grow(-4)
		draw_rect(body, Color(accent.r, accent.g, accent.b, 0.18 if not ringing else 0.45), true)
		draw_rect(body, accent, false, 2.0)
		var mid := body.position + body.size * 0.5
		draw_arc(mid, 8.0, deg_to_rad(200), deg_to_rad(340), 16, ink, 2.0)
		draw_line(mid + Vector2(-6, 4), mid + Vector2(-10, 10), ink, 2.0)
		draw_line(mid + Vector2(6, 4), mid + Vector2(10, 10), ink, 2.0)
		if ringing:
			draw_arc(mid + Vector2(12, -8), 4.0, deg_to_rad(280), deg_to_rad(20), 8, accent, 1.5)
