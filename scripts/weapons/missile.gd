class_name Missile
extends Node3D
## Player-steered rocket. Steering runs in REAL time while the world runs slow,
## so the missile feels nimble even at 0.3x speed.

signal exploded(pos: Vector3)

const SPEED := 40.0
const BOOST := 1.7
const FUEL := 5.0  ## game-seconds, about 200 m

var fuel := FUEL
var level: Level
var exclude: Array[RID] = []
var autopilot := Vector3.INF  ## used by automated tests only
var _yaw := 0.0
var _pitch := 0.0
var _roll := 0.0
var _body: Node3D
var _done := false
var _fuse_shape := SphereShape3D.new()


func _ready() -> void:
	_fuse_shape.radius = 0.8
	_yaw = global_rotation.y
	_pitch = global_rotation.x
	var k := MeshKit.new()
	var r := Vector3(PI / 2, 0, 0)
	k.cyl(Vector3.ZERO, 0.16, 0.16, 0.8, Color("e8344e"), r, 12)
	k.cyl(Vector3(0, 0, -0.55), 0.16, 0.0, 0.32, Color("fff3d6"), -r, 12)
	k.cyl(Vector3(0, 0, -0.1), 0.17, 0.17, 0.12, Color("ffd23f"), r, 12)
	k.cyl(Vector3(0, 0, 0.45), 0.15, 0.1, 0.12, Color("2b1b3d"), r, 12)
	for a in 4:
		var rot := Vector3(0, 0, PI / 4 + a * PI / 2)
		k.xf = Transform3D(Basis.from_euler(rot), Vector3.ZERO)
		k.box(Vector3(0.24, 0, 0.3), Vector3(0.24, 0.04, 0.26), Color("2fb8ff"))
	k.xf = Transform3D.IDENTITY
	for s in [-1, 1]:  # cartoon eyes
		k.ball(Vector3(0.09 * s, 0.1, -0.42), Vector3(0.065, 0.075, 0.06), Color.WHITE, 8, 6)
		k.ball(Vector3(0.09 * s, 0.11, -0.475), Vector3(0.03, 0.04, 0.02), Color("2b1b3d"), 8, 5)
	_body = k.node(true)
	add_child(_body)
	_body.add_child(Fx.trail())
	Sfx.whoosh(true)


func _physics_process(delta: float) -> void:
	if _done:
		return
	var rd := SlowMo.real(delta)
	var l := Game.take_look()
	var mv := Game.move_vec()
	var turn := Vector2(l.x + mv.x * 1.7 * rd, l.y + mv.y * 1.4 * rd)
	if autopilot != Vector3.INF:
		var to := (autopilot - global_position).normalized()
		turn.x = clampf(-wrapf(atan2(-to.x, -to.z) - _yaw, -PI, PI), -0.06, 0.06)
		turn.y = clampf(_pitch - asin(to.y), -0.06, 0.06)
	_yaw -= turn.x
	_pitch = clampf(_pitch - turn.y, -1.4, 1.4)
	_roll = lerpf(_roll, clampf(-turn.x * 16.0, -0.9, 0.9), 1.0 - exp(-7.0 * rd))
	global_basis = Basis.from_euler(Vector3(_pitch, _yaw, 0))
	_body.rotation.z = _roll
	var boosting := Game.boosting()
	var step := -global_basis.z * SPEED * (BOOST if boosting else 1.0) * delta
	var from := global_position
	var q := PhysicsRayQueryParameters3D.create(from, from + step * 1.0 + step.normalized() * 0.5, Game.LAYER_WORLD | Game.LAYER_GOON | Game.LAYER_HOSTAGE, exclude)
	q.hit_from_inside = true
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		# Proximity fuse: a near miss on a person still counts as a hit.
		var near := PhysicsShapeQueryParameters3D.new()
		near.shape = _fuse_shape
		near.transform.origin = from + step
		near.collision_mask = Game.LAYER_GOON | Game.LAYER_HOSTAGE
		if get_world_3d().direct_space_state.intersect_shape(near, 1):
			hit = {"position": from + step}
	fuel -= delta * (BOOST if boosting else 1.0)
	if hit:
		_boom(hit.position)
	elif fuel <= 0.0 or Game.take_fire():
		_boom(from)
	else:
		global_position = from + step


func _boom(pos: Vector3) -> void:
	_done = true
	Sfx.whoosh(false)
	exploded.emit(pos)
	queue_free()
