class_name Props
## Street furniture. Each kit is built once and repeated with MultiMesh. Origin on the ground,
## customers stand on the +Z side.

const LEAF := Color("55c15f")
const INK := Color("2b2d4a")
const WOOD := Color("b06a3b")

static var _kits := {}


static func mesh(id: String) -> Mesh:
	if not _kits.has(id):
		var k := MeshKit.new()
		Callable(Props, "_" + id).call(k)
		_kits[id] = k.mesh(id not in ["lamp", "kerb", "dash"])
	return _kits[id]


## Puts many copies of one kit in the level: one draw call per 64 m of street, hidden far away.
static func scatter(l: Node, id: String, at: Array, far := 95.0) -> void:
	var groups := {}
	for xf: Transform3D in at:
		var cell := Vector2i((Vector2(xf.origin.x, xf.origin.z) / 64.0).floor())
		if not groups.has(cell):
			groups[cell] = []
		groups[cell].append(xf)
	for cell in groups:
		var mid := Vector3.ZERO
		for xf: Transform3D in groups[cell]:
			mid += xf.origin / groups[cell].size()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh(id)
		mm.instance_count = groups[cell].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, groups[cell][i].translated(-mid))
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.position = mid  # visibility range is measured from here
		n.visibility_range_end = far
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		l.add_child(n)


static func spot(p: Vector3, face: Vector3, s := 1.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, atan2(face.x, face.z)).scaled(Vector3.ONE * s), p)


static func _lamp(k: MeshKit) -> void:
	Landmarks.lamp(k, Vector3.ZERO, Vector3(0, 0, 1), Landmarks.WARM)


static func _kerb(k: MeshKit) -> void:
	k.box(Vector3(-1, 0.06, 0), Vector3(2.0, 0.16, 0.25), Color("ffd02e"))
	k.box(Vector3(1, 0.06, 0), Vector3(2.0, 0.16, 0.25), Color("3a3d5c"))


static func _dash(k: MeshKit) -> void:
	k.box(Vector3(0, 0.06, 0), Vector3(0.18, 0.03, 2.6), Color("fffbe8"))


static func _tree(k: MeshKit) -> void:
	var bark := Color("9a6240")
	k.cyl(Vector3(0, 1.4, 0), 0.26, 0.16, 2.8, bark, Vector3.ZERO, 8)
	for a in 3:
		var d := Vector3(cos(a * 2.1), 0, sin(a * 2.1))
		k.cyl(Vector3(0, 3.0, 0) + d * 0.5, 0.11, 0.05, 1.5, bark, Vector3(d.z * 0.7, 0, -d.x * 0.7), 6)
	for b in [[0, 4.5, 0, 1.35], [1.1, 3.9, 0.3, 0.95], [-0.9, 3.85, 0.75, 1.0], [-0.5, 4.0, -1.0, 0.95], [0.6, 4.1, -0.9, 0.85], [0.35, 3.8, 1.1, 0.8]]:
		k.ball(Vector3(b[0], b[1], b[2]), Vector3(b[3], b[3] * 0.78, b[3]), LEAF.lightened(clampf((b[1] - 3.8) * 0.22, 0.0, 0.2)), 11, 7)
	k.cyl(Vector3(0, 0.2, 0), 0.8, 0.75, 0.4, Color("e0553d"), Vector3.ZERO, 12)
	k.cyl(Vector3(0, 0.42, 0), 0.84, 0.84, 0.08, Color.WHITE, Vector3.ZERO, 12)


static func _canopy(k: MeshKit, y: float, size: Vector2, a: Color, b: Color) -> void:
	var n := 6
	for i in n:
		var x := (i + 0.5 - n * 0.5) * size.x / n
		var c := a if i % 2 else b
		k.box(Vector3(x, y, 0), Vector3(size.x / n, 0.06, size.y), c, Vector3(0.2, 0, 0))
		k.box(Vector3(x, y - size.y * 0.1 - 0.1, size.y * 0.49), Vector3(size.x / n, 0.22, 0.04), c)


## Chai tapri: counter, kettle, glasses, biscuit jars.
static func _chai(k: MeshKit) -> void:
	k.box(Vector3(0, 0.5, 0), Vector3(1.9, 0.9, 0.8), Color("1fa7a0"))
	k.box(Vector3(0, 0.5, 0.41), Vector3(1.6, 0.6, 0.03), Color("ffd23f"))
	k.box(Vector3(0, 0.98, 0), Vector3(2.0, 0.08, 0.92), WOOD)
	for s in [-1, 1]:
		for z in [-0.38, 0.38]:
			k.cyl(Vector3(0.92 * s, 1.6, z), 0.03, 0.03, 1.3, INK, Vector3.ZERO, 6)
	_canopy(k, 2.3, Vector2(2.2, 1.5), Color("f0433f"), Color("fff6e0"))
	k.cyl(Vector3(-0.55, 1.08, 0), 0.2, 0.2, 0.12, INK, Vector3.ZERO, 10)
	k.gloss().cyl(Vector3(-0.55, 1.28, 0), 0.22, 0.15, 0.3, Color("d5dcec"), Vector3.ZERO, 12)
	k.cyl(Vector3(-0.27, 1.32, 0), 0.05, 0.025, 0.24, Color("d5dcec"), Vector3(0, 0, -0.9), 6)
	for i in 4:
		k.cyl(Vector3(-0.1 + i * 0.13, 1.08, 0.25), 0.045, 0.035, 0.13, Color("d98a3a"), Vector3.ZERO, 7)
	for i in 3:
		k.gloss().cyl(Vector3(0.28 + i * 0.25, 1.17, -0.1), 0.1, 0.1, 0.28, [Color("ffb84a"), Color("ff8f6b"), Color("8bd47a")][i], Vector3.ZERO, 9)
		k.cyl(Vector3(0.28 + i * 0.25, 1.34, -0.1), 0.1, 0.1, 0.06, Color("f0433f"), Vector3.ZERO, 9)


