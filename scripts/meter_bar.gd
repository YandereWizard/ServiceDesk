extends Control
## Reused meter. Redraws only when the ratio, color, or segment mode changes.
## No nodes are created from _draw.


var ratio: float = 0.0
var segmented: bool = false
## When true, a high ratio is the danger end (stress). Patience leaves this false.
var invert: bool = false
var track := Color("0b121a")
var lo := Color("3dba9c")
var mid := Color("e8a838")
var hi := Color("e55a5a")
var use_force: bool = false
var force := Color("3dba9c")
var _drawn_ratio: float = -1.0
var _drawn_seg: bool = false
var _drawn_force: bool = false


func set_ratio(value: float) -> void:
	var next := clampf(value, 0.0, 1.0)
	if absf(next - ratio) < 0.003 and _drawn_seg == segmented and _drawn_force == use_force:
		return
	ratio = next
	queue_redraw()


func touch() -> void:
	_drawn_ratio = -1.0
	queue_redraw()


func _draw() -> void:
	_drawn_ratio = ratio
	_drawn_seg = segmented
	_drawn_force = use_force
	var s := size
	if s.x < 2.0 or s.y < 2.0:
		return
	draw_rect(Rect2(Vector2.ZERO, s), track, true)
	if ratio <= 0.001:
		return
	var fill := _fill_color()
	if segmented:
		var blocks := 14
		var gap := 2.0
		var bw := (s.x - gap * float(blocks - 1)) / float(blocks)
		if bw < 1.0:
			bw = 1.0
		var filled := int(ceil(ratio * float(blocks)))
		if filled > blocks:
			filled = blocks
		for i in filled:
			var x := float(i) * (bw + gap)
			draw_rect(Rect2(x, 1, bw, maxf(s.y - 2.0, 1.0)), fill, true)
	else:
		draw_rect(Rect2(0, 0, s.x * ratio, s.y), fill, true)


func _fill_color() -> Color:
	if use_force:
		return force
	if invert:
		if ratio >= 0.75:
			return hi
		if ratio >= 0.50:
			return mid
		return lo
	if ratio <= 0.30:
		return hi
	if ratio <= 0.60:
		return mid
	return lo
