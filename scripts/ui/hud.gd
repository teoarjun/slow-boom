class_name Hud
extends CanvasLayer
## In-mission screen. Reads the Level every frame; owns no rules.

const PAD := 36.0

var level: Level
var _root: Control
var _time: Label
var _goons: Label
var _note: Label
var _note_box: Control
var _pop: VBoxContainer
var _pop_shade: Control
var _paint: Control
var _note_tw: Tween
var _pop_tw: Tween
var _hp := 1.0  ## smoothed, so damage reads as a slide and not a jump


func _ready() -> void:
	layer = 5
	_root = Ui.full(Control.new())
	add_child(_root)
	_paint = Ui.full(Control.new())
	_paint.draw.connect(_draw_all)
	_root.add_child(_paint)
	_time = Ui.label("", 44, Ui.IVORY, 700, HORIZONTAL_ALIGNMENT_CENTER)
	_root.add_child(Ui.place(_time, Vector2(0.5, 0), Vector2(-120, 20), Vector2(240, 54)))
	_goons = Ui.label("", 34, Ui.IVORY, 600, HORIZONTAL_ALIGNMENT_RIGHT)
	_root.add_child(Ui.place(_goons, Vector2(1, 0), Vector2(-PAD - 300, 22), Vector2(300, 40)))
	_note_box = Control.new()
	_note_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_note_box.modulate.a = 0.0
	_root.add_child(Ui.place(_note_box, Vector2(0.5, 1), Vector2(-480, -124), Vector2(960, 52)))
	_note_box.draw.connect(_draw_note)
	_note = Ui.label("", 26, Ui.IVORY, 600, HORIZONTAL_ALIGNMENT_CENTER)
	_note_box.add_child(Ui.full(_note))
	var soft := TextureRect.new()
	soft.texture = GroundLight.soft()
	soft.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	soft.self_modulate = Color(Ui.INK, 0.75)
	soft.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pop_shade = soft
	_pop_shade.modulate.a = 0.0
	_root.add_child(Ui.place(_pop_shade, Vector2(0, 0.5), Vector2(-330, -260), Vector2(960, 440)))
	_pop = VBoxContainer.new()
	_pop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pop.add_theme_constant_override("separation", 2)
	_root.add_child(Ui.place(_pop, Vector2(0, 0.5), Vector2(PAD + 34, -130), Vector2(420, 200)))
	level.shot_scored.connect(_on_shot)
	level.notice.connect(notice)


func notice(text: String, secs := 3.5) -> void:
	_note.text = text
	_note_box.queue_redraw()
	if _note_tw:
		_note_tw.kill()
	_note_tw = create_tween().set_ignore_time_scale()
	_note_tw.tween_property(_note_box, "modulate:a", 1.0, 0.2)
	_note_tw.tween_interval(secs)
	_note_tw.tween_property(_note_box, "modulate:a", 0.0, 0.5)


