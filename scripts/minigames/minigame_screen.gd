extends Control
## Second-monitor shell: game picker, the three games, call strip, and the upgrade column.

const _Slicer = preload("res://scripts/minigames/slicer_game.gd")
const _Saucer = preload("res://scripts/minigames/saucer_game.gd")
const _Td = preload("res://scripts/minigames/td_game.gd")
const _Sfx = preload("res://scripts/minigames/sfx_bank.gd")

const BG := Color("10161e")
const PANEL := Color("1e2834")
const EDGE := Color("2a3848")
const ACCENT := Color("3dba9c")
const AMBER := Color("e0a030")
const DANGER := Color("d94c4c")
const TEXT := Color("e6edf2")
const MUTED := Color("8a9ba8")

var active: String = ""
var focused: bool = false
var slicer
var saucer
var td

var _sfx
var _vp: SubViewport
var _vpc: SubViewportContainer
var _slot: Control
var _catcher: Control
var _side: VBoxContainer
var _picker: Control
var _cards: Control
var _title: Label
var _detail: Label
var _auto: Button
var _hint: Label
var _strip_bg: ColorRect
var _strip_caller: Label
var _strip_phase: Label
var _strip_bar: ProgressBar
var _strip_stress: Label
var _flash: float = 0.0
var _hud_tick: float = 0.0
var _drag_from := Vector2.ZERO
var _dragging: bool = false
var _sop_panel: Control
var _sop: RichTextLabel
var _hp: ProgressBar
var _xp: ProgressBar
var _stat: Label
var _shop_buttons: Array = []
var _wave_btn: Button
var _drop_btn: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_build()
	_boot()
	if SecondDisplay != null and SecondDisplay.has_signal("strip_changed"):
		SecondDisplay.strip_changed.connect(_refresh_strip)
	_refresh_strip()
	_show_picker()


func set_focused(on: bool) -> void:
	focused = on
	if slicer:
		slicer.set_focused(on)
	if saucer:
		saucer.set_focused(on)
	if td:
		td.set_focused(on)


func set_rendering(on: bool) -> void:
	if _vp == null:
		return
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED


func show_game(id: String) -> void:
	active = id
	_picker.visible = false
	_catcher.mouse_filter = Control.MOUSE_FILTER_STOP
	_side.visible = true
	slicer.visible = id == "slicer"
	saucer.visible = id == "saucer"
	td.visible = id == "td"
	slicer.set_process(id == "slicer")
	saucer.set_process(id == "saucer")
	td.set_process(id == "td")
	if _sfx:
		_sfx.set_loop("", false)
		if id == "slicer":
			_sfx.start_bed("bed_calm_loop")
		else:
			_sfx.stop_bed()
	_auto.visible = id == "slicer" or id == "saucer"
	if id == "slicer":
		_title.text = "Auto Slicer  ·  Low"
		_hint.text = "Drag to slice. Auto keeps dripping while you take calls. Nothing here can raise stress."
	elif id == "saucer":
		_title.text = "Saucer Rampage  ·  Medium"
		_hint.text = "WASD moves, mouse aims. The gun fires itself. Auto kites and shoots, worse than you do."
	else:
		_title.text = "Tower Defense IT  ·  High"
		_hint.text = "Place towers, or call the next wave early. It keeps running during a call. A breach costs stress."
		td.on_selected()
	_sync_auto_button()
	_rebuild_side()
	_sync_cards()


func _show_picker() -> void:
	active = ""
	if slicer:
		slicer.set_process(false)
		slicer.visible = false
	if saucer:
		saucer.set_process(false)
		saucer.visible = false
	if td:
		td.set_process(false)
		td.visible = false
	if _sfx:
		_sfx.stop_bed()
		_sfx.set_loop("", false)
	_picker.visible = true
	_catcher.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_side.visible = false
	_cards.visible = false
	_auto.visible = false
	_title.text = "Second monitor"
	_detail.text = "Pick a game. It keeps running when you go back to the desk."
	_hint.text = "Low drips stress. Medium can bite if the run ends. High needs you watching the path."


