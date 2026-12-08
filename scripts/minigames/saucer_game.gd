extends Node2D
## Top-down arena. Run, shoot, collect XP, pick a temporary upgrade, bank meta XP when the run ends.
## Art falls back to the saucer atlas until drop-in PNGs arrive. See assets/minigames/README.md.

const _Atlas = preload("res://scripts/minigames/atlas_cache.gd")
const _Drop = preload("res://scripts/minigames/dropin_art.gd")
const _Relief = preload("res://scripts/minigames/relief_table.gd")

const MODE_READY := 0
const MODE_RUN := 1
const MODE_CARDS := 2
const MODE_BREAK := 3
const MODE_DEAD := 4
const MODE_WIN := 5

const EN := 36
const PROJ := 64
const ORB := 40
const PICK := 4
const FXN := 18

const CARD_TITLE := [
	"Hot Barrel", "Hair Trigger", "Long Legs", "Thick Hide", "Big Magnet",
	"Fan Fire", "Scholar", "Leech Rounds", "Plating", "Slow Rounds",
]
const CARD_BLURB := [
	"Shots hit harder this run.",
	"The gun cycles faster.",
	"You cover more ground.",
	"More health, and a heal.",
	"XP orbs start toward you sooner.",
	"Extra projectiles this run.",
	"Orbs are worth more XP.",
	"Kills put a little health back.",
	"Hits hurt less.",
	"Shots slow whatever they touch.",
]
const GUN_NAME := ["Ray Blaster", "Plasma Shotgun", "Disintegrator Beam"]
const NODE_NAME := [
	["Caliber", "Capacitor", "Velocity", "Twin Link"],
	["Pellets", "Powder", "Barrel", "Choke"],
	["Focus", "Reach", "Aperture", "Prism"],
]
const SHARED_NAME := ["XP Boost", "Pickup Radius", "Boots", "Vitals"]
const HAND_X := [57.0, 62.3, 64.5, 62.3, 57.0, 51.7, 49.5, 51.7]
const HAND_Y := [81.5, 79.3, 74.0, 68.7, 66.5, 68.7, 74.0, 79.3]
const GUN_PIVOT := [Vector2(22, 27), Vector2(22, 31), Vector2(21, 28)]
const GUN_W := [64.0, 72.0, 80.0]
const V2_NODE := [
	["guntree_ray_blaster_node1_base", "guntree_ray_blaster_node2_rapid", "guntree_ray_blaster_node3_charged", "guntree_ray_blaster_node4_piercing"],
	["guntree_plasma_shotgun_node1_base", "guntree_plasma_shotgun_node2_wide_spread", "guntree_plasma_shotgun_node3_extra_pellets", "guntree_plasma_shotgun_node4_knockback"],
	["guntree_disintegrator_beam_node1_base", "guntree_disintegrator_beam_node2_wider_beam", "guntree_disintegrator_beam_node3_longer_beam", "guntree_disintegrator_beam_node4_overcharge"],
]
const V2_CARD := [
	"levelup_icon_damage", "levelup_icon_fire_rate", "levelup_icon_move_speed", "levelup_icon_max_hp",
	"levelup_icon_magnet", "levelup_icon_projectile_count", "perm_xp_boost", "levelup_icon_regen",
	"levelup_icon_armor", "levelup_icon_pierce",
]
const V2_GUN_ICON := [
	"guntree_ray_blaster_node1_base",
	"guntree_plasma_shotgun_node1_base",
	"guntree_disintegrator_beam_node1_base",
]
const NODE_FALLBACK := [
	["tree_icon_death_ray", "tree_icon_energy_core", "tree_icon_warp_drive", "tree_icon_drone_bay"],
	["tree_icon_beam_tech", "tree_icon_hull_plating", "tree_icon_cloaking", "tree_icon_scrap_magnet"],
	["tree_icon_mind_control", "tree_icon_shield_matrix", "tree_icon_bio_lab", "tree_icon_brain_jar"],
]
const CARD_ICON := [
	"run_icon_laser_damage", "run_icon_fire_rate", "run_icon_thrusters", "run_icon_saucer_armor",
	"run_icon_abduct_range", "run_icon_drones", "run_icon_biomass", "run_icon_chain_explosion",
	"run_icon_crit_chance", "run_icon_slow_time",
]

signal mode_changed(mode_id: int)
signal meta_changed

var mode: int = MODE_READY
var run_level: int = 1
var xp_bar: int = 0
var xp_need: int = 5
var hp: float = 100.0
var hp_max: float = 100.0
var wave_number: int = 1
var gun: int = 0
var last_gain: int = 0
var autoplay: bool = true
var focused: bool = false
var paused: bool = false
var card_slot: PackedInt32Array = PackedInt32Array()

var _sfx
var _atlas
var _booted: bool = false
var _time: float = 0.0
var _aim: float = 0.0
var _ai_aim: float = 0.0
var _px: float = 480.0
var _py: float = 270.0
var _wish_x: float = 0.0
var _wish_y: float = 0.0
var _key_x: float = 0.0
var _key_y: float = 0.0
var _cursor_x: float = 480.0
var _cursor_y: float = 270.0
var _mouse_down: bool = false
var _fire_cd: float = 0.0
var _beam_tick: float = 0.0
var _aim_mode: String = "flip"
var _v2
var _use_v2: bool = false
var _gun_mount: Node2D
var _muzzle: Sprite2D
var _shield: Sprite2D
var _aura: Sprite2D
var _vortex: Sprite2D
var _banner: Sprite2D
var _muzzle_t: float = 0.0
var _beam_was: bool = false
var _mech_step: float = 0.0
var _death_from: float = 0.0
var _body_hurt: Array = []
var _body_death: Array = []
var _orb_s: Array = []
var _orb_m: Array = []
var _orb_l: Array = []
var _muzzle_frames: Array = []
var _shield_frames: Array = []
var _aura_frames: Array = []
var _vortex_frames: Array = []
var _wave_i: int = 0
var _break_left: float = 0.0
var _spawn_cd: float = 0.0
var _pick_cd: float = 4.0
var _pending: int = 0
var _xp_collected: int = 0
var _card_wait: float = 0.0
var _auto_slot: int = 0
var _auto_arm: float = 0.0
var _alive_n: int = 0
var _q: PackedInt32Array = PackedInt32Array()
var _q_n: int = 0
var _q_i: int = 0
var _hp_cycle: float = 1.0
var _shake: float = 0.0
var _hurt_cd: float = 0.0
var _saucer_t: float = 0.0
var _mech_t: float = 0.0
var _rapid_t: float = 0.0
var _beacon_t: float = 0.0
var _ai_timer: float = 0.0
var _ai_bad: bool = false
var _strafe: float = 1.0
var _temp: PackedInt32Array = PackedInt32Array()
var _perm_xp: int = 0
var _perm_magnet: int = 0
var _perm_boots: int = 0
var _perm_vitals: int = 0
var _node: Array = []

var _body_idle: Array = []
var _body_run: Array = []
var _gun_frames: Array = []
var _pick_frames: Array = []
var _orb_frames: Array = []
var _ride_saucer: Array = []
var _ride_mech: Array = []
var _enemy_frames: Array = []
var _bgs: Array = []

var _body: Sprite2D
var _gun_spr: Sprite2D
var _ride: Sprite2D
var _beam: Sprite2D
var _shadow: Sprite2D
var _bg: Sprite2D

var _en_on: PackedInt32Array = PackedInt32Array()
var _en_kind: PackedInt32Array = PackedInt32Array()
var _en_hp: PackedFloat32Array = PackedFloat32Array()
var _en_max: PackedFloat32Array = PackedFloat32Array()
var _en_x: PackedFloat32Array = PackedFloat32Array()
var _en_y: PackedFloat32Array = PackedFloat32Array()
var _en_cd: PackedFloat32Array = PackedFloat32Array()
var _en_slow: PackedFloat32Array = PackedFloat32Array()
var _en_frame: PackedInt32Array = PackedInt32Array()
var _en_anim: PackedFloat32Array = PackedFloat32Array()
var _en_free: PackedInt32Array = PackedInt32Array()
var _en_free_n: int = 0
var _en_spr: Array = []

var _pr_on: PackedInt32Array = PackedInt32Array()
var _pr_team: PackedInt32Array = PackedInt32Array()
var _pr_x: PackedFloat32Array = PackedFloat32Array()
var _pr_y: PackedFloat32Array = PackedFloat32Array()
var _pr_vx: PackedFloat32Array = PackedFloat32Array()
var _pr_vy: PackedFloat32Array = PackedFloat32Array()
var _pr_life: PackedFloat32Array = PackedFloat32Array()
var _pr_dmg: PackedFloat32Array = PackedFloat32Array()
var _pr_free: PackedInt32Array = PackedInt32Array()
var _pr_free_n: int = 0
var _pr_spr: Array = []

