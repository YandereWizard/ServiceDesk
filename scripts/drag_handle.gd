extends Control
## Six-dot drag handle. The preview is created once per drag, not per frame.


var widget_id: String = ""
var desk: Node = null


func _ready() -> void:
	custom_minimum_size = Vector2(18, 22)
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_DRAG
	tooltip_text = "Drag to move this widget"


func _get_drag_data(_at: Vector2):
	if desk == null or not desk._editing:
		return null
	var preview := Label.new()
	preview.text = widget_id
	set_drag_preview(preview)
	return widget_id


func _draw() -> void:
	var col := Color(0.55, 0.66, 0.74, 0.95)
	for r in 3:
		for c in 2:
			draw_circle(Vector2(5.0 + float(c) * 5.0, 5.0 + float(r) * 5.0), 1.35, col)
