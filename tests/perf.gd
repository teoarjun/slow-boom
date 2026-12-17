extends Node
## Frame time on the real GPU for each quality level, HUD included:
##   godot --path . res://tests/perf.tscn

func _ready() -> void:
	Game.testing = true
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var l := Level.new()
	add_child(l)
	var h := Hud.new()
	h.level = l
	add_child(h)
	l.start()
	for q in [Quality.HIGH, Quality.MEDIUM, Quality.LOW]:
		Game.quality = q
		Quality.apply(get_viewport())
		await measure(["low", "medium", "high"][q])
	get_tree().quit()


func measure(what: String) -> void:
	for i in 6:
		await get_tree().process_frame
	var t := Time.get_ticks_usec()
	for n in 90:
		await get_tree().process_frame
	var ms := (Time.get_ticks_usec() - t) / 90000.0
	var v := get_viewport()
	print("%-6s %5.1f ms  %3.0f fps  %d draws  %dk tris  %s" % [what, ms, 1000.0 / ms, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, v.size])
