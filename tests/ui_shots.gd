extends Node
## Art check: menu, HUD with touch buttons, missile view and result card.
##   godot --path . --resolution 1600x720 res://tests/ui_shots.tscn -- --out=/some/dir --touch

func _ready() -> void:
	Game.testing = true
	Game.avatar_id = 0
	var out := "/tmp"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	var main: Main = load("res://main.tscn").instantiate()
	add_child(main)
	await frames(50)
	await still(out + "/ui_menu.png")
	main.play(0)
	await frames(30)
	await still(out + "/ui_hud.png")
	main.level.player._fire()
	main.level.missile.autopilot = Vector3(1.5, 1.0, -27)
	await frames(14)
	await still(out + "/ui_missile.png")
	while main.level.missile:
		await get_tree().physics_frame
	main.level._win()
	await get_tree().create_timer(2.6, true, false, true).timeout
	await still(out + "/ui_result.png")
	get_tree().quit()


func frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func still(path: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
