class_name Bullet
extends Node3D
## Slow, bright, dodgeable goon shot.

static var _mesh: ArrayMesh

var vel := Vector3.ZERO
var level: Level
var _life := 3.0


func _ready() -> void:
	if _mesh == null:
		_mesh = MeshKit.new().ball(Vector3.ZERO, Vector3(0.12, 0.12, 0.12), Color("7dff3f"), 8, 6).mesh(true)
	var mi := MeshInstance3D.new()
	mi.mesh = _mesh
	add_child(mi)


func _physics_process(delta: float) -> void:
	_life -= delta
	var to := global_position + vel * delta
	var q := PhysicsRayQueryParameters3D.create(global_position, to, Game.LAYER_WORLD | Game.LAYER_PLAYER)
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if hit:
		if hit.collider is Player:
			hit.collider.hurt(9.0)
		queue_free()
	elif _life <= 0.0:
		queue_free()
	else:
		global_position = to
