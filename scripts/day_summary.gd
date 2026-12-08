extends Control
class_name DaySummary
## Clock-out card: base pay, call bonuses, bank, and the walk to $3M.

const _Art = preload("res://scripts/art_library.gd")

signal clocked_out

const BG := Color("121820")
const PANEL := Color("1e2834")
const EDGE := Color("2a3848")
const ACCENT := Color("3dba9c")
const AMBER := Color("e0a030")
const TEXT := Color("e6edf2")
const MUTED := Color("8a9ba8")


func setup(payload: Dictionary) -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = BG
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(bg)
	var backdrop: TextureRect = _Art.make_backdrop("bg_office_desk.png")
	if backdrop != null:
		backdrop.modulate = Color(1, 1, 1, 0.45)
		add_child(backdrop)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 36)
	margin.add_theme_constant_override("margin_right", 36)
	margin.add_theme_constant_override("margin_top", 22)
	margin.add_theme_constant_override("margin_bottom", 18)
	add_child(margin)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	margin.add_child(col)

	var kicker := Label.new()
	kicker.text = "%s · CLOCKED OUT" % str(payload.get("day_label", "Monday")).to_upper()
	kicker.add_theme_font_size_override("font_size", 13)
	kicker.add_theme_color_override("font_color", ACCENT)
	col.add_child(kicker)

	var title := Label.new()
	title.text = "End of day"
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", TEXT)
	col.add_child(title)

	if payload.has("handle_seconds"):
		col.add_child(_report_card(payload))

	var base_pay := int(payload.get("base_pay", 0))
	var bonus := int(payload.get("bonus", 0))
	var total := int(payload.get("total", 0))
	var bank := int(payload.get("bank", 0))
	var goal := int(payload.get("retirement_goal", 3000000))
	var days := int(payload.get("days_completed", 0))

	var pay_row := HBoxContainer.new()
	pay_row.add_theme_constant_override("separation", 10)
	var money: Texture2D = _Art.load_texture("icons/icon_money.png")
	if money != null:
		var money_icon := TextureRect.new()
		money_icon.texture = money
		money_icon.custom_minimum_size = Vector2(40, 40)
		money_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		money_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		money_icon.size_flags_vertical = SIZE_SHRINK_CENTER
		pay_row.add_child(money_icon)
	var pay := Label.new()
	pay.size_flags_horizontal = SIZE_EXPAND_FILL
	pay.text = "Base %s    +    call bonuses %s    =    today %s\nBank %s    ·    days clocked out %d    ·    floor clock %s" % [
		GameState.money(base_pay),
		GameState.money(bonus),
		GameState.money(total),
		GameState.money(bank),
		days,
		str(payload.get("clock", "")),
	]
	pay.add_theme_font_size_override("font_size", 15)
	pay.add_theme_color_override("font_color", TEXT)
	pay_row.add_child(pay)
	col.add_child(pay_row)

	var bar := ProgressBar.new()
	bar.min_value = 0
	bar.max_value = max(float(goal), 1.0)
	bar.value = float(bank)
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 16)
	var fill := StyleBoxFlat.new()
	fill.bg_color = ACCENT
	fill.set_corner_radius_all(2)
	var track := StyleBoxFlat.new()
	track.bg_color = EDGE
	track.set_corner_radius_all(2)
	bar.add_theme_stylebox_override("fill", fill)
	bar.add_theme_stylebox_override("background", track)
	col.add_child(bar)

	var pct := 0.0
	if goal > 0:
		pct = float(bank) * 100.0 / float(goal)
	var left := goal - bank
	var shifts := 0
	if total > 0 and left > 0:
		shifts = int(float(left) / float(total))
		if shifts * total < left:
			shifts += 1
	var goal_line := Label.new()
	goal_line.text = "%s of %s retired (%.4f%%). At today's rate, about %d more shifts." % [
		GameState.money(bank),
		GameState.money(goal),
		pct,
		shifts,
	]
	goal_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	goal_line.add_theme_font_size_override("font_size", 13)
	goal_line.add_theme_color_override("font_color", AMBER)
	col.add_child(goal_line)

	var log := RichTextLabel.new()
	log.bbcode_enabled = true
	log.scroll_active = true
	log.size_flags_vertical = SIZE_EXPAND_FILL
	log.add_theme_color_override("default_color", TEXT)
	log.add_theme_font_size_override("normal_font_size", 14)
	log.text = _grades_bbcode(payload.get("grades", []))
	col.add_child(log)

	var btn := Button.new()
	btn.text = "  Clock Out  "
	btn.custom_minimum_size = Vector2(0, 46)
	_style_button(btn)
	btn.pressed.connect(func() -> void: clocked_out.emit())
	col.add_child(btn)


