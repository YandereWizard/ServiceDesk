extends RefCounted
## HelpNow Theme resources built from the mockup color tokens.
## Light, Dark, and Help Desk '98. Fonts are the bundled OFL / DejaVu files.


const _Bevel = preload("res://scripts/bevel_style.gd")

const FONT_DIR := "res://assets/fonts/"

static var _font_cache: Dictionary = {}
static var _theme_cache: Dictionary = {}


static func normalize(id: String) -> String:
	if id == "light" or id == "dark" or id == "win98":
		return id
	if id == "98" or id == "helpdesk98" or id == "retro":
		return "win98"
	return "dark"


static func display_name(id: String) -> String:
	var cleaned := normalize(id)
	if cleaned == "light":
		return "Light"
	if cleaned == "win98":
		return "Help Desk '98"
	return "Dark"


static func short_name(id: String) -> String:
	var cleaned := normalize(id)
	if cleaned == "light":
		return "Light"
	if cleaned == "win98":
		return "'98"
	return "Dark"


static func tokens(id: String) -> Dictionary:
	var cleaned := normalize(id)
	if cleaned == "light":
		return _light()
	if cleaned == "win98":
		return _win98()
	return _dark()


static func col(pack: Dictionary, key: String) -> Color:
	return Color(str(pack.get(key, "#ffffff")))


static func build(id: String) -> Theme:
	var cleaned := normalize(id)
	if _theme_cache.has(cleaned):
		return _theme_cache[cleaned] as Theme
	var theme := _make(cleaned)
	_theme_cache[cleaned] = theme
	return theme


static func _font(file_name: String) -> Font:
	if _font_cache.has(file_name):
		return _font_cache[file_name] as Font
	var path := FONT_DIR + file_name
	var font := FontFile.new()
	var bytes := FileAccess.get_file_as_bytes(path)
	if bytes.is_empty():
		return ThemeDB.fallback_font
	font.data = bytes
	if "antialiasing" in font:
		font.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	_font_cache[file_name] = font
	return font