var _orb_on: PackedInt32Array = PackedInt32Array()
var _orb_x: PackedFloat32Array = PackedFloat32Array()
var _orb_y: PackedFloat32Array = PackedFloat32Array()
var _orb_vx: PackedFloat32Array = PackedFloat32Array()
var _orb_vy: PackedFloat32Array = PackedFloat32Array()
var _orb_val: PackedInt32Array = PackedInt32Array()
var _orb_free: PackedInt32Array = PackedInt32Array()
var _orb_free_n: int = 0
var _orb_spr: Array = []

var _pk_on: PackedInt32Array = PackedInt32Array()
var _pk_type: PackedInt32Array = PackedInt32Array()
var _pk_x: PackedFloat32Array = PackedFloat32Array()
var _pk_y: PackedFloat32Array = PackedFloat32Array()
var _pk_life: PackedFloat32Array = PackedFloat32Array()
var _pk_free: PackedInt32Array = PackedInt32Array()
var _pk_free_n: int = 0
var _pk_spr: Array = []

var _fx_life: PackedFloat32Array = PackedFloat32Array()
var _fx_x: PackedFloat32Array = PackedFloat32Array()
var _fx_y: PackedFloat32Array = PackedFloat32Array()
var _fx_frame: PackedInt32Array = PackedInt32Array()
var _fx_free: PackedInt32Array = PackedInt32Array()
var _fx_free_n: int = 0
var _fx_spr: Array = []


func _ready() -> void:
	set_process(false)
	card_slot.resize(3)
	_temp.resize(10)
	_node.resize(3)
	for g in 3:
		var row := PackedInt32Array()
		row.resize(4)
		_node[g] = row


func boot(sfx) -> void:
	if _booted:
		return
	_sfx = sfx
	_atlas = _Atlas.new()
	_atlas.load_atlas(
		"res://assets/minigames/saucer/atlas_saucer.png",
		"res://assets/minigames/saucer/atlas_saucer.json"
	)
	_aim_mode = _Drop.aim_mode("saucer")
	_load_art()
	_alloc_pools()
	autoplay = GameState.mg_bool("saucer_autoplay", true)
	gun = GameState.mg_int("saucer_gun", 0)
	_read_permanent()
	_booted = true
	_sync_player()


func set_focused(on: bool) -> void:
	focused = on


func set_autoplay(on: bool) -> void:
	autoplay = on
	GameState.mg_set("saucer_autoplay", on)


func set_drive(key_x: float, key_y: float) -> void:
	_key_x = key_x
	_key_y = key_y


func set_cursor(world: Vector2, down: bool) -> void:
	_cursor_x = world.x
	_cursor_y = world.y
	_mouse_down = down


func meta_xp() -> int:
	return GameState.mg_int("saucer_meta", 0)


func gun_title() -> String:
	return GUN_NAME[clampi(gun, 0, 2)]


func card_title(slot: int) -> String:
	return CARD_TITLE[_card_id(slot)]


func card_blurb(slot: int) -> String:
	return CARD_BLURB[_card_id(slot)]


func card_icon(slot: int) -> Texture2D:
	var v2 := _v2_tex(V2_CARD[_card_id(slot)])
	if v2 != null:
		return v2
	return _atlas.tex(CARD_ICON[_card_id(slot)])


func shared_name(index: int) -> String:
	return SHARED_NAME[index]


func shared_rank(index: int) -> int:
	return _shared_value(index)


func shared_cost(index: int) -> int:
	return _rank_cost("cost_shared", shared_rank(index))


func node_name(g: int, n: int) -> String:
	return NODE_NAME[g][n]


func node_rank(g: int, n: int) -> int:
	return int((_node[g] as PackedInt32Array)[n])


func node_cost(g: int, n: int) -> int:
	return _rank_cost("cost_gun", node_rank(g, n))


func node_icon(g: int, n: int) -> Texture2D:
	if g >= 0 and g < V2_NODE.size() and n >= 0 and n < (V2_NODE[g] as Array).size():
		var v2 := _v2_tex(str((V2_NODE[g] as Array)[n]))
		if v2 != null:
			return v2
	var logical := "tree_%s_%s" % [_gun_key(g), NODE_NAME[g][n].to_lower().replace(" ", "_")]
	var frames := _Drop.sheet("saucer", logical, 64, 64, _atlas, NODE_FALLBACK[g][n])
	if frames.is_empty():
		return null
	return frames[0] as Texture2D


func gun_icon(g: int) -> Texture2D:
	if g >= 0 and g < V2_GUN_ICON.size():
		var v2 := _v2_tex(V2_GUN_ICON[g])
		if v2 != null:
			return v2
	var logical := "icon_gun_%s" % _gun_key(g)
	var fallback := "run_icon_laser_damage"
	if g == 1:
		fallback = "run_icon_bomb"
	elif g == 2:
		fallback = "run_icon_beam_power"
	var frames := _Drop.sheet("saucer", logical, 96, 96, _atlas, fallback)
	if frames.is_empty():
		return null
	return frames[0] as Texture2D


func gun_unlocked(g: int) -> bool:
	if g <= 0:
		return true
	return GameState.mg_int("saucer_unlock_%d" % g, 0) == 1


func unlock_cost(g: int) -> int:
	return _unlock_cost(g)


func select_gun(g: int) -> void:
	if not gun_unlocked(g):
		return
	if mode == MODE_RUN or mode == MODE_BREAK or mode == MODE_CARDS:
		return
	gun = g
	GameState.mg_set("saucer_gun", g)
	meta_changed.emit()


func unlock_or_select(g: int) -> bool:
	if gun_unlocked(g):
		select_gun(g)
		return true
	var cost := _unlock_cost(g)
	if meta_xp() < cost:
		_play("ui_deny", false, 0.0)
		return false
	GameState.mg_set("saucer_meta", meta_xp() - cost)
	GameState.mg_set("saucer_unlock_%d" % g, 1)
	gun = g
	GameState.mg_set("saucer_gun", g)
	_play("upgrade", false, -2.0)
	meta_changed.emit()
	return true


func buy_shared(index: int) -> bool:
	var cost := shared_cost(index)
	if cost < 0 or meta_xp() < cost:
		_play("ui_deny", false, 0.0)
		return false
	GameState.mg_set("saucer_meta", meta_xp() - cost)
	var key := _shared_key(index)
	GameState.mg_set(key, shared_rank(index) + 1)
	_read_permanent()
	_play("upgrade", false, -2.0)
	meta_changed.emit()
	return true


func buy_node(g: int, n: int) -> bool:
	if not gun_unlocked(g):
		return false
	var cost := node_cost(g, n)
	if cost < 0 or meta_xp() < cost:
		_play("ui_deny", false, 0.0)
		return false
	GameState.mg_set("saucer_meta", meta_xp() - cost)
	var row: PackedInt32Array = _node[g]
	row[n] = row[n] + 1
	GameState.mg_set("saucer_g%d_%d" % [g, n], row[n])
	_play("upgrade", false, -2.0)
	meta_changed.emit()
	return true


func start_run() -> void:
	if not _booted:
		return
	_clear_actors()
	for i in 10:
		_temp[i] = 0
	_read_permanent()
	if not gun_unlocked(gun):
		gun = 0
	run_level = 1
	xp_bar = 0
	xp_need = 5
	_xp_collected = 0
	_pending = 0
	_wave_i = 0
	wave_number = 1
	_px = 480.0
	_py = 270.0
	hp_max = _compute_hp_max()
	hp = hp_max
	_hurt_cd = 0.0
	_saucer_t = 0.0
	_mech_t = 0.0
	_rapid_t = 0.0
	_beacon_t = 0.0
	_fire_cd = 0.2
	_auto_arm = 0.0
	last_gain = 0
	_begin_wave()
	mode = MODE_RUN
	mode_changed.emit(mode)


func choose_card(slot: int) -> void:
	if mode != MODE_CARDS:
		return
	var id := _card_id(slot)
	_temp[id] = _temp[id] + 1
	if id == 3:
		hp_max = _compute_hp_max()
		hp = minf(hp + 24.0, hp_max)
	_pending = maxi(_pending - 1, 0)
	_play("card_select", false, -2.0)
	if _pending > 0:
		_open_cards()
	else:
		mode = MODE_RUN
		mode_changed.emit(mode)


func debug_start() -> void:
	start_run()


func debug_spawn_at(kind: int, x: float, y: float) -> int:
	return _spawn_enemy(kind, x, y)


func debug_damage(index: int, amount: float) -> void:
	_hurt_enemy(index, amount)


func debug_die() -> void:
	_end_run(false)


func debug_pose(x: float, y: float, aim: float, which_gun: int, moving: bool) -> void:
	_px = x
	_py = y
	_aim = aim
	gun = which_gun
	_wish_x = 1.0 if moving else 0.0
	_wish_y = 0.0
	_saucer_t = 0.0
	_mech_t = 0.0
	_sync_player()


