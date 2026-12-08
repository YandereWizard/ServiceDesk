extends Node
## Headless Monday checks. Launch with:
## godot --headless --path . res://scenes/smoke.tscn


func _ready() -> void:
	_run()


func _run() -> void:
	var errors := 0
	var snap_bank := GameState.bank
	var snap_days := GameState.days_completed
	var snap_index := GameState.day_index
	var snap_calls := GameState.calls_taken
	var snap_deaths := GameState.stress_deaths
	var snap_combo := GameState.combo
	var snap_max_combo := GameState.max_combo
	var snap_combo_start := GameState.combo_at_day_start
	var snap_callbacks: Array = GameState.callbacks_at_day_start.duplicate()
	var snap_mg: Dictionary = GameState.mg_snapshot()
	var snap_mode := UserSettings.monitor_mode
	var snap_prompted := UserSettings.monitor_prompted
	var snap_window := UserSettings.second_window_enabled
	var snap_full := UserSettings.monitor_fullscreen
	var snap_split := UserSettings.monitor_split
	var snap_screen := UserSettings.second_screen_index
	var snap_chosen := UserSettings.screen_chosen
	var snap_theme := UserSettings.theme_id
	var snap_preset := UserSettings.layout_preset
	var snap_compact := UserSettings.layout_compact
	var snap_left := UserSettings.layout_left
	var snap_center := UserSettings.layout_center
	var snap_right := UserSettings.layout_right
	errors += _test_rules()
	errors += _test_files()
	errors += _test_voice_guard()
	errors += _test_hold()
	errors += await _test_perfect_call("res://data/calls/password_purge.json", "Morgan Ellery", false)
	errors += await _test_perfect_call("res://data/calls/outage_harper.json", "Harper Quinn", true)
	errors += await _test_perfect_call("res://data/calls/email_nora.json", "Nora Patel", false)
	errors += await _test_break()
	errors += _test_stt()
	errors += await _test_minigames()
	errors += _test_economy()
	errors += _test_themes()
	errors += await _test_shell()
	errors += _test_loop_data()
	errors += await _test_ptt_and_name_repeat()
	errors += await _test_loop_day()
	GameState.bank = snap_bank
	GameState.days_completed = snap_days
	GameState.day_index = snap_index
	GameState.calls_taken = snap_calls
	GameState.stress_deaths = snap_deaths
	GameState.combo = snap_combo
	GameState.max_combo = snap_max_combo
	GameState.combo_at_day_start = snap_combo_start
	GameState.callbacks_at_day_start = snap_callbacks
	GameState.pending_callbacks = snap_callbacks.duplicate()
	GameState.save_career()
	GameState.mg_restore(snap_mg)
	UserSettings.monitor_mode = snap_mode
	UserSettings.monitor_prompted = snap_prompted
	UserSettings.second_window_enabled = snap_window
	UserSettings.monitor_fullscreen = snap_full
	UserSettings.monitor_split = snap_split
	UserSettings.second_screen_index = snap_screen
	UserSettings.screen_chosen = snap_chosen
	UserSettings.theme_id = snap_theme
	UserSettings.layout_preset = snap_preset
	UserSettings.layout_compact = snap_compact
	UserSettings.layout_left = snap_left
	UserSettings.layout_center = snap_center
	UserSettings.layout_right = snap_right
	UserSettings.save_to_disk()
	print("SMOKE_ERRORS %d" % errors)
	# The audio server drops the last clips a few frames after the player stops.
	for _i in 8:
		await get_tree().process_frame
	get_tree().quit(errors)


func _test_rules() -> int:
	if not GradeRules.checkpoint_greeting("How can I help? Thanks. This is the service desk."):
		push_error("greeting checkpoint should accept the three keywords in any order")
		return 1
	if GradeRules.checkpoint_greeting("Hello, how can I help?"):
		push_error("greeting checkpoint should miss without a thanks and the service desk")
		return 1
	if not GradeRules.checkpoint_closing("Is there anything else I can help with?"):
		push_error("closing checkpoint should accept the standard line")
		return 1
	if GradeRules.checkpoint_closing("Have a good night"):
		push_error("closing checkpoint should miss a bare goodbye")
		return 1
	var hi: Dictionary = GradeRules.score_greeting("Hi, how can I help?")
	if float(hi.get("score", 0.0)) < 95.0:
		push_error("greeting should score as a full hello")
		return 1
	var bare: Dictionary = GradeRules.score_greeting("hi")
	if float(bare.get("score", 0.0)) >= 95.0 or float(bare.get("score", 0.0)) < 70.0:
		push_error("bare hi should be a partial greeting")
		return 1
	var rude: Dictionary = GradeRules.score_greeting("whatever, hurry up")
	if not bool(rude.get("rude", false)):
		push_error("rude greeting not flagged")
		return 1
	if GradeRules.letter_for_percent(96.0) != "S":
		return 1
	if GradeRules.letter_for_percent(90.0) != "A":
		return 1
	if GradeRules.letter_for_percent(75.0) != "B":
		return 1
	if GradeRules.letter_for_percent(62.0) != "C":
		return 1
	if GradeRules.letter_for_percent(40.0) != "D":
		return 1
	if GradeRules.normalize_name("  Morgan Ellery. ") != "morgan ellery":
		push_error("name normalize failed")
		return 1
	if not GradeRules.names_match("morgan ellry", "Morgan Ellery"):
		push_error("fuzzy name should allow one missing letter")
		return 1
	if GradeRules.names_match("Sam Okonkwo", "Morgan Ellery"):
		push_error("fuzzy name matched a different person")
		return 1
	var full_info: Dictionary = GradeRules.info_result(3, 0, 3, false)
	if float(full_info.get("score", 0.0)) < 99.0:
		push_error("full intake should score 100")
		return 1
	var skipped: Dictionary = GradeRules.info_result(0, 0, 3, true)
	if float(skipped.get("score", 1.0)) > 0.0:
		push_error("skipped intake should score 0")
		return 1
	if not CallSession.preidentified(100.0, 0.2):
		push_error("100 percent caller id should always show")
		return 1
	if CallSession.preidentified(0.0, 0.0):
		push_error("0 percent caller id must stay hidden")
		return 1
	var perfect: Dictionary = GradeRules.compose({"target_seconds": 90, "grade_roast": {"S": "ok"}, "id": "t", "title": "T"}, {
		"greet_score": 100, "greet_note": "Hello plus an offer to help.", "greet_rude": false,
		"name_ok": true, "name_attempts": 0, "diagnose_correct": true, "resolve_ok": true,
		"escalated": false, "order_errors": 0, "tone_score": 100, "elapsed": 40,
	})
	if str(perfect.get("letter", "")) != "S" or int(perfect.get("bonus", 0)) != 72:
		push_error("perfect call should be S / $72, got %s" % str(perfect.get("letter", "")))
		return 1
	var reasons: Array = perfect.get("reasons", [])
	if reasons.size() != 5:
		push_error("grade should explain five parts")
		return 1
	return 0


