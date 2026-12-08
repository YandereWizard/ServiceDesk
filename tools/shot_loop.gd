extends Node
## Screenshots of the slim desk loop.
## godot --path . res://tools/shot_loop.tscn


func _ready() -> void:
	_shoot()


func _shoot() -> void:
	UserSettings.monitor_prompted = true
	UserSettings.set_monitor_mode("single", false)
	UserSettings.set_theme_id("dark", false)
	var window := get_window()
	if window:
		window.mode = Window.MODE_WINDOWED
		window.size = Vector2i(1280, 720)
	var snap_bank := GameState.bank
	var snap_days := GameState.days_completed
	var snap_index := GameState.day_index
	var snap_combo := GameState.combo
	var snap_max := GameState.max_combo
	var snap_start := GameState.combo_at_day_start
	var snap_cb: Array = GameState.callbacks_at_day_start.duplicate()
	var snap_mg: Dictionary = GameState.mg_snapshot()

	var menu := MainMenu.new()
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(menu)
	await _frames(3)
	await _grab("menu")
	menu._open_settings()
	await _frames(3)
	await _grab("settings")
	if menu._settings and menu._settings.has_method("_close"):
		menu._settings._close()
	menu.queue_free()
	await _frames(2)

	var shift: Dictionary = CallLoop.build_shift(0, [])
	var desk := SlimDesk.new()
	desk.fast_timers = true
	desk.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(desk)
	await _frames(2)
	desk.start_morning(shift)
	await get_tree().process_frame
	desk.debug_pose_answer()
	await RenderingServer.frame_post_draw
	await _grab("ringing")
	var call := desk.current_call()
	desk.debug_answer()
	await _frames(2)
	desk.debug_greeting("Thank you for contacting Northwave Service Desk, how can I help?")
	await _frames(2)
	await _grab("greeting-toast")
	desk.debug_show_you("Thank you for contacting the service desk, how can I help?")
	await _frames(2)
	await _grab("live-transcript")
	desk.debug_name(str(call.get("caller_name", "")))
	desk.debug_ask_relevant()
	await _frames(2)
	if desk._notes_scroll:
		desk._notes_scroll.scroll_vertical = 9999
	await _frames(1)
	await _grab("notes")
	await _grab("simple-call")

	var complex: Dictionary = CallLoop.find_call("cx_outlook_search").duplicate(true)
	complex["patience"] = 200
	desk.start_morning({
		"label": "Monday",
		"base_pay": 186,
		"retirement_goal": 3000000,
		"start_stress": 16,
		"calls": [complex],
	})
	desk.debug_answer()
	desk.debug_greeting("Thank you for contacting Northwave Service Desk, how can I help?")
	desk.debug_name(str(complex.get("caller_name", "")))
	desk.debug_ask_relevant()
	desk.debug_search_best()
	await _frames(2)
	await _grab("kb-search")
	var missed: Dictionary = CallLoop.find_call("lock_priya").duplicate(true)
	missed["patience"] = 200
	desk.start_morning({
		"label": "Monday",
		"base_pay": 186,
		"retirement_goal": 3000000,
		"start_stress": 16,
		"calls": [missed],
	})
	desk.debug_answer()
	desk.debug_greeting("Thank you for contacting Northwave Service Desk, how can I help?")
	desk.debug_name("Nope")
	desk.debug_name("Nope")
	desk.debug_name("Nope")
	await _frames(2)
	await _grab("lookup")
	desk.queue_free()
	await _frames(2)

	GameState.combo = 4
	GameState.max_combo = 4
	var summary := DaySummary.new()
	summary.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(summary)
	summary.setup({
		"day_label": "Monday",
		"base_pay": 186,
		"bonus": 248,
		"total": 434,
		"bank": 434,
		"days_completed": 1,
		"retirement_goal": 3000000,
		"clock": "9:42 AM",
		"handle_seconds": 312,
		"fcr": 83.0,
		"rating": 4.6,
		"streak": 4,
		"incidents": [],
		"grades": [
			{"letter": "S", "bonus": 46, "ticket_id": "INC0022014", "caller_name": "Priya Raman", "title": "Account locked", "reasons": ["Unlocked the right account."], "roast": "Clean close."},
			{"letter": "A", "bonus": 42, "ticket_id": "INC0010482", "caller_name": "Morgan Ellery", "title": "Password expired", "reasons": ["Reset landed."], "roast": "Solid enough."},
		],
	})
	await _frames(3)
	await _grab("end-of-day")

	GameState.bank = snap_bank
	GameState.days_completed = snap_days
	GameState.day_index = snap_index
	GameState.combo = snap_combo
	GameState.max_combo = snap_max
	GameState.combo_at_day_start = snap_start
	GameState.callbacks_at_day_start = snap_cb
	GameState.pending_callbacks = snap_cb.duplicate()
	GameState.mg_restore(snap_mg)
	get_tree().quit(0)


func _frames(count: int) -> void:
	for _i in count:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw


func _grab(file_name: String) -> void:
	var image := get_viewport().get_texture().get_image()
	var path := "/opt/cursor/artifacts/%s.png" % file_name
	var err := image.save_png(path)
	print("SHOT %s %s %dx%d" % [path, err, image.get_width(), image.get_height()])
