extends Node
## Art check for step 6: the missile in flight and a chain reaction, as stills.
##   godot --path . res://tests/fx_shots.tscn -- /some/dir

func _ready() -> void:
	Game.testing = true
	Game.avatar_id = 0
	var out := OS.get_cmdline_user_args()[0]
	var l := Level.new()
	add_child(l)
	Quality.apply(get_viewport())
	l.start()
	l.time_left = 999.0
	l.player.pitch = -0.02
	for i in 30:
		await get_tree().process_frame
	l.player._fire()
	l.missile.autopilot = Vector3(1.5, 1.0, -27)
	for i in 400:
		await get_tree().physics_frame
		if l.missile and l.missile.global_position.z < -4.0:
			break
	await still(out + "/fx_missile.png")
	while l.missile:
		await get_tree().physics_frame
	for n in 4:
		await get_tree().create_timer([0.18, 0.25, 0.4, 0.8][n], true, false, true).timeout
		await still(out + "/fx_boom%d.png" % n)
	get_tree().quit()


func still(path: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
