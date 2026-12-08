extends Node2D
## Auto Slicer. Fruit arcs, swipe or auto-slice, no penalty. Pools are fixed at boot.

const _Atlas = preload("res://scripts/minigames/atlas_cache.gd")
const _Relief = preload("res://scripts/minigames/relief_table.gd")

const POOL := 16
const FX := 40
const ST_FREE := 0
const ST_FLY := 1
const ST_CUT := 2

const FRUIT := [
	"apple", "orange", "watermelon", "kiwi", "lemon",
	"strawberry", "banana", "pineapple", "golden_apple",
]
const FAMILY := [0, 1, 2, 3, 1, 3, 3, 0, 4]
const JUICE := [
	Color("f3e9b0"), Color("ffa93a"), Color("ff5a62"), Color("8ed44e"), Color("ffee7a"),
	Color("ff5d6c"), Color("fff3c4"), Color("fff0a0"), Color("ffe27a"),
]

signal meta_changed

var points: int = 0
var autoplay: bool = true
var focused: bool = false

var _atlas
var _sfx
var _booted: bool = false
var _time: float = 0.0
var _spawn_cd: float = 0.4
var _auto_cd: float = 0.3
var _combo: int = 0
var _combo_left: float = 0.0
var _shake: float = 0.0
var _blade_x: float = 480.0
var _dragging: bool = false
var _cursor := Vector2(480, 270)

var _state: PackedInt32Array = PackedInt32Array()
var _kind: PackedInt32Array = PackedInt32Array()
var _x: PackedFloat32Array = PackedFloat32Array()
var _y: PackedFloat32Array = PackedFloat32Array()
var _vx: PackedFloat32Array = PackedFloat32Array()
var _vy: PackedFloat32Array = PackedFloat32Array()
var _rot: PackedFloat32Array = PackedFloat32Array()
var _spin: PackedFloat32Array = PackedFloat32Array()
var _life: PackedFloat32Array = PackedFloat32Array()
var _sep: PackedFloat32Array = PackedFloat32Array()
var _free_stack: PackedInt32Array = PackedInt32Array()
var _free_n: int = 0
var _body: Array = []
var _left: Array = []
var _right: Array = []
var _shadow: Array = []

var _fx_life: PackedFloat32Array = PackedFloat32Array()
var _fx_kind: PackedInt32Array = PackedInt32Array()
var _fx_frame: PackedInt32Array = PackedInt32Array()
var _fx_x: PackedFloat32Array = PackedFloat32Array()
var _fx_y: PackedFloat32Array = PackedFloat32Array()
var _fx_vx: PackedFloat32Array = PackedFloat32Array()
var _fx_vy: PackedFloat32Array = PackedFloat32Array()
var _fx_free: PackedInt32Array = PackedInt32Array()
var _fx_free_n: int = 0
var _fx_spr: Array = []

var _blade: Sprite2D
var _word: Sprite2D
var _burst: Sprite2D
var _digits: Array = []
var _pop_life: float = 0.0
var _word_frames: Array = []
var _trail: Line2D
var _trail_pts: PackedVector2Array = PackedVector2Array()
var _trail_n: int = 0


func _ready() -> void:
	set_process(false)