func debug_grip_error() -> float:
	if not _use_v2 or _gun_mount == null:
		return -1.0
	var saved_aim := _aim
	var saved_gun := gun
	var saved_x := _wish_x
	var worst := 0.0
	for g in 3:
		for d in 8:
			_aim = PI * 0.5 - float(d) * TAU / 8.0
			gun = g
			_wish_x = 0.0
			_sync_player()
			if _facing_index() != d:
				return 999.0
			var expect := Vector2(_px + HAND_X[d] - 48.0, _py + HAND_Y[d] - 48.0)
			worst = maxf(worst, _gun_mount.position.distance_to(expect))
			var pivot: Vector2 = GUN_PIVOT[g]
			if _gun_spr.offset.distance_to(-pivot) > 0.1:
				return 998.0
	_aim = saved_aim
	gun = saved_gun
	_wish_x = saved_x
	_sync_player()
	return worst


func _process(delta: float) -> void:
	if not _booted:
		return
	_time += delta
	_decay_buffs(delta)
	if mode == MODE_READY or mode == MODE_DEAD or mode == MODE_WIN:
		if autoplay and not paused:
			_auto_arm += delta
			var wait := 2.0 if mode == MODE_READY else 1.3
			if _auto_arm >= wait:
				start_run()
				return
		_sync_player()
		return
	if mode == MODE_CARDS:
		_card_wait += delta
		var limit := 99.0
		if autoplay:
			limit = 0.85
		elif not focused:
			limit = 2.6
		if _card_wait >= limit:
			choose_card(_auto_slot)
		_sync_player()
		return
	if paused:
		_sync_player()
		return
	_Relief.tick("saucer", delta)
	if mode == MODE_BREAK:
		_break_left -= delta
		_step_player(delta)
		_step_projectiles(delta)
		_step_orbs(delta)
		_step_pickups(delta)
		_step_fx(delta)
		_sync_all()
		if _break_left <= 0.0:
			_wave_i += 1
			_begin_wave()
		_apply_shake()
		return
	_step_player(delta)
	_step_weapons(delta)
	_step_enemies(delta)
	if mode != MODE_RUN:
		_apply_shake()
		return
	_step_projectiles(delta)
	if mode != MODE_RUN:
		_apply_shake()
		return
	_step_orbs(delta)
	_step_pickups(delta)
	_step_fx(delta)
	_step_spawns(delta)
	_separate()
	_sync_all()
	_maybe_clear()
	_apply_shake()


func _begin_wave() -> void:
	wave_number = _wave_i + 1
	_hp_cycle = 1.0 + float(int(_wave_i / 8)) * 0.22
	_fill_queue(_wave_i % 8)
	_q_i = 0
	_spawn_cd = 0.35
	_zone_bg()
	mode = MODE_RUN


func _fill_queue(pattern: int) -> void:
	_q_n = 0
	_q.resize(40)
	if pattern == 0:
		_pushq_n(0, 6)
	elif pattern == 1:
		_pushq_n(0, 8)
	elif pattern == 2:
		_pushq_n(0, 4)
		_pushq_n(1, 4)
	elif pattern == 3:
		_pushq_n(1, 7)
	elif pattern == 4:
		_pushq_n(1, 3)
		_pushq_n(2, 5)
	elif pattern == 5:
		_pushq_n(2, 7)
	elif pattern == 6:
		_pushq_n(2, 4)
		_pushq(5)
		_pushq(4)
	elif pattern == 7:
		_pushq_n(2, 4)
		_pushq(7)


func _pushq_n(kind: int, count: int) -> void:
	for _i in count:
		_pushq(kind)


func _pushq(kind: int) -> void:
	if _q_n >= _q.size():
		return
	_q[_q_n] = kind
	_q_n += 1


func _step_player(delta: float) -> void:
	_decide_wish(delta)
	var sp := 168.0 * (1.0 + float(_perm_boots) * 0.06 + float(_temp[2]) * 0.08)
	if _mech_t > 0.0 and _saucer_t <= 0.0:
		sp *= 1.55
	if _saucer_t > 0.0:
		sp *= 1.12
	var mag := sqrt(_wish_x * _wish_x + _wish_y * _wish_y)
	if mag > 1.0:
		_wish_x /= mag
		_wish_y /= mag
	_px += _wish_x * sp * delta
	_py += _wish_y * sp * delta
	_px = clampf(_px, 28.0, 932.0)
	_py = clampf(_py, 28.0, 512.0)
	if _override_control():
		_aim = atan2(_cursor_y - _py, _cursor_x - _px)
	elif autoplay:
		pass
	elif focused:
		_aim = atan2(_cursor_y - _py, _cursor_x - _px)


func _override_control() -> bool:
	if not focused or autoplay:
		if focused and not autoplay:
			return true
		if focused and autoplay and (_mouse_down or absf(_key_x) + absf(_key_y) > 0.1):
			return true
		return false
	return true


func _decide_wish(delta: float) -> void:
	if _override_control():
		if absf(_key_x) + absf(_key_y) > 0.1:
			_wish_x = _key_x
			_wish_y = _key_y
		elif _mouse_down:
			_wish_x = _cursor_x - _px
			_wish_y = _cursor_y - _py
		else:
			_wish_x = 0.0
			_wish_y = 0.0
		return
	if not autoplay:
		_wish_x = 0.0
		_wish_y = 0.0
		return
	var nearest := _nearest_enemy()
	_ai_timer -= delta
	if _ai_timer <= 0.0:
		_ai_timer = 0.4
		_ai_bad = randf() < 0.38
		_strafe = 1.0 if randf() < 0.5 else -1.0
	if nearest < 0:
		_wish_x = 0.0
		_wish_y = 0.0
		return
	var dx := _en_x[nearest] - _px
	var dy := _en_y[nearest] - _py
	var dist := sqrt(dx * dx + dy * dy)
	if dist < 0.001:
		dist = 0.001
	var nx := dx / dist
	var ny := dy / dist
	_ai_aim = lerp_angle(_ai_aim, atan2(dy, dx), minf(1.0, 2.4 * delta))
	_aim = _ai_aim
	if dist < 100.0:
		_wish_x = -nx
		_wish_y = -ny
	elif dist > 190.0:
		_wish_x = nx
		_wish_y = ny
	else:
		_wish_x = -ny * _strafe
		_wish_y = nx * _strafe
	if _ai_bad:
		_wish_x *= 0.42
		_wish_y *= 0.42
	elif dist > 150.0:
		var pk := _nearest_pickup()
		if pk >= 0:
			var pdx := _pk_x[pk] - _px
			var pdy := _pk_y[pk] - _py
			if pdx * pdx + pdy * pdy < 170.0 * 170.0:
				_wish_x = pdx
				_wish_y = pdy


func _step_weapons(delta: float) -> void:
	_fire_cd -= delta
	var rapid := 0.666 if _rapid_t > 0.0 else 1.0
	if gun == 2:
		_beam_tick -= delta
		var reached := _beam_range()
		var origin := _barrel_pos()
		if _beam != null:
			_beam.visible = true
			_beam.rotation = _aim
			_beam.scale = Vector2(reached / 64.0, 0.45 + float(_node_rank(2, 2)) * 0.12)
			if _use_v2:
				_beam.centered = false
				_beam.offset = Vector2(0, -16)
				_beam.position = origin
			else:
				_beam.position = Vector2(_px + cos(_aim) * reached * 0.5, _py + sin(_aim) * reached * 0.5)
		if _sfx != null:
			if not _beam_was:
				_play("beam_disintegrator_start", false, -8.0)
			_beam_was = true
			var loop_name := "beam_disintegrator_loop" if _sfx.has("beam_disintegrator_loop") else "beam_loop"
			_sfx.set_loop(loop_name, true, -16.0)
		if _beam_tick <= 0.0:
			_beam_tick = 0.1
			_beam_damage()
		_muzzle_t = 0.08
		return
	if _beam != null:
		_beam.visible = false
	if _beam_was:
		_play("beam_disintegrator_end", false, -8.0)
		_beam_was = false
	if _sfx != null:
		_sfx.set_loop("", false)
	if _fire_cd > 0.0:
		return
	if gun == 1:
		_fire_cd = (0.62 / (1.0 + float(_node_rank(1, 1)) * 0.04 + float(_temp[1]) * 0.08)) * rapid
		_fire_shotgun()
		_muzzle_t = 0.07
		if _use_v2:
			_play_indexed("gun_plasma_shotgun", 3, -4.0)
		else:
			_play("laser_2", true, -3.0)
	else:
		var cap := float(_node_rank(0, 1))
		_fire_cd = (0.34 / (1.0 + cap * 0.12 + float(_temp[1]) * 0.08)) * rapid
		_fire_blaster()
		_muzzle_t = 0.06
		if _use_v2:
			_play_indexed("gun_ray_blaster", 3, -4.0)
		else:
			_play_indexed("laser", 3, -3.0)


