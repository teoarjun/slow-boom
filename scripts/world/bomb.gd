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
	k.box(Vector3(0, 0.28, 0), Vector3(1.8, 0.16, 1.3), Color("5f6e87"))
	for s in [-1, 1]:
		k.box(Vector3(0.75 * s, 0.1, 0), Vector3(0.16, 0.2, 1.4), Color("2b2d4a"))
		# Steel canisters either side of the control case
		k.gloss().cyl(Vector3(0.58 * s, 1.0, 0), 0.26, 0.26, 1.3, Color("afb8c3"), Vector3.ZERO, 18)
		k.cyl(Vector3(0.58 * s, 1.7, 0), 0.26, 0.12, 0.12, Color("5f6e87"), Vector3.ZERO, 18)
		for y in [0.6, 1.4]:
			k.lit().cyl(Vector3(0.58 * s, y, 0), 0.265, 0.265, 0.04, Color("ff822e"), Vector3.ZERO, 18)
	k.box(Vector3(0, 0.95, 0), Vector3(0.62, 1.1, 0.7), Color("2b2d4a"))
	k.box(Vector3(0, 1.2, 0.36), Vector3(0.46, 0.26, 0.03), Color("2b2d4a"))
	for c in 4:
		k.lit().box(Vector3(-0.15 + c * 0.1, 1.2, 0.38), Vector3(0.055, 0.14, 0.01), Color("ff412e"))
	for c in 3:
		k.cyl(Vector3(0, 1.45 - c * 0.5, 0.3 - c * 0.05), 0.018, 0.018, 1.0, [Color("d63127"), Color("e7b02a"), Color("287cbb")][c], Vector3(0, 0, PI / 2 + 0.12 * (c - 1)), 6)
	k.cyl(Vector3(0, 1.8, 0), 0.03, 0.03, 0.6, Color("878e9c"), Vector3.ZERO, 8)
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
	s.radius = 0.08
	s.height = 0.16
	lamp.mesh = s
	lamp.position.y = 2.1
	_lamp = MeshKit.glow(Color("ff412e"))
	lamp.material_override = _lamp
	add_child(lamp)
	_ring = MeshInstance3D.new()
	var t := TorusMesh.new()
	t.inner_radius = RING - 0.06
	t.outer_radius = RING
	t.ring_segments = 5
	_ring.mesh = t
	_ring.scale.y = 0.3
	_ring.position.y = 0.06
	_ring.material_override = MeshKit.glow(Color("ff412e"))
	add_child(_ring)


func _physics_process(delta: float) -> void:
	if _done:
		return
	_beep -= delta
	if _beep <= 0.0:
		_beep = 1.0
		_lamp.albedo_color = Color("ff412e") if _lamp.albedo_color.r < 0.5 else Color("892019")
	if not armed:
		return
	_ring.material_override.albedo_color = Color("40f2f5")
	var d := level.player.global_position - global_position
	if level.player.active and Vector2(d.x, d.z).length() < RING:
		var before := int(progress * 3.0)
		progress += delta
		if int(progress * 3.0) != before:
			Sfx.play("beep", -6.0, 1.0 + progress * 0.3)
		if progress >= NEED:
			_done = true
			_lamp.albedo_color = Color("40f2f5")
			defused.emit()
	else:
		progress = maxf(progress - delta, 0.0)


func on_blast(pos: Vector3, radius: float) -> void:
	if not _done and (global_position + Vector3.UP).distance_to(pos) < radius:
		_done = true
		triggered.emit()
