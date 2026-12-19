extends Node3D
## Look check for the sculpted models: every pose and paint job in Market Street daylight.
##   godot --path . res://tests/cast.tscn -- --out=/some/dir

func _ready() -> void:
	Game.testing = true
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)  # hidden windows are throttled to 1 fps
	var out := "/tmp"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	var look: Dictionary = LevelData.LOOKS[0].duplicate()
	look.dir = Vector3(-0.4, 0.7, 0.6)
	add_child(LevelData.day(look))
	add_child(LevelData.key_light(look))
	MeshKit.shader("road").set_shader_parameter("shade_on", 0.0)
	LevelData.road(self, [[Vector3(0, -0.1, 0), Vector3(60, 0.2, 60)]])
	var cam := Camera3D.new()
	cam.fov = 32.0
	add_child(cam)
	cam.make_current()
	# [definition, legs, arms, yaw]
	var sheets := {
		"hero": [[0, "idle", "relax", PI], [0, "idle", "launcher", PI - 0.5], [0, "run", "launcher", PI / 2], [0, "run", "relax", PI - 0.7], [0, "idle", "launcher", 0.0], [0, "jump", "launcher", PI + 0.6], [0, "idle", "hold", PI]],
		"goons": [[-1, "idle", "gun", PI], [-2, "idle", "gun", PI - 0.6], [-3, "run", "relax", PI - 0.8], [-1, "idle", "hands_up", PI], [-2, "run", "gun", PI / 2], [-3, "idle", "relax", 0.0]],
	}
	for s: String in sheets:
		var made := []
		for i in sheets[s].size():
			var d: Array = sheets[s][i]
			var av := Avatar.new()
			av.position = Vector3((i - (sheets[s].size() - 1) * 0.5) * 1.65, 0, 0)
			av.rotation.y = d[3]
			add_child(av)
			av.setup(AvatarDefs.HEROES[d[0]] if d[0] >= 0 else AvatarDefs.GOONS[-d[0] - 1])
			av.play_legs(d[1])
			av.play_arms(d[2])
			if d[2] in ["launcher", "gun"]:
				var w: Node3D = Player.launcher() if d[2] == "launcher" else Goon.rifle()
				w.position += av.def.get("grip", Vector3.ZERO)
				av.attach("Chest" if d[2] == "launcher" else "Wrist.R", w, d[2])
			made.append(av)
		for i in 40:
			await get_tree().process_frame
		cam.look_at_from_position(Vector3(0, 1.5, 11.0), Vector3(0, 0.95, 0))
		await still(out.path_join("cast_%s.png" % s))
		cam.look_at_from_position(Vector3(made[0].position.x, 1.6, 2.6), Vector3(made[0].position.x, 1.45, 0))
		await still(out.path_join("cast_%s_face.png" % s))
		for m in made:
			m.queue_free()
	for e in [["veh_auto_01", -1.8, 2.5], ["veh_auto_01", 1.8, -0.6]]:
		var n := Props.sculpt(e[0])
		n.position.x = e[1]
		n.rotation.y = e[2]
		add_child(n)
	var wall := Props.sculpt("wall_fort_01")
	wall.position.z = -6
	add_child(wall)
	cam.look_at_from_position(Vector3(0, 2.6, 12.0), Vector3(0, 1.3, 0))
	await still(out.path_join("cast_props.png"))
	get_tree().quit()


func still(path: String) -> void:
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