func _test_files() -> int:
	var shift: Dictionary = CallData.read_json("res://data/shift_monday.json")
	var calls: Array = shift.get("calls", [])
	if calls.size() != 8:
		push_error("Monday queue should be 8 calls")
		return 1
	if float(shift.get("caller_id_percent", -1)) != 0.0:
		push_error("Monday caller id percent should stay 0")
		return 1
	var tuesday: Dictionary = CallData.read_json("res://data/shift_tuesday.json")
	var tue_calls: Array = tuesday.get("calls", [])
	if tue_calls.size() != 8:
		push_error("Tuesday queue should be 8 calls")
		return 1
	if float(tuesday.get("caller_id_percent", -1)) != 0.0:
		push_error("Tuesday caller id percent should stay 0")
		return 1
	if not FileAccess.file_exists("res://audio/sfx/ring.wav"):
		push_error("ring bed missing")
		return 1
	if not FileAccess.file_exists("res://audio/sfx/hold_music.wav"):
		push_error("hold music missing")
		return 1
	var manifest: Dictionary = CallData.read_json("res://data/voice/manifest.json")
	var lines: Array = manifest.get("lines", [])
	var index := {}
	for line in lines:
		if typeof(line) != TYPE_DICTIONARY:
			continue
		var row: Dictionary = line
		index["%s|%s" % [str(row.get("voice_dir", "")), str(row.get("id", ""))]] = str(row.get("text", ""))
	var types := {}
	var all_paths: Array = []
	all_paths.append_array(calls)
	all_paths.append_array(shift.get("bench", []))
	all_paths.append_array(tue_calls)
	var saw_vip := false
	var monday_patience := 0.0
	for path in all_paths:
		var call: Dictionary = CallData.read_json(str(path))
		if call.is_empty():
			push_error("missing %s" % str(path))
			return 1
		for key in ["caller_name", "personality", "call_type", "voice_dir", "sop", "ring", "greet", "diagnose", "resolve", "close", "intake", "patience", "phone", "profile"]:
			if not call.has(key):
				push_error("%s missing %s" % [str(path), key])
				return 1
		var intake: Dictionary = call.get("intake", {})
		var questions: Array = intake.get("questions", [])
		if questions.size() < 5:
			push_error("%s needs five intake questions" % str(path))
			return 1
		var relevant := 0
		for question in questions:
			if typeof(question) == TYPE_DICTIONARY and bool((question as Dictionary).get("relevant", false)):
				relevant += 1
		if relevant < int(intake.get("need", 3)):
			push_error("%s intake cannot unlock" % str(path))
			return 1
		if bool(call.get("vip", false)):
			saw_vip = true
		if str(path).find("password_purge") >= 0:
			monday_patience = float((call.get("patience", {}) as Dictionary).get("max", 0))
		if str(path).find("shift_tuesday") >= 0 or str(path).find("email_nora") >= 0:
			var tue_max := float((call.get("patience", {}) as Dictionary).get("max", 999))
			if monday_patience > 0.0 and tue_max >= monday_patience:
				push_error("Tuesday patience should be lower than Morgan's")
				return 1
		var ctype := str(call.get("call_type", ""))
		types[ctype] = int(types.get(ctype, 0)) + 1
		if not _lines_match(call, index):
			return 1
	for need in ["password_reset", "printer", "vpn", "software", "outage"]:
		if int(types.get(need, 0)) < 2:
			push_error("%s needs two variants" % need)
			return 1
	var morgan: Dictionary = CallData.read_json("res://data/calls/password_purge.json")
	if str(morgan.get("ring", {}).get("intro", "")).find("Morgan") < 0:
		push_error("Morgan's baked intro was rewritten")
		return 1
	if str(morgan.get("voice_dir", "")) != "password_purge":
		push_error("Morgan voice_dir moved")
		return 1
	if not saw_vip:
		push_error("Tuesday should include a VIP")
		return 1
	return 0


func _lines_match(call: Dictionary, index: Dictionary) -> bool:
	var voice_dir := str(call.get("voice_dir", ""))
	var pairs: Array = []
	var ring: Dictionary = call.get("ring", {})
	pairs.append([str(ring.get("line_id", "")), str(ring.get("intro", ""))])
	var nc: Dictionary = call.get("name_check", {})
	pairs.append([str(nc.get("correct_line_id", "")), str(nc.get("correct_reply", ""))])
	pairs.append([str(nc.get("wrong_line_id", "")), str(nc.get("wrong_reply", ""))])
	var greet: Dictionary = call.get("greet", {})
	pairs.append([str(greet.get("ack_good_line_id", "")), str(greet.get("ack_good", ""))])
	pairs.append([str(greet.get("ack_bad_line_id", "")), str(greet.get("ack_bad", ""))])
	for choice in call.get("diagnose", {}).get("choices", []):
		if typeof(choice) == TYPE_DICTIONARY:
			var c: Dictionary = choice
			pairs.append([str(c.get("line_id", "")), str(c.get("reply", ""))])
	var res: Dictionary = call.get("resolve", {})
	pairs.append([str(res.get("success_line_id", "")), str(res.get("success_reply", ""))])
	if str(res.get("failure_line_id", "")) != "":
		pairs.append([str(res.get("failure_line_id", "")), str(res.get("failure_reply", ""))])
	var esc: Dictionary = call.get("escalate", {})
	pairs.append([str(esc.get("line_id", "")), str(esc.get("reply", ""))])
	for choice2 in call.get("close", {}).get("choices", []):
		if typeof(choice2) == TYPE_DICTIONARY:
			var c2: Dictionary = choice2
			pairs.append([str(c2.get("line_id", "")), str(c2.get("reply", ""))])
	var hold: Dictionary = call.get("hold", {})
	pairs.append([str(hold.get("line_id", "")), str(hold.get("text", ""))])
	for question in call.get("intake", {}).get("questions", []):
		if typeof(question) == TYPE_DICTIONARY:
			var q: Dictionary = question
			pairs.append([str(q.get("line_id", "")), str(q.get("answer", ""))])
	for beat in call.get("impatience", []):
		if typeof(beat) == TYPE_DICTIONARY:
			var b: Dictionary = beat
			pairs.append([str(b.get("line_id", "")), str(b.get("text", ""))])
	for pair in pairs:
		var lid := str(pair[0])
		var text := str(pair[1])
		if lid == "" or text == "":
			push_error("blank line on %s" % str(call.get("id", "")))
			return false
		var key := "%s|%s" % [voice_dir, lid]
		if str(index.get(key, "")) != text:
			push_error("manifest drift %s" % key)
			return false
	return true


func _test_hold() -> int:
	var game := HoldMinigame.new()
	add_child(game)
	var tally := {"hits": 0, "misses": 0}
	game.sorted_ok.connect(func() -> void: tally["hits"] = int(tally["hits"]) + 1)
	game.sorted_bad.connect(func() -> void: tally["misses"] = int(tally["misses"]) + 1)
	game.begin()
	game._on_bin("spam")
	game._lock = 0.0
	game._on_bin("todo")
	game._lock = 0.0
	game._on_bin("spam")
	if int(tally["hits"]) != 2 or int(tally["misses"]) != 1:
		push_error("hold sorter hits %s misses %s" % [str(tally["hits"]), str(tally["misses"])])
		_drop(game)
		return 1
	_drop(game)
	return 0


