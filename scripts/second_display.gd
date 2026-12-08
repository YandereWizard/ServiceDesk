extends Node
## Second monitor: three stress games, either their own OS window or a slide-in page.
## The hold sorter stays on the desk. SOP is a drawer on the game screen.

signal hold_surface_lost
signal strip_changed
signal layout_changed

const WIN_SIZE := Vector2i(1100, 680)
const OFFSET_SAME_SCREEN := Vector2i(48, 48)

const BG := Color("10161e")
const PANEL := Color("1e2834")
const EDGE := Color("2a3848")
const ACCENT := Color("3dba9c")
const AMBER := Color("e0a030")
const TEXT := Color("e6edf2")
const MUTED := Color("8a9ba8")

const _Screen = preload("res://scripts/minigames/minigame_screen.gd")

var screen
var strip_caller: String = "No caller"
var strip_phase: String = "IDLE"
var strip_patience: float = 1.0
var strip_ringing: bool = false
## While a desk prompt is waiting, Tab focuses that field instead of switching screens.
var reserve_tab: bool = false
var strip_stress: float = 0.0
var fallback_message: String = ""
var force_window: bool = false
var fallback_enabled: bool = true
var suppress_prompt: bool = false

var _window: Window
var _window_root: Control
var _host_layer: CanvasLayer
var _host: Control
var _tab_layer: CanvasLayer
var _tab_desk: Button
var _tab_games: Button
var _toast_label: Label
var _toast_left: float = 0.0
var _prompt: Control
var _prompt_open: bool = false
var _view: String = "desk"
var _ui_blocking: bool = false
var _tween: Tween
var _unplug: float = 0.0
var _built: bool = false
var _sop_text: String = ""
var _ctx_ticket_id: String = "—"
var _ctx_caller: String = "—"
var _ctx_subject: String = "—"
var _ctx_phase: String = "IDLE"
var _ctx_dept: String = ""


func _ready() -> void:
	UserSettings.settings_changed.connect(_on_settings_changed)
	_build_shell()
	var vp := get_viewport()
	if vp != null and not vp.size_changed.is_connected(_on_viewport_resized):
		vp.size_changed.connect(_on_viewport_resized)
	call_deferred("_boot")


func _process(delta: float) -> void:
	if _toast_left > 0.0:
		_toast_left -= delta
		if _toast_left <= 0.0 and _toast_label:
			_toast_label.visible = false
	if screen:
		screen.set_focused(_game_focused())
	if DisplayServer.get_name() == "headless" or not fallback_enabled or force_window:
		return
	if not UserSettings.monitor_prompted:
		return
	_unplug += delta
	if _unplug < 1.0:
		return
	_unplug = 0.0
	if UserSettings.monitor_mode == "dual" and DisplayServer.get_screen_count() < 2:
		evaluate_screen_count(DisplayServer.get_screen_count())


func _exit_tree() -> void:
	_hide_window()


func update_call_context(
	ticket_id: String,
	caller: String,
	subject: String,
	phase: String,
	department: String = "",
	sop: String = ""
) -> void:
	_ctx_ticket_id = ticket_id if ticket_id != "" else "—"
	_ctx_caller = caller if caller != "" else "—"
	_ctx_subject = subject if subject != "" else "—"
	_ctx_phase = phase if phase != "" else "IDLE"
	_ctx_dept = department
	if sop != "":
		_sop_text = sop
	if strip_caller == "No caller" or strip_caller == "—":
		push_strip(_ctx_caller, _ctx_phase, strip_patience, strip_ringing, strip_stress)


func clear_call_context() -> void:
	_ctx_ticket_id = "—"
	_ctx_caller = "—"
	_ctx_subject = "—"
	_ctx_phase = "IDLE"
	_ctx_dept = ""
	_sop_text = ""
	detach_hold()
	push_strip("No caller", "IDLE", 1.0, false, GameState.stress)


func hold_available() -> bool:
	return false