func _fire_blaster() -> void:
	var count := 1 + mini(_node_rank(0, 3), 2) + _temp[5]
	count = mini(count, 5)
	var dmg := 3.1 + float(_node_rank(0, 0)) * 0.85 + float(_temp[0]) * 0.5
	var speed := 430.0 + float(_node_rank(0, 2)) * 55.0
	var origin := _barrel_pos()
	var tex_name := "proj_ray_blaster_sheet" if _use_v2 else "laser_bolt_sheet"
	for s in count:
		var offset := (float(s) - float(count - 1) * 0.5) * 0.16
		_spawn_proj(origin.x, origin.y, _aim + offset, speed, dmg, 0.7, 0, tex_name)


func _fire_shotgun() -> void:
	var count := mini(4 + _node_rank(1, 0) + _temp[5], 9)
	var spread := maxf(0.16, 0.58 - float(_node_rank(1, 3)) * 0.09)
	var life := 0.26 + float(_node_rank(1, 2)) * 0.04
	var dmg := 1.4 + float(_node_rank(1, 1)) * 0.42 + float(_temp[0]) * 0.25
	var origin := _barrel_pos()
	var tex_name := "proj_plasma_pellet_sheet" if _use_v2 else "proj_bullet"
	for s in count:
		var t := 0.0 if count == 1 else float(s) / float(count - 1)
		var ang := _aim - spread * 0.5 + spread * t
		_spawn_proj(origin.x, origin.y, ang + randf_range(-0.03, 0.03), 390.0, dmg, life, 0, tex_name)


func _beam_damage() -> void:
	var reached := _beam_range()
	var width := 16.0 + float(_node_rank(2, 2)) * 7.0 + float(_temp[5]) * 3.0
	var dps := (8.0 + float(_node_rank(2, 0)) * 3.2 + float(_temp[0]) * 1.1) * 0.1
	var ex := _px + cos(_aim) * reached
	var ey := _py + sin(_aim) * reached
	var hit_i := -1
	var hit_d := 999999.0
	for i in EN:
		if _en_on[i] == 0:
			continue
		if _beam_hits(i, ex, ey, width):
			_hurt_enemy(i, dps)
			var dx := _en_x[i] - _px
			var dy := _en_y[i] - _py
			var d2 := dx * dx + dy * dy
			if d2 < hit_d:
				hit_d = d2
				hit_i = i
	if hit_i >= 0 and _node_rank(2, 3) > 0:
		var extra := -1
		var extra_d := 90.0 * 90.0
		for i in EN:
			if i == hit_i or _en_on[i] == 0:
				continue
			var dx := _en_x[i] - _en_x[hit_i]
			var dy := _en_y[i] - _en_y[hit_i]
			var d2 := dx * dx + dy * dy
			if d2 < extra_d:
				extra_d = d2
				extra = i
		if extra >= 0:
			_hurt_enemy(extra, dps * 0.65)


func _beam_hits(i: int, ex: float, ey: float, width: float) -> bool:
	return _dist2_seg(_en_x[i], _en_y[i], _px, _py, ex, ey) <= width * width


func _beam_range() -> float:
	return 170.0 + float(_node_rank(2, 1)) * 32.0


func _step_enemies(delta: float) -> void:
	for i in EN:
		if _en_on[i] == 0:
			continue
		if _en_slow[i] > 0.0:
			_en_slow[i] -= delta
		var dx := _px - _en_x[i]
		var dy := _py - _en_y[i]
		var dist := sqrt(dx * dx + dy * dy)
		if dist < 0.001:
			dist = 0.001
		var sp := _speed_of(_en_kind[i])
		if _en_slow[i] > 0.0:
			sp *= 0.62
		var nx := dx / dist
		var ny := dy / dist
		if _en_kind[i] == 7:
			if dist < 150.0:
				nx = -nx
				ny = -ny
			elif dist < 230.0:
				var sx := -ny
				var sy := nx
				nx = sx
				ny = sy
		_en_x[i] += nx * sp * delta
		_en_y[i] += ny * sp * delta
		_en_cd[i] -= delta
		var touch := _touch_radius(_en_kind[i])
		if dist < touch and _hurt_cd <= 0.0 and _saucer_t <= 0.0:
			_hurt_player(_touch_damage(_en_kind[i]))
			_en_cd[i] = 0.7
		elif _shoot_period(_en_kind[i]) > 0.0 and _en_cd[i] <= 0.0 and dist < 340.0:
			_en_cd[i] = _shoot_period(_en_kind[i])
			var ang := atan2(dy, dx)
			var tex := "proj_missile_sheet" if _en_kind[i] == 7 else "proj_bullet"
			_spawn_proj(_en_x[i], _en_y[i], ang, 210.0, 7.0, 1.4, 1, tex)
		_en_anim[i] += delta
		if _en_anim[i] >= 0.12:
			_en_anim[i] = 0.0
			var frames: Array = _enemy_frames[_en_kind[i]]
			if not frames.is_empty():
				_en_frame[i] = (_en_frame[i] + 1) % frames.size()
				(_en_spr[i] as Sprite2D).texture = frames[_en_frame[i]]


func _step_projectiles(delta: float) -> void:
	for i in PROJ:
		if _pr_on[i] == 0:
			continue
		_pr_life[i] -= delta
		_pr_x[i] += _pr_vx[i] * delta
		_pr_y[i] += _pr_vy[i] * delta
		if _pr_life[i] <= 0.0 or _pr_x[i] < -40.0 or _pr_x[i] > 1000.0 or _pr_y[i] < -40.0 or _pr_y[i] > 600.0:
			_release_proj(i)
			continue
		if _pr_team[i] == 0:
			for e in EN:
				if _en_on[e] == 0:
					continue
				var dx := _en_x[e] - _pr_x[i]
				var dy := _en_y[e] - _pr_y[i]
				if dx * dx + dy * dy <= 22.0 * 22.0:
					_hurt_enemy(e, _pr_dmg[i])
					_release_proj(i)
					break
		elif _saucer_t <= 0.0:
			var dxp := _px - _pr_x[i]
			var dyp := _py - _pr_y[i]
			if dxp * dxp + dyp * dyp <= 16.0 * 16.0 and _hurt_cd <= 0.0:
				_hurt_player(_pr_dmg[i])
				_release_proj(i)


func _step_orbs(delta: float) -> void:
	var radius := _magnet_radius()
	if _beacon_t > 0.0:
		radius = 2000.0
	var r2 := radius * radius
	for i in ORB:
		if _orb_on[i] == 0:
			continue
		var dx := _px - _orb_x[i]
		var dy := _py - _orb_y[i]
		var d2 := dx * dx + dy * dy
		if d2 < r2:
			var dist := sqrt(d2)
			if dist < 0.001:
				dist = 0.001
			var pull := 420.0 if _beacon_t > 0.0 else 260.0
			_orb_vx[i] = dx / dist * pull
			_orb_vy[i] = dy / dist * pull
		else:
			_orb_vx[i] *= 0.92
			_orb_vy[i] *= 0.92
		_orb_x[i] += _orb_vx[i] * delta
		_orb_y[i] += _orb_vy[i] * delta
		if d2 <= 18.0 * 18.0:
			var orb_value := _orb_val[i]
			_gain_xp(orb_value)
			_release_orb(i)
			if _use_v2:
				var pickup_name := "xp_pickup_s"
				if orb_value >= 6:
					pickup_name = "xp_pickup_l"
				elif orb_value >= 3:
					pickup_name = "xp_pickup_m"
				_play(pickup_name, true, -8.0)
			elif randi() % 2 == 0:
				_play("pickup_biomass", true, -8.0)


func _step_pickups(delta: float) -> void:
	_pick_cd -= delta
	if _pick_cd <= 0.0 and mode == MODE_RUN:
		_pick_cd = 11.0
		_spawn_pickup()
	for i in PICK:
		if _pk_on[i] == 0:
			continue
		_pk_life[i] -= delta
		if _pk_life[i] <= 0.0:
			_release_pick(i)
			continue
		var dx := _px - _pk_x[i]
		var dy := _py - _pk_y[i]
		if dx * dx + dy * dy <= 26.0 * 26.0:
			_apply_pickup(_pk_type[i])
			_release_pick(i)


func _step_fx(delta: float) -> void:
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
		var f := int((1.0 - clampf(_fx_life[i] / 0.48, 0.0, 1.0)) * 7.0)
		if f != _fx_frame[i]:
			_fx_frame[i] = f
			spr.texture = _atlas.tex("explosion_sheet", f % 8)
		spr.position = Vector2(_fx_x[i], _fx_y[i])


func _step_spawns(delta: float) -> void:
	if _q_i >= _q_n:
		return
	_spawn_cd -= delta
	if _spawn_cd > 0.0:
		return
	_spawn_cd = 0.58
	_edge_point()
	var idx := _spawn_enemy(_q[_q_i], _spawn_x, _spawn_y)
	if idx >= 0:
		_q_i += 1


var _spawn_x: float = 0.0
var _spawn_y: float = 0.0