func _test_voice_guard() -> int:
	var sweet: Dictionary = CallVoice.tune_for("Priya Raman", "apologetic")
	var vp: Dictionary = CallVoice.tune_for("Chris Hale", "impatient_vp")
	if float(vp.get("pitch", 1.0)) >= float(sweet.get("pitch", 1.0)):
		push_error("an impatient VP should sit lower than an apologetic caller")
		return 1
	if float(vp.get("rate", 1.0)) <= float(sweet.get("rate", 1.0)):
		push_error("an impatient VP should talk faster than an apologetic caller")
		return 1
	var voice := CallVoice.new()
	add_child(voice)
	voice.set_call("password_purge")
	voice.set_speaker("Priya Raman", "apologetic")
	voice.stop()
	voice.speak("no_such_clip_smoke", "This line has no baked audio.")
	if voice.last_route != "clip" and voice.last_route != "tts" and voice.last_route != "caption":
		push_error("speak left an unknown route %s" % voice.last_route)
		_drop(voice)
		return 1
	voice.stop()
	voice.hold_speech(true)
	voice.hold_speech(false)
	_drop(voice)
	return 0


func _test_perfect_call(path: String, caller: String, escalate: bool) -> int:
	GameState.begin_day({
		"label": "Monday",
		"base_pay": 186,
		"retirement_goal": 3000000,
		"start_stress": 16,
	})
	var scene: PackedScene = load("res://scenes/desk_hud.tscn")
	var desk: DeskHud = scene.instantiate() as DeskHud
	if desk == null:
		push_error("desk failed to instance")
		return 1
	desk.fast_timers = true
	add_child(desk)
	await get_tree().process_frame
	desk.set_queue_info(1, 1, true)
	desk.start_call(path)
	desk._on_accept_pressed()
	desk._greet_edit.text = "Hi, how can I help?"
	desk._on_greet_submit()
	if not await _wait_phase(desk, DeskHud.Phase.NAME_CHECK):
		return _fail(desk, "name phase")
	if desk._identity_open:
		return _fail(desk, "identity opened before the name")
	desk._name_edit.text = caller
	desk._on_name_submit()
	if not await _wait_phase(desk, DeskHud.Phase.INTAKE):
		return _fail(desk, "intake phase")
	if not desk._identity_open:
		return _fail(desk, "identity stayed hidden after the name")
	var call: Dictionary = CallData.read_json(path)
	var intake: Dictionary = call.get("intake", {})
	var need := int(intake.get("need", 3))
	var got := 0
	for question in intake.get("questions", []):
		if got >= need:
			break
		if typeof(question) != TYPE_DICTIONARY:
			continue
		var q: Dictionary = question
		if not bool(q.get("relevant", false)):
			continue
		desk._on_intake_question(q)
		if not await _wait_idle(desk):
			return _fail(desk, "intake question")
		got += 1
	if not desk._causes_unlocked:
		return _fail(desk, "causes stayed locked")
	desk._finish_intake()
	if not await _wait_phase(desk, DeskHud.Phase.DIAGNOSE):
		return _fail(desk, "diagnose phase")
	var picked := false
	for choice in call.get("diagnose", {}).get("choices", []):
		if typeof(choice) != TYPE_DICTIONARY:
			continue
		var c: Dictionary = choice
		if bool(c.get("correct", false)):
			desk._on_diagnose_choice(c)
			picked = true
			break
	if not picked:
		return _fail(desk, "no correct diagnose")
	if not await _wait_phase(desk, DeskHud.Phase.RESOLVE):
		return _fail(desk, "resolve phase")
	if escalate:
		desk._on_escalate_pressed()
	else:
		var count: int = desk._checklist.get_child_count()
		for i in count:
			var btn: Button = desk._checklist.get_child(i) as Button
			if btn == null:
				return _fail(desk, "step button")
			btn.pressed.emit()
			await get_tree().process_frame
	if not await _wait_phase(desk, DeskHud.Phase.CLOSE):
		return _fail(desk, "close phase")
	var close_btn: Button = desk._choices.get_child(0) as Button
	if close_btn == null:
		return _fail(desk, "close button")
	close_btn.pressed.emit()
	if not await _wait_phase(desk, DeskHud.Phase.GRADE):
		return _fail(desk, "grade phase")
	var letter := str(desk._cached_grade.get("letter", ""))
	if letter != "S" and letter != "A":
		push_error("%s graded %s %s" % [path, letter, str(desk._cached_grade.get("reasons", []))])
		desk.queue_free()
		return 1
	if not GameState.shift_active:
		push_error("perfect %s flatlined" % path)
		desk.queue_free()
		return 1
	if desk._voice != null:
		desk._voice.stop()
	await get_tree().process_frame
	desk.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	return 0


func _test_stt() -> int:
	var win: Array = SpeechToText.interpreter_attempts("Windows", "")
	if win.size() != 3:
		push_error("Windows should try three interpreters")
		return 1
	if str((win[0] as Dictionary).get("program", "")) != "py":
		push_error("Windows should try py -3 first")
		return 1
	var lead := SpeechToText._as_packed((win[0] as Dictionary).get("lead", PackedStringArray()))
	if lead.size() != 1 or str(lead[0]) != "-3":
		push_error("py launcher should pass -3")
		return 1
	if str((win[1] as Dictionary).get("program", "")) != "python":
		push_error("Windows second try should be python")
		return 1
	if str((win[2] as Dictionary).get("program", "")) != "python3":
		push_error("Windows third try should be python3")
		return 1
	var lin: Array = SpeechToText.interpreter_attempts("Linux", "")
	if lin.size() != 2 or str((lin[0] as Dictionary).get("program", "")) != "python3":
		push_error("Linux should try python3 first")
		return 1
	if str((lin[1] as Dictionary).get("program", "")) != "python":
		push_error("Linux should fall back to python")
		return 1
	var mac: Array = SpeechToText.interpreter_attempts("macOS", "  /usr/bin/python3  ")
	if str((mac[0] as Dictionary).get("program", "")) != "/usr/bin/python3":
		push_error("interpreter override should win and be trimmed")
		return 1
	if mac.size() != 3:
		push_error("override should still keep the OS fallbacks")
		return 1
	var spec: Dictionary = SpeechToText.launch_spec("Windows", "py", PackedStringArray([
		"-3", "C:/Game/stt_helper.py", "C:/Users/A B/stt_last.wav",
	]))
	if str(spec.get("program", "")) != "cmd.exe":
		push_error("Windows PATH names should launch through cmd.exe")
		return 1
	var spec_args := SpeechToText._as_packed(spec.get("args", PackedStringArray()))
	if spec_args.size() != 4 or str(spec_args[2]) != "/c":
		push_error("cmd launch should be /d /s /c")
		return 1
	var command := str(spec_args[3])
	if command.find("py -3") != 0 or command.find("\"C:/Users/A B/stt_last.wav\"") < 0:
		push_error("Windows command did not quote the user path: %s" % command)
		return 1
	var direct: Dictionary = SpeechToText.launch_spec("Linux", "python3", PackedStringArray(["helper.py"]))
	if str(direct.get("program", "")) != "python3":
		push_error("Linux should launch python3 directly")
		return 1
	var exe: Dictionary = SpeechToText.launch_spec("Windows", "C:/Python/python.exe", PackedStringArray(["helper.py"]))
	if str(exe.get("program", "")) != "C:/Python/python.exe":
		push_error("a full python.exe path should not go through cmd")
		return 1
	var clip := ProjectSettings.globalize_path(SpeechToText.CLIP_PATH)
	if clip.find("stt_last.wav") < 0 or clip.begins_with("/tmp"):
		push_error("speech clip must stay under user://, got %s" % clip)
		return 1
	if SpeechToText.preferred_backend("Windows") != "windows":
		push_error("Windows should use built-in speech")
		return 1
	if SpeechToText.preferred_backend("Linux") == "windows":
		push_error("Linux should not claim the Windows recognizer")
		return 1
	var status: Dictionary = SpeechToText.describe(true)
	var line := str(status.get("line", ""))
	if line.find("\n") >= 0 or line.find("Python not found") >= 0 or line.find("Model not found") >= 0:
		push_error("voice status should be one friendly line, got %s" % line)
		return 1
	if OS.get_name() == "Windows" and line != "Built-in speech: ready":
		push_error("Windows voice status should say built-in speech is ready, got %s" % line)
		return 1
	if OS.get_name() != "Windows" and line.find("Windows") < 0:
		push_error("voice status should mention Windows speech, got %s" % line)
		return 1
	return 0


