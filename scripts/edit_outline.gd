extends Control
## Dashed widget outline drawn while Edit layout is on.


var color := Color("3dba9c")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _draw() -> void:
	var w := size.x
	var h := size.y
	if w < 4.0 or h < 4.0:
		return
	_dash(Vector2(1, 1), Vector2(w - 1, 1))
	_dash(Vector2(1, h - 1), Vector2(w - 1, h - 1))
	_dash(Vector2(1, 1), Vector2(1, h - 1))
	_dash(Vector2(w - 1, 1), Vector2(w - 1, h - 1))


func _dash(a: Vector2, b: Vector2) -> void:
	var length := a.distance_to(b)
	if length < 1.0:
		return
	var dir := (b - a) / length
	var dash := 7.0
	var gap := 4.0
	var t := 0.0
	while t < length:
		var t2 := t + dash
		if t2 > length:
			t2 = length
		draw_line(a + dir * t, a + dir * t2, color, 1.5, true)
		t = t2 + gap
