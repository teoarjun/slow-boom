extends SceneTree
## Meshy test models -> game-ready toon assets. No Blender needed:
##   godot --headless --path . -s res://tools/meshy/meshy.gd -- export <work dir>
##   python3 tools/meshy/decimate.py <work dir>        (needs: pip install fast-simplification)
##   godot --headless --path . -s res://tools/meshy/meshy.gd -- build <work dir>
## Originals stay in assets/incoming/raw/. Decimated OBJs (Mixamo/Blender) go to assets/incoming/decimated/,
## game assets to assets/models/. Everything faces -Z, 1 unit = 1 m, pivot at the bottom centre.

const RAW := "res://assets/incoming/raw/"
const DECIMATED := "res://assets/incoming/decimated/"
const OUT := "res://assets/models/"

## src: part of the Meshy file name. tris: decimation target. turn: degrees about Y to face -Z.
## height: metres after scaling. keep_z: Meshy put two copies of the wall in one file; keep the z < 0 one.
const MODELS := {
	"hero_01_commando": {"src": "commando_hero", "tris": 10000, "turn": 0.0, "height": 1.80, "body": "capsule", "radius": 0.30, "mat": "character"},
	"goon_01_street": {"src": "street_goon", "tris": 6000, "turn": 0.0, "height": 1.90, "body": "capsule", "radius": 0.40, "mat": "character"},
	"wall_fort_01": {"src": "wall_section", "tris": 20000, "turn": 0.0, "height": 4.0, "body": "box", "mat": "wall", "keep_z": -1},
	"veh_auto_01": {"src": "auto_rickshaw", "tris": 5000, "turn": -90.0, "height": 2.0, "body": "box", "mat": "prop"},
}


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() < 2:
		push_error("usage: -- export|build <work dir>")
	elif args[0] == "export":
		_export(args[1])
	elif args[0] == "build":
		_build(args[1])
	quit()


# --- export: raw file -> welded OBJ, Y-up, original Meshy scale --------------------------------

func _export(work: String) -> void:
	var targets := PackedStringArray()
	for f in DirAccess.get_files_at(RAW):
		for id in MODELS:
			if MODELS[id].src in f and (f.ends_with(".fbx") or f.ends_with(".glb")):
				_export_one(RAW + f, id, work)
				targets.append("%s %d" % [id, MODELS[id].tris])
	FileAccess.open(work.path_join("targets.txt"), FileAccess.WRITE).store_string("\n".join(targets))


func _export_one(path: String, id: String, work: String) -> void:
	var fbx := path.ends_with(".fbx")
	var doc: GLTFDocument = FBXDocument.new() if fbx else GLTFDocument.new()
	var st: GLTFState = FBXState.new() if fbx else GLTFState.new()
	doc.append_from_file(ProjectSettings.globalize_path(path), st)
	var root: Node3D = doc.generate_scene(st)
	var pos := PackedVector3Array()
	var faces := PackedInt32Array()
	var weld := {}
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		var xf := mi.transform  # FBX: Z-up at x100 lives in the node transform
		var p := mi.get_parent()
		while p is Node3D:
			xf = p.transform * xf
			p = p.get_parent()
		for s in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(s)
			var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var I: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] else PackedInt32Array(range(V.size()))
			var remap := PackedInt32Array()
			for v in V:
				var w: Vector3 = xf * v
				var key := Vector3i((w * 1e5).round())  # weld split normals so the decimator sees one surface
				if not weld.has(key):
					weld[key] = pos.size()
					pos.append(w)
				remap.append(weld[key])
			for t in range(0, I.size(), 3):
				var tri := [remap[I[t]], remap[I[t + 1]], remap[I[t + 2]]]
				if tri[0] == tri[1] or tri[1] == tri[2] or tri[0] == tri[2]:
					continue
				if MODELS[id].has("keep_z") and signf((pos[tri[0]] + pos[tri[1]] + pos[tri[2]]).z) != MODELS[id].keep_z:
					continue
				faces.append_array(tri)
	root.free()
	_write_obj(work.path_join(id + "_raw.obj"), pos, faces, PackedVector3Array())
	print("%s: %d tris from %s" % [id, faces.size() / 3, path.get_file()])


# --- build: decimated OBJ -> oriented, scaled, coloured mesh + scene ----------------------------

