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
var paint := Color("c82d24")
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
	add_child(GroundLight.blob(Vector2(size.x * 1.5, size.z * 1.25)))
	set_physics_process(false)


static func _wheels(k: MeshKit, pts: Array, r := 0.34) -> void:
	for p in pts:
		k.cyl(p, r, r, 0.22, Color("2b2d4a"), Vector3(0, 0, PI / 2), 14)
		k.gloss().cyl(p, r * 0.66, r * 0.66, 0.235, Color("979fac"), Vector3(0, 0, PI / 2), 12)
		k.cyl(p, r * 0.5, r * 0.5, 0.24, Color("2b2d4a"), Vector3(0, 0, PI / 2), 10)


## Low electric coupe: one clean shoulder line, dark glass, light blades front and rear.
static func coupe(k: MeshKit, col: Color) -> void:
	var g := k.gloss()
	var ink := Color("2b2d4a")
	g.hull([Vector2(-2.02, 0.3), Vector2(-2.12, 0.46), Vector2(-1.8, 0.64), Vector2(-0.95, 0.8), Vector2(0.4, 0.88), Vector2(1.5, 0.92), Vector2(2.08, 0.84), Vector2(2.1, 0.5), Vector2(1.95, 0.3)], [[0.94, 0.78], [0.92, 0.9], [0.84, 0.97], [0.6, 1.0]], col)
	k.box(Vector3(0, 0.27, 0), Vector3(1.78, 0.16, 3.9), ink)
	g.hull([Vector2(-0.95, 0.8), Vector2(-0.1, 1.2), Vector2(0.35, 1.27), Vector2(0.95, 1.2), Vector2(1.75, 0.9), Vector2(0.4, 0.82)], [[0.76, 0.7], [0.66, 0.92], [0.45, 1.0]], ink)
	g.hull([Vector2(-0.08, 1.22), Vector2(0.35, 1.29), Vector2(0.95, 1.22), Vector2(1.72, 0.93), Vector2(0.9, 1.14), Vector2(0.35, 1.2)], [[0.4, 0.9], [0.3, 1.0]], col)
	for s in [-1, 1]:
		g.box(Vector3(0.94 * s, 0.93, -0.5), Vector3(0.16, 0.1, 0.16), ink)
		k.lit().box(Vector3(0.6 * s, 0.6, -1.9), Vector3(0.42, 0.03, 0.06), Color("cefaff"), Vector3(0.3, -0.16 * s, 0))
		k.lit().box(Vector3(0.925 * s, 0.6, 0.55), Vector3(0.012, 0.025, 0.6), Color("40f2f5"), Vector3(0.1, 0, 0))
		k.box(Vector3(0.55 * s, 0.4, -2.04), Vector3(0.45, 0.14, 0.08), ink)
	k.lit().box(Vector3(0, 0.74, 2.09), Vector3(1.5, 0.035, 0.04), Color("ff3c2e"))
	_wheels(k, [Vector3(0.84, 0.35, -1.32), Vector3(-0.84, 0.35, -1.32), Vector3(0.84, 0.35, 1.3), Vector3(-0.84, 0.35, 1.3)], 0.35)


