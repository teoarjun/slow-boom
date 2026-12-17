class_name Quality
extends Node
## Low / Medium / High presets. Until the player picks one, a slow phone steps down by itself.

enum { LOW, MEDIUM, HIGH }
const NAMES := ["Low", "Medium", "High"]
const MIN_FPS := 48.0

var level: Level
var _frames := 0
var _t := 0.0
var _warm := 1.5  ## ignore loading hitches


func _ready() -> void:
	apply(get_viewport())


## Only Low renders 3D below native resolution.
static func apply(vp: Viewport) -> void:
	var q := Game.quality
	vp.msaa_3d = Viewport.MSAA_2X if q == LOW else Viewport.MSAA_4X
	vp.scaling_3d_scale = 0.75 if q == LOW else 1.0
	vp.mesh_lod_threshold = [4.0, 2.0, 1.0][q]
	for s: DirectionalLight3D in vp.find_children("*", "DirectionalLight3D", true, false):
		s.shadow_enabled = q == HIGH
	for e: WorldEnvironment in vp.find_children("*", "WorldEnvironment", true, false):
		e.environment.glow_enabled = q != LOW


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
	if fps < MIN_FPS and Game.quality > LOW and not Game.quality_chosen:
		Game.quality -= 1
		apply(get_viewport())
		Game.save()
		print("Quality -> %d (%.0f fps)" % [Game.quality, fps])