func _process(delta: float) -> void:
	_flash += delta
	if _strip_bg != null and SecondDisplay != null and SecondDisplay.strip_ringing:
		var pulse := 0.35 + 0.65 * absf(sin(_flash * 7.0))
		_strip_bg.color = Color(0.75, 0.28, 0.16, pulse)
	elif _strip_bg != null and not (_strip_bg.color.is_equal_approx(Color("121820"))):
		_strip_bg.color = Color("121820")
	var typing := false
	var owner := get_viewport().gui_get_focus_owner()
	if owner is LineEdit:
		typing = true
	if focused and active == "saucer" and saucer != null and not typing:
		var kx := 0.0
		var ky := 0.0
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
			kx -= 1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
			kx += 1.0
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
			ky -= 1.0
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
			ky += 1.0
		saucer.set_drive(kx, ky)
	elif saucer != null:
		saucer.set_drive(0.0, 0.0)
	_hud_tick += delta
	if _hud_tick >= 0.2:
		_hud_tick = 0.0
		_pull_hud()
	_layout()


func _unhandled_input(event: InputEvent) -> void:
	if not focused or not (event is InputEventKey):
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	if active == "td" and (key.keycode == KEY_N or key.physical_keycode == KEY_N):
		if td:
			td.call_wave_early()
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_layout()


func _boot() -> void:
	_sfx = _Sfx.new()
	_sfx.name = "Sfx"
	add_child(_sfx)
	_sfx.load_ogg_dir("res://assets/minigames/autoslicer/audio/ogg")
	_sfx.load_ogg_dir("res://assets/minigames/saucer/audio/ogg")
	_sfx.load_ogg_dir("res://assets/minigames/saucer/v2/audio/ogg")
	_sfx.ensure_players(12)
	slicer = _Slicer.new()
	saucer = _Saucer.new()
	td = _Td.new()
	_vp.add_child(slicer)
	_vp.add_child(saucer)
	_vp.add_child(td)
	slicer.boot(_sfx)
	saucer.boot(_sfx)
	td.boot(_sfx)
	slicer.meta_changed.connect(_rebuild_side)
	saucer.meta_changed.connect(_rebuild_side)
	saucer.mode_changed.connect(_on_saucer_mode)
	td.meta_changed.connect(_rebuild_side)


func _on_saucer_mode(_mode_id: int) -> void:
	if active != "saucer":
		return
	_sync_cards()
	_pull_hud()


func _build() -> void:
	var bg := ColorRect.new()
	bg.color = BG
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	add_child(margin)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	margin.add_child(col)
	col.add_child(_build_strip())
	col.add_child(_build_header())
	var row := HBoxContainer.new()
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 8)
	col.add_child(row)
	_slot = Control.new()
	_slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_slot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(_slot)
	_vpc = SubViewportContainer.new()
	_vpc.stretch = true
	_vpc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_slot.add_child(_vpc)
	_vp = SubViewport.new()
	_vp.size = Vector2i(960, 540)
	_vp.disable_3d = true
	_vp.transparent_bg = false
	_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vpc.add_child(_vp)
	_catcher = Control.new()
	_catcher.mouse_filter = Control.MOUSE_FILTER_STOP
	_catcher.gui_input.connect(_on_pointer)
	_slot.add_child(_catcher)
	_picker = _build_picker()
	_slot.add_child(_picker)
	_cards = _build_cards()
	_slot.add_child(_cards)
	var side_scroll := ScrollContainer.new()
	side_scroll.custom_minimum_size = Vector2(248, 0)
	side_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(side_scroll)
	_side = VBoxContainer.new()
	_side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_side.add_theme_constant_override("separation", 6)
	side_scroll.add_child(_side)
	_hint = Label.new()
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint.add_theme_font_size_override("font_size", 12)
	_hint.add_theme_color_override("font_color", MUTED)
	col.add_child(_hint)
	_sop_panel = _build_sop()
	add_child(_sop_panel)


func _build_strip() -> Control:
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(0, 36)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("121820")
	sb.set_corner_radius_all(4)
	sb.set_border_width_all(1)
	sb.border_color = EDGE
	panel.add_theme_stylebox_override("panel", sb)
	_strip_bg = ColorRect.new()
	_strip_bg.color = Color("121820")
	_strip_bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_strip_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(_strip_bg)
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_top", 4)
	margin.add_theme_constant_override("margin_bottom", 4)
	panel.add_child(margin)
	margin.add_child(box)
	_strip_caller = _mini_label("No caller", TEXT, 13)
	_strip_caller.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(_strip_caller)
	_strip_phase = _mini_label("IDLE", AMBER, 12)
	box.add_child(_strip_phase)
	_strip_bar = ProgressBar.new()
	_strip_bar.min_value = 0
	_strip_bar.max_value = 100
	_strip_bar.value = 100
	_strip_bar.show_percentage = false
	_strip_bar.custom_minimum_size = Vector2(120, 10)
	box.add_child(_strip_bar)
	_strip_stress = _mini_label("Stress 0", MUTED, 12)
	box.add_child(_strip_stress)
	return panel


