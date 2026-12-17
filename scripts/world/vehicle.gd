class_name Vehicle
extends StaticBody3D
## Anything that chains: rickshaw, car, tempo, gas cylinders, fuel truck.
## A blast lights a short fuse, so explosions ripple like dominoes in slow motion.

const KINDS := {
	"rickshaw": {"size": Vector3(1.5, 1.8, 2.6), "radius": 4.2},
	"car": {"size": Vector3(1.9, 1.5, 4.0), "radius": 5.2},
	"tempo": {"size": Vector3(2.1, 2.5, 4.8), "radius": 6.0},
	"gas": {"size": Vector3(1.2, 1.1, 1.2), "radius": 4.4},
	"tanker": {"size": Vector3(2.4, 2.8, 7.0), "radius": 8.0},
	"cart": {"size": Vector3(1.4, 1.2, 2.2), "radius": 3.2},
}

var kind := "car"
var paint := Color("e8344e")
var level: Level
var lit := false
var _fuse := 0.0
var _push := Vector3.ZERO


func _ready() -> void:
	add_to_group("blastable")
	collision_layer = Game.LAYER_WORLD
	collision_mask = 0
	var size: Vector3 = KINDS[kind].size
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	cs.shape = b
	cs.position.y = size.y * 0.5
	add_child(cs)
	add_child(_model().node(true))
	set_physics_process(false)


func _wheels(k: MeshKit, pts: Array, r := 0.34) -> void:
	for p in pts:
		k.cyl(p, r, r, 0.24, Color("2b2238"), Vector3(0, 0, PI / 2), 10)
		k.cyl(p, r * 0.5, r * 0.5, 0.28, Color("e6e6f0"), Vector3(0, 0, PI / 2), 8)


func _model() -> MeshKit:
	var k := MeshKit.new()
	var ink := Color("2b1b3d")
	var pane := Color("9fe8ff")
	match kind:
		"rickshaw":
			k.box(Vector3(0, 0.6, 0.15), Vector3(1.35, 0.6, 2.0), Color("2fa84f"), Vector3.ZERO, Vector2(0.95, 0.95))
			k.box(Vector3(0, 0.75, -1.0), Vector3(0.8, 0.7, 0.5), Color("2fa84f"), Vector3.ZERO, Vector2(0.8, 0.6))
			k.box(Vector3(0, 1.62, 0.2), Vector3(1.45, 0.22, 2.1), Color("ffd23f"), Vector3.ZERO, Vector2(0.8, 0.85))
			k.box(Vector3(0, 1.2, 1.05), Vector3(1.35, 0.8, 0.12), Color("ffd23f"))
			k.box(Vector3(0, 1.25, -0.82), Vector3(1.1, 0.55, 0.06), pane, Vector3(-0.2, 0, 0))
			for s in [-1, 1]:
				k.box(Vector3(0.62 * s, 1.2, -0.72), Vector3(0.06, 0.8, 0.06), ink)
			k.box(Vector3(0, 0.95, 0.55), Vector3(1.1, 0.25, 0.5), Color("8a3d1f"))
			k.ball(Vector3(0, 0.85, -1.28), Vector3(0.13, 0.13, 0.08), Color("fff06a"), 8, 5)
			_wheels(k, [Vector3(0, 0.3, -1.0), Vector3(0.62, 0.3, 0.75), Vector3(-0.62, 0.3, 0.75)], 0.3)
		"car":
			k.box(Vector3(0, 0.68, 0), Vector3(1.8, 0.6, 3.9), paint, Vector3.ZERO, Vector2(0.95, 0.96))
			k.box(Vector3(0, 1.22, 0.15), Vector3(1.6, 0.55, 2.1), pane, Vector3.ZERO, Vector2(0.85, 0.75))
			k.box(Vector3(0, 1.52, 0.15), Vector3(1.4, 0.08, 1.6), paint)
			for s in [-1, 1]:
				k.ball(Vector3(0.62 * s, 0.75, -1.93), Vector3(0.18, 0.15, 0.08), Color("fff06a"), 8, 5)
				k.box(Vector3(0.65 * s, 0.75, 1.94), Vector3(0.3, 0.15, 0.06), Color("ff3b4e"))
			k.box(Vector3(0, 0.45, -1.95), Vector3(1.7, 0.18, 0.16), Color("e6e6f0"))
			_wheels(k, [Vector3(0.85, 0.34, -1.25), Vector3(-0.85, 0.34, -1.25), Vector3(0.85, 0.34, 1.25), Vector3(-0.85, 0.34, 1.25)])
		"tempo":
			k.box(Vector3(0, 1.1, -1.7), Vector3(1.9, 1.5, 1.2), paint, Vector3.ZERO, Vector2(0.95, 0.8))
			k.box(Vector3(0, 1.4, -2.27), Vector3(1.6, 0.6, 0.08), pane, Vector3(-0.15, 0, 0))
			k.box(Vector3(0, 1.45, 0.75), Vector3(2.05, 1.9, 3.2), Color("ffb01f"))
			k.box(Vector3(0, 1.6, 0.75), Vector3(2.1, 0.4, 3.22), Color("ff4f87"))
			k.box(Vector3(0, 0.45, 0.2), Vector3(1.7, 0.2, 4.4), ink)
			_wheels(k, [Vector3(0.85, 0.38, -1.5), Vector3(-0.85, 0.38, -1.5), Vector3(0.85, 0.38, 1.5), Vector3(-0.85, 0.38, 1.5)], 0.38)
		"gas":
			for p in [Vector3(-0.3, 0, -0.25), Vector3(0.32, 0, -0.2), Vector3(0, 0, 0.33)]:
				k.cyl(p + Vector3(0, 0.48, 0), 0.26, 0.26, 0.75, Color("ff3b4e"), Vector3.ZERO, 10)
				k.ball(p + Vector3(0, 0.85, 0), Vector3(0.26, 0.14, 0.26), Color("ff3b4e"), 10, 6)
				k.cyl(p + Vector3(0, 1.02, 0), 0.1, 0.1, 0.12, ink, Vector3.ZERO, 8)
				k.cyl(p + Vector3(0, 0.5, 0), 0.27, 0.27, 0.12, Color.WHITE, Vector3.ZERO, 10)
		"tanker":
			k.box(Vector3(0, 1.2, -2.7), Vector3(2.2, 1.8, 1.4), paint, Vector3.ZERO, Vector2(0.95, 0.85))
			k.box(Vector3(0, 1.55, -3.35), Vector3(1.8, 0.7, 0.08), pane)
			k.cyl(Vector3(0, 1.75, 0.8), 1.1, 1.1, 5.0, Color("f4f7ff"), Vector3(PI / 2, 0, 0), 14)
			k.cyl(Vector3(0, 1.75, 0.8), 1.13, 1.13, 0.7, Color("ff3b4e"), Vector3(PI / 2, 0, 0), 14)
			k.box(Vector3(0, 0.6, 0.3), Vector3(1.8, 0.25, 6.4), ink)
			_wheels(k, [Vector3(1, 0.42, -2.5), Vector3(-1, 0.42, -2.5), Vector3(1, 0.42, 1.4), Vector3(-1, 0.42, 1.4), Vector3(1, 0.42, 2.5), Vector3(-1, 0.42, 2.5)], 0.42)
		"cart":
			k.box(Vector3(0, 0.6, 0), Vector3(1.3, 0.12, 2.1), Color("2fb8ff"))
			k.box(Vector3(-0.2, 0.9, -0.4), Vector3(0.7, 0.45, 0.9), Color("ff4f87"))
			k.box(Vector3(0.2, 0.85, 0.5), Vector3(0.6, 0.4, 0.7), Color("ffd23f"))
			k.box(Vector3(0.1, 1.2, 0.3), Vector3(0.6, 0.25, 0.8), Color("8a3fd1"), Vector3(0, 0.4, 0))
			_wheels(k, [Vector3(0.55, 0.25, -0.8), Vector3(-0.55, 0.25, -0.8), Vector3(0.55, 0.25, 0.8), Vector3(-0.55, 0.25, 0.8)], 0.25)
	return k