func _test_minigames() -> int:
	var errors := 0
	var relief = load("res://scripts/minigames/relief_table.gd")
	var atlas_script = load("res://scripts/minigames/atlas_cache.gd")
	var drop = load("res://scripts/minigames/dropin_art.gd")
	if relief.f("slicer", "relief_slice_manual") <= 0.0 or relief.f("slicer", "relief_cap_per_sec") <= 0.0:
		push_error("slicer balance missing")
		errors += 1
	if relief.f("saucer", "relief_kill") <= 0.0 or relief.f("saucer", "stress_death") <= 0.0:
		push_error("saucer balance missing")
		errors += 1
	if relief.arr("saucer", "cost_gun").is_empty() or relief.arr("tower", "cost_meta").is_empty():
		push_error("upgrade costs missing")
		errors += 1
	if relief.f("tower", "relief_wave") <= 0.0 or relief.f("tower", "stress_breach") <= 0.0:
		push_error("tower balance missing")
		errors += 1
	if not FileAccess.file_exists("res://assets/minigames/autoslicer/audio/ogg/slice_soft_1.ogg"):
		push_error("slicer ogg missing")
		errors += 1
	if not FileAccess.file_exists("res://assets/minigames/saucer/audio/ogg/laser_1.ogg"):
		push_error("saucer ogg missing")
		errors += 1
	var atlas = atlas_script.new()
	if not atlas.load_atlas(
		"res://assets/minigames/saucer/atlas_saucer.png",
		"res://assets/minigames/saucer/atlas_saucer.json"
	):
		push_error("saucer atlas failed")
		return errors + 1
	if atlas.count("alien_idle_sheet") != 4 or not atlas.has("farmer_walk_sheet"):
		push_error("saucer atlas frames missing")
		errors += 1
	var idle: Array = drop.sheet("saucer", "player_idle_sheet", 64, 64, atlas, "alien_idle_sheet")
	if idle.size() != 4:
		push_error("drop-in fallback for the pilot should be 4 frames, got %d" % idle.size())
		errors += 1
	var v2 = atlas_script.new()
	if not v2.load_atlas(
		"res://assets/minigames/saucer/v2/atlas_saucer_v2.png",
		"res://assets/minigames/saucer/v2/atlas_saucer_v2.json"
	):
		push_error("saucer v2 atlas failed")
		errors += 1
	elif v2.count("player_idle_sheet") != 32 or v2.count("player_run_sheet") != 48 or not v2.has("gun_ray_blaster"):
		push_error("saucer v2 player or gun frames missing")
		errors += 1
	GameState.begin_day({
		"label": "Monday",
		"base_pay": 186,
		"retirement_goal": 3000000,
		"start_stress": 16,
	})
	var slicer = load("res://scripts/minigames/slicer_game.gd").new()
	add_child(slicer)
	slicer.boot(null)
	var pool_n: int = slicer.get_child_count()
	var points_before: int = slicer.points
	var stress_before: float = GameState.stress
	relief.tick("slicer", 1.0)
	slicer.debug_spawn_still()
	if not slicer.debug_slice_first():
		push_error("slicer had nothing to cut")
		errors += 1
	elif GameState.stress >= stress_before - 0.01:
		push_error("a manual slice should lower stress")
		errors += 1
	elif slicer.points <= points_before:
		push_error("a slice should add points")
		errors += 1
	var stress_mid: float = GameState.stress
	slicer.set_autoplay(false)
	slicer.debug_spawn_still()
	slicer.set_process(true)
	var waited := 0.0
	var frames := 0
	while waited < 1.2 and frames < 180:
		await get_tree().process_frame
		waited += get_process_delta_time()
		frames += 1
	if slicer.get_child_count() != pool_n:
		push_error("slicer pool changed size")
		errors += 1
	if GameState.stress > stress_mid + 0.01:
		push_error("a missed fruit raised stress")
		errors += 1
	slicer.set_process(false)
	slicer.queue_free()
	var saucer = load("res://scripts/minigames/saucer_game.gd").new()
	add_child(saucer)
	saucer.boot(null)
	saucer.set_autoplay(false)
	var grip: float = saucer.debug_grip_error()
	if grip < 0.0 or grip > 1.0:
		push_error("gun grip should sit on the hand, error %s" % str(grip))
		errors += 1
	saucer.debug_start()
	relief.tick("saucer", 1.0)
	var before_kill: float = GameState.stress
	var enemy: int = saucer.debug_spawn_at(0, 200.0, 200.0)
	saucer.debug_damage(enemy, 99999.0)
	if enemy < 0 or GameState.stress >= before_kill - 0.01:
		push_error("a saucer kill should relieve stress")
		errors += 1
	var meta_before: int = saucer.meta_xp()
	saucer.debug_die()
	if GameState.stress <= before_kill:
		push_error("dying in the arena should add stress")
		errors += 1
	if saucer.last_gain < 1 or saucer.meta_xp() < meta_before + saucer.last_gain:
		push_error("a finished run should bank long-term XP")
		errors += 1
	saucer.set_process(false)
	saucer.queue_free()
	var tower = load("res://scripts/minigames/td_game.gd").new()
	add_child(tower)
	tower.boot(null)
	var before_breach: float = GameState.stress
	tower.debug_breach()
	if GameState.stress < before_breach + 1.0:
		push_error("a breach should add stress")
		errors += 1
	var after_breach: float = GameState.stress
	tower.debug_clear_wave()
	if GameState.stress >= after_breach:
		push_error("clearing a wave should relieve stress")
		errors += 1
	tower.set_process(false)
	tower.queue_free()
	SecondDisplay.ensure_screen()
	var games = SecondDisplay.screen
	if games == null:
		push_error("second monitor did not build")
		return errors + 1
	var screen_id: int = games.get_instance_id()
	UserSettings.set_monitor_mode("single")
	UserSettings.set_monitor_mode("dual")
	if SecondDisplay.screen == null or SecondDisplay.screen.get_instance_id() != screen_id:
		push_error("switching monitor mode rebuilt the games")
		errors += 1
	SecondDisplay.fallback_message = ""
	SecondDisplay.evaluate_screen_count(1)
	if UserSettings.monitor_mode != "single":
		push_error("one display should leave two-screen mode")
		errors += 1
	if SecondDisplay.fallback_message == "":
		push_error("falling back should say why")
		errors += 1
	games.show_game("slicer")
	SecondDisplay.show_desk()
	var live = games.slicer
	var ran: float = live._time
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	if live._time <= ran:
		push_error("the slicer stopped while the desk was showing")
		errors += 1
	games._show_picker()
	return errors


