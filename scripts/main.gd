extends Control
## Boot root: Clock In → Monday desk queue → end-of-day or death.


const _CallData = preload("res://scripts/call_data.gd")
const _DeskHud = preload("res://scripts/desk_hud.gd")
const _DaySummary = preload("res://scripts/day_summary.gd")
const _DeathScreen = preload("res://scripts/death_screen.gd")

var _shift: Dictionary = {}
var _queue: Array = []
var _index: int = 0
var _desk = null
var _mode: String = "title"


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	GameState.shift_failed.connect(_on_shift_failed)
	if not get_viewport().size_changed.is_connected(_apply_monitor_layout):
		get_viewport().size_changed.connect(_apply_monitor_layout)
	if not SecondDisplay.layout_changed.is_connected(_apply_monitor_layout):
		SecondDisplay.layout_changed.connect(_apply_monitor_layout)
	_show_shift_start()


func _apply_monitor_layout() -> void:
	var split := SecondDisplay.desk_is_split()
	for child in get_children():
		if not (child is Control):
			continue
		child.anchor_left = 0.0
		child.anchor_top = 0.0
		child.anchor_bottom = 1.0
		child.anchor_right = 0.5 if split else 1.0
		child.offset_left = 0.0
		child.offset_top = 0.0
		child.offset_right = 0.0
		child.offset_bottom = 0.0


func _show_shift_start() -> void:
	_mode = "title"
	_desk = null
	_clear_children()
	await get_tree().process_frame
	var scene: PackedScene = load("res://scenes/shift_start.tscn")
	if scene == null:
		_show_boot_error("Could not load shift_start.tscn")
		return
	var screen: Control = scene.instantiate()
	if screen.get_script() == null:
		_show_boot_error("shift_start.gd failed to parse — check Godot version / Output")
		return
	screen.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	screen.shift_started.connect(_on_shift_started)
	add_child(screen)
	_apply_monitor_layout()


func _on_shift_started() -> void:
	call_deferred("_boot_day")


func _boot_day() -> void:
	_mode = "desk"
	_desk = null
	_shift = _CallData.read_json(GameState.shift_file())
	_queue = _shift.get("calls", [])
	if _queue.is_empty():
		_show_boot_error("This shift has no calls.")
		return
	_index = 0
	_clear_children()
	await get_tree().process_frame
	if _mode != "desk":
		return
	GameState.begin_day(_shift)
	_mount_desk()


func _mount_desk() -> void:
	var scene: PackedScene = load("res://scenes/desk_hud.tscn")
	if scene == null:
		_show_boot_error("Could not load desk_hud.tscn")
		return
	var inst: Node = scene.instantiate()
	var desk = inst
	if desk == null or desk.get_script() != _DeskHud:
		if inst != null:
			inst.queue_free()
		_show_boot_error(
			"desk_hud.gd failed to parse.\nUse Godot 4.3+ (or 4.1+ with this build).\nSee Output for the parse error."
		)
		return
	desk.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	desk.call_finished.connect(_on_call_finished)
	desk.break_finished.connect(_on_break_finished)
	_desk = desk
	add_child(desk)
	_apply_monitor_layout()
	_push_call()


func _push_call() -> void:
	if _mode != "desk" or _desk == null or not is_instance_valid(_desk):
		return
	if _index < 0 or _index >= _queue.size():
		return
	var last: bool = _index >= _queue.size() - 1
	_desk.set_queue_info(_index + 1, _queue.size(), last)
	_desk.start_call(str(_queue[_index]))


func _on_call_finished(_grade: Dictionary) -> void:
	if _mode != "desk":
		return
	_index += 1
	if _index >= _queue.size():
		_mode = "summary"
		call_deferred("_boot_summary")
	elif _desk != null and is_instance_valid(_desk):
		_desk.start_break()


func _on_break_finished() -> void:
	if _mode != "desk":
		return
	_push_call()


func _on_shift_failed() -> void:
	if _mode != "desk":
		return
	_mode = "death"
	call_deferred("_boot_death")


func _boot_summary() -> void:
	var payload: Dictionary = GameState.bank_day()
	_desk = null
	_clear_children()
	await get_tree().process_frame
	var screen = _DaySummary.new()
	screen.clocked_out.connect(func() -> void: call_deferred("_show_shift_start"))
	screen.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(screen)
	_apply_monitor_layout()
	screen.setup(payload)


func _boot_death() -> void:
	GameState.note_death()
	var snap: Dictionary = GameState.death_snapshot()
	_desk = null
	_clear_children()
	await get_tree().process_frame
	var screen = _DeathScreen.new()
	screen.restart_morning.connect(func() -> void: call_deferred("_boot_day"))
	screen.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(screen)
	_apply_monitor_layout()
	screen.setup(snap)


func _clear_children() -> void:
	for child in get_children():
		child.queue_free()


func _show_boot_error(message: String) -> void:
	push_error(message)
	var bg := ColorRect.new()
	bg.color = Color("121820")
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(bg)
	var label := Label.new()
	label.text = "Service Desk boot error\n\n%s" % message
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_color_override("font_color", Color("e0a030"))
	add_child(label)
