class_name Player
extends CharacterBody3D
## Third-person hero. Camera-relative movement; the body turns to face where it runs,
## so the character is seen from the front as well as the back. V = look at the face.

signal fired(origin: Transform3D)

const SPEED := 7.0
const SPRINT := 10.0
const JUMP := 7.5
const MAX_HP := 100.0

var hp := MAX_HP
var active := true  ## false during missile flight, intro and results
var yaw := 0.0
var pitch := -0.12
var front_view := false
var avatar: Avatar
var _since_hurt := 99.0
var _cooldown := 0.0
var _face := 0.0
var _aim_hold := 0.0


func _ready() -> void:
	collision_layer = Game.LAYER_PLAYER
	collision_mask = Game.LAYER_WORLD
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.75
	cs.shape = cap
	cs.position.y = 0.875
	add_child(cs)
	avatar = Avatar.new()
	add_child(avatar)
	avatar.setup(AvatarDefs.HEROES[Game.avatar_id])
	add_child(GroundLight.blob(Vector2(1.1, 1.1)))
	var tube := launcher()
	tube.position += avatar.def.get("grip", Vector3.ZERO)
	avatar.attach("Chest", tube, "launcher")
	avatar.play_arms("launcher")
	_face = yaw


static func launcher() -> Node3D:
	var k := MeshKit.new()
	var rot := Vector3(PI / 2, 0, 0)
	var g := k.gloss()
	g.cyl(Vector3(0, 0, -0.05), 0.075, 0.075, 1.06, Color("2b3038"), rot, 16)
	k.cyl(Vector3(0, 0, -0.56), 0.092, 0.088, 0.14, Color("14161b"), rot, 16)
	k.cyl(Vector3(0, 0, 0.5), 0.078, 0.11, 0.12, Color("14161b"), rot, 16)
	k.box(Vector3(0, 0.0, -0.05), Vector3(0.165, 0.1, 0.36), Color("3a3f47"))
	k.lit().box(Vector3(0.084, 0.0, -0.05), Vector3(0.004, 0.018, 0.28), Color("62e6e8"))
	k.lit().cyl(Vector3(0, 0, -0.632), 0.082, 0.082, 0.006, Color("ffa64d"), rot, 16)
	k.cyl(Vector3(0, 0, -0.636), 0.07, 0.07, 0.006, Color("0a0b0e"), rot, 16)
	k.box(Vector3(0, -0.13, -0.25), Vector3(0.035, 0.16, 0.05), Color("14161b"), Vector3(0.15, 0, 0))
	k.box(Vector3(-0.06, 0.11, -0.14), Vector3(0.04, 0.07, 0.16), Color("14161b"))
	var n := k.node(true)
	n.position = Vector3(0.31, 1.5, -0.12)
	return n


func _physics_process(delta: float) -> void:
	_since_hurt += delta
	_cooldown -= delta
	_aim_hold -= delta
	if _since_hurt > 4.0 and hp > 0.0:
		hp = minf(hp + 18.0 * delta, MAX_HP)
	var move := Vector2.ZERO
	if active:
		var l := Game.take_look()
		yaw = wrapf(yaw - l.x, -PI, PI)
		pitch = clampf(pitch - l.y, -1.1, 0.75)
		front_view = Input.is_action_pressed("front_view")
		move = Game.move_vec()
		if Game.take_fire() and _cooldown <= 0.0 and not front_view:
			_fire()
		if Input.is_action_just_pressed("jump") and is_on_floor():
			velocity.y = JUMP
	var dir := Vector3(move.x, 0, move.y).rotated(Vector3.UP, yaw)
	var top := SPRINT if Game.boosting() else SPEED
	var flat := Vector3(velocity.x, 0, velocity.z).move_toward(dir * top, 60.0 * delta)
	velocity = Vector3(flat.x, velocity.y - 20.0 * delta, flat.z)
	move_and_slide()
	if _aim_hold > 0.0:
		_face = yaw
	elif flat.length() > 0.6:
		_face = atan2(-flat.x, -flat.z)
	avatar.rotation.y = lerp_angle(avatar.rotation.y, _face, 1.0 - exp(-14.0 * delta))
	if not is_on_floor() and absf(velocity.y) > 2.0:
		avatar.play_legs("jump")
	elif flat.length() > 0.6:
		avatar.play_legs("run", flat.length() / SPEED)
	else:
		avatar.play_legs("idle")


func aim_basis() -> Basis:
	return Basis.from_euler(Vector3(pitch, yaw, 0))


func head() -> Vector3:
	return global_position + Vector3.UP * 1.6


func _fire() -> void:
	_cooldown = 0.5
	_aim_hold = 0.8
	_face = yaw
	avatar.rotation.y = yaw
	avatar.kick()
	var b := Basis(Vector3.UP, yaw)
	fired.emit(Transform3D(aim_basis(), global_position + b * Vector3(0.28, 1.5, -0.5)))


func hurt(amount: float) -> void:
	if not active or hp <= 0.0:
		return
	hp = maxf(hp - amount, 0.0)
	_since_hurt = 0.0
	avatar.flinch()
	Sfx.play("hurt")
