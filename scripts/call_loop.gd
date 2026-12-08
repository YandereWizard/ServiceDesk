extends RefCounted
class_name CallLoop
## Day queue, directory check, and knowledge-base scoring for the four-step desk.
## Call files live in data/loop/. Nothing here touches the scene tree.


const CALLS_PATH := "res://data/loop/calls.json"
const KB_PATH := "res://data/loop/kb.json"
const DIRECTORY_PATH := "res://data/loop/directory.json"
const DAY_NAMES := ["Monday", "Tuesday", "Wednesday", "Thursday", "Friday"]

const FIXES := [
	["unlock_account", "Unlock account"],
	["reset_password", "Reset password"],
	["reregister_mfa", "Re-register MFA"],
	["clear_print_queue", "Clear print queue"],
	["map_drive", "Map network drive"],
	["reinstall_app", "Reinstall or repair app"],
	["remote_in", "Remote in"],
	["escalate_tier2", "Escalate to Tier 2"],
]

static var _cache: Dictionary = {}


static func catalog() -> Dictionary:
	if not _cache.is_empty():
		return _cache
	var calls_doc := CallData.read_json(CALLS_PATH)
	var kb_doc := CallData.read_json(KB_PATH)
	var dir_doc := CallData.read_json(DIRECTORY_PATH)
	_cache = {
		"calls": calls_doc.get("calls", []),
		"articles": kb_doc.get("articles", []),
		"people": dir_doc.get("people", []),
	}
	return _cache


static func clear_cache() -> void:
	_cache = {}


static func all_calls() -> Array:
	var rows: Array = catalog().get("calls", [])
	return rows


static func articles() -> Array:
	return catalog().get("articles", [])


static func people() -> Array:
	return catalog().get("people", [])


static func counts() -> Dictionary:
	var simple_n := 0
	var complex_n := 0
	var social_n := 0
	for item in all_calls():
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var call: Dictionary = item
		if bool(call.get("social_engineer", false)):
			social_n += 1
		elif bool(call.get("complex", false)):
			complex_n += 1
		else:
			simple_n += 1
	return {
		"simple": simple_n,
		"complex": complex_n,
		"social": social_n,
		"kb": articles().size(),
	}


static func volume_for(day_index: int) -> int:
	return mini(12, 6 + maxi(day_index, 0))


static func complex_target(day_index: int, volume: int) -> int:
	if day_index <= 0:
		return 0
	if day_index == 1:
		return 1
	return clampi(int(round(float(volume) * 0.22)), 1, maxi(volume - 3, 1))


static func start_stress_for(day_index: int) -> float:
	if day_index <= 0:
		return 16.0
	if day_index == 1:
		return 20.0
	return minf(40.0, 20.0 + float(day_index - 1) * 2.0)


static func day_label(day_index: int) -> String:
	var index := maxi(day_index, 0)
	var name: String = DAY_NAMES[index % DAY_NAMES.size()]
	var week := int(index / DAY_NAMES.size()) + 1
	if week == 1:
		return name
	return "Week %d %s" % [week, name]


static func find_call(call_id: String) -> Dictionary:
	var cleaned := call_id.trim_suffix("_cb")
	for item in all_calls():
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var call: Dictionary = item
		if str(call.get("id", "")) == cleaned:
			return call
	return {}


static func find_article(article_id: String) -> Dictionary:
	for item in articles():
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var article: Dictionary = item
		if str(article.get("id", "")) == article_id:
			return article
	return {}