func _edge_point() -> void:
	var edge := randi() % 4
	if edge == 0:
		_spawn_x = randf_range(40.0, 920.0)
		_spawn_y = -16.0
	elif edge == 1:
		_spawn_x = 980.0
		_spawn_y = randf_range(40.0, 500.0)
	elif edge == 2:
		_spawn_x = randf_range(40.0, 920.0)
		_spawn_y = 560.0
	else:
		_spawn_x = -16.0
		_spawn_y = randf_range(40.0, 500.0)


func _maybe_clear() -> void:
	if mode != MODE_RUN:
		return
	if _q_n <= 0 or _q_i < _q_n or _alive_n > 0:
		return
	if _wave_i % 8 == 7:
		_end_run(true)
		return
	_Relief.burst("saucer", "relief_wave")
	_play("wave_clear", false, -4.0)
	mode = MODE_BREAK
	_break_left = 2.3
	mode_changed.emit(mode)


func _end_run(victory: bool) -> void:
	if mode == MODE_DEAD or mode == MODE_WIN:
		return
	var per_level := _Relief.f("saucer", "meta_per_level")
	var per_wave := _Relief.f("saucer", "meta_per_wave")
	var ratio := _Relief.f("saucer", "meta_xp_ratio")
	var gain := int(round(float(run_level) * per_level + float(wave_number) * per_wave + float(_xp_collected) * ratio))
	if victory:
		gain += int(_Relief.f("saucer", "meta_victory_bonus"))
	gain = int(round(float(gain) * (1.0 + float(_perm_xp) * 0.08)))
	if gain < 1 and _xp_collected > 0:
		gain = 1
	last_gain = gain
	GameState.mg_set("saucer_meta", meta_xp() + gain)
	GameState.save_career()
	_clear_actors()
	if _sfx != null:
		_sfx.set_loop("", false)
	_auto_arm = 0.0
	if victory:
		_Relief.burst("saucer", "relief_victory")
		mode = MODE_WIN
		_play("wave_clear", false, -2.0)
		_toast("Area clear. Long-term XP is in the armory.")
	else:
		_Relief.hit("saucer", "stress_death")
		_death_from = _time
		mode = MODE_DEAD
		_play("explosion_m", false, -2.0)
		_shake = 0.35
		_toast("You went down. A little stress came back.")
	meta_changed.emit()
	mode_changed.emit(mode)


func _hurt_player(amount: float) -> void:
	if _saucer_t > 0.0 or hp <= 0.0:
		return
	var taken := amount * maxf(0.45, 1.0 - float(_temp[8]) * 0.1)
	hp -= taken
	_hurt_cd = 0.45
	_shake = maxf(_shake, 0.12)
	_play("saucer_hit", true, -4.0)
	if hp <= 0.0:
		hp = 0.0
		_end_run(false)


func _hurt_enemy(i: int, amount: float) -> void:
	if i < 0 or i >= EN or _en_on[i] == 0:
		return
	_en_hp[i] -= amount
	if _temp[9] > 0:
		_en_slow[i] = 0.35 * float(_temp[9])
	if _en_hp[i] > 0.0:
		return
	var kind := _en_kind[i]
	var x := _en_x[i]
	var y := _en_y[i]
	_release_enemy(i)
	_Relief.relieve("saucer", "relief_kill")
	var gems := 1
	if kind >= 3 and kind < 7:
		gems = 3
	elif kind == 7:
		gems = 6
	_spawn_orb(x, y, gems)
	if _temp[7] > 0:
		hp = minf(hp + 2.0 * float(_temp[7]), _compute_hp_max())
	_emit_fx(x, y, 0.9 if kind >= 3 else 0.6)
	if kind == 7:
		_play("explosion_l", false, -2.0)
	else:
		_play("explosion_s", true, -8.0)
	_shake = maxf(_shake, 0.06)


func _gain_xp(amount: int) -> void:
	var mult := 1.0 + float(_perm_xp) * 0.08 + float(_temp[6]) * 0.2
	var gain := maxi(int(round(float(amount) * mult)), 1)
	_xp_collected += gain
	xp_bar += gain
	var leveled := false
	while xp_bar >= xp_need:
		xp_bar -= xp_need
		run_level += 1
		xp_need = 4 + run_level * 3
		_pending += 1
		leveled = true
	if leveled and mode == MODE_RUN and _pending > 0:
		_play("levelup_fanfare", false, -6.0)
		_open_cards()


func _open_cards() -> void:
	var bag: Array = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9]
	for s in 3:
		var pick := randi() % bag.size()
		card_slot[s] = int(bag[pick])
		bag.remove_at(pick)
	_card_wait = 0.0
	_auto_slot = randi() % 3
	mode = MODE_CARDS
	if _sfx != null:
		_sfx.set_loop("", false)
	mode_changed.emit(mode)


func _spawn_enemy(kind: int, x: float, y: float) -> int:
	if _en_free_n <= 0:
		return -1
	_en_free_n -= 1
	var i: int = _en_free[_en_free_n]
	_en_on[i] = 1
	_en_kind[i] = kind
	_en_max[i] = _hp_of(kind) * _hp_cycle
	_en_hp[i] = _en_max[i]
	_en_x[i] = x
	_en_y[i] = y
	_en_cd[i] = randf_range(0.2, 0.8)
	_en_slow[i] = 0.0
	_en_frame[i] = 0
	_en_anim[i] = 0.0
	_alive_n += 1
	var spr: Sprite2D = _en_spr[i]
	var frames: Array = _enemy_frames[kind]
	spr.texture = frames[0] if not frames.is_empty() else null
	spr.visible = true
	spr.scale = _enemy_scale(kind)
	spr.position = Vector2(x, y)
	return i


func _spawn_proj(x: float, y: float, ang: float, speed: float, dmg: float, life: float, team: int, tex_name: String) -> void:
	if _pr_free_n <= 0:
		return
	_pr_free_n -= 1
	var i: int = _pr_free[_pr_free_n]
	_pr_on[i] = 1
	_pr_team[i] = team
	_pr_x[i] = x
	_pr_y[i] = y
	_pr_vx[i] = cos(ang) * speed
	_pr_vy[i] = sin(ang) * speed
	_pr_life[i] = life
	_pr_dmg[i] = dmg
	var spr: Sprite2D = _pr_spr[i]
	spr.texture = _lookup_tex(tex_name, 0)
	spr.visible = true
	spr.rotation = ang
	spr.scale = Vector2(0.85, 0.85)
	spr.position = Vector2(x, y)


func _spawn_orb(x: float, y: float, value: int) -> void:
	if _orb_free_n <= 0:
		return
	_orb_free_n -= 1
	var i: int = _orb_free[_orb_free_n]
	_orb_on[i] = 1
	_orb_x[i] = x
	_orb_y[i] = y
	var ang := randf() * TAU
	_orb_vx[i] = cos(ang) * 90.0
	_orb_vy[i] = sin(ang) * 90.0
	_orb_val[i] = value
	var spr: Sprite2D = _orb_spr[i]
	spr.visible = true
	spr.position = Vector2(x, y)
	var orb_frames := _orb_frames_for(value)
	if not orb_frames.is_empty():
		spr.texture = orb_frames[0]
	spr.modulate = Color.WHITE if _use_v2 else Color("ffe27a")
	spr.scale = Vector2.ONE if _use_v2 else (Vector2(1.4, 1.4) if value > 1 else Vector2.ONE)


func _spawn_pickup() -> void:
	if _pk_free_n <= 0:
		return
	_pk_free_n -= 1
	var i: int = _pk_free[_pk_free_n]
	_pk_on[i] = 1
	_pk_type[i] = randi() % 4
	_pk_x[i] = randf_range(80.0, 880.0)
	_pk_y[i] = randf_range(70.0, 470.0)
	_pk_life[i] = 12.0
	var spr: Sprite2D = _pk_spr[i]
	spr.visible = true
	spr.position = Vector2(_pk_x[i], _pk_y[i])
	if _pk_type[i] < _pick_frames.size() and not (_pick_frames[_pk_type[i]] as Array).is_empty():
		spr.texture = (_pick_frames[_pk_type[i]] as Array)[0]
	spr.scale = Vector2.ONE if _use_v2 else Vector2(0.7, 0.7)


func _apply_pickup(kind: int) -> void:
	if kind == 0:
		_saucer_t = 4.0
	elif kind == 1:
		_beacon_t = 1.5
	elif kind == 2:
		_mech_t = 4.0
	else:
		_rapid_t = 5.0
	if _use_v2:
		var names := ["pickup_saucer_activate", "pickup_beacon_activate", "pickup_mech_activate", "pickup_rapidfire_activate"]
		_play(names[clampi(kind, 0, 3)], false, -4.0)
	else:
		_play("upgrade", false, -6.0)


