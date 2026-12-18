extends Node3D
## Look and cost check for the imported Meshy models, in Market Street daylight.
## Models face -Z like everything in the game; here they are turned to face the camera.
##   godot --path . res://tests/model_test.tscn -- --out=/some/dir
## Prints fps per quality with the models shown and hidden, their triangles, and saves two stills.

const MODELS := [
	["res://assets/models/wall_fort_01.tscn", Vector3(0, 0, -4.5), 0.0],
	["res://assets/models/veh_auto_01.tscn", Vector3(3.2, 0, -0.6), PI - 0.6],
	["res://assets/models/hero_01_commando.tscn", Vector3(-0.9, 0, 0.6), PI + 0.35],
	["res://assets/models/goon_01_street.tscn", Vector3(0.7, 0, 0.2), PI - 0.3],
]

var cam := Camera3D.new()
var models: Array[Node3D] = []


func _ready() -> void:
	Game.testing = true
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var out := "/tmp"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	add_child(LevelData.day(LevelData.LOOKS[0]))
	add_child(LevelData.key_light(LevelData.LOOKS[0]))
	LevelData.road(self, [[Vector3(0, -0.1, 0), Vector3(40, 0.2, 40)]])
	MeshKit.shader("road").set_shader_parameter("shade_on", 0.0)
	var tris := 0
	for m in MODELS:
		var n: Node3D = load(m[0]).instantiate()
		n.position = m[1]
		n.rotation.y = m[2]
		add_child(n)
		models.append(n)
		var mesh: Mesh = (n.get_node("Mesh") as MeshInstance3D).mesh
		var t := mesh.get_faces().size() / 3
		tris += t
		print("%-18s %6d tris  %s m" % [n.name, t, mesh.get_aabb().size.snapped(Vector3.ONE * 0.01)])
	print("models total       %6d tris (x2 drawn: toon pass + outline pass)" % tris)
	cam.fov = 68.0
	add_child(cam)
	cam.make_current()

	_frame(Vector3(0.6, 2.4, 7.2), Vector3(0.6, 1.3, -1.0))
	for q in [Quality.HIGH, Quality.MEDIUM, Quality.LOW]:
		Game.quality = q
		Quality.apply(get_viewport())
		await measure(Quality.NAMES[q], true)
		await measure(Quality.NAMES[q] + " -models", false)
	Game.quality = Quality.HIGH
	Quality.apply(get_viewport())
	await still(out.path_join("models_overview.png"))
	_frame(Vector3(0.1, 1.45, 3.1), Vector3(0.1, 1.05, 0.2))
	await still(out.path_join("models_closeup.png"))
	get_tree().quit()


func _frame(from: Vector3, at: Vector3) -> void:
	cam.look_at_from_position(from, at)


func measure(what: String, show: bool) -> void:
	for m in models:
		m.visible = show
	for i in 10:
		await get_tree().process_frame
	var t := Time.get_ticks_usec()
	for n in 120:
		await get_tree().process_frame
	var ms := (Time.get_ticks_usec() - t) / 120000.0
	print("%-16s %5.2f ms  %4.0f fps  %3d draws  %4dk tris  %s" % [what, ms, 1000.0 / ms, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, get_viewport().size])
	for m in models:
		m.visible = true


func still(path: String) -> void:
	for i in 6:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
