extends Node2D
## Tower Defense IT. No autopilot. Waves keep coming, and a breach costs stress.

const _Atlas = preload("res://scripts/minigames/atlas_cache.gd")
const _Relief = preload("res://scripts/minigames/relief_table.gd")

const EN := 28
const PROJ := 36
const FXN := 16
const TOWERS := 16
const CELL := 64

signal meta_changed

var lives: int = 18
var wave_number: int = 1
var bytes: int = 0
var build_left: float = 14.0
var in_build: bool = true
var selected_tower: int = 0
var fast: bool = false
var focused: bool = false

var _sfx
var _atlas
var _booted: bool = false
var _time: float = 0.0
var _shake: float = 0.0
var _warned: bool = false
var _spawn_cd: float = 0.0
var _q: PackedInt32Array = PackedInt32Array()
var _q_n: int = 0
var _q_i: int = 0
var _alive: int = 0
var _cycle: int = 0
var _hover_c: int = -1
var _hover_r: int = -1
var _path_x: PackedFloat32Array = PackedFloat32Array()
var _path_y: PackedFloat32Array = PackedFloat32Array()
var _path_n: int = 0
var _banner_t: float = 0.0

var _en_on: PackedInt32Array = PackedInt32Array()
var _en_kind: PackedInt32Array = PackedInt32Array()
var _en_hp: PackedFloat32Array = PackedFloat32Array()
var _en_max: PackedFloat32Array = PackedFloat32Array()
var _en_dist: PackedFloat32Array = PackedFloat32Array()
var _en_slow: PackedFloat32Array = PackedFloat32Array()
var _en_frame: PackedInt32Array = PackedInt32Array()
var _en_anim: PackedFloat32Array = PackedFloat32Array()
var _en_free: PackedInt32Array = PackedInt32Array()
var _en_free_n: int = 0
var _en_spr: Array = []

var _pr_on: PackedInt32Array = PackedInt32Array()
var _pr_kind: PackedInt32Array = PackedInt32Array()
var _pr_x: PackedFloat32Array = PackedFloat32Array()
var _pr_y: PackedFloat32Array = PackedFloat32Array()
var _pr_vx: PackedFloat32Array = PackedFloat32Array()
var _pr_vy: PackedFloat32Array = PackedFloat32Array()
var _pr_life: PackedFloat32Array = PackedFloat32Array()
var _pr_dmg: PackedFloat32Array = PackedFloat32Array()
var _pr_target: PackedInt32Array = PackedInt32Array()
var _pr_free: PackedInt32Array = PackedInt32Array()
var _pr_free_n: int = 0
var _pr_spr: Array = []

var _tw_on: PackedInt32Array = PackedInt32Array()
var _tw_type: PackedInt32Array = PackedInt32Array()
var _tw_lvl: PackedInt32Array = PackedInt32Array()
var _tw_cd: PackedFloat32Array = PackedFloat32Array()
var _tw_x: PackedFloat32Array = PackedFloat32Array()
var _tw_y: PackedFloat32Array = PackedFloat32Array()
var _tw_cell: PackedInt32Array = PackedInt32Array()
var _tw_frame: PackedInt32Array = PackedInt32Array()
var _tw_anim: PackedFloat32Array = PackedFloat32Array()
var _tw_spr: Array = []
var _tw_barrel: Array = []

var _fx_life: PackedFloat32Array = PackedFloat32Array()
var _fx_x: PackedFloat32Array = PackedFloat32Array()
var _fx_y: PackedFloat32Array = PackedFloat32Array()
var _fx_frame: PackedInt32Array = PackedInt32Array()
var _fx_free: PackedInt32Array = PackedInt32Array()
var _fx_free_n: int = 0
var _fx_spr: Array = []

