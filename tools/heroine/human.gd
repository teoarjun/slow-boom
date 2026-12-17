extends RefCounted
## MakeHuman (CC0) body in plain arrays: load, shape with targets, pose, fit proxies.
## MakeHuman space: decimetres, +Y up, faces +Z, her left is +X.

var src: String   ## makehuman/data
var sys: String   ## system asset pack
var v := PackedVector3Array()
var uv := PackedVector2Array()
var faces: Array = []          ## body only: [PackedInt32Array verts, PackedInt32Array uvs]
var helper_faces: Array = []   ## "tights" helper, a smooth skin for clothes
var weights: Array = []        ## per vertex: {bone: w}
var bones: Dictionary
var joints: Dictionary


func _init(data: String, pack: String) -> void:
	src = data
	sys = pack
	var g := ""
	var f := FileAccess.open(src + "/3dobjs/base.obj", FileAccess.READ)
	while not f.eof_reached():
		var l := f.get_line()
		if l.begins_with("v "):
			var p := l.split_floats(" ", false)
			v.append(Vector3(p[1], p[2], p[3]))
		elif l.begins_with("vt "):
			var p := l.split_floats(" ", false)
			uv.append(Vector2(p[1], 1.0 - p[2]))
		elif l.begins_with("g "):
			g = l.substr(2)
		elif l.begins_with("f ") and (g == "body" or g == "helper-tights"):
			(faces if g == "body" else helper_faces).append(face(l))
	var rig: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(src + "/rigs/default.mhskel"))
	bones = rig.bones
	joints = rig.joints
	weights.resize(v.size())
	for i in v.size():
		weights[i] = {}
	var w: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(src + "/rigs/default_weights.mhw")).weights
	for b in w:
		for p in w[b]:
			weights[int(p[0])][b] = p[1]


static func face(l: String) -> Array:
	var a := PackedInt32Array()
	var b := PackedInt32Array()
	for t in l.substr(2).split(" ", false):
		var s := t.split("/")
		a.append(int(s[0]) - 1)
		b.append(int(s[1]) - 1 if s.size() > 1 and s[1] != "" else 0)
	return [a, b]


func target(path: String, amount: float) -> void:
	var f := FileAccess.open("%s/targets/%s.target" % [src, path], FileAccess.READ)
	if f == null:
		push_error("no target " + path)
		return
	while not f.eof_reached():
		var l := f.get_line()
		if l == "" or l[0] == "#":
			continue
		var p := l.split(" ", false)
		v[int(p[0])] += Vector3(float(p[1]), float(p[2]), float(p[3])) * amount


func both(path: String, amount: float) -> void:
	for s in ["l", "r"]:
		target(path.replace("*", s), amount)


func joint(id: String) -> Vector3:
	var s := Vector3.ZERO
	var a: Array = joints[id]
	for i in a:
		s += v[int(i)]
	return s / a.size()


func head_of(bone: String) -> Vector3:
	return joint(bones[bone].head)


## pose: {bone: Basis}, each a turn about the bone's head in body axes, applied down the chain.
func pose_matrices(pose: Dictionary) -> Dictionary:
	var out := {}
	for b in bones:
		_matrix(b, pose, out)
	return out


func _matrix(b: String, pose: Dictionary, out: Dictionary) -> Transform3D:
	if out.has(b):
		return out[b]
	var t := Transform3D.IDENTITY
	if pose.has(b):
		var h := head_of(b)
		t = Transform3D(pose[b], h - pose[b] * h)
	if bones[b].parent != null:
		t = _matrix(bones[b].parent, pose, out) * t
	out[b] = t
	return t


static func skin_point(p: Vector3, w: Dictionary, m: Dictionary) -> Vector3:
	var o := Vector3.ZERO
	var s := 0.0
	for b in w:
		o += (m[b] * p) * w[b]
		s += w[b]
	return o / s if s > 0.0 else p


## A MakeHuman proxy (clothes, eyes, lashes) fitted on the current shape.
func proxy(path: String) -> Dictionary:
	var dir := path.get_base_dir()
	var f := FileAccess.open(path, FileAccess.READ)
	var scales := {}
	var pts := PackedVector3Array()
	var ws: Array = []
	var obj := ""
	var hidden := {}
	var mode := ""
	while not f.eof_reached():
		var l := f.get_line().strip_edges()
		if l == "" or l[0] == "#":
			continue
		var p := l.split(" ", false)
		if p[0] == "obj_file":
			obj = p[1]
		elif p[0].ends_with("_scale") and p.size() == 4:
			scales[p[0][0]] = absf(v[int(p[1])]["xyz".find(p[0][0])] - v[int(p[2])]["xyz".find(p[0][0])]) / float(p[3])
		elif p[0] == "verts":
			mode = "verts"
		elif p[0] == "delete_verts":
			mode = "delete"
		elif mode == "verts" and p[0].is_valid_int():
			if p.size() == 1:
				pts.append(v[int(p[0])])
				ws.append(weights[int(p[0])].duplicate())
			else:
				var o := Vector3(float(p[6]), float(p[7]), float(p[8])) if p.size() > 6 else Vector3.ZERO
				var q := o * Vector3(scales.get("x", 1.0), scales.get("y", 1.0), scales.get("z", 1.0))
				var w := {}
				for k in 3:
					var i := int(p[k])
					q += v[i] * float(p[k + 3])
					for b in weights[i]:
						w[b] = w.get(b, 0.0) + weights[i][b] * maxf(float(p[k + 3]), 0.0)
				pts.append(q)
				ws.append(w)
		elif mode == "delete":
			var i := 0
			while i < p.size():
				if i + 2 < p.size() and p[i + 1] == "-":
					for n in range(int(p[i]), int(p[i + 2]) + 1):
						hidden[n] = true
					i += 3
				else:
					hidden[int(p[i])] = true
					i += 1
	var fs: Array = []
	var uvs := PackedVector2Array()
	var o := FileAccess.open(dir + "/" + obj, FileAccess.READ)
	while not o.eof_reached():
		var l := o.get_line()
		if l.begins_with("vt "):
			var p := l.split_floats(" ", false)
			uvs.append(Vector2(p[1], 1.0 - p[2]))
		elif l.begins_with("f "):
			fs.append(face(l.strip_edges()))
	return {"v": pts, "w": ws, "uv": uvs, "f": fs, "hidden": hidden}