func _build_header() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	titles.add_theme_constant_override("separation", 0)
	_title = _mini_label("Second monitor", ACCENT, 18)
	titles.add_child(_title)
	_detail = _mini_label("", MUTED, 12)
	titles.add_child(_detail)
	row.add_child(titles)
	_auto = Button.new()
	_auto.text = "Auto: On"
	_auto.visible = false
	_style_button(_auto, false)
	_auto.pressed.connect(_toggle_auto)
	row.add_child(_auto)
	var sop := Button.new()
	sop.text = "SOP"
	_style_button(sop, false)
	sop.pressed.connect(_toggle_sop)
	row.add_child(sop)
	var games := Button.new()
	games.text = "Games"
	_style_button(games, false)
	games.pressed.connect(_show_picker)
	row.add_child(games)
	var full := Button.new()
	full.text = "Fullscreen"
	_style_button(full, false)
	full.pressed.connect(func() -> void:
		if SecondDisplay != null and SecondDisplay.has_method("toggle_fullscreen"):
			SecondDisplay.toggle_fullscreen()
	)
	row.add_child(full)
	return row


func _build_picker() -> Control:
	var box := VBoxContainer.new()
	box.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 10)
	var head := _mini_label("Choose a stress valve", TEXT, 20)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(head)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	row.add_child(_picker_card("LOW", "Auto Slicer", "Fruit, no penalty. Auto-slice drips stress off while you work the phones.", ACCENT, "slicer"))
	row.add_child(_picker_card("MEDIUM", "Saucer Rampage", "Top-down waves. Kills ease stress. Dying puts a little back.", AMBER, "saucer"))
	row.add_child(_picker_card("HIGH", "Tower Defense IT", "No autopilot. Call the wave early for a big drop. A breach hurts.", DANGER, "td"))
	return box


func _picker_card(risk: String, title: String, blurb: String, color: Color, id: String) -> Control:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(210, 180)
	btn.text = "%s\n%s\n\n%s" % [risk, title, blurb]
	btn.add_theme_font_size_override("font_size", 14)
	btn.add_theme_color_override("font_color", TEXT)
	var normal := StyleBoxFlat.new()
	normal.bg_color = PANEL
	normal.set_border_width_all(2)
	normal.border_color = color
	normal.set_corner_radius_all(8)
	normal.content_margin_left = 12
	normal.content_margin_right = 12
	normal.content_margin_top = 12
	normal.content_margin_bottom = 12
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(color.r, color.g, color.b, 0.18)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", hover)
	btn.pressed.connect(func() -> void: show_game(id))
	return btn


func _build_cards() -> Control:
	var layer := CenterContainer.new()
	layer.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	layer.visible = false
	layer.mouse_filter = Control.MOUSE_FILTER_STOP
	var row := HBoxContainer.new()
	row.name = "Row"
	row.add_theme_constant_override("separation", 8)
	layer.add_child(row)
	return layer


func _build_sop() -> Control:
	var panel := PanelContainer.new()
	panel.visible = false
	panel.set_anchors_preset(PRESET_BOTTOM_WIDE)
	panel.anchor_left = 0.08
	panel.anchor_right = 0.7
	panel.offset_top = -220.0
	panel.offset_bottom = -36.0
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(PANEL.r, PANEL.g, PANEL.b, 0.94)
	sb.set_border_width_all(1)
	sb.border_color = ACCENT
	sb.set_corner_radius_all(6)
	panel.add_theme_stylebox_override("panel", sb)
	_sop = RichTextLabel.new()
	_sop.bbcode_enabled = true
	_sop.fit_content = false
	_sop.scroll_active = true
	_sop.custom_minimum_size = Vector2(0, 180)
	_sop.add_theme_color_override("default_color", TEXT)
	panel.add_child(_sop)
	return panel


func _rebuild_side() -> void:
	if _side == null:
		return
	for child in _side.get_children():
		child.queue_free()
	_shop_buttons.clear()
	_hp = null
	_xp = null
	_stat = null
	_wave_btn = null
	_drop_btn = null
	if active == "slicer":
		_build_slicer_side()
	elif active == "saucer":
		_build_saucer_side()
	elif active == "td":
		_build_td_side()
	_pull_hud()


