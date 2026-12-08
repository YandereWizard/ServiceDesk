extends Control
## HelpNow shell: title bar, header, stepper, widgets, shortcut bar.
## Nodes are created once. Refreshes only rewrite text on those nodes.


const _DeskTheme = preload("res://scripts/desk_theme.gd")
const _DeskLayout = preload("res://scripts/desk_layout.gd")
const _Meter = preload("res://scripts/meter_bar.gd")
const _Widget = preload("res://scripts/desk_widget.gd")
const _Handle = preload("res://scripts/drag_handle.gd")
const _Column = preload("res://scripts/column_host.gd")
const _Outline = preload("res://scripts/edit_outline.gd")
const _Drop = preload("res://scripts/drop_pad.gd")

const STEPS := ["Greet", "Identify", "Gather info", "Diagnose", "Fix", "Close"]
const TIPS := [
	"If Wi-Fi works but the tunnel dies, check the profile before the password.",
	"A hello plus an offer to help is a full greeting mark.",
	"Three useful answers unlock the real cause list.",
	"Hold keeps the caller waiting, and the call clock keeps running.",
	"Escalating a fix the KB can do at the desk costs the grade.",
	"Two missed names and the cause list stays vague.",
]

var desk = null
var _tokens: Dictionary = {}
var _theme_applied := ""
var _preset := "default"
var _compact := false
var _editing := false
var _snapshot: Dictionary = {}
var _layout_sig := ""
var _query := ""
var _shown_pct := -1
var _band := -1
var _frame_key := ""
var _note_tab := "work"
var _active_tab := "incident"
var _goals_open := false
var _feed_used := 0

var _bg: ColorRect
var _columns: HBoxContainer
var _rail: Control
var _col_left: VBoxContainer
var _col_center: VBoxContainer
var _col_right: VBoxContainer
var _widgets: Dictionary = {}
var _shortcut_bar: Control
var _edit_bar: Control
var _edit_btn: Button
var _theme_btn: Button
var _goals_btn: Button
var _goals_popup: PanelContainer
var _goals_title: Label
var _goals_sub: Label
var _tip_label: Label
var _goal_rows: Array = []
var _pips: Array = []
var _preset_buttons: Dictionary = {}
var _rail_buttons: Dictionary = {}
var _tab_incident: Button
var _tab_queue: Button
var _tab_kb: Button
var _tab_monitor: Button
var _queue_badge: Label
var _step_labels: Array = []
var _step_marks: Array = []
var _search_edit: LineEdit
var _waiting_label: Label
var _goal_caption: Label
var _response_title: Label
var _enter_hint: Label
var _call_state: Label
var _identified: Label
var _duration_caption: Label
var _duration_target: Label
var _patience_meter: Control
var _stress_meter: Control
var _duration_meter: Control
var _stress_chip: Label
var _stress_value: Label
var _kb_id: Label
var _kb_heading: Label
var _causes_head: Label
var _fix_lock: Label
var _kb_note: Label
var _fact_rows: Array = []
var _cause_rows: Array = []
var _step_rows: Array = []
var _unasked: Array = []
var _feed_rows: Array = []
var _feed_scroll: ScrollContainer
var _queue_rows: Array = []
var _related_rows: Array = []
var _today_closed: Label
var _today_grade: Label
var _today_hangs: Label
var _resolution_label: Label
var _page_work: Control
var _page_related: Control
var _page_resolution: Control
var _tab_work: Button
var _tab_related: Button
var _tab_resolve: Button
var _name_hint: Label
var _status_right: Label
var _ext_label: Label
var _device_label: Label
var _stress_panel: PanelContainer


func setup(host) -> void:
	desk = host
	set_process_input(true)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tokens = _DeskTheme.tokens(UserSettings.theme_id)
	desk.theme = _DeskTheme.build(UserSettings.theme_id)
	_theme_applied = UserSettings.theme_id
	_build()
	apply_saved_layout()
	set_stress(GameState.stress)
	sync_phase()
	sync_identity()
	sync_knowledge()


func apply_theme() -> void:
	var id := UserSettings.theme_id
	if id == _theme_applied:
		_paint_stress_frame()
		return
	_theme_applied = id
	_tokens = _DeskTheme.tokens(id)
	desk.theme = _DeskTheme.build(id)
	if _bg:
		_bg.color = _DeskTheme.col(_tokens, "bg")
	var track := _DeskTheme.col(_tokens, "track")
	var seg := id == "win98"
	for meter in [_patience_meter, _stress_meter, _duration_meter]:
		if meter == null:
			continue
		meter.track = track
		meter.segmented = seg
		meter.touch()
	var accent := _DeskTheme.col(_tokens, "accent")
	for id_key in _widgets.keys():
		var widget = _widgets[id_key]
		if widget.outline:
			widget.outline.color = accent
			widget.outline.queue_redraw()
	if _theme_btn:
		_theme_btn.text = _DeskTheme.short_name(id)
	_frame_key = ""
	_paint_stress_frame()
	_fill_goals()


func apply_saved_layout() -> void:
	if _editing:
		return
	var state: Dictionary = UserSettings.layout_state()
	var sig := _sig(state)
	if sig == _layout_sig:
		return
	_layout_sig = sig
	_apply_state(state)


func apply_preset(name: String) -> void:
	_apply_state(_DeskLayout.preset_state(name))


func begin_edit() -> void:
	if _editing:
		return
	_snapshot = _capture()
	_editing = true
	desk._editing = true
	_close_goals()
	_show_edit_chrome(true)


func cancel_edit() -> void:
	if not _editing:
		return
	_editing = false
	desk._editing = false
	_show_edit_chrome(false)
	if not _snapshot.is_empty():
		_apply_state(_snapshot)
	_layout_sig = _sig(_capture())


func commit_layout() -> void:
	var left := _DeskLayout.join_csv(_ids(_col_left))
	var center := _DeskLayout.join_csv(_ids(_col_center))
	var right := _DeskLayout.join_csv(_ids(_col_right))
	_editing = false
	desk._editing = false
	_show_edit_chrome(false)
	UserSettings.set_layout(_preset, _compact, left, center, right)


func toggle_edit() -> void:
	if _editing:
		commit_layout()
	else:
		begin_edit()


func place_widget(widget_id: String, column_id: String, index: int) -> void:
	if not _widgets.has(widget_id):
		return
	if column_id != "left" and column_id != "center" and column_id != "right":
		return
	var left: Array = _ids(_col_left)
	var center: Array = _ids(_col_center)
	var right: Array = _ids(_col_right)
	var buckets := {"left": left, "center": center, "right": right}
	var old_col := ""
	var old_index := -1
	for key in ["left", "center", "right"]:
		var found: int = buckets[key].find(widget_id)
		if found >= 0:
			old_col = key
			old_index = found
			buckets[key].remove_at(found)
			break
	var dest: Array = buckets[column_id]
	var dest_index := index
	if old_col == column_id and old_index >= 0 and old_index < dest_index:
		dest_index -= 1
	if dest_index < 0:
		dest_index = 0
	if dest_index > dest.size():
		dest_index = dest.size()
	dest.insert(dest_index, widget_id)
	_preset = "custom"
	_fill(buckets["left"], buckets["center"], buckets["right"])
	_refresh_preset_buttons()


func column_of(widget_id: String) -> String:
	if not _widgets.has(widget_id):
		return ""
	var parent: Node = _widgets[widget_id].get_parent()
	if parent != null and parent.get("column_id") != null:
		return str(parent.column_id)
	return ""


func sync_phase() -> void:
	if desk == null:
		return
	var phase := int(desk._phase)
	var current := _step_index(phase)
	for i in STEPS.size():
		var mark: Label = _step_marks[i]
		var label: Label = _step_labels[i]
		var done := current > i
		var here := current == i
		mark.text = "✓" if done else str(i + 1)
		if here:
			mark.theme_type_variation = "AccentLabel"
			label.theme_type_variation = "AccentLabel"
		elif done:
			mark.theme_type_variation = "OkLabel"
			label.theme_type_variation = "OkLabel"
		else:
			mark.theme_type_variation = "FaintLabel"
			label.theme_type_variation = "FaintLabel"
	if _call_state:
		_call_state.text = _state_text(phase)
	if _identified:
		_identified.visible = desk._identity_open
	if _response_title:
		_response_title.text = _response_text(phase)
	if _enter_hint:
		_enter_hint.visible = phase == 2 or phase == 3 or phase == 4 or phase == 5 or phase == 1 or phase == 0
	if _name_hint:
		var max_attempts := 2
		var nc: Dictionary = desk._call.get("name_check", {})
		if not nc.is_empty():
			max_attempts = int(nc.get("max_attempts", 2))
		var key_name := OS.get_keycode_string(UserSettings.ptt_keycode)
		if key_name == "":
			key_name = "V"
		_name_hint.text = "Or hold %s and say it. %d misses and you go in blind." % [key_name, max_attempts]
	_paint_tabs()
	_paint_status(phase)
	refresh_side()
	_fill_resolution()