func _model() -> MeshKit:
	var k := MeshKit.new()
	k.grime = 0.25
	var g := k.gloss()
	var ink := Color("2b2d4a")
	var pane := Color("2b2d4a")
	var warm := Color("ffda9a")
	var tail := Color("ff3c2e")
	match kind:
		"rickshaw":
			# Pune auto: black tub, yellow hood
			g.hull([Vector2(-1.28, 0.42), Vector2(-1.3, 0.7), Vector2(-0.95, 1.0), Vector2(-0.6, 0.62), Vector2(0.3, 0.62), Vector2(1.2, 0.8), Vector2(1.28, 0.4), Vector2(0.9, 0.28), Vector2(-0.7, 0.28)], [[0.68, 0.94], [0.6, 1.0]], Color("2b2d4a"))
			k.hull([Vector2(-0.98, 1.55), Vector2(-0.75, 1.72), Vector2(0.3, 1.78), Vector2(1.05, 1.68), Vector2(1.22, 1.2), Vector2(1.2, 0.8), Vector2(1.05, 0.8), Vector2(0.95, 1.5), Vector2(0.2, 1.62)], [[0.7, 0.96], [0.6, 1.0]], Color("dfa728"))
			g.box(Vector3(0, 1.28, -0.94), Vector3(1.16, 0.52, 0.03), pane, Vector3(-0.18, 0, 0))
			for s in [-1, 1]:
				k.box(Vector3(0.62 * s, 1.28, -0.9), Vector3(0.05, 0.66, 0.05), ink, Vector3(-0.18, 0, 0))
				k.lit().box(Vector3(0.5 * s, 0.6, 1.27), Vector3(0.12, 0.07, 0.03), tail)
			k.box(Vector3(0, 0.82, 0.62), Vector3(1.1, 0.2, 0.5), Color("895940"))
			k.box(Vector3(0, 1.08, 0.88), Vector3(1.1, 0.4, 0.1), Color("895940"))
			k.lit().ball(Vector3(0, 0.78, -1.28), Vector3(0.1, 0.1, 0.05), warm, 10, 5)
			_wheels(k, [Vector3(0, 0.27, -1.0), Vector3(0.6, 0.27, 0.78), Vector3(-0.6, 0.27, 0.78)], 0.27)
		"car":
			coupe(k, paint)
		"tempo":
			g.hull([Vector2(-2.35, 0.45), Vector2(-2.38, 1.1), Vector2(-2.1, 1.95), Vector2(-1.0, 2.0), Vector2(-1.0, 0.45)], [[0.98, 0.94], [0.88, 1.0]], paint)
			g.box(Vector3(0, 1.5, -2.26), Vector3(1.62, 0.62, 0.06), pane, Vector3(-0.3, 0, 0))
			k.box(Vector3(0, 1.5, 0.75), Vector3(2.05, 1.9, 3.3), Color("b4a98c"))
			for i in 7:
				for s in [-1, 1]:
					k.box(Vector3(1.035 * s, 1.5, -0.7 + i * 0.48), Vector3(0.05, 1.86, 0.07), Color("a59b82"))
			k.box(Vector3(0, 0.45, 0.2), Vector3(1.7, 0.2, 4.4), ink)
			for s in [-1, 1]:
				k.lit().box(Vector3(0.7 * s, 0.8, -2.39), Vector3(0.28, 0.12, 0.04), warm)
				k.lit().box(Vector3(0.85 * s, 0.75, 2.42), Vector3(0.12, 0.2, 0.03), tail)
			_wheels(k, [Vector3(0.85, 0.38, -1.5), Vector3(-0.85, 0.38, -1.5), Vector3(0.85, 0.38, 1.5), Vector3(-0.85, 0.38, 1.5)], 0.38)
		"gas":
			for p in [Vector3(-0.3, 0, -0.25), Vector3(0.32, 0, -0.2), Vector3(0, 0, 0.33)]:
				g.loft([[p + Vector3(0, 0.06, 0), 0.2, 0.2], [p + Vector3(0, 0.14, 0), 0.25, 0.25], [p + Vector3(0, 0.72, 0), 0.25, 0.25], [p + Vector3(0, 0.86, 0), 0.16, 0.16], [p + Vector3(0, 0.92, 0), 0.07, 0.07]], Color("d63127"), 14)
				k.cyl(p + Vector3(0, 0.03, 0), 0.2, 0.2, 0.06, ink, Vector3.ZERO, 12)
				k.cyl(p + Vector3(0, 0.98, 0), 0.04, 0.05, 0.12, Color("b0b8c2"), Vector3.ZERO, 8)
				k.cyl(p + Vector3(0, 1.04, 0), 0.14, 0.14, 0.03, Color("bb2b22"), Vector3.ZERO, 12)
				k.lit().cyl(p + Vector3(0, 0.45, 0), 0.253, 0.253, 0.035, Color("ff822e"), Vector3.ZERO, 14)
		"tanker":
			g.hull([Vector2(-3.4, 0.5), Vector2(-3.45, 1.3), Vector2(-3.2, 2.15), Vector2(-2.0, 2.2), Vector2(-2.0, 0.5)], [[1.1, 0.94], [1.0, 1.0]], paint)
			g.box(Vector3(0, 1.65, -3.34), Vector3(1.85, 0.66, 0.06), pane, Vector3(-0.28, 0, 0))
			g.cyl(Vector3(0, 1.75, 0.8), 1.08, 1.08, 5.0, Color("d0d5dd"), Vector3(PI / 2, 0, 0), 20)
			for z in [-1.4, 0.8, 3.0]:
				k.cyl(Vector3(0, 1.75, z), 1.11, 1.11, 0.1, Color("979fac"), Vector3(PI / 2, 0, 0), 20)
			k.lit().cyl(Vector3(0, 1.75, -0.3), 1.1, 1.1, 0.07, Color("ff822e"), Vector3(PI / 2, 0, 0), 20)
			k.box(Vector3(0, 0.6, 0.3), Vector3(1.8, 0.25, 6.4), ink)
			for s in [-1, 1]:
				k.lit().box(Vector3(0.8 * s, 0.85, -3.47), Vector3(0.3, 0.12, 0.04), warm)
			_wheels(k, [Vector3(1, 0.42, -2.5), Vector3(-1, 0.42, -2.5), Vector3(1, 0.42, 1.4), Vector3(-1, 0.42, 1.4), Vector3(1, 0.42, 2.5), Vector3(-1, 0.42, 2.5)], 0.42)
		"cart":
			k.box(Vector3(0, 0.5, 0), Vector3(1.3, 0.1, 2.1), Color("8b98ac"))
			k.box(Vector3(0, 0.85, 1.02), Vector3(1.3, 0.7, 0.05), Color("8b98ac"))
			k.lit().box(Vector3(0, 0.5, -1.06), Vector3(1.1, 0.04, 0.02), Color("ff962e"))
			for c in [[Vector3(-0.25, 0.82, -0.45), Vector3(0.62, 0.52, 0.8), "3a4452"], [Vector3(0.32, 0.76, -0.3), Vector3(0.44, 0.4, 0.95), "6b4a33"], [Vector3(-0.1, 0.8, 0.5), Vector3(0.9, 0.48, 0.6), "2b2e35"], [Vector3(0.05, 1.18, 0.0), Vector3(0.6, 0.22, 0.85), "7a2c2a"]]:
				g.box(c[0], c[1], Color(c[2]), Vector3(0, 0.1, 0), Vector2(0.95, 0.97))
			_wheels(k, [Vector3(0.55, 0.22, -0.8), Vector3(-0.55, 0.22, -0.8), Vector3(0.55, 0.22, 0.8), Vector3(-0.55, 0.22, 0.8)], 0.22)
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
		var col: Color = [paint, paint.lightened(0.2), Color("2b2d4a"), Color("878e9c")][i % 4]
		var xf := Transform3D(global_basis * Basis.from_euler(Vector3(randf(), randf(), randf())), c + Vector3(randf_range(-0.5, 0.5) * size.x, randf_range(-0.2, 0.5), randf_range(-0.5, 0.5) * size.z))
		Debris.spawn(level, MeshKit.new().box(Vector3.ZERO, s, col).mesh(), s, xf, _push * 4.0 + Vector3(randf_range(-5, 5), randf_range(6, 13), randf_range(-5, 5)))
	for i in 3:
		var w := MeshKit.new()
		_wheels(w, [Vector3.ZERO])
		Debris.spawn(level, w.mesh(), Vector3(0.3, 0.6, 0.6), Transform3D(global_basis, c), Vector3(randf_range(-7, 7), randf_range(5, 11), randf_range(-7, 7)))
	level.blast(c, KINDS[kind].radius)
	queue_free()
