extends RefCounted
class_name CallSession
## Pure helpers for identity, intake matching, patience drain, and the KB panel.
## No scene tree. Smoke tests call these directly.


const BREAK_SECONDS := 15.0
const BREAK_STRESS_PER_SEC := 0.35


static func preidentified(percent: float, roll: float) -> bool:
	if percent <= 0.0:
		return false
	if percent >= 100.0:
		return true
	return roll * 100.0 < percent


static func patience_of(call: Dictionary) -> Dictionary:
	var personality := str(call.get("personality", "calm"))
	var vip := bool(call.get("vip", false))
	var base := {
		"max": 110.0,
		"drain": 0.45,
		"hold_mult": 2.0,
		"slow_after": 18.0,
		"slow_mult": 1.65,
		"irrelevant_hit": 12.0,
		"snap_stress": 6.0,
		"hangup": true,
	}
	if personality == "anxious":
		base["max"] = 96.0
		base["drain"] = 0.55
		base["hold_mult"] = 2.15
		base["slow_after"] = 14.0
		base["slow_mult"] = 1.8
		base["irrelevant_hit"] = 14.0
		base["snap_stress"] = 9.0
	elif personality == "angry":
		base["max"] = 80.0
		base["drain"] = 0.62
		base["hold_mult"] = 2.35
		base["slow_after"] = 11.0
		base["slow_mult"] = 1.9
		base["irrelevant_hit"] = 16.0
		base["snap_stress"] = 12.0
	if vip:
		base["max"] = 64.0
		base["drain"] = 0.7
		base["hold_mult"] = 2.5
		base["slow_after"] = 8.0
		base["slow_mult"] = 2.0
		base["irrelevant_hit"] = 18.0
		base["snap_stress"] = 16.0
	var raw: Variant = call.get("patience", {})
	if typeof(raw) == TYPE_DICTIONARY:
		var extra: Dictionary = raw
		for key in extra.keys():
			base[str(key)] = extra[key]
	base["max"] = maxf(float(base["max"]), 1.0)
	base["drain"] = float(base["drain"])
	base["hold_mult"] = float(base["hold_mult"])
	base["slow_after"] = float(base["slow_after"])
	base["slow_mult"] = float(base["slow_mult"])
	base["irrelevant_hit"] = float(base["irrelevant_hit"])
	base["snap_stress"] = float(base["snap_stress"])
	base["hangup"] = bool(base["hangup"])
	return base


static func drain_per_sec(profile: Dictionary, on_hold: bool, idle_sec: float) -> float:
	var rate := float(profile.get("drain", 0.5))
	if on_hold:
		return rate * float(profile.get("hold_mult", 2.0))
	if idle_sec >= float(profile.get("slow_after", 18.0)):
		return rate * float(profile.get("slow_mult", 1.6))
	return rate


static func normalize_words(raw: String) -> String:
	var t := raw.strip_edges().to_lower()
	var marks: Array = [".", ",", "!", "?", ";", ":", "\"", "'", "-"]
	for mark in marks:
		t = t.replace(str(mark), "")
	while t.find("  ") >= 0:
		t = t.replace("  ", " ")
	return t


static func match_question(text: String, questions: Array, asked: Array) -> Dictionary:
	var spoken := normalize_words(text)
	if spoken == "":
		return {}
	var best: Dictionary = {}
	var best_score := 0
	for item in questions:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var q: Dictionary = item
		var qid := str(q.get("id", ""))
		if qid in asked:
			continue
		var score := 0
		var keys: Array = q.get("keywords", [])
		for key in keys:
			var word := normalize_words(str(key))
			if word != "" and spoken.find(word) >= 0:
				score += 2
		var prompt := normalize_words(str(q.get("prompt", "")))
		if prompt != "" and (spoken.find(prompt) >= 0 or prompt.find(spoken) >= 0):
			score += 3
		if score > best_score:
			best_score = score
			best = q
	if best_score < 2:
		return {}
	return best


static func knowledge_bbcode(
	call: Dictionary,
	identity_open: bool,
	show_caller_id: bool,
	clues: Array,
	unlocked: bool,
	relevant: int,
	need: int
) -> String:
	if not identity_open:
		var hidden := "[b]Unknown caller[/b]\nThe directory stays blank until you type the name they gave you.\n\n"
		if show_caller_id:
			hidden += "[color=#e0a030]Caller ID %s\nLikely %s. You still type it to confirm.[/color]\n\n" % [
				str(call.get("phone", "")),
				str(call.get("caller_name", "")),
			]
		hidden += "[color=#8a9ba8]Issue, account, and the KB stay locked.[/color]"
		return hidden
	var profile: Dictionary = call.get("profile", {})
	var out := "[b]%s[/b]\n%s" % [str(call.get("caller_name", "")), str(call.get("department", ""))]
	var title := str(profile.get("title", ""))
	if title != "":
		out += " · " + title
	out += "\n"
	var site := str(profile.get("site", ""))
	var account := str(profile.get("account", ""))
	var phone := str(call.get("phone", ""))
	if site != "":
		out += site + "\n"
	if account != "":
		out += "Account [b]%s[/b]\n" % account
	if phone != "":
		out += "Ext %s\n" % phone
	if bool(call.get("vip", false)):
		out += "[color=#e0a030]VIP. Patience is short.[/color]\n"
	out += "\n[color=#3dba9c][b]What they've told you[/b][/color]\n"
	if clues.is_empty():
		out += "[color=#8a9ba8]Nothing solid yet. Ask what they're on, what they see, when it started, what changed, and who else is hit.[/color]\n"
	else:
		for clue in clues:
			out += "• %s\n" % str(clue)
	if not unlocked:
		var left := need - relevant
		if left < 0:
			left = 0
		out += "\n[color=#e0a030]Cause list is still vague. %d more relevant answer%s before the KB names the fix.[/color]" % [
			left,
			"" if left == 1 else "s",
		]
	return out
