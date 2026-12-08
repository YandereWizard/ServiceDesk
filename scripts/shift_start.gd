extends Control
## Login / shift-start beat — nameplate into the desk.

signal shift_started

const BG := Color("1a2332")
const PANEL := Color("243044")
const PANEL_EDGE := Color("2a3848")
const ACCENT := Color("5ec4b0")
const AMBER := Color("e8a838")
const TEXT := Color("e8eef2")
const MUTED := Color("9aadb8")
const TICKET_BG := Color("161e28")

const _Art = preload("res://scripts/art_library.gd")
const _CallData = preload("res://scripts/call_data.gd")

var _settings: CanvasLayer


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_build_ui()
	_settings = preload("res://scripts/settings_panel.gd").new()
	_settings.visible = false
	add_child(_settings)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		if _settings and _settings.visible:
			return
		_open_settings()
		get_viewport().set_input_as_handled()


func _open_settings() -> void:
	if _settings and _settings.has_method("open"):
		_settings.open()


func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = BG
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(bg)
	var backdrop: TextureRect = _Art.make_backdrop("bg_title.png")
	if backdrop != null:
		add_child(backdrop)

	var gear := Button.new()
	gear.text = "Settings"
	gear.tooltip_text = "Audio, microphone, push-to-talk, second monitor (Esc)"
	gear.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	gear.offset_left = -120.0
	gear.offset_top = 16.0
	gear.offset_right = -16.0
	gear.offset_bottom = 48.0
	_style_ghost_button(gear)
	gear.pressed.connect(_open_settings)
	add_child(gear)
	var monitor := Button.new()
	monitor.text = "One window"
	monitor.tooltip_text = "Put the games on a second display, or keep them in this window."
	monitor.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	monitor.offset_left = -248.0
	monitor.offset_top = 16.0
	monitor.offset_right = -128.0
	monitor.offset_bottom = 48.0
	_style_ghost_button(monitor)
	monitor.pressed.connect(func() -> void:
		SecondDisplay.toggle_mode()
		monitor.text = "Two screens" if UserSettings.monitor_mode == "dual" else "One window"
	)
	if UserSettings.monitor_mode == "dual":
		monitor.text = "Two screens"
	add_child(monitor)

	var plate := PanelContainer.new()
	plate.set_anchors_and_offsets_preset(PRESET_CENTER)
	plate.offset_left = -400.0
	plate.offset_right = 400.0
	plate.offset_top = -250.0
	plate.offset_bottom = 270.0
	var plate_sb := StyleBoxFlat.new()
	plate_sb.bg_color = Color(0.07, 0.09, 0.12, 0.72)
	plate_sb.set_border_width_all(1)
	plate_sb.border_color = Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.35)
	plate_sb.set_corner_radius_all(6)
	plate_sb.content_margin_left = 28
	plate_sb.content_margin_right = 28
	plate_sb.content_margin_top = 22
	plate_sb.content_margin_bottom = 22
	plate.add_theme_stylebox_override("panel", plate_sb)
	add_child(plate)

	var center := VBoxContainer.new()
	center.add_theme_constant_override("separation", 16)
	plate.add_child(center)

	var brand := Label.new()
	brand.text = "SERVICE DESK"
	brand.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	brand.add_theme_font_size_override("font_size", 48)
	brand.add_theme_color_override("font_color", ACCENT)
	center.add_child(brand)

	var floor := Label.new()
	floor.text = "Northwave Corp — Floor 2"
	floor.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	floor.add_theme_font_size_override("font_size", 20)
	floor.add_theme_color_override("font_color", MUTED)
	center.add_child(floor)

	var rule := ColorRect.new()
	rule.custom_minimum_size = Vector2(0, 2)
	rule.color = Color(ACCENT.r, ACCENT.g, ACCENT.b, 0.35)
	center.add_child(rule)

	var pitch := Label.new()
	pitch.text = "Take the calls. Read the KB. Don't flatline.\nBank the day. Retire at $3,000,000."
	pitch.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pitch.add_theme_font_size_override("font_size", 18)
	pitch.add_theme_color_override("font_color", TEXT)
	center.add_child(pitch)

	var bank_row := HBoxContainer.new()
	bank_row.alignment = BoxContainer.ALIGNMENT_CENTER
	bank_row.add_theme_constant_override("separation", 8)
	var money: Texture2D = _Art.load_texture("icons/icon_money.png")
	if money != null:
		var money_icon := TextureRect.new()
		money_icon.texture = money
		money_icon.custom_minimum_size = Vector2(22, 22)
		money_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		money_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		money_icon.size_flags_vertical = SIZE_SHRINK_CENTER
		bank_row.add_child(money_icon)
	var bank := Label.new()
	bank.text = "Bank %s  ·  %d days clocked out  ·  goal %s" % [
		GameState.money(GameState.bank),
		GameState.days_completed,
		GameState.money(GameState.retirement_goal),
	]
	bank.add_theme_font_size_override("font_size", 14)
	bank.add_theme_color_override("font_color", TEXT)
	bank_row.add_child(bank)
	center.add_child(bank_row)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 12)
	center.add_child(spacer)

	var start_btn := Button.new()
	start_btn.text = "  Clock In — Start Shift  "
	start_btn.custom_minimum_size = Vector2(0, 48)
	_style_primary_button(start_btn)
	start_btn.pressed.connect(func() -> void: shift_started.emit())
	center.add_child(start_btn)

	var upcoming: Dictionary = _CallData.read_json(GameState.shift_file())
	var day_name := str(upcoming.get("label", "Monday"))
	var call_count := 0
	var queued: Variant = upcoming.get("calls", [])
	if typeof(queued) == TYPE_ARRAY:
		call_count = (queued as Array).size()
	var note := Label.new()
	note.text = "%s · %d calls" % [day_name, call_count]
	if GameState.shift_is_repeat():
		note.text += " · the written schedule repeats from here"
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.add_theme_font_size_override("font_size", 14)
	note.add_theme_color_override("font_color", AMBER)
	center.add_child(note)

	var dual := Label.new()
	dual.text = "Settings (Esc): mic, volumes, push-to-talk, one window or two screens. Hold V to talk. Tab opens the games."
	dual.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dual.add_theme_font_size_override("font_size", 12)
	dual.add_theme_color_override("font_color", MUTED)
	center.add_child(dual)


func _style_ghost_button(btn: Button) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = TICKET_BG
	normal.set_border_width_all(1)
	normal.border_color = PANEL_EDGE
	normal.set_corner_radius_all(3)
	normal.content_margin_left = 10
	normal.content_margin_right = 10
	normal.content_margin_top = 6
	normal.content_margin_bottom = 6
	var hover := normal.duplicate()
	hover.border_color = ACCENT
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", hover)
	btn.add_theme_color_override("font_color", TEXT)
	btn.add_theme_font_size_override("font_size", 13)


func _style_primary_button(btn: Button) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = ACCENT
	normal.set_corner_radius_all(4)
	normal.content_margin_left = 20
	normal.content_margin_right = 20
	normal.content_margin_top = 10
	normal.content_margin_bottom = 10
	var hover: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	hover.bg_color = ACCENT.lightened(0.12)
	var pressed: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	pressed.bg_color = ACCENT.darkened(0.1)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_color_override("font_color", BG)
	btn.add_theme_color_override("font_hover_color", BG)
	btn.add_theme_color_override("font_pressed_color", BG)
	btn.add_theme_font_size_override("font_size", 18)