func _emit_fx(x: float, y: float, scale: float) -> void:
	if _fx_free_n <= 0:
		return
	_fx_free_n -= 1
	var i: int = _fx_free[_fx_free_n]
	_fx_life[i] = 0.48
	_fx_x[i] = x
	_fx_y[i] = y
	_fx_frame[i] = -1
	var spr: Sprite2D = _fx_spr[i]
	spr.visible = true
	spr.scale = Vector2(scale, scale)
	spr.position = Vector2(x, y)


func _separate() -> void:
	for i in EN:
		if _en_on[i] == 0:
			continue
		for j in range(i + 1, EN):
			if _en_on[j] == 0:
				continue
			var dx := _en_x[j] - _en_x[i]
			var dy := _en_y[j] - _en_y[i]
			var d2 := dx * dx + dy * dy
			if d2 > 26.0 * 26.0 or d2 < 0.01:
				continue
			var dist := sqrt(d2)
			var push := (26.0 - dist) * 0.5
			var nx := dx / dist
			var ny := dy / dist
			_en_x[i] -= nx * push
			_en_y[i] -= ny * push
			_en_x[j] += nx * push
			_en_y[j] += ny * push


func _sync_all() -> void:
	for i in EN:
		if _en_on[i] == 0:
			continue
		var spr: Sprite2D = _en_spr[i]
		spr.position = Vector2(_en_x[i], _en_y[i])
		spr.flip_h = _en_x[i] > _px
	for i in PROJ:
		if _pr_on[i] == 0:
			continue
		var spr: Sprite2D = _pr_spr[i]
		spr.position = Vector2(_pr_x[i], _pr_y[i])
		spr.rotation = atan2(_pr_vy[i], _pr_vx[i])
	for i in ORB:
		if _orb_on[i] == 0:
			continue
		var orb_spr: Sprite2D = _orb_spr[i]
		orb_spr.position = Vector2(_orb_x[i], _orb_y[i] + sin(_time * 4.0 + _orb_x[i]) * 2.0)
		var orb_frames := _orb_frames_for(_orb_val[i])
		if not orb_frames.is_empty():
			orb_spr.texture = orb_frames[int(_time * 8.0) % orb_frames.size()]
	for i in PICK:
		if _pk_on[i] == 0:
			continue
		var pick_spr: Sprite2D = _pk_spr[i]
		pick_spr.position = Vector2(_pk_x[i], _pk_y[i] + sin(_time * 3.0) * 4.0)
		if _pk_type[i] < _pick_frames.size():
			var pick_frames: Array = _pick_frames[_pk_type[i]]
			if not pick_frames.is_empty():
				pick_spr.texture = pick_frames[int(_time * 8.0) % pick_frames.size()]
	_sync_player()


func _sync_player() -> void:
	if _body == null:
		return
	if _use_v2:
		_sync_player_v2()
		return
	var moving := absf(_wish_x) + absf(_wish_y) > 0.2
	var frames: Array = _body_run if moving else _body_idle
	if frames.is_empty():
		frames = _body_idle
	if not frames.is_empty():
		var f := int(_time * 10.0) % frames.size()
		_body.texture = frames[f]
	_body.position = Vector2(_px, _py)
	_shadow.position = Vector2(_px, _py + 18.0)
	_shadow.visible = true
	var riding := _saucer_t > 0.0 or _mech_t > 0.0
	_body.visible = not riding
	_gun_spr.visible = not (_saucer_t > 0.0)
	_ride.visible = riding
	if _saucer_t > 0.0:
		if not _ride_saucer.is_empty():
			_ride.texture = _ride_saucer[int(_time * 8.0) % _ride_saucer.size()]
		_ride.scale = Vector2(0.85, 0.85)
		_ride.rotation = 0.0
		_ride.position = Vector2(_px, _py)
	elif _mech_t > 0.0:
		if not _ride_mech.is_empty():
			_ride.texture = _ride_mech[int(_time * 8.0) % _ride_mech.size()]
		_ride.scale = Vector2(0.7, 0.7)
		_ride.rotation = 0.0
		_ride.position = Vector2(_px, _py + 6.0)
	if _aim_mode == "rotate":
		_body.flip_h = false
		_body.rotation = _aim
	else:
		_body.rotation = 0.0
		_body.flip_h = cos(_aim) < 0.0
	if gun >= 0 and gun < _gun_frames.size():
		var gf: Array = _gun_frames[gun]
		if not gf.is_empty():
			_gun_spr.texture = gf[0]
	_gun_spr.position = Vector2(_px + cos(_aim) * 22.0, _py + sin(_aim) * 22.0)
	_gun_spr.rotation = _aim
	if _hurt_cd > 0.0 and int(_time * 20.0) % 2 == 0:
		_body.modulate = Color(1, 0.6, 0.6)
	else:
		_body.modulate = Color.WHITE
	hp_max = _compute_hp_max()


func _sync_player_v2() -> void:
	var moving := absf(_wish_x) + absf(_wish_y) > 0.2
	var dir := _facing_index()
	var dead := mode == MODE_DEAD
	var frames: Array = _body_idle
	var cols := 4
	if dead and not _body_death.is_empty():
		frames = _body_death
		cols = frames.size()
	elif _hurt_cd > 0.0 and not _body_hurt.is_empty():
		frames = _body_hurt
		cols = 2
	elif moving and not _body_run.is_empty():
		frames = _body_run
		cols = 6
	if not frames.is_empty():
		if dead:
			var step := mini(int((_time - _death_from) * 8.0), frames.size() - 1)
			_body.texture = frames[step]
		elif cols > 0 and frames.size() >= cols:
			var anim := int(_time * 10.0) % cols
			var index := dir * cols + anim
			if index >= frames.size():
				index = anim % frames.size()
			_body.texture = frames[index]
		else:
			_body.texture = frames[int(_time * 10.0) % frames.size()]
	_body.position = Vector2(_px, _py)
	_body.rotation = 0.0
	_body.flip_h = false
	_body.scale = Vector2.ONE
	_shadow.position = Vector2(_px, _py + 36.0)
	_shadow.visible = not dead
	var riding := _saucer_t > 0.0 or _mech_t > 0.0
	_body.visible = not riding and not (dead and _body_death.is_empty())
	if dead:
		_body.visible = true
	if _gun_mount != null:
		var behind := dir == 3 or dir == 4 or dir == 5
		_gun_mount.z_index = 4 if behind else 6
		_gun_mount.visible = not riding and not dead
		_gun_mount.position = Vector2(_px + HAND_X[dir] - 48.0, _py + HAND_Y[dir] - 48.0)
		_gun_mount.rotation = _aim
	var g := clampi(gun, 0, 2)
	if g < _gun_frames.size():
		var gf: Array = _gun_frames[g]
		if not gf.is_empty():
			_gun_spr.texture = gf[0]
	_gun_spr.centered = false
	_gun_spr.offset = -GUN_PIVOT[g]
	_gun_spr.position = Vector2.ZERO
	_gun_spr.rotation = 0.0
	_gun_spr.scale = Vector2.ONE
	if _muzzle != null:
		_muzzle.position = Vector2(GUN_W[g] - GUN_PIVOT[g].x, 0.0)
		_muzzle.offset = Vector2(-10, -24)
		_muzzle.centered = false
		var show_flash := _muzzle_t > 0.0 or (gun == 2 and _beam != null and _beam.visible)
		_muzzle.visible = show_flash and _gun_mount != null and _gun_mount.visible
		if g < _muzzle_frames.size():
			var mf: Array = _muzzle_frames[g]
			if not mf.is_empty():
				_muzzle.texture = mf[int(_time * 16.0) % mf.size()]
	if _ride != null:
		_ride.visible = riding
		_ride.position = Vector2(_px, _py)
		_ride.rotation = 0.0
		_ride.scale = Vector2.ONE
		if _saucer_t > 0.0 and not _ride_saucer.is_empty():
			_ride.texture = _ride_saucer[int(_time * 8.0) % _ride_saucer.size()]
		elif _mech_t > 0.0 and not _ride_mech.is_empty():
			_ride.texture = _ride_mech[int(_time * 10.0) % _ride_mech.size()]
	if _shield != null:
		_shield.visible = _saucer_t > 0.0
		_shield.position = Vector2(_px, _py)
		if not _shield_frames.is_empty():
			_shield.texture = _shield_frames[int(_time * 8.0) % _shield_frames.size()]
	if _aura != null:
		_aura.visible = _rapid_t > 0.0 and _saucer_t <= 0.0
		_aura.position = Vector2(_px, _py)
		if not _aura_frames.is_empty():
			_aura.texture = _aura_frames[int(_time * 12.0) % _aura_frames.size()]
	if _vortex != null:
		_vortex.visible = _beacon_t > 0.0
		_vortex.position = Vector2(_px, _py + 8.0)
		if not _vortex_frames.is_empty():
			_vortex.texture = _vortex_frames[int(_time * 10.0) % _vortex_frames.size()]
	if _banner != null:
		_banner.visible = mode == MODE_CARDS
		if _banner.visible and _v2 != null:
			_banner.texture = _v2.tex("levelup_banner_sheet", int(_time * 8.0))
			_banner.position = Vector2(480, 78)
	if _hurt_cd > 0.0 and not dead:
		_body.modulate = Color(1, 0.85, 0.85)
	else:
		_body.modulate = Color.WHITE
	if _beam != null and _use_v2 and _beam.visible:
		_beam.texture = _v2.tex("beam_disintegrator_tile_sheet", int(_time * 12.0))
	hp_max = _compute_hp_max()


