class_name MeshKit
extends RefCounted
## Builds low-poly meshes from primitives into ONE surface (one draw call).
## Colour and finish live in vertices, so almost everything shares one material.
## Set `bone` before adding shapes to bind them to a skeleton bone.

const GLOSS := 0.5
const GLOW := 0.0

static var _mats := {}

var bone := -1
var xf := Transform3D.IDENTITY
var grime := 0.0  ## darkens the bottom of tall boxes, like street dirt and soft shadow
var _subs := {}  ## parts with another finish, see lit() and gloss()
var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _i := PackedInt32Array()
var _b := PackedInt32Array()
var _w := PackedFloat32Array()


## Shared tiling noise used by the road and sky shaders.
static func grain() -> Texture2D:
	if not _mats.has("grain"):
		var f := FastNoiseLite.new()
		f.seed = 4
		f.frequency = 0.012
		f.fractal_octaves = 5
		f.fractal_gain = 0.6
		var img := f.get_seamless_image(256, 256)
		img.convert(Image.FORMAT_RGB8)
		img.generate_mipmaps()
		_mats["grain"] = ImageTexture.create_from_image(img)
	return _mats["grain"]


static func shader(id: String) -> ShaderMaterial:
	if not _mats.has(id):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/%s.gdshader" % id)
		if id in ["road", "day_sky"]:
			m.set_shader_parameter("grain", grain())
		_mats[id] = m
	return _mats[id]


static func material(skinned: bool) -> Material:
	if not skinned:
		return shader("surface")
	if not _mats.has("skin"):
		var m: ShaderMaterial = shader("surface").duplicate()
		m.set_shader_parameter("rim", 0.55)
		m.next_pass = outline(0.014)
		_mats["skin"] = m
	return _mats["skin"]


## Toon surface with a black outline, for vehicles, weapons and other key props.
static func inked() -> ShaderMaterial:
	if not _mats.has("inked"):
		var m: ShaderMaterial = shader("surface").duplicate()
		m.set_shader_parameter("rim", 0.35)
		m.next_pass = outline(0.022)
		_mats["inked"] = m
	return _mats["inked"]


## Toon material for a sculpted mesh (tools/meshy): the path of its painted texture rides along as metadata.
static func painted(mesh: Mesh, rim: float, line: float) -> ShaderMaterial:
	var tex: String = mesh.get_meta("paint")
	var id := "painted:" + tex
	if not _mats.has(id):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/painted.gdshader")
		m.set_shader_parameter("paint", load(tex))
		m.set_shader_parameter("rim", rim)
		m.next_pass = outline(line, false)
		_mats[id] = m
	return _mats[id]


static func outline(width: float, from_mesh_kit := true) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/outline.gdshader")
	m.set_shader_parameter("width", width)
	m.set_shader_parameter("smooth_tangent", from_mesh_kit)
	return m


