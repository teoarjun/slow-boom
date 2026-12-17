class_name Quality
extends Node
## Watches the real frame rate during a mission and steps quality down when it is low.

const MIN_FPS := 48.0
const MAX_LEVEL := 3

var level: Level
var _frames := 0
var _t := 0.0
var _warm := 1.5  ## ignore loading hitches


func _ready() -> void:
	apply(level)


static func apply(l: Level) -> void:
	var q := Game.quality
	var vp := l.get_viewport()
	vp.msaa_3d = Viewport.MSAA_2X if q < 1 else Viewport.MSAA_DISABLED
	vp.scaling_3d_scale = 1.0 if q < 2 else 0.75
	for s: DirectionalLight3D in l.find_children("*", "DirectionalLight3D", true, false):
		s.shadow_enabled = q < 3


func _process(delta: float) -> void:
	var rd := SlowMo.real(delta)
	if not DisplayServer.window_is_focused() and not Game.testing:
		# Desktops throttle hidden windows to ~1 fps; that says nothing about the GPU.
		_warm = 1.5
		_frames = 0
		_t = 0.0
		return
	if _warm > 0.0:
		_warm -= rd
		return
	_frames += 1
	_t += rd
	if _t < 2.0:
		return
	var fps := _frames / _t
	_frames = 0
	_t = 0.0
	if fps < MIN_FPS and Game.quality < MAX_LEVEL:
		Game.quality += 1
		apply(level)
		Game.save()
		print("Quality -> %d (%.0f fps)" % [Game.quality, fps])
