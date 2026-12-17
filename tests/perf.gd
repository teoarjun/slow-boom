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
	for q in Quality.MAX_LEVEL + 1:
		Game.quality = q
		Quality.apply(l)
		await measure("quality %d" % q)
	get_tree().quit()


func measure(what: String) -> void:
	for i in 6:
		await get_tree().process_frame
	var t := Time.get_ticks_usec()
	for n in 90:
		await get_tree().process_frame
	var ms := (Time.get_ticks_usec() - t) / 90000.0
	print("%s  %5.1f ms  %3.0f fps" % [what, ms, 1000.0 / ms])
