extends SceneTree
## Meshy sculpts -> game assets. No Blender needed:
##   godot --headless --path . -s res://tools/meshy/meshy.gd -- export <work>
##   python3 tools/meshy/decimate.py <work>
##   godot --headless --path . -s res://tools/meshy/meshy.gd -- unwrap <work>
##   python3 tools/meshy/paint.py <work>          (pip install fast-simplification numpy scipy pillow)
##   godot --headless --path . -s res://tools/meshy/meshy.gd -- build <work>
## Originals stay in assets/incoming/raw/, decimated OBJs in assets/incoming/decimated/. Props go to
## assets/models/, rigged characters to assets/characters/ (see rig.gd). 1 unit = 1 m, facing -Z.

const RAW := "res://assets/incoming/raw/"
const DECIMATED := "res://assets/incoming/decimated/"
const OUT := "res://assets/models/"

## src: part of the Meshy file name. tris: decimation target. turn: degrees about Y to face -Z.
## height: metres. keep_z: Meshy put two copies of the wall in one file; keep the z < 0 one.
const MODELS := {
	"hero_01_commando": {"src": "commando_hero", "tris": 10000, "turn": 180.0, "height": 1.80, "rig": ["commando"]},
	"goon_01_street": {"src": "street_goon", "tris": 6000, "turn": 180.0, "height": 1.90, "rig": ["bandana_a", "bandana_b", "bandana_c"]},
	"wall_fort_01": {"src": "wall_section", "tris": 20000, "turn": 0.0, "height": 4.0, "keep_z": -1},
	"veh_auto_01": {"src": "auto_rickshaw", "tris": 5000, "turn": -90.0, "height": 2.1},
}


func _initialize() -> void:
	await process_frame  # the rig needs a live tree
	var args := OS.get_cmdline_user_args()
	if args.size() < 2:
		push_error("usage: -- export|unwrap|build <work dir>")
	elif args[0] == "export":
		_export(args[1])
	elif args[0] == "unwrap":
		for id in MODELS:
			_unwrap(args[1], id)
	elif args[0] == "build":
		for id in MODELS:
			if args.size() < 3 or id in args:
				_build(args[1], id)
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


# --- unwrap: one UV atlas per decimated mesh (Godot's lightmapper carries xatlas) ----------------

func _unwrap(work: String, id: String) -> void:
	var m := _read(work.path_join(id + ".obj"))
	var area := 0.0
	for t in range(0, m.i.size(), 3):
		area += (m.v[m.i[t + 1]] - m.v[m.i[t]]).cross(m.v[m.i[t + 2]] - m.v[m.i[t]]).length() * 0.5
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = m.v
	a[Mesh.ARRAY_NORMAL] = _smooth(m.v, m.i)
	a[Mesh.ARRAY_INDEX] = m.i
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var err := mesh.lightmap_unwrap(Transform3D.IDENTITY, sqrt(area / 0.6) / 1024.0)
	a = mesh.surface_get_arrays(0)
	var sb := PackedStringArray()
	for v: Vector3 in a[Mesh.ARRAY_VERTEX]:
		sb.append("v %.6f %.6f %.6f" % [v.x, v.y, v.z])
	for u: Vector2 in a[Mesh.ARRAY_TEX_UV2]:
		sb.append("vt %.6f %.6f" % [u.x, u.y])
	var I: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for t in range(0, I.size(), 3):
		sb.append("f %d/%d %d/%d %d/%d" % [I[t] + 1, I[t] + 1, I[t + 1] + 1, I[t + 1] + 1, I[t + 2] + 1, I[t + 2] + 1])
	FileAccess.open(work.path_join(id + "_uv.obj"), FileAccess.WRITE).store_string("\n".join(sb) + "\n")
	print("%s: unwrap %s, atlas %s, %d tris" % [id, error_string(err), mesh.lightmap_size_hint, I.size() / 3])


# --- build: painted mesh -> props with collision-free scenes, or rigged characters ----------------