static func glow(col: Color, alpha := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(col, alpha)
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


func _sub(alpha: float) -> MeshKit:
	if not _subs.has(alpha):
		_subs[alpha] = MeshKit.new()
	var k: MeshKit = _subs[alpha]
	k.xf = xf
	k.bone = bone
	k.grime = 0.45 if alpha == GLOW and bone < 0 else 0.0  # windows glow from the ceiling down
	return k


## Same shapes, but self-lit: k.lit().box(...)
func lit() -> MeshKit:
	return _sub(GLOW)


## Same shapes, but polished: car paint, glass, visors.
func gloss() -> MeshKit:
	return _sub(GLOSS)


func is_empty() -> bool:
	return _v.is_empty() and _subs.is_empty()


func _vert(p: Vector3, n: Vector3, col: Color) -> void:
	_v.append(xf * p)
	_n.append((xf.basis.inverse().transposed() * n).normalized())
	_c.append(col)
	if bone >= 0:
		_b.append_array([bone, 0, 0, 0])
		_w.append_array([1.0, 0.0, 0.0, 0.0])


func _tri(a: int, b: int, c: int) -> void:
	# Godot front faces are clockwise: fix winding from the normal.
	var out := (_v[b] - _v[a]).cross(_v[c] - _v[a]).dot(_n[a] + _n[b] + _n[c])
	if out > 0.0:
		_i.append_array([a, c, b])
	else:
		_i.append_array([a, b, c])


## Flat polygon. `out` points roughly outwards and only picks the facing side.
func _poly(pts: Array, out: Vector3, col: Color, low := col) -> void:
	var n: Vector3 = (pts[1] - pts[0]).cross(pts[2] - pts[0]).normalized()
	if n.dot(out) < 0.0:
		n = -n
	var s := _v.size()
	for p: Vector3 in pts:
		_vert(p, n, low if p.y < 0.0 else col)
	for k in range(1, pts.size() - 1):
		_tri(s, s + k, s + k + 1)


## Box. `top` scales the top face (1 = straight box, 0.5 = tapered).
func box(c: Vector3, size: Vector3, col: Color, rot := Vector3.ZERO, top := Vector2.ONE) -> MeshKit:
	var keep := xf
	xf = xf * Transform3D(Basis.from_euler(rot), c)
	var h := size * 0.5
	var p := []
	for y in [-1.0, 1.0]:
		for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var t: Vector2 = top if y > 0 else Vector2.ONE
			p.append(Vector3(q.x * h.x * t.x, y * h.y, q.y * h.z * t.y))
	var low := col.darkened(grime) if size.y > 1.0 else col
	for f in [[0, 1, 2, 3, Vector3.DOWN], [4, 5, 6, 7, Vector3.UP], [0, 1, 5, 4, Vector3.FORWARD], [1, 2, 6, 5, Vector3.RIGHT], [2, 3, 7, 6, Vector3.BACK], [3, 0, 4, 7, Vector3.LEFT]]:
		_poly([p[f[0]], p[f[1]], p[f[2]], p[f[3]]], f[4], col, low)
	xf = keep
	return self


## Box seen only from the front (+Z): no back, and no ends unless asked for.
func slab(c: Vector3, size: Vector3, col: Color, ends := false) -> MeshKit:
	var keep := xf
	xf = xf.translated_local(c)
	var h := size * 0.5
	var low := col.darkened(grime) if size.y > 1.0 else col
	_poly([Vector3(-h.x, -h.y, h.z), Vector3(h.x, -h.y, h.z), Vector3(h.x, h.y, h.z), Vector3(-h.x, h.y, h.z)], Vector3.BACK, col, low)
	if ends:
		for s in [-1, 1]:
			_poly([Vector3(h.x * s, -h.y, -h.z), Vector3(h.x * s, -h.y, h.z), Vector3(h.x * s, h.y, h.z), Vector3(h.x * s, h.y, -h.z)], Vector3(s, 0, 0), col, low)
	xf = keep
	return self


## Cylinder / cone along Y.
func cyl(c: Vector3, r0: float, r1: float, height: float, col: Color, rot := Vector3.ZERO, seg := 10) -> MeshKit:
	var keep := xf
	xf = xf * Transform3D(Basis.from_euler(rot), c)
	var h := height * 0.5
	var s := _v.size()
	var low := col.darkened(grime) if height > 1.0 else col
	for k in seg + 1:
		var a := TAU * k / seg
		var d := Vector3(cos(a), 0, sin(a))
		var n := Vector3(d.x, (r0 - r1) / height, d.z)
		_vert(d * r0 + Vector3(0, -h, 0), n, low)
		_vert(d * r1 + Vector3(0, h, 0), n, col)
	for k in seg:
		var o := s + k * 2
		_tri(o, o + 1, o + 3)
		_tri(o, o + 3, o + 2)
	for cap in [[-h, r0, Vector3.DOWN], [h, r1, Vector3.UP]]:
		if cap[1] > 0.001:
			var pts := []
			for k in seg:
				var a := TAU * k / seg
				pts.append(Vector3(cos(a) * cap[1], cap[0], sin(a) * cap[1]))
			_poly(pts, cap[2], col)
	xf = keep
	return self


func ball(c: Vector3, r: Vector3, col: Color, seg := 12, rings := 7) -> MeshKit:
	var s := _v.size()
	for y in rings + 1:
		var t := PI * y / rings
		for k in seg + 1:
			var a := TAU * k / seg
			var d := Vector3(sin(t) * cos(a), cos(t), sin(t) * sin(a))
			_vert(c + d * r, d / r, col)
	for y in rings:
		for k in seg:
			var a := s + y * (seg + 1) + k
			var b := a + seg + 1
			if y > 0:
				_tri(a, a + 1, b + 1)
			if y < rings - 1:
				_tri(a, b + 1, b)
	return self


## Smooth tube through oval rings, bottom to top. ring = [centre, half width x, half depth z].
## Used for bodies, limbs and hair, where boxes and balls look like toys.
## Columns `from`..`to` of `seg` leave it open, like a jacket (front, -Z, is at seg * 3/4).
func loft(rings: Array, col: Color, seg := 12, from := 0, to := -1) -> MeshKit:
	var last := to if to >= 0 else seg
	var s := _v.size()
	var m := rings.size()
	for j in m:
		var r: Array = rings[j]
		var lo: Array = rings[maxi(j - 1, 0)]
		var hi: Array = rings[mini(j + 1, m - 1)]
		for k in range(from, last + 1):
			var a := TAU * k / seg
			var d := Vector3(cos(a), 0, sin(a))
			var up: Vector3 = (hi[0] + d * Vector3(hi[1], 0, hi[2])) - (lo[0] + d * Vector3(lo[1], 0, lo[2]))
			var side := Vector3(-sin(a) * r[1], 0, cos(a) * r[2])
			var n := up.cross(side)
			if n.dot(d) < 0.0:
				n = -n
			_vert(r[0] + d * Vector3(r[1], 0, r[2]), n, col)
	for j in m - 1:
		for k in last - from:
			var o := s + j * (last - from + 1) + k
			var u := o + last - from + 1
			_tri(o, o + 1, u + 1)
			_tri(o, u + 1, u)
	for cap in [[rings[0], Vector3.DOWN], [rings[m - 1], Vector3.UP]]:
		if cap[0][1] > 0.004 and last - from == seg:
			var pts := []
			for k in seg:
				var a := TAU * k / seg
				pts.append(cap[0][0] + Vector3(cos(a) * cap[0][1], 0, sin(a) * cap[0][2]))
			_poly(pts, cap[1], col)
	return self


## Side profile (x = along Z, y = up) pulled across X. Sections: [half width, shrink towards
## the profile's middle]; a few narrower sections round off the edges of a car body.
## Corners softer than ~50 degrees are shaded smooth.
func hull(profile: Array, sections: Array, col: Color, soften := 1) -> MeshKit:
	for round in soften:  # corner cutting
		var cut := []
		for k in profile.size():
			var a: Vector2 = profile[k]
			var b: Vector2 = profile[(k + 1) % profile.size()]
			cut.append(a.lerp(b, 0.22))
			cut.append(a.lerp(b, 0.78))
		profile = cut
	var mid := Vector2.ZERO
	for q: Vector2 in profile:
		mid += q / profile.size()
	var ring := func(x: float, f: float) -> Array:
		var out := []
		for q: Vector2 in profile:
			var t := mid + (q - mid) * f
			out.append(Vector3(x, t.y, t.x))
		return out
	var all := []
	for j in sections.size():
		all.append(ring.call(-sections[j][0], sections[j][1]))
	for j in range(sections.size() - 1, -1, -1):
		all.append(ring.call(sections[j][0], sections[j][1]))
	var faces := []
	var c := Vector3(0, mid.y, mid.x)
	for j in all.size() - 1:
		for k in profile.size():
			var n := (k + 1) % profile.size()
			var f := [all[j][k], all[j][n], all[j + 1][n], all[j + 1][k]]
			faces.append([f, (f[0] + f[1] + f[2] + f[3]) * 0.25 - c])
	for e in [[all[0], Vector3.LEFT], [all[-1], Vector3.RIGHT]]:
		var hub := Vector3(e[0][0].x, mid.y, mid.x)
		for k in profile.size():
			faces.append([[hub, e[0][k], e[0][(k + 1) % profile.size()]], e[1]])
	var shared := {}
	for f in faces:
		var n: Vector3 = (f[0][1] - f[0][0]).cross(f[0][2] - f[0][0]).normalized()
		f.append(-n if n.dot(f[1]) < 0.0 else n)
		for p: Vector3 in f[0]:
			var id := p.snapped(Vector3.ONE * 0.001)
			if not shared.has(id):
				shared[id] = []
			shared[id].append(f[2])
	for f in faces:
		var s := _v.size()
		for p: Vector3 in f[0]:
			var n := Vector3.ZERO
			for o: Vector3 in shared[p.snapped(Vector3.ONE * 0.001)]:
				if o.dot(f[2]) > 0.64:
					n += o
			_vert(p, n.normalized(), col)
		for k in range(1, f[0].size() - 1):
			_tri(s, s + k, s + k + 1)
	return self


## Sloped roof: ridge runs along X.
func roof(c: Vector3, size: Vector3, col: Color) -> MeshKit:
	var h := size * 0.5
	var a := [c + Vector3(-h.x, -h.y, -h.z), c + Vector3(h.x, -h.y, -h.z), c + Vector3(h.x, -h.y, h.z), c + Vector3(-h.x, -h.y, h.z)]
	var r := [c + Vector3(-h.x, h.y, 0), c + Vector3(h.x, h.y, 0)]
	_poly([a[0], a[1], r[1], r[0]], Vector3(0, 1, -1), col)
	_poly([a[3], a[2], r[1], r[0]], Vector3(0, 1, 1), col)
	_poly([a[1], a[2], r[1]], Vector3.RIGHT, col)
	_poly([a[0], a[3], r[0]], Vector3.LEFT, col)
	_poly(a, Vector3.DOWN, col.darkened(0.3))
	return self


## Pointed (Maratha style) arch opening, flat, facing +Z.
func arch(p: Vector3, w: float, h: float, col: Color, depth := 0.0) -> MeshKit:
	var pts := [Vector3(-w * 0.5, 0, depth), Vector3(w * 0.5, 0, depth)]
	for t in 5:
		var a := t / 4.0
		pts.append(Vector3(w * 0.5 * cos(a * PI * 0.5), h * (0.62 + 0.38 * pow(sin(a * PI * 0.5), 0.8)), depth))
	for t in range(3, -1, -1):
		pts.append(pts[2 + t] * Vector3(-1, 1, 1))
	var moved := []
	for q: Vector3 in pts:
		moved.append(p + q)
	_poly(moved, Vector3.BACK, col)
	return self


## ink = draw a black outline around the whole thing.
func mesh(ink := false) -> ArrayMesh:
	for alpha: float in _subs:
		var k: MeshKit = _subs[alpha]
		var base := _v.size()
		_v.append_array(k._v)
		_n.append_array(k._n)
		_b.append_array(k._b)
		_w.append_array(k._w)
		for c in k._c:
			_c.append(Color(c, alpha))
		for i in k._i:
			_i.append(base + i)
	_subs.clear()
	var m := ArrayMesh.new()
	if _v.is_empty():
		return m
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = _v
	arr[Mesh.ARRAY_NORMAL] = _n
	arr[Mesh.ARRAY_COLOR] = _c
	arr[Mesh.ARRAY_INDEX] = _i
	if ink or not _b.is_empty():
		arr[Mesh.ARRAY_TANGENT] = _smooth_normals()
	if not _b.is_empty():
		arr[Mesh.ARRAY_BONES] = _b
		arr[Mesh.ARRAY_WEIGHTS] = _w
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.surface_set_material(0, inked() if ink and _b.is_empty() else material(not _b.is_empty()))
	return m


func _smooth_normals() -> PackedFloat32Array:
	var sum := {}
	for i in _v.size():
		var id := Vector3i((_v[i] * 500.0).round())
		sum[id] = sum.get(id, Vector3.ZERO) + _n[i]
	var out := PackedFloat32Array()
	for i in _v.size():
		var n: Vector3 = sum[Vector3i((_v[i] * 500.0).round())]
		n = n.normalized() if n.length_squared() > 0.01 else _n[i]
		out.append_array([n.x, n.y, n.z, 1.0])
	return out


func node(ink := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh(ink)
	return mi