func _facing_index() -> int:
	var sector := TAU / 8.0
	return int(round(fposmod(PI * 0.5 - _aim, TAU) / sector)) % 8


func _barrel_pos() -> Vector2:
	if not _use_v2:
		return Vector2(_px, _py)
	var dir := _facing_index()
	var g := clampi(gun, 0, 2)
	var hand := Vector2(_px + HAND_X[dir] - 48.0, _py + HAND_Y[dir] - 48.0)
	var reach: float = float(GUN_W[g]) - float((GUN_PIVOT[g] as Vector2).x)
	return hand + Vector2(cos(_aim), sin(_aim)) * reach


func _orb_frames_for(value: int) -> Array:
	if _use_v2:
		if value >= 6 and not _orb_l.is_empty():
			return _orb_l
		if value >= 3 and not _orb_m.is_empty():
			return _orb_m
		if not _orb_s.is_empty():
			return _orb_s
	return _orb_frames


func _lookup_tex(tex_name: String, frame: int) -> Texture2D:
	if _v2 != null and _v2.has(tex_name):
		return _v2.tex(tex_name, frame)
	if _atlas == null:
		return null
	return _atlas.tex(tex_name, frame)


func _v2_tex(sprite_name: String) -> Texture2D:
	if _v2 == null or not _v2.has(sprite_name):
		return null
	return _v2.tex(sprite_name)


func _apply_shake() -> void:
	if _shake > 0.0:
		_shake = maxf(_shake - 0.016, 0.0)
		var mag := _shake * 18.0
		position = Vector2(randf_range(-mag, mag), randf_range(-mag, mag))
	elif position != Vector2.ZERO:
		position = Vector2.ZERO


func _decay_buffs(delta: float) -> void:
	if _hurt_cd > 0.0:
		_hurt_cd -= delta
	if _saucer_t > 0.0:
		_saucer_t -= delta
	if _mech_t > 0.0:
		_mech_t -= delta
	if _rapid_t > 0.0:
		_rapid_t -= delta
	if _beacon_t > 0.0:
		_beacon_t -= delta
	if _muzzle_t > 0.0:
		_muzzle_t -= delta
	if _mech_t > 0.0 and absf(_wish_x) + absf(_wish_y) > 0.2:
		_mech_step -= delta
		if _mech_step <= 0.0:
			_mech_step = 0.32
			_play_indexed("mech_footstep", 4, -10.0)


func _clear_actors() -> void:
	for i in EN:
		if _en_on[i] != 0:
			_release_enemy(i)
	for i in PROJ:
		if _pr_on[i] != 0:
			_release_proj(i)
	for i in ORB:
		if _orb_on[i] != 0:
			_release_orb(i)
	for i in PICK:
		if _pk_on[i] != 0:
			_release_pick(i)


func _release_enemy(i: int) -> void:
	if _en_on[i] == 0:
		return
	_en_on[i] = 0
	_alive_n = maxi(_alive_n - 1, 0)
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


func _release_orb(i: int) -> void:
	if _orb_on[i] == 0:
		return
	_orb_on[i] = 0
	(_orb_spr[i] as Sprite2D).visible = false
	_orb_free[_orb_free_n] = i
	_orb_free_n += 1


func _release_pick(i: int) -> void:
	if _pk_on[i] == 0:
		return
	_pk_on[i] = 0
	(_pk_spr[i] as Sprite2D).visible = false
	_pk_free[_pk_free_n] = i
	_pk_free_n += 1


func _nearest_enemy() -> int:
	var best := -1
	var best_d := 99999999.0
	for i in EN:
		if _en_on[i] == 0:
			continue
		var dx := _en_x[i] - _px
		var dy := _en_y[i] - _py
		var d2 := dx * dx + dy * dy
		if d2 < best_d:
			best_d = d2
			best = i
	return best


func _nearest_pickup() -> int:
	var best := -1
	var best_d := 99999999.0
	for i in PICK:
		if _pk_on[i] == 0:
			continue
		var dx := _pk_x[i] - _px
		var dy := _pk_y[i] - _py
		var d2 := dx * dx + dy * dy
		if d2 < best_d:
			best_d = d2
			best = i
	return best


func _magnet_radius() -> float:
	return 34.0 + float(_perm_magnet) * 18.0 + float(_temp[4]) * 16.0


func _compute_hp_max() -> float:
	return 100.0 + float(_perm_vitals) * 16.0 + float(_temp[3]) * 14.0


func _hp_of(kind: int) -> float:
	if kind == 7:
		return 80.0
	if kind == 6:
		return 26.0
	if kind == 5 or kind == 4:
		return 16.0
	if kind == 3:
		return 14.0
	if kind == 2:
		return 7.0
	if kind == 1:
		return 5.0
	return 3.4


func _speed_of(kind: int) -> float:
	if kind == 7:
		return 52.0
	if kind == 1:
		return 70.0
	if kind == 2:
		return 58.0
	if kind == 0:
		return 46.0
	if kind == 6:
		return 32.0
	return 40.0


func _touch_radius(kind: int) -> float:
	if kind == 7:
		return 42.0
	if kind >= 3:
		return 30.0
	return 22.0


func _touch_damage(kind: int) -> float:
	if kind == 7:
		return 14.0
	if kind >= 3:
		return 11.0
	if kind == 2:
		return 9.0
	return 7.0


func _shoot_period(kind: int) -> float:
	if kind == 7:
		return 0.85
	if kind == 2:
		return 1.15
	if kind == 1:
		return 1.45
	return 0.0


func _enemy_scale(kind: int) -> Vector2:
	if kind == 7:
		return Vector2(1.05, 1.05)
	if kind >= 3:
		return Vector2(0.72, 0.72)
	return Vector2(1.0, 1.0)


func _card_id(slot: int) -> int:
	var s := clampi(slot, 0, 2)
	if card_slot.size() < 3:
		return 0
	return clampi(card_slot[s], 0, CARD_TITLE.size() - 1)


func _node_rank(g: int, n: int) -> int:
	return int((_node[g] as PackedInt32Array)[n])


func _read_permanent() -> void:
	_perm_xp = GameState.mg_int("saucer_xp", 0)
	_perm_magnet = GameState.mg_int("saucer_magnet", 0)
	_perm_boots = GameState.mg_int("saucer_boots", 0)
	_perm_vitals = GameState.mg_int("saucer_vitals", 0)
	for g in 3:
		var row: PackedInt32Array = _node[g]
		for n in 4:
			row[n] = GameState.mg_int("saucer_g%d_%d" % [g, n], 0)


func _shared_key(index: int) -> String:
	if index == 0:
		return "saucer_xp"
	if index == 1:
		return "saucer_magnet"
	if index == 2:
		return "saucer_boots"
	return "saucer_vitals"


func _shared_value(index: int) -> int:
	return GameState.mg_int(_shared_key(index), 0)


func _rank_cost(key: String, rank: int) -> int:
	var costs := _Relief.arr("saucer", key)
	if rank < 0 or rank >= costs.size():
		return -1
	return int(costs[rank])


func _unlock_cost(g: int) -> int:
	if g == 1:
		return int(_Relief.f("saucer", "unlock_shotgun"))
	if g == 2:
		return int(_Relief.f("saucer", "unlock_beam"))
	return 0


func _gun_key(g: int) -> String:
	if g == 1:
		return "shotgun"
	if g == 2:
		return "beam"
	return "blaster"


func _zone_bg() -> void:
	if _bg == null or _bgs.is_empty():
		return
	var zone := 0
	if wave_number >= 7:
		zone = 2
	elif wave_number >= 4:
		zone = 1
	_bg.texture = _bgs[mini(zone, _bgs.size() - 1)]


