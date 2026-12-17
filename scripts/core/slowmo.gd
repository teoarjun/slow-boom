extends Node
## Single owner of Engine.time_scale. Everything else asks for a target.
## Single-player only: multiplayer will need per-object time instead (see docs/DESIGN.md).

var target := 1.0
var speed := 8.0
var _from := 1.0
var _t := 1.0  ## 0..1 along the current ease


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func to(scale: float, how_fast := 8.0) -> void:
	if not is_equal_approx(scale, target):
		_from = Engine.time_scale
		_t = 0.0
	target = scale
	speed = how_fast


func reset() -> void:
	target = 1.0
	_t = 1.0
	Engine.time_scale = 1.0
	AudioServer.playback_speed_scale = 1.0


## Real seconds from a scaled delta.
func real(delta: float) -> float:
	return delta / Engine.time_scale


func _process(delta: float) -> void:
	var rd := minf(real(delta), 0.1)
	_t = minf(_t + rd * speed * 0.35, 1.0)
	var s := lerpf(_from, target, smoothstep(0.0, 1.0, _t)) if _t < 1.0 else target  # ease in and out
	if not is_equal_approx(s, Engine.time_scale):
		Engine.time_scale = s
		AudioServer.playback_speed_scale = lerpf(0.45, 1.0, s)