var _bg: Sprite2D
var _ring: Sprite2D
var _banner: Sprite2D
var _highlight: Sprite2D
var _enemy_frames: Array = []
const TOWER_SHEET := [
	"tower_firewall_sheet",
	"tower_antivirus_sheet",
	"tower_sysadmin_sheet",
	"tower_patchcannon_sheet",
]
const TOWER_KEY := ["firewall", "antivirus", "sysadmin", "patch"]


func _ready() -> void:
	set_process(false)


func boot(sfx) -> void:
	if _booted:
		return
	_sfx = sfx
	_atlas = _Atlas.new()
	_atlas.load_atlas(
		"res://assets/minigames/towerdef/atlas_towerdef.png",
		"res://assets/minigames/towerdef/atlas_towerdef.json"
	)
	_build_path()
	_bg = Sprite2D.new()
	_bg.centered = false
	_bg.z_index = -20
	_bg.texture = _tex_file("bg_serverroom.png")
	add_child(_bg)
	_enemy_frames = [
		_atlas.frames_of("enemy_virus_sheet"),
		_atlas.frames_of("enemy_worm_sheet"),
		_atlas.frames_of("enemy_trojan_sheet"),
		_atlas.frames_of("enemy_ransomware_boss_sheet"),
	]
	_alloc()
	_ring = Sprite2D.new()
	_ring.texture = _atlas.tex("range_ring")
	_ring.z_index = 1
	_ring.visible = false
	_ring.modulate = Color(0.4, 0.9, 0.7, 0.35)
	add_child(_ring)
	_highlight = Sprite2D.new()
	_highlight.z_index = 1
	_highlight.visible = false
	add_child(_highlight)
	_banner = Sprite2D.new()
	_banner.z_index = 12
	_banner.visible = false
	_banner.position = Vector2(480, 70)
	add_child(_banner)
	if not GameState.mg_has("td_bytes"):
		bytes = int(_Relief.f("tower", "start_bytes"))
		GameState.mg_set("td_bytes", bytes)
	else:
		bytes = GameState.mg_int("td_bytes", 0)
	fast = GameState.mg_bool("td_fast", false)
	lives = 18
	_start_build(true)
	_booted = true


func set_focused(_on: bool) -> void:
	focused = _on


func on_selected() -> void:
	if _warned:
		return
	_warned = true
	if SecondDisplay != null and SecondDisplay.has_method("toast"):
		SecondDisplay.toast("Tower Defense keeps running on a call. A breach raises stress.")


func set_fast(on: bool) -> void:
	fast = on
	GameState.mg_set("td_fast", on)


func select_type(index: int) -> void:
	selected_tower = clampi(index, 0, 3)


func hover(world: Vector2) -> void:
	_hover_c = int(world.x / float(CELL))
	_hover_r = int(world.y / float(CELL))
	_sync_ring()


func click(world: Vector2) -> void:
	var c := int(world.x / float(CELL))
	var r := int(world.y / float(CELL))
	if c < 0 or r < 0 or c > 14 or r > 7:
		return
	var existing := _tower_at(c, r)
	if existing >= 0:
		_upgrade_tower(existing)
		return
	_place(c, r)


func call_wave_early() -> bool:
	if not in_build:
		return false
	_Relief.burst("tower", "relief_early_call")
	_play("wave_clear", false, -6.0)
	_begin_wave()
	return true


func tower_cost(index: int) -> int:
	return int(_Relief.f("tower", "cost_" + TOWER_KEY[index]))


func meta_rank(index: int) -> int:
	return GameState.mg_int("td_meta_%d" % index, 0)


func meta_cost(index: int) -> int:
	var costs := _Relief.arr("tower", "cost_meta")
	var rank := meta_rank(index)
	if rank < 0 or rank >= costs.size():
		return -1
	return int(costs[rank])


func buy_meta(index: int) -> bool:
	var cost := meta_cost(index)
	if cost < 0 or bytes < cost:
		_play("ui_deny", false, 0.0)
		return false
	bytes -= cost
	GameState.mg_set("td_bytes", bytes)
	GameState.mg_set("td_meta_%d" % index, meta_rank(index) + 1)
	_play("upgrade", false, -2.0)
	meta_changed.emit()
	return true


