class_name Goon
extends CharacterBody3D
## Patrols, shoots slow tracer shots, and panics when a missile is in the air.
## No blood: a beaten goon is thrown clear and dissolves.

signal down(goon: Goon)

const SIGHT := 30.0

var level: Level
var alive := true
var home := Vector3.ZERO
var patrol := 3.0
var avatar: Avatar
var _goal := Vector3.ZERO
var _wait := 0.0
var _shoot := 2.0
var _seen := false
var _think := 0.0
var _spin := Vector3.ZERO
var _dead_t := 0.0
var _asleep := false
var _blob: Node3D


func _ready() -> void:
	add_to_group("goons")
	collision_layer = Game.LAYER_GOON
	collision_mask = Game.LAYER_WORLD
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.42
	cap.height = 1.75
	cs.shape = cap
	cs.position.y = 0.875
	add_child(cs)
	avatar = Avatar.new()
	add_child(avatar)
	avatar.setup(AvatarDefs.GOONS[randi() % AvatarDefs.GOONS.size()])
	avatar.body.visibility_range_end = 90.0
	_blob = GroundLight.blob(Vector2(1.1, 1.1))
	add_child(_blob)
	var gun := rifle()
	gun.position += avatar.def.get("grip", Vector3.ZERO)
	avatar.attach("Wrist.R", gun, "gun")
	home = global_position
	_goal = home
	_shoot = randf_range(1.0, 2.6)
	_think = randf() * 0.3


static func rifle() -> Node3D:
	var k := MeshKit.new()
	k.box(Vector3(0, 0, -0.1), Vector3(0.06, 0.1, 0.5), Color("3a3d5c"))
	k.box(Vector3(0, -0.1, 0.02), Vector3(0.05, 0.16, 0.08), Color("2b2d4a"), Vector3(0.25, 0, 0))
	k.box(Vector3(0, -0.12, -0.16), Vector3(0.05, 0.18, 0.08), Color("ffb02e"), Vector3(-0.2, 0, 0))
	k.box(Vector3(0, 0, 0.22), Vector3(0.05, 0.13, 0.18), Color("ffb02e"))
	k.cyl(Vector3(0, 0.01, -0.43), 0.03, 0.03, 0.18, Color("2b2d4a"), Vector3(PI / 2, 0, 0), 8)
	var gun := k.node(true)
	gun.visibility_range_end = 32.0
	gun.position = Vector3(0.12, 1.2, -0.28)
	gun.rotation.y = 0.12
	return gun


func _physics_process(delta: float) -> void:
	if not alive:
		_tumble(delta)
		return
	# Far from the camera: stand still and cost nothing.
	var gap := level.camera.global_position.distance_squared_to(global_position + Vector3.UP)
	var far := gap > 60.0 * 60.0
	visible = gap > 1.9 * 1.9  # never fill the screen when one walks into the camera
	if far != _asleep:
		_asleep = far
		avatar.sleep(far)
	if far and is_on_floor():
		return
	_think -= delta
	if _think <= 0.0:
		_think = 0.3
		_seen = _can_see(level.player.head()) if level.player.active else false
	var want := Vector3.ZERO
	if level.missile:
		# Panic! Look at the missile, hands up.
		avatar.play_arms("hands_up")
		_turn(level.missile.global_position, delta)
	elif _seen:
		avatar.play_arms("gun")
		_turn(level.player.global_position, delta)
		_shoot -= delta
		if _shoot <= 0.0:
			_shoot = randf_range(1.6, 2.8)
			level.shoot(global_position + avatar.global_basis * Vector3(0.3, 1.25, -0.9), level.player.global_position + Vector3.UP)
	else:
		_wait -= delta
		var to := _goal - global_position
		to.y = 0
		if to.length() < 0.5 or is_on_wall():
			if _wait < -0.1:
				_wait = randf_range(0.8, 2.5)
				_goal = home + Vector3(randf_range(-patrol, patrol), 0, randf_range(-patrol, patrol))
		elif _wait <= 0.0:
			want = to.normalized() * 1.8
			_turn(_goal, delta)
		avatar.play_arms("gun" if want == Vector3.ZERO else "swing")
	velocity = Vector3(want.x, velocity.y - 20.0 * delta, want.z)
	move_and_slide()
	avatar.play_legs("run" if want != Vector3.ZERO else "idle", 0.6 if want != Vector3.ZERO else 1.0)


func _turn(at: Vector3, delta: float) -> void:
	var d := at - global_position
	avatar.rotation.y = lerp_angle(avatar.rotation.y, atan2(-d.x, -d.z), 1.0 - exp(-9.0 * delta))


func _can_see(p: Vector3) -> bool:
	var from := global_position + Vector3.UP * 1.5
	if from.distance_to(p) > SIGHT:
		return false
	var q := PhysicsRayQueryParameters3D.create(from, p, Game.LAYER_WORLD)
	return get_world_3d().direct_space_state.intersect_ray(q).is_empty()


func on_blast(pos: Vector3, radius: float) -> void:
	var c := global_position + Vector3.UP * 0.9
	if c.distance_to(pos) < radius + 0.4:
		die((c - pos).normalized() * 9.0 + Vector3.UP * 7.0)


func die(push: Vector3) -> void:
	if not alive:
		return
	alive = false
	collision_layer = 0
	velocity = push
	_blob.visible = false
	avatar.sleep(false)
	_spin = Vector3(randf_range(-9, 9), randf_range(-5, 5), randf_range(-9, 9))
	avatar.play_arms("hands_up")
	avatar.play_legs("run", 1.6)
	down.emit(self)


func _tumble(delta: float) -> void:
	_dead_t += delta
	velocity.y -= 16.0 * delta
	global_position += velocity * delta
	avatar.position.y = 0.0
	avatar.rotate_object_local(_spin.normalized(), _spin.length() * delta)
	if _dead_t > 0.9 or global_position.y < 0.1 and _dead_t > 0.2:
		Fx.pop(level, global_position + Vector3.UP * 0.6)
		queue_free()