static func _make(id: String) -> Theme:
	var pack := tokens(id)
	var retro := id == "win98"
	var body := _font("DejaVuSans.ttf") if retro else _font("Inter-Regular.ttf")
	var body_bold := _font("DejaVuSans-Bold.ttf") if retro else _font("Inter-SemiBold.ttf")
	var heading := _font("PixelifySans-Regular.ttf") if retro else body_bold
	var mono := _font("JetBrainsMono-Regular.ttf")
	var radius := int(pack.get("radius", 8))
	var theme := Theme.new()
	theme.default_font = body
	theme.default_font_size = 14 if not retro else 13

	var text := col(pack, "text")
	var muted := col(pack, "muted")
	var faint := col(pack, "faint")
	var accent := col(pack, "accent")
	var accent_ink := col(pack, "accent-ink")
	var surface := col(pack, "surface")
	var surface2 := col(pack, "surface2")
	var inset := col(pack, "inset")
	var border := col(pack, "border")
	var border_strong := col(pack, "border-strong")
	var header := col(pack, "header")
	var header_text := col(pack, "header-text")
	var header_field := col(pack, "header-field")
	var header_field_text := col(pack, "header-field-text")
	var chrome := col(pack, "chrome")
	var chrome_text := col(pack, "chrome-text")
	var tab_active := col(pack, "tab-active")
	var danger := col(pack, "danger")
	var warn := col(pack, "warn")
	var ok := col(pack, "ok")
	var info := col(pack, "info")
	var accent_soft := col(pack, "accent-soft")
	var key_bg := col(pack, "key-bg")
	var key_border := col(pack, "key-border")

	theme.set_color("font_color", "Label", text)
	theme.set_font("font", "Label", body)
	theme.set_font_size("font_size", "Label", theme.default_font_size)
	theme.set_color("font_color", "Button", text)
	theme.set_color("font_hover_color", "Button", text)
	theme.set_color("font_pressed_color", "Button", text)
	theme.set_color("font_disabled_color", "Button", faint)
	theme.set_font("font", "Button", body)
	theme.set_color("font_color", "CheckButton", text)
	theme.set_color("font_color", "LineEdit", text)
	theme.set_color("font_placeholder_color", "LineEdit", faint)
	theme.set_color("font_color", "RichTextLabel", text)
	theme.set_color("default_color", "RichTextLabel", text)
	theme.set_font("normal_font", "RichTextLabel", body)
	theme.set_color("font_color", "OptionButton", text)

	_vary_label(theme, "MutedLabel", muted, body, 12)
	_vary_label(theme, "FaintLabel", faint, body, 12)
	_vary_label(theme, "AccentLabel", accent, body_bold, 12)
	_vary_label(theme, "DangerLabel", danger, body, 12)
	_vary_label(theme, "WarnLabel", warn, body_bold, 12)
	_vary_label(theme, "OkLabel", ok, body_bold, 12)
	_vary_label(theme, "InfoLabel", info, body, 12)
	_vary_label(theme, "HeaderLabel", header_text, body, 13)
	_vary_label(theme, "ChromeLabel", chrome_text, body, 12)
	_vary_label(theme, "TitleLabel", text, heading, 18 if not retro else 20)
	_vary_label(theme, "BrandLabel", header_text if not retro else text, heading, 20 if not retro else 22)
	_vary_label(theme, "MonoLabel", text, mono, 13)
	_vary_label(theme, "MonoMuted", muted, mono, 12)
	_vary_label(theme, "HeaderMono", header_text, mono, 13)

	var flat_btn := _box(id, surface, border, radius, 1, 8)
	var flat_hover := _box(id, surface2, accent, radius, 1, 8)
	theme.set_stylebox("normal", "Button", flat_btn)
	theme.set_stylebox("hover", "Button", flat_hover)
	theme.set_stylebox("pressed", "Button", flat_hover)
	theme.set_stylebox("disabled", "Button", _box(id, surface2, border, radius, 1, 8))
	theme.set_stylebox("focus", "Button", flat_hover)

	_vary_button(theme, "PrimaryButton", _box(id, accent, accent, radius, 0, 10), _box(id, accent.lightened(0.08), accent, radius, 0, 10), accent_ink, body_bold)
	_vary_button(theme, "GhostButton", _box(id, surface, border, radius, 1, 8), _box(id, surface2, accent, radius, 1, 8), text, body)
	_vary_button(theme, "ChoiceButton", _box(id, surface2, border, radius, 1, 10), _box(id, accent_soft, accent, radius, 1, 10), text, body)
	_vary_button(theme, "ChoiceButtonOn", _box(id, accent_soft, accent, radius, 1, 10), _box(id, accent_soft, accent, radius, 1, 10), text, body_bold)
	_vary_button(theme, "HeaderButton", _box(id, header_field, header_field, radius, 0, 8), _box(id, header_field.lightened(0.08), accent, radius, 1, 8), header_field_text, body)
	_vary_button(theme, "TabActive", _box(id, tab_active, border, 0, 0, 8), _box(id, tab_active, border, 0, 0, 8), text, body_bold)
	_vary_button(theme, "TabIdle", _box(id, chrome, chrome, 0, 0, 8), _box(id, chrome.lightened(0.06), border, 0, 0, 8), chrome_text, body)
	_vary_button(theme, "RailButton", _box(id, col(pack, "rail"), col(pack, "rail"), 0, 0, 2), _box(id, accent_soft, accent, radius, 0, 2), col(pack, "rail-icon"), body)
	_vary_button(theme, "RailButtonOn", _box(id, accent_soft, accent, radius, 0, 2), _box(id, accent_soft, accent, radius, 0, 2), text, body_bold)

	theme.set_stylebox("panel", "PanelContainer", _box(id, surface, border, radius, 1, 8))
	_vary_panel(theme, "SurfacePanel", _box(id, surface, border, radius, 1, 8))
	_vary_panel(theme, "Surface2Panel", _box(id, surface2, border, radius, 1, 6))
	_vary_panel(theme, "InsetPanel", _sunken_or_box(id, inset, border_strong, radius))
	_vary_panel(theme, "ChromePanel", _box(id, chrome, chrome, 0, 0, 0))
	_vary_panel(theme, "HeaderPanel", _box(id, header, header, 0, 0, 0))
	_vary_panel(theme, "RailPanel", _box(id, col(pack, "rail"), col(pack, "rail"), 0, 0, 0))
	_vary_panel(theme, "StatusPanel", _box(id, col(pack, "status"), border, 0, 0, 0))
	_vary_panel(theme, "PopupCard", _box(id, surface, border_strong, radius, 1, 10))
	_vary_panel(theme, "DropZone", _box(id, surface2, border, radius, 1, 6))
	_vary_panel(theme, "DropZoneHot", _box(id, accent_soft, accent, radius, 1, 6))
	_vary_panel(theme, "NewFact", _box(id, col(pack, "new"), col(pack, "new-border"), radius, 1, 6))
	_vary_panel(theme, "AccentSoft", _box(id, accent_soft, accent, radius, 1, 6))
	_vary_panel(theme, "WarnSoft", _box(id, col(pack, "warn-soft"), warn, radius, 1, 6))
	_vary_panel(theme, "DangerSoft", _box(id, col(pack, "danger-soft"), danger, radius, 1, 6))
	_vary_panel(theme, "KeyCap", _box(id, key_bg, key_border, 3 if radius > 0 else 0, 1, 3))

	var field := _sunken_or_box(id, inset, border_strong, radius)
	var field_focus := _sunken_or_box(id, inset, accent, radius)
	theme.set_stylebox("normal", "LineEdit", field)
	theme.set_stylebox("focus", "LineEdit", field_focus)
	theme.set_stylebox("read_only", "LineEdit", field)
	_vary_line(theme, "HeaderEdit", _box(id, header_field, header_field, radius, 0, 8), _box(id, header_field, accent, radius, 1, 8), header_field_text, faint, body)

	theme.set_stylebox("panel", "PopupPanel", _box(id, surface, border, radius, 1, 8))
	return theme