func debug_breach() -> void:
	var i := _spawn_enemy(0, 0.0)
	if i < 0:
		return
	_en_dist[i] = _path_length() + 8.0
	_advance_enemy(i, 0.0)


func debug_clear_wave() -> void:
	_on_wave_cleared()


func _process(delta: float) -> void:
	if not _booted:
		return
	var step := delta * (2.0 if fast else 1.0)
	_time += step
	_Relief.tick("tower", step)
	if _banner_t > 0.0:
		_banner_t -= step
		_banner.visible = _banner_t > 0.0
		if _banner.visible:
			_banner.texture = _atlas.tex("breach_banner_sheet", int(_time * 10.0) % 4)
	if in_build:
		build_left -= step
		if build_left <= 0.0:
			_begin_wave()
	else:
		_spawn_cd -= step
		if _spawn_cd <= 0.0 and _q_i < _q_n:
			_spawn_cd = 0.72
			if _spawn_enemy(_q[_q_i], 0.0) >= 0:
				_q_i += 1
		_step_enemies(step)
		_step_towers(step)
		_step_projectiles(step)
		if _q_i >= _q_n and _alive == 0 and _q_n > 0:
			_on_wave_cleared()
	_step_fx(step)
	_sync_ring()
	if _shake > 0.0:
		_shake = maxf(_shake - step, 0.0)
		var mag := _shake * 12.0
		position = Vector2(randf_range(-mag, mag), randf_range(-mag, mag))
	elif position != Vector2.ZERO:
		position = Vector2.ZERO


func _start_build(first: bool) -> void:
	in_build = true
	build_left = 16.0 if first else 9.0
	_q_n = 0
	_q_i = 0


func _begin_wave() -> void:
	in_build = false
	build_left = 0.0
	_q_i = 0
	_spawn_cd = 0.3
	_fill_wave((wave_number - 1) % 8)
	_play_indexed("laser", 3, -10.0)


func _fill_wave(pattern: int) -> void:
	_q.resize(32)
	_q_n = 0
	if pattern == 0 or pattern == 1:
		_pushq(0, 6 + pattern * 2)
	elif pattern == 2 or pattern == 3:
		_pushq(0, 4)
		_pushq(1, 4)
	elif pattern == 4 or pattern == 5:
		_pushq(1, 4)
		_pushq(2, 3)
	elif pattern == 6:
		_pushq(2, 5)
		_pushq(1, 3)
	else:
		_pushq(0, 3)
		_pushq(3, 1)


func _pushq(kind: int, count: int) -> void:
	for _i in count:
		if _q_n >= _q.size():
			return
		_q[_q_n] = kind
		_q_n += 1


func _on_wave_cleared() -> void:
	_Relief.burst("tower", "relief_wave")
	_play("wave_clear", false, -4.0)
	bytes += 12 + meta_rank(2) * 4
	GameState.mg_set("td_bytes", bytes)
	wave_number += 1
	if wave_number % 8 == 1:
		_cycle += 1
	_start_build(false)
	meta_changed.emit()


func _place(c: int, r: int) -> void:
	if _blocked(c, r) or _tower_at(c, r) >= 0:
		_play("ui_deny", false, 0.0)
		return
	var cost := tower_cost(selected_tower)
	if bytes < cost:
		_play("ui_deny", false, 0.0)
		return
	var slot := -1
	for i in TOWERS:
		if _tw_on[i] == 0:
			slot = i
			break
	if slot < 0:
		return
	bytes -= cost
	GameState.mg_set("td_bytes", bytes)
	_tw_on[slot] = 1
	_tw_type[slot] = selected_tower
	_tw_lvl[slot] = 1
	_tw_cd[slot] = 0.2
	_tw_x[slot] = float(c * CELL + 32)
	_tw_y[slot] = float(r * CELL + 32)
	_tw_cell[slot] = c + r * 16
	_tw_frame[slot] = 0
	_tw_anim[slot] = 0.0
	var spr: Sprite2D = _tw_spr[slot]
	spr.visible = true
	spr.position = Vector2(_tw_x[slot], _tw_y[slot])
	spr.texture = _atlas.tex(TOWER_SHEET[selected_tower], 0)
	var barrel: Sprite2D = _tw_barrel[slot]
	barrel.visible = selected_tower == 1
	barrel.position = spr.position
	barrel.texture = _atlas.tex("tower_antivirus_barrel")
	_play("upgrade", false, -8.0)
	meta_changed.emit()


