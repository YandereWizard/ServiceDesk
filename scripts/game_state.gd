extends Node
## Monday shift: stress, QA score, unbanked call bonuses, and the retirement bank.
## Dying resets this morning. Clocking out banks the day. user://career.cfg keeps the bank.

signal stress_changed(value: float)
signal score_changed(value: int)
signal grades_changed
signal clock_changed(text: String)
signal shift_failed

const STRESS_START := 16.0
const STRESS_FAIL := 100.0
const DEFAULT_BASE_PAY := 186
const DEFAULT_GOAL := 3000000
const SHIFT_START_MIN := 9 * 60
const GAME_MIN_PER_SEC := 0.7
const CAREER_PATH := "user://career.cfg"

var stress: float = STRESS_START
var score: int = 0
var call_grades: Array[Dictionary] = []
var shift_active: bool = false
var clock_running: bool = false
var real_elapsed: float = 0.0
var bank: int = 0
var days_completed: int = 0
var base_pay: int = DEFAULT_BASE_PAY
var retirement_goal: int = DEFAULT_GOAL
var day_label: String = "Monday"

var _clock_bucket: int = -1


func _ready() -> void:
	load_career()


func _process(delta: float) -> void:
	if not clock_running or not shift_active:
		return
	real_elapsed += delta
	var bucket := int(real_elapsed)
	if bucket != _clock_bucket:
		_clock_bucket = bucket
		clock_changed.emit(clock_text())


func begin_day(defn: Dictionary) -> void:
	day_label = str(defn.get("label", "Monday"))
	base_pay = int(defn.get("base_pay", DEFAULT_BASE_PAY))
	retirement_goal = int(defn.get("retirement_goal", DEFAULT_GOAL))
	stress = float(defn.get("start_stress", STRESS_START))
	score = 0
	call_grades.clear()
	shift_active = true
	clock_running = true
	real_elapsed = 0.0
	_clock_bucket = -1
	stress_changed.emit(stress)
	score_changed.emit(score)
	grades_changed.emit()
	clock_changed.emit(clock_text())


func reset_shift() -> void:
	begin_day({
		"label": day_label,
		"base_pay": base_pay,
		"retirement_goal": retirement_goal,
		"start_stress": STRESS_START,
	})


func add_stress(amount: float) -> void:
	if not shift_active:
		return
	var before := stress
	stress = clampf(stress + amount, 0.0, STRESS_FAIL)
	if not is_equal_approx(before, stress):
		stress_changed.emit(stress)
	if stress >= STRESS_FAIL:
		shift_active = false
		clock_running = false
		shift_failed.emit()


func relieve_stress(amount: float) -> void:
	add_stress(-absf(amount))


func add_score(points: int) -> void:
	score += points
	score_changed.emit(score)


func record_grade(grade_data: Dictionary) -> void:
	call_grades.append(grade_data)
	add_score(int(grade_data.get("points", 0)))
	grades_changed.emit()


func unbanked_bonus() -> int:
	var total := 0
	for g in call_grades:
		total += int(g.get("bonus", 0))
	return total


func day_total_pay() -> int:
	return base_pay + unbanked_bonus()


func bank_day() -> Dictionary:
	var bonus := unbanked_bonus()
	var total := base_pay + bonus
	bank += total
	days_completed += 1
	shift_active = false
	clock_running = false
	save_career()
	return {
		"day_label": day_label,
		"base_pay": base_pay,
		"bonus": bonus,
		"total": total,
		"bank": bank,
		"days_completed": days_completed,
		"retirement_goal": retirement_goal,
		"grades": grades_copy(),
		"clock": clock_text(),
	}


func death_snapshot() -> Dictionary:
	return {
		"day_label": day_label,
		"bank": bank,
		"days_completed": days_completed,
		"retirement_goal": retirement_goal,
		"lost_grades": grades_copy(),
		"lost_bonus": unbanked_bonus(),
	}


func grades_copy() -> Array:
	var out: Array = []
	for g in call_grades:
		out.append((g as Dictionary).duplicate(true))
	return out


const _GradeRules = preload("res://scripts/grade_rules.gd")


func letter_for_percent(pct: float) -> String:
	return _GradeRules.letter_for_percent(pct)


func clock_text() -> String:
	var total := SHIFT_START_MIN + int(real_elapsed * GAME_MIN_PER_SEC)
	var h24 := int(total / 60) % 24
	var minute := total % 60
	var suffix := "AM"
	var h12 := h24
	if h24 >= 12:
		suffix = "PM"
		if h12 > 12:
			h12 -= 12
	if h12 == 0:
		h12 = 12
	return "%d:%02d %s" % [h12, minute, suffix]


func money(amount: int) -> String:
	var sign := ""
	var n := amount
	if n < 0:
		sign = "-"
		n = -n
	var digits := str(n)
	var out := ""
	var count := 0
	var i := digits.length() - 1
	while i >= 0:
		if count > 0 and count % 3 == 0:
			out = "," + out
		out = digits.substr(i, 1) + out
		count += 1
		i -= 1
	return "%s$%s" % [sign, out]


func load_career() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(CAREER_PATH) != OK:
		return
	bank = int(cfg.get_value("career", "bank", 0))
	days_completed = int(cfg.get_value("career", "days_completed", 0))


func save_career() -> void:
	var cfg := ConfigFile.new()
	cfg.load(CAREER_PATH)
	cfg.set_value("career", "bank", bank)
	cfg.set_value("career", "days_completed", days_completed)
	cfg.save(CAREER_PATH)