static func _vary_label(theme: Theme, type_name: String, color: Color, font: Font, size: int) -> void:
	theme.set_type_variation(type_name, "Label")
	theme.set_color("font_color", type_name, color)
	theme.set_font("font", type_name, font)
	theme.set_font_size("font_size", type_name, size)


static func _vary_button(theme: Theme, type_name: String, normal: StyleBox, hover: StyleBox, font_color: Color, font: Font) -> void:
	theme.set_type_variation(type_name, "Button")
	theme.set_stylebox("normal", type_name, normal)
	theme.set_stylebox("hover", type_name, hover)
	theme.set_stylebox("pressed", type_name, hover)
	theme.set_stylebox("disabled", type_name, normal)
	theme.set_stylebox("focus", type_name, hover)
	theme.set_color("font_color", type_name, font_color)
	theme.set_color("font_hover_color", type_name, font_color)
	theme.set_color("font_pressed_color", type_name, font_color)
	theme.set_color("font_disabled_color", type_name, font_color.darkened(0.25))
	theme.set_font("font", type_name, font)


static func _vary_panel(theme: Theme, type_name: String, box: StyleBox) -> void:
	theme.set_type_variation(type_name, "PanelContainer")
	theme.set_stylebox("panel", type_name, box)


static func _vary_line(theme: Theme, type_name: String, normal: StyleBox, focus: StyleBox, font_color: Color, placeholder: Color, font: Font) -> void:
	theme.set_type_variation(type_name, "LineEdit")
	theme.set_stylebox("normal", type_name, normal)
	theme.set_stylebox("focus", type_name, focus)
	theme.set_stylebox("read_only", type_name, normal)
	theme.set_color("font_color", type_name, font_color)
	theme.set_color("font_placeholder_color", type_name, placeholder)
	theme.set_font("font", type_name, font)


static func _box(id: String, fill: Color, border: Color, radius: int, border_w: int, margin: int) -> StyleBox:
	if id == "win98":
		var bevel = _Bevel.new()
		bevel.fill = fill
		bevel.pad = float(maxi(margin, 4))
		bevel.sunken = false
		return bevel
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = margin
	sb.content_margin_right = margin
	sb.content_margin_top = margin
	sb.content_margin_bottom = margin
	if id == "light":
		sb.shadow_color = Color(0.08, 0.16, 0.24, 0.08)
		sb.shadow_size = 2
		sb.shadow_offset = Vector2(0, 1)
	return sb