func boot(sfx) -> void:
	if _booted:
		return
	_sfx = sfx
	_atlas = _Atlas.new()
	_atlas.load_atlas(
		"res://assets/minigames/autoslicer/atlas_autoslicer.png",
		"res://assets/minigames/autoslicer/atlas_autoslicer.json"
	)
	var bg := Sprite2D.new()
	bg.centered = false
	bg.z_index = -20
	bg.texture = _load_bg()
	add_child(bg)
	_alloc_fruit()
	_alloc_fx()
	_blade = Sprite2D.new()
	_blade.scale = Vector2(0.55, 0.55)
	_blade.z_index = 8
	add_child(_blade)
	_word = Sprite2D.new()
	_word.visible = false
	_word.z_index = 12
	add_child(_word)
	_burst = Sprite2D.new()
	_burst.visible = false
	_burst.z_index = 11
	add_child(_burst)
	_word_frames = [
		_atlas.tex("combo_word_nice"),
		_atlas.tex("combo_word_great"),
		_atlas.tex("combo_word_juicy"),
		_atlas.tex("combo_word_amazing"),
		_atlas.tex("combo_word_unreal"),
	]
	for i in 4:
		var digit := Sprite2D.new()
		digit.visible = false
		digit.z_index = 13
		add_child(digit)
		_digits.append(digit)
	_trail = Line2D.new()
	_trail.width = 10.0
	_trail.default_color = Color(1, 1, 1, 0.85)
	_trail.z_index = 9
	_trail.texture = _atlas.tex("slash_trail")
	_trail.texture_mode = Line2D.LINE_TEXTURE_STRETCH
	_trail_pts.resize(8)
	add_child(_trail)
	points = GameState.mg_int("slicer_points", 0)
	autoplay = GameState.mg_bool("slicer_autoplay", true)
	_booted = true


func _load_bg() -> Texture2D:
	var path := "res://assets/minigames/autoslicer/bg_autoslicer.png"
	if FileAccess.file_exists(path):
		var res: Resource = load(path)
		if res is Texture2D:
			return res as Texture2D
	return null


func set_focused(on: bool) -> void:
	focused = on


func set_autoplay(on: bool) -> void:
	autoplay = on
	GameState.mg_set("slicer_autoplay", on)


func level(stat: String) -> int:
	return GameState.mg_int("slicer_" + stat, 0)


func cost_of(stat: String) -> int:
	var lvl := level(stat)
	var costs := _Relief.arr("slicer", "cost_" + stat)
	if lvl < 0 or lvl >= costs.size():
		return -1
	return int(costs[lvl])


func buy(stat: String) -> bool:
	var cost := cost_of(stat)
	if cost < 0 or points < cost:
		_play("ui_deny", false)
		return false
	points -= cost
	GameState.mg_set("slicer_points", points)
	GameState.mg_set("slicer_" + stat, level(stat) + 1)
	_play("upgrade_purchase", false, -2.0)
	meta_changed.emit()
	return true


func pointer_down(world: Vector2) -> void:
	_dragging = true
	_cursor = world
	_trail_n = 0
	_push_trail(world)


func pointer_drag(a: Vector2, b: Vector2) -> void:
	if not _dragging:
		return
	_cursor = b
	_push_trail(b)
	_swipe(a, b)


func pointer_up() -> void:
	_dragging = false
	_trail_n = 0
	if _trail != null:
		_trail.clear_points()


func debug_slice_first() -> bool:
	for i in POOL:
		if _state[i] == ST_FLY:
			_cut(i, true)
			return true
	return false


func debug_spawn_still() -> void:
	var i := _take()
	if i < 0:
		return
	_state[i] = ST_FLY
	_kind[i] = 0
	_x[i] = 480.0
	_y[i] = 220.0
	_vx[i] = 0.0
	_vy[i] = 0.0
	_rot[i] = 0.0
	_spin[i] = 0.0
	_apply_fruit_tex(i)


func _process(delta: float) -> void:
	if not _booted:
		return
	_time += delta
	_Relief.tick("slicer", delta)
	if _combo_left > 0.0:
		_combo_left -= delta
		if _combo_left <= 0.0:
			_combo = 0
			_show_digits()
	_spawn_cd -= delta
	if _spawn_cd <= 0.0:
		_spawn_cd = maxf(0.34, 0.8 - 0.09 * float(level("speed")))
		_spawn()
	if autoplay:
		_auto_cd -= delta
		if _auto_cd <= 0.0:
			_auto_cd = maxf(0.16, 0.64 - 0.1 * float(level("auto")))
			_auto_slice()
	_step_fruit(delta)
	_step_fx(delta)
	_step_popup(delta)
	_sync_blade()
	if _shake > 0.0:
		_shake = maxf(_shake - delta, 0.0)
		var mag := _shake * 14.0
		position = Vector2(randf_range(-mag, mag), randf_range(-mag, mag))
	elif position != Vector2.ZERO:
		position = Vector2.ZERO


