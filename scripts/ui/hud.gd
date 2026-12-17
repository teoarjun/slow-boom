class_name Hud
extends CanvasLayer
## In-mission screen. Reads the Level every frame; owns no rules.

var level: Level
var _root: Control
var _time: Label
var _goons: Label
var _note: Label
var _pop: VBoxContainer
var _paint: Control
var _note_tw: Tween


func _ready() -> void:
	layer = 5
	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	_paint = Control.new()
	_paint.set_anchors_preset(Control.PRESET_FULL_RECT)
	_paint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paint.draw.connect(_draw_all)
	_root.add_child(_paint)
	_time = Ui.label("", 54, Color.WHITE, 800)
	_root.add_child(Ui.place(_time, Vector2(0.5, 0), Vector2(-140, 4), Vector2(280, 70)))
	_goons = Ui.label("", 26)
	_goons.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_root.add_child(Ui.place(_goons, Vector2(1, 0), Vector2(-420, 14), Vector2(396, 44)))
	_note = Ui.label("", 34, Color("fff06a"))
	_root.add_child(Ui.place(_note, Vector2(0.5, 0), Vector2(-500, 92), Vector2(1000, 56)))
	_pop = VBoxContainer.new()
	_pop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(Ui.place(_pop, Vector2(0.5, 0.5), Vector2(-300, -250), Vector2(600, 220)))
	level.shot_scored.connect(_on_shot)
	level.notice.connect(notice)


func notice(text: String, secs := 3.5) -> void:
	_note.text = text
	_note.modulate.a = 1.0
	if _note_tw:
		_note_tw.kill()
	_note_tw = create_tween().set_ignore_time_scale()
	_note_tw.tween_interval(secs)
	_note_tw.tween_property(_note, "modulate:a", 0.0, 0.5)


func _on_shot(kills: int, stars: int) -> void:
	for c in _pop.get_children():
		c.queue_free()
	var words := ["ख़ाली गई!", "एक गया!", "बढ़िया!", "शानदार!", "धमाका!!"]
	var w: String = words[0] if kills == 0 else words[1] if kills == 1 else words[1 + stars]
	_pop.add_child(Ui.label(w, 60, Color("ffd23f") if stars else Color.WHITE, 800))
	if kills > 1:
		_pop.add_child(Ui.label("एक मिसाइल, %d गुंडे" % kills, 32))
	if stars:
		_pop.add_child(Ui.stars(stars))
		for i in stars:
			get_tree().create_timer(0.14 * i, true, false, true).timeout.connect(Sfx.play.bind("star", -2.0, 1.0 + i * 0.2))
	_pop.pivot_offset = _pop.size * 0.5
	_pop.scale = Vector2.ONE * 0.4
	_pop.modulate.a = 1.0
	var tw := create_tween().set_ignore_time_scale()
	tw.tween_property(_pop, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.3)
	tw.tween_property(_pop, "modulate:a", 0.0, 0.3)


func _process(_delta: float) -> void:
	visible = level.running
	var t := ceili(level.time_left)
	_time.text = "%d:%02d" % [t / 60, t % 60]
	_time.modulate = Color(1, 0.4, 0.4) if t <= 20 else Color.WHITE
	_goons.text = "गुंडे  %d / %d" % [mini(level.goons_down, level.goons_needed()), level.goons_needed()]
	if Engine.get_process_frames() % 3 == 0:
		_paint.queue_redraw()


func _bar(r: Rect2, v: float, col: Color) -> void:
	_paint.draw_style_box(Ui.panel(Color("4a3d63"), 12, 4), r)
	var inner := r.grow(-5)
	inner.size.x *= clampf(v, 0.0, 1.0)
	if inner.size.x > 4.0:
		var s := Ui.panel(col, 8, 0)
		_paint.draw_style_box(s, inner)


func _draw_all() -> void:
	var sz := _paint.size
	var c := sz * 0.5
	var f := Ui.font(700)
	if level.player.hp < Player.MAX_HP * 0.6:
		var a := (1.0 - level.player.hp / Player.MAX_HP) * 0.35
		_paint.draw_rect(Rect2(Vector2.ZERO, sz), Color(1, 0.1, 0.2, a), false, 70.0)
	# Left column: health and slow-mo meter
	_bar(Rect2(24, 22, 250, 28), level.player.hp / Player.MAX_HP, Color("5ed15a") if level.player.hp > 35 else Color("ff5a5a"))
	_bar(Rect2(24, 58, 250, 22), level.meter, Color("29c4ff"))
	_paint.draw_string_outline(f, Vector2(284, 76), "स्लो-मो", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, 6, Ui.INK)
	_paint.draw_string(f, Vector2(284, 76), "स्लो-मो", HORIZONTAL_ALIGNMENT_LEFT, -1, 20)
	# Missiles left
	for i in level.missiles:
		var p := Vector2(sz.x - 38 - i * 26, 78)
		var body := PackedVector2Array([p + Vector2(0, -16), p + Vector2(7, -6), p + Vector2(7, 14), p + Vector2(-7, 14), p + Vector2(-7, -6)])
		_paint.draw_colored_polygon(body, Color("e8344e"))
		body.append(body[0])
		_paint.draw_polyline(body, Ui.INK, 3.0, true)
	if level.missile:
		# Letterbox + fuel ring while flying
		_paint.draw_rect(Rect2(0, sz.y - 34, sz.x, 34), Color(0, 0, 0, 0.55))
		_paint.draw_arc(c, 30, -PI / 2, -PI / 2 + TAU * level.missile.fuel / Missile.FUEL, 40, Ui.INK, 10.0, true)
		_paint.draw_arc(c, 30, -PI / 2, -PI / 2 + TAU * level.missile.fuel / Missile.FUEL, 40, Color("ffd23f"), 5.0, true)
		_paint.draw_circle(c, 4, Color.WHITE)
	elif level.player.active:
		for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			_paint.draw_line(c + d * 8, c + d * 20, Ui.INK, 7.0)
			_paint.draw_line(c + d * 9, c + d * 19, Color.WHITE, 3.0)
	# Finale: defuse progress and a marker to the bomb; streets: marker to the open gate
	if level.bomb and level.bomb.progress > 0.0:
		_bar(Rect2(c.x - 170, c.y + 110, 340, 34), level.bomb.progress / Bomb.NEED, Color("6dff8f"))
	var goal: Node3D = null
	if level.bomb and level.bomb.armed:
		goal = level.bomb
	elif level.gate and level.gate.is_open:
		goal = level.gate
	if goal and level.player.active:
		var at := goal.global_position + Vector3.UP * 3.2
		var cam := level.camera
		var s := cam.unproject_position(at)
		if cam.is_position_behind(at):
			s = Vector2(sz.x - s.x, sz.y - 60)
		s = s.clamp(Vector2(60, 150), sz - Vector2(60, 60))
		_paint.draw_colored_polygon(PackedVector2Array([s + Vector2(-20, -22), s + Vector2(20, -22), s + Vector2(0, 12)]), Ui.INK)
		_paint.draw_colored_polygon(PackedVector2Array([s + Vector2(-13, -18), s + Vector2(13, -18), s + Vector2(0, 5)]), Color("6dff8f"))
