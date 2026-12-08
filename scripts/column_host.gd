extends VBoxContainer
## Drop target for a layout column. Highlighting only toggles a theme variation.


var column_id: String = ""
var desk: Node = null
var drop_pad: Control = null
var _hot: bool = false


func _can_drop_data(_at: Vector2, data) -> bool:
	if desk == null or not desk._editing:
		return false
	if typeof(data) != TYPE_STRING or str(data) == "":
		return false
	_set_hot(true)
	return true


func _drop_data(at: Vector2, data) -> void:
	_set_hot(false)
	if desk == null:
		return
	desk.place_widget(str(data), column_id, _index_for(at))


func _notification(what: int) -> void:
	if what == Node.NOTIFICATION_DRAG_END:
		_set_hot(false)


func _index_for(at: Vector2) -> int:
	var i := 0
	for child in get_children():
		if not child.has_meta("widget_id"):
			continue
		var ctrl := child as Control
		if ctrl != null and at.y < ctrl.position.y + ctrl.size.y * 0.5:
			return i
		i += 1
	return i


func _set_hot(on: bool) -> void:
	if _hot == on or drop_pad == null:
		return
	_hot = on
	drop_pad.theme_type_variation = "DropZoneHot" if on else "DropZone"