func _build_slicer_side() -> void:
	_side.add_child(_mini_label("Upgrades", ACCENT, 14))
	_stat = _mini_label("Points 0", TEXT, 13)
	_side.add_child(_stat)
	_add_shop("Slice speed", "speed", "Faster tosses.")
	_add_shop("Multi-slice", "multi", "One swipe catches more.")
	_add_shop("Auto slicer", "auto", "The blade sweeps faster.")
	_add_shop("Juice", "juice", "More points and relief per cut.")


func _add_shop(title: String, stat: String, blurb: String) -> void:
	var btn := Button.new()
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.custom_minimum_size = Vector2(220, 52)
	_style_button(btn, false)
	btn.set_meta("stat", stat)
	btn.pressed.connect(func() -> void:
		if slicer:
			slicer.buy(stat)
	)
	_side.add_child(btn)
	_shop_buttons.append(btn)
	btn.set_meta("title", title)
	btn.set_meta("blurb", blurb)


func _build_saucer_side() -> void:
	_side.add_child(_mini_label("This run", ACCENT, 14))
	_hp = _bar()
	_side.add_child(_hp)
	_xp = _bar()
	_side.add_child(_xp)
	_stat = _mini_label("", TEXT, 12)
	_stat.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_side.add_child(_stat)
	_drop_btn = Button.new()
	_drop_btn.text = "Drop in"
	_style_button(_drop_btn, true)
	_drop_btn.pressed.connect(func() -> void:
		if saucer:
			saucer.paused = false
			saucer.start_run()
	)
	_side.add_child(_drop_btn)
	_side.add_child(_mini_label("Armory  ·  long-term XP", AMBER, 13))
	for i in 4:
		var index := i
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_style_button(btn, false)
		btn.pressed.connect(func() -> void:
			if saucer:
				saucer.buy_shared(index)
		)
		btn.set_meta("shared", index)
		_side.add_child(btn)
		_shop_buttons.append(btn)
	for g in 3:
		var gun_i := g
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_style_button(btn, gun_i == saucer.gun)
		btn.pressed.connect(func() -> void:
			if saucer:
				saucer.unlock_or_select(gun_i)
		)
		btn.set_meta("gun", gun_i)
		_side.add_child(btn)
		_shop_buttons.append(btn)
		if saucer.gun_unlocked(gun_i):
			for n in 4:
				var node_i := n
				var node := Button.new()
				node.alignment = HORIZONTAL_ALIGNMENT_LEFT
				_style_button(node, false)
				node.pressed.connect(func() -> void:
					if saucer:
						saucer.buy_node(gun_i, node_i)
				)
				node.set_meta("node_g", gun_i)
				node.set_meta("node_n", node_i)
				_side.add_child(node)
				_shop_buttons.append(node)


func _build_td_side() -> void:
	_side.add_child(_mini_label("Server room", ACCENT, 14))
	_stat = _mini_label("", TEXT, 12)
	_stat.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_side.add_child(_stat)
	_wave_btn = Button.new()
	_wave_btn.text = "Call wave"
	_style_button(_wave_btn, true)
	_wave_btn.pressed.connect(func() -> void:
		if td:
			td.call_wave_early()
	)
	_side.add_child(_wave_btn)
	var speed := Button.new()
	speed.text = "2x speed" if not td.fast else "2x speed: on"
	_style_button(speed, td.fast)
	speed.pressed.connect(func() -> void:
		if td:
			td.set_fast(not td.fast)
			_rebuild_side()
	)
	_side.add_child(speed)
	var names := ["Firewall", "Antivirus", "Sysadmin", "Patch cannon"]
	for i in 4:
		var index := i
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_style_button(btn, index == td.selected_tower)
		btn.pressed.connect(func() -> void:
			if td:
				td.select_type(index)
				_rebuild_side()
		)
		btn.text = "%s  ·  %d bytes" % [names[i], td.tower_cost(index)]
		_side.add_child(btn)
	_side.add_child(_mini_label("Lab upgrades", AMBER, 13))
	var meta_names := ["Damage", "Range", "Bytes"]
	for i in 3:
		var index := i
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		_style_button(btn, false)
		btn.set_meta("meta", index)
		btn.pressed.connect(func() -> void:
			if td:
				td.buy_meta(index)
		)
		_side.add_child(btn)
		_shop_buttons.append(btn)