func _test_economy() -> int:
	var bank_before := GameState.bank
	GameState.begin_day({
		"label": "Monday",
		"base_pay": 186,
		"retirement_goal": 3000000,
		"start_stress": 16,
	})
	GameState.add_stress(200.0)
	if GameState.shift_active or GameState.stress < 100.0:
		push_error("stress 100 should end the shift")
		return 1
	if GameState.bank != bank_before:
		push_error("death banked pay")
		return 1
	GameState.begin_day({
		"label": "Monday",
		"base_pay": 186,
		"retirement_goal": 3000000,
		"start_stress": 16,
	})
	if GameState.stress > 20.0 or not GameState.call_grades.is_empty():
		push_error("morning restart did not clear the day")
		return 1
	if GameState.bank != bank_before:
		push_error("restart touched the bank")
		return 1
	GameState.record_grade({"bonus": 72, "points": 97, "letter": "S"})
	var payload: Dictionary = GameState.bank_day()
	if int(payload.get("total", 0)) != 186 + 72:
		push_error("day pay math")
		return 1
	if GameState.bank != bank_before + 258:
		push_error("bank did not keep the day")
		return 1
	# Put the saved bank back so a dev machine is not stuck with the smoke deposit.
	GameState.bank = bank_before
	GameState.days_completed = maxi(GameState.days_completed - 1, 0)
	GameState.save_career()
	return 0


func _test_break() -> int:
	GameState.begin_day({
		"label": "Monday",
		"base_pay": 186,
		"retirement_goal": 3000000,
		"start_stress": 16,
	})
	var scene: PackedScene = load("res://scenes/desk_hud.tscn")
	var desk: DeskHud = scene.instantiate() as DeskHud
	if desk == null:
		push_error("desk failed to instance for break")
		return 1
	desk.fast_timers = true
	var hit := {"done": false}
	desk.break_finished.connect(func() -> void: hit["done"] = true)
	add_child(desk)
	await get_tree().process_frame
	var before := GameState.stress
	desk.start_break()
	var n := 0
	while not bool(hit["done"]) and n < 20:
		await get_tree().process_frame
		n += 1
		if not is_instance_valid(desk):
			return 1
	if not bool(hit["done"]):
		return _fail(desk, "break did not finish")
	if GameState.stress >= before:
		push_error("break should ease stress")
		desk.queue_free()
		return 1
	if desk._voice != null:
		desk._voice.stop()
	desk.queue_free()
	await get_tree().process_frame
	return 0


func _test_themes() -> int:
	var theme_script = preload("res://scripts/desk_theme.gd")
	for id in ["light", "dark", "win98"]:
		var theme: Theme = theme_script.build(id)
		if theme == null or theme.default_font == null:
			push_error("theme %s failed to build" % id)
			return 1
	return 0


func _test_shell() -> int:
	UserSettings.set_layout("nope", false, "bogus", "also", "no", false)
	var healed: Dictionary = UserSettings.layout_state()
	if str(healed.get("preset", "")) != "default":
		push_error("invalid layout did not fall back to default")
		return 1
	if str((healed.get("left", []) as Array)[0]) != "call":
		push_error("default layout lost the call widget")
		return 1
	GameState.begin_day({
		"label": "Monday",
		"base_pay": 186,
		"retirement_goal": 3000000,
		"start_stress": 16,
	})
	var scene: PackedScene = load("res://scenes/desk_hud.tscn")
	var desk: DeskHud = scene.instantiate() as DeskHud
	if desk == null:
		push_error("shell desk failed to instance")
		return 1
	desk.fast_timers = true
	add_child(desk)
	await get_tree().process_frame
	if desk.column_of("call") != "left" or desk.column_of("incident") != "center" or desk.column_of("stress") != "right":
		return _fail(desk, "default columns")
	desk.apply_preset("caller_right")
	if desk.column_of("call") != "right" or desk.column_of("knowledge") != "right" or desk.column_of("stress") != "left":
		return _fail(desk, "caller right preset")
	desk.apply_preset("compact")
	if desk.column_of("call") != "left" or not desk._view._compact:
		return _fail(desk, "compact preset")
	desk.apply_preset("caller_left")
	if desk.column_of("call") != "left" or desk._view._preset != "caller_left":
		return _fail(desk, "caller left preset")
	for theme_id in ["light", "dark", "win98"]:
		UserSettings.set_theme_id(theme_id, false)
		if desk._view._theme_applied != theme_id:
			return _fail(desk, "theme %s" % theme_id)
		if desk._duration_meter == null:
			return _fail(desk, "duration meter")
		var segmented: bool = desk._duration_meter.segmented
		if theme_id == "win98" and not segmented:
			return _fail(desk, "win98 segments")
		if theme_id != "win98" and segmented:
			return _fail(desk, "segments on %s" % theme_id)
	desk.open_edit_layout()
	if not desk._editing:
		return _fail(desk, "edit layout did not open")
	desk.place_widget("call", "right", 0)
	if desk.column_of("call") != "right":
		return _fail(desk, "drag place call")
	desk.commit_layout()
	if desk._editing:
		return _fail(desk, "edit layout stayed open")
	var saved: Dictionary = UserSettings.layout_state()
	if desk.column_of("call") != "right" or str(saved.get("preset", "")) == "default":
		return _fail(desk, "committed layout")
	UserSettings.set_layout("broken", true, "call,call", "", "", false)
	if desk.column_of("call") != "left":
		return _fail(desk, "saved garbage layout")
	desk.set_queue_info(1, 1, true)
	desk.start_call("res://data/calls/password_priya.json")
	desk._on_accept_pressed()
	desk._greet_edit.text = "Hi, how can I help?"
	desk._on_greet_submit()
	if not await _wait_phase(desk, DeskHud.Phase.NAME_CHECK):
		return _fail(desk, "shell name phase")
	if desk._identity_open:
		return _fail(desk, "shell identity opened early")
	if desk._caller_name_label == null or desk._caller_name_label.text != "Unknown caller":
		return _fail(desk, "unknown caller label")
	if desk._dept_label == null or not str(desk._dept_label.text).to_lower().contains("hidden"):
		return _fail(desk, "department hidden")
	if desk._issue_label == null or not str(desk._issue_label.text).contains("Hidden"):
		return _fail(desk, "issue hidden")
	if desk._portrait_initials == null or desk._portrait_initials.text != "?":
		return _fail(desk, "question portrait")
	if desk._name_edit == null or not desk._name_row.visible:
		return _fail(desk, "name field")
	_drop(desk)
	return 0