func sync_identity() -> void:
	if desk == null:
		return
	var call: Dictionary = desk._call
	var open := bool(desk._identity_open)
	var pre := bool(desk._preidentified)
	if desk._caller_name_label:
		desk._caller_name_label.text = desk._public_caller() if not call.is_empty() else "No caller"
	if desk._dept_label:
		if call.is_empty():
			desk._dept_label.text = "Department hidden"
		elif not open and not pre:
			desk._dept_label.text = "Department hidden"
		else:
			desk._dept_label.text = desk._public_department()
	if desk._issue_label:
		if call.is_empty() or not open:
			desk._issue_label.text = "Hidden until you type the caller's name"
		else:
			desk._issue_label.text = str(call.get("subject", desk._public_subject()))
	if _ext_label:
		if open:
			var phone := str(call.get("phone", ""))
			_ext_label.text = phone if phone != "" else "—"
		else:
			_ext_label.text = "Not shown"
	if _device_label:
		if open:
			var profile: Dictionary = call.get("profile", {})
			var site := str(profile.get("site", ""))
			_device_label.text = site if site != "" else "Workstation"
		else:
			_device_label.text = "Not shown"
	if desk._mood_label:
		if open:
			var mood := str(call.get("mood", ""))
			var personality := str(call.get("personality", "calm"))
			desk._mood_label.text = "%s · %s" % [personality.capitalize(), mood]
		elif pre:
			desk._mood_label.text = "Caller ID only"
		else:
			desk._mood_label.text = "Voice only"
	_paint_incident_fields()
	if _tab_incident:
		var ticket: String = desk._public_ticket_id() if not call.is_empty() else "Incoming"
		_tab_incident.text = ticket if open else "Incoming"
	if desk._ticket_voice_badge:
		var kind := str(call.get("voice", "—")) if not call.is_empty() else "—"
		desk._ticket_voice_badge.text = "Voice: %s" % kind
	if _duration_target:
		var target := int(call.get("target_seconds", 90)) if not call.is_empty() else 90
		_duration_target.text = "target %s" % _fmt_clock(target)
	sync_knowledge()


func sync_knowledge() -> void:
	if desk == null:
		return
	var call: Dictionary = desk._call
	var open := bool(desk._identity_open)
	var sop: Dictionary = call.get("sop", {})
	if _kb_id:
		if open and not sop.is_empty():
			_kb_id.text = str(sop.get("kb_id", "KB"))
		else:
			_kb_id.text = "KB locked"
	if _kb_heading:
		if open and not sop.is_empty():
			_kb_heading.text = str(sop.get("title", "Knowledge"))
		elif open:
			_kb_heading.text = str(call.get("title", "Knowledge"))
		else:
			_kb_heading.text = "Facts stay blank until the name matches"
	_fill_facts()
	_fill_causes()
	_fill_steps()
	_fill_related()
	_fill_resolution()


func set_patience(ratio: float, pct: int) -> void:
	if _patience_meter:
		_patience_meter.set_ratio(ratio)
	if pct == _shown_pct:
		return
	_shown_pct = pct
	if desk and desk._patience_label:
		desk._patience_label.text = "%d%%" % pct


func set_call_clock(sec: int, target: int) -> void:
	var ratio := 0.0
	if target > 0:
		ratio = clampf(float(sec) / float(target), 0.0, 1.0)
	var overtime := target > 0 and sec > target
	if _duration_meter:
		_duration_meter.use_force = true
		_duration_meter.force = _DeskTheme.col(_tokens, "warn") if overtime else _DeskTheme.col(_tokens, "accent")
		_duration_meter.touch()
		_duration_meter.set_ratio(ratio if not overtime else 1.0)
	if _duration_caption:
		if target <= 0:
			_duration_caption.text = ""
		elif overtime:
			_duration_caption.text = "%ds overtime" % (sec - target)
		else:
			_duration_caption.text = "%ds to overtime" % (target - sec)
	if _duration_target:
		_duration_target.text = "target %s" % _fmt_clock(target)


func set_stress(value: float) -> void:
	var shown := int(round(value))
	if _stress_value:
		_stress_value.text = "%d  /  100" % shown
	if _stress_meter:
		_stress_meter.set_ratio(clampf(value / 100.0, 0.0, 1.0))
	var band := 0
	var chip := "Calm"
	if value >= 100.0:
		band = 3
		chip = "Burnout"
	elif value >= 75.0:
		band = 2
		chip = "Frayed"
	elif value >= 50.0:
		band = 1
		chip = "Elevated"
	if _stress_chip:
		_stress_chip.text = chip
		if band >= 2:
			_stress_chip.theme_type_variation = "DangerLabel"
		elif band == 1:
			_stress_chip.theme_type_variation = "WarnLabel"
		else:
			_stress_chip.theme_type_variation = "OkLabel"
	if band != _band:
		_band = band
		_paint_stress_frame()
	if desk and desk._stress_label:
		desk._stress_label.text = "Stress %d" % shown


func push_feed(author: String, body: String, kind: String) -> void:
	var text := body.strip_edges()
	if text == "" or _feed_rows.is_empty():
		return
	if _feed_used < _feed_rows.size():
		_write_feed(_feed_used, author, text, kind)
		_feed_used += 1
	else:
		var last := _feed_rows.size() - 1
		for i in last:
			_copy_feed(i, i + 1)
		_write_feed(last, author, text, kind)
	call_deferred("_scroll_feed")


func clear_feed() -> void:
	_feed_used = 0
	for row in _feed_rows:
		row["used"] = false
		row["blob"] = ""
		row["root"].visible = false


func refresh_side() -> void:
	_fill_queue()
	_fill_today()
	_fill_goals()
	if _waiting_label:
		_waiting_label.text = str(_waiting_count())
	if _queue_badge:
		var waiting := _waiting_count()
		_queue_badge.text = str(waiting)
		_queue_badge.get_parent().visible = waiting > 0


func toggle_goals() -> void:
	if _goals_open:
		_close_goals()
	else:
		_open_goals()


func set_query(text: String) -> void:
	var next := text.strip_edges().to_lower()
	if next == _query:
		return
	_query = next
	for row in _feed_rows:
		if not bool(row["used"]):
			continue
		row["root"].visible = _hit(str(row["blob"]))
	sync_knowledge()


func _input(event: InputEvent) -> void:
	if not _goals_open or not (event is InputEventMouseButton):
		return
	var mb := event as InputEventMouseButton
	if not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	if _goals_popup == null or _goals_btn == null:
		return
	if _goals_popup.get_global_rect().has_point(mb.position):
		return
	if _goals_btn.get_global_rect().has_point(mb.position):
		return
	_close_goals()
	get_viewport().set_input_as_handled()


func _build() -> void:
	_bg = ColorRect.new()
	_bg.color = _DeskTheme.col(_tokens, "bg")
	_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bg)

	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 0)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	root.add_child(_build_title())
	root.add_child(_build_header())
	root.add_child(_build_stepper())

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 0)
	root.add_child(body)
	var rail := _build_rail()
	body.add_child(rail)

	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_left", 8)
	pad.add_theme_constant_override("margin_right", 8)
	pad.add_theme_constant_override("margin_top", 8)
	pad.add_theme_constant_override("margin_bottom", 8)
	body.add_child(pad)

	_columns = HBoxContainer.new()
	_columns.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_columns.add_theme_constant_override("separation", 8)
	pad.add_child(_columns)
	_col_left = _make_column("left")
	_col_center = _make_column("center")
	_col_right = _make_column("right")
	_columns.add_child(_col_left)
	_columns.add_child(_col_center)
	_columns.add_child(_col_right)

	_build_call()
	_build_knowledge()
	_build_incident()
	_build_stress()
	_build_queue()

	_shortcut_bar = _build_shortcuts()
	root.add_child(_shortcut_bar)
	_edit_bar = _build_edit_bar()
	_edit_bar.visible = false
	root.add_child(_edit_bar)
	root.add_child(_build_status())
	_build_goals_popup()
	_hidden_bits()


func _build_title() -> Control:
	var bar := PanelContainer.new()
	bar.theme_type_variation = "ChromePanel"
	bar.custom_minimum_size = Vector2(0, 36)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	bar.add_child(row)
	var brand := _lab("HelpNow", "ChromeLabel", 13)
	row.add_child(brand)
	var window := _lab("—  Northwave Corp · Service Desk, Floor 2", "ChromeLabel", 12)
	window.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(window)
	_tab_incident = _tab_button("Incoming", "_on_tab_incident")
	row.add_child(_tab_incident)
	var queue_wrap := HBoxContainer.new()
	queue_wrap.add_theme_constant_override("separation", 4)
	_tab_queue = _tab_button("Queue", "_on_tab_queue")
	queue_wrap.add_child(_tab_queue)
	var badge := PanelContainer.new()
	badge.theme_type_variation = "DangerSoft"
	_queue_badge = _lab("0", "DangerLabel", 11)
	badge.add_child(_queue_badge)
	badge.visible = false
	queue_wrap.add_child(badge)
	row.add_child(queue_wrap)
	_tab_kb = _tab_button("Knowledge Base", "_on_tab_kb")
	row.add_child(_tab_kb)
	_tab_monitor = _tab_button("Second monitor   Tab", "_on_tab_monitor")
	row.add_child(_tab_monitor)
	return bar