func _spawn() -> void:
	var i := _take()
	if i < 0:
		return
	_state[i] = ST_FLY
	_kind[i] = randi() % FRUIT.size()
	if randi() % 18 == 0:
		_kind[i] = 8
	_x[i] = randf_range(160.0, 800.0)
	_y[i] = 560.0
	_vx[i] = randf_range(-90.0, 90.0)
	_vy[i] = randf_range(-860.0, -700.0) - float(level("speed")) * 20.0
	_rot[i] = randf_range(-0.4, 0.4)
	_spin[i] = randf_range(-2.2, 2.2)
	_life[i] = 0.0
	_sep[i] = 0.0
	_apply_fruit_tex(i)
	if randi() % 2 == 0:
		_play_indexed("whoosh", 5, -12.0)


func _auto_slice() -> void:
	_blade_x = 480.0 + sin(_time * (1.15 + float(level("auto")) * 0.18)) * 300.0
	var want := 1 + level("multi")
	var guard := 0
	while want > 0 and guard < POOL:
		guard += 1
		var best := -1
		var best_d := 78.0 + float(level("multi")) * 10.0
		for i in POOL:
			if _state[i] != ST_FLY:
				continue
			if _y[i] < 70.0 or _y[i] > 470.0:
				continue
			var d := absf(_x[i] - _blade_x)
			if d < best_d:
				best_d = d
				best = i
		if best < 0:
			return
		_cut(best, false)
		want -= 1


func _swipe(a: Vector2, b: Vector2) -> void:
	var reach := 46.0 + float(level("multi")) * 8.0
	var reach2 := reach * reach
	var extra := 36.0 * float(level("multi"))
	for i in POOL:
		if _state[i] != ST_FLY:
			continue
		if _dist2_seg(_x[i], _y[i], a.x, a.y, b.x, b.y) <= reach2:
			var hx := _x[i]
			var hy := _y[i]
			_cut(i, true)
			if extra > 0.0:
				_chain(hx, hy, extra)


func _chain(hx: float, hy: float, extra: float) -> void:
	var r2 := extra * extra
	for i in POOL:
		if _state[i] != ST_FLY:
			continue
		var dx := _x[i] - hx
		var dy := _y[i] - hy
		if dx * dx + dy * dy <= r2:
			_cut(i, true)


func _cut(i: int, manual: bool) -> void:
	if _state[i] != ST_FLY:
		return
	_state[i] = ST_CUT
	_life[i] = 0.85
	_sep[i] = 0.0
	_vy[i] = -120.0
	_spin[i] = 5.0 if _spin[i] >= 0.0 else -5.0
	if _combo_left > 0.0:
		_combo += 1
	else:
		_combo = 1
	_combo_left = 0.95
	var kind := _kind[i]
	var extra := _Relief.f("slicer", "relief_combo_step") * float(mini(_combo, 10))
	var key := "relief_slice_manual" if manual else "relief_slice_auto"
	_Relief.relieve("slicer", key, extra)
	var gain := int(_Relief.f("slicer", "points_slice"))
	if manual:
		gain += int(_Relief.f("slicer", "points_manual_bonus"))
	if gain < 1:
		gain = 1
	var mul := 1.0 + 0.4 * float(level("juice"))
	if _combo >= 8:
		mul += 0.35
	gain = maxi(int(round(float(gain) * mul)), 1)
	points += gain
	GameState.mg_set("slicer_points", points)
	_play_slice(kind)
	_play_chime()
	_splash(i, kind)
	_popup()
	_shake = maxf(_shake, 0.08 if _combo < 8 else 0.14)
	if manual:
		_shake = maxf(_shake, 0.1)
	meta_changed.emit()


func _play_slice(kind: int) -> void:
	var family: int = int(FAMILY[kind])
	if family == 4:
		_play("slice_golden", true, -2.0)
	elif family == 2:
		_play_indexed("slice_melon", 3, -1.0)
	elif family == 1:
		_play_indexed("slice_juicy", 4, -1.0)
	elif family == 0:
		_play_indexed("slice_crunch", 4, -1.0)
	else:
		_play_indexed("slice_soft", 4, -1.0)
	_play_indexed("splash", 3, -6.0)