func _test_loop_data() -> int:
	CallLoop.clear_cache()
	var counts := CallLoop.counts()
	if int(counts.get("simple", 0)) < 25:
		push_error("need 25 simple calls, got %s" % str(counts.get("simple", 0)))
		return 1
	if int(counts.get("complex", 0)) < 10:
		push_error("need 10 complex calls")
		return 1
	if int(counts.get("social", 0)) < 2:
		push_error("need social-engineer scenarios")
		return 1
	if int(counts.get("kb", 0)) < 15:
		push_error("need 15 KB articles")
		return 1
	UserSettings.ensure_buses()
	if AudioServer.get_bus_index("SFX") < 0 or AudioServer.get_bus_index("Minigames") < 0:
		push_error("SFX and Minigames buses missing")
		return 1
	var hits: Array = CallLoop.search_kb("outlook search index")
	if hits.is_empty() or str((hits[0] as Dictionary).get("id", "")) != "KB-014":
		push_error("KB search should rank the Outlook index article first")
		return 1
	var se: Dictionary = CallLoop.find_call("se_victor")
	if se.is_empty() or CallLoop.detail_ok(se):
		push_error("Victor should fail the directory check")
		return 1
	var lines := CallLoop.directory_lines(se)
	var joined := " ".join(lines)
	if joined.find("Camille Ortiz") < 0:
		push_error("claimed executive id should belong to Camille")
		return 1
	var legit: Dictionary = CallLoop.find_call("lock_priya")
	if not CallLoop.detail_ok(legit) or not GradeRules.names_match("priya raman", str(legit.get("caller_name", ""))):
		push_error("Priya should match the directory")
		return 1
	var bad := CallLoop.grade_fix(se, "unlock_account", true)
	if not bool(bad.get("incident", false)) or int(bad.get("pay", 0)) >= 0:
		push_error("fixing a social engineer should penalize")
		return 1
	var good := CallLoop.grade_fix(se, "escalate_security", false)
	if int(good.get("pay", 0)) <= 0 or str(good.get("streak", "")) != "up":
		push_error("refusing a social engineer should pay")
		return 1
	var monday := CallLoop.build_shift(0, [])
	var monday_calls: Array = monday.get("calls", [])
	if monday_calls.size() != 6 or int(monday.get("complex_count", 1)) != 0:
		push_error("Monday should be 6 simple calls, got %d complex %s" % [monday_calls.size(), str(monday.get("complex_count", ""))])
		return 1
	var later := CallLoop.build_shift(4, [])
	if (later.get("calls", []) as Array).size() < 8 or int(later.get("complex_count", 0)) < 1:
		push_error("later days should be busier and include a complex call")
		return 1
	var with_se := CallLoop.build_shift(2, [])
	if int(with_se.get("social_count", 0)) != 1:
		push_error("about 1 in 15 calls should be a social engineer, day 2 had %s" % str(with_se.get("social_count", 0)))
		return 1
	if float((later.get("calls", []) as Array)[0].get("patience", 999)) > float(monday_calls[0].get("patience", 0)):
		pass
	var early_patience := 0.0
	var late_patience := 0.0
	for item in monday_calls:
		early_patience += float((item as Dictionary).get("patience", 0))
	early_patience /= float(monday_calls.size())
	var late_calls: Array = later.get("calls", [])
	for item2 in late_calls:
		late_patience += float((item2 as Dictionary).get("patience", 0))
	late_patience /= float(late_calls.size())
	if late_patience >= early_patience:
		push_error("later days should have less patience")
		return 1
	if CallLoop.multiplier(1) != 1.0 or CallLoop.multiplier(2) <= 1.0 or CallLoop.multiplier(5) < 1.5:
		push_error("combo multiplier")
		return 1
	var roundtrip := SaveSlots.capture({"shift_active": false})
	if not SaveSlots.write_slot("slot_1", roundtrip):
		push_error("slot write failed")
		return 1
	var loaded := SaveSlots.read_slot("slot_1")
	if int(loaded.get("bank", -1)) != GameState.bank or str(loaded.get("settings_ref", "")) != "user://settings.cfg":
		push_error("slot did not round-trip")
		return 1
	if not (loaded.get("minigames", {}) is Dictionary):
		push_error("slot dropped minigame progress")
		return 1
	return 0


func _ptt_event(pressed: bool, echo: bool) -> InputEventKey:
	var ev := InputEventKey.new()
	ev.pressed = pressed
	ev.echo = echo
	ev.keycode = UserSettings.ptt_keycode
	ev.physical_keycode = UserSettings.ptt_keycode
	if pressed and UserSettings.ptt_keycode == KEY_V:
		ev.unicode = 118
	return ev