func _build_header() -> Control:
	var bar := PanelContainer.new()
	bar.theme_type_variation = "HeaderPanel"
	bar.custom_minimum_size = Vector2(0, 52)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	bar.add_child(row)
	var brand_box := VBoxContainer.new()
	brand_box.add_theme_constant_override("separation", 0)
	var logo := _lab("HelpNow", "BrandLabel", 18)
	brand_box.add_child(logo)
	desk._agent_label = _lab("Service Operations Workspace", "HeaderLabel", 11)
	brand_box.add_child(desk._agent_label)
	row.add_child(brand_box)

	_search_edit = LineEdit.new()
	_search_edit.theme_type_variation = "HeaderEdit"
	_search_edit.placeholder_text = "Search tickets, callers, knowledge…"
	_search_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_search_edit.custom_minimum_size = Vector2(180, 32)
	_search_edit.text_changed.connect(_on_search)
	row.add_child(_search_edit)
	var ctrl := _lab("Ctrl K", "HeaderLabel", 11)
	row.add_child(ctrl)

	var wait_box := VBoxContainer.new()
	wait_box.add_theme_constant_override("separation", 0)
	_waiting_label = _lab("0", "HeaderMono", 16)
	_waiting_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wait_box.add_child(_waiting_label)
	var wait_cap := _lab("waiting", "HeaderLabel", 10)
	wait_cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wait_box.add_child(wait_cap)
	row.add_child(wait_box)

	var day_box := VBoxContainer.new()
	day_box.add_theme_constant_override("separation", 0)
	desk._queue_label = _lab("CALL 1 OF 8", "HeaderLabel", 11)
	day_box.add_child(desk._queue_label)
	desk._floor_label = _lab("9:00 AM", "HeaderMono", 14)
	day_box.add_child(desk._floor_label)
	row.add_child(day_box)

	var bank_box := VBoxContainer.new()
	bank_box.add_theme_constant_override("separation", 0)
	var bank_cap := _lab("BANK", "HeaderLabel", 10)
	bank_box.add_child(bank_cap)
	var bank_row := HBoxContainer.new()
	bank_row.add_theme_constant_override("separation", 4)
	desk._economy_label = _lab(GameState.money(GameState.bank), "HeaderMono", 14)
	bank_row.add_child(desk._economy_label)
	_goal_caption = _lab("/ %s" % GameState.money(GameState.retirement_goal), "HeaderLabel", 11)
	bank_row.add_child(_goal_caption)
	bank_box.add_child(bank_row)
	row.add_child(bank_box)

	_goals_btn = Button.new()
	_goals_btn.theme_type_variation = "HeaderButton"
	_goals_btn.text = "0/3"
	_goals_btn.pressed.connect(toggle_goals)
	row.add_child(_goals_btn)
	var pip_row := HBoxContainer.new()
	pip_row.add_theme_constant_override("separation", 3)
	for _i in 3:
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(16, 5)
		pip.color = _DeskTheme.col(_tokens, "header-field")
		pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pip_row.add_child(pip)
		_pips.append(pip)
	row.add_child(pip_row)

	_edit_btn = Button.new()
	_edit_btn.theme_type_variation = "HeaderButton"
	_edit_btn.text = "Edit layout"
	_edit_btn.pressed.connect(toggle_edit)
	row.add_child(_edit_btn)
	_theme_btn = Button.new()
	_theme_btn.theme_type_variation = "HeaderButton"
	_theme_btn.text = _DeskTheme.short_name(UserSettings.theme_id)
	_theme_btn.tooltip_text = "Cycle Light, Dark, and Help Desk '98"
	_theme_btn.pressed.connect(_cycle_theme)
	row.add_child(_theme_btn)
	return bar


func _build_stepper() -> Control:
	var bar := PanelContainer.new()
	bar.theme_type_variation = "SurfacePanel"
	bar.custom_minimum_size = Vector2(0, 40)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	bar.add_child(row)
	for i in STEPS.size():
		var step := HBoxContainer.new()
		step.add_theme_constant_override("separation", 6)
		var mark := _lab(str(i + 1), "FaintLabel", 12)
		var label := _lab(STEPS[i], "FaintLabel", 13)
		step.add_child(mark)
		step.add_child(label)
		row.add_child(step)
		_step_marks.append(mark)
		_step_labels.append(label)
		if i < STEPS.size() - 1:
			row.add_child(_lab("›", "FaintLabel", 14))
	return bar


func _build_rail() -> Control:
	var panel := PanelContainer.new()
	panel.theme_type_variation = "RailPanel"
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.custom_minimum_size = Vector2(64, 0)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 2)
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_child(box)
	_rail = panel
	var names := [
		["call", "Call", "_rail_call"],
		["queue", "Queue", "_rail_queue"],
		["knowledge", "KB", "_rail_kb"],
		["hold", "Hold", "_rail_hold"],
		["games", "Games", "_rail_games"],
		["stats", "Goals", "_rail_stats"],
		["settings", "Set", "_rail_settings"],
	]
	for item in names:
		var btn := Button.new()
		btn.text = str(item[1])
		btn.theme_type_variation = "RailButton"
		btn.alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn.add_theme_font_size_override("font_size", 11)
		btn.custom_minimum_size = Vector2(56, 40)
		btn.pressed.connect(Callable(self, str(item[2])))
		box.add_child(btn)
		_rail_buttons[str(item[0])] = btn
	desk._settings_btn = _rail_buttons["settings"]
	return panel


func _build_call() -> void:
	var info := _widget("call", "Call", "CALL")
	var box: VBoxContainer = info["box"]
	var header: HBoxContainer = info["header"]
	_call_state = _lab("Idle", "AccentLabel", 12)
	_header_insert(header, _call_state)
	_identified = _lab("✓  Identified", "OkLabel", 12)
	_identified.visible = false
	_header_insert(header, _identified)
	desk._ring_dot = ColorRect.new()
	desk._ring_dot.custom_minimum_size = Vector2(8, 8)
	desk._ring_dot.color = Color("e8a838")
	desk._ring_dot.visible = false
	_header_insert(header, desk._ring_dot)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	box.add_child(top)
	var frame := PanelContainer.new()
	frame.theme_type_variation = "InsetPanel"
	frame.custom_minimum_size = Vector2(76, 76)
	top.add_child(frame)
	desk._portrait_fallback = ColorRect.new()
	desk._portrait_fallback.color = Color("2a3340")
	desk._portrait_fallback.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(desk._portrait_fallback)
	desk._portrait = TextureRect.new()
	desk._portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	desk._portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	desk._portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(desk._portrait)
	desk._portrait_initials = _lab("?", "TitleLabel", 28)
	desk._portrait_initials.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desk._portrait_initials.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	desk._portrait_initials.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(desk._portrait_initials)

	var who := VBoxContainer.new()
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.add_theme_constant_override("separation", 2)
	top.add_child(who)
	desk._caller_name_label = _lab("Unknown caller", "TitleLabel", 18)
	desk._ticket_caller = desk._caller_name_label
	who.add_child(desk._caller_name_label)
	desk._dept_label = _lab("Department hidden", "MutedLabel", 13)
	desk._ticket_dept = desk._dept_label
	who.add_child(desk._dept_label)
	var meta := HBoxContainer.new()
	meta.add_theme_constant_override("separation", 12)
	who.add_child(meta)
	meta.add_child(_meta_pair("Ext.", "_ext_ref"))
	meta.add_child(_meta_pair("Device", "_device_ref"))
	var mood_box := VBoxContainer.new()
	mood_box.add_theme_constant_override("separation", 0)
	mood_box.add_child(_lab("Mood", "FaintLabel", 10))
	desk._mood_label = _lab("Voice only", "MutedLabel", 12)
	mood_box.add_child(desk._mood_label)
	meta.add_child(mood_box)

	var clock := PanelContainer.new()
	clock.theme_type_variation = "InsetPanel"
	clock.custom_minimum_size = Vector2(128, 0)
	var clock_box := VBoxContainer.new()
	clock_box.add_theme_constant_override("separation", 1)
	clock.add_child(clock_box)
	var clock_cap := _lab("CALL DURATION", "FaintLabel", 10)
	clock_cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	clock_box.add_child(clock_cap)
	desk._clock_label = _lab("0:00", "MonoLabel", 22)
	desk._clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	clock_box.add_child(desk._clock_label)
	_duration_target = _lab("target 1:30", "FaintLabel", 11)
	_duration_target.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	clock_box.add_child(_duration_target)
	_duration_meter = _meter(false)
	desk._duration_meter = _duration_meter
	clock_box.add_child(_duration_meter)
	_duration_caption = _lab("", "WarnLabel", 11)
	_duration_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	clock_box.add_child(_duration_caption)
	top.add_child(clock)

	var issue := HBoxContainer.new()
	issue.add_theme_constant_override("separation", 8)
	box.add_child(issue)
	var icon_box := Control.new()
	icon_box.custom_minimum_size = Vector2(18, 18)
	desk._issue_icon = TextureRect.new()
	desk._issue_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	desk._issue_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	desk._issue_icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon_box.add_child(desk._issue_icon)
	icon_box.visible = false
	issue.add_child(icon_box)
	var issue_text := VBoxContainer.new()
	issue_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	issue_text.add_theme_constant_override("separation", 0)
	issue.add_child(issue_text)
	issue_text.add_child(_lab("ISSUE", "FaintLabel", 10))
	desk._issue_label = _lab("Hidden until you type the caller's name", "MutedLabel", 13)
	desk._issue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desk._ticket_subject = desk._issue_label
	issue_text.add_child(desk._issue_label)

	var pat_head := HBoxContainer.new()
	box.add_child(pat_head)
	var pat_cap := _lab("Caller patience", "", 13)
	pat_cap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pat_head.add_child(pat_cap)
	desk._patience_label = _lab("100%", "WarnLabel", 13)
	pat_head.add_child(desk._patience_label)
	_patience_meter = _meter(false)
	box.add_child(_patience_meter)
	var pat_scale := HBoxContainer.new()
	box.add_child(pat_scale)
	var hangs := _lab("HANGS UP", "DangerLabel", 10)
	hangs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pat_scale.add_child(hangs)
	pat_scale.add_child(_lab("PATIENT", "FaintLabel", 10))

	desk._name_row = VBoxContainer.new()
	desk._name_row.visible = false
	desk._name_row.add_theme_constant_override("separation", 4)
	box.add_child(desk._name_row)
	desk._name_row.add_child(_lab("TYPE THE CALLER'S NAME", "FaintLabel", 10))
	desk._name_edit = LineEdit.new()
	desk._name_edit.placeholder_text = "First and last name"
	desk._name_edit.custom_minimum_size = Vector2(0, 36)
	desk._name_row.add_child(desk._name_edit)
	desk._name_edit.text_submitted.connect(_submit_name)
	_name_hint = _lab("", "FaintLabel", 11)
	_name_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desk._name_row.add_child(_name_hint)

	var controls := HBoxContainer.new()
	controls.add_theme_constant_override("separation", 6)
	box.add_child(controls)
	desk._hold_btn = _btn("Hold   H", "GhostButton")
	desk._hold_btn.pressed.connect(desk._begin_hold)
	controls.add_child(desk._hold_btn)
	desk._escalate_btn = _btn("Escalate", "GhostButton")
	desk._escalate_btn.disabled = true
	desk._escalate_btn.pressed.connect(desk._on_escalate_pressed)
	controls.add_child(desk._escalate_btn)
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	controls.add_child(spacer)
	desk._accept_btn = _btn("Accept", "PrimaryButton")
	desk._accept_btn.visible = false
	desk._accept_btn.focus_mode = Control.FOCUS_ALL
	desk._accept_btn.pressed.connect(desk._on_accept_pressed)
	controls.add_child(desk._accept_btn)
	desk._decline_btn = _btn("Decline", "GhostButton")
	desk._decline_btn.visible = false
	desk._decline_btn.focus_mode = Control.FOCUS_ALL
	desk._decline_btn.pressed.connect(desk._on_decline_pressed)
	controls.add_child(desk._decline_btn)
	desk._ptt_btn = _btn("Mic · push-to-talk V", "PrimaryButton")
	desk._ptt_btn.visible = false
	desk._ptt_btn.button_down.connect(desk._on_ptt_down)
	desk._ptt_btn.button_up.connect(desk._on_ptt_up)
	controls.add_child(desk._ptt_btn)
	desk._incoming_title = _call_state
	desk._incoming_sub = desk._dept_label
	desk._incoming_panel = info["panel"]
	var call_panel: Control = info["panel"]
	call_panel.custom_minimum_size = Vector2(0, 220)
	call_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	call_panel.size_flags_stretch_ratio = 1.15