## Pill behind the message, as wide as its text.
func _draw_note() -> void:
	var z := _note_box.size
	var w := Ui.font(600).get_string_size(_note.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x + 64.0
	_note_box.draw_style_box(Ui.box(Color(Ui.INK, 0.85), Color.TRANSPARENT, 0, 5), Rect2((z.x - w) * 0.5, 0, w, z.y))


func _on_shot(kills: int, stars: int) -> void:
	for c in _pop.get_children():
		_pop.remove_child(c)
		c.queue_free()
	if kills == 0:
		_pop.add_child(Ui.label("Missed", 38, Ui.DIM))
	else:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		var num := Ui.label(str(kills), 112, Ui.AMBER if stars else Ui.IVORY, 700)
		num.add_theme_constant_override("line_spacing", 0)
		num.custom_minimum_size.y = 104
		row.add_child(num)
		var side := VBoxContainer.new()
		side.alignment = BoxContainer.ALIGNMENT_CENTER
		side.add_theme_constant_override("separation", -2)
		side.add_child(Ui.label(["One down", "Good", "Great", "Amazing"][stars], 38, Ui.IVORY, 700))
		side.add_child(Ui.label("with one missile" if kills > 1 else "Aim for a group next time", 21, Ui.IVORY, 500))
		row.add_child(side)
		_pop.add_child(row)
	if stars:
		_pop.add_child(Ui.stars(stars, 15.0))
		for i in stars:
			get_tree().create_timer(0.14 * i, true, false, true).timeout.connect(Sfx.play.bind("star", -8.0, 1.0 + i * 0.2))
	if _pop_tw:
		_pop_tw.kill()
	_pop.modulate.a = 0.0
	_pop.offset_left = PAD + 4
	_pop_tw = create_tween().set_ignore_time_scale()
	_pop_tw.tween_property(_pop, "modulate:a", 1.0, 0.18)
	_pop_tw.parallel().tween_property(_pop, "offset_left", PAD + 34, 0.4).set_trans(Tween.TRANS_QUINT).set_ease(Tween.EASE_OUT)
	_pop_tw.tween_interval(1.5)
	_pop_tw.tween_property(_pop, "modulate:a", 0.0, 0.35)


func _process(delta: float) -> void:
	visible = level.running and not level.over
	_pop_shade.modulate.a = _pop.modulate.a if _pop.get_child_count() else 0.0
	var t := ceili(level.time_left)
	_time.text = "%d:%02d" % [t / 60, t % 60]
	_time.modulate = Ui.RED if t <= 20 else Color.WHITE
	_goons.text = "%d / %d" % [mini(level.goons_down, level.goons_needed()), level.goons_needed()]
	_hp = lerpf(_hp, level.player.hp / Player.MAX_HP, 1.0 - exp(-8.0 * SlowMo.real(delta)))
	if Engine.get_process_frames() % 2 == 0:
		_paint.queue_redraw()


func _text(at: Vector2, s: String, size: int, col: Color, align := HORIZONTAL_ALIGNMENT_LEFT, width := -1.0) -> void:
	_paint.draw_string_outline(Ui.font(600), at, s, align, width, size, maxi(size / 4, 5), Color(Ui.INK, col.a))
	_paint.draw_string(Ui.font(600), at, s, align, width, size, col)


## Rounded bar with a dark rim.
func _meter(at: Vector2, size: Vector2, v: float, col: Color) -> void:
	var back := Ui.box(Color(Ui.INK, 0.85), Color.TRANSPARENT, 0)
	back.set_corner_radius_all(int(size.y * 0.5))
	back.set_expand_margin_all(4)
	_paint.draw_style_box(back, Rect2(at, size))
	if v > 0.02:
		var bar := Ui.box(col, Color.TRANSPARENT, 0)
		bar.set_corner_radius_all(int(size.y * 0.5))
		_paint.draw_style_box(bar, Rect2(at, Vector2(maxf(size.x * clampf(v, 0.0, 1.0), size.y), size.y)))
		_paint.draw_rect(Rect2(at + Vector2(size.y * 0.5, size.y * 0.2), Vector2(maxf(size.x * v - size.y, 0.0), size.y * 0.18)), Color(1, 1, 1, 0.45))


func _draw_all() -> void:
	var sz := _paint.size
	var c := sz * 0.5
	var low := level.player.hp < 35.0
	if _hp < 0.6:
		var a := (0.6 - _hp) * 0.9
		for e in [[Vector2.ZERO, Vector2(0, sz.y), Vector2(180, 0)], [Vector2(sz.x, 0), sz, Vector2(-180, 0)]]:
			_paint.draw_polygon(PackedVector2Array([e[0], e[1], e[1] + e[2], e[0] + e[2]]), PackedColorArray([Color(Ui.RED, a), Color(Ui.RED, a), Color(Ui.RED, 0), Color(Ui.RED, 0)]))
	# Top left: who you are, health, slow-motion charge
	_text(Vector2(PAD, 46), AvatarDefs.HEROES[Game.avatar_id].name, 28, Ui.IVORY)
	_meter(Vector2(PAD + 4, 60), Vector2(264, 20), _hp, Ui.RED if low else Color("5be35b"))
	_meter(Vector2(PAD + 4, 92), Vector2(200, 12), level.meter, Ui.TEAL)
	_text(Vector2(PAD, 128), "Slow-mo" if level.meter > 0.02 else "Slow-mo empty", 20, Ui.TEAL if level.meter > 0.02 else Ui.RED)
	_paint.draw_style_box(Ui.box(Color(Ui.INK, 0.85), Color.TRANSPARENT, 0, 5), Rect2(c.x - 78, 18, 156, 60))
	# Top right: target count and missiles left
	var tw := Ui.font(600).get_string_size(_goons.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
	_text(Vector2(sz.x - PAD - tw - 218, 54), "Goons", 24, Ui.IVORY, HORIZONTAL_ALIGNMENT_RIGHT, 200)
	_text(Vector2(sz.x - PAD - 100, 98), "×%d" % level.missiles, 30, Ui.AMBER if level.missiles > 2 else Ui.RED, HORIZONTAL_ALIGNMENT_RIGHT, 100)
	if level.missiles:
		var p := Vector2(sz.x - PAD - 74, 88)
		var shape := PackedVector2Array([p + Vector2(0, -15), p + Vector2(6, -6), p + Vector2(6, 7), p + Vector2(10, 14), p + Vector2(-10, 14), p + Vector2(-6, 7), p + Vector2(-6, -6)])
		_paint.draw_colored_polygon(shape, Ui.RED)
		shape.append(shape[0])
		_paint.draw_polyline(shape, Ui.INK, 3.0, true)
	if level.missile:
		_draw_flight(sz, c)
	elif level.player.active:
		_paint.draw_circle(c, 5, Ui.INK)
		_paint.draw_circle(c, 3, Ui.IVORY)
		for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			_paint.draw_line(c + d * 11, c + d * 25, Ui.INK, 8.0)
			_paint.draw_line(c + d * 13, c + d * 23, Ui.IVORY, 4.0)
	if level.bomb and level.bomb.progress > 0.0:
		_text(Vector2(c.x - 170, c.y + 118), "Defusing the bomb", 22, Ui.IVORY, HORIZONTAL_ALIGNMENT_CENTER, 340)
		_meter(Vector2(c.x - 170, c.y + 134), Vector2(340, 18), level.bomb.progress / Bomb.NEED, Ui.TEAL)
	_draw_goal(sz)


## Missile camera: corner brackets, fuel arc and real telemetry.
func _draw_flight(sz: Vector2, c: Vector2) -> void:
	var h := Vector2(230, 140)
	for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var p: Vector2 = c + h * q
		_paint.draw_polyline(PackedVector2Array([p - Vector2(26 * q.x, 0), p, p - Vector2(0, 26 * q.y)]), Ui.IVORY, 4.0, true)
	var left := clampf(level.missile.fuel / Missile.FUEL, 0.0, 1.0)
	var col := Ui.RED if left < 0.25 else Ui.TEAL
	_paint.draw_arc(c, 34, 0, TAU, 48, Color(Ui.INK, 0.7), 9.0, true)
	_paint.draw_arc(c, 34, -PI / 2, -PI / 2 + TAU * left, 48, col, 5.0, true)
	_paint.draw_circle(c, 4, Ui.IVORY)
	_text(Vector2(c.x - h.x, c.y + h.y + 26), "Fuel %d%%" % roundi(left * 100), 20, col)
	_text(Vector2(c.x + h.x - 200, c.y + h.y + 26), "Time ×%.2f" % Engine.time_scale, 20, Ui.TEAL, HORIZONTAL_ALIGNMENT_RIGHT, 200)
	_text(Vector2(0, sz.y - 26), "Steer left and right   ·   Press again: blast", 22, Ui.IVORY, HORIZONTAL_ALIGNMENT_CENTER, sz.x)


## Where to go next: the bomb once it can be defused, or the open gate.
func _draw_goal(sz: Vector2) -> void:
	var goal: Node3D = null
	if level.bomb and level.bomb.armed:
		goal = level.bomb
	elif level.gate and level.gate.is_open:
		goal = level.gate
	if goal == null or not level.player.active:
		return
	var at := goal.global_position + Vector3.UP * 3.2
	var cam := level.camera
	var s := cam.unproject_position(at)
	if cam.is_position_behind(at):
		s = Vector2(sz.x - s.x, sz.y - 60)
	s = s.clamp(Vector2(60, 150), sz - Vector2(60, 90))
	var d := PackedVector2Array([s + Vector2(0, -18), s + Vector2(18, 0), s + Vector2(0, 18), s + Vector2(-18, 0), s + Vector2(0, -18)])
	_paint.draw_colored_polygon(d.slice(0, 4), Ui.AMBER)
	_paint.draw_polyline(d, Ui.INK, 4.0, true)
	var m := roundi(level.player.global_position.distance_to(goal.global_position))
	_text(s + Vector2(-60, 46), "%d m" % m, 20, Ui.IVORY, HORIZONTAL_ALIGNMENT_CENTER, 120)