func _upgrade_tower(i: int) -> void:
	if _tw_lvl[i] >= 3:
		_sell(i)
		return
	var cost := int(float(tower_cost(_tw_type[i])) * float(_tw_lvl[i]) * 0.8)
	if bytes < cost:
		_play("ui_deny", false, 0.0)
		return
	bytes -= cost
	_tw_lvl[i] += 1
	GameState.mg_set("td_bytes", bytes)
	_play("upgrade", false, -4.0)
	meta_changed.emit()


func _sell(i: int) -> void:
	var refund := int(float(tower_cost(_tw_type[i])) * float(_tw_lvl[i]) * 0.45)
	bytes += refund
	GameState.mg_set("td_bytes", bytes)
	_tw_on[i] = 0
	(_tw_spr[i] as Sprite2D).visible = false
	(_tw_barrel[i] as Sprite2D).visible = false
	meta_changed.emit()


func _step_enemies(delta: float) -> void:
	for i in EN:
		if _en_on[i] == 0:
			continue
		var sp := _enemy_speed(_en_kind[i])
		if _en_slow[i] > 0.0:
			_en_slow[i] -= delta
			sp *= 0.55
		_advance_enemy(i, sp * delta)
		if _en_on[i] == 0:
			continue
		_en_anim[i] += delta
		if _en_anim[i] >= 0.14:
			_en_anim[i] = 0.0
			var frames: Array = _enemy_frames[_en_kind[i]]
			if not frames.is_empty():
				_en_frame[i] = (_en_frame[i] + 1) % frames.size()
				(_en_spr[i] as Sprite2D).texture = frames[_en_frame[i]]
		(_en_spr[i] as Sprite2D).position = Vector2(_sample_x(_en_dist[i]), _sample_y(_en_dist[i]))


func _advance_enemy(i: int, amount: float) -> void:
	_en_dist[i] += amount
	if _en_dist[i] < _path_length():
		return
	_release_enemy(i)
	_breach()


func _breach() -> void:
	_Relief.hit("tower", "stress_breach")
	lives -= 1
	_banner_t = 1.1
	_shake = maxf(_shake, 0.16)
	_play("saucer_hit", true, -4.0)
	if lives <= 0:
		_Relief.hit("tower", "stress_wipe")
		lives = 12
		_clear_enemies()
		_cycle = maxi(_cycle, 0)
		_start_build(false)
		if SecondDisplay != null and SecondDisplay.has_method("toast"):
			SecondDisplay.toast("The racks were breached. Stress jumped.")
	meta_changed.emit()


func _step_towers(delta: float) -> void:
	var bonus := 1.0 + float(meta_rank(0)) * 0.12
	var range_bonus := 1.0 + float(meta_rank(1)) * 0.08
	for i in TOWERS:
		if _tw_on[i] == 0:
			continue
		_tw_cd[i] -= delta
		var target := _target_for(i, range_bonus)
		var barrel: Sprite2D = _tw_barrel[i]
		if _tw_type[i] == 1 and target >= 0:
			var ang := atan2(_sample_y(_en_dist[target]) - _tw_y[i], _sample_x(_en_dist[target]) - _tw_x[i])
			barrel.rotation = ang
			barrel.visible = true
		if target < 0 or _tw_cd[i] > 0.0:
			continue
		_tw_cd[i] = _cooldown(_tw_type[i], _tw_lvl[i])
		_shoot(i, target, bonus)
		_tw_anim[i] = 0.18