func _build_knowledge() -> void:
	var info := _widget("knowledge", "Knowledge", "KNOWLEDGE")
	var box: VBoxContainer = info["box"]
	var header: HBoxContainer = info["header"]
	_kb_id = _lab("KB locked", "MonoMuted", 12)
	_header_insert(header, _kb_id)
	_kb_heading = _lab("Facts stay blank until the name matches", "MutedLabel", 13)
	_kb_heading.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_kb_heading)
	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 8)
	box.add_child(cols)
	var facts := VBoxContainer.new()
	facts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	facts.size_flags_vertical = Control.SIZE_EXPAND_FILL
	facts.add_theme_constant_override("separation", 4)
	cols.add_child(facts)
	facts.add_child(_lab("FACTS GATHERED", "FaintLabel", 10))
	for _i in 6:
		_fact_rows.append(_fact_row(facts))
	for _j in 2:
		var unasked := _lab("", "FaintLabel", 11)
		unasked.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		unasked.visible = false
		facts.add_child(unasked)
		_unasked.append(unasked)
	var causes := VBoxContainer.new()
	causes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	causes.size_flags_vertical = Control.SIZE_EXPAND_FILL
	causes.add_theme_constant_override("separation", 4)
	cols.add_child(causes)
	_causes_head = _lab("POSSIBLE CAUSES", "FaintLabel", 10)
	causes.add_child(_causes_head)
	for _k in 6:
		_cause_rows.append(_cause_row(causes))
	_fix_lock = _lab("Fix steps unlock after diagnosis", "WarnLabel", 12)
	_fix_lock.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_fix_lock)
	for _n in 6:
		var step := _lab("", "", 12)
		step.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		step.visible = false
		box.add_child(step)
		_step_rows.append(step)
	_kb_note = _lab("", "FaintLabel", 11)
	_kb_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(_kb_note)
	var panel: Control = info["panel"]
	panel.custom_minimum_size = Vector2(0, 140)
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL


func _build_incident() -> void:
	var info := _widget("incident", "Incident", "INCIDENT")
	var box: VBoxContainer = info["box"]
	var header: HBoxContainer = info["header"]
	desk._phase_label = _lab("IDLE", "MutedLabel", 12)
	desk._phase_label.visible = false
	_header_insert(header, desk._phase_label)
	desk._ticket_id = _lab("—", "MonoLabel", 13)
	_header_insert(header, desk._ticket_id)

	var grid := VBoxContainer.new()
	grid.add_theme_constant_override("separation", 4)
	box.add_child(grid)
	var row1 := HBoxContainer.new()
	row1.add_theme_constant_override("separation", 8)
	grid.add_child(row1)
	desk._inc_number = _value_field(row1, "Number")
	desk._inc_caller = _value_field(row1, "Caller")
	desk._inc_category = _value_field(row1, "Category")
	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 8)
	grid.add_child(row2)
	desk._inc_state = _value_field(row2, "State")
	desk._inc_priority = _value_field(row2, "Priority")
	desk._inc_group = _value_field(row2, "Assignment group")
	grid.add_child(_lab("Short description", "FaintLabel", 10))
	var short_panel := PanelContainer.new()
	short_panel.theme_type_variation = "InsetPanel"
	desk._inc_short = _lab("—", "", 13)
	desk._inc_short.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	short_panel.add_child(desk._inc_short)
	grid.add_child(short_panel)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 4)
	box.add_child(tabs)
	_tab_work = _tab_button("Work notes", "_show_work")
	_tab_related = _tab_button("Related records", "_show_related")
	_tab_resolve = _tab_button("Resolution", "_show_resolution")
	tabs.add_child(_tab_work)
	tabs.add_child(_tab_related)
	tabs.add_child(_tab_resolve)

	var pages := Control.new()
	pages.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pages.custom_minimum_size = Vector2(0, 80)
	pages.clip_contents = true
	box.add_child(pages)
	_page_work = _page_fill(pages)
	_feed_scroll = ScrollContainer.new()
	_feed_scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_feed_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var feed_box := VBoxContainer.new()
	feed_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	feed_box.add_theme_constant_override("separation", 4)
	_feed_scroll.add_child(feed_box)
	_page_work.add_child(_feed_scroll)
	for _i in 14:
		_feed_rows.append(_feed_row(feed_box))
	_page_related = _page_fill(pages)
	_page_related.visible = false
	var related_box := VBoxContainer.new()
	related_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	related_box.add_theme_constant_override("separation", 4)
	_page_related.add_child(related_box)
	for _r in 4:
		var line := _lab("", "", 12)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.visible = false
		related_box.add_child(line)
		_related_rows.append(line)
	_page_resolution = _page_fill(pages)
	_page_resolution.visible = false
	_resolution_label = _lab("", "MutedLabel", 12)
	_resolution_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_resolution_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_page_resolution.add_child(_resolution_label)

	var response := VBoxContainer.new()
	response.add_theme_constant_override("separation", 6)
	response.custom_minimum_size = Vector2(0, 120)
	box.add_child(response)
	var title_row := HBoxContainer.new()
	response.add_child(title_row)
	_response_title = _lab("Waiting for a call", "", 14)
	_response_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_row.add_child(_response_title)
	_enter_hint = _lab("1–4 choose   ·   Enter", "FaintLabel", 11)
	title_row.add_child(_enter_hint)

	desk._greet_row = HBoxContainer.new()
	desk._greet_row.visible = false
	desk._greet_row.add_theme_constant_override("separation", 6)
	response.add_child(desk._greet_row)
	desk._greet_edit = LineEdit.new()
	desk._greet_edit.placeholder_text = "Type a greeting"
	desk._greet_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	desk._greet_edit.text_submitted.connect(_submit_greet)
	desk._greet_row.add_child(desk._greet_edit)
	var greet_go := _btn("Enter", "PrimaryButton")
	greet_go.pressed.connect(desk._on_greet_submit)
	desk._greet_row.add_child(greet_go)

	desk._ask_row = HBoxContainer.new()
	desk._ask_row.visible = false
	desk._ask_row.add_theme_constant_override("separation", 6)
	response.add_child(desk._ask_row)
	desk._ask_edit = LineEdit.new()
	desk._ask_edit.placeholder_text = "Or type a question"
	desk._ask_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	desk._ask_edit.text_submitted.connect(_submit_ask)
	desk._ask_row.add_child(desk._ask_edit)
	var ask_go := _btn("Enter", "PrimaryButton")
	ask_go.pressed.connect(desk._on_ask_submit)
	desk._ask_row.add_child(ask_go)

	var choice_scroll := ScrollContainer.new()
	choice_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	choice_scroll.custom_minimum_size = Vector2(0, 72)
	choice_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	response.add_child(choice_scroll)
	var choice_box := VBoxContainer.new()
	choice_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	choice_box.add_theme_constant_override("separation", 4)
	choice_scroll.add_child(choice_box)
	desk._choices = VBoxContainer.new()
	desk._choices.add_theme_constant_override("separation", 4)
	desk._choices.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	choice_box.add_child(desk._choices)
	desk._checklist = VBoxContainer.new()
	desk._checklist.visible = false
	desk._checklist.add_theme_constant_override("separation", 4)
	desk._checklist.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	choice_box.add_child(desk._checklist)

	desk._grade_panel = PanelContainer.new()
	desk._grade_panel.visible = false
	desk._grade_panel.theme_type_variation = "Surface2Panel"
	var grade_margin := MarginContainer.new()
	grade_margin.name = "Margin"
	desk._grade_panel.add_child(grade_margin)
	var grade_box := VBoxContainer.new()
	grade_box.name = "VBox"
	grade_box.add_theme_constant_override("separation", 4)
	grade_margin.add_child(grade_box)
	response.add_child(desk._grade_panel)
	desk._next_btn = _btn("Next call", "PrimaryButton")
	desk._next_btn.visible = false
	desk._next_btn.pressed.connect(desk._on_next_pressed)
	response.add_child(desk._next_btn)

	desk._break_panel = PanelContainer.new()
	desk._break_panel.visible = false
	desk._break_panel.theme_type_variation = "AccentSoft"
	desk._break_label = _lab("Next call in 15s", "", 14)
	desk._break_panel.add_child(desk._break_label)
	response.add_child(desk._break_panel)
	desk._ready_btn = _btn("Ready", "PrimaryButton")
	desk._ready_btn.visible = false
	desk._ready_btn.pressed.connect(desk._on_ready_pressed)
	response.add_child(desk._ready_btn)

	var panel: PanelContainer = info["panel"]
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_build_hold(panel)
	_show_note_tab("work")


