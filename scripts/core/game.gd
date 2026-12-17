extends Node
## Global state: input merging (mouse + keyboard + gamepad + touch), chosen avatar, save file.

const SAVE := "user://slowboom.cfg"
const LAYER_WORLD := 1
const LAYER_PLAYER := 2
const LAYER_GOON := 4
const LAYER_DEBRIS := 8
const LAYER_HOSTAGE := 16

var avatar_id := 0
var best_stars := {}
var sensitivity := 1.0
var quality := 2  ## Quality.LOW / MEDIUM / HIGH
var quality_chosen := false  ## the player picked it, so never change it for them
var testing := false  ## automated tests: never grab the mouse, never write the save file
var touch_move := Vector2.ZERO
var touch_boost := false
var _look := Vector2.ZERO
var _fire := false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_bind("move_left", [KEY_A, KEY_LEFT], [], [JOY_AXIS_LEFT_X, -1])
	_bind("move_right", [KEY_D, KEY_RIGHT], [], [JOY_AXIS_LEFT_X, 1])
	_bind("move_fwd", [KEY_W, KEY_UP], [], [JOY_AXIS_LEFT_Y, -1])
	_bind("move_back", [KEY_S, KEY_DOWN], [], [JOY_AXIS_LEFT_Y, 1])
	_bind("look_left", [], [], [JOY_AXIS_RIGHT_X, -1])
	_bind("look_right", [], [], [JOY_AXIS_RIGHT_X, 1])
	_bind("look_up", [], [], [JOY_AXIS_RIGHT_Y, -1])
	_bind("look_down", [], [], [JOY_AXIS_RIGHT_Y, 1])
	_bind("jump", [KEY_SPACE], [JOY_BUTTON_A])
	_bind("boost", [KEY_SHIFT], [JOY_BUTTON_LEFT_SHOULDER])
	_bind("front_view", [KEY_V], [JOY_BUTTON_Y])
	_bind("restart", [KEY_R], [JOY_BUTTON_BACK])
	_bind("fire", [KEY_F], [JOY_BUTTON_RIGHT_SHOULDER])
	var mb := InputEventMouseButton.new()
	mb.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("fire", mb)
	if "--touch" in OS.get_cmdline_user_args():  # phone preview on a PC: the mouse is a finger
		Input.emulate_touch_from_mouse = true
	var cfg := ConfigFile.new()
	if cfg.load(SAVE) == OK:
		avatar_id = clampi(cfg.get_value("player", "avatar", 0), 0, AvatarDefs.HEROES.size() - 1)
		quality = cfg.get_value("video", "preset", 2)
		quality_chosen = cfg.get_value("video", "chosen", false)
		best_stars = cfg.get_value("player", "stars", {})


func save() -> void:
	if testing:
		return
	var cfg := ConfigFile.new()
	cfg.set_value("player", "avatar", avatar_id)
	cfg.set_value("player", "stars", best_stars)
	cfg.set_value("video", "preset", quality)
	cfg.set_value("video", "chosen", quality_chosen)
	cfg.save(SAVE)


func _bind(action: String, keys: Array, buttons := [], axis := []) -> void:
	InputMap.add_action(action, 0.2)
	for k in keys:
		var e := InputEventKey.new()
		e.physical_keycode = k
		InputMap.action_add_event(action, e)
	for b in buttons:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		InputMap.action_add_event(action, e)
	if axis:
		var e := InputEventJoypadMotion.new()
		e.axis = axis[0]
		e.axis_value = axis[1]
		InputMap.action_add_event(action, e)


func is_touch() -> bool:
	return DisplayServer.is_touchscreen_available() and OS.has_feature("mobile") or "--touch" in OS.get_cmdline_user_args()


func capture_mouse(on: bool) -> void:
	if testing or is_touch():
		return
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if on else Input.MOUSE_MODE_VISIBLE


func add_look(px: Vector2) -> void:
	_look += px


## Look movement since last call, in radians.
func take_look() -> Vector2:
	var pad := Input.get_vector("look_left", "look_right", "look_up", "look_down") * 22.0
	var l := (_look + pad) * 0.0024 * sensitivity
	_look = Vector2.ZERO
	return l


func press_fire() -> void:
	_fire = true


func take_fire() -> bool:
	var f := _fire
	_fire = false
	return f


func move_vec() -> Vector2:
	return (Input.get_vector("move_left", "move_right", "move_fwd", "move_back") + touch_move).limit_length(1.0)


func boosting() -> bool:
	return touch_boost or Input.is_action_pressed("boost")
