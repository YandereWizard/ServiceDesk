extends Control
## Boot root: HelpNow menu, slim desk, end-of-day report, or the death screen.


var _shift: Dictionary = {}
var _desk: SlimDesk = null
var _mode: String = "menu"
var _report: Dictionary = {}


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	GameState.shift_failed.connect(_on_shift_failed)
	if not get_viewport().size_changed.is_connected(_apply_monitor_layout):
		get_viewport().size_changed.connect(_apply_monitor_layout)
	if not SecondDisplay.layout_changed.is_connected(_apply_monitor_layout):
		SecondDisplay.layout_changed.connect(_apply_monitor_layout)
	_show_menu()


func _apply_monitor_layout() -> void:
	var split := SecondDisplay.desk_is_split()
	for child in get_children():
		if not (child is Control):
			continue
		child.anchor_left = 0.0
		child.anchor_top = 0.0
		child.anchor_bottom = 1.0
		child.anchor_right = 0.5 if split else 1.0
		child.offset_left = 0.0
		child.offset_top = 0.0
		child.offset_right = 0.0
		child.offset_bottom = 0.0


func _show_menu() -> void:
	_mode = "menu"
	_desk = null
	_clear_children()
	await get_tree().process_frame
	var screen := MainMenu.new()
	screen.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	screen.continue_game.connect(_on_continue)
	screen.new_game.connect(_on_new_game)
	screen.quit_game.connect(func() -> void: get_tree().quit())
	add_child(screen)
	_apply_monitor_layout()


func _on_new_game() -> void:
	GameState.reset_career()
	call_deferred("_boot_morning")


func _on_continue(data: Dictionary) -> void:
	call_deferred("_boot_from_save", data)


func _boot_from_save(data: Dictionary) -> void:
	var mid := bool(data.get("shift_active", false))
	var queue: Variant = data.get("queue", [])
	var queued := typeof(queue) == TYPE_ARRAY and not (queue as Array).is_empty()
	SaveSlots.apply(data)
	if mid and queued:
		_mode = "desk"
		await _mount_desk()
		if _desk:
			_desk.resume_shift(data)
		return
	await _boot_morning()


func _boot_morning() -> void:
	_mode = "desk"
	var callbacks: Array = GameState.callbacks_at_day_start.duplicate()
	_shift = CallLoop.build_shift(GameState.day_index, callbacks)
	var calls: Array = _shift.get("calls", [])
	if calls.is_empty():
		_show_boot_error("This morning has no calls.")
		return
	await _mount_desk()
	if _desk:
		_desk.start_morning(_shift)


func _mount_desk() -> void:
	_desk = null
	_clear_children()
	await get_tree().process_frame
	if _mode != "desk":
		return
	var desk := SlimDesk.new()
	desk.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	desk.day_finished.connect(_on_day_finished)
	desk.quit_to_menu.connect(func() -> void: call_deferred("_show_menu"))
	_desk = desk
	add_child(desk)
	_apply_monitor_layout()


func _on_day_finished(metrics: Dictionary) -> void:
	if _mode != "desk":
		return
	_report = metrics
	_mode = "summary"
	call_deferred("_boot_summary")


func _on_shift_failed() -> void:
	if _mode != "desk":
		return
	_mode = "death"
	call_deferred("_boot_death")


func _boot_summary() -> void:
	var payload: Dictionary = GameState.bank_day()
	for key in _report.keys():
		payload[key] = _report[key]
	var snap := SaveSlots.capture({"shift_active": false, "last_report": _report})
	SaveSlots.write_slot(SaveSlots.AUTO, snap)
	_desk = null
	_clear_children()
	await get_tree().process_frame
	var screen := DaySummary.new()
	screen.clocked_out.connect(func() -> void: call_deferred("_show_menu"))
	screen.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(screen)
	_apply_monitor_layout()
	screen.setup(payload)


func _boot_death() -> void:
	GameState.note_death()
	var snap: Dictionary = GameState.death_snapshot()
	_desk = null
	_clear_children()
	await get_tree().process_frame
	var screen := DeathScreen.new()
	screen.restart_morning.connect(func() -> void: call_deferred("_boot_morning"))
	screen.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(screen)
	_apply_monitor_layout()
	screen.setup(snap)


func _clear_children() -> void:
	for child in get_children():
		child.queue_free()


func _show_boot_error(message: String) -> void:
	push_error(message)
	var bg := ColorRect.new()
	bg.color = Color("121820")
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(bg)
	var label := Label.new()
	label.text = "Service Desk boot error\n\n%s" % message
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_color_override("font_color", Color("e0a030"))
	add_child(label)
