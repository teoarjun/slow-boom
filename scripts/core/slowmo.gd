extends Node
## Single owner of Engine.time_scale. Everything else asks for a target.
## Single-player only: multiplayer will need per-object time instead (see docs/DESIGN.md).

var target := 1.0
var speed := 8.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func to(scale: float, how_fast := 8.0) -> void:
	target = scale
	speed = how_fast


func reset() -> void:
	target = 1.0
	Engine.time_scale = 1.0
	AudioServer.playback_speed_scale = 1.0


## Real seconds from a scaled delta.
func real(delta: float) -> float:
	return delta / Engine.time_scale


func _process(delta: float) -> void:
	var rd := minf(real(delta), 0.1)
	var s := lerpf(Engine.time_scale, target, 1.0 - exp(-speed * rd))
	if absf(s - target) < 0.004:
		s = target
	if not is_equal_approx(s, Engine.time_scale):
		Engine.time_scale = s
		AudioServer.playback_speed_scale = lerpf(0.45, 1.0, s)
