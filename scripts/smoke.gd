extends Node
## Headless Monday checks. Launch with:
## godot --headless --path . res://scenes/smoke.tscn


func _ready() -> void:
	_run()


func _run() -> void:
	var errors := 0
	errors += _test_rules()
	errors += _test_files()
	errors += _test_voice_guard()
	errors += _test_hold()
	errors += await _test_perfect_call("res://data/calls/password_purge.json", "Morgan Ellery", false)
	errors += await _test_perfect_call("res://data/calls/outage_harper.json", "Harper Quinn", true)
	errors += _test_economy()
	print("SMOKE_ERRORS %d" % errors)
	# The audio server drops the last clips a few frames after the player stops.
	for _i in 8:
		await get_tree().process_frame
	get_tree().quit(errors)


func _test_rules() -> int:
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
	for path in all_paths:
		var call: Dictionary = CallData.read_json(str(path))
		if call.is_empty():
			push_error("missing %s" % str(path))
			return 1
		for key in ["caller_name", "personality", "call_type", "voice_dir", "sop", "ring", "greet", "diagnose", "resolve", "close"]:
			if not call.has(key):
				push_error("%s missing %s" % [str(path), key])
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
	var voice := CallVoice.new()
	add_child(voice)
	voice.set_call("password_purge")
	voice.stop()
	voice.speak("no_such_clip_smoke", "This line has no baked audio.")
	voice.stop()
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
	desk._name_edit.text = caller
	desk._on_name_submit()
	if not await _wait_phase(desk, DeskHud.Phase.DIAGNOSE):
		return _fail(desk, "diagnose phase")
	var call: Dictionary = CallData.read_json(path)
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