## Thela: hand cart piled with fruit.
static func _fruit(k: MeshKit) -> void:
	k.box(Vector3(0, 0.82, 0), Vector3(2.0, 0.12, 1.1), Color("3b78e0"))
	k.box(Vector3(0, 0.95, 0.53), Vector3(2.0, 0.16, 0.06), Color("ffd23f"))
	k.box(Vector3(0, 0.95, -0.53), Vector3(2.0, 0.16, 0.06), Color("ffd23f"))
	for s in [-1, 1]:
		for z in [-0.45, 0.45]:
			k.cyl(Vector3(0.7 * s, 0.36, z), 0.36, 0.36, 0.07, INK, Vector3(PI / 2, 0, 0), 12)
			k.cyl(Vector3(0.7 * s, 0.36, z), 0.24, 0.24, 0.09, Color("f0433f"), Vector3(PI / 2, 0, 0), 10)
		k.cyl(Vector3(0.95 * s, 1.5, -0.45), 0.03, 0.03, 1.3, INK, Vector3.ZERO, 6)
		k.cyl(Vector3(0.95 * s, 1.5, 0.45), 0.03, 0.03, 1.2, INK, Vector3.ZERO, 6)
	_canopy(k, 2.2, Vector2(2.2, 1.5), Color("22b07d"), Color("fff6e0"))
	for h in [[-0.66, "ff9a1f"], [0.0, "e6344a"], [0.66, "ffd23f"]]:
		for q in [[-0.17, 0, -0.17], [0.17, 0, -0.17], [-0.17, 0, 0.17], [0.17, 0, 0.17], [0, 0.17, 0]]:
			k.ball(Vector3(h[0] + q[0], 0.99 + q[1], q[2]), Vector3.ONE * 0.16, Color(h[1]), 7, 5)


## Parked scooter, side on to the road.
static func _scooter(k: MeshKit) -> void:
	var g := k.gloss()
	var c := Color("ff5d8f")
	for x in [-0.58, 0.55]:
		k.cyl(Vector3(x, 0.24, 0), 0.24, 0.24, 0.12, INK, Vector3(PI / 2, 0, 0), 12)
		k.cyl(Vector3(x, 0.24, 0), 0.12, 0.12, 0.14, Color("d5dcec"), Vector3(PI / 2, 0, 0), 10)
	g.ball(Vector3(0.5, 0.52, 0), Vector3(0.46, 0.27, 0.2), c, 12, 7)
	g.box(Vector3(-0.05, 0.3, 0), Vector3(0.7, 0.08, 0.3), c)
	g.box(Vector3(-0.46, 0.64, 0), Vector3(0.07, 0.72, 0.36), c, Vector3(0, 0, -0.22), Vector2(1, 0.8))
	k.ball(Vector3(0.36, 0.82, 0), Vector3(0.42, 0.09, 0.15), INK, 10, 5)
	k.cyl(Vector3(-0.5, 1.02, 0), 0.025, 0.025, 0.66, INK, Vector3(PI / 2, 0, 0), 6)
	g.ball(Vector3(-0.56, 0.98, 0), Vector3(0.13, 0.12, 0.13), c, 10, 6)
	k.lit().ball(Vector3(-0.66, 0.98, 0), Vector3(0.05, 0.08, 0.08), Color("fff3c4"), 8, 5)


## Tulsi pot and water matka by the wall.
static func _pots(k: MeshKit) -> void:
	k.loft([[Vector3(-0.3, 0, 0), 0.16, 0.16], [Vector3(-0.3, 0.2, 0), 0.28, 0.28], [Vector3(-0.3, 0.4, 0), 0.2, 0.2], [Vector3(-0.3, 0.48, 0), 0.13, 0.13], [Vector3(-0.3, 0.54, 0), 0.17, 0.17]], Color("e2703a"), 12)
	k.box(Vector3(0.35, 0.28, 0), Vector3(0.46, 0.56, 0.46), Color("e0553d"), Vector3.ZERO, Vector2(1.15, 1.15))
	k.box(Vector3(0.35, 0.3, 0.25), Vector3(0.2, 0.2, 0.03), Color("ffd23f"), Vector3(0, 0, PI / 4))
	k.ball(Vector3(0.35, 0.85, 0), Vector3(0.36, 0.36, 0.36), LEAF, 9, 6)


## A painted Meshy sculpt from assets/models (see tools/meshy).
static func sculpt(id: String, line := 0.016) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = load("res://assets/models/%s.res" % id)
	n.material_override = MeshKit.painted(n.mesh, 0.0, line)
	return n