func _pull_hud() -> void:
	if active == "slicer" and slicer:
		if _stat:
			_stat.text = "Points %d" % slicer.points
		for btn in _shop_buttons:
			if not is_instance_valid(btn):
				continue
			var stat := str(btn.get_meta("stat", ""))
			if stat == "":
				continue
			var cost: int = slicer.cost_of(stat)
			var lvl: int = slicer.level(stat)
			var price := "MAX" if cost < 0 else "%d pts" % cost
			btn.text = "%s  %d\n%s · %s" % [str(btn.get_meta("title")), lvl, str(btn.get_meta("blurb")), price]
		_detail.text = "Combo builds when cuts land close together. Manual cuts pay a little more."
	elif active == "saucer" and saucer:
		if _hp:
			_hp.max_value = maxf(saucer.hp_max, 1.0)
			_hp.value = saucer.hp
		if _xp:
			_xp.max_value = maxf(float(saucer.xp_need), 1.0)
			_xp.value = float(saucer.xp_bar)
		if _stat:
			_stat.text = "Lv %d   HP %d   Wave %d\n%s\nMeta XP %d   last run +%d" % [
				saucer.run_level, int(saucer.hp), saucer.wave_number, saucer.gun_title(), saucer.meta_xp(), saucer.last_gain
			]
		_detail.text = _saucer_detail()
		if _drop_btn:
			var running: bool = (
				saucer.mode == saucer.MODE_RUN
				or saucer.mode == saucer.MODE_BREAK
				or saucer.mode == saucer.MODE_CARDS
			)
			_drop_btn.disabled = running
			_drop_btn.text = "In the field" if running else "Drop in"
		for btn in _shop_buttons:
			if not is_instance_valid(btn):
				continue
			if btn.has_meta("shared"):
				var index := int(btn.get_meta("shared"))
				var cost: int = saucer.shared_cost(index)
				var price := "MAX" if cost < 0 else "%d XP" % cost
				btn.text = "%s %d  ·  %s" % [saucer.shared_name(index), saucer.shared_rank(index), price]
			elif btn.has_meta("gun"):
				var g := int(btn.get_meta("gun"))
				if saucer.gun_unlocked(g):
					btn.text = saucer.GUN_NAME[g] if g == saucer.gun else "Use %s" % saucer.GUN_NAME[g]
				else:
					btn.text = "Unlock %s · %d XP" % [saucer.GUN_NAME[g], saucer.unlock_cost(g)]
			elif btn.has_meta("node_g"):
				var g2 := int(btn.get_meta("node_g"))
				var n := int(btn.get_meta("node_n"))
				var cost2: int = saucer.node_cost(g2, n)
				var price2 := "MAX" if cost2 < 0 else "%d XP" % cost2
				btn.text = "  %s %d · %s" % [saucer.node_name(g2, n), saucer.node_rank(g2, n), price2]
	elif active == "td" and td:
		if _stat:
			var phase := "Build %.0fs" % maxf(td.build_left, 0.0) if td.in_build else "Wave live"
			_stat.text = "Lives %d\nWave %d  ·  %s\nBytes %d" % [td.lives, td.wave_number, phase, td.bytes]
		if _wave_btn:
			_wave_btn.disabled = not td.in_build
			_wave_btn.text = "Call wave early" if td.in_build else "Wave in progress"
		for btn in _shop_buttons:
			if not is_instance_valid(btn) or not btn.has_meta("meta"):
				continue
			var index := int(btn.get_meta("meta"))
			var names := ["Damage", "Range", "Bytes"]
			var cost: int = td.meta_cost(index)
			var price := "MAX" if cost < 0 else "%d bytes" % cost
			btn.text = "%s %d · %s" % [names[index], td.meta_rank(index), price]
		_detail.text = "Click a tile to build. Click a tower to upgrade it, or again at level 3 to sell."


func _saucer_detail() -> String:
	if saucer.mode == saucer.MODE_CARDS:
		return "Level up. Pick one. It lasts this run only."
	if saucer.mode == saucer.MODE_DEAD:
		return "Down. Long-term XP is banked. Drop in to run it again."
	if saucer.mode == saucer.MODE_WIN:
		return "The helicopter is scrap. Meta XP banked."
	if saucer.mode == saucer.MODE_BREAK:
		return "Wave clear. The next one is already walking in."
	return "Walk over XP. Fill the bar to level. Pickups are the saucer, beacon, mech, and rapid fire."