func attach_hold(_node: Control) -> bool:
	return false


func detach_hold() -> void:
	pass


func sop_text() -> String:
	if _sop_text != "":
		return _sop_text
	var dept := (" · %s" % _ctx_dept) if _ctx_dept != "" else ""
	if _ctx_ticket_id == "—" and _ctx_caller == "—":
		return ""
	return "[b]%s[/b]\n%s%s\n%s\n[color=#8a9ba8]%s[/color]" % [
		_ctx_ticket_id, _ctx_caller, dept, _ctx_subject, _ctx_phase
	]


func push_strip(caller: String, phase: String, patience: float, ringing: bool, stress: float) -> void:
	strip_caller = caller if caller != "" else "No caller"
	strip_phase = phase if phase != "" else "IDLE"
	strip_patience = clampf(patience, 0.0, 1.0)
	strip_ringing = ringing
	strip_stress = stress
	strip_changed.emit()


func toast(text: String) -> void:
	fallback_message = text
	if _toast_label == null:
		return
	_toast_label.text = text
	_toast_label.visible = true
	_toast_left = 3.4


func set_ui_blocking(on: bool) -> void:
	_ui_blocking = on


func desk_is_split() -> bool:
	if UserSettings.monitor_mode == "dual":
		return false
	if not UserSettings.monitor_prompted or not UserSettings.monitor_split:
		return false
	return _viewport_width() >= 1500.0


func toggle_view() -> void:
	if UserSettings.monitor_mode == "dual" and _window != null and is_instance_valid(_window) and _window.visible:
		toast("Games are on the other display.")
		return
	_view = "desk" if _view == "monitor" else "monitor"
	_layout_single(true)
	layout_changed.emit()


func show_monitor() -> void:
	_view = "monitor"
	_layout_single(false)
	layout_changed.emit()


func show_desk() -> void:
	_view = "desk"
	_layout_single(false)
	layout_changed.emit()


func toggle_mode() -> void:
	if UserSettings.monitor_mode == "dual":
		UserSettings.set_monitor_mode("single")
	else:
		UserSettings.set_monitor_mode("dual")


func toggle_fullscreen() -> void:
	if UserSettings.monitor_mode != "dual":
		toast("Fullscreen applies to the second window.")
	UserSettings.set_monitor_fullscreen(not UserSettings.monitor_fullscreen)


func evaluate_screen_count(count: int) -> void:
	if UserSettings.monitor_mode != "dual":
		return
	if count >= 2 or force_window:
		return
	var note := "Second display unplugged. Switched to one window."
	fallback_message = note
	UserSettings.set_monitor_mode("single")
	toast(note)


func ensure_screen() -> void:
	_ensure_built()


func window_image() -> Image:
	if _window == null or not is_instance_valid(_window) or not _window.visible:
		return null
	var tex: ViewportTexture = _window.get_viewport().get_texture()
	if tex == null:
		return null
	return tex.get_image()


func apply_mode() -> void:
	_ensure_built()
	var headless := DisplayServer.get_name() == "headless"
	if not UserSettings.monitor_prompted:
		_hide_window()
		_reparent(_host)
		_layout_single(false)
		layout_changed.emit()
		return
	var mode := UserSettings.monitor_mode
	if mode != "dual":
		mode = "single"
	var count := DisplayServer.get_screen_count()
	if mode == "dual" and not headless and not force_window and fallback_enabled and count < 2:
		evaluate_screen_count(count)
		return
	if mode == "dual" and not headless and (force_window or count >= 1):
		_open_window()
		_reparent(_window_root)
		_place_window()
		_window.show()
		_host.visible = false
		_tab_layer.visible = false
		if screen:
			screen.set_rendering(true)
	else:
		_hide_window()
		_host.visible = true
		_tab_layer.visible = true
		_reparent(_host)
		_layout_single(false)
	layout_changed.emit()