func _build(work: String) -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	DirAccess.make_dir_recursive_absolute(DECIMATED)
	var mats := {"character": _toon(0.55, 0.014), "prop": _toon(0.35, 0.022), "wall": _toon(0.0, 0.022)}
	for k in mats:
		ResourceSaver.save(mats[k], OUT + "toon_%s.tres" % k)
		mats[k] = load(OUT + "toon_%s.tres" % k)
	for id in MODELS:
		var path := work.path_join(id + ".obj")
		if FileAccess.file_exists(path):
			_build_one(id, path, mats[MODELS[id].mat])


func _build_one(id: String, path: String, mat: Material) -> void:
	var d: Dictionary = MODELS[id]
	var V := PackedVector3Array()
	var F := PackedInt32Array()
	for l in FileAccess.get_file_as_string(path).split("\n"):
		var p := l.split(" ", false)
		if p.size() == 4 and p[0] == "v":
			V.append(Vector3(p[1].to_float(), p[2].to_float(), p[3].to_float()))
		elif p.size() == 4 and p[0] == "f":
			F.append_array([p[1].to_int() - 1, p[2].to_int() - 1, p[3].to_int() - 1])
	# Turn to face -Z, scale to real height, pivot at the bottom centre.
	var b := Basis(Vector3.UP, deg_to_rad(d.turn))
	var box := AABB(b * V[0], Vector3.ZERO)
	for v in V:
		box = box.expand(b * v)
	var s: float = d.height / box.size.y
	var shift := -Vector3(box.get_center().x, box.position.y, box.get_center().z)
	for i in V.size():
		V[i] = (b * V[i] + shift) * s
	# Outward = counter-clockwise; Godot draws clockwise front faces, so flip on output.
	var vol := 0.0
	for t in range(0, F.size(), 3):
		vol += V[F[t]].dot(V[F[t + 1]].cross(V[F[t + 2]]))
	if vol < 0.0:
		for t in range(0, F.size(), 3):
			var x := F[t + 1]
			F[t + 1] = F[t + 2]
			F[t + 2] = x
	# Smooth, area-weighted normals: toon steps stay clean and the inverted-hull outline stays closed.
	var N := PackedVector3Array()
	N.resize(V.size())
	for t in range(0, F.size(), 3):
		var n := (V[F[t + 1]] - V[F[t]]).cross(V[F[t + 2]] - V[F[t]])
		for k in 3:
			N[F[t + k]] += n
	for i in N.size():
		N[i] = N[i].normalized()
	# One colour per triangle, from its centre: crisp toon borders instead of smears across big
	# triangles. A vertex is split only where colours meet; it keeps its smooth normal.
	var paint := "_paint_" + id.substr(0, id.find("_"))
	var V2 := PackedVector3Array()
	var N2 := PackedVector3Array()
	var C := PackedColorArray()
	var split := {}
	var I := PackedInt32Array()
	for t in range(0, F.size(), 3):
		var mid := (V[F[t]] + V[F[t + 1]] + V[F[t + 2]]) / 3.0
		var nrm := (N[F[t]] + N[F[t + 1]] + N[F[t + 2]]).normalized()
		var col: Color = call(paint, mid / d.height, nrm)
		for k in [0, 2, 1]:
			var key := [F[t + k], col]
			if not split.has(key):
				split[key] = V2.size()
				V2.append(V[F[t + k]])
				N2.append(N[F[t + k]])
				C.append(col)
			I.append(split[key])
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = V2
	a[Mesh.ARRAY_NORMAL] = N2
	a[Mesh.ARRAY_COLOR] = C
	a[Mesh.ARRAY_INDEX] = I
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	mesh.surface_set_material(0, mat)
	mesh.resource_name = id
	ResourceSaver.save(mesh, OUT + id + ".res")
	mesh = load(OUT + id + ".res")
	_write_obj(ProjectSettings.globalize_path(DECIMATED + id + ".obj"), V, F, N)
	_save_scene(id, d, mesh)
	var sz := mesh.get_aabb().size
	print("%s: %d tris, %.2f x %.2f x %.2f m (w x h x d)" % [id, I.size() / 3, sz.x, sz.y, sz.z])