func _step_projectiles(delta: float) -> void:
	for i in PROJ:
		if _pr_on[i] == 0:
			continue
		var target := _pr_target[i]
		if target >= 0 and target < EN and _en_on[target] != 0:
			var tx := _sample_x(_en_dist[target])
			var ty := _sample_y(_en_dist[target])
			var dx := tx - _pr_x[i]
			var dy := ty - _pr_y[i]
			var dist := sqrt(dx * dx + dy * dy)
			if dist < 14.0:
				_hit_enemy(target, _pr_dmg[i], _pr_kind[i] == 2)
				_release_proj(i)
				continue
			if dist > 0.001:
				var sp := 280.0
				_pr_vx[i] = dx / dist * sp
				_pr_vy[i] = dy / dist * sp
		_pr_life[i] -= delta
		_pr_x[i] += _pr_vx[i] * delta
		_pr_y[i] += _pr_vy[i] * delta
		if _pr_life[i] <= 0.0:
			_release_proj(i)
			continue
		var spr: Sprite2D = _pr_spr[i]
		spr.position = Vector2(_pr_x[i], _pr_y[i])
		spr.rotation = atan2(_pr_vy[i], _pr_vx[i])


func _step_fx(delta: float) -> void:
	for t in TOWERS:
		if _tw_on[t] == 0 or _tw_anim[t] <= 0.0:
			continue
		_tw_anim[t] -= delta
		var f := 1 + int((0.18 - maxf(_tw_anim[t], 0.0)) / 0.18 * 2.0)
		(_tw_spr[t] as Sprite2D).texture = _atlas.tex(TOWER_SHEET[_tw_type[t]], clampi(f, 0, 3))
		if _tw_anim[t] <= 0.0:
			(_tw_spr[t] as Sprite2D).texture = _atlas.tex(TOWER_SHEET[_tw_type[t]], 0)
	for i in FXN:
		if _fx_life[i] <= 0.0:
			continue
		_fx_life[i] -= delta
		var spr: Sprite2D = _fx_spr[i]
		if _fx_life[i] <= 0.0:
			spr.visible = false
			_fx_free[_fx_free_n] = i
			_fx_free_n += 1
			continue
		var frame := int((1.0 - clampf(_fx_life[i] / 0.36, 0.0, 1.0)) * 5.0)
		if frame != _fx_frame[i]:
			_fx_frame[i] = frame
			spr.texture = _atlas.tex("enemy_death_sheet", frame % 6)
		spr.position = Vector2(_fx_x[i], _fx_y[i])


func _shoot(tower: int, enemy: int, bonus: float) -> void:
	if _pr_free_n <= 0:
		return
	_pr_free_n -= 1
	var i: int = _pr_free[_pr_free_n]
	_pr_on[i] = 1
	_pr_kind[i] = _tw_type[tower]
	_pr_x[i] = _tw_x[tower]
	_pr_y[i] = _tw_y[tower]
	_pr_target[i] = enemy
	_pr_life[i] = 1.4
	_pr_dmg[i] = _shot_damage(_tw_type[tower], _tw_lvl[tower]) * bonus
	var dx := _sample_x(_en_dist[enemy]) - _pr_x[i]
	var dy := _sample_y(_en_dist[enemy]) - _pr_y[i]
	var dist := sqrt(dx * dx + dy * dy)
	if dist < 0.001:
		dist = 1.0
	_pr_vx[i] = dx / dist * 280.0
	_pr_vy[i] = dy / dist * 280.0
	var spr: Sprite2D = _pr_spr[i]
	spr.visible = true
	spr.texture = _atlas.tex("projectiles_sheet", _tw_type[tower] % 4)
	spr.position = Vector2(_pr_x[i], _pr_y[i])
	_play_indexed("laser", 3, -12.0)