func _report_card(payload: Dictionary) -> Control:
	var card := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = PANEL
	sb.set_border_width_all(1)
	sb.border_color = EDGE
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	card.add_theme_stylebox_override("panel", sb)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	card.add_child(row)
	var handle := int(payload.get("handle_seconds", 0))
	row.add_child(_stat("Handle time", "%d:%02d" % [int(handle / 60), handle % 60]))
	row.add_child(_stat("First-call resolution", "%.0f%%" % float(payload.get("fcr", 0.0))))
	row.add_child(_stat("Customer rating", "%.1f / 5" % float(payload.get("rating", 0.0))))
	row.add_child(_stat("Streak", "×%.2f" % CallLoop.multiplier(int(payload.get("streak", 0)))))
	var incidents: Variant = payload.get("incidents", [])
	if typeof(incidents) == TYPE_ARRAY and not (incidents as Array).is_empty():
		var note := Label.new()
		note.text = "Security mailed you about %d account change%s that failed the directory check." % [
			(incidents as Array).size(),
			"" if (incidents as Array).size() == 1 else "s",
		]
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.add_theme_color_override("font_color", Color("ef6262"))
		var wrap := VBoxContainer.new()
		wrap.add_child(card)
		wrap.add_child(note)
		return wrap
	return card


func _stat(caption: String, value: String) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 0)
	var cap := Label.new()
	cap.text = caption
	cap.add_theme_font_size_override("font_size", 11)
	cap.add_theme_color_override("font_color", MUTED)
	box.add_child(cap)
	var num := Label.new()
	num.text = value
	num.add_theme_font_size_override("font_size", 18)
	num.add_theme_color_override("font_color", TEXT)
	box.add_child(num)
	return box


func _grades_bbcode(grades: Variant) -> String:
	if typeof(grades) != TYPE_ARRAY or (grades as Array).is_empty():
		return "[color=#8a9ba8]No graded calls.[/color]"
	var out := ""
	for item in grades:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var g: Dictionary = item
		var letter := str(g.get("letter", "?"))
		var badge := "res://assets/art/%s" % str(_Art.grade_badge_rel(letter))
		var mark := "[img=28x28]%s[/img]  " % badge if FileAccess.file_exists(badge) else ""
		out += "%s[color=#e0a030][b]%s[/b][/color]  %s  %s  %s  +%s\n" % [
			mark,
			letter,
			str(g.get("ticket_id", "")),
			str(g.get("caller_name", "")),
			str(g.get("title", "")),
			GameState.money(int(g.get("bonus", 0))),
		]
		var reasons: Array = g.get("reasons", [])
		for reason in reasons:
			out += "[color=#8a9ba8]• %s[/color]\n" % str(reason)
		out += "%s\n\n" % str(g.get("roast", ""))
	return out


func _style_button(btn: Button) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = ACCENT
	normal.set_corner_radius_all(4)
	normal.content_margin_left = 16
	normal.content_margin_right = 16
	normal.content_margin_top = 8
	normal.content_margin_bottom = 8
	var hover: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	hover.bg_color = ACCENT.lightened(0.1)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", hover)
	btn.add_theme_color_override("font_color", BG)
	btn.add_theme_font_size_override("font_size", 16)