func _build_hold(panel: PanelContainer) -> void:
	desk._hold_panel = PanelContainer.new()
	desk._hold_panel.visible = false
	desk._hold_panel.theme_type_variation = "PopupCard"
	desk._hold_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.add_child(desk._hold_panel)
	var hold_box := VBoxContainer.new()
	hold_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hold_box.add_theme_constant_override("separation", 6)
	desk._hold_panel.add_child(hold_box)
	desk._hold_banner = _lab("ON HOLD", "WarnLabel", 14)
	hold_box.add_child(desk._hold_banner)
	var back := _btn("Return to the call", "PrimaryButton")
	back.pressed.connect(_return_hold)
	hold_box.add_child(back)
	desk._hold_host = Control.new()
	desk._hold_host.size_flags_vertical = Control.SIZE_EXPAND_FILL
	desk._hold_host.custom_minimum_size = Vector2(0, 180)
	hold_box.add_child(desk._hold_host)
	desk._hold_remote_note = _lab("The sorter is on the other display.", "MutedLabel", 12)
	desk._hold_remote_note.visible = false
	hold_box.add_child(desk._hold_remote_note)


func _build_stress() -> void:
	var info := _widget("stress", "Your stress", "STRESS")
	_stress_panel = info["panel"]
	var box: VBoxContainer = info["box"]
	var header: HBoxContainer = info["header"]
	_stress_chip = _lab("Calm", "OkLabel", 12)
	_header_insert(header, _stress_chip)
	var row := HBoxContainer.new()
	box.add_child(row)
	_stress_value = _lab("0  /  100", "MonoLabel", 20)
	_stress_value.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(_stress_value)
	var burn := _lab("Burnout at 100", "FaintLabel", 11)
	row.add_child(burn)
	_stress_meter = _meter(true)
	box.add_child(_stress_meter)
	var scale := HBoxContainer.new()
	box.add_child(scale)
	var calm := _lab("CALM", "OkLabel", 10)
	calm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scale.add_child(calm)
	scale.add_child(_lab("TENSE", "WarnLabel", 10))
	var frayed := _lab("FRAYED", "DangerLabel", 10)
	frayed.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frayed.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	scale.add_child(frayed)
	desk._stress_label = _lab("Stress 0", "MutedLabel", 11)
	desk._stress_label.visible = false
	box.add_child(desk._stress_label)
	var panel: Control = info["panel"]
	panel.size_flags_vertical = 0


func _build_queue() -> void:
	var info := _widget("queue", "Queue & related", "QUEUE & RELATED")
	var box: VBoxContainer = info["box"]
	var header: HBoxContainer = info["header"]
	desk._day_chip = _lab("", "FaintLabel", 11)
	_header_insert(header, desk._day_chip)
	box.add_child(_lab("CALLS WAITING", "FaintLabel", 10))
	for _i in 4:
		var row := HBoxContainer.new()
		row.visible = false
		row.add_theme_constant_override("separation", 8)
		var who := _lab("Unknown · inbound", "", 13)
		who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var sub := _lab("Waiting", "FaintLabel", 11)
		row.add_child(who)
		row.add_child(sub)
		row.set_meta("who", who)
		row.set_meta("sub", sub)
		box.add_child(row)
		_queue_rows.append(row)
	box.add_child(_lab("TODAY ON THE FLOOR", "FaintLabel", 10))
	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 8)
	box.add_child(stats)
	_today_closed = _stat(stats, "closed")
	_today_grade = _stat(stats, "avg grade")
	_today_hangs = _stat(stats, "hang-ups")
	box.add_child(_lab("RELATED", "FaintLabel", 10))
	for _j in 4:
		var line := _lab("", "", 12)
		line.visible = false
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(line)
		_related_rows.append(line)
	var panel: Control = info["panel"]
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL


func _build_shortcuts() -> Control:
	var bar := PanelContainer.new()
	bar.theme_type_variation = "StatusPanel"
	bar.custom_minimum_size = Vector2(0, 28)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_child(row)
	_key_hint(row, "1–4", "choose")
	_key_hint(row, "Enter", "confirm")
	_key_hint(row, "H", "hold")
	_key_hint(row, "V", "push-to-talk")
	_key_hint(row, "Tab", "second monitor")
	_key_hint(row, "Esc", "settings")
	_key_hint(row, "G", "daily goals")
	return bar


func _build_edit_bar() -> Control:
	var bar := PanelContainer.new()
	bar.theme_type_variation = "AccentSoft"
	bar.custom_minimum_size = Vector2(0, 36)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	bar.add_child(row)
	var label := _lab("Edit layout — drag a handle. Drop zones light up.", "", 12)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(label)
	row.add_child(_lab("Preset", "FaintLabel", 11))
	for item in [["default", "Default"], ["caller_left", "Caller left"], ["caller_right", "Caller right"], ["compact", "Compact"]]:
		var btn := _btn(str(item[1]), "GhostButton")
		btn.pressed.connect(_on_preset.bind(str(item[0])))
		row.add_child(btn)
		_preset_buttons[str(item[0])] = btn
	var reset := _btn("Reset to default", "GhostButton")
	reset.pressed.connect(_on_reset)
	row.add_child(reset)
	var cancel := _btn("Cancel", "GhostButton")
	cancel.pressed.connect(cancel_edit)
	row.add_child(cancel)
	var done := _btn("Done", "PrimaryButton")
	done.pressed.connect(commit_layout)
	row.add_child(done)
	return bar


func _build_status() -> Control:
	var bar := PanelContainer.new()
	bar.theme_type_variation = "StatusPanel"
	bar.custom_minimum_size = Vector2(0, 24)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	bar.add_child(row)
	desk._softphone_label = _lab("Softphone: idle", "MutedLabel", 11)
	desk._softphone_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(desk._softphone_label)
	desk._mic_toggle = CheckButton.new()
	desk._mic_toggle.text = "Mic"
	desk._mic_toggle.toggled.connect(desk._on_mic_toggled)
	row.add_child(desk._mic_toggle)
	desk._cam_toggle = CheckButton.new()
	desk._cam_toggle.text = "Cam"
	desk._cam_toggle.toggled.connect(desk._on_cam_toggled)
	row.add_child(desk._cam_toggle)
	desk._mic_status = _lab("Mic idle", "FaintLabel", 11)
	row.add_child(desk._mic_status)
	desk._cam_status = _lab("", "FaintLabel", 11)
	row.add_child(desk._cam_status)
	desk._ticket_voice_badge = _lab("Voice: —", "FaintLabel", 11)
	row.add_child(desk._ticket_voice_badge)
	desk._voice_status = _lab("", "FaintLabel", 11)
	row.add_child(desk._voice_status)
	desk._monitor_btn = _btn("One window", "GhostButton")
	desk._monitor_btn.pressed.connect(desk._toggle_monitor_mode)
	row.add_child(desk._monitor_btn)
	_status_right = _lab("Single monitor · Tab to swap", "MutedLabel", 11)
	row.add_child(_status_right)
	return bar


func _build_goals_popup() -> void:
	_goals_popup = PanelContainer.new()
	_goals_popup.theme_type_variation = "PopupCard"
	_goals_popup.visible = false
	_goals_popup.z_index = 30
	_goals_popup.custom_minimum_size = Vector2(340, 250)
	_goals_popup.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_goals_popup)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	_goals_popup.add_child(box)
	_goals_title = _lab("Daily goals", "TitleLabel", 16)
	box.add_child(_goals_title)
	_goals_sub = _lab("", "MutedLabel", 12)
	box.add_child(_goals_sub)
	for _i in 3:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var mark := _lab("☐", "FaintLabel", 14)
		var title := _lab("", "", 13)
		title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var prog := _lab("", "MonoMuted", 12)
		row.add_child(mark)
		row.add_child(title)
		row.add_child(prog)
		box.add_child(row)
		_goal_rows.append({"mark": mark, "title": title, "prog": prog})
	var tip := PanelContainer.new()
	tip.theme_type_variation = "WarnSoft"
	_tip_label = _lab("", "", 12)
	_tip_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.add_child(_tip_label)
	box.add_child(tip)


func _hidden_bits() -> void:
	desk._dialogue = RichTextLabel.new()
	desk._dialogue.visible = false
	desk._dialogue.bbcode_enabled = true
	desk._dialogue.fit_content = true
	desk._dialogue.scroll_active = false
	desk._dialogue.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(desk._dialogue)
	desk._sop_view = RichTextLabel.new()
	desk._sop_view.visible = false
	desk._sop_view.bbcode_enabled = true
	desk._sop_view.fit_content = true
	desk._sop_view.scroll_active = false
	add_child(desk._sop_view)
	desk._cam_preview = TextureRect.new()
	desk._cam_preview.custom_minimum_size = Vector2(72, 48)
	desk._cam_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	desk._cam_preview.visible = false
	add_child(desk._cam_preview)
	desk._score_label = _lab("", "FaintLabel", 11)
	desk._score_label.visible = false
	add_child(desk._score_label)
	desk._patience_bar = null


func _widget(id: String, title: String, tag_text: String) -> Dictionary:
	var panel = _Widget.new()
	panel.widget_id = id
	panel.desk = desk
	panel.theme_type_variation = "SurfacePanel"
	panel.set_meta("widget_id", id)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(box)
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 6)
	box.add_child(header)
	var handle = _Handle.new()
	handle.widget_id = id
	handle.desk = desk
	handle.visible = false
	header.add_child(handle)
	var title_l := _lab(title, "TitleLabel", 16)
	title_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title_l)
	var tag := _lab(tag_text, "FaintLabel", 10)
	tag.visible = false
	header.add_child(tag)
	var outline = _Outline.new()
	outline.visible = false
	outline.color = _DeskTheme.col(_tokens, "accent")
	panel.add_child(outline)
	panel.handle = handle
	panel.outline = outline
	panel.tag = tag
	_widgets[id] = panel
	return {"panel": panel, "box": box, "header": header}