func _hit_enemy(i: int, amount: float, slow: bool) -> void:
	if _en_on[i] == 0:
		return
	_en_hp[i] -= amount
	if slow:
		_en_slow[i] = 0.8
	if _en_hp[i] > 0.0:
		return
	var x := _sample_x(_en_dist[i])
	var y := _sample_y(_en_dist[i])
	var kind := _en_kind[i]
	_release_enemy(i)
	var gain := int(_Relief.f("tower", "bytes_kill"))
	if kind == 3:
		gain *= 4
	bytes += gain
	GameState.mg_set("td_bytes", bytes)
	_emit_fx(x, y)
	_play("explosion_s", true, -10.0)
	meta_changed.emit()


func _spawn_enemy(kind: int, dist: float) -> int:
	if _en_free_n <= 0:
		return -1
	_en_free_n -= 1
	var i: int = _en_free[_en_free_n]
	_en_on[i] = 1
	_en_kind[i] = kind
	var hp := _enemy_hp(kind) * (1.0 + float(_cycle) * 0.25)
	_en_max[i] = hp
	_en_hp[i] = hp
	_en_dist[i] = dist
	_en_slow[i] = 0.0
	_en_frame[i] = 0
	_en_anim[i] = 0.0
	_alive += 1
	var spr: Sprite2D = _en_spr[i]
	var frames: Array = _enemy_frames[kind]
	spr.texture = frames[0] if not frames.is_empty() else null
	spr.visible = true
	spr.scale = Vector2(1.15, 1.15) if kind == 3 else Vector2(1.0, 1.0)
	spr.position = Vector2(_sample_x(dist), _sample_y(dist))
	return i


func _release_enemy(i: int) -> void:
	if _en_on[i] == 0:
		return
	_en_on[i] = 0
	_alive = maxi(_alive - 1, 0)
	(_en_spr[i] as Sprite2D).visible = false
	_en_free[_en_free_n] = i
	_en_free_n += 1


func _release_proj(i: int) -> void:
	if _pr_on[i] == 0:
		return
	_pr_on[i] = 0
	(_pr_spr[i] as Sprite2D).visible = false
	_pr_free[_pr_free_n] = i
	_pr_free_n += 1


func _clear_enemies() -> void:
	for i in EN:
		if _en_on[i] != 0:
			_release_enemy(i)
	for i in PROJ:
		if _pr_on[i] != 0:
			_release_proj(i)
	_q_i = _q_n


func _emit_fx(x: float, y: float) -> void:
	if _fx_free_n <= 0:
		return
	_fx_free_n -= 1
	var i: int = _fx_free[_fx_free_n]
	_fx_life[i] = 0.36
	_fx_x[i] = x
	_fx_y[i] = y
	_fx_frame[i] = -1
	var spr: Sprite2D = _fx_spr[i]
	spr.visible = true
	spr.position = Vector2(x, y)


func _target_for(tower: int, range_bonus: float) -> int:
	var reach := _tower_range(_tw_type[tower]) * range_bonus
	var best := -1
	var best_d := reach * reach
	for i in EN:
		if _en_on[i] == 0:
			continue
		var dx := _sample_x(_en_dist[i]) - _tw_x[tower]
		var dy := _sample_y(_en_dist[i]) - _tw_y[tower]
		var d2 := dx * dx + dy * dy
		if d2 < best_d:
			best_d = d2
			best = i
	return best


func _tower_at(c: int, r: int) -> int:
	var key := c + r * 16
	for i in TOWERS:
		if _tw_on[i] != 0 and _tw_cell[i] == key:
			return i
	return -1


func _blocked(c: int, r: int) -> bool:
	var x := float(c * CELL + 32)
	var y := float(r * CELL + 32)
	var limit := 36.0 * 36.0
	for i in _path_n:
		var dx := _path_x[i] - x
		var dy := _path_y[i] - y
		if dx * dx + dy * dy < limit:
			return true
	return false


