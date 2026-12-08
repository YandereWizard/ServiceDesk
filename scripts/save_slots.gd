extends RefCounted
class_name SaveSlots
## Three manual slots plus an end-of-day autosave. JSON under user://saves/.
## Settings stay in user://settings.cfg. A slot stores that path, not a copy.


const DIR := "user://saves"
const AUTO := "autosave"
const SLOT_IDS := ["slot_1", "slot_2", "slot_3"]
const SETTINGS_REF := "user://settings.cfg"


static func slot_path(slot_id: String) -> String:
	return "%s/%s.json" % [DIR, slot_id]


static func ensure_dir() -> void:
	var abs_path := ProjectSettings.globalize_path(DIR)
	DirAccess.make_dir_recursive_absolute(abs_path)


static func write_slot(slot_id: String, snapshot: Dictionary) -> bool:
	ensure_dir()
	var data := snapshot.duplicate(true)
	data["slot"] = slot_id
	data["saved_at"] = Time.get_datetime_string_from_system(true)
	data["settings_ref"] = SETTINGS_REF
	var file := FileAccess.open(slot_path(slot_id), FileAccess.WRITE)
	if file == null:
		push_error("Could not write %s" % slot_path(slot_id))
		return false
	file.store_string(JSON.stringify(data, "\t"))
	file.close()
	return true


static func read_slot(slot_id: String) -> Dictionary:
	var path := slot_path(slot_id)
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	return parsed


static func has_any() -> bool:
	if not read_slot(AUTO).is_empty():
		return true
	for slot_id in SLOT_IDS:
		if not read_slot(slot_id).is_empty():
			return true
	return false


static func newest() -> Dictionary:
	var best: Dictionary = {}
	var best_stamp := ""
	var ids: Array = [AUTO]
	ids.append_array(SLOT_IDS)
	for slot_id in ids:
		var row := read_slot(str(slot_id))
		if row.is_empty():
			continue
		var stamp := str(row.get("saved_at", ""))
		if best.is_empty() or stamp >= best_stamp:
			best = row
			best_stamp = stamp
	return best


static func capture(extra: Dictionary = {}) -> Dictionary:
	var progress := _split_progress(GameState.mg_snapshot())
	var data := {
		"version": 1,
		"day_index": GameState.day_index,
		"day_label": GameState.day_label,
		"days_completed": GameState.days_completed,
		"bank": GameState.bank,
		"stress": GameState.stress,
		"calls_taken": GameState.calls_taken,
		"stress_deaths": GameState.stress_deaths,
		"base_pay": GameState.base_pay,
		"retirement_goal": GameState.retirement_goal,
		"combo": GameState.combo,
		"max_combo": GameState.max_combo,
		"combo_at_day_start": GameState.combo_at_day_start,
		"callbacks_at_day_start": GameState.callbacks_at_day_start.duplicate(),
		"pending_callbacks": GameState.pending_callbacks.duplicate(),
		"shift_active": GameState.shift_active,
		"real_elapsed": GameState.real_elapsed,
		"grades": GameState.grades_copy(),
		"minigames": progress.get("minigames", {}),
		"upgrades": progress.get("upgrades", {}),
		"unlocked": progress.get("unlocked", []),
		"settings_ref": SETTINGS_REF,
	}
	for key in extra.keys():
		data[key] = extra[key]
	return data


static func apply(data: Dictionary) -> void:
	if data.is_empty():
		return
	GameState.bank = int(data.get("bank", 0))
	GameState.days_completed = int(data.get("days_completed", 0))
	GameState.day_index = int(data.get("day_index", 0))
	GameState.calls_taken = int(data.get("calls_taken", 0))
	GameState.stress_deaths = int(data.get("stress_deaths", 0))
	GameState.day_label = str(data.get("day_label", "Monday"))
	GameState.base_pay = int(data.get("base_pay", GameState.DEFAULT_BASE_PAY))
	GameState.retirement_goal = int(data.get("retirement_goal", GameState.DEFAULT_GOAL))
	GameState.combo = int(data.get("combo", 0))
	GameState.max_combo = int(data.get("max_combo", 0))
	GameState.combo_at_day_start = int(data.get("combo_at_day_start", GameState.combo))
	GameState.callbacks_at_day_start = _string_array(data.get("callbacks_at_day_start", []))
	GameState.pending_callbacks = _string_array(data.get("pending_callbacks", []))
	GameState.stress = float(data.get("stress", GameState.STRESS_START))
	GameState.real_elapsed = float(data.get("real_elapsed", 0.0))
	GameState.call_grades.clear()
	var grades: Variant = data.get("grades", [])
	if typeof(grades) == TYPE_ARRAY:
		for item in grades:
			if typeof(item) == TYPE_DICTIONARY:
				GameState.call_grades.append(item)
	var mg: Variant = data.get("minigames", {})
	if typeof(mg) == TYPE_DICTIONARY:
		GameState.mg_restore(mg)
	else:
		GameState.save_career()
	GameState.shift_active = false
	GameState.clock_running = false


static func summary(data: Dictionary) -> String:
	if data.is_empty():
		return "Empty"
	var when := str(data.get("saved_at", ""))
	var label := str(data.get("day_label", "Day"))
	var money := GameState.money(int(data.get("bank", 0)))
	var mid := ""
	if bool(data.get("shift_active", false)):
		mid = " · mid-shift"
	return "%s · %s%s · %s" % [label, money, mid, when]


static func _split_progress(mg: Dictionary) -> Dictionary:
	var unlocked: Array = []
	var upgrades: Dictionary = {}
	for key in mg.keys():
		var value: Variant = mg[key]
		if typeof(value) == TYPE_BOOL and bool(value):
			unlocked.append(str(key))
		elif typeof(value) == TYPE_INT or typeof(value) == TYPE_FLOAT:
			upgrades[str(key)] = value
	return {
		"minigames": mg.duplicate(true),
		"upgrades": upgrades,
		"unlocked": unlocked,
	}


static func _string_array(value: Variant) -> Array:
	var out: Array = []
	if typeof(value) != TYPE_ARRAY:
		return out
	for item in value:
		out.append(str(item))
	return out