func _make_column(id: String):
	var col = _Column.new()
	col.column_id = id
	col.desk = desk
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 8)
	col.clip_contents = true
	var pad = _Drop.new()
	pad.column_id = id
	pad.desk = desk
	pad.theme_type_variation = "DropZone"
	pad.visible = false
	pad.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pad.size_flags_stretch_ratio = 0.3
	pad.custom_minimum_size = Vector2(0, 28)
	var hint := _lab("Drop zone · " + id, "FaintLabel", 11)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pad.add_child(hint)
	col.add_child(pad)
	col.drop_pad = pad
	return col


func _header_insert(header: HBoxContainer, node: Control) -> void:
	header.add_child(node)
	var count := header.get_child_count()
	if count >= 2:
		header.move_child(node, count - 2)


func _meta_pair(caption: String, which: String) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	box.add_child(_lab(caption, "FaintLabel", 10))
	var value := _lab("Not shown", "MutedLabel", 12)
	box.add_child(value)
	if which == "_ext_ref":
		_ext_label = value
	else:
		_device_label = value
	return box


func _value_field(row: HBoxContainer, caption: String) -> Label:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 1)
	row.add_child(box)
	box.add_child(_lab(caption, "FaintLabel", 10))
	var panel := PanelContainer.new()
	panel.theme_type_variation = "InsetPanel"
	var value := _lab("—", "", 12)
	value.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	value.clip_text = true
	panel.add_child(value)
	box.add_child(panel)
	return value


func _fact_row(parent: Node) -> Dictionary:
	var panel := PanelContainer.new()
	panel.theme_type_variation = "Surface2Panel"
	panel.visible = false
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	panel.add_child(row)
	var body := _lab("", "", 12)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var chip := _lab("NEW", "WarnLabel", 10)
	chip.visible = false
	row.add_child(body)
	row.add_child(chip)
	parent.add_child(panel)
	return {"root": panel, "body": body, "chip": chip}


func _cause_row(parent: Node) -> Dictionary:
	var panel := PanelContainer.new()
	panel.theme_type_variation = "Surface2Panel"
	panel.visible = false
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	panel.add_child(row)
	var mark := _lab("·", "FaintLabel", 12)
	var text := RichTextLabel.new()
	text.bbcode_enabled = true
	text.fit_content = true
	text.scroll_active = false
	text.custom_minimum_size = Vector2(0, 18)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tag := _lab("", "AccentLabel", 11)
	tag.visible = false
	row.add_child(mark)
	row.add_child(text)
	row.add_child(tag)
	parent.add_child(panel)
	return {"root": panel, "mark": mark, "text": text, "tag": tag}


func _feed_row(parent: Node) -> Dictionary:
	var panel := PanelContainer.new()
	panel.theme_type_variation = "Surface2Panel"
	panel.visible = false
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	panel.add_child(box)
	var top := HBoxContainer.new()
	var author := _lab("", "MutedLabel", 12)
	author.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var time_l := _lab("", "MonoMuted", 11)
	top.add_child(author)
	top.add_child(time_l)
	box.add_child(top)
	var body := _lab("", "", 12)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(body)
	parent.add_child(panel)
	return {"root": panel, "author": author, "time": time_l, "body": body, "blob": "", "used": false, "kind": "system"}


func _page_fill(parent: Control) -> Control:
	var page := Control.new()
	page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(page)
	return page


func _stat(row: HBoxContainer, caption: String) -> Label:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 0)
	var value := _lab("0", "MonoLabel", 16)
	var cap := _lab(caption, "FaintLabel", 10)
	box.add_child(value)
	box.add_child(cap)
	row.add_child(box)
	return value


func _meter(invert: bool) -> Control:
	var meter = _Meter.new()
	meter.invert = invert
	meter.custom_minimum_size = Vector2(40, 10)
	meter.track = _DeskTheme.col(_tokens, "track")
	meter.segmented = UserSettings.theme_id == "win98"
	meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return meter


func _lab(text: String, variation: String, size: int) -> Label:
	var label := Label.new()
	label.text = text
	if variation != "":
		label.theme_type_variation = variation
	if size > 0:
		label.add_theme_font_size_override("font_size", size)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label


func _btn(text: String, variation: String) -> Button:
	var button := Button.new()
	button.text = text
	button.theme_type_variation = variation
	button.focus_mode = Control.FOCUS_NONE
	return button


func _tab_button(text: String, method: String) -> Button:
	var button := _btn(text, "TabIdle")
	button.pressed.connect(Callable(self, method))
	return button


func _key_hint(row: HBoxContainer, key_text: String, caption: String) -> void:
	var pair := HBoxContainer.new()
	pair.add_theme_constant_override("separation", 4)
	var cap := PanelContainer.new()
	cap.theme_type_variation = "KeyCap"
	var key := _lab(key_text, "MonoLabel", 11)
	cap.add_child(key)
	pair.add_child(cap)
	pair.add_child(_lab(caption, "MutedLabel", 11))
	row.add_child(pair)


func _on_search(text: String) -> void:
	set_query(text)


func _submit_greet(_text: String) -> void:
	desk._on_greet_submit()


func _submit_name(_text: String) -> void:
	desk._on_name_submit()


func _submit_ask(_text: String) -> void:
	desk._on_ask_submit()


func _return_hold() -> void:
	desk._end_hold(false)


func _cycle_theme() -> void:
	var order := ["dark", "light", "win98"]
	var index := order.find(UserSettings.theme_id)
	var next: String = order[(index + 1) % order.size()] if index >= 0 else "light"
	UserSettings.set_theme_id(next)


func _on_preset(name: String) -> void:
	apply_preset(name)


func _on_reset() -> void:
	apply_preset("default")


func _on_tab_incident() -> void:
	_active_tab = "incident"
	_paint_tabs()


func _on_tab_queue() -> void:
	_active_tab = "queue"
	_paint_tabs()


func _on_tab_kb() -> void:
	_active_tab = "knowledge"
	_paint_tabs()


func _on_tab_monitor() -> void:
	SecondDisplay.toggle_view()


func _show_work() -> void:
	_show_note_tab("work")


func _show_related() -> void:
	_show_note_tab("related")


func _show_resolution() -> void:
	_show_note_tab("resolution")


func _rail_call() -> void:
	_on_tab_incident()


func _rail_queue() -> void:
	_on_tab_queue()


func _rail_kb() -> void:
	_on_tab_kb()


func _rail_hold() -> void:
	desk._begin_hold()


func _rail_games() -> void:
	SecondDisplay.toggle_view()


func _rail_stats() -> void:
	toggle_goals()


func _rail_settings() -> void:
	desk._open_settings()


func _show_note_tab(which: String) -> void:
	_note_tab = which
	if _page_work:
		_page_work.visible = which == "work"
	if _page_related:
		_page_related.visible = which == "related"
	if _page_resolution:
		_page_resolution.visible = which == "resolution"
	if _tab_work:
		_tab_work.theme_type_variation = "TabActive" if which == "work" else "TabIdle"
	if _tab_related:
		_tab_related.theme_type_variation = "TabActive" if which == "related" else "TabIdle"
	if _tab_resolve:
		_tab_resolve.theme_type_variation = "TabActive" if which == "resolution" else "TabIdle"


func _paint_tabs() -> void:
	if _tab_incident:
		_tab_incident.theme_type_variation = "TabActive" if _active_tab == "incident" else "TabIdle"
	if _tab_queue:
		_tab_queue.theme_type_variation = "TabActive" if _active_tab == "queue" else "TabIdle"
	if _tab_kb:
		_tab_kb.theme_type_variation = "TabActive" if _active_tab == "knowledge" else "TabIdle"
	_paint_rail("call", _active_tab == "incident")
	_paint_rail("queue", _active_tab == "queue")
	_paint_rail("knowledge", _active_tab == "knowledge")


func _paint_rail(id: String, on: bool) -> void:
	if not _rail_buttons.has(id):
		return
	_rail_buttons[id].theme_type_variation = "RailButtonOn" if on else "RailButton"


func _paint_status(phase: int) -> void:
	if desk._softphone_label:
		var who := "idle"
		if not desk._call.is_empty():
			if phase == 0:
				who = "ringing"
			elif phase == 8:
				who = "between calls"
			else:
				who = "live · %s" % desk._public_caller()
		desk._softphone_label.text = "Softphone: %s" % who
	if _status_right:
		if SecondDisplay.fallback_message != "":
			_status_right.text = SecondDisplay.fallback_message
		elif UserSettings.monitor_mode == "dual":
			_status_right.text = "Two screens · games on the other display"
		else:
			_status_right.text = "Single monitor · Tab to swap"


func _paint_incident_fields() -> void:
	if desk._inc_number == null:
		return
	var call: Dictionary = desk._call
	var open := bool(desk._identity_open)
	desk._inc_number.text = desk._public_ticket_id() if not call.is_empty() else "—"
	desk._ticket_id.text = desk._inc_number.text
	desk._inc_caller.text = desk._public_caller() if not call.is_empty() else "—"
	if open:
		desk._inc_category.text = _category(str(call.get("call_type", "")))
		desk._inc_priority.text = _priority(call)
		desk._inc_short.text = str(call.get("subject", ""))
	else:
		desk._inc_category.text = "—"
		desk._inc_priority.text = "—"
		desk._inc_short.text = "Hidden until you type the caller's name"
	desk._inc_group.text = "Service Desk · Floor 2"
	var phase := int(desk._phase)
	if desk._failed:
		desk._inc_state.text = "Flatline"
	elif phase == 7:
		desk._inc_state.text = "Closed"
	elif phase == 0:
		desk._inc_state.text = "New"
	elif phase == 8:
		desk._inc_state.text = "Waiting"
	elif call.is_empty():
		desk._inc_state.text = "—"
	else:
		desk._inc_state.text = "In progress"