func _sync_ring() -> void:
	if _ring == null:
		return
	if _hover_c < 0 or _hover_r < 0:
		_ring.visible = false
		_highlight.visible = false
		return
	var x := float(_hover_c * CELL + 32)
	var y := float(_hover_r * CELL + 32)
	var bad := _blocked(_hover_c, _hover_r) or _tower_at(_hover_c, _hover_r) >= 0
	_highlight.visible = true
	_highlight.texture = _atlas.tex("tile_highlight_sheet", 1 if bad else 0)
	_highlight.position = Vector2(x, y)
	var reach := _tower_range(selected_tower) * (1.0 + float(meta_rank(1)) * 0.08)
	_ring.visible = true
	_ring.position = Vector2(x, y)
	var s := reach / 128.0
	_ring.scale = Vector2(s, s)


func _sample_x(dist: float) -> float:
	if _path_n < 2:
		return 0.0
	var t := clampf(dist / _path_length(), 0.0, 1.0)
	var f := t * float(_path_n - 1)
	var i := int(f)
	if i >= _path_n - 1:
		return _path_x[_path_n - 1]
	var frac := f - float(i)
	return _path_x[i] + (_path_x[i + 1] - _path_x[i]) * frac


func _sample_y(dist: float) -> float:
	if _path_n < 2:
		return 0.0
	var t := clampf(dist / _path_length(), 0.0, 1.0)
	var f := t * float(_path_n - 1)
	var i := int(f)
	if i >= _path_n - 1:
		return _path_y[_path_n - 1]
	var frac := f - float(i)
	return _path_y[i] + (_path_y[i + 1] - _path_y[i]) * frac


func _path_length() -> float:
	return float(_path_n - 1) * 6.0


func _build_path() -> void:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://assets/minigames/towerdef/path_waypoints.json"))
	if typeof(parsed) != TYPE_DICTIONARY:
		_path_n = 2
		_path_x.resize(2)
		_path_y.resize(2)
		_path_x[0] = 0.0
		_path_y[0] = 316.0
		_path_x[1] = 768.0
		_path_y[1] = 374.0
		return
	var pts: Array = (parsed as Dictionary).get("waypoints", [])
	if pts.size() < 2:
		return
	var raw_x := PackedFloat32Array()
	var raw_y := PackedFloat32Array()
	raw_x.resize(pts.size())
	raw_y.resize(pts.size())
	for i in pts.size():
		var pair: Array = pts[i]
		raw_x[i] = float(pair[0])
		raw_y[i] = float(pair[1])
	var total := 0.0
	var seg := PackedFloat32Array()
	seg.resize(pts.size())
	seg[0] = 0.0
	for i in range(1, pts.size()):
		var dx := raw_x[i] - raw_x[i - 1]
		var dy := raw_y[i] - raw_y[i - 1]
		total += sqrt(dx * dx + dy * dy)
		seg[i] = total
	var steps := maxi(int(total / 6.0), 2)
	_path_x.resize(steps)
	_path_y.resize(steps)
	var si := 1
	for s in steps:
		var dist := total * float(s) / float(steps - 1)
		while si < seg.size() - 1 and seg[si] < dist:
			si += 1
		var prev := seg[si - 1]
		var span := maxf(seg[si] - prev, 0.001)
		var t := clampf((dist - prev) / span, 0.0, 1.0)
		_path_x[s] = raw_x[si - 1] + (raw_x[si] - raw_x[si - 1]) * t
		_path_y[s] = raw_y[si - 1] + (raw_y[si] - raw_y[si - 1]) * t
	_path_n = steps


func _tower_range(kind: int) -> float:
	if kind == 0:
		return 150.0
	if kind == 1:
		return 200.0
	if kind == 2:
		return 170.0
	return 280.0


func _cooldown(kind: int, lvl: int) -> float:
	var base := 0.55
	if kind == 0:
		base = 0.38
	elif kind == 1:
		base = 0.48
	elif kind == 3:
		base = 0.9
	return base / (1.0 + float(lvl - 1) * 0.18)


