extends PanelContainer
## Movable HelpNow widget. Accepts a drop on its body and draws no per-frame work.


var widget_id: String = ""
var desk: Node = null
var handle: Control = null
var outline: Control = null
var tag: Label = null


func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_STOP


func set_edit_mode(on: bool) -> void:
	if handle:
		handle.visible = on
	if outline:
		outline.visible = on
		if on:
			outline.queue_redraw()
	if tag:
		tag.visible = on


func _can_drop_data(_at: Vector2, data) -> bool:
	if desk == null or not desk._editing:
		return false
	return typeof(data) == TYPE_STRING and str(data) != ""


func _drop_data(at: Vector2, data) -> void:
	var col := ""
	var parent := get_parent()
	if parent != null and parent.get("column_id") != null:
		col = str(parent.column_id)
	var idx := 0
	if parent != null:
		for child in parent.get_children():
			if child == self:
				break
			if child.has_meta("widget_id"):
				idx += 1
	if at.y > size.y * 0.5:
		idx += 1
	if desk:
		desk.place_widget(str(data), col, idx)