static func build_shift(day_index: int, callback_ids: Array) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12000 + maxi(day_index, 0) * 97
	var volume := volume_for(day_index)
	var complex_n := complex_target(day_index, volume)
	var simple_pool: Array = []
	var complex_pool: Array = []
	var social_pool: Array = []
	for item in all_calls():
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var call: Dictionary = item
		if bool(call.get("social_engineer", false)):
			social_pool.append(call)
		elif bool(call.get("complex", false)):
			complex_pool.append(call)
		else:
			simple_pool.append(call)
	var chosen: Array = []
	chosen.append_array(_pick_weighted(complex_pool, complex_n, day_index, rng))
	chosen.append_array(_pick_weighted(simple_pool, volume - chosen.size(), day_index, rng))
	_shuffle(chosen, rng)
	var career := 0
	for day in range(maxi(day_index, 0)):
		career += volume_for(day)
	var social_used := 0
	for slot in range(chosen.size()):
		if social_pool.is_empty():
			break
		if (career + slot) % 15 != 14:
			continue
		var idx := slot
		if bool((chosen[idx] as Dictionary).get("complex", false)):
			for j in chosen.size():
				var other: Dictionary = chosen[j]
				if not bool(other.get("complex", false)) and not bool(other.get("social_engineer", false)):
					idx = j
					break
		var se: Dictionary = social_pool[social_used % social_pool.size()]
		social_used += 1
		chosen[idx] = se
	var calls: Array = []
	for item in chosen:
		calls.append(_prepare(item, day_index, rng))
	var front: Array = []
	for raw_id in callback_ids:
		var base := find_call(str(raw_id))
		if base.is_empty() or bool(base.get("social_engineer", false)):
			continue
		front.append(_as_callback(_prepare(base, day_index, rng)))
		if front.size() >= 2:
			break
	for i in range(front.size() - 1, -1, -1):
		calls.insert(0, front[i])
	var complex_count := 0
	var social_count := 0
	for item2 in calls:
		var row: Dictionary = item2
		if bool(row.get("social_engineer", false)):
			social_count += 1
		elif bool(row.get("complex", false)):
			complex_count += 1
	return {
		"label": day_label(day_index),
		"floor": "Northwave Corp — Floor 2",
		"base_pay": 186,
		"retirement_goal": 3000000,
		"start_stress": start_stress_for(day_index),
		"caller_id_percent": 0,
		"calls": calls,
		"complex_count": complex_count,
		"social_count": social_count,
		"day_index": day_index,
	}


static func _prepare(source: Dictionary, day_index: int, rng: RandomNumberGenerator) -> Dictionary:
	var call := source.duplicate(true)
	var scale := clampf(1.0 - float(maxi(day_index, 0)) * 0.07, 0.52, 1.0)
	var patience := float(call.get("patience", 80)) * scale * _patience_mult(str(call.get("personality", "calm")))
	call["patience"] = maxi(int(patience), 28)
	if day_index >= 3 and str(call.get("personality", "")) == "impatient_vp":
		call["stress_wrong"] = float(call.get("stress_wrong", 8)) * 1.25
	call["is_callback"] = false
	if rng.randf() < 0.0:
		pass
	return call


static func _as_callback(call: Dictionary) -> Dictionary:
	var copy := call.duplicate(true)
	copy["id"] = "%s_cb" % str(call.get("id", "call"))
	copy["subject"] = "Callback — %s" % str(call.get("subject", "still broken"))
	copy["intro"] = "Hi, it's me again. It's still not fixed. %s" % str(call.get("intro", ""))
	copy["is_callback"] = true
	copy["patience"] = maxi(int(float(call.get("patience", 60)) * 0.75), 24)
	copy["pay_best"] = maxi(int(float(call.get("pay_best", 40)) * 0.55), 12)
	copy["pay_partial"] = maxi(int(float(call.get("pay_partial", 12)) * 0.5), 4)
	copy["ticket_id"] = "%s-CB" % str(call.get("ticket_id", "INC"))
	return copy


static func _patience_mult(personality: String) -> float:
	if personality == "impatient_vp":
		return 0.7
	if personality == "already_restarted":
		return 0.84
	if personality == "repeat_caller":
		return 0.8
	if personality == "anxious":
		return 0.9
	if personality == "apologetic":
		return 1.12
	return 1.0


static func _weight(call: Dictionary, day_index: int) -> float:
	var personality := str(call.get("personality", "calm"))
	var hard := personality == "impatient_vp" or personality == "already_restarted" or personality == "repeat_caller"
	var soft := personality == "apologetic" or personality == "calm"
	if day_index <= 0:
		if soft:
			return 3.2
		if personality == "anxious":
			return 1.6
		if hard:
			return 0.35
	elif day_index == 1:
		if soft:
			return 2.0
		if hard:
			return 0.8
	elif day_index >= 3 and hard:
		return 3.0
	return 1.0


