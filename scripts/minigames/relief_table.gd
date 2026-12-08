extends RefCounted
## Stress relief and penalties. Every amount lives in data/minigame_balance.json.
## Per-kill and per-slice relief is capped. Wave clears and early calls pay the full chunk.

const _CallData = preload("res://scripts/call_data.gd")

static var _data: Dictionary = {}
static var _credit: float = 0.0
static var _credit_game: String = ""


static func data() -> Dictionary:
	if _data.is_empty():
		_data = _CallData.read_json("res://data/minigame_balance.json")
	return _data


static func f(game: String, key: String) -> float:
	var block: Variant = data().get(game, {})
	if typeof(block) != TYPE_DICTIONARY:
		return 0.0
	return float((block as Dictionary).get(key, 0.0))


static func arr(game: String, key: String) -> Array:
	var block: Variant = data().get(game, {})
	if typeof(block) != TYPE_DICTIONARY:
		return []
	var value: Variant = (block as Dictionary).get(key, [])
	if typeof(value) != TYPE_ARRAY:
		return []
	return value


static func tick(game: String, delta: float) -> void:
	var cap := f(game, "relief_cap_per_sec")
	if cap <= 0.0:
		return
	if _credit_game != game:
		_credit_game = game
		_credit = 0.0
	_credit = minf(_credit + cap * delta, cap * 0.45)


static func relieve(game: String, key: String, extra: float = 0.0) -> float:
	var want := f(game, key) + extra
	if want <= 0.0 or not GameState.shift_active:
		return 0.0
	if _credit_game != game:
		_credit = 0.0
		_credit_game = game
	var used := minf(_credit, want)
	_credit -= used
	if used > 0.0:
		GameState.relieve_stress(used)
	return used


static func burst(game: String, key: String) -> float:
	var amount := f(game, key)
	if amount <= 0.0 or not GameState.shift_active:
		return 0.0
	GameState.relieve_stress(amount)
	return amount


static func hit(game: String, key: String) -> float:
	var amount := f(game, key)
	if amount <= 0.0 or not GameState.shift_active:
		return 0.0
	GameState.add_stress(amount)
	return amount
