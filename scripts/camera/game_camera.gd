class_name GameCamera
extends Camera3D
## One camera, four jobs: behind the hero, behind the missile, around the explosion, cinematic.
## Runs in physics so it stays locked to what it follows; always moves in real time.

enum Mode { PLAYER, MISSILE, IMPACT, CINE }

var mode := Mode.PLAYER
var level: Level
var shake := 0.0
var cine := Callable()  ## func(real_time) -> Transform3D
var _t := 0.0
var _focus := Vector3.ZERO
var _orbit := 0.0
var _dist := 0.0
var _blend := 1.0
var _from := Transform3D.IDENTITY
var _pose := Transform3D.IDENTITY
var _pivot := Vector3.INF  ## trails a little behind the hero


func _ready() -> void:
	fov = 68.0
	near = 0.1
	far = 320.0


func set_mode(m: Mode, blend := true) -> void:
	mode = m
	_t = 0.0
	_from = _pose
	_blend = 0.0 if blend else 1.0


func impact(pos: Vector3) -> void:
	_focus = pos
	var back := _pose.origin - pos
	_orbit = atan2(back.x, back.z)
	_dist = 12.0
	set_mode(Mode.IMPACT)


## Follow the chain reaction.
func nudge_focus(pos: Vector3) -> void:
	if mode == Mode.IMPACT:
		_focus = _focus.lerp(pos, 0.45)
		_dist = minf(_dist + 1.2, 18.0)


func _physics_process(delta: float) -> void:
	var rd := SlowMo.real(delta)
	_t += rd
	var want := _pose
	var want_fov := 68.0
	match mode:
		Mode.PLAYER:
			var at := level.player.global_position
			if not _pivot.is_finite() or _pivot.distance_to(at) > 3.0:
				_pivot = at
			_pivot = _pivot.lerp(at, 1.0 - exp(-11.0 * rd))
			want = _player_pose(_pivot)
			if Game.boosting() and level.player.velocity.length() > 8.0:
				want_fov = 70.0
		Mode.MISSILE:
			if level.missile:
				var m := level.missile.global_transform
				want = Transform3D(m.basis, m.origin + m.basis * Vector3(0, 0.55, 2.6))
				want.origin.y = maxf(want.origin.y, 0.3)
				want.basis = Basis(_pose.basis.get_rotation_quaternion().slerp(m.basis.get_rotation_quaternion(), 1.0 - exp(-11.0 * rd)))
				want.origin = m.origin + want.basis * Vector3(0, 0.55, 2.6)
				want_fov = 92.0 if Game.boosting() else 80.0
		Mode.IMPACT:
			_orbit += 0.22 * rd
			var eye := _focus + Vector3(sin(_orbit) * _dist, 5.5 + _dist * 0.15, cos(_orbit) * _dist)
			eye = _clear(_focus + Vector3.UP * 3.0, eye, 1.6)  # stay clear of balconies
			want = Transform3D(Basis.IDENTITY, eye).looking_at(_focus + Vector3.UP * 1.5)
			want_fov = 62.0
		Mode.CINE:
			if cine.is_valid():
				want = cine.call(_t)
	if _blend < 1.0:
		_blend = minf(_blend + rd / 0.4, 1.0)
		var e := smoothstep(0.0, 1.0, _blend)
		want = _from.interpolate_with(want, e)
	_pose = want
	fov = lerpf(fov, want_fov, 1.0 - exp(-6.0 * rd))
	shake = maxf(shake - rd * 1.6, 0.0)
	var j := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * shake * shake * 0.16
	global_transform = _pose.translated_local(j)


func _player_pose(at: Vector3) -> Transform3D:
	var p := level.player
	var b := p.aim_basis()
	if p.front_view:
		b = Basis.from_euler(Vector3(-0.08, p.avatar.rotation.y + PI, 0))
	var pivot := at + Vector3.UP * 1.65
	var side := Vector3.ZERO if p.front_view else b.x * 0.75
	var eye := _clear(pivot, pivot + side + b.z * (2.6 if p.front_view else 4.2))
	return Transform3D(b, eye)


## Pull the camera in front of walls instead of clipping through them.
func _clear(from: Vector3, to: Vector3, gap := 0.0) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(from, to, Game.LAYER_WORLD)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return to
	var d := from.distance_to(hit.position)
	return from.lerp(hit.position, clampf(1.0 - gap / maxf(d, 0.01), 0.3, 0.88))


## World point under the crosshair.
func aim_point() -> Vector3:
	# The settled pose, not the mid-blend one, so quick shots still go where you look.
	var pose := _player_pose(level.player.global_position)
	var o := pose.origin
	var d := -pose.basis.z
	var start := o + d * 4.6
	var q := PhysicsRayQueryParameters3D.create(start, o + d * 200.0, Game.LAYER_WORLD | Game.LAYER_GOON)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	return hit.position if hit else o + d * 200.0
