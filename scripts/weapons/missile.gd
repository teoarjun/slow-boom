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
	# Fat toy rocket: red nose, white body, yellow band, stubby fins.
	var k := MeshKit.new()
	var r := Vector3(PI / 2, 0, 0)
	var g := k.gloss()
	g.cyl(Vector3(0, 0, 0.05), 0.2, 0.2, 0.7, Color("ffffff"), r, 14)
	g.cyl(Vector3(0, 0, -0.38), 0.2, 0.17, 0.16, Color("f0333a"), -r, 14)
	g.ball(Vector3(0, 0, -0.46), Vector3(0.17, 0.17, 0.3), Color("f0333a"), 14, 8)
	k.lit().cyl(Vector3(0, 0, -0.2), 0.207, 0.207, 0.08, Color("ffe03a"), r, 14)
	k.lit().cyl(Vector3(0, 0, 0.24), 0.207, 0.207, 0.05, Color("3fe0ff"), r, 14)
	k.cyl(Vector3(0, 0, 0.48), 0.19, 0.13, 0.2, Color("3a3d5c"), r, 12)
	for a in 4:
		k.xf = Transform3D(Basis.from_euler(Vector3(0, 0, PI / 4 + a * PI / 2)), Vector3.ZERO)
		g.xf = k.xf
		g.box(Vector3(0.29, 0, 0.3), Vector3(0.24, 0.045, 0.3), Color("f0333a"), Vector3(0, 0.35, 0))
	k.xf = Transform3D.IDENTITY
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