func _play_chime() -> void:
	var idx := mini(_combo, 8)
	if idx < 1:
		idx = 1
	_play("combo_%02d" % idx, false, -4.0)
	if _combo == 10 or _combo == 16:
		_play("combo_big", false, -2.0)


func _splash(i: int, kind: int) -> void:
	_emit_fx(0, _x[i], _y[i], 0.0, 0.0, JUICE[kind])
	_emit_fx(2, _x[i], _y[i], 0.0, 0.0, Color.WHITE)
	for n in 5:
		var ang := float(n) * 1.2 + _time
		_emit_fx(1, _x[i], _y[i], cos(ang) * 140.0, sin(ang) * 140.0 - 40.0, JUICE[kind])
	if _combo >= 5:
		_emit_fx(3, _x[i], _y[i] - 20.0, 0.0, -30.0, Color("ffe27a"))


func _popup() -> void:
	var which := -1
	if _combo >= 16:
		which = 4
	elif _combo >= 12:
		which = 3
	elif _combo >= 8:
		which = 2
	elif _combo >= 5:
		which = 1
	elif _combo >= 3:
		which = 0
	if which >= 0 and which < _word_frames.size() and _word_frames[which] != null:
		_word.texture = _word_frames[which]
		_word.visible = true
		_word.position = Vector2(480, 150)
		_burst.texture = _atlas.tex("combo_burst_sheet", 0)
		_burst.visible = true
		_burst.position = _word.position
		_pop_life = 0.72
	_show_digits()


func _show_digits() -> void:
	if _combo < 2:
		for d in _digits:
			(d as Sprite2D).visible = false
		return
	var value := mini(_combo, 99)
	var tens := int(value / 10)
	var ones := value % 10
	var show_tens := value >= 10
	var slots := 2 if show_tens else 1
	var origin_x := 430.0 if show_tens else 446.0
	_place_digit(0, origin_x, 0)
	if show_tens:
		_place_digit(1, origin_x + 36.0, tens + 1)
		_place_digit(2, origin_x + 72.0, ones + 1)
		_place_digit(3, 0.0, -1)
	else:
		_place_digit(1, origin_x + 40.0, ones + 1)
		_place_digit(2, 0.0, -1)
		_place_digit(3, 0.0, -1)
	if slots == 0:
		pass


func _place_digit(slot: int, x: float, frame: int) -> void:
	var spr: Sprite2D = _digits[slot] as Sprite2D
	if frame < 0:
		spr.visible = false
		return
	spr.texture = _atlas.tex("combo_digits_sheet", frame)
	spr.visible = spr.texture != null
	spr.position = Vector2(x, 210)
	spr.scale = Vector2(0.7, 0.7)


func _step_fruit(delta: float) -> void:
	for i in POOL:
		var st := _state[i]
		if st == ST_FREE:
			continue
		_vy[i] += 1500.0 * delta
		_x[i] += _vx[i] * delta
		_y[i] += _vy[i] * delta
		_rot[i] += _spin[i] * delta
		if st == ST_CUT:
			_life[i] -= delta
			_sep[i] += 160.0 * delta
			if _life[i] <= 0.0:
				_release(i)
				continue
		elif _y[i] > 580.0 and _vy[i] > 0.0:
			_combo = 0
			_combo_left = 0.0
			_show_digits()
			_release(i)
			continue
		var body: Sprite2D = _body[i]
		var shadow: Sprite2D = _shadow[i]
		shadow.position = Vector2(_x[i], minf(_y[i] + 36.0, 500.0))
		shadow.visible = true
		shadow.scale = Vector2(0.45, 0.45)
		if st == ST_FLY:
			body.visible = true
			body.position = Vector2(_x[i], _y[i])
			body.rotation = _rot[i]
			(_left[i] as Sprite2D).visible = false
			(_right[i] as Sprite2D).visible = false
		else:
			body.visible = false
			var left: Sprite2D = _left[i]
			var right: Sprite2D = _right[i]
			left.visible = true
			right.visible = true
			left.position = Vector2(_x[i] - _sep[i], _y[i])
			right.position = Vector2(_x[i] + _sep[i], _y[i])
			left.rotation = -_rot[i]
			right.rotation = _rot[i]


