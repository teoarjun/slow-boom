class_name TouchControls
extends CanvasLayer
## Minimal phone controls for the first iPhone test build:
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
	var f := Ui.font(700)
	var names := {"fire": "फ़ायर", "boost": "तेज़", "jump": "कूदो"}
	for b in _buttons():
		var p: Vector2 = _buttons()[b][0]
		var r: float = _buttons()[b][1]
		_c.draw_circle(p, r, Color(Ui.INK, 0.6))
		_c.draw_circle(p, r - 6, Color(Color("e8344e") if b == "fire" else Color("2fb8ff"), 0.65))
		_c.draw_string(f, p + Vector2(-r, 9), names[b], HORIZONTAL_ALIGNMENT_CENTER, r * 2, 26)
	if _stick >= 0:
		_c.draw_circle(_stick_at, 80, Color(1, 1, 1, 0.2))
		_c.draw_circle(_stick_at + (_stick_now - _stick_at).limit_length(80), 34, Color(1, 1, 1, 0.6))