static func _sunken_or_box(id: String, fill: Color, border: Color, radius: int) -> StyleBox:
	if id == "win98":
		var bevel = _Bevel.new()
		bevel.fill = fill
		bevel.pad = 6.0
		bevel.sunken = true
		return bevel
	return _box(id, fill, border, radius, 1, 8)


static func _light() -> Dictionary:
	return {
		"bg": "#e9edf1",
		"surface": "#ffffff",
		"surface2": "#f5f7f9",
		"inset": "#eef2f5",
		"border": "#d3dae1",
		"border-strong": "#b5c0ca",
		"text": "#1b2833",
		"muted": "#5d6e7d",
		"faint": "#8796a3",
		"chrome": "#dfe5ea",
		"chrome-text": "#2b3a47",
		"tab-active": "#ffffff",
		"header": "#0d2b3b",
		"header-text": "#eaf3f7",
		"header-field": "#16394c",
		"header-field-text": "#cfe0e8",
		"rail": "#12384c",
		"rail-icon": "#8db3c3",
		"rail-active": "#1fb594",
		"accent": "#0f8f7a",
		"accent-ink": "#ffffff",
		"accent-soft": "#dff3ee",
		"info": "#1d67b0",
		"info-soft": "#e3eefa",
		"ok": "#1b9a6b",
		"warn": "#c27a00",
		"warn-soft": "#fdf0d5",
		"danger": "#cf3b3b",
		"danger-soft": "#fbe3e3",
		"new": "#fff4c2",
		"new-border": "#e3b400",
		"track": "#dde4ea",
		"status": "#d7dee4",
		"radius": 8,
		"key-bg": "#ffffff",
		"key-border": "#b5c0ca",
	}


static func _dark() -> Dictionary:
	return {
		"bg": "#0b1118",
		"surface": "#141d27",
		"surface2": "#192431",
		"inset": "#0f1720",
		"border": "#27374a",
		"border-strong": "#3a4e66",
		"text": "#e6edf2",
		"muted": "#93a5b6",
		"faint": "#677a8c",
		"chrome": "#0a0f15",
		"chrome-text": "#b8c6d3",
		"tab-active": "#141d27",
		"header": "#0e1822",
		"header-text": "#e6edf2",
		"header-field": "#182635",
		"header-field-text": "#a9bbc9",
		"rail": "#0c141c",
		"rail-icon": "#6f8799",
		"rail-active": "#3dba9c",
		"accent": "#3dba9c",
		"accent-ink": "#06231c",
		"accent-soft": "#143a34",
		"info": "#6db2ef",
		"info-soft": "#142d45",
		"ok": "#4ad29e",
		"warn": "#e8a838",
		"warn-soft": "#3a2c10",
		"danger": "#ef6262",
		"danger-soft": "#40181a",
		"new": "#2c3a17",
		"new-border": "#c9d24a",
		"track": "#0b121a",
		"status": "#0a0f15",
		"radius": 8,
		"key-bg": "#1d2b3a",
		"key-border": "#3a4e66",
	}


static func _win98() -> Dictionary:
	return {
		"bg": "#008080",
		"surface": "#c0c0c0",
		"surface2": "#d4d0c8",
		"inset": "#ffffff",
		"border": "#808080",
		"border-strong": "#000000",
		"text": "#000000",
		"muted": "#404040",
		"faint": "#6a6a6a",
		"chrome": "#000080",
		"chrome-text": "#ffffff",
		"tab-active": "#c0c0c0",
		"header": "#c0c0c0",
		"header-text": "#000000",
		"header-field": "#ffffff",
		"header-field-text": "#000000",
		"rail": "#c0c0c0",
		"rail-icon": "#000000",
		"rail-active": "#000080",
		"accent": "#000080",
		"accent-ink": "#ffffff",
		"accent-soft": "#d0d8f0",
		"info": "#0000c0",
		"info-soft": "#d8e4f8",
		"ok": "#007a00",
		"warn": "#a35f00",
		"warn-soft": "#fff1c0",
		"danger": "#c00000",
		"danger-soft": "#ffd8d8",
		"new": "#ffff80",
		"new-border": "#a09000",
		"track": "#ffffff",
		"status": "#c0c0c0",
		"radius": 0,
		"key-bg": "#c0c0c0",
		"key-border": "#000000",
	}