func _save_scene(id: String, d: Dictionary, mesh: ArrayMesh) -> void:
	var body: PhysicsBody3D = CharacterBody3D.new() if d.body == "capsule" else StaticBody3D.new()
	body.name = id
	var mi := MeshInstance3D.new()
	mi.name = "Mesh"
	mi.mesh = mesh
	body.add_child(mi)
	var cs := CollisionShape3D.new()
	cs.name = "Collision"
	var box := mesh.get_aabb()
	if d.body == "capsule":
		var c := CapsuleShape3D.new()
		c.radius = d.radius
		c.height = box.size.y
		cs.shape = c
		cs.position.y = box.size.y * 0.5
	else:
		var bs := BoxShape3D.new()
		bs.size = box.size
		cs.shape = bs
		cs.position = box.get_center()
	body.add_child(cs)
	mi.owner = body
	cs.owner = body
	var ps := PackedScene.new()
	ps.pack(body)
	ResourceSaver.save(ps, OUT + id + ".tscn")
	body.free()


func _toon(rim: float, outline: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/surface.gdshader")
	m.set_shader_parameter("rim", rim)
	var o := ShaderMaterial.new()
	o.shader = load("res://shaders/outline.gdshader")
	o.set_shader_parameter("width", outline)
	o.set_shader_parameter("smooth_tangent", false)  # normals are already smooth
	o.set_shader_parameter("ink", Color(0.08, 0.07, 0.16))  # headless save would write null
	m.next_pass = o
	return m


# --- placeholder palette: bands by height (h = 0 feet .. 1 top), |x| and z in model heights -------
# Alpha is the finish the toon shader reads: 1 matte, 0.5 gloss.

func _paint_hero(p: Vector3, _n: Vector3) -> Color:
	var h := p.y
	var ax := absf(p.x)
	if h < 0.065:
		return Color("3b2a20")  # boots
	if ax > 0.17 and h > 0.26 and h < 0.80:
		return Color("c68a5e") if h < 0.66 else Color("4f5e34")  # forearms and hands, sleeves
	if h < 0.46:
		return Color("6b7a44")  # trousers
	if h < 0.53 and ax < 0.19:
		return Color("8a6f45")  # belt pouches
	if h < 0.79:
		return Color("3f4c2a")  # vest
	if h > 0.935 or (h > 0.86 and p.z > 0.03):
		return Color("1d1a1a")  # hair
	return Color("c68a5e")  # face and neck


func _paint_goon(p: Vector3, _n: Vector3) -> Color:
	var h := p.y
	var ax := absf(p.x)
	if h < 0.06:
		return Color("2a2a2a")  # shoes
	if ax > 0.22 and h > 0.15 and h < 0.80:
		return Color("a86b45")  # bare arms
	if h < 0.40:
		return Color("3b5b8c")  # jeans
	if h < 0.45:
		return Color("2a2a2a")  # belt
	if h < 0.78:
		return Color("b8323a") if ax < 0.09 and p.z < 0.0 else Color("2e2a2e")  # tee under an open vest
	if h > 0.91:
		return Color("1a1414")  # hair
	return Color("a86b45")


func _paint_wall(p: Vector3, _n: Vector3) -> Color:
	var h := p.y
	if h > 0.97:
		return Color("ff8a1e")  # saffron flag tips
	if h < 0.08:
		return Color("8c6a48")  # plinth
	if h > 0.74:
		return Color("e0b277")  # battlements
	return Color("c9955a")  # sandstone


func _paint_veh(p: Vector3, n: Vector3) -> Color:
	var h := p.y
	if h < 0.17:
		return Color("26242c")  # tyres and floor pan
	if h > 0.70:
		return Color("ffd21f")  # canopy
	if n.y > 0.75 and h < 0.45:
		return Color("3a3440")  # seat and floor
	return Color(Color("2f9a4c"), 0.5)  # glossy green body


func _write_obj(path: String, V: PackedVector3Array, F: PackedInt32Array, N: PackedVector3Array) -> void:
	var sb := PackedStringArray()
	for v in V:
		sb.append("v %.5f %.5f %.5f" % [v.x, v.y, v.z])
	for n in N:
		sb.append("vn %.4f %.4f %.4f" % [n.x, n.y, n.z])
	for t in range(0, F.size(), 3):
		if N.is_empty():
			sb.append("f %d %d %d" % [F[t] + 1, F[t + 1] + 1, F[t + 2] + 1])
		else:
			sb.append("f %d//%d %d//%d %d//%d" % [F[t] + 1, F[t] + 1, F[t + 1] + 1, F[t + 1] + 1, F[t + 2] + 1, F[t + 2] + 1])
	FileAccess.open(path, FileAccess.WRITE).store_string("\n".join(sb) + "\n")