func _sync_cards() -> void:
	if _cards == null or saucer == null:
		return
	var row := _cards.get_node_or_null("Row") as HBoxContainer
	if row == null:
		return
	for child in row.get_children():
		child.queue_free()
	var show: bool = active == "saucer" and saucer.mode == saucer.MODE_CARDS
	_cards.visible = show
	if not show:
		return
	for s in 3:
		var slot := s
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(180, 150)
		btn.text = "%s\n\n%s" % [saucer.card_title(slot), saucer.card_blurb(slot)]
		var icon: Texture2D = saucer.card_icon(slot)
		if icon != null:
			btn.icon = icon
		_style_button(btn, true)
		btn.pressed.connect(func() -> void: saucer.choose_card(slot))
		row.add_child(btn)


func _sync_auto_button() -> void:
	if _auto == null:
		return
	var on := false
	if active == "slicer" and slicer:
		on = slicer.autoplay
	elif active == "saucer" and saucer:
		on = saucer.autoplay
	_auto.text = "Auto: On" if on else "Auto: Off"


func _toggle_auto() -> void:
	if active == "slicer" and slicer:
		slicer.set_autoplay(not slicer.autoplay)
	elif active == "saucer" and saucer:
		saucer.set_autoplay(not saucer.autoplay)
	_sync_auto_button()
	if _sfx:
		_sfx.play("ui_click", false, -4.0)


func _toggle_sop() -> void:
	_sop_panel.visible = not _sop_panel.visible
	if _sop_panel.visible and SecondDisplay != null:
		var text := ""
		if SecondDisplay.has_method("sop_text"):
			text = str(SecondDisplay.sop_text())
		if text == "":
			text = "[color=#8a9ba8]The SOP shows up here once a call is open.[/color]"
		_sop.text = text


func _refresh_strip() -> void:
	if _strip_caller == null or SecondDisplay == null:
		return
	_strip_caller.text = SecondDisplay.strip_caller
	_strip_phase.text = SecondDisplay.strip_phase
	if _strip_bar:
		_strip_bar.value = clampf(SecondDisplay.strip_patience, 0.0, 1.0) * 100.0
	if _strip_stress:
		_strip_stress.text = "Stress %d" % int(SecondDisplay.strip_stress)


func _on_pointer(event: InputEvent) -> void:
	if not (event is InputEventMouse) or _catcher == null:
		return
	var world := _to_world(event.position)
	if active == "slicer" and slicer:
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				_dragging = true
				_drag_from = world
				slicer.pointer_down(world)
			else:
				_dragging = false
				slicer.pointer_up()
		elif event is InputEventMouseMotion and _dragging and (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0:
			slicer.pointer_drag(_drag_from, world)
			_drag_from = world
	elif active == "saucer" and saucer:
		var down := false
		if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
			down = event.pressed
		elif event is InputEventMouseMotion:
			down = (event.button_mask & MOUSE_BUTTON_MASK_LEFT) != 0
		saucer.set_cursor(world, down)
	elif active == "td" and td:
		if event is InputEventMouseMotion:
			td.hover(world)
		elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			td.click(world)


func _to_world(local: Vector2) -> Vector2:
	var sz := _catcher.size
	if sz.x < 2.0 or sz.y < 2.0:
		return Vector2.ZERO
	return Vector2(local.x / sz.x * 960.0, local.y / sz.y * 540.0)


func _layout() -> void:
	if _slot == null or _vpc == null or _catcher == null:
		return
	var slot := _slot.size
	if slot.x < 8.0 or slot.y < 8.0:
		return
	var aspect := 960.0 / 540.0
	var w := slot.x
	var h := w / aspect
	if h > slot.y:
		h = slot.y
		w = h * aspect
	var pos := Vector2((slot.x - w) * 0.5, (slot.y - h) * 0.5)
	_vpc.position = pos
	_vpc.size = Vector2(w, h)
	_catcher.position = pos
	_catcher.size = Vector2(w, h)


func _bar() -> ProgressBar:
	var bar := ProgressBar.new()
	bar.min_value = 0
	bar.max_value = 100
	bar.value = 100
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 12)
	return bar


func _mini_label(text: String, color: Color, size: int) -> Label:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	return label


func _style_button(btn: Button, accent: bool) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = PANEL
	normal.set_border_width_all(1)
	normal.border_color = ACCENT if accent else EDGE
	normal.set_corner_radius_all(4)
	normal.content_margin_left = 8
	normal.content_margin_right = 8
	normal.content_margin_top = 6
	normal.content_margin_bottom = 6
	var hover := normal.duplicate() as StyleBoxFlat
	hover.border_color = ACCENT
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", hover)
	btn.add_theme_stylebox_override("disabled", normal)
	btn.add_theme_color_override("font_color", TEXT)
	btn.add_theme_font_size_override("font_size", 12)