func _build(work: String, id: String) -> void:
	for dir in [OUT, DECIMATED]:
		DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir))
	var d: Dictionary = MODELS[id]
	var m := _read(work.path_join(id + "_uv.obj"))
	var raw: PackedVector3Array = m.v.duplicate()
	var turn := Basis(Vector3.UP, deg_to_rad(d.turn))
	var box := AABB(m.v[0], Vector3.ZERO)
	for v in m.v:
		box = box.expand(v)
	var s: float = d.height / box.size.y
	var base := Vector3(box.get_center().x, box.position.y, box.get_center().z)
	if d.has("rig"):  # the skeleton is centred on x = z = 0, so the body must be too
		base = Vector3(0, box.position.y, 0)
	for i in m.v.size():
		m.v[i] = turn * (m.v[i] - base) * s
	m.n = _smooth(m.v, m.i)
	_write_obj(ProjectSettings.globalize_path(DECIMATED + id + ".obj"), m.v, m.i, m.n)
	if d.has("rig"):
		var rig: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(work.path_join(id + ".json")))
		for k in d.rig.size():
			var skin: String = "" if d.rig.size() == 1 else "_" + "abc"[k]
			MeshyRig.bake(d.rig[k], d.height, m, rig, _texture(work.path_join(id + skin + ".png"), d.rig[k]))
		return
	var tex := _texture(work.path_join(id + ".png"), id)
	_prop(id, m, tex)
	if id == "wall_fort_01":  # half a wall: one tower and its curtain, the open end goes into a building
		var half := PackedInt32Array()
		for t in range(0, m.i.size(), 3):
			if m.v[m.i[t]].x + m.v[m.i[t + 1]].x + m.v[m.i[t + 2]].x < 0.0:
				half.append_array(m.i.slice(t, t + 3))
		m.i = half
		_prop("wall_fort_half", m, tex)


func _prop(id: String, m: Dictionary, tex: String) -> void:
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	var keep := {}
	var V := PackedVector3Array()
	var N := PackedVector3Array()
	var U := PackedVector2Array()
	var I := PackedInt32Array()
	for i in m.i:
		if not keep.has(i):
			keep[i] = V.size()
			V.append(m.v[i])
			N.append(m.n[i])
			U.append(m.uv[i])
		I.append(keep[i])
	a[Mesh.ARRAY_VERTEX] = V
	a[Mesh.ARRAY_NORMAL] = N
	a[Mesh.ARRAY_TEX_UV] = U
	a[Mesh.ARRAY_INDEX] = I
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a)
	im.generate_lods(60.0, 25.0, [])
	var mesh := im.get_mesh()
	mesh.resource_name = id
	mesh.set_meta("paint", tex)
	ResourceSaver.save(mesh, OUT + id + ".res", ResourceSaver.FLAG_COMPRESS)
	var lods := []
	for l in im.get_surface_lod_count(0):
		lods.append(im.get_surface_lod_indices(0, l).size() / 3)
	print("%s: %d tris, lods %s, %s m" % [id, I.size() / 3, lods, mesh.get_aabb().size.snapped(Vector3.ONE * 0.01)])


## Copies the painted PNG next to the models. The .import stub asks for mipmaps; the editor (or
## godot --import) fills in the rest. Meshes only remember the path, see MeshKit.painted.
func _texture(png: String, id: String) -> String:
	var path := OUT + id + ".png"
	DirAccess.copy_absolute(png, ProjectSettings.globalize_path(path))
	if not FileAccess.file_exists(path + ".import"):
		FileAccess.open(path + ".import", FileAccess.WRITE).store_string('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[params]\n\ncompress/mode=0\nmipmaps/generate=true\ndetect_3d/compress_to=0\n')
	return path


func _read(path: String) -> Dictionary:
	var m := {"v": PackedVector3Array(), "uv": PackedVector2Array(), "i": PackedInt32Array()}
	for l in FileAccess.get_file_as_string(path).split("\n"):
		var p := l.split(" ", false)
		if p.is_empty():
			continue
		match p[0]:
			"v": m.v.append(Vector3(p[1].to_float(), p[2].to_float(), p[3].to_float()))
			"vt": m.uv.append(Vector2(p[1].to_float(), p[2].to_float()))
			"f":
				for k in [1, 2, 3]:
					m.i.append(p[k].get_slice("/", 0).to_int() - 1)
	return m


## Area-weighted normals, shared across UV seams so the outline hull stays closed.
## Triangles are clockwise here, as Godot draws them.
static func _smooth(V: PackedVector3Array, F: PackedInt32Array) -> PackedVector3Array:
	var sum := {}
	for t in range(0, F.size(), 3):
		var n := (V[F[t + 2]] - V[F[t]]).cross(V[F[t + 1]] - V[F[t]])
		for k in 3:
			sum[V[F[t + k]]] = sum.get(V[F[t + k]], Vector3.ZERO) + n
	var N := PackedVector3Array()
	for v in V:
		N.append(sum.get(v, Vector3.UP).normalized())
	return N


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