func _step_fx(delta: float) -> void:
	for i in FX:
		if _fx_life[i] <= 0.0:
			continue
		_fx_life[i] -= delta
		_fx_x[i] += _fx_vx[i] * delta
		_fx_y[i] += _fx_vy[i] * delta
		if _fx_kind[i] == 1:
			_fx_vy[i] += 700.0 * delta
		var spr: Sprite2D = _fx_spr[i]
		if _fx_life[i] <= 0.0:
			spr.visible = false
			_fx_free[_fx_free_n] = i
			_fx_free_n += 1
			continue
		var frames := 6
		if _fx_kind[i] == 1:
			frames = 3
		elif _fx_kind[i] == 2:
			frames = 5
		elif _fx_kind[i] == 3:
			frames = 4
		var f := int((1.0 - clampf(_fx_life[i] / 0.45, 0.0, 1.0)) * float(frames - 1))
		if f != _fx_frame[i]:
			_fx_frame[i] = f
			spr.texture = _fx_tex(_fx_kind[i], f)
		spr.position = Vector2(_fx_x[i], _fx_y[i])


func _step_popup(delta: float) -> void:
	if _pop_life <= 0.0:
		return
	_pop_life -= delta
	var t := 1.0 - clampf(_pop_life / 0.72, 0.0, 1.0)
	var s := 0.55 + 0.55 * sin(minf(t * 1.3, 1.0) * 1.5708)
	_word.scale = Vector2(s, s)
	_burst.scale = Vector2(s, s)
	if int(_time * 18.0) % 6 != 0:
		pass
	_burst.texture = _atlas.tex("combo_burst_sheet", int(_time * 16.0) % 6)
	if _pop_life <= 0.0:
		_word.visible = false
		_burst.visible = false
		for d in _digits:
			(d as Sprite2D).visible = false


func _sync_blade() -> void:
	if _blade == null:
		return
	if not autoplay:
		_blade.visible = false
		return
	_blade.visible = true
	var tier := mini(3, level("auto") + 1)
	var spin: Texture2D = _atlas.tex("auto_blade_spin_sheet", int(_time * 16.0) % 8)
	if level("auto") > 0 and spin != null:
		_blade.texture = spin
	else:
		_blade.texture = _atlas.tex("blade_tier%d" % tier)
	_blade.position = Vector2(_blade_x, 86.0)
	_blade.rotation = _time * 6.0


func _emit_fx(kind: int, x: float, y: float, vx: float, vy: float, tint: Color) -> void:
	if _fx_free_n <= 0:
		return
	_fx_free_n -= 1
	var i := _fx_free[_fx_free_n]
	_fx_life[i] = 0.42
	_fx_kind[i] = kind
	_fx_frame[i] = -1
	_fx_x[i] = x
	_fx_y[i] = y
	_fx_vx[i] = vx
	_fx_vy[i] = vy
	var spr: Sprite2D = _fx_spr[i]
	spr.visible = true
	spr.modulate = tint
	spr.scale = Vector2(0.7, 0.7) if kind != 1 else Vector2(0.85, 0.85)
	spr.position = Vector2(x, y)


func _fx_tex(kind: int, frame: int) -> Texture2D:
	if kind == 1:
		return _atlas.tex("juice_droplets_sheet", frame % 3)
	if kind == 2:
		return _atlas.tex("slash_flash_sheet", frame % 5)
	if kind == 3:
		return _atlas.tex("sparkle_sheet", frame % 4)
	return _atlas.tex("juice_splash_sheet", frame % 6)