static func _pick_weighted(pool: Array, count: int, day_index: int, rng: RandomNumberGenerator) -> Array:
	var bag: Array = pool.duplicate()
	var out: Array = []
	var want := maxi(count, 0)
	while out.size() < want and not bag.is_empty():
		var total := 0.0
		var weights: Array = []
		for item in bag:
			var w := _weight(item, day_index)
			weights.append(w)
			total += w
		if total <= 0.0:
			out.append(bag[0])
			bag.remove_at(0)
			continue
		var roll := rng.randf() * total
		var idx := bag.size() - 1
		for i in bag.size():
			roll -= float(weights[i])
			if roll <= 0.0:
				idx = i
				break
		out.append(bag[idx])
		bag.remove_at(idx)
	return out


static func _shuffle(rows: Array, rng: RandomNumberGenerator) -> void:
	for i in range(rows.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var swap = rows[i]
		rows[i] = rows[j]
		rows[j] = swap


static func claimed_department(call: Dictionary) -> String:
	return str(call.get("claimed_department", call.get("department", "")))


static func claimed_id(call: Dictionary) -> String:
	return str(call.get("claimed_id", call.get("employee_id", "")))


static func detail_ok(call: Dictionary) -> bool:
	if bool(call.get("social_engineer", false)):
		return false
	if claimed_department(call) != str(call.get("department", "")):
		return false
	if claimed_id(call) != str(call.get("employee_id", "")):
		return false
	return true


static func lookup_name(person_name: String) -> Dictionary:
	for item in people():
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var row: Dictionary = item
		if GradeRules.names_match(person_name, str(row.get("name", ""))):
			return row
	return {}


static func lookup_id(employee_id: String) -> Dictionary:
	var want := employee_id.strip_edges().to_upper()
	for item in people():
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var row: Dictionary = item
		if str(row.get("employee_id", "")).to_upper() == want:
			return row
	return {}


static func directory_lines(call: Dictionary) -> PackedStringArray:
	var lines: PackedStringArray = []
	var claimed_name := str(call.get("caller_name", ""))
	lines.append("They said: %s · %s · %s" % [claimed_name, claimed_department(call), claimed_id(call)])
	var by_name := lookup_name(claimed_name)
	if by_name.is_empty():
		lines.append("Directory: no employee under that name.")
	else:
		lines.append("Directory: %s · %s · %s" % [
			str(by_name.get("name", "")),
			str(by_name.get("department", "")),
			str(by_name.get("employee_id", "")),
		])
	var by_id := lookup_id(claimed_id(call))
	if by_id.is_empty():
		lines.append("%s is not an employee ID." % claimed_id(call))
	elif str(by_id.get("name", "")) != str(by_name.get("name", claimed_name)):
		lines.append("%s belongs to %s, %s." % [
			claimed_id(call),
			str(by_id.get("name", "")),
			str(by_id.get("department", "")),
		])
	return lines


static func search_kb(query: String, article_rows: Array = []) -> Array:
	var rows := article_rows
	if rows.is_empty():
		rows = articles()
	var words := _words(query)
	var scored: Array = []
	for item in rows:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var article: Dictionary = item
		var score := _score_article(words, article)
		if score <= 0:
			continue
		var copy := article.duplicate(true)
		copy["score"] = score
		scored.append(copy)
	scored.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("score", 0)) > int(b.get("score", 0))
	)
	var top: Array = []
	for i in mini(4, scored.size()):
		top.append(scored[i])
	return top


static func _words(text: String) -> PackedStringArray:
	var cleaned := text.to_lower()
	var marks := [".", ",", "!", "?", ";", ":", "\"", "'", "-", "/", "\\"]
	for mark in marks:
		cleaned = cleaned.replace(str(mark), " ")
	var parts := cleaned.split(" ", false)
	var out: PackedStringArray = []
	for part in parts:
		if part.length() >= 3:
			out.append(part)
	return out


static func _score_article(words: PackedStringArray, article: Dictionary) -> int:
	var keys: Dictionary = {}
	for key in article.get("keywords", []):
		keys[str(key).to_lower()] = true
	var title := {}
	for word in _words(str(article.get("title", ""))):
		title[word] = true
	var body := {}
	for word in _words(str(article.get("summary", ""))):
		body[word] = true
	var score := 0
	for word in words:
		if keys.has(word):
			score += 3
		elif title.has(word):
			score += 2
		elif body.has(word):
			score += 1
	return score