func _boot() -> void:
	_ensure_built()
	var scene_path := ""
	var current := get_tree().current_scene
	if current != null:
		scene_path = current.scene_file_path
	var headless := DisplayServer.get_name() == "headless"
	var skip := headless or suppress_prompt or UserSettings.monitor_prompted
	if scene_path.ends_with("smoke.tscn") or scene_path.ends_with("shot_minigames.tscn") or scene_path.ends_with("shot_harness.tscn") or scene_path.ends_with("shot_helpnow.tscn"):
		skip = true
	if not skip:
		_show_prompt()
	apply_mode()


func _on_settings_changed() -> void:
	apply_mode()


func _on_viewport_resized() -> void:
	if UserSettings.monitor_mode == "dual":
		return
	_layout_single(false)
	layout_changed.emit()


func _input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo:
		return
	if key.keycode != KEY_TAB and key.physical_keycode != KEY_TAB:
		return
	if key.ctrl_pressed or key.alt_pressed or key.meta_pressed or key.shift_pressed:
		return
	if reserve_tab:
		return
	var focus := get_viewport().gui_get_focus_owner()
	if focus is LineEdit:
		return
	if _prompt_open or _ui_blocking:
		return
	get_viewport().set_input_as_handled()
	toggle_view()


func _build_shell() -> void:
	if _built:
		return
	_built = true
	_host_layer = CanvasLayer.new()
	_host_layer.layer = 40
	add_child(_host_layer)
	_host = Control.new()
	_host.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_host_layer.add_child(_host)
	screen = _Screen.new()
	screen.name = "MinigameScreen"
	_host.add_child(screen)
	_tab_layer = CanvasLayer.new()
	_tab_layer.layer = 45
	add_child(_tab_layer)
	var bar := HBoxContainer.new()
	bar.set_anchors_preset(Control.PRESET_CENTER_TOP)
	bar.offset_left = -150.0
	bar.offset_right = 150.0
	bar.offset_top = 8.0
	bar.offset_bottom = 40.0
	bar.add_theme_constant_override("separation", 6)
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	_tab_layer.add_child(bar)
	_tab_desk = _tab_button("Desk")
	_tab_desk.pressed.connect(show_desk)
	bar.add_child(_tab_desk)
	_tab_games = _tab_button("Second monitor")
	_tab_games.pressed.connect(show_monitor)
	bar.add_child(_tab_games)
	var toast_layer := CanvasLayer.new()
	toast_layer.layer = 70
	add_child(toast_layer)
	_toast_label = Label.new()
	_toast_label.visible = false
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_toast_label.offset_left = -280.0
	_toast_label.offset_right = 280.0
	_toast_label.offset_top = -72.0
	_toast_label.offset_bottom = -36.0
	_toast_label.add_theme_font_size_override("font_size", 14)
	_toast_label.add_theme_color_override("font_color", TEXT)
	_toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_layer.add_child(_toast_label)
	_prompt = _build_prompt()
	var prompt_layer := CanvasLayer.new()
	prompt_layer.layer = 90
	add_child(prompt_layer)
	prompt_layer.add_child(_prompt)
	_style_tabs()


func _ensure_built() -> void:
	if not _built:
		_build_shell()


func _build_prompt() -> Control:
	var root := Control.new()
	root.visible = false
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.04, 0.06, 0.08, 0.78)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(560, 0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = PANEL
	sb.set_border_width_all(1)
	sb.border_color = EDGE
	sb.set_corner_radius_all(8)
	sb.content_margin_left = 22
	sb.content_margin_right = 22
	sb.content_margin_top = 18
	sb.content_margin_bottom = 18
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	panel.add_child(col)
	var title := Label.new()
	title.text = "Where should the games live?"
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", TEXT)
	col.add_child(title)
	var note := Label.new()
	note.text = "You can change this later in Settings, or with the button on the desk. The games keep their progress either way."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 13)
	note.add_theme_color_override("font_color", MUTED)
	col.add_child(note)
	var dual := Button.new()
	dual.text = "Two screens\nThe games open on another display. The desk stays here."
	dual.custom_minimum_size = Vector2(0, 64)
	dual.pressed.connect(func() -> void: _choose_mode("dual"))
	col.add_child(dual)
	var single := Button.new()
	single.text = "One window\nTab, or the bar at the top, slides between the desk and the games."
	single.custom_minimum_size = Vector2(0, 64)
	single.pressed.connect(func() -> void: _choose_mode("single"))
	col.add_child(single)
	root.set_meta("dual", dual)
	root.set_meta("single", single)
	return root


