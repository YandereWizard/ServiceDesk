extends Node
## Screenshots of the three games and both monitor layouts.
## xvfb-run godot --path . res://tools/shot_minigames.tscn


func _ready() -> void:
	_run()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute("/opt/cursor/artifacts")
	var snap_bank: int = GameState.bank
	var snap_days: int = GameState.days_completed
	var snap_index: int = GameState.day_index
	var snap_calls: int = GameState.calls_taken
	var snap_deaths: int = GameState.stress_deaths
	var snap_mg: Dictionary = GameState.mg_snapshot()
	var snap_mode: String = UserSettings.monitor_mode
	var snap_prompted: bool = UserSettings.monitor_prompted
	var snap_window: bool = UserSettings.second_window_enabled
	var snap_full: bool = UserSettings.monitor_fullscreen
	var snap_split: bool = UserSettings.monitor_split
	var snap_screen: int = UserSettings.second_screen_index
	var snap_chosen: bool = UserSettings.screen_chosen
	SecondDisplay.suppress_prompt = true
	SecondDisplay.fallback_enabled = true
	SecondDisplay.force_window = false
	UserSettings.set_monitor_fullscreen(false)
	UserSettings.set_monitor_split(false)
	UserSettings.set_monitor_mode("single")
	await get_tree().process_frame
	SecondDisplay.show_monitor()
	SecondDisplay.push_strip("Morgan Ellery", "DIAGNOSE", 0.62, false, 22.0)
	var desk: DeskHud = load("res://scenes/desk_hud.tscn").instantiate() as DeskHud
	desk.fast_timers = true
	desk.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(desk)
	GameState.begin_day(CallData.read_json("res://data/shift_monday.json"))
	desk.set_queue_info(2, 8, false)
	desk.start_call("res://data/calls/password_purge.json")
	var screen = SecondDisplay.screen
	screen._show_picker()
	await _shot("12-picker")
	screen.show_game("slicer")
	for _i in 40:
		await get_tree().process_frame
	await _shot("13-slicer")
	screen.show_game("saucer")
	screen.saucer.set_autoplay(false)
	screen.saucer.debug_start()
	screen.saucer.debug_spawn_at(0, 220.0, 180.0)
	screen.saucer.debug_spawn_at(1, 700.0, 360.0)
	screen.saucer.debug_spawn_at(0, 460.0, 140.0)
	for _j in 25:
		await get_tree().process_frame
	await _shot("14-saucer")
	screen.show_game("td")
	screen.td.select_type(0)
	screen.td.click(Vector2(160.0, 96.0))
	screen.td.select_type(1)
	screen.td.click(Vector2(640.0, 400.0))
	screen.td.call_wave_early()
	for _k in 35:
		await get_tree().process_frame
	await _shot("15-tower")
	if SecondDisplay._toast_label:
		SecondDisplay._toast_label.visible = false
	SecondDisplay.show_desk()
	await _shot("16-desk-tabs")
	DisplayServer.window_set_size(Vector2i(1680, 720))
	get_window().size = Vector2i(1680, 720)
	await get_tree().process_frame
	await get_tree().process_frame
	UserSettings.set_monitor_split(true)
	desk.anchor_right = 0.5
	SecondDisplay.apply_mode()
	for _s in 8:
		await get_tree().process_frame
	print("VIEWPORT ", get_viewport().get_visible_rect().size, " SPLIT ", SecondDisplay.desk_is_split())
	await _shot("17-split")
	UserSettings.set_monitor_split(false)
	desk.anchor_right = 1.0
	DisplayServer.window_set_size(Vector2i(1280, 720))
	get_window().size = Vector2i(1280, 720)
	await get_tree().process_frame
	await get_tree().process_frame
	SecondDisplay.force_window = true
	SecondDisplay.fallback_enabled = false
	UserSettings.set_monitor_mode("dual")
	for _d in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var win: Image = SecondDisplay.window_image()
	if win == null:
		push_error("dual window had no image")
	else:
		win.save_png("/opt/cursor/artifacts/18-dual-window.png")
		print("saved 18-dual-window")
	await _shot("19-desk-while-dual")
	screen._show_picker()
	GameState.bank = snap_bank
	GameState.days_completed = snap_days
	GameState.day_index = snap_index
	GameState.calls_taken = snap_calls
	GameState.stress_deaths = snap_deaths
	GameState.save_career()
	GameState.mg_restore(snap_mg)
	GameState.save_career()
	SecondDisplay.force_window = false
	UserSettings.monitor_mode = snap_mode
	UserSettings.monitor_prompted = snap_prompted
	UserSettings.second_window_enabled = snap_window
	UserSettings.monitor_fullscreen = snap_full
	UserSettings.monitor_split = snap_split
	UserSettings.second_screen_index = snap_screen
	UserSettings.screen_chosen = snap_chosen
	UserSettings.save_to_disk()
	print("MINIGAME_SHOTS_DONE")
	get_tree().quit(0)


func _shot(name: String) -> void:
	for _i in 2:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var tex: ViewportTexture = get_viewport().get_texture()
	if tex == null:
		push_error("no viewport texture for %s" % name)
		return
	var img: Image = tex.get_image()
	if img == null:
		push_error("no image for %s" % name)
		return
	img.save_png("/opt/cursor/artifacts/%s.png" % name)
	print("saved ", name, " ", img.get_width(), "x", img.get_height())