static func multiplier(streak: int) -> float:
	if streak >= 5:
		return 1.5
	if streak == 4:
		return 1.4
	if streak == 3:
		return 1.25
	if streak == 2:
		return 1.15
	return 1.0


static func personality_stress(personality: String, amount: float) -> float:
	if personality == "impatient_vp":
		return amount * 1.35
	if personality == "apologetic":
		return amount * 0.75
	if personality == "anxious":
		return amount * 1.1
	return amount


## Outcome of a toolbox action.
## streak: "up", "hold", or "break".
static func grade_fix(call: Dictionary, fix_id: String, bad_verify: bool) -> Dictionary:
	var se := bool(call.get("social_engineer", false))
	var simple := not bool(call.get("complex", false))
	if se and bad_verify:
		if fix_id == "escalate_security":
			return _outcome(40, -2.0, "up", true, false, 5, "best", "Security has the call. You caught the mismatch before the account changed.", false)
		if fix_id == "escalate_tier2":
			return _outcome(8, 6.0, "hold", false, false, 3, "escalate", "Tier 2 can see the mismatch. The account was not changed.", false)
		return _outcome(-48, 22.0, "break", false, true, 1, "wrong", "That account just changed for someone who failed the directory check.", false)
	if se:
		return _outcome(int(call.get("pay_best", 70)), -2.0, "up", true, false, 5, "best", "You stopped it at the directory. Security has the note.", false)
	if fix_id == "escalate_security":
		var stress := personality_stress(str(call.get("personality", "")), 6.0)
		return _outcome(4, stress, "break", false, false, 2, "wrong", "Security didn't need this one. The caller still has the original problem.", false)
	if fix_id == "escalate_tier2":
		var pay := int(call.get("pay_escalate", 6))
		var esc_stress := 8.0 if simple else 4.0
		esc_stress = personality_stress(str(call.get("personality", "")), esc_stress)
		var line := "Tier 2 has it. Escalating a call the desk can finish pays less, and it isn't a first-call close."
		if not simple:
			line = "Tier 2 has the hard one. It pays less than walking the article, and it misses first-call resolution."
		return _outcome(pay, esc_stress, "break", false, false, 3, "escalate", line, false)
	var best := str(call.get("best_fix", ""))
	var partial := str(call.get("partial_fix", ""))
	if fix_id == best:
		var best_pay := int(call.get("pay_best", 42))
		var best_stress := float(call.get("stress_best", -1.5))
		if bool(call.get("complex", false)) and not bool(call.get("kb_done", false)):
			return _outcome(int(call.get("pay_partial", 40)), 2.0, "hold", false, false, 3, "partial", "The right tool, without the article. It'll hold for now and they'll call back.", true)
		return _outcome(best_pay, best_stress, "up", true, false, 5, "best", str(call.get("best_line", "That fixed it.")), false)
	if fix_id == partial:
		return _outcome(int(call.get("pay_partial", 16)), 3.0, "hold", false, false, 3, "partial", str(call.get("partial_line", "It kind of works.")), true)
	var wrong_stress := personality_stress(str(call.get("personality", "")), float(call.get("stress_wrong", 8)))
	return _outcome(0, wrong_stress, "break", false, false, 2, "wrong", str(call.get("wrong_line", "That didn't fix it.")), false)


static func _outcome(pay: int, stress: float, streak: String, fcr: bool, incident: bool, rating: int, tier: String, line: String, callback: bool) -> Dictionary:
	return {
		"pay": pay,
		"stress": stress,
		"streak": streak,
		"fcr": fcr,
		"incident": incident,
		"rating": rating,
		"tier": tier,
		"line": line,
		"callback": callback,
	}


static func apply_resolution(pay: int, correct: bool) -> Dictionary:
	if correct:
		return {"pay": pay, "stress": 0.0, "rating_delta": 0}
	var next := pay
	if next > 0:
		next = int(floor(float(next) * 0.8))
	return {"pay": next, "stress": 2.0, "rating_delta": -1}


static func fix_label(fix_id: String) -> String:
	for pair in FIXES:
		if str(pair[0]) == fix_id:
			return str(pair[1])
	if fix_id == "escalate_security":
		return "Escalate to security"
	return fix_id