func on_blast(pos: Vector3, radius: float) -> void:
	if lit:
		return
	var size: Vector3 = KINDS[kind].size
	var c := global_position + Vector3.UP * size.y * 0.5
	var d := c.distance_to(pos)
	if d > radius + size.z * 0.35:
		return
	lit = true
	_fuse = 0.0 if d < size.z * 0.6 else clampf(d * 0.035, 0.08, 0.3)
	_push = (c - pos).normalized()
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	_fuse -= delta
	if _fuse > 0.0:
		return
	set_physics_process(false)
	remove_from_group("blastable")
	var size: Vector3 = KINDS[kind].size
	var c := global_position + Vector3.UP * size.y * 0.5
	# Panels, wheels and the cabin fly off as separate pieces.
	for i in 9:
		var s := Vector3(randf_range(0.3, 0.6) * size.x, randf_range(0.12, 0.5), randf_range(0.2, 0.35) * size.z)
		var col: Color = [paint, paint.lightened(0.2), Color("2b2238"), Color("ffd23f")][i % 4]
		var xf := Transform3D(global_basis * Basis.from_euler(Vector3(randf(), randf(), randf())), c + Vector3(randf_range(-0.5, 0.5) * size.x, randf_range(-0.2, 0.5), randf_range(-0.5, 0.5) * size.z))
		Debris.spawn(level, MeshKit.new().box(Vector3.ZERO, s, col).mesh(true), s, xf, _push * 4.0 + Vector3(randf_range(-5, 5), randf_range(6, 13), randf_range(-5, 5)))
	for i in 3:
		var w := MeshKit.new()
		_wheels(w, [Vector3.ZERO])
		Debris.spawn(level, w.mesh(true), Vector3(0.3, 0.6, 0.6), Transform3D(global_basis, c), Vector3(randf_range(-7, 7), randf_range(5, 11), randf_range(-7, 7)))
	level.blast(c, KINDS[kind].radius)
	queue_free()
