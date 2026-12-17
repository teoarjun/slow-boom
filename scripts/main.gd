class_name Main
extends Node
## Screen flow: menu -> intro (first time) -> streets -> airport -> result cards.

const INTRO := [
	"This evening, %s..." % "Indraprastha Airport",
	"Criminals have attacked the airport!",
	"Passengers are hostages and the bomb is ticking.",
	"Get there through the city streets. Time is short!",
]
const CARD := 3.2

var level: Level
var hud: Hud
var menu: Menu
var _card: CanvasLayer
var _intro_t := -1.0
var _intro_seen := false
var _caption: Label


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if OS.is_debug_build() and not Game.testing:
		_fps_counter()
	show_menu()


## Debug builds only: frames per second, draw calls and triangles, bottom centre.
func _fps_counter() -> void:
	var c := CanvasLayer.new()
	c.layer = 50
	add_child(c)
	var l := Ui.label("", 18, Ui.AMBER, 600, HORIZONTAL_ALIGNMENT_CENTER)
	c.add_child(Ui.place(l, Vector2(0.5, 1), Vector2(-200, -32), Vector2(400, 28)))
	var t := Timer.new()
	t.wait_time = 0.5
	t.autostart = true
	t.ignore_time_scale = true
	t.timeout.connect(func():
		l.text = "%d FPS · %d draws · %dk tris" % [Engine.get_frames_per_second(), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000])
	c.add_child(t)


func _clear() -> void:
	for n in [level, hud, menu, _card]:
		if is_instance_valid(n):
			remove_child(n)
			n.queue_free()
	for n in get_children():
		if n is TouchControls:
			n.queue_free()
	level = null
	hud = null
	menu = null
	_card = null
	_intro_t = -1.0
	SlowMo.reset()
	Sfx.whoosh(false)
	get_tree().paused = false


func show_menu() -> void:
	_clear()
	Game.capture_mouse(false)
	menu = Menu.new()
	menu.start.connect(func(id: int):
		if id == 0 and not _intro_seen:
			show_intro()
		else:
			play(id))
	add_child(menu)


## Fly over the real airport level while the captions run. Any click skips.
func show_intro() -> void:
	_clear()
	_intro_seen = true
	level = Level.new()
	level.id = 2
	add_child(level)
	level.camera.cine = func(t: float) -> Transform3D:
		var a := t / (CARD * INTRO.size())
		var eye := Vector3(lerpf(-34, 30, a), lerpf(17, 7, a), lerpf(8, -24, a))
		return Transform3D(Basis.IDENTITY, eye).looking_at(Vector3(lerpf(-6, 0, a), 3, -54))
	level.camera.set_mode(GameCamera.Mode.CINE, false)
	_card = CanvasLayer.new()
	add_child(_card)
	for top in [true, false]:
		var bar := ColorRect.new()
		bar.color = Ui.INK
		Ui.full(bar)
		bar.anchor_top = 0.0 if top else 0.86
		bar.anchor_bottom = 0.11 if top else 1.0
		_card.add_child(bar)
	_caption = Ui.label("", 32, Ui.IVORY, 600, HORIZONTAL_ALIGNMENT_CENTER)
	Ui.full(_caption)
	_caption.anchor_top = 0.86
	_card.add_child(_caption)
	_card.add_child(Ui.place(Ui.label("Press any button to continue", 18, Ui.DIM, 500, HORIZONTAL_ALIGNMENT_RIGHT), Vector2(1, 0), Vector2(-364, 26), Vector2(300, 28)))
	_intro_t = 0.0


func play(id: int) -> void:
	_clear()
	level = Level.new()
	level.id = id
	add_child(level)
	hud = Hud.new()
	hud.level = level
	add_child(hud)
	var watch := Quality.new()
	watch.level = level
	level.add_child(watch)
	if Game.is_touch():
		var t := TouchControls.new()
		t.level = level
		add_child(t)
	level.finished.connect(_on_finished)
	level.start()
	Game.capture_mouse(true)
	hud.notice("%s: %s" % [level.title, LevelData.HINTS[id]], 6.0)