func _shot_damage(kind: int, lvl: int) -> float:
	var base := 4.0
	if kind == 0:
		base = 3.2
	elif kind == 1:
		base = 5.0
	elif kind == 3:
		base = 11.0
	return base * (1.0 + float(lvl - 1) * 0.45)


func _enemy_hp(kind: int) -> float:
	if kind == 3:
		return 90.0
	if kind == 2:
		return 16.0
	if kind == 1:
		return 9.0
	return 6.0


func _enemy_speed(kind: int) -> float:
	if kind == 3:
		return 28.0
	if kind == 1:
		return 52.0
	if kind == 2:
		return 40.0
	return 46.0


func _alloc() -> void:
	_en_on.resize(EN)
	_en_kind.resize(EN)
	_en_hp.resize(EN)
	_en_max.resize(EN)
	_en_dist.resize(EN)
	_en_slow.resize(EN)
	_en_frame.resize(EN)
	_en_anim.resize(EN)
	_en_free.resize(EN)
	_en_spr.resize(EN)
	_en_free_n = EN
	for i in EN:
		var spr := Sprite2D.new()
		spr.visible = false
		spr.z_index = 4
		add_child(spr)
		_en_spr[i] = spr
		_en_free[i] = EN - 1 - i
	_pr_on.resize(PROJ)
	_pr_kind.resize(PROJ)
	_pr_x.resize(PROJ)
	_pr_y.resize(PROJ)
	_pr_vx.resize(PROJ)
	_pr_vy.resize(PROJ)
	_pr_life.resize(PROJ)
	_pr_dmg.resize(PROJ)
	_pr_target.resize(PROJ)
	_pr_free.resize(PROJ)
	_pr_spr.resize(PROJ)
	_pr_free_n = PROJ
	for i in PROJ:
		var spr := Sprite2D.new()
		spr.visible = false
		spr.z_index = 6
		add_child(spr)
		_pr_spr[i] = spr
		_pr_free[i] = PROJ - 1 - i
	_tw_on.resize(TOWERS)
	_tw_type.resize(TOWERS)
	_tw_lvl.resize(TOWERS)
	_tw_cd.resize(TOWERS)
	_tw_x.resize(TOWERS)
	_tw_y.resize(TOWERS)
	_tw_cell.resize(TOWERS)
	_tw_frame.resize(TOWERS)
	_tw_anim.resize(TOWERS)
	_tw_spr.resize(TOWERS)
	_tw_barrel.resize(TOWERS)
	for i in TOWERS:
		var spr := Sprite2D.new()
		spr.visible = false
		spr.z_index = 3
		add_child(spr)
		_tw_spr[i] = spr
		var barrel := Sprite2D.new()
		barrel.visible = false
		barrel.z_index = 3
		add_child(barrel)
		_tw_barrel[i] = barrel
	_fx_life.resize(FXN)
	_fx_x.resize(FXN)
	_fx_y.resize(FXN)
	_fx_frame.resize(FXN)
	_fx_free.resize(FXN)
	_fx_spr.resize(FXN)
	_fx_free_n = FXN
	for i in FXN:
		var spr := Sprite2D.new()
		spr.visible = false
		spr.z_index = 7
		add_child(spr)
		_fx_spr[i] = spr
		_fx_free[i] = FXN - 1 - i


func _tex_file(file_name: String) -> Texture2D:
	var path := "res://assets/minigames/towerdef/" + file_name
	if not FileAccess.file_exists(path):
		return null
	var res: Resource = load(path)
	if res is Texture2D:
		return res as Texture2D
	return null


func _play(stream_name: String, jitter: bool, volume_db: float) -> void:
	if _sfx != null and _sfx.has_method("play"):
		_sfx.play(stream_name, jitter, volume_db)


func _play_indexed(prefix: String, count: int, volume_db: float) -> void:
	if _sfx != null and _sfx.has_method("play_indexed"):
		_sfx.play_indexed(prefix, count, volume_db)
