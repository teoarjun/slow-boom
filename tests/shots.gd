extends Node
## Art check: stills of every level from fixed spots, no gameplay.
##   godot --path . res://tests/shots.tscn -- --out=/some/dir [--q=3] [--menu]

func _ready() -> void:
	Game.testing = true
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)  # hidden windows are throttled otherwise
	var out := "/tmp"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
		if a.begins_with("--q="):
			Game.quality = int(a.trim_prefix("--q="))
	var spots := [
		[0, "start", Vector3(0, 0.1, 10), 0.0, -0.05], [0, "goons", Vector3(0, 0.1, -19), 0.0, -0.1], [0, "wall", Vector3(0, 0.1, -60), 0.0, -0.02], [0, "palace", Vector3(3, 0.1, -88), 0.6, 0.05], [0, "gate", Vector3(0, 0.1, -121), 0.0, 0.08],
		[1, "start", Vector3(0, 0.1, 10), 0.0, -0.05], [1, "chhatri", Vector3(0, 0.1, -58), 0.0, 0.18], [1, "mandapa", Vector3(40, 0.1, -64), -0.15, 0.0], [1, "temple", Vector3(58, 0.1, -67), -PI / 2, 0.05],
		[2, "start", Vector3(0, 0.1, 12), 0.0, -0.05], [2, "bomb", Vector3(3, 0.1, -42), 0.2, 0.0], [2, "plane", Vector3(-12, 0.1, -20), 0.9, 0.05]]
	var main: Main = load("res://main.tscn").instantiate()
	add_child(main)
	for i in AvatarDefs.HEROES.size():
		Game.avatar_id = i
		main.menu._change(0)
		main.menu._select(i % 3, false)
		for n in 30:
			await get_tree().process_frame
		await still("%s/menu_%d.png" % [out, i])
	if "--menu" in OS.get_cmdline_user_args():
		get_tree().quit()
		return
	Game.avatar_id = 0
	main.queue_free()
	var l: Level
	for s in spots:
		if l == null or l.id != s[0]:
			if l:
				l.queue_free()
			l = Level.new()
			l.id = s[0]
			add_child(l)
			Quality.apply(get_viewport())
			l.start()
			l.time_left = 999.0
		l.player.global_position = s[2]
		l.player.yaw = s[3]
		l.player.pitch = s[4]
		l.player._face = s[3]
		for i in 16:
			await get_tree().process_frame
		await still("%s/%d_%s.png" % [out, s[0], s[1]])
	get_tree().quit()


func still(path: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
