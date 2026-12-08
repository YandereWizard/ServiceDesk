extends RefCounted
class_name GradeRules
## Pure grading for a helpdesk call. No scene tree, so smoke tests can call it.
## Letters are S-D. Bonus dollars are the Monday pay table.

const BONUS_S := 72
const BONUS_A := 48
const BONUS_B := 28
const BONUS_C := 12
const BONUS_D := 0


static func letter_for_percent(pct: float) -> String:
	if pct >= 94.0:
		return "S"
	if pct >= 84.0:
		return "A"
	if pct >= 72.0:
		return "B"
	if pct >= 60.0:
		return "C"
	return "D"


static func bonus_for_letter(letter: String) -> int:
	if letter == "S":
		return BONUS_S
	if letter == "A":
		return BONUS_A
	if letter == "B":
		return BONUS_B
	if letter == "C":
		return BONUS_C
	return BONUS_D


static func normalize_name(raw: String) -> String:
	var t := raw.strip_edges().to_lower()
	var marks: Array = [".", ",", "!", "?", ";", ":", "\"", "'", "-"]
	for mark in marks:
		t = t.replace(str(mark), "")
	while t.find("  ") >= 0:
		t = t.replace("  ", " ")
	return t


## Case and punctuation are ignored. A small edit distance still counts,
## so a mumbled or mistyped letter does not fail a name the player clearly has.
static func names_match(typed: String, expected: String) -> bool:
	var a := normalize_name(typed)
	var b := normalize_name(expected)
	if a == "" or b == "":
		return false
	if a == b:
		return true
	var dist := _levenshtein(a, b)
	var limit := 1
	if b.length() >= 12:
		limit = 2
	return dist <= limit


static func _levenshtein(a: String, b: String) -> int:
	var n := a.length()
	var m := b.length()
	if n == 0:
		return m
	if m == 0:
		return n
	var prev: Array = []
	prev.resize(m + 1)
	for j in range(m + 1):
		prev[j] = j
	for i in range(n):
		var cur: Array = []
		cur.resize(m + 1)
		cur[0] = i + 1
		var ca := a.substr(i, 1)
		for j in range(m):
			var cost := 0
			if ca != b.substr(j, 1):
				cost = 1
			var delete_cost := int(prev[j + 1]) + 1
			var insert_cost := int(cur[j]) + 1
			var swap_cost := int(prev[j]) + cost
			cur[j + 1] = mini(delete_cost, mini(insert_cost, swap_cost))
		prev = cur
	return int(prev[m])


## Spoken or typed open. Order does not matter. Needs a thanks,
## the words "service desk", and an offer to help.
static func checkpoint_greeting(text: String) -> bool:
	var t := _normalize_speech(text)
	if t == "":
		return false
	var flat := t.replace(" ", "")
	var thanks := t.find("thank you") >= 0 or flat.find("thankyou") >= 0 or t.find("thank u") >= 0
	for bit in t.split(" ", false):
		if str(bit) == "thanks":
			thanks = true
	var desk := t.find("service desk") >= 0 or flat.find("servicedesk") >= 0
	var help := t.find("help") >= 0
	return thanks and desk and help


## Closing line. "Is there anything else I can help with?" and close paraphrases.
static func checkpoint_closing(text: String) -> bool:
	var t := _normalize_speech(text)
	if t.find("help") < 0:
		return false
	return t.find("anything else") >= 0 or t.find("something else") >= 0 or t.find("else i can") >= 0


static func _normalize_speech(text: String) -> String:
	var t := text.strip_edges().to_lower()
	var marks: Array = [",", ".", "!", "?", ";", ":", "\"", "'", "-", "_"]
	for mark in marks:
		t = t.replace(str(mark), " ")
	while t.find("  ") >= 0:
		t = t.replace("  ", " ")
	return t.strip_edges()


static func score_greeting(text: String) -> Dictionary:
	var t := text.strip_edges().to_lower()
	if t.length() < 2:
		return {"score": 12.0, "rude": false, "note": "You barely greeted them."}
	var rude_words: Array = ["shut up", "stupid", "idiot", "whatever", "hurry up", "waste of", "dumb"]
	for w in rude_words:
		if t.find(str(w)) >= 0:
			return {"score": 8.0, "rude": true, "note": "The greeting was rude."}
	var polite := _has_any(t, ["hello", "hi", "hey", "good morning", "good afternoon", "good evening", "thanks for calling", "northwave"])
	var help := _has_any(t, ["help", "assist", "support", "what can i", "how can i", "what seems", "how may i"])
	if polite and help:
		return {"score": 100.0, "rude": false, "note": "Hello plus an offer to help."}
	if polite:
		return {"score": 78.0, "rude": false, "note": "You said hello, but didn't offer help."}
	if help:
		return {"score": 70.0, "rude": false, "note": "You offered help without a greeting."}
	return {"score": 42.0, "rude": false, "note": "That didn't land as a greeting."}


