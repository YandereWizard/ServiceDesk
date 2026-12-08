extends Control
class_name HoldMinigame
## Low-stakes sorter for the hold queue. Correct bins ease stress slowly.
## The desk owns patience, pay, and the call clock.

signal sorted_ok
signal sorted_bad

const _ArtLibrary = preload("res://scripts/art_library.gd")

const TEXT := Color("e6edf2")
const MUTED := Color("8a9ba8")
const ACCENT := Color("3dba9c")
const AMBER := Color("e0a030")
const DANGER := Color("d94c4c")
const PANEL := Color("161e28")
const EDGE := Color("2a3848")

var _cards: Array = []
var _index: int = 0
var _lock: float = 0.0
var _running: bool = false
var _card_label: Label
var _status: Label
var _patience: ProgressBar
var _bubble: TextureRect
var _bubble_idle: Texture2D
var _bubble_popped: Texture2D


func _ready() -> void:
	_cards = [
		{"text": "SPAM — You have won a printer. Click immediately.", "bin": "spam"},
		{"text": "TODO — Order toner for the Floor 2 queue.", "bin": "todo"},
		{"text": "ESCALATE — Email is down for every floor.", "bin": "escalate"},
		{"text": "SPAM — CEO needs gift cards, off the books.", "bin": "spam"},
		{"text": "TODO — Retake the badge photo for Sam in Finance.", "bin": "todo"},
		{"text": "ESCALATE — The server room is beeping and warm.", "bin": "escalate"},
		{"text": "SPAM — Enlarge your VPN with this one trick.", "bin": "spam"},
		{"text": "TODO — Update the Floor 2 seating chart.", "bin": "todo"},
	]
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	size_flags_horizontal = SIZE_EXPAND_FILL
	size_flags_vertical = SIZE_EXPAND_FILL
	mouse_filter = MOUSE_FILTER_STOP
	_build()
	_show_card()


func _process(delta: float) -> void:
	if _lock > 0.0:
		_lock = maxf(_lock - delta, 0.0)
		if _lock == 0.0 and _bubble != null and _bubble_idle != null:
			_bubble.texture = _bubble_idle


func begin() -> void:
	_running = true
	_index = 0
	_lock = 0.0
	visible = true
	_show_card()
	if _status:
		_status.text = "Sort the side queue. Right bin eases stress a little."


func end_round() -> void:
	_running = false


func fit_host() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	size_flags_horizontal = SIZE_EXPAND_FILL
	size_flags_vertical = SIZE_EXPAND_FILL


func set_patience(ratio: float, seconds_left: int) -> void:
	if _patience:
		_patience.value = clampf(ratio, 0.0, 1.0) * 100.0
	if _status and _running:
		_status.text = "Patience %ds — the call clock keeps running." % maxi(seconds_left, 0)


func _show_card() -> void:
	if _cards.is_empty() or _card_label == null:
		return
	var card: Dictionary = _cards[_index % _cards.size()]
	_card_label.text = str(card.get("text", ""))


func _on_bin(bin_id: String) -> void:
	if not _running or _lock > 0.0 or _cards.is_empty():
		return
	var card: Dictionary = _cards[_index % _cards.size()]
	var want := str(card.get("bin", ""))
	_lock = 0.45
	if bin_id == want:
		_index += 1
		sorted_ok.emit()
		_show_card()
		if _bubble != null and _bubble_popped != null:
			_bubble.texture = _bubble_popped
	else:
		sorted_bad.emit()


func _build() -> void:
	var mat: TextureRect = _ArtLibrary.make_backdrop("minigame/bg_hold.png")
	if mat != null:
		add_child(mat)

	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	v.add_theme_constant_override("separation", 8)
	add_child(v)

	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 8)
	var title := Label.new()
	title.text = "HOLD — SIDE QUEUE"
	title.size_flags_horizontal = SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 12)
	title.add_theme_color_override("font_color", AMBER)
	title_row.add_child(title)
	_bubble_idle = _ArtLibrary.load_texture("minigame/bubble.png")
	_bubble_popped = _ArtLibrary.load_texture("minigame/bubble_popped.png")
	if _bubble_idle != null:
		_bubble = TextureRect.new()
		_bubble.texture = _bubble_idle
		_bubble.custom_minimum_size = Vector2(36, 36)
		_bubble.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_bubble.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		title_row.add_child(_bubble)
	v.add_child(title_row)

	_patience = ProgressBar.new()
	_patience.min_value = 0
	_patience.max_value = 100
	_patience.value = 100
	_patience.show_percentage = false
	_patience.custom_minimum_size = Vector2(0, 10)
	var fill := StyleBoxFlat.new()
	fill.bg_color = ACCENT
	fill.set_corner_radius_all(2)
	var bg := StyleBoxFlat.new()
	bg.bg_color = EDGE
	bg.set_corner_radius_all(2)
	_patience.add_theme_stylebox_override("fill", fill)
	_patience.add_theme_stylebox_override("background", bg)
	v.add_child(_patience)

	var card := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(PANEL.r, PANEL.g, PANEL.b, 0.82)
	sb.set_border_width_all(1)
	sb.border_color = EDGE
	sb.set_corner_radius_all(4)
	card.add_theme_stylebox_override("panel", sb)
	card.size_flags_vertical = SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(0, 72)
	v.add_child(card)
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	card.add_child(margin)
	_card_label = Label.new()
	_card_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_card_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_card_label.add_theme_font_size_override("font_size", 16)
	_card_label.add_theme_color_override("font_color", TEXT)
	margin.add_child(_card_label)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	v.add_child(row)
	_add_bin(row, "spam", "Spam", DANGER, "minigame/bin_spam.png")
	_add_bin(row, "todo", "To-do", ACCENT, "minigame/bin_todo.png")
	_add_bin(row, "escalate", "Escalate", AMBER, "minigame/bin_escalate.png")

	_status = Label.new()
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.add_theme_font_size_override("font_size", 11)
	_status.add_theme_color_override("font_color", MUTED)
	_status.text = "Put the caller on hold from the softphone."
	v.add_child(_status)


func _button_has_property(btn: Button, prop_name: String) -> bool:
	for prop in btn.get_property_list():
		if typeof(prop) != TYPE_DICTIONARY:
			continue
		if str((prop as Dictionary).get("name", "")) == prop_name:
			return true
	return false


func _add_bin(row: HBoxContainer, bin_id: String, label: String, color: Color, art_rel: String) -> void:
	var btn := Button.new()
	btn.text = label
	btn.size_flags_horizontal = SIZE_EXPAND_FILL
	btn.custom_minimum_size = Vector2(0, 42)
	var normal := StyleBoxFlat.new()
	normal.bg_color = PANEL
	normal.set_border_width_all(1)
	normal.border_color = color
	normal.set_corner_radius_all(3)
	var hover: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(color.r, color.g, color.b, 0.25)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", hover)
	btn.add_theme_color_override("font_color", TEXT)
	btn.add_theme_font_size_override("font_size", 14)
	var tex: Texture2D = _ArtLibrary.load_texture(art_rel)
	if tex != null and _button_has_property(btn, "expand_icon"):
		btn.icon = tex
		btn.set("expand_icon", true)
	btn.pressed.connect(func() -> void: _on_bin(bin_id))
	row.add_child(btn)
