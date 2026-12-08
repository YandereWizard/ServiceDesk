extends PanelContainer
## Empty column space that accepts a widget drop while Edit layout is on.


var column_id: String = ""
var desk: Node = null


func _can_drop_data(_at: Vector2, data) -> bool:
	if desk == null or not desk._editing:
		return false
	if typeof(data) != TYPE_STRING or str(data) == "":
		return false
	theme_type_variation = "DropZoneHot"
	return true


func _drop_data(_at: Vector2, data) -> void:
	theme_type_variation = "DropZone"
	if desk:
		desk.place_widget(str(data), column_id, 99)


func _notification(what: int) -> void:
	if what == Node.NOTIFICATION_DRAG_END:
		theme_type_variation = "DropZone"
