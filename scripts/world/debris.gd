class_name Debris
extends RigidBody3D
## A flying chunk. `lethal` chunks (building pieces) knock goons out, and hurt hostages.

const CAP := 110
static var alive: Array[Debris] = []

var reach := 0.5
var lethal := false
var _life := 7.0


static func spawn(parent: Node, mesh: Mesh, size: Vector3, xf: Transform3D, vel: Vector3, is_lethal := false) -> Debris:
	while alive.size() >= CAP:
		alive[0]._bye()
	var d := Debris.new()
	d.lethal = is_lethal
	d.reach = size.length() * 0.4
	d.collision_layer = Game.LAYER_DEBRIS
	d.collision_mask = Game.LAYER_WORLD | Game.LAYER_DEBRIS
	d.mass = clampf(size.x * size.y * size.z, 0.2, 8.0)
	d._life = randf_range(5.0, 8.0)
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size * 0.92
	cs.shape = b
	d.add_child(cs)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.name = "Mesh"
	d.add_child(mi)
	parent.add_child(d)
	d.global_transform = xf
	d.linear_velocity = vel
	d.angular_velocity = Vector3(randf_range(-5, 5), randf_range(-5, 5), randf_range(-5, 5)) * clampf(1.5 / size.length(), 0.2, 1.4)
	alive.append(d)
	return d


func _bye() -> void:
	alive.erase(self)
	queue_free()


func _exit_tree() -> void:
	alive.erase(self)


func _physics_process(delta: float) -> void:
	_life -= delta
	if _life < 0.5:
		$Mesh.scale = Vector3.ONE * maxf(_life * 2.0, 0.01)
	if _life <= 0.0 or global_position.y < -10.0:
		_bye()


func on_blast(pos: Vector3, radius: float) -> void:
	var d := global_position - pos
	if d.length() < radius:
		apply_central_impulse((d.normalized() + Vector3.UP * 0.6) * mass * 6.0)
