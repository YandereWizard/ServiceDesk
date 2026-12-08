extends Node
## Renders the v2 alien and gun in all eight facings, plus the three guns aimed right.
## xvfb-run godot --path . res://tools/shot_gun_attach.tscn


func _ready() -> void:
	_run()


func _run() -> void:
	DirAccess.make_dir_recursive_absolute("/opt/cursor/artifacts")
	var vp := SubViewport.new()
	vp.size = Vector2i(960, 540)
	vp.disable_3d = true
	vp.transparent_bg = false
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var game = load("res://scripts/minigames/saucer_game.gd").new()
	vp.add_child(game)
	game.boot(null)
	game.set_autoplay(false)
	game.paused = true
	var grip: float = game.debug_grip_error()
	print("GRIP_ERROR ", grip)
	var names := ["down", "down-right", "right", "up-right", "up", "up-left", "left", "down-left"]
	for d in 8:
		var aim := PI * 0.5 - float(d) * TAU / 8.0
		game.debug_pose(480.0, 300.0, aim, 0, d % 2 == 1)
		await _grab(vp, "gun-facing-%d-%s" % [d, names[d]])
	var guns := ["blaster", "shotgun", "beam"]
	for g in 3:
		game.debug_pose(480.0, 300.0, 0.0, g, false)
		await _grab(vp, "gun-weapon-%s" % guns[g])
	print("GUN_SHOTS_DONE")
	get_tree().quit(0)


func _grab(vp: SubViewport, name: String) -> void:
	for _i in 2:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var tex: ViewportTexture = vp.get_texture()
	if tex == null:
		push_error("no texture for %s" % name)
		return
	var img: Image = tex.get_image()
	if img == null:
		push_error("no image for %s" % name)
		return
	var crop := img.get_region(Rect2i(400, 210, 160, 180))
	crop.save_png("/opt/cursor/artifacts/%s.png" % name)
	print("saved ", name)
