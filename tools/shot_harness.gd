extends Node
## Dev-only screenshots of a Monday. Not part of the game.
## xvfb-run godot --path . res://tools/shot_harness.tscn


func _ready() -> void:
	_run()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute("/opt/cursor/artifacts")
	var start: PackedScene = load("res://scenes/shift_start.tscn")
	var screen: Control = start.instantiate()
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(screen)
	await _shot("01-clock-in")
	screen.queue_free()
	await get_tree().process_frame

	GameState.begin_day(CallData.read_json("res://data/shift_monday.json"))
	var desk: DeskHud = load("res://scenes/desk_hud.tscn").instantiate() as DeskHud
	desk.fast_timers = true
	desk.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(desk)
	desk.set_queue_info(1, 8, false)
	desk.start_call("res://data/calls/password_purge.json")
	await _shot("02-incoming-call")
	desk._on_accept_pressed()
	await _shot("03-greet")
	desk._greet_edit.text = "Hi, how can I help?"
	desk._on_greet_submit()
	await _until(desk, DeskHud.Phase.NAME_CHECK)
	await _shot("04-name-check")
	desk._name_edit.text = "Morgan Ellery"
	desk._on_name_submit()
	await _until(desk, DeskHud.Phase.DIAGNOSE)
	await _shot("05-diagnose-and-kb")
	var call: Dictionary = CallData.read_json("res://data/calls/password_purge.json")
	for choice in call.get("diagnose", {}).get("choices", []):
		if typeof(choice) == TYPE_DICTIONARY and bool((choice as Dictionary).get("correct", false)):
			desk._on_diagnose_choice(choice as Dictionary)
			break
	await _until(desk, DeskHud.Phase.RESOLVE)
	await _shot("06-resolve-sop")
	desk._begin_hold()
	await _shot("07-hold-sorter")
	desk._end_hold(false)
	var count: int = desk._checklist.get_child_count()
	for i in count:
		var btn: Button = desk._checklist.get_child(i) as Button
		btn.pressed.emit()
		await get_tree().process_frame
	await _until(desk, DeskHud.Phase.CLOSE)
	await _shot("08-close")
	var close_btn: Button = desk._choices.get_child(0) as Button
	close_btn.pressed.emit()
	await _until(desk, DeskHud.Phase.GRADE)
	await _shot("09-grade")
	desk.queue_free()
	await get_tree().process_frame

	var summary := DaySummary.new()
	summary.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(summary)
	summary.setup({
		"day_label": "Monday",
		"base_pay": 186,
		"bonus": 412,
		"total": 598,
		"bank": 598,
		"days_completed": 1,
		"retirement_goal": 3000000,
		"clock": "5:12 PM",
		"grades": GameState.grades_copy(),
	})
	await _shot("10-end-of-day")
	summary.queue_free()
	await get_tree().process_frame

	GameState.begin_day(CallData.read_json("res://data/shift_monday.json"))
	GameState.add_stress(200.0)
	var death := DeathScreen.new()
	death.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(death)
	death.setup(GameState.death_snapshot())
	await _shot("11-stress-death")
	# Don't leave the smoke deposit in the career file.
	GameState.bank = 0
	GameState.days_completed = 0
	GameState.save_career()
	print("SHOTS_DONE")
	get_tree().quit(0)


func _until(desk: DeskHud, phase: int) -> void:
	var n := 0
	while int(desk._phase) != phase and n < 90:
		await get_tree().process_frame
		n += 1
	if int(desk._phase) != phase:
		push_error("stuck in phase %d wanted %d" % [int(desk._phase), phase])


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
	print("saved ", name)
