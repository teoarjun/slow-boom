class_name Bomb
extends Node3D
## Finale: stand in the ring to defuse. A blast that reaches the bomb fails the mission.

signal defused
signal triggered

const RING := 2.6
const NEED := 3.0

var level: Level
var armed := false  ## true once enough goons are beaten
var progress := 0.0
var _done := false
var _lamp: StandardMaterial3D
var _ring: MeshInstance3D
var _beep := 0.0


func _ready() -> void:
	add_to_group("blastable")
	var k := MeshKit.new()
	k.box(Vector3(0, 0.35, 0), Vector3(1.8, 0.2, 1.4), Color("ffd23f"))
	for s in [-1, 1]:
		k.cyl(Vector3(0.75 * s, 0.18, 0), 0.18, 0.18, 1.4, Color("2b2238"), Vector3(PI / 2, 0, 0))
	k.ball(Vector3(0, 1.15, 0), Vector3(0.72, 0.72, 0.72), Color("3b2a55"), 16, 10)
	k.cyl(Vector3(0, 1.9, 0), 0.2, 0.2, 0.2, Color("8d7f99"))
	k.box(Vector3(0, 1.15, 0.7), Vector3(0.8, 0.4, 0.15), Color("1a1420"))
	for c in 3:
		k.cyl(Vector3(-0.25 + c * 0.25, 1.65, 0.45), 0.03, 0.03, 0.7, [Color("ff3b4e"), Color("2fb8ff"), Color("5ed15a")][c], Vector3(0.7, 0, 0), 6)
	add_child(k.node(true))
	var solid := StaticBody3D.new()
	solid.collision_layer = Game.LAYER_WORLD
	solid.collision_mask = 0
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(1.8, 1.9, 1.5)
	cs.shape = bs
	cs.position.y = 0.95
	solid.add_child(cs)
	add_child(solid)
	var lamp := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.14
	s.height = 0.28
	lamp.mesh = s
	lamp.position.y = 2.1
	_lamp = MeshKit.glow(Color("ff3b4e"))
	lamp.material_override = _lamp
	add_child(lamp)
	_ring = MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = RING - 0.15
	t.outer_radius = RING
	t.ring_segments = 5
	_ring.mesh = t
	_ring.scale.y = 0.3
	_ring.position.y = 0.06
	_ring.material_override = MeshKit.glow(Color("ff3b4e"))
	add_child(_ring)


func _physics_process(delta: float) -> void:
	if _done:
		return
	_beep -= delta
	if _beep <= 0.0:
		_beep = 1.0
		_lamp.albedo_color = Color("ff3b4e") if _lamp.albedo_color.g > 0.5 else Color("fff06a")
	if not armed:
		return
	_ring.material_override.albedo_color = Color("6dff8f")
	var d := level.player.global_position - global_position
	if level.player.active and Vector2(d.x, d.z).length() < RING:
		var before := int(progress * 3.0)
		progress += delta
		if int(progress * 3.0) != before:
			Sfx.play("beep", -6.0, 1.0 + progress * 0.3)
		if progress >= NEED:
			_done = true
			_lamp.albedo_color = Color("6dff8f")
			defused.emit()
	else:
		progress = maxf(progress - delta, 0.0)


func on_blast(pos: Vector3, radius: float) -> void:
	if not _done and (global_position + Vector3.UP).distance_to(pos) < radius:
		_done = true
		triggered.emit()
