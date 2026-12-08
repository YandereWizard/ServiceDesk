extends Node
## Saves HelpNow screenshots for the three themes and edit-layout mode.
## godot --path . res://tools/shot_helpnow.tscn


const _CallData = preload("res://scripts/call_data.gd")


func _ready() -> void:
	_shoot()


func _shoot() -> void:
	UserSettings.monitor_prompted = true
	UserSettings.set_monitor_mode("single", false)
	UserSettings.set_theme_id("dark", false)
	UserSettings.set_layout("default", false, "call,knowledge", "incident", "stress,queue", false)
	var tuesday: Dictionary = _CallData.read_json("res://data/shift_tuesday.json")
	GameState.day_index = 1
	GameState.begin_day(tuesday)
	GameState.bank = 412
	GameState.day_index = 1
	for _i in 3:
		GameState.record_grade({
			"letter": "A",
			"points": 88,
			"bonus": 48,
			"ticket_id": "NW-shot",
		})
	GameState.add_stress(44.0)
	GameState.real_elapsed = 102.0 / 0.7
	GameState._clock_bucket = int(GameState.real_elapsed)
	var window := get_window()
	if window:
		window.size = Vector2i(1600, 900)
	var scene: PackedScene = load("res://scenes/desk_hud.tscn")
	var desk: DeskHud = scene.instantiate() as DeskHud
	desk.fast_timers = true
	add_child(desk)
	await get_tree().process_frame
	await get_tree().process_frame
	desk.set_queue_info(4, 8, false)
	desk._on_clock(GameState.clock_text())
	desk._refresh_economy()
	desk.start_call("res://data/calls/password_priya.json")
	desk._on_accept_pressed()
	desk._greet_edit.text = "Hi, how can I help?"
	desk._on_greet_submit()
	if not await _wait(desk, DeskHud.Phase.NAME_CHECK):
		push_error("shot: name phase")
		get_tree().quit(1)
		return
	desk._name_edit.text = "Priya Raman"
	desk._on_name_submit()
	if not await _wait(desk, DeskHud.Phase.INTAKE):
		push_error("shot: intake phase")
		get_tree().quit(1)
		return
	var call: Dictionary = _CallData.read_json("res://data/calls/password_priya.json")
	var intake: Dictionary = call.get("intake", {})
	for question in intake.get("questions", []):
		if typeof(question) == TYPE_DICTIONARY and bool((question as Dictionary).get("relevant", false)):
			desk._on_intake_question(question)
			break
	if not await _wait(desk, DeskHud.Phase.INTAKE):
		push_error("shot: still in intake")
		get_tree().quit(1)
		return
	var gap := 64.0 - GameState.stress
	if gap > 0.1:
		GameState.add_stress(gap)
	desk._elapsed = 48.0
	desk._shown_sec = 48
	desk._clock_label.text = desk._format_clock(48.0)
	desk._view.set_call_clock(48, int(desk._call.get("target_seconds", 80)))
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_save("helpnow-dark")
	UserSettings.set_theme_id("light", false)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_save("helpnow-light")
	UserSettings.set_theme_id("win98", false)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_save("helpnow-win98")
	UserSettings.set_theme_id("dark", false)
	desk.open_edit_layout()
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_save("helpnow-edit-layout")
	get_tree().quit(0)


func _save(file_name: String) -> void:
	var image := get_viewport().get_texture().get_image()
	var path := "/opt/cursor/artifacts/%s.png" % file_name
	var err := image.save_png(path)
	print("SHOT %s %s %dx%d" % [path, err, image.get_width(), image.get_height()])


func _wait(desk: DeskHud, phase: int) -> bool:
	for _i in 60:
		if int(desk._phase) == phase and not desk._busy:
			return true
		await get_tree().process_frame
	return false
