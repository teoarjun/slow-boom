class_name Hostage
extends Node3D
## Airport only. Any blast or falling building chunk that reaches a hostage fails the mission.

signal hit

const SAFE_PAD := 0.5
var avatar: Avatar
var hurt := false


func _ready() -> void:
	add_to_group("hostages")
	avatar = Avatar.new()
	add_child(avatar)
	avatar.setup(AvatarDefs.HOSTAGES[randi() % AvatarDefs.HOSTAGES.size()])
	avatar.play_arms("hands_up")
	var solid := StaticBody3D.new()
	solid.collision_layer = Game.LAYER_HOSTAGE
	solid.collision_mask = 0
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.4
	cap.height = 1.75
	cs.shape = cap
	cs.position.y = 0.875
	solid.add_child(cs)
	add_child(solid)
	# Blue ring = "careful here".
	var ring := MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = 0.55
	t.outer_radius = 0.7
	t.rings = 20
	t.ring_segments = 5
	ring.mesh = t
	ring.scale.y = 0.3
	ring.position.y = 0.05
	ring.material_override = MeshKit.glow(Color("29c4ff"))
	add_child(ring)


func on_blast(pos: Vector3, radius: float) -> void:
	if (global_position + Vector3.UP * 0.9).distance_to(pos) < radius + SAFE_PAD:
		strike()


func strike() -> void:
	if hurt:
		return
	hurt = true
	hit.emit()


func cheer() -> void:
	avatar.play_arms("hands_up")
	avatar.play_legs("run", 0.7)
