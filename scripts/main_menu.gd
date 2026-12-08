extends Control
class_name MainMenu
## HelpNow front door. Continue, a new career, three slots, settings, quit.

signal continue_game(data: Dictionary)
signal new_game
signal quit_game

const _DeskTheme = preload("res://scripts/desk_theme.gd")

var _settings: CanvasLayer
var _hero: VBoxContainer
var _load_box: VBoxContainer
var _confirm: VBoxContainer
var _status: Label
var _continue_btn: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_build()
	_settings = preload("res://scripts/settings_panel.gd").new()
	_settings.visible = false
	add_child(_settings)
	_apply_theme()
	if not UserSettings.settings_changed.is_connected(_apply_theme):
		UserSettings.settings_changed.connect(_apply_theme)


func _unhandled_input(event: InputEvent) -> void:
	if _settings and _settings.visible:
		return
	if event.is_action_pressed("ui_cancel"):
		_open_settings()
		get_viewport().set_input_as_handled()


func _build() -> void:
	var bg := ColorRect.new()
	bg.name = "Bg"
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	bg.color = Color("0b1118")
	add_child(bg)

	var header := PanelContainer.new()
	header.name = "Header"
	header.theme_type_variation = "HeaderPanel"
	header.set_anchors_preset(PRESET_TOP_WIDE)
	header.offset_bottom = 64
	add_child(header)
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 16)
	header.add_child(bar)
	var pad := MarginContainer.new()
	pad.size_flags_horizontal = SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_left", 22)
	pad.add_theme_constant_override("margin_right", 22)
	pad.add_theme_constant_override("margin_top", 10)
	pad.add_theme_constant_override("margin_bottom", 8)
	bar.add_child(pad)
	var titles := VBoxContainer.new()
	titles.add_theme_constant_override("separation", 0)
	pad.add_child(titles)
	var brand := Label.new()
	brand.text = "HelpNow"
	brand.theme_type_variation = "BrandLabel"
	titles.add_child(brand)
	var sub := Label.new()
	sub.text = "Service Operations  ·  Northwave Corp"
	sub.theme_type_variation = "HeaderLabel"
	titles.add_child(sub)

	var body := HBoxContainer.new()
	body.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	body.offset_top = 76
	body.offset_left = 28
	body.offset_right = -28
	body.offset_bottom = -24
	body.add_theme_constant_override("separation", 22)
	add_child(body)

	var nav := VBoxContainer.new()
	nav.custom_minimum_size = Vector2(280, 0)
	nav.add_theme_constant_override("separation", 8)
	body.add_child(nav)
	_continue_btn = _nav_button("Continue", _on_continue)
	nav.add_child(_continue_btn)
	nav.add_child(_nav_button("New Game", _on_new_game))
	nav.add_child(_nav_button("Load", _show_load))
	nav.add_child(_nav_button("Settings", _open_settings))
	nav.add_child(_nav_button("Quit", func() -> void: quit_game.emit()))

	var card := PanelContainer.new()
	card.size_flags_horizontal = SIZE_EXPAND_FILL
	card.theme_type_variation = "SurfacePanel"
	body.add_child(card)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 28)
	margin.add_theme_constant_override("margin_right", 28)
	margin.add_theme_constant_override("margin_top", 26)
	margin.add_theme_constant_override("margin_bottom", 22)
	card.add_child(margin)
	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 12)
	margin.add_child(stack)

	_hero = VBoxContainer.new()
	_hero.add_theme_constant_override("separation", 10)
	stack.add_child(_hero)
	var kicker := Label.new()
	kicker.text = "FLOOR 2  ·  IT HELP DESK"
	kicker.theme_type_variation = "AccentLabel"
	_hero.add_child(kicker)
	var headline := Label.new()
	headline.text = "Take the call. Close the ticket."
	headline.theme_type_variation = "TitleLabel"
	headline.add_theme_font_size_override("font_size", 32)
	_hero.add_child(headline)
	var pitch := Label.new()
	pitch.text = "Verify them, ask two questions, pick the fix, stamp it closed.\nMost calls are short. A few need the knowledge base. The stress bar is still the job."
	pitch.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hero.add_child(pitch)
	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.theme_type_variation = "MutedLabel"
	_hero.add_child(_status)

	_load_box = VBoxContainer.new()
	_load_box.visible = false
	_load_box.add_theme_constant_override("separation", 8)
	stack.add_child(_load_box)

	_confirm = VBoxContainer.new()
	_confirm.visible = false
	_confirm.add_theme_constant_override("separation", 8)
	stack.add_child(_confirm)
	_refresh_hero()


