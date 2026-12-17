class_name MeshKit
extends RefCounted
## Builds low-poly cartoon meshes from primitives into ONE surface (one draw call).
## Colours live in vertices, so almost everything shares one material.
## Set `bone` before adding shapes to bind them to a skeleton bone.

static var _mats := {}

var bone := -1
var glow_kit: MeshKit  ## shapes added through lit() glow in the dark
var xf := Transform3D.IDENTITY
var _v := PackedVector3Array()
var _n := PackedVector3Array()
var _c := PackedColorArray()
var _uv := PackedVector2Array()
var _uv2 := PackedVector2Array()
var _i := PackedInt32Array()
var _b := PackedInt32Array()
var _w := PackedFloat32Array()


static func material(outlined: bool) -> StandardMaterial3D:
	if not _mats.has(outlined):
		var m := StandardMaterial3D.new()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
		m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		m.roughness = 0.85
		if outlined:
			var o := ShaderMaterial.new()
			o.shader = load("res://shaders/outline.gdshader")
			m.next_pass = o
		_mats[outlined] = m
	return _mats[outlined]


static func glow(col: Color, alpha := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(col, alpha)
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


static func glow_material() -> StandardMaterial3D:
	if not _mats.has("glow"):
		var m := glow(Color.WHITE)
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		_mats["glow"] = m
	return _mats["glow"]


## Same shapes, but self-lit: k.lit().box(...)
func lit() -> MeshKit:
	if glow_kit == null:
		glow_kit = MeshKit.new()
	glow_kit.xf = xf
	return glow_kit


func is_empty() -> bool:
	return _v.is_empty() and glow_kit == null


func _vert(p: Vector3, n: Vector3, grow: Vector3, col: Color) -> void:
	var g := (xf.basis * grow).normalized()
	_v.append(xf * p)
	_n.append((xf.basis * n).normalized())
	_c.append(col)
	_uv.append(Vector2(g.x, g.y))
	_uv2.append(Vector2(g.z, 0))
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


func _poly(pts: Array, grows: Array, col: Color) -> void:
	var n: Vector3 = (pts[1] - pts[0]).cross(pts[2] - pts[0]).normalized()
	var mid := Vector3.ZERO
	for g in grows:
		mid += g
	if n.dot(mid) < 0.0:
		n = -n
	var s := _v.size()
	for k in pts.size():
		_vert(pts[k], n, grows[k], col)
	for k in range(1, pts.size() - 1):
		_tri(s, s + k, s + k + 1)


## Box. `top` scales the top face (1 = straight box, 0.5 = tapered).
func box(c: Vector3, size: Vector3, col: Color, rot := Vector3.ZERO, top := Vector2.ONE) -> MeshKit:
	var keep := xf
	xf = xf * Transform3D(Basis.from_euler(rot), c)
	var h := size * 0.5
	var p := []
	var g := []
	for y in [-1.0, 1.0]:
		for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var t: Vector2 = top if y > 0 else Vector2.ONE
			p.append(Vector3(q.x * h.x * t.x, y * h.y, q.y * h.z * t.y))
			g.append(Vector3(q.x, y, q.y))
	for f in [[0, 1, 2, 3], [4, 5, 6, 7], [0, 1, 5, 4], [1, 2, 6, 5], [2, 3, 7, 6], [3, 0, 4, 7]]:
		_poly([p[f[0]], p[f[1]], p[f[2]], p[f[3]]], [g[f[0]], g[f[1]], g[f[2]], g[f[3]]], col)
	xf = keep
	return self


## Cylinder / cone along Y.
func cyl(c: Vector3, r0: float, r1: float, height: float, col: Color, rot := Vector3.ZERO, seg := 10) -> MeshKit:
	var keep := xf
	xf = xf * Transform3D(Basis.from_euler(rot), c)
	var h := height * 0.5
	var s := _v.size()
	for k in seg + 1:
		var a := TAU * k / seg
		var d := Vector3(cos(a), 0, sin(a))
		var n := Vector3(d.x, (r0 - r1) / height, d.z)
		_vert(d * r0 + Vector3(0, -h, 0), n, d + Vector3.DOWN * 0.6, col)
		_vert(d * r1 + Vector3(0, h, 0), n, d + Vector3.UP * 0.6, col)
	for k in seg:
		var o := s + k * 2
		_tri(o, o + 1, o + 3)
		_tri(o, o + 3, o + 2)
	for cap in [[-h, r0, Vector3.DOWN], [h, r1, Vector3.UP]]:
		if cap[1] > 0.001:
			var pts := []
			var gr := []
			for k in seg:
				var a := TAU * k / seg
				var d := Vector3(cos(a), 0, sin(a))
				pts.append(d * cap[1] + Vector3(0, cap[0], 0))
				gr.append(d + cap[2] * 0.6)
			_poly(pts, gr, col)
	xf = keep
	return self


func ball(c: Vector3, r: Vector3, col: Color, seg := 12, rings := 7) -> MeshKit:
	var s := _v.size()
	for y in rings + 1:
		var t := PI * y / rings
		for k in seg + 1:
			var a := TAU * k / seg
			var d := Vector3(sin(t) * cos(a), cos(t), sin(t) * sin(a))
			_vert(c + d * r, d / r, d, col)
	for y in rings:
		for k in seg:
			var a := s + y * (seg + 1) + k
			var b := a + seg + 1
			if y > 0:
				_tri(a, a + 1, b + 1)
			if y < rings - 1:
				_tri(a, b + 1, b)
	return self


## Sloped roof: ridge runs along X.
func roof(c: Vector3, size: Vector3, col: Color) -> MeshKit:
	var h := size * 0.5
	var a := [c + Vector3(-h.x, -h.y, -h.z), c + Vector3(h.x, -h.y, -h.z), c + Vector3(h.x, -h.y, h.z), c + Vector3(-h.x, -h.y, h.z)]
	var r := [c + Vector3(-h.x, h.y, 0), c + Vector3(h.x, h.y, 0)]
	var ga := [Vector3(-1, -1, -1), Vector3(1, -1, -1), Vector3(1, -1, 1), Vector3(-1, -1, 1)]
	var gr := [Vector3(-1, 1, 0), Vector3(1, 1, 0)]
	_poly([a[0], a[1], r[1], r[0]], [ga[0], ga[1], gr[1], gr[0]], col)
	_poly([a[3], a[2], r[1], r[0]], [ga[3], ga[2], gr[1], gr[0]], col)
	_poly([a[1], a[2], r[1]], [ga[1], ga[2], gr[1]], col)
	_poly([a[0], a[3], r[0]], [ga[0], ga[3], gr[0]], col)
	_poly(a, ga, col.darkened(0.3))
	return self


func mesh(outlined := false) -> ArrayMesh:
	var m := ArrayMesh.new()
	if not _v.is_empty():
		_surface(m, material(outlined))
	if glow_kit:
		glow_kit._surface(m, glow_material())
	return m


func _surface(m: ArrayMesh, mat: Material) -> void:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = _v
	arr[Mesh.ARRAY_NORMAL] = _n
	arr[Mesh.ARRAY_COLOR] = _c
	arr[Mesh.ARRAY_TEX_UV] = _uv
	arr[Mesh.ARRAY_TEX_UV2] = _uv2
	arr[Mesh.ARRAY_INDEX] = _i
	if not _b.is_empty():
		arr[Mesh.ARRAY_BONES] = _b
		arr[Mesh.ARRAY_WEIGHTS] = _w
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	m.surface_set_material(m.get_surface_count() - 1, mat)


func node(outlined := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh(outlined)
	return mi