func _show_prompt() -> void:
	if _prompt == null:
		return
	var prefer_dual := DisplayServer.get_screen_count() >= 2 or UserSettings.second_window_enabled or UserSettings.monitor_mode == "dual"
	var dual: Button = _prompt.get_meta("dual")
	var single: Button = _prompt.get_meta("single")
	_style_choice(dual, prefer_dual)
	_style_choice(single, not prefer_dual)
	_prompt.visible = true
	_prompt_open = true
	if prefer_dual:
		dual.grab_focus()
	else:
		single.grab_focus()


func _choose_mode(mode: String) -> void:
	_prompt_open = false
	if _prompt:
		_prompt.visible = false
	UserSettings.set_monitor_mode(mode)


func _open_window() -> void:
	if _window != null and is_instance_valid(_window):
		return
	_window = Window.new()
	_window.title = "Northwave — Second Monitor"
	_window.size = WIN_SIZE
	_window.min_size = Vector2i(720, 480)
	_window.unresizable = false
	_window.transient = false
	_window.exclusive = false
	_window.close_requested.connect(_on_window_close_requested)
	add_child(_window)
	_window_root = Control.new()
	_window_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_window_root.name = "WindowRoot"
	_window.add_child(_window_root)
	var bg := ColorRect.new()
	bg.color = BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_window_root.add_child(bg)


func _hide_window() -> void:
	if screen and _window_root and screen.get_parent() == _window_root:
		_window_root.remove_child(screen)
	if _window != null and is_instance_valid(_window):
		_window.hide()


func _on_window_close_requested() -> void:
	UserSettings.set_monitor_mode("single")
	toast("Second window closed. Games stay in this window.")


func _place_window() -> void:
	if _window == null or not is_instance_valid(_window):
		return
	var count := DisplayServer.get_screen_count()
	if count <= 0:
		return
	var idx := clampi(UserSettings.second_screen_index, 0, count - 1)
	if count >= 2 and not UserSettings.screen_chosen:
		var primary := DisplayServer.get_primary_screen()
		for i in count:
			if i != primary:
				idx = i
				break
	var screen_pos := DisplayServer.screen_get_position(idx)
	var screen_size := DisplayServer.screen_get_size(idx)
	_window.current_screen = idx
	if UserSettings.monitor_fullscreen and count >= 1:
		_window.mode = Window.MODE_FULLSCREEN
		return
	_window.mode = Window.MODE_WINDOWED
	_window.size = WIN_SIZE
	var win_size := _window.size
	var pos: Vector2i
	if count == 1:
		var main_pos := DisplayServer.window_get_position(DisplayServer.MAIN_WINDOW_ID)
		pos = main_pos + OFFSET_SAME_SCREEN
		pos.x = clampi(pos.x, screen_pos.x, screen_pos.x + maxi(screen_size.x - win_size.x, 0))
		pos.y = clampi(pos.y, screen_pos.y, screen_pos.y + maxi(screen_size.y - win_size.y, 0))
	else:
		pos = screen_pos + Vector2i(
			maxi((screen_size.x - win_size.x) / 2, 24),
			maxi((screen_size.y - win_size.y) / 2, 24)
		)
	_window.position = pos


func _reparent(parent: Node) -> void:
	if screen == null or parent == null:
		return
	if screen.get_parent() == parent:
		_fit_screen()
		return
	if screen.get_parent():
		screen.get_parent().remove_child(screen)
	parent.add_child(screen)
	_fit_screen()