func _fill_facts() -> void:
	var clues: Array = desk._clues
	var count := clues.size()
	if count == 0:
		var row: Dictionary = _fact_rows[0]
		row["root"].visible = _hit("Nothing solid yet")
		row["root"].theme_type_variation = "Surface2Panel"
		row["body"].text = "Nothing solid yet. Ask what they're on, what they see, and when it started." if desk._identity_open else "No facts yet."
		row["chip"].visible = false
		for i in range(1, _fact_rows.size()):
			_fact_rows[i]["root"].visible = false
	else:
		for i in _fact_rows.size():
			var row: Dictionary = _fact_rows[i]
			if i >= count:
				row["root"].visible = false
				continue
			var text := str(clues[i])
			var is_new := i == count - 1
			row["body"].text = text
			row["chip"].visible = is_new
			row["root"].theme_type_variation = "NewFact" if is_new else "Surface2Panel"
			row["root"].visible = _hit(text)
	_fill_unasked()
	if _kb_note:
		_kb_note.text = _note_text()


func _fill_unasked() -> void:
	var intake: Dictionary = desk._call.get("intake", {})
	var questions: Array = intake.get("questions", [])
	var shown := 0
	if desk._identity_open:
		for item in questions:
			if typeof(item) != TYPE_DICTIONARY or shown >= _unasked.size():
				continue
			var question: Dictionary = item
			if not bool(question.get("relevant", false)):
				continue
			var qid := str(question.get("id", ""))
			if qid in desk._asked_ids:
				continue
			var prompt := str(question.get("prompt", ""))
			var label: Label = _unasked[shown]
			label.text = "%s   ·   not asked yet" % prompt
			label.visible = _hit(prompt)
			shown += 1
	for i in range(shown, _unasked.size()):
		(_unasked[i] as Label).visible = false


func _fill_causes() -> void:
	var diag: Dictionary = desk._call.get("diagnose", {})
	var choices: Array = diag.get("choices", [])
	var unlocked := bool(desk._causes_unlocked)
	var picked := str(desk._diagnose_id)
	var ruled := 0
	var shown := 0
	for item in choices:
		if typeof(item) != TYPE_DICTIONARY or shown >= _cause_rows.size():
			continue
		var choice: Dictionary = item
		var row: Dictionary = _cause_rows[shown]
		var cid := str(choice.get("id", ""))
		var label := str(choice.get("text", ""))
		if not unlocked:
			label = str(choice.get("vague", "Possible cause — still vague"))
		var struck := picked != "" and cid != picked
		if struck:
			ruled += 1
		row["text"].text = "[s]%s[/s]" % _esc(label) if struck else _esc(label)
		row["mark"].text = "✕" if struck else ("✓" if picked != "" and cid == picked else "·")
		row["mark"].theme_type_variation = "DangerLabel" if struck else "FaintLabel"
		row["tag"].visible = picked != "" and cid == picked
		row["tag"].text = "picked"
		row["root"].visible = _hit(label)
		row["root"].theme_type_variation = "DangerSoft" if struck else "Surface2Panel"
		shown += 1
	for i in range(shown, _cause_rows.size()):
		_cause_rows[i]["root"].visible = false
	if _causes_head:
		if not desk._identity_open:
			_causes_head.text = "POSSIBLE CAUSES"
		elif not unlocked:
			_causes_head.text = "POSSIBLE CAUSES   ·   vague"
		elif picked != "":
			_causes_head.text = "POSSIBLE CAUSES   ·   %d ruled out" % ruled
		else:
			_causes_head.text = "POSSIBLE CAUSES"


func _fill_steps() -> void:
	var res: Dictionary = desk._call.get("resolve", {})
	var steps: Array = res.get("steps", [])
	var unlocked := _steps_unlocked()
	if _fix_lock:
		_fix_lock.visible = not unlocked
	var shown := 0
	if unlocked:
		for item in steps:
			if typeof(item) != TYPE_DICTIONARY or shown >= _step_rows.size():
				continue
			var step: Dictionary = item
			var sid := str(step.get("id", ""))
			var done: bool = sid in desk._completed_steps
			var label: Label = _step_rows[shown]
			label.text = "%s   %s" % ["☑" if done else "☐", str(step.get("text", "Step"))]
			label.theme_type_variation = "OkLabel" if done else ""
			label.visible = _hit(label.text)
			shown += 1
	for i in range(shown, _step_rows.size()):
		(_step_rows[i] as Label).visible = false


func _fill_related() -> void:
	var lines: Array = []
	var call: Dictionary = desk._call
	if bool(desk._identity_open):
		var sop: Dictionary = call.get("sop", {})
		if not sop.is_empty():
			lines.append("%s   %s" % [str(sop.get("kb_id", "KB")), str(sop.get("title", ""))])
		lines.append("This ticket   %s" % desk._public_ticket_id())
	var earlier := GameState.call_grades.size()
	lines.append("Caller history   %d earlier this shift" % earlier)
	for i in _related_rows.size():
		var label: Label = _related_rows[i]
		if i >= lines.size():
			label.visible = false
			continue
		label.text = str(lines[i])
		label.visible = _hit(label.text)


func _fill_queue() -> void:
	var waiting := _waiting_count()
	var phase := int(desk._phase) if desk else -1
	var limit := waiting
	if limit > _queue_rows.size():
		limit = _queue_rows.size()
	if waiting <= 0:
		var row: HBoxContainer = _queue_rows[0]
		row.visible = true
		(row.get_meta("who") as Label).text = "Queue clear"
		(row.get_meta("sub") as Label).text = "No one waiting"
		for i in range(1, _queue_rows.size()):
			(_queue_rows[i] as CanvasItem).visible = false
		return
	for i in _queue_rows.size():
		var row: HBoxContainer = _queue_rows[i]
		if i >= limit:
			row.visible = false
			continue
		row.visible = _hit("Unknown inbound")
		(row.get_meta("who") as Label).text = "Unknown · inbound"
		var sub := "Waiting"
		if i == 0 and phase == 0:
			sub = "Ringing"
		elif i == 0:
			sub = "Next up"
		(row.get_meta("sub") as Label).text = sub


func _fill_today() -> void:
	if _today_closed == null:
		return
	var grades: Array = GameState.call_grades
	_today_closed.text = str(grades.size())
	_today_grade.text = _avg_letter(grades)
	var hangs := 0
	for grade in grades:
		if typeof(grade) == TYPE_DICTIONARY and bool((grade as Dictionary).get("hung_up", false)):
			hangs += 1
	_today_hangs.text = str(hangs)


func _fill_goals() -> void:
	if _goals_title == null:
		return
	var pack := _goal_pack()
	var items: Array = pack["items"]
	var done_n := int(pack["done"])
	_goals_title.text = "Daily goals · %s" % GameState.day_label
	_goals_sub.text = "%d of 3 done · the bank updates at clock-out" % done_n
	for i in _goal_rows.size():
		var row: Dictionary = _goal_rows[i]
		var item: Dictionary = items[i]
		var done := bool(item["done"])
		row["mark"].text = "✓" if done else "☐"
		row["mark"].theme_type_variation = "OkLabel" if done else "FaintLabel"
		row["title"].text = str(item["title"])
		row["title"].theme_type_variation = "FaintLabel" if done else ""
		row["prog"].text = str(item["detail"])
	if _goals_btn:
		_goals_btn.text = "%s  %d/3" % ["✓" if done_n > 0 else "·", done_n]
	var accent := _DeskTheme.col(_tokens, "accent")
	var idle := _DeskTheme.col(_tokens, "border")
	for i in _pips.size():
		var pip: ColorRect = _pips[i]
		var on := i < items.size() and bool((items[i] as Dictionary)["done"])
		pip.color = accent if on else idle
	if _tip_label:
		var tip_index := GameState.day_index
		if tip_index < 0:
			tip_index = 0
		_tip_label.text = "Tip of the day: %s" % TIPS[tip_index % TIPS.size()]
	if _goal_caption:
		_goal_caption.text = "/ %s" % GameState.money(GameState.retirement_goal)


func _fill_resolution() -> void:
	if _resolution_label == null or desk == null:
		return
	if not _steps_unlocked():
		_resolution_label.text = "Resolution opens after the diagnosis."
		return
	var res: Dictionary = desk._call.get("resolve", {})
	var steps: Array = res.get("steps", [])
	var text := ""
	for item in steps:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var step: Dictionary = item
		var sid := str(step.get("id", ""))
		var mark := "done" if sid in desk._completed_steps else "open"
		text += "%s   %s\n" % [mark, str(step.get("text", ""))]
	if not desk._cached_grade.is_empty():
		text += "Grade %s" % str(desk._cached_grade.get("letter", ""))
	_resolution_label.text = text.strip_edges()


func _goal_pack() -> Dictionary:
	var grades: Array = GameState.call_grades
	var non_d := 0
	var any_d := false
	for grade in grades:
		if typeof(grade) != TYPE_DICTIONARY:
			continue
		if str((grade as Dictionary).get("letter", "")) == "D":
			any_d = true
		else:
			non_d += 1
	var clean_done := non_d >= 3 and not any_d
	var clean_detail := "missed" if any_d else ("%d / 3" % non_d)
	var stress_now := int(round(GameState.stress))
	var stress_done: bool = int(desk._phase) == 7 and bool(desk._is_last_call) and stress_now < 70
	var total: int = desk._call_total if desk._call_total > 0 else 8
	var closed := grades.size()
	var close_done: bool = closed >= total and total > 0
	return {
		"done": int(clean_done) + int(stress_done) + int(close_done),
		"items": [
			{"title": "Take 3 calls without a D", "done": clean_done, "detail": clean_detail if not clean_done else "done"},
			{"title": "Finish with stress under 70", "done": stress_done, "detail": "now %d" % stress_now},
			{"title": "Close %d calls → payday" % total, "done": close_done, "detail": "%d / %d" % [closed, total]},
		],
	}


func _note_text() -> String:
	if not desk._identity_open:
		return "Directory, issue, and the KB stay locked until the name matches."
	if not desk._causes_unlocked:
		var left: int = int(desk._info_need) - int(desk._info_relevant)
		if left < 0:
			left = 0
		var suffix := "" if left == 1 else "s"
		return "%d more useful answer%s before the cause list is the real one." % [left, suffix]
	var sop: Dictionary = desk._call.get("sop", {})
	var warn := str(sop.get("warn", ""))
	if warn != "":
		return warn
	return "Follow the fix steps in order."