func _test_ptt_and_name_repeat() -> int:
	var call: Dictionary = CallLoop.find_call("lock_priya").duplicate(true)
	call["patience"] = 100
	var desk := SlimDesk.new()
	desk.fast_timers = true
	add_child(desk)
	await get_tree().process_frame
	if UserSettings._stored_volume(-80.0, 0.8) != 0.8:
		push_error("a saved -80 dB volume must load as the audible default")
		_drop(desk)
		return 1
	if UserSettings._stored_volume(0.0, 0.8) != 0.0:
		push_error("an explicit zero volume should stay muted")
		_drop(desk)
		return 1
	var layout := str(ProjectSettings.get_setting("audio/buses/default_bus_layout", ""))
	if layout.find("default_bus_layout.tres") < 0:
		push_error("default_bus_layout.tres is not set in project settings")
		_drop(desk)
		return 1
	UserSettings.ring_volume = 0.8
	UserSettings.apply_audio()
	desk.start_morning({
		"label": "Monday",
		"base_pay": 186,
		"retirement_goal": 3000000,
		"start_stress": 16,
		"calls": [call],
	})
	var ring := desk._beds.ring_player() if desk._beds else null
	if ring == null or not ring.is_inside_tree() or not ring.playing or ring.stream == null:
		push_error("ring player should be playing while the call is incoming")
		_drop(desk)
		return 1
	if ring.stream is AudioStreamWAV:
		var wav := ring.stream as AudioStreamWAV
		if wav.loop_mode == AudioStreamWAV.LOOP_DISABLED or wav.loop_end <= 0 or wav.data.is_empty():
			push_error("ring loop is empty (mode %s end %d bytes %d)" % [wav.loop_mode, wav.loop_end, wav.data.size()])
			_drop(desk)
			return 1
	var ringtone = load("res://scripts/ringtone.gd")
	for tone_id in ["softphone", "desk", "classic"]:
		var tone: AudioStreamWAV = ringtone.make(tone_id)
		if tone == null or tone.data.is_empty() or tone.loop_end <= 0 or tone.loop_mode == AudioStreamWAV.LOOP_DISABLED:
			push_error("ringtone %s did not synthesize a loop" % tone_id)
			_drop(desk)
			return 1
		var peak := 0
		var data := tone.data
		var i := 0
		while i + 1 < data.size():
			var sample := int(data[i]) | (int(data[i + 1]) << 8)
			if sample >= 32768:
				sample -= 65536
			peak = maxi(peak, absi(sample))
			i += 400
		if peak < 1000:
			push_error("ringtone %s is too quiet (peak %d)" % [tone_id, peak])
			_drop(desk)
			return 1
	if ring.bus != "Ring" and ring.bus != "SFX":
		push_error("ring player bus is %s" % ring.bus)
		_drop(desk)
		return 1
	var ring_bus := AudioServer.get_bus_index(ring.bus)
	if ring_bus < 0 or AudioServer.is_bus_mute(ring_bus) or AudioServer.get_bus_volume_db(ring_bus) <= -40.0:
		push_error("ring bus is muted")
		_drop(desk)
		return 1
	if not desk._answer_buzz or desk._answer_btn == null:
		push_error("answer button should shake while the line is ringing")
		_drop(desk)
		return 1
	desk.debug_answer()
	if ring.playing or desk._answer_buzz:
		push_error("answer should stop the ring and the button shake")
		_drop(desk)
		return 1
	await get_tree().process_frame
	if desk._greet_edit == null:
		push_error("greeting field missing after answer")
		_drop(desk)
		return 1
	if desk.get_viewport().gui_get_focus_owner() == desk._greet_edit:
		push_error("greeting field took focus on its own")
		_drop(desk)
		return 1
	desk._greet_edit.grab_focus()
	await get_tree().process_frame
	Input.parse_input_event(_ptt_event(true, false))
	Input.parse_input_event(_ptt_event(true, true))
	Input.parse_input_event(_ptt_event(true, true))
	Input.parse_input_event(_ptt_event(false, false))
	Input.flush_buffered_events()
	if desk._greet_edit.text != "":
		push_error("holding push-to-talk typed into the greeting box: %s" % desk._greet_edit.text)
		_drop(desk)
		return 1
	if desk._you_label == null or desk._you_label.text != "You can type this line.":
		push_error("a missing speech backend should say you can type, got %s" % ("" if desk._you_label == null else desk._you_label.text))
		_drop(desk)
		return 1
	if desk._av != null and desk._av.is_recording():
		desk._av.stop_push_to_talk()
	desk.debug_greeting("How can I help? Thanks. This is the service desk.")
	if desk._name_edit == null:
		push_error("name field missing")
		_drop(desk)
		return 1
	desk._name_edit.grab_focus()
	await get_tree().process_frame
	Input.parse_input_event(_ptt_event(true, false))
	Input.parse_input_event(_ptt_event(true, true))
	Input.parse_input_event(_ptt_event(false, false))
	Input.flush_buffered_events()
	if desk._name_edit.text != "":
		push_error("holding push-to-talk typed into the name box: %s" % desk._name_edit.text)
		_drop(desk)
		return 1
	if desk._av != null and desk._av.is_recording():
		desk._av.stop_push_to_talk()
	var stress_before := GameState.stress
	var patience_before := desk._patience
	desk.debug_name("Nope")
	if phase_of(desk) != "verify":
		push_error("one wrong name should stay on verify, phase %s" % phase_of(desk))
		_drop(desk)
		return 1
	desk.debug_ask_name_again()
	if GameState.stress != stress_before:
		push_error("the first name repeat should not add stress")
		_drop(desk)
		return 1
	if desk._patience >= patience_before:
		push_error("asking for the name again should drain patience")
		_drop(desk)
		return 1
	if desk._name_edit.text != "":
		push_error("the name field should clear after a repeat")
		_drop(desk)
		return 1
	if desk._name_ok:
		push_error("asking again should not mark the name verified")
		_drop(desk)
		return 1
	var quoted := desk._quote.text if desk._quote else ""
	if quoted.find("Priya Raman") < 0:
		push_error("the caller should repeat their name")
		_drop(desk)
		return 1
	desk.debug_ask_name_again()
	if GameState.stress <= stress_before:
		push_error("a second name repeat should annoy them a little")
		_drop(desk)
		return 1
	if (desk._quote.text if desk._quote else "").find("P, R, I, Y, A") < 0:
		push_error("the second repeat should spell the name")
		_drop(desk)
		return 1
	desk.debug_show_you("Thank you for contacting the service desk")
	if desk._you_label == null or desk._you_label.text.find("You:") < 0:
		push_error("live transcript should show a You caption")
		_drop(desk)
		return 1
	desk.debug_name("Priya Raman")
	if phase_of(desk) != "ask":
		push_error("the real name should pull the account, phase %s" % phase_of(desk))
		_drop(desk)
		return 1
	if desk.debug_notes_text().find("Name verified") < 0 or desk.debug_notes_text().find("You said:") < 0:
		push_error("notes should keep the name and what you said")
		_drop(desk)
		return 1
	var strikes: Dictionary = CallLoop.find_call("lock_priya").duplicate(true)
	strikes["patience"] = 200
	desk.start_morning({
		"label": "Monday",
		"base_pay": 186,
		"retirement_goal": 3000000,
		"start_stress": 16,
		"calls": [strikes],
	})
	desk.debug_answer()
	desk.debug_greeting("Thanks, this is the service desk, how can I help?")
	var stress_lookup := GameState.stress
	desk.debug_name("Nope")
	desk.debug_name("Nope")
	if phase_of(desk) != "verify":
		push_error("two wrong names should stay on the name field, phase %s" % phase_of(desk))
		_drop(desk)
		return 1
	desk.debug_name("Nope")
	if phase_of(desk) != "ask":
		push_error("the third miss should look the account up, phase %s" % phase_of(desk))
		_drop(desk)
		return 1
	if desk._name_ok:
		push_error("a lookup after three misses is not a verified name")
		_drop(desk)
		return 1
	if GameState.stress < stress_lookup + 17.0:
		push_error("looking them up should add a noticeable stress hit")
		_drop(desk)
		return 1
	if desk._toast_label == null or desk._toast_label.text != "Looked them up for you (+stress)":
		push_error("lookup toast mismatch")
		_drop(desk)
		return 1
	if desk._caller_name == null or desk._caller_name.text != "Priya Raman":
		push_error("the lookup should reveal the caller")
		_drop(desk)
		return 1
	var se: Dictionary = CallLoop.find_call("se_rivera").duplicate(true)
	se["patience"] = 200
	desk.start_morning({
		"label": "Monday",
		"base_pay": 186,
		"retirement_goal": 3000000,
		"start_stress": 16,
		"calls": [se],
	})
	desk.debug_answer()
	desk.debug_greeting("Thanks, this is the service desk, how can I help?")
	desk.debug_name("Someone Else")
	desk.debug_ask_name_again()
	desk.debug_name("Alex Rivera")
	if phase_of(desk) != "ask":
		push_error("the social engineer name should pull the account, phase %s" % phase_of(desk))
		_drop(desk)
		return 1
	if not desk._bad_verify:
		push_error("repeating the name must not clear a social-engineer mismatch")
		_drop(desk)
		return 1
	if desk.debug_notes_text().find("Caller ID doesn't match") < 0:
		push_error("notes should flag the caller ID mismatch")
		_drop(desk)
		return 1
	if desk._voice:
		desk._voice.stop()
	_drop(desk)
	await get_tree().process_frame
	return 0


