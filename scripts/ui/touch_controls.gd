class_name TouchControls
extends CanvasLayer
## Phone controls:
## left half = floating stick, right half = drag to look / steer, plus three buttons.

var level: Level
var _stick := -1
var _stick_at := Vector2.ZERO
var _stick_now := Vector2.ZERO
var _look := -1
var _held := {}
var _c: Control


func _ready() -> void:
	layer = 6
	_c = Control.new()
	_c.set_anchors_preset(Control.PRESET_FULL_RECT)
	_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_c.draw.connect(_draw_all)
	add_child(_c)


func _buttons() -> Dictionary:
	var s := _c.size
	return {"fire": [s - Vector2(130, 140), 72.0], "boost": [s - Vector2(280, 90), 46.0], "jump": [s - Vector2(90, 290), 46.0]}


func _input(e: InputEvent) -> void:
	if not level.running or level.over:
		return
	if e is InputEventScreenTouch:
		if e.pressed:
			for b in _buttons():
				if e.position.distance_to(_buttons()[b][0]) < _buttons()[b][1] * 1.15:
					_held[e.index] = b
					match b:
						"fire": Game.press_fire()
						"boost": Game.touch_boost = true
						"jump": Input.action_press("jump")
					_look = e.index if b == "fire" else _look  # drag on FIRE also aims
					return
			if e.position.x < _c.size.x * 0.42 and _stick < 0:
				_stick = e.index
				_stick_at = e.position
				_stick_now = e.position
			elif _look < 0:
				_look = e.index
		else:
			match _held.get(e.index, ""):
				"boost": Game.touch_boost = false
				"jump": Input.action_release("jump")
			_held.erase(e.index)
			if e.index == _stick:
				_stick = -1
				Game.touch_move = Vector2.ZERO
			if e.index == _look:
				_look = -1
	elif e is InputEventScreenDrag:
		if e.index == _stick:
			_stick_now = e.position
			Game.touch_move = ((_stick_now - _stick_at) / 80.0).limit_length(1.0)
		elif e.index == _look:
			Game.add_look(e.relative * 1.6)


func _exit_tree() -> void:
	Game.touch_move = Vector2.ZERO
	Game.touch_boost = false
	Input.action_release("jump")


func _process(_d: float) -> void:
	visible = level.running and not level.over
	_c.queue_redraw()


func _draw_all() -> void:
	for b in _buttons():
		var p: Vector2 = _buttons()[b][0]
		var r: float = _buttons()[b][1]
		var on: bool = b in _held.values()
		var fill: Color = {"fire": Ui.RED, "boost": Color("ffb02e"), "jump": Color("35c46b")}[b]
		var col := Ui.IVORY
		if not on:
			_c.draw_circle(p + Vector2(0, 6), r, Color(fill.darkened(0.4), 0.9), true, -1.0, true)
		p += Vector2(0, 4) if on else Vector2.ZERO
		_c.draw_circle(p, r, Color(fill, 0.92), true, -1.0, true)
		_c.draw_arc(p, r - 3, 0, TAU, 56, Color(1, 1, 1, 0.85), 5.0, true)
		match b:
			"fire":
				_c.draw_arc(p, 22, 0, TAU, 36, col, 6.0, true)
				_c.draw_circle(p, 5, col)
				for a in 4:
					var d := Vector2.from_angle(a * PI / 2)
					_c.draw_line(p + d * 14, p + d * 36, col, 6.0, true)
			"boost":
				for x in [-8, 4]:
					_c.draw_polyline(PackedVector2Array([p + Vector2(x - 4, -11), p + Vector2(x + 7, 0), p + Vector2(x - 4, 11)]), col, 6.0, true)
			"jump":
				_c.draw_polyline(PackedVector2Array([p + Vector2(-11, 0), p + Vector2(0, -12), p + Vector2(11, 0)]), col, 6.0, true)
				_c.draw_line(p + Vector2(0, -11), p + Vector2(0, 14), col, 6.0, true)
	if _stick >= 0:
		_c.draw_circle(_stick_at, 80, Color(Ui.INK, 0.35))
		_c.draw_arc(_stick_at, 80, 0, TAU, 56, Color(Ui.IVORY, 0.8), 5.0, true)
		_c.draw_circle(_stick_at + (_stick_now - _stick_at).limit_length(80), 36, Color(Ui.IVORY, 0.95))