func _nav_button(text: String, callback: Callable) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.custom_minimum_size = Vector2(0, 42)
	btn.theme_type_variation = "ChoiceButton"
	btn.pressed.connect(callback)
	return btn


func _refresh_hero() -> void:
	var latest := SaveSlots.newest()
	if latest.is_empty():
		_continue_btn.disabled = true
		_status.text = "Bank %s. No save yet. New Game clocks you in on Monday." % GameState.money(GameState.bank)
	else:
		_continue_btn.disabled = false
		_status.text = "Continue  ·  %s\nBank on that save %s. Retirement %s." % [
			SaveSlots.summary(latest),
			GameState.money(int(latest.get("bank", 0))),
			GameState.money(int(latest.get("retirement_goal", 3000000))),
		]


func _on_continue() -> void:
	var latest := SaveSlots.newest()
	if latest.is_empty():
		return
	continue_game.emit(latest)


func _on_new_game() -> void:
	if not SaveSlots.has_any():
		new_game.emit()
		return
	_hero.visible = false
	_load_box.visible = false
	_confirm.visible = true
	_wipe(_confirm)
	var title := Label.new()
	title.text = "Start a new career?"
	title.theme_type_variation = "TitleLabel"
	_confirm.add_child(title)
	var note := Label.new()
	note.text = "The bank goes back to $0 and Monday starts over. Saved slots stay until you overwrite one."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_confirm.add_child(note)
	var start := Button.new()
	start.text = "Start career"
	start.theme_type_variation = "PrimaryButton"
	start.pressed.connect(func() -> void: new_game.emit())
	_confirm.add_child(start)
	var back := Button.new()
	back.text = "Back"
	back.theme_type_variation = "GhostButton"
	back.pressed.connect(_show_hero)
	_confirm.add_child(back)


func _show_hero() -> void:
	_confirm.visible = false
	_load_box.visible = false
	_hero.visible = true
	_refresh_hero()


func _show_load() -> void:
	_hero.visible = false
	_confirm.visible = false
	_load_box.visible = true
	_wipe(_load_box)
	var title := Label.new()
	title.text = "Load a slot"
	title.theme_type_variation = "TitleLabel"
	_load_box.add_child(title)
	var ids: Array = [SaveSlots.AUTO]
	ids.append_array(SaveSlots.SLOT_IDS)
	for slot_id in ids:
		var data := SaveSlots.read_slot(str(slot_id))
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.theme_type_variation = "ChoiceButton"
		var name := "Autosave" if str(slot_id) == SaveSlots.AUTO else str(slot_id).replace("_", " ").capitalize()
		if data.is_empty():
			btn.text = "%s  —  empty" % name
			btn.disabled = true
		else:
			btn.text = "%s  —  %s" % [name, SaveSlots.summary(data)]
			btn.pressed.connect(_emit_load.bind(data))
		_load_box.add_child(btn)
	var back := Button.new()
	back.text = "Back"
	back.theme_type_variation = "GhostButton"
	back.pressed.connect(_show_hero)
	_load_box.add_child(back)


func _emit_load(data: Dictionary) -> void:
	continue_game.emit(data)


func _open_settings() -> void:
	if _settings and _settings.has_method("open"):
		_settings.open()


func _apply_theme() -> void:
	var pack := _DeskTheme.tokens(UserSettings.theme_id)
	theme = _DeskTheme.build(UserSettings.theme_id)
	var bg := get_node_or_null("Bg") as ColorRect
	if bg:
		bg.color = _DeskTheme.col(pack, "bg")


func _wipe(node: Node) -> void:
	while node.get_child_count() > 0:
		var child := node.get_child(0)
		node.remove_child(child)
		child.free()