func _test_loop_day() -> int:
	var shift: Dictionary = CallLoop.build_shift(0, [])
	GameState.combo = 0
	GameState.max_combo = 0
	GameState.combo_at_day_start = 0
	GameState.callbacks_at_day_start.clear()
	var desk := SlimDesk.new()
	desk.fast_timers = true
	var finished := {"done": false, "metrics": {}}
	desk.day_finished.connect(func(metrics: Dictionary) -> void:
		finished["done"] = true
		finished["metrics"] = metrics
	)
	add_child(desk)
	await get_tree().process_frame
	desk.start_morning(shift)
	var guard := 0
	while phase_of(desk) != "done" and guard < 80:
		guard += 1
		var call := desk.current_call()
		if phase_of(desk) == "ring":
			desk.debug_answer()
		elif phase_of(desk) == "intro":
			desk.debug_greeting("How can I help? Thanks. This is the service desk.")
			if not desk.greeting_passed:
				push_error("scripted greeting should pass")
				_drop(desk)
				return 1
		elif phase_of(desk) == "verify":
			desk.debug_name(str(call.get("caller_name", "")))
		elif phase_of(desk) == "detail":
			if bool(call.get("social_engineer", false)):
				desk.debug_detail("refuse")
			else:
				desk.debug_detail("match")
		elif phase_of(desk) == "ask":
			desk.debug_ask_relevant()
		elif phase_of(desk) == "kb":
			desk.debug_search_best()
			desk.debug_open_best_article()
		elif phase_of(desk) == "walk":
			desk.debug_walk()
		elif phase_of(desk) == "fix":
			desk.debug_fix_best()
		elif phase_of(desk) == "closing":
			desk.debug_closing("Is there anything else I can help with?")
		elif phase_of(desk) == "close":
			desk.debug_close()
		elif phase_of(desk) == "break":
			desk.debug_skip_break()
		else:
			push_error("sim day stuck in %s" % phase_of(desk))
			_drop(desk)
			return 1
		if not GameState.shift_active and phase_of(desk) != "done":
			push_error("sim day flatlined")
			_drop(desk)
			return 1
	if not bool(finished["done"]):
		push_error("sim day did not clock the queue, phase %s" % phase_of(desk))
		_drop(desk)
		return 1
	var metrics: Dictionary = finished["metrics"]
	if int(metrics.get("calls_closed", 0)) < 6:
		push_error("sim day closed too few calls")
		_drop(desk)
		return 1
	if float(metrics.get("fcr", 0.0)) < 50.0:
		push_error("sim day first-call resolution collapsed")
		_drop(desk)
		return 1
	if GameState.unbanked_bonus() <= 0:
		push_error("sim day paid nothing")
		_drop(desk)
		return 1
	if GameState.combo < 2:
		push_error("clean closes should build a streak, got %d" % GameState.combo)
		_drop(desk)
		return 1
	if desk.checkpoint_misses != 0:
		push_error("scripted checkpoints missed %d" % desk.checkpoint_misses)
		_drop(desk)
		return 1
	var complex: Dictionary = CallLoop.find_call("cx_outlook_search")
	var prepared: Dictionary = complex.duplicate(true)
	prepared["patience"] = 200
	desk.fast_timers = true
	var one := {"calls": [prepared]}
	desk.start_morning(one)
	if phase_of(desk) != "ring":
		push_error("complex call did not ring")
		_drop(desk)
		return 1
	desk.debug_answer()
	desk.debug_greeting("Thank you for contacting Northwave Service Desk, how can I help?")
	desk.debug_name(str(prepared.get("caller_name", "")))
	desk.debug_ask_relevant()
	if phase_of(desk) != "kb":
		push_error("complex call skipped the knowledge base, phase %s" % phase_of(desk))
		_drop(desk)
		return 1
	desk.debug_search_best()
	desk.debug_open_best_article()
	desk.debug_walk()
	if phase_of(desk) != "fix":
		push_error("walkthrough should land on the toolbox, phase %s" % phase_of(desk))
		_drop(desk)
		return 1
	desk.debug_fix_best()
	desk.debug_close()
	var attack: Dictionary = CallLoop.find_call("se_rivera").duplicate(true)
	attack["patience"] = 200
	desk.start_morning({"label": "Monday", "base_pay": 186, "retirement_goal": 3000000, "start_stress": 16, "calls": [attack]})
	desk.debug_answer()
	desk.debug_greeting("Thanks, this is the service desk, how can I help?")
	desk.debug_name("Alex Rivera")
	var stress_before := GameState.stress
	desk.debug_ask_relevant()
	desk._apply_fix("unlock_account")
	if phase_of(desk) != "closing":
		push_error("social engineer fix should reach the closing check, phase %s" % phase_of(desk))
		_drop(desk)
		return 1
	var bonus_before := GameState.unbanked_bonus()
	desk.debug_close()
	if GameState.unbanked_bonus() >= bonus_before:
		push_error("compromised social engineer should cut pay")
		_drop(desk)
		return 1
	if GameState.stress <= stress_before:
		push_error("compromised social engineer should add stress")
		_drop(desk)
		return 1
	if desk._voice:
		desk._voice.stop()
	_drop(desk)
	await get_tree().process_frame
	return 0


func phase_of(desk: SlimDesk) -> String:
	if not is_instance_valid(desk):
		return "gone"
	return desk.phase


func _wait_idle(desk: DeskHud) -> bool:
	var n := 0
	while is_instance_valid(desk) and desk._busy and n < 40:
		await get_tree().process_frame
		n += 1
	if not is_instance_valid(desk) or desk._busy:
		push_error("intake question stayed busy")
		return false
	return true


func _wait_phase(desk: DeskHud, phase: int) -> bool:
	var n := 0
	while int(desk._phase) != phase and n < 40:
		await get_tree().process_frame
		n += 1
		if not is_instance_valid(desk):
			return false
	if int(desk._phase) != phase:
		push_error("stuck in phase %s waiting for %s" % [str(desk._phase), str(phase)])
		return false
	return true


func _drop(node: Node) -> void:
	if node.get_parent() != null:
		node.get_parent().remove_child(node)
	node.free()


func _fail(desk: DeskHud, why: String) -> int:
	push_error(why)
	if is_instance_valid(desk):
		if desk._voice != null:
			desk._voice.stop()
		desk.queue_free()
	return 1
