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
	_root.add_child(Ui.vignette(0.55))
	var top := Ui.shade(Vector2(0.5, 0), Vector2(0.5, 1), 0.62)
	top.anchor_bottom = 0.2
	_root.add_child(top)
	_paint = Ui.full(Control.new())
	_paint.draw.connect(_draw_all)
	_root.add_child(_paint)
	_time = Ui.label("", 50, Ui.IVORY, 600, HORIZONTAL_ALIGNMENT_CENTER)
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
	soft.self_modulate = Color(Ui.INK, 0.9)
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


## Subtitle band that fades out at both ends.
func _draw_note() -> void:
	var z := _note_box.size
	var dark := Color(Ui.INK, 0.72)
	var none := Color(Ui.INK, 0.0)
	for s in [0, 1]:
		var a := Vector2(z.x * 0.5, 0)
		var b := Vector2(z.x * s, 0)
		_note_box.draw_polygon(PackedVector2Array([a, b, b + Vector2(0, z.y), a + Vector2(0, z.y)]), PackedColorArray([dark, none, none, dark]))
		_note_box.draw_polygon(PackedVector2Array([a, b.lerp(a, 0.4), b.lerp(a, 0.4) + Vector2(0, 1.5), a + Vector2(0, 1.5)]), PackedColorArray([Ui.TEAL, Color(Ui.TEAL, 0), Color(Ui.TEAL, 0), Ui.TEAL]))


func _on_shot(kills: int, stars: int) -> void:
	for c in _pop.get_children():
		_pop.remove_child(c)
		c.queue_free()
	if kills == 0:
		_pop.add_child(Ui.label("निशाना चूका", 38, Ui.DIM))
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
		side.add_child(Ui.label(["एक ढेर", "बढ़िया", "शानदार", "ज़बरदस्त"][stars], 38, Ui.IVORY, 700))
		side.add_child(Ui.label("एक मिसाइल में" if kills > 1 else "अगली बार समूह पर मारो", 21, Ui.IVORY, 500))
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
	_paint.draw_string(Ui.font(600), at + Vector2(0, 1), s, align, width, size, Color(Ui.INK, 0.7 * col.a))
	_paint.draw_string(Ui.font(600), at, s, align, width, size, col)


## Thin meter split into cells.
func _meter(at: Vector2, size: Vector2, cells: int, v: float, col: Color) -> void:
	var gap := 3.0
	var w := (size.x - gap * (cells - 1)) / cells
	for i in cells:
		var r := Rect2(at + Vector2(i * (w + gap), 0), Vector2(w, size.y))
		_paint.draw_rect(r, Color(Ui.IVORY, 0.2))
		var f := clampf(v * cells - i, 0.0, 1.0)
		if f > 0.0:
			_paint.draw_rect(Rect2(r.position, Vector2(w * f, size.y)), col)