static func _has_any(text: String, phrases: Array) -> bool:
	for phrase in phrases:
		if _has_phrase(text, str(phrase)):
			return true
	return false


static func _has_phrase(text: String, phrase: String) -> bool:
	if phrase.find(" ") >= 0 or phrase.length() > 3:
		return text.find(phrase) >= 0
	var cleaned := text
	var marks: Array = [",", ".", "!", "?", ";", ":", "\"", "'"]
	for mark in marks:
		cleaned = cleaned.replace(str(mark), " ")
	var bits := cleaned.split(" ", false)
	for bit in bits:
		if str(bit) == phrase:
			return true
	return false


static func name_result(ok: bool, attempts: int) -> Dictionary:
	if ok and attempts == 0:
		return {"score": 100.0, "note": "Name matched on the first try."}
	if ok and attempts == 1:
		return {"score": 84.0, "note": "Right name, after one miss."}
	if ok:
		return {"score": 70.0, "note": "Right name, eventually."}
	return {"score": 0.0, "note": "Caller was never verified."}


static func fix_result(diag_ok: bool, resolve_ok: bool, escalated: bool, order_errors: int) -> Dictionary:
	var score := 18.0
	var note := "Wrong problem and the wrong close."
	if diag_ok and resolve_ok and escalated:
		score = 100.0
		note = "Right problem, and escalating was the SOP close."
	elif diag_ok and resolve_ok:
		score = 100.0
		note = "Right problem, and the close matches the SOP."
	elif diag_ok and not resolve_ok and escalated:
		score = 52.0
		note = "You named the problem, then escalated a desk-side fix."
	elif diag_ok and not resolve_ok:
		score = 48.0
		note = "You named the problem, then ran the wrong close."
	elif not diag_ok and resolve_ok and escalated:
		score = 60.0
		note = "Escalating was right, but the diagnosis was off."
	elif not diag_ok and resolve_ok:
		score = 58.0
		note = "The close matched the SOP, but the diagnosis was off."
	if order_errors > 0 and resolve_ok and not escalated:
		score = minf(score, 86.0)
		note += " The checklist was out of order."
	return {"score": score, "note": note}


static func speed_result(elapsed: float, target: float) -> Dictionary:
	var score := 100.0
	var note := "Inside the %s target." % _clock(target)
	if target > 0.0 and elapsed > target:
		score = clampf(100.0 - ((elapsed - target) / target) * 70.0, 15.0, 100.0)
		note = "Call %s against a %s target. Overtime also feeds stress." % [_clock(elapsed), _clock(target)]
	else:
		note = "Call %s, inside the %s target." % [_clock(elapsed), _clock(target)]
	return {"score": score, "note": note}


static func info_result(relevant: int, irrelevant: int, need: int, skipped: bool) -> Dictionary:
	if skipped:
		return {"score": 0.0, "note": "Name was never verified, so intake was skipped."}
	if need <= 0:
		return {"score": 100.0, "note": "No intake on this ticket."}
	var ratio := clampf(float(relevant) / float(need), 0.0, 1.0)
	var score := clampf(ratio * 100.0 - float(irrelevant) * 8.0, 0.0, 100.0)
	var note := "Partial intake. The cause list stayed vague."
	if relevant >= need and irrelevant == 0:
		note = "Enough relevant detail, and no wasted questions."
	elif relevant >= need:
		note = "The cause list unlocked, after a question that didn't help."
	elif relevant == 0:
		note = "You diagnosed without asking."
	return {"score": score, "note": note}


static func tone_result(tone_score: float, greet_rude: bool) -> Dictionary:
	var score := clampf(tone_score, 0.0, 100.0)
	var note := "Professional close."
	if score >= 90.0:
		note = "Professional close."
	elif score >= 70.0:
		note = "Polite enough, a little thin."
	elif score >= 50.0:
		note = "Abrupt close."
	else:
		note = "Curt close. QA heard the tone."
	if greet_rude:
		score = minf(score, 20.0)
		note = "The rude greeting dragged tone down."
	return {"score": score, "note": note}