func _load_art() -> void:
	_bg = Sprite2D.new()
	_bg.centered = false
	_bg.z_index = -20
	add_child(_bg)
	_bgs = [_tex_file("bg_zone_farm.png"), _tex_file("bg_zone_town.png"), _tex_file("bg_zone_base.png")]
	_bg.texture = _bgs[0]
	_body_idle = _Drop.sheet("saucer", "player_idle_sheet", 64, 64, _atlas, "alien_idle_sheet")
	_body_run = _Drop.sheet("saucer", "player_run_sheet", 64, 64, _atlas, "alien_run_sheet")
	_gun_frames = [
		_Drop.sheet("saucer", "gun_blaster", 64, 24, _atlas, "laser_bolt_sheet"),
		_Drop.sheet("saucer", "gun_shotgun", 64, 24, _atlas, "laser_muzzle_sheet"),
		_Drop.sheet("saucer", "gun_beam", 64, 24, _atlas, "laser_beam_tile"),
	]
	_orb_frames = _Drop.sheet("saucer", "xp_orb", 32, 32, _atlas, "beam_mote_sheet")
	_pick_frames = [
		_Drop.sheet("saucer", "pickup_saucer", 64, 64, _atlas, "saucer_nopilot"),
		_Drop.sheet("saucer", "pickup_beacon", 64, 64, _atlas, "abduct_swirl_sheet"),
		_Drop.sheet("saucer", "pickup_mech", 64, 64, _atlas, "jeep_drive_sheet"),
		_Drop.sheet("saucer", "pickup_rapid", 64, 64, _atlas, "laser_muzzle_sheet"),
	]
	_ride_saucer = _atlas.frames_of("saucer_idle_sheet")
	_ride_mech = _atlas.frames_of("jeep_drive_sheet")
	_enemy_frames = [
		_atlas.frames_of("farmer_walk_sheet"),
		_atlas.frames_of("cop_walk_sheet"),
		_atlas.frames_of("soldier_walk_sheet"),
		_atlas.frames_of("tractor_drive_sheet"),
		_atlas.frames_of("patrolcar_drive_sheet"),
		_atlas.frames_of("jeep_drive_sheet"),
		_atlas.frames_of("tank_drive_sheet"),
		_atlas.frames_of("helicopter_boss_sheet"),
	]
	_body = Sprite2D.new()
	_body.z_index = 5
	_body.scale = Vector2(1.15, 1.15)
	add_child(_body)
	_gun_spr = Sprite2D.new()
	_gun_spr.z_index = 6
	_gun_spr.scale = Vector2(0.8, 0.8)
	add_child(_gun_spr)
	_ride = Sprite2D.new()
	_ride.z_index = 5
	_ride.visible = false
	add_child(_ride)
	_beam = Sprite2D.new()
	_beam.z_index = 4
	_beam.visible = false
	_beam.texture = _atlas.tex("laser_beam_tile")
	add_child(_beam)
	_shadow = Sprite2D.new()
	_shadow.texture = _atlas.tex("saucer_shadow")
	_shadow.z_index = 1
	_shadow.scale = Vector2(0.35, 0.35)
	add_child(_shadow)
	for n in 8:
		var prop := Sprite2D.new()
		prop.z_index = -5
		prop.texture = _atlas.tex("tiles_town_sheet", n % 8) if n > 3 else _atlas.tex("tiles_farm_sheet", 4 + (n % 3))
		prop.position = Vector2(80.0 + float(n) * 110.0, 40.0 if n % 2 == 0 else 500.0)
		prop.scale = Vector2(0.8, 0.8)
		add_child(prop)
	_load_v2()


func _load_v2() -> void:
	_v2 = _Atlas.new()
	if not _v2.load_atlas(
		"res://assets/minigames/saucer/v2/atlas_saucer_v2.png",
		"res://assets/minigames/saucer/v2/atlas_saucer_v2.json"
	):
		_v2 = null
		return
	if _v2.count("player_idle_sheet") < 32:
		_v2 = null
		return
	_use_v2 = true
	_aim_mode = "rotate"
	_body_idle = _v2.frames_of("player_idle_sheet")
	_body_run = _v2.frames_of("player_run_sheet")
	_body_hurt = _v2.frames_of("player_hurt_sheet")
	_body_death = _v2.frames_of("player_death_sheet")
	_gun_frames = [
		[_v2.tex("gun_ray_blaster")],
		[_v2.tex("gun_plasma_shotgun")],
		[_v2.tex("gun_disintegrator_beam")],
	]
	_orb_s = _v2.frames_of("xp_orb_s_sheet")
	_orb_m = _v2.frames_of("xp_orb_m_sheet")
	_orb_l = _v2.frames_of("xp_orb_l_sheet")
	_pick_frames = [
		_v2.frames_of("pickup_saucer_ground_sheet"),
		_v2.frames_of("pickup_beacon_ground_sheet"),
		_v2.frames_of("pickup_mech_ground_sheet"),
		_v2.frames_of("pickup_rapidfire_ground_sheet"),
	]
	_ride_saucer = _v2.frames_of("pickup_saucer_inuse_sheet")
	_ride_mech = _v2.frames_of("pickup_mech_walk_sheet")
	_shield_frames = _v2.frames_of("pickup_saucer_shield_sheet")
	_aura_frames = _v2.frames_of("pickup_rapidfire_aura_sheet")
	_vortex_frames = _v2.frames_of("pickup_beacon_vortex_sheet")
	_muzzle_frames = [
		_v2.frames_of("muzzle_flash_ray_sheet"),
		_v2.frames_of("muzzle_flash_plasma_sheet"),
		_v2.frames_of("muzzle_flash_beam_sheet"),
	]
	_body.scale = Vector2.ONE
	_gun_mount = Node2D.new()
	_gun_mount.name = "GunMount"
	_gun_mount.z_index = 6
	add_child(_gun_mount)
	if _gun_spr.get_parent():
		_gun_spr.get_parent().remove_child(_gun_spr)
	_gun_mount.add_child(_gun_spr)
	_gun_spr.centered = false
	_gun_spr.scale = Vector2.ONE
	_muzzle = Sprite2D.new()
	_muzzle.centered = false
	_muzzle.z_index = 1
	_muzzle.visible = false
	_gun_mount.add_child(_muzzle)
	_shield = Sprite2D.new()
	_shield.z_index = 7
	_shield.visible = false
	add_child(_shield)
	_aura = Sprite2D.new()
	_aura.z_index = 3
	_aura.visible = false
	add_child(_aura)
	_vortex = Sprite2D.new()
	_vortex.z_index = 1
	_vortex.visible = false
	add_child(_vortex)
	_banner = Sprite2D.new()
	_banner.z_index = 12
	_banner.visible = false
	add_child(_banner)
	if _beam != null:
		_beam.texture = _v2.tex("beam_disintegrator_tile_sheet")
		_beam.centered = false
		_beam.offset = Vector2(0, -16)


func _tex_file(file_name: String) -> Texture2D:
	var path := "res://assets/minigames/saucer/" + file_name
	if not FileAccess.file_exists(path):
		return null
	var res: Resource = load(path)
	if res is Texture2D:
		return res as Texture2D
	return null


func _alloc_pools() -> void:
	_en_on.resize(EN)
	_en_kind.resize(EN)
	_en_frame.resize(EN)
	_en_free.resize(EN)
	_en_hp.resize(EN)
	_en_max.resize(EN)
	_en_x.resize(EN)
	_en_y.resize(EN)
	_en_cd.resize(EN)
	_en_slow.resize(EN)
	_en_anim.resize(EN)
	_en_spr.resize(EN)
	_en_free_n = EN
	for i in EN:
		var spr := Sprite2D.new()
		spr.visible = false
		spr.z_index = 3
		add_child(spr)
		_en_spr[i] = spr
		_en_free[i] = EN - 1 - i
	_pr_on.resize(PROJ)
	_pr_team.resize(PROJ)
	_pr_x.resize(PROJ)
	_pr_y.resize(PROJ)
	_pr_vx.resize(PROJ)
	_pr_vy.resize(PROJ)
	_pr_life.resize(PROJ)
	_pr_dmg.resize(PROJ)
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
	_orb_on.resize(ORB)
	_orb_x.resize(ORB)
	_orb_y.resize(ORB)
	_orb_vx.resize(ORB)
	_orb_vy.resize(ORB)
	_orb_val.resize(ORB)
	_orb_free.resize(ORB)
	_orb_spr.resize(ORB)
	_orb_free_n = ORB
	for i in ORB:
		var spr := Sprite2D.new()
		spr.visible = false
		spr.z_index = 2
		add_child(spr)
		_orb_spr[i] = spr
		_orb_free[i] = ORB - 1 - i
	_pk_on.resize(PICK)
	_pk_type.resize(PICK)
	_pk_x.resize(PICK)
	_pk_y.resize(PICK)
	_pk_life.resize(PICK)
	_pk_free.resize(PICK)
	_pk_spr.resize(PICK)
	_pk_free_n = PICK
	for i in PICK:
		var spr := Sprite2D.new()
		spr.visible = false
		spr.z_index = 2
		add_child(spr)
		_pk_spr[i] = spr
		_pk_free[i] = PICK - 1 - i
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


func _play(stream_name: String, jitter: bool, volume_db: float) -> void:
	if _sfx != null and _sfx.has_method("play"):
		_sfx.play(stream_name, jitter, volume_db)


func _play_indexed(prefix: String, count: int, volume_db: float) -> void:
	if _sfx != null and _sfx.has_method("play_indexed"):
		_sfx.play_indexed(prefix, count, volume_db)


func _toast(text: String) -> void:
	if SecondDisplay != null and SecondDisplay.has_method("toast"):
		SecondDisplay.toast(text)