func _draw_all() -> void:
	var sz := _paint.size
	var c := sz * 0.5
	var low := level.player.hp < 35.0
	if _hp < 0.6:
		var a := (0.6 - _hp) * 0.9
		for e in [[Vector2.ZERO, Vector2(0, sz.y), Vector2(180, 0)], [Vector2(sz.x, 0), sz, Vector2(-180, 0)]]:
			_paint.draw_polygon(PackedVector2Array([e[0], e[1], e[1] + e[2], e[0] + e[2]]), PackedColorArray([Color(Ui.RED, a), Color(Ui.RED, a), Color(Ui.RED, 0), Color(Ui.RED, 0)]))
	# Top left: who you are, health, slow-motion charge
	_text(Vector2(PAD, 44), AvatarDefs.HEROES[Game.avatar_id].name, 24, Ui.IVORY)
	_meter(Vector2(PAD, 54), Vector2(248, 7), 10, _hp, Ui.RED if low else Ui.IVORY)
	_meter(Vector2(PAD, 68), Vector2(248, 4), 1, level.meter, Ui.TEAL)
	_text(Vector2(PAD, 92), "स्लो-मो" if level.meter > 0.02 else "स्लो-मो ख़ाली", 18, Ui.TEAL if level.meter > 0.02 else Ui.RED)
	# Top right: target count label and missiles left
	var tw := Ui.font(600).get_string_size(_goons.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x
	_text(Vector2(sz.x - PAD - tw - 214, 53), "गुंडे", 20, Ui.DIM, HORIZONTAL_ALIGNMENT_RIGHT, 200)
	for i in level.missiles:
		var p := Vector2(sz.x - PAD - 4 - i * 14, 80)
		_paint.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -11), p + Vector2(3, -5), p + Vector2(3, 8), p + Vector2(5, 11), p + Vector2(-5, 11), p + Vector2(-3, 8), p + Vector2(-3, -5)]), Ui.AMBER)
	if level.missile:
		_draw_flight(sz, c)
	elif level.player.active:
		_paint.draw_circle(c, 1.8, Ui.IVORY)
		for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1)]:
			_paint.draw_line(c + d * 9, c + d * 19, Color(Ui.INK, 0.5), 4.0)
			_paint.draw_line(c + d * 10, c + d * 18, Ui.IVORY, 1.6)
	if level.bomb and level.bomb.progress > 0.0:
		_text(Vector2(c.x - 170, c.y + 118), "बम बंद हो रहा है", 22, Ui.IVORY, HORIZONTAL_ALIGNMENT_CENTER, 340)
		_meter(Vector2(c.x - 170, c.y + 130), Vector2(340, 6), 12, level.bomb.progress / Bomb.NEED, Ui.TEAL)
	_draw_goal(sz)


## Missile camera: cinema bars, corner brackets, fuel arc and real telemetry.
func _draw_flight(sz: Vector2, c: Vector2) -> void:
	for y in [0.0, sz.y - 44.0]:
		if y > 0.0:
			_paint.draw_rect(Rect2(0, y, sz.x, 44), Color(Ui.INK, 0.92))
	var h := Vector2(230, 140)
	for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var p: Vector2 = c + h * q
		_paint.draw_polyline(PackedVector2Array([p - Vector2(26 * q.x, 0), p, p - Vector2(0, 26 * q.y)]), Color(Ui.TEAL, 0.8), 1.6, true)
	var left := clampf(level.missile.fuel / Missile.FUEL, 0.0, 1.0)
	var col := Ui.RED if left < 0.25 else Ui.TEAL
	_paint.draw_arc(c, 34, 0, TAU, 48, Color(Ui.IVORY, 0.18), 1.5, true)
	_paint.draw_arc(c, 34, -PI / 2, -PI / 2 + TAU * left, 48, col, 2.5, true)
	_paint.draw_circle(c, 2, Ui.IVORY)
	_text(Vector2(c.x - h.x, c.y + h.y + 26), "ईंधन %d%%" % roundi(left * 100), 20, col)
	_text(Vector2(c.x + h.x - 200, c.y + h.y + 26), "समय ×%.2f" % Engine.time_scale, 20, Ui.TEAL, HORIZONTAL_ALIGNMENT_RIGHT, 200)
	_text(Vector2(0, sz.y - 15), "बाएँ-दाएँ मोड़ो   ·   दोबारा दबाओ: धमाका", 20, Ui.DIM, HORIZONTAL_ALIGNMENT_CENTER, sz.x)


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
	var d := PackedVector2Array([s + Vector2(0, -11), s + Vector2(11, 0), s + Vector2(0, 11), s + Vector2(-11, 0), s + Vector2(0, -11)])
	_paint.draw_colored_polygon(d.slice(0, 4), Color(Ui.INK, 0.6))
	_paint.draw_polyline(d, Ui.TEAL, 2.0, true)
	_paint.draw_circle(s, 2.5, Ui.TEAL)
	var m := roundi(level.player.global_position.distance_to(goal.global_position))
	_text(s + Vector2(-60, 32), "%d मी" % m, 20, Ui.IVORY, HORIZONTAL_ALIGNMENT_CENTER, 120)