func _fit_screen() -> void:
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.offset_left = 0
	screen.offset_top = 0
	screen.offset_right = 0
	screen.offset_bottom = 0


func _layout_single(animate: bool) -> void:
	if _host == null:
		return
	if UserSettings.monitor_mode == "dual" and _window != null and is_instance_valid(_window) and _window.visible:
		_host.visible = false
		if _tab_layer:
			_tab_layer.visible = false
		return
	_host.visible = true
	if _tab_layer:
		_tab_layer.visible = true
	_style_tabs()
	if desk_is_split():
		_kill_tween()
		if _tab_layer:
			_tab_layer.visible = false
		_host.anchor_left = 0.5
		_host.anchor_right = 1.0
		_host.anchor_top = 0.0
		_host.anchor_bottom = 1.0
		_host.offset_left = 0.0
		_host.offset_top = 0.0
		_host.offset_right = 0.0
		_host.offset_bottom = 0.0
		_host.mouse_filter = Control.MOUSE_FILTER_STOP
		if screen:
			screen.set_rendering(true)
		return
	_host.anchor_left = 0.0
	_host.anchor_right = 1.0
	_host.anchor_top = 0.0
	_host.anchor_bottom = 1.0
	_host.offset_top = 0.0
	_host.offset_bottom = 0.0
	var width := _viewport_width()
	var target := 0.0 if _view == "monitor" else width
	if _view == "monitor":
		_host.mouse_filter = Control.MOUSE_FILTER_STOP
		if screen:
			screen.set_rendering(true)
	else:
		_host.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not animate:
		_kill_tween()
		_host.offset_left = target
		_host.offset_right = target
		if _view != "monitor" and screen and not desk_is_split():
			screen.set_rendering(false)
		return
	_kill_tween()
	_tween = create_tween()
	_tween.tween_property(_host, "offset_left", target, 0.28)
	_tween.parallel().tween_property(_host, "offset_right", target, 0.28)
	if _view != "monitor":
		_tween.finished.connect(_on_slid_to_desk)


func _on_slid_to_desk() -> void:
	if _view == "desk" and not desk_is_split() and screen:
		screen.set_rendering(false)


func _kill_tween() -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = null


func _game_focused() -> bool:
	if _ui_blocking or _prompt_open:
		return false
	if _window != null and is_instance_valid(_window) and _window.visible:
		return _window.has_focus()
	return desk_is_split() or _view == "monitor"


func _viewport_width() -> float:
	var vp := get_viewport()
	if vp == null:
		return 1280.0
	return vp.get_visible_rect().size.x


func _style_tabs() -> void:
	var split := desk_is_split()
	_paint_tab(_tab_desk, _view == "desk" or split)
	_paint_tab(_tab_games, _view == "monitor" or split)


func _paint_tab(btn: Button, on: bool) -> void:
	if btn == null:
		return
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("121820")
	normal.set_border_width_all(1)
	normal.border_color = ACCENT if on else EDGE
	normal.set_corner_radius_all(4)
	normal.content_margin_left = 12
	normal.content_margin_right = 12
	normal.content_margin_top = 4
	normal.content_margin_bottom = 4
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", normal)
	btn.add_theme_stylebox_override("pressed", normal)
	btn.add_theme_color_override("font_color", ACCENT if on else TEXT)


func _tab_button(text: String) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override("font_size", 13)
	return btn


func _style_choice(btn: Button, picked: bool) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = PANEL
	normal.set_border_width_all(2)
	normal.border_color = ACCENT if picked else EDGE
	normal.set_corner_radius_all(6)
	normal.content_margin_left = 12
	normal.content_margin_right = 12
	normal.content_margin_top = 8
	normal.content_margin_bottom = 8
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", normal)
	btn.add_theme_stylebox_override("pressed", normal)
	btn.add_theme_color_override("font_color", TEXT)
	btn.add_theme_font_size_override("font_size", 14)
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