func _alloc_fruit() -> void:
	_state.resize(POOL)
	_kind.resize(POOL)
	_x.resize(POOL)
	_y.resize(POOL)
	_vx.resize(POOL)
	_vy.resize(POOL)
	_rot.resize(POOL)
	_spin.resize(POOL)
	_life.resize(POOL)
	_sep.resize(POOL)
	_free_stack.resize(POOL)
	_body.resize(POOL)
	_left.resize(POOL)
	_right.resize(POOL)
	_shadow.resize(POOL)
	var shadow_tex: Texture2D = _atlas.tex("fruit_shadow")
	for i in POOL:
		var shadow := Sprite2D.new()
		shadow.texture = shadow_tex
		shadow.visible = false
		shadow.z_index = 0
		add_child(shadow)
		_shadow[i] = shadow
		var body := Sprite2D.new()
		body.visible = false
		body.scale = Vector2(0.56, 0.56)
		body.z_index = 2
		add_child(body)
		_body[i] = body
		var left := Sprite2D.new()
		left.visible = false
		left.scale = Vector2(0.56, 0.56)
		left.z_index = 3
		add_child(left)
		_left[i] = left
		var right := Sprite2D.new()
		right.visible = false
		right.scale = Vector2(0.56, 0.56)
		right.z_index = 3
		add_child(right)
		_right[i] = right
		_free_stack[i] = POOL - 1 - i
	_free_n = POOL


func _alloc_fx() -> void:
	_fx_life.resize(FX)
	_fx_kind.resize(FX)
	_fx_frame.resize(FX)
	_fx_x.resize(FX)
	_fx_y.resize(FX)
	_fx_vx.resize(FX)
	_fx_vy.resize(FX)
	_fx_free.resize(FX)
	_fx_spr.resize(FX)
	for i in FX:
		var spr := Sprite2D.new()
		spr.visible = false
		spr.z_index = 6
		add_child(spr)
		_fx_spr[i] = spr
		_fx_free[i] = FX - 1 - i
		_fx_life[i] = 0.0
	_fx_free_n = FX


func _apply_fruit_tex(i: int) -> void:
	var name: String = FRUIT[_kind[i]]
	var body: Sprite2D = _body[i]
	body.texture = _atlas.tex("fruit_" + name)
	body.visible = true
	body.position = Vector2(_x[i], _y[i])
	var left: Sprite2D = _left[i]
	var right: Sprite2D = _right[i]
	left.texture = _atlas.tex("fruit_%s_half_l" % name)
	right.texture = _atlas.tex("fruit_%s_half_r" % name)
	left.visible = false
	right.visible = false


func _take() -> int:
	if _free_n <= 0:
		return -1
	_free_n -= 1
	return _free_stack[_free_n]


func _release(i: int) -> void:
	_state[i] = ST_FREE
	(_body[i] as Sprite2D).visible = false
	(_left[i] as Sprite2D).visible = false
	(_right[i] as Sprite2D).visible = false
	(_shadow[i] as Sprite2D).visible = false
	_free_stack[_free_n] = i
	_free_n += 1


func _push_trail(p: Vector2) -> void:
	if _trail_n < _trail_pts.size():
		_trail_pts[_trail_n] = p
		_trail_n += 1
	else:
		for i in _trail_pts.size() - 1:
			_trail_pts[i] = _trail_pts[i + 1]
		_trail_pts[_trail_pts.size() - 1] = p
	if _trail == null:
		return
	_trail.clear_points()
	for i in _trail_n:
		_trail.add_point(_trail_pts[i])


func _dist2_seg(px: float, py: float, ax: float, ay: float, bx: float, by: float) -> float:
	var abx := bx - ax
	var aby := by - ay
	var ab2 := abx * abx + aby * aby
	var t := 0.0
	if ab2 > 0.001:
		t = clampf(((px - ax) * abx + (py - ay) * aby) / ab2, 0.0, 1.0)
	var dx := px - (ax + abx * t)
	var dy := py - (ay + aby * t)
	return dx * dx + dy * dy


func _play(stream_name: String, jitter: bool = true, volume_db: float = 0.0) -> void:
	if _sfx != null and _sfx.has_method("play"):
		_sfx.play(stream_name, jitter, volume_db)


func _play_indexed(prefix: String, count: int, volume_db: float = 0.0) -> void:
	if _sfx != null and _sfx.has_method("play_indexed"):
		_sfx.play_indexed(prefix, count, volume_db)