func _on_finished(r: Dictionary) -> void:
	if r.won:
		Game.best_stars[r.level] = maxi(Game.best_stars.get(r.level, 0), r.stars)
		Game.save()
	var lv := level
	await get_tree().create_timer(1.6, true, false, true).timeout
	if level != lv:
		return
	Game.capture_mouse(false)
	_card = CanvasLayer.new()
	_card.layer = 10
	add_child(_card)
	var root := Ui.full(Control.new())
	_card.add_child(root)
	var dim := ColorRect.new()
	dim.color = Color(Ui.INK, 0.25)
	root.add_child(Ui.full(dim))
	var side := Ui.shade(Vector2(0, 0.5), Vector2(1, 0.5), 0.9)
	side.anchor_right = 0.85
	root.add_child(side)
	var tint := Ui.TEAL if r.won else Ui.RED
	var last: bool = r.level == LevelData.COUNT - 1
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 8)
	Ui.full(v)
	v.offset_left = Ui.MARGIN
	root.add_child(v)
	v.add_child(Ui.label("%02d   %s" % [r.level + 1, level.title], 22, tint))
	v.add_child(Ui.label("The city is safe" if r.won and last else "Mission complete" if r.won else "Mission failed", 84, Ui.IVORY, 700))
	v.add_child(Ui.rule(56, tint))
	v.add_child(Ui.label(r.text, 26, Ui.DIM, 500))
	if r.won:
		v.add_child(_gap(6))
		v.add_child(Ui.stars(r.stars, 22.0))
	v.add_child(_gap(14))
	var stats := HBoxContainer.new()
	stats.add_theme_constant_override("separation", 52)
	v.add_child(stats)
	var t := ceili(r.time)
	for e in [["Goons", "%d/%d" % [r.kills, r.total]], ["Missiles", str(r.shots)], ["Biggest blast", str(r.best)], ["Time left", "%d:%02d" % [t / 60, t % 60]]]:
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", -4)
		col.add_child(Ui.label(e[1], 42, Ui.IVORY))
		col.add_child(Ui.label(e[0], 19, Ui.DIM, 500))
		stats.add_child(col)
	v.add_child(_gap(22))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	v.add_child(row)
	var first: Button
	if r.won and not last:
		first = Ui.button("Next mission", true)
		first.pressed.connect(func(): play(r.level + 1))
		row.add_child(first)
	var again := Ui.button("Play again", first == null)
	again.pressed.connect(func(): play(r.level))
	row.add_child(again)
	var home := Ui.button("Menu")
	home.pressed.connect(show_menu)
	row.add_child(home)
	(first if first else again).grab_focus()
	root.modulate.a = 0.0
	root.create_tween().set_ignore_time_scale().tween_property(root, "modulate:a", 1.0, 0.35)


func _gap(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size.y = h
	return c


func _process(_delta: float) -> void:
	if _intro_t >= 0.0:
		_intro_t = level.camera._t
		var i := int(_intro_t / CARD)
		if i >= INTRO.size():
			play(0)
		else:
			_caption.text = INTRO[i]


func _unhandled_input(e: InputEvent) -> void:
	if _intro_t >= 0.0:
		if _intro_t > 0.4 and (e is InputEventMouseButton or e is InputEventKey or e is InputEventScreenTouch or e is InputEventJoypadButton) and e.is_pressed():
			play(0)
		return
	if level == null:
		return
	if e is InputEventMouseMotion:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or Game.testing:
			Game.add_look(e.relative)
	elif e.is_action_pressed("fire") and not level.over and not Game.is_touch():
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED and not Game.testing:
			Game.capture_mouse(true)
		else:
			Game.press_fire()
	elif e.is_action_pressed("restart"):
		play(level.id)
	elif e.is_action_pressed("ui_cancel"):
		show_menu()