func _steps_unlocked() -> bool:
	var phase := int(desk._phase)
	if desk._completed_steps.size() > 0:
		return true
	return phase == 5 or phase == 6 or phase == 7 or phase == 8 or phase == 9


func _waiting_count() -> int:
	if desk == null:
		return 0
	var rest: int = int(desk._call_total) - int(desk._call_index)
	if rest < 0:
		rest = 0
	if int(desk._phase) == 0 and not desk._call.is_empty():
		return rest + 1
	return rest


func _step_index(phase: int) -> int:
	if phase == 1:
		return 0
	if phase == 2:
		return 1
	if phase == 3:
		return 2
	if phase == 4:
		return 3
	if phase == 5:
		return 4
	if phase == 6 or phase == 7:
		return 5
	if phase == 8:
		return 6
	return -1


func _state_text(phase: int) -> String:
	if desk._failed:
		return "Flatline"
	if desk._on_hold:
		return "On hold"
	if phase == 0:
		return "Ringing" if not desk._call.is_empty() else "Idle"
	if phase == 1:
		return "On call · Greet"
	if phase == 2:
		return "On call · Identify"
	if phase == 3:
		return "On call · Gather info"
	if phase == 4:
		return "On call · Diagnose"
	if phase == 5:
		return "On call · Fix"
	if phase == 6:
		return "On call · Close"
	if phase == 7:
		return "Call closed"
	if phase == 8:
		return "Between calls"
	return "Idle"


func _response_text(phase: int) -> String:
	if desk._on_hold:
		return "On hold · the call clock keeps running"
	if phase == 0:
		return "Incoming call · accept or decline"
	if phase == 1:
		return "Greet the caller"
	if phase == 2:
		return "Identify · type the caller's name"
	if phase == 3:
		return "Gather info · ask a question"
	if phase == 4:
		return "Diagnose · pick a cause"
	if phase == 5:
		return "Fix · follow the steps"
	if phase == 6:
		return "Close the call"
	if phase == 7:
		return "Call grade"
	if phase == 8:
		return "Between calls"
	return "Desk idle"


func _category(call_type: String) -> String:
	if call_type == "password_reset":
		return "Password"
	if call_type == "vpn":
		return "Network · VPN"
	if call_type == "wifi":
		return "Network · Wi-Fi"
	if call_type == "printer":
		return "Printer"
	if call_type == "software":
		return "Software"
	if call_type == "email":
		return "Email"
	if call_type == "fileshare":
		return "File share"
	if call_type == "badge":
		return "Badge"
	if call_type == "outage":
		return "Outage"
	if call_type == "":
		return "—"
	return call_type.capitalize()


func _priority(call: Dictionary) -> String:
	if bool(call.get("vip", false)):
		return "1 · High"
	var diff := str(call.get("difficulty", "medium"))
	if diff == "hard" or diff == "high":
		return "2 · High"
	if diff == "low" or diff == "easy":
		return "4 · Low"
	return "3 · Moderate"


func _avg_letter(grades: Array) -> String:
	if grades.is_empty():
		return "—"
	var total := 0
	var count := 0
	for grade in grades:
		if typeof(grade) != TYPE_DICTIONARY:
			continue
		var letter := str((grade as Dictionary).get("letter", "D"))
		var value := 1
		if letter == "S":
			value = 5
		elif letter == "A":
			value = 4
		elif letter == "B":
			value = 3
		elif letter == "C":
			value = 2
		total += value
		count += 1
	if count == 0:
		return "—"
	var avg := float(total) / float(count)
	var best := "D"
	var best_gap := 100.0
	var scale := {"S": 5.0, "A": 4.0, "B": 3.0, "C": 2.0, "D": 1.0}
	for key in scale.keys():
		var gap := absf(float(scale[key]) - avg)
		if gap < best_gap:
			best_gap = gap
			best = str(key)
	return best


func _paint_stress_frame() -> void:
	if _stress_panel == null:
		return
	var key := _theme_applied + ":" + str(_band)
	if key == _frame_key:
		return
	_frame_key = key
	var border := _DeskTheme.col(_tokens, "border")
	if _band == 1:
		border = _DeskTheme.col(_tokens, "warn")
	elif _band >= 2:
		border = _DeskTheme.col(_tokens, "danger")
	elif _band == 0:
		border = _DeskTheme.col(_tokens, "ok")
	var box := _DeskTheme._box(_theme_applied if _theme_applied != "" else "dark", _DeskTheme.col(_tokens, "surface"), border, int(_tokens.get("radius", 8)), 2 if _band > 0 else 1, 8)
	_stress_panel.add_theme_stylebox_override("panel", box)


func _open_goals() -> void:
	_fill_goals()
	_goals_open = true
	_goals_popup.visible = true
	call_deferred("_place_goals")


func _close_goals() -> void:
	_goals_open = false
	if _goals_popup:
		_goals_popup.visible = false


func _place_goals() -> void:
	if _goals_btn == null or _goals_popup == null:
		return
	var btn_rect := _goals_btn.get_global_rect()
	var width := 360.0
	var x := btn_rect.position.x + btn_rect.size.x - width
	if x < 8.0:
		x = 8.0
	_goals_popup.global_position = Vector2(x, btn_rect.position.y + btn_rect.size.y + 6.0)


func _write_feed(index: int, author: String, body: String, kind: String) -> void:
	var row: Dictionary = _feed_rows[index]
	row["used"] = true
	row["kind"] = kind
	row["blob"] = author + " " + body
	row["author"].text = author
	row["time"].text = GameState.clock_text()
	row["body"].text = body
	if kind == "you":
		row["author"].theme_type_variation = "InfoLabel"
	elif kind == "caller":
		row["author"].theme_type_variation = "AccentLabel"
	else:
		row["author"].theme_type_variation = "MutedLabel"
	row["root"].visible = _hit(str(row["blob"]))


func _copy_feed(dst_index: int, src_index: int) -> void:
	var dst: Dictionary = _feed_rows[dst_index]
	var src: Dictionary = _feed_rows[src_index]
	dst["used"] = src["used"]
	dst["kind"] = src["kind"]
	dst["blob"] = src["blob"]
	dst["author"].text = src["author"].text
	dst["author"].theme_type_variation = src["author"].theme_type_variation
	dst["time"].text = src["time"].text
	dst["body"].text = src["body"].text
	dst["root"].visible = src["root"].visible


func _scroll_feed() -> void:
	if _feed_scroll:
		_feed_scroll.scroll_vertical = int(_feed_scroll.get_v_scroll_bar().max_value)


func _hit(text: String) -> bool:
	if _query == "":
		return true
	return text.to_lower().find(_query) >= 0


func _esc(text: String) -> String:
	return text.replace("[", "(").replace("]", ")")


func _fmt_clock(seconds: int) -> String:
	var sec := seconds
	if sec < 0:
		sec = 0
	return "%d:%02d" % [int(sec / 60), sec % 60]


func _show_edit_chrome(on: bool) -> void:
	if _shortcut_bar:
		_shortcut_bar.visible = not on
	if _edit_bar:
		_edit_bar.visible = on
	if _edit_btn:
		_edit_btn.theme_type_variation = "PrimaryButton" if on else "HeaderButton"
	for id_key in _widgets.keys():
		_widgets[id_key].set_edit_mode(on)
	for col in [_col_left, _col_center, _col_right]:
		if col != null and col.drop_pad != null:
			col.drop_pad.visible = on
	_refresh_preset_buttons()


func _refresh_preset_buttons() -> void:
	for key in _preset_buttons.keys():
		var button: Button = _preset_buttons[key]
		button.theme_type_variation = "PrimaryButton" if str(key) == _preset else "GhostButton"


func _apply_state(state: Dictionary) -> void:
	_preset = str(state.get("preset", "default"))
	_compact = bool(state.get("compact", false))
	_fill(state.get("left", []), state.get("center", []), state.get("right", []))
	_apply_ratios()
	_refresh_preset_buttons()


func _fill(left: Array, center: Array, right: Array) -> void:
	_place_list(_col_left, left)
	_place_list(_col_center, center)
	_place_list(_col_right, right)


func _place_list(col, ids: Array) -> void:
	if col == null:
		return
	var pad: Node = col.drop_pad
	for id in ids:
		if not _widgets.has(str(id)):
			continue
		var widget: Node = _widgets[str(id)]
		if widget.get_parent():
			widget.get_parent().remove_child(widget)
		col.add_child(widget)
		if pad != null:
			col.move_child(widget, pad.get_index())
	if pad != null:
		col.move_child(pad, col.get_child_count() - 1)


func _apply_ratios() -> void:
	if _col_left == null:
		return
	_col_left.size_flags_stretch_ratio = 0.86 if _compact else 1.05
	_col_center.size_flags_stretch_ratio = 1.72 if _compact else 1.42
	_col_right.size_flags_stretch_ratio = 0.8 if _compact else 0.98
	if _columns:
		_columns.add_theme_constant_override("separation", 4 if _compact else 8)
	if _rail:
		_rail.custom_minimum_size = Vector2(52 if _compact else 64, 0)


func _ids(col: Node) -> Array:
	var out: Array = []
	if col == null:
		return out
	for child in col.get_children():
		if child.has_meta("widget_id"):
			out.append(str(child.get_meta("widget_id")))
	return out


func _capture() -> Dictionary:
	return {
		"preset": _preset,
		"compact": _compact,
		"left": _ids(_col_left),
		"center": _ids(_col_center),
		"right": _ids(_col_right),
	}


func _sig(state: Dictionary) -> String:
	return "%s|%s|%s|%s|%s" % [
		str(state.get("preset", "")),
		str(state.get("compact", false)),
		_DeskLayout.join_csv(state.get("left", [])),
		_DeskLayout.join_csv(state.get("center", [])),
		_DeskLayout.join_csv(state.get("right", [])),
	]
