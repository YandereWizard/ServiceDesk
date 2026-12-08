extends StyleBox
## Raised or sunken bevel used by the Help Desk '98 theme.
## Two-pixel light top/left and dark bottom/right, square corners.


var fill := Color("c0c0c0")
var light := Color("ffffff")
var light_inner := Color("dfdfdf")
var shade := Color("808080")
var dark := Color("000000")
var sunken: bool = false
var pad := 6.0


func _get_minimum_size() -> Vector2:
	return Vector2(pad * 2.0, pad * 2.0)


func _get_content_margin(_margin: int) -> float:
	return pad


func _draw(to_canvas_item: RID, rect: Rect2) -> void:
	var x := rect.position.x
	var y := rect.position.y
	var w := rect.size.x
	var h := rect.size.y
	if w < 2.0 or h < 2.0:
		return
	RenderingServer.canvas_item_add_rect(to_canvas_item, rect, fill)
	var hi: Color = light if not sunken else shade
	var hi2: Color = light_inner if not sunken else dark
	var lo: Color = shade if not sunken else light
	var lo2: Color = dark if not sunken else light_inner
	RenderingServer.canvas_item_add_rect(to_canvas_item, Rect2(x, y, w, 1), hi)
	RenderingServer.canvas_item_add_rect(to_canvas_item, Rect2(x + 1, y + 1, maxf(w - 2.0, 0.0), 1), hi2)
	RenderingServer.canvas_item_add_rect(to_canvas_item, Rect2(x, y, 1, h), hi)
	RenderingServer.canvas_item_add_rect(to_canvas_item, Rect2(x + 1, y + 1, 1, maxf(h - 2.0, 0.0)), hi2)
	RenderingServer.canvas_item_add_rect(to_canvas_item, Rect2(x, y + h - 1.0, w, 1), lo2)
	RenderingServer.canvas_item_add_rect(to_canvas_item, Rect2(x + 1, y + h - 2.0, maxf(w - 2.0, 0.0), 1), lo)
	RenderingServer.canvas_item_add_rect(to_canvas_item, Rect2(x + w - 1.0, y, 1, h), lo2)
	RenderingServer.canvas_item_add_rect(to_canvas_item, Rect2(x + w - 2.0, y + 1, 1, maxf(h - 2.0, 0.0)), lo)
