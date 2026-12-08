extends Control
class_name DeathScreen
## Stress hit 100. This morning rewinds. Finished days stay in the bank.

const _Art = preload("res://scripts/art_library.gd")

signal restart_morning

const BG := Color("1a1012")
const PANEL := Color("2a181c")
const EDGE := Color("5a3036")
const DANGER := Color("d94c4c")
const TEXT := Color("f0e6e4")
const MUTED := Color("c4a8a8")
const AMBER := Color("e0a030")


func setup(payload: Dictionary) -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = BG
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(bg)
	var backdrop: TextureRect = _Art.make_backdrop("death_screen.png")
	if backdrop != null:
		add_child(backdrop)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 48)
	margin.add_theme_constant_override("margin_right", 48)
	margin.add_theme_constant_override("margin_top", 36)
	margin.add_theme_constant_override("margin_bottom", 28)
	add_child(margin)

	var plate := PanelContainer.new()
	plate.size_flags_vertical = SIZE_SHRINK_BEGIN
	var plate_sb := StyleBoxFlat.new()
	plate_sb.bg_color = Color(0.08, 0.05, 0.06, 0.62)
	plate_sb.set_corner_radius_all(6)
	plate_sb.content_margin_left = 16
	plate_sb.content_margin_right = 16
	plate_sb.content_margin_top = 12
	plate_sb.content_margin_bottom = 12
	plate.add_theme_stylebox_override("panel", plate_sb)
	margin.add_child(plate)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	plate.add_child(col)

	var kicker := Label.new()
	kicker.text = "STRESS 100"
	kicker.add_theme_font_size_override("font_size", 14)
	kicker.add_theme_color_override("font_color", DANGER)
	col.add_child(kicker)

	var title := Label.new()
	title.text = "You died at the desk."
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", TEXT)
	col.add_child(title)

	var body := Label.new()
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.text = (
		"%s morning rewinds to clock-in. The headset queue is the same, stress starts over, "
		+ "and today's tickets are not paid. The bank still holds what you already clocked out."
	) % str(payload.get("day_label", "Monday"))
	body.add_theme_font_size_override("font_size", 16)
	body.add_theme_color_override("font_color", MUTED)
	col.add_child(body)

	var bank := Label.new()
	bank.text = "Bank stays %s · days survived %d · unbanked bonus lost %s" % [
		GameState.money(int(payload.get("bank", 0))),
		int(payload.get("days_completed", 0)),
		GameState.money(int(payload.get("lost_bonus", 0))),
	]
	bank.add_theme_font_size_override("font_size", 15)
	bank.add_theme_color_override("font_color", AMBER)
	col.add_child(bank)

	var log := RichTextLabel.new()
	log.bbcode_enabled = true
	log.scroll_active = true
	log.custom_minimum_size = Vector2(0, 48)
	log.add_theme_color_override("default_color", TEXT)
	log.add_theme_font_size_override("normal_font_size", 14)
	log.text = _lost_bbcode(payload.get("lost_grades", []))
	col.add_child(log)

	var btn := Button.new()
	btn.text = "  Restart this morning  "
	btn.custom_minimum_size = Vector2(0, 48)
	var normal := StyleBoxFlat.new()
	normal.bg_color = DANGER
	normal.set_corner_radius_all(4)
	normal.content_margin_left = 16
	normal.content_margin_right = 16
	normal.content_margin_top = 8
	normal.content_margin_bottom = 8
	var hover: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	hover.bg_color = DANGER.lightened(0.08)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", hover)
	btn.add_theme_color_override("font_color", Color("1a1012"))
	btn.add_theme_font_size_override("font_size", 16)
	btn.pressed.connect(func() -> void: restart_morning.emit())
	col.add_child(btn)


func _lost_bbcode(grades: Variant) -> String:
	if typeof(grades) != TYPE_ARRAY or (grades as Array).is_empty():
		return "[color=#c4a8a8]No ticket was closed before the flatline.[/color]"
	var out := "[color=#c4a8a8]Closed before you flatlined. None of this was banked.[/color]\n\n"
	for item in grades:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var g: Dictionary = item
		out += "[b]%s[/b]  %s  %s  %s\n" % [
			str(g.get("letter", "?")),
			str(g.get("ticket_id", "")),
			str(g.get("caller_name", "")),
			str(g.get("title", "")),
		]
	return out
