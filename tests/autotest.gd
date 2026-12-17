extends Node
## Plays the real game with simulated input and checks the rules.
##   godot --headless --path . res://tests/autotest.tscn
## Add `-- --shots=/some/dir` (without --headless) to also save screenshots.

var main: Main
var fails := 0
var passes := 0
var shots_dir := ""


func _ready() -> void:
	Game.testing = true
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)  # hidden windows are throttled otherwise
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			shots_dir = a.trim_prefix("--shots=")
	main = load("res://main.tscn").instantiate()
	get_tree().root.add_child.call_deferred(main)
	await main.ready
	await run()
	print("fps at end: %d" % Engine.get_frames_per_second())
	print("\n%d passed, %d failed" % [passes, fails])
	get_tree().quit(1 if fails else 0)


func check(ok: bool, what: String) -> void:
	if ok:
		passes += 1
	else:
		fails += 1
	print(("  ok    " if ok else "  FAIL  ") + what)


func secs(t: float) -> void:
	await get_tree().create_timer(t, true, false, true).timeout


func snap(id: String) -> void:
	if shots_dir == "":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [shots_dir, id])


func click() -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = Vector2(640, 300)
		Input.parse_input_event(e)
		await get_tree().physics_frame


func key(code: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = code
	e.keycode = code
	e.pressed = down
	Input.parse_input_event(e)


func touch(i: int, at: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = at
	e.pressed = down
	Input.parse_input_event(e)


func drag(i: int, at: Vector2, by: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = at
	e.relative = by
	Input.parse_input_event(e)


## Stand at `from`, look at `at`, click, fly the missile through `via` points into `at`.
func shoot_at(from: Vector3, at: Vector3, via := [], tag := "") -> int:
	var l := main.level
	var before := l.goons_down
	l.player.global_position = from
	l.player.velocity = Vector3.ZERO
	var d: Vector3 = (via[0] if via else at) - l.player.head()
	l.player.yaw = atan2(-d.x, -d.z)
	l.player.pitch = asin(d.normalized().y)
	await get_tree().physics_frame
	await get_tree().physics_frame
	await click()
	for i in 10:
		if l.missile:
			break
		await get_tree().physics_frame
	if l.missile == null:
		return -1
	var path := via + [at]
	var n := 0
	l.missile.exploded.connect(func(at_pos: Vector3): print("        hit at %.1v after %d ticks" % [at_pos, n]))
	while is_instance_valid(l.missile):
		while path.size() > 1 and l.missile.global_position.distance_to(path[0]) < 3.5:
			path.pop_front()
		l.missile.autopilot = path[0]
		n += 1
		if n == 50 and tag:
			await snap(tag + "_flight")
		await get_tree().physics_frame
	if tag:
		for k in 3:
			await secs(0.45)
			await snap("%s_boom%d" % [tag, k])
	while is_instance_valid(l) and not l.over and not l.player.active:
		await get_tree().physics_frame
	if tag:
		await secs(0.5)
		await snap(tag + "_stars")
	return l.goons_down - before


func run() -> void:
	print("Menu and avatars")
	await secs(0.5)
	var skeletons := {}
	for i in AvatarDefs.HEROES.size():
		main.menu._spin = PI if i % 2 == 0 else 0.35
		await secs(0.35)
		await snap("menu_%d" % i)
		skeletons[main.menu._avatar.skel.get_bone_count()] = true
		main.menu._change(1)
	check(skeletons.size() == 1 and Game.avatar_id < AvatarDefs.HEROES.size(), "all avatars swap on one shared skeleton")

	print("Intro")
	main.menu.start.emit(0)
	await secs(2.0)
	check(main.level != null and main.level.id == 2 and main._caption.text != "", "intro flies over the airport with captions")
	await snap("intro")
	await click()
	for i in 600:
		if main.level and main.level.id == 0:
			break
		await get_tree().process_frame
	await secs(0.3)
	var l := main.level
	check(l.id == 0 and l.running and l.player.active, "click skips intro into street 1")

	print("Movement and camera")
	var z := l.player.global_position.z
	var t0 := l.time_left
	key(KEY_W, true)
	await secs(1.0)
	await snap("run_back")
	key(KEY_W, false)
	check(z - l.player.global_position.z > 4.0, "W runs forward (%.1f m)" % (z - l.player.global_position.z))
	check(l.time_left < t0, "timer is counting down")
	key(KEY_S, true)
	await secs(0.6)
	var facing := -l.player.avatar.global_basis.z
	check(facing.z > 0.7, "running back turns the hero to face the camera")
	await snap("run_front")
	key(KEY_S, false)
	key(KEY_V, true)
	await secs(0.5)
	await snap("front_view")
	key(KEY_V, false)
	await secs(0.2)

	print("Missile with real mouse input")
	l.player.yaw = 0.0
	l.player.pitch = 0.1
	await click()
	await secs(0.4)
	check(l.missile != null, "click fires a missile")
	check(Engine.time_scale < 0.5, "time slows in flight (x%.2f)" % Engine.time_scale)
	check(l.camera.global_position.distance_to(l.missile.global_position) < 5.0, "camera follows the missile")
	var h0 := l.missile.global_rotation.y
	var mm := InputEventMouseMotion.new()
	mm.relative = Vector2(-120, 0)
	Input.parse_input_event(mm)
	await secs(0.15)
	if l.missile:
		check(absf(angle_difference(h0, l.missile.global_rotation.y)) > 0.15, "mouse steers the missile")
		await click()
	await secs(0.2)
	check(l.missile == null, "second click detonates early")
	while not l.player.active:
		await get_tree().physics_frame
	await secs(1.2)
	check(is_equal_approx(Engine.time_scale, 1.0), "time returns to normal")

	print("Street 1: chains, buildings, stars, gate")
	main.play(0)
	await secs(0.3)
	l = main.level
	var k := await shoot_at(Vector3(0, 0.1, -5), Vector3(1.5, 0.9, -28), [], "s1")
	check(k >= 4, "one missile on rickshaws beats a group (%d)" % k)
	check(Level.stars_for(k) >= 2 and Level.stars_for(2) < Level.stars_for(6), "more goons per missile = more stars")
	var b: Building = null
	for n in l.get_children():
		if n is Building and n.cells.y >= 3 and n.global_position.z < -30 and n.global_position.z > -50:
			b = n
	var cells := b._alive.size()
	var face := b.global_position + b.global_basis.z * 2.9 + Vector3.UP * 2.0
	await shoot_at(Vector3(0, 0.1, b.global_position.z + 14), face, [], "building")
	check(b.broken and b._alive.size() < cells, "building breaks (%d -> %d cells)" % [cells, b._alive.size()])
	var g := Goon.new()
	g.level = l
	g.position = Vector3(0, 0.1, -8)
	l.add_child(g)
	var dk := MeshKit.new().box(Vector3.ZERO, Vector3.ONE, Color.RED)
	Debris.spawn(l, dk.mesh(), Vector3.ONE, Transform3D(Basis.IDENTITY, Vector3(0, 6, -8)), Vector3.DOWN * 4, true)
	await secs(1.0)
	check(not is_instance_valid(g) or not g.alive, "falling building chunk knocks out a goon")
	k = await shoot_at(Vector3(0, 0.1, -32), Vector3(-1, 0.9, -52))
	check(k >= 4, "cars + gas chain (%d)" % k)
	k = await shoot_at(Vector3(0, 0.1, -62), Vector3(-2.0, 1.0, -84), [Vector3(0, 1.6, -69), Vector3(-0.3, 1.6, -75)])
	check(k >= 3, "missile threads the gap in the wall (%d)" % k)
	if not l.gate.is_open:
		k = await shoot_at(Vector3(0, 0.1, -92), Vector3(-0.5, 0.9, -113.5))
	check(l.gate.is_open, "gate opens at quota (%d/%d)" % [l.goons_down, l.goons_total])
	l.player.global_position = Vector3(3, 0.1, -88)
	l.player.yaw = 0.35
	await secs(0.7)
	await snap("landmark_palace")
	l.player.global_position = Vector3(0, 0.1, -134)
	l.player.yaw = 0.0
	key(KEY_W, true)
	await secs(1.2)
	key(KEY_W, false)
	check(l.over and main.level == l, "walking through the gate wins")
	await secs(1.8)
	await snap("result")
	check(Game.best_stars.get(0, 0) >= 1, "street 1 gave %d stars, %d missiles" % [Game.best_stars.get(0, 0), l.shots])

	print("Street 2: round the corner")
	main.play(1)
	await secs(0.6)
	l = main.level
	await snap("street2")
	k = await shoot_at(Vector3(0, 0.1, -42), Vector3(28, 0.9, -67.5), [Vector3(0, 3, -56), Vector3(5, 2.5, -65), Vector3(14, 2, -67.5)], "corner")
	check(k >= 3, "missile turns the corner into hidden goons (%d)" % k)

	if DisplayServer.get_name() == "headless":
		print("Touch controls: SKIPPED (needs a real window)")
	else:
		await touch_test()

	print("Losing")
	main.play(0)
	await secs(0.2)
	main.level.time_left = 0.3
	await secs(0.8)
	check(main.level.over, "timer at zero loses")
	main.play(0)
	await secs(0.2)
	main.level.player.hurt(200)
	await secs(0.2)
	check(main.level.over, "no health loses")

	print("Airport")
	main.play(2)
	await secs(0.4)
	l = main.level
	await snap("airport_start")
	check(get_tree().get_nodes_in_group("hostages").size() == 6 and l.bomb != null, "bomb and 6 hostages present")
	k = await shoot_at(Vector3(6, 0.1, -38), Vector3(12, 1, -54))
	check(l.over, "blast near hostages fails the mission")
	main.play(2)
	await secs(0.3)
	l = main.level
	await shoot_at(Vector3(7, 0.1, -44), Vector3(0, 1.2, -50))
	check(l.over, "hitting the bomb fails the mission")
	main.play(2)
	await secs(0.3)
	l = main.level
	var at := [[Vector3(0, 0.1, 8), Vector3(0, 1, -15)], [Vector3(6, 0.1, -12), Vector3(23, 1, -30)], [Vector3(-6, 0.1, -10), Vector3(-22, 1, -24)], [Vector3(10, 0.1, -20), Vector3(0, 1, -39)], [Vector3(30, 0.1, -32), Vector3(37.5, 1, -49.5)]]
	for i in at.size():
		k = await shoot_at(at[i][0], at[i][1], [], "airport" if i == 1 else "")
		print("        shot %d: %d goons" % [i + 1, k])
		if l.over:
			break
	var tries := 0
	while not l.over and not l.bomb.armed and tries < 5:
		tries += 1
		for q in get_tree().get_nodes_in_group("goons"):
			if l.is_ancestor_of(q) and q.alive:
				var p: Vector3 = q.global_position
				await shoot_at(p + Vector3(0, 0.1, 14), p + Vector3.UP)
				break
	check(l.bomb.armed and not l.over, "careful shots leave hostages safe, bomb can be defused (%d/%d)" % [l.goons_down, l.goons_total])
	for q in get_tree().get_nodes_in_group("goons"):
		q.queue_free()
	l.player.global_position = Vector3(1.8, 0.1, -49)
	await secs(1.5)
	await snap("defuse")
	await secs(2.2)
	check(l.over and l.bomb._done, "standing in the ring defuses the bomb and wins")
	await secs(1.8)
	await snap("win")

func touch_test() -> void:
	print("Touch controls")
	main.play(0)
	await secs(0.2)
	var l := main.level
	var tc := TouchControls.new()
	tc.level = l
	main.add_child(tc)
	await secs(0.2)
	var z := l.player.global_position.z
	touch(0, Vector2(200, 500), true)
	drag(0, Vector2(200, 410), Vector2(0, -90))
	var yaw0 := l.player.yaw
	touch(1, Vector2(800, 300), true)
	drag(1, Vector2(700, 300), Vector2(-100, 0))
	await secs(0.8)
	await snap("touch")
	check(z - l.player.global_position.z > 2.0, "left thumb stick moves the hero")
	check(absf(angle_difference(yaw0, l.player.yaw)) > 0.1, "right thumb drag turns the camera")
	touch(0, Vector2(200, 410), false)
	touch(1, Vector2(700, 300), false)
	touch(2, tc._buttons().fire[0], true)
	touch(2, tc._buttons().fire[0], false)
	await secs(0.3)
	check(l.missile != null or l.shots == 1, "FIRE button launches a missile")