static func hangup_grade(call: Dictionary, elapsed: float) -> Dictionary:
	var reasons: Array = [
		"Greeting — the call ended before QA could use it.",
		"Verification — patience hit zero.",
		"Intake — unfinished.",
		"Fix — no close. The caller hung up.",
		"Speed — %s on the line before they left." % _clock(elapsed),
		"Tone — they ran out of patience.",
	]
	var roasts: Dictionary = call.get("grade_roast", {})
	return {
		"call_id": str(call.get("id", "")),
		"title": str(call.get("title", "")),
		"ticket_id": str(call.get("ticket_id", "")),
		"caller_name": str(call.get("caller_name", "")),
		"percent": 20.0,
		"letter": "D",
		"points": 20,
		"bonus": BONUS_D,
		"hung_up": true,
		"breakdown": {"greeting": 0.0, "name": 0.0, "info": 0.0, "fix": 0.0, "speed": 20.0, "tone": 0.0},
		"reasons": reasons,
		"elapsed": elapsed,
		"roast": str(roasts.get("D", "Lead: They hung up. The ticket is a miss.")),
	}


static func compose(call: Dictionary, state: Dictionary) -> Dictionary:
	if bool(state.get("hung_up", false)):
		return hangup_grade(call, float(state.get("elapsed", 0.0)))
	var greet_score := float(state.get("greet_score", 0.0))
	var greet_note := str(state.get("greet_note", ""))
	var greet_rude := bool(state.get("greet_rude", false))
	var name_pack: Dictionary = name_result(bool(state.get("name_ok", false)), int(state.get("name_attempts", 0)))
	var fix_pack: Dictionary = fix_result(
		bool(state.get("diagnose_correct", false)),
		bool(state.get("resolve_ok", false)),
		bool(state.get("escalated", false)),
		int(state.get("order_errors", 0))
	)
	var speed_pack: Dictionary = speed_result(float(state.get("elapsed", 0.0)), float(call.get("target_seconds", 90)))
	var tone_raw := float(state.get("tone_score", 70.0))
	if state.has("patience_ratio"):
		var patience_pct := clampf(float(state.get("patience_ratio", 1.0)), 0.0, 1.0) * 100.0
		tone_raw = tone_raw * 0.8 + patience_pct * 0.2
	var tone_pack: Dictionary = tone_result(tone_raw, greet_rude)
	var tracked := bool(state.get("info_tracked", false))
	var info_pack: Dictionary = info_result(
		int(state.get("info_relevant", 0)),
		int(state.get("info_irrelevant", 0)),
		int(state.get("info_need", 3)),
		bool(state.get("info_skipped", false))
	)
	var info_score := float(info_pack.get("score", 100.0))
	var name_score := float(name_pack.get("score", 0.0))
	var fix_score := float(fix_pack.get("score", 0.0))
	var speed_score := float(speed_pack.get("score", 0.0))
	var tone_score := float(tone_pack.get("score", 0.0))
	var total := 0.0
	if tracked:
		total = (
			greet_score * 0.13
			+ name_score * 0.13
			+ info_score * 0.12
			+ fix_score * 0.37
			+ speed_score * 0.12
			+ tone_score * 0.13
		)
	else:
		total = (
			greet_score * 0.15
			+ name_score * 0.15
			+ fix_score * 0.40
			+ speed_score * 0.15
			+ tone_score * 0.15
		)
	var letter := letter_for_percent(total)
	var roasts: Dictionary = call.get("grade_roast", {})
	var reasons: Array = [
		"Greeting %d%% — %s" % [int(round(greet_score)), greet_note],
		"Verification %d%% — %s" % [int(round(name_score)), str(name_pack.get("note", ""))],
		"Fix %d%% — %s" % [int(round(fix_score)), str(fix_pack.get("note", ""))],
		"Speed %d%% — %s" % [int(round(speed_score)), str(speed_pack.get("note", ""))],
		"Tone %d%% — %s" % [int(round(tone_score)), str(tone_pack.get("note", ""))],
	]
	if tracked:
		reasons.insert(2, "Intake %d%% — %s" % [int(round(info_score)), str(info_pack.get("note", ""))])
	return {
		"call_id": str(call.get("id", "")),
		"title": str(call.get("title", "")),
		"ticket_id": str(call.get("ticket_id", "")),
		"caller_name": str(call.get("caller_name", "")),
		"percent": total,
		"letter": letter,
		"points": int(round(total)),
		"bonus": bonus_for_letter(letter),
		"breakdown": {
			"greeting": greet_score,
			"name": float(name_pack.get("score", 0.0)),
			"fix": float(fix_pack.get("score", 0.0)),
			"speed": float(speed_pack.get("score", 0.0)),
			"tone": float(tone_pack.get("score", 0.0)),
		},
		"reasons": reasons,
		"elapsed": float(state.get("elapsed", 0.0)),
		"roast": str(roasts.get(letter, "Lead: Noted.")),
	}


static func _clock(seconds: float) -> String:
	var s := int(max(seconds, 0.0))
	return "%d:%02d" % [int(s / 60.0), s % 60]
