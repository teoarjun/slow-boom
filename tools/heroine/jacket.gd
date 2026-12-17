extends RefCounted
## Cropped biker jacket cut out of the body surface, so it bends exactly like the body.
## Works in game space (metres, faces -Z, her right is +X).

const HEM := 0.945
const CUFF := 0.895

var v := PackedVector3Array()
var uv := PackedVector2Array()
var g: Array = []
var c := PackedColorArray()
var f: Array = []
var front := {}       ## (x, y) cell -> smallest z of the jacket
const CELL := 0.006


static func edge(y: float) -> float:  ## half width of the opening
	return lerpf(0.098, 0.06, smoothstep(HEM, 1.2, y)) if y < 1.2 else lerpf(0.06, 0.056, smoothstep(1.2, 1.42, y))


func build(body: Dictionary, game_weights: Callable) -> void:
	var near := {}
	var use: Array = []
	for q in body.f:
		var ok := true
		for i in q[0]:
			var w: Dictionary = body.w[i]
			for b: String in w:
				if w[b] > 0.1 and not _wears(b):
					ok = false
		if ok:
			use.append(q[0])
			for i in q[0]:
				if not near.has(i):
					near[i] = {}
				for j in q[0]:
					if j != i:
						near[i][j] = true
	# Cloth does not follow anatomy: smooth, push out, smooth again
	var p := {}
	for i in near:
		p[i] = body.v[i]
	for pass_id in 7:
		if pass_id == 4:
			var n := {}
			for q in use:
				var a: Vector3 = (p[q[1]] - p[q[0]]).cross(p[q[2]] - p[q[0]])
				for i in q:
					n[i] = n.get(i, Vector3.ZERO) + a
			for i in p:
				var y: float = p[i].y
				var arm := absf(p[i].x) > 0.15 and y < 1.3
				var out := 0.0155 if arm else 0.014 + 0.018 * smoothstep(1.2, 0.98, y)
				p[i] += n[i].normalized() * out
		var next := {}
		for i in p:
			var s := Vector3.ZERO
			for j in near[i]:
				s += p[j]
			next[i] = p[i].lerp(s / near[i].size(), 0.5)
		p = next
	var chest := func(i: int) -> bool: return not _arm(body.w[i])
	for q in use:
		var poly: Array = []
		for i in q:
			poly.append([p[i], game_weights.call(body.w[i]), _uv(p[i], body.w[i])])
		var torso: bool = chest.call(q[0])
		poly = _clip(poly, func(a): return a.y - (HEM if torso else CUFF))
		if torso:
			poly = _clip(poly, func(a): return 1.0 if a.z > -0.02 or a.y > 1.46 else absf(a.x) - edge(a.y))
			poly = _clip(poly, func(a): return Vector2(a.x, a.z - 0.035).length() - 0.062 if a.y > 1.36 else 1.0)
			poly = _clip(poly, func(a): return 1.45 - a.y)
		if poly.size() < 3:
			continue
		var ids := PackedInt32Array()
		for a in poly:
			ids.append(_add(a[0], a[2], a[1], Color.WHITE))
		f.append([ids, ids])
	_weld()
	_raster()


static func _wears(b: String) -> bool:
	for k in ["spine", "clavicle", "shoulder", "arm", "breast", "pelvis", "root", "upperleg", "neck01", "neck02", "wrist"]:
		if b.begins_with(k) or k == "arm" and b.contains(k):
			return true
	return false


func _arm(w: Dictionary) -> bool:
	var s := 0.0
	for b: String in w:
		if b.contains("arm") or b.begins_with("wrist") or b.begins_with("shoulder"):
			s += w[b]
	return s > 0.5


## Left half of the sheet is leather with folds (sleeves), right half smooth panels.
func _uv(a: Vector3, w: Dictionary) -> Vector2:
	if _arm(w):
		return Vector2(0.25 + (a.z + (absf(a.x) - 0.17)) * 0.9, 1.0 - (a.y - 0.85) / 0.6)
	return Vector2(0.75 + a.x * 0.9, 1.0 - (a.y - 0.85) / 0.6)


func _add(a: Vector3, t: Vector2, w: Dictionary, col: Color) -> int:
	v.append(a)
	uv.append(t)
	g.append(w)
	c.append(col)
	return v.size() - 1


func _clip(poly: Array, d: Callable) -> Array:
	var out: Array = []
	for i in poly.size():
		var a: Array = poly[i]
		var b: Array = poly[(i + 1) % poly.size()]
		var da: float = d.call(a[0])
		var db: float = d.call(b[0])
		if da >= 0.0:
			out.append(a)
		if (da >= 0.0) != (db >= 0.0):
			var t := da / (da - db)
			var w := {}
			for k in a[1]:
				w[k] = a[1][k] * (1.0 - t)
			for k in b[1]:
				w[k] = w.get(k, 0.0) + b[1][k] * t
			out.append([a[0].lerp(b[0], t), w, a[2].lerp(b[2], t)])
	return out


func _weld() -> void:
	var seen := {}
	var to := PackedInt32Array()
	for i in v.size():
		var k := Vector3i((v[i] * 20000.0).round())
		if not seen.has(k):
			seen[k] = i
		to.append(seen[k])
	for q in f:
		var a := PackedInt32Array()
		for i in q[0]:
			if to[i] not in a:
				a.append(to[i])
		q[0] = a
		q[1] = a
	f = f.filter(func(q): return q[0].size() > 2)


func _raster() -> void:
	for q in f:
		for k in range(1, q[0].size() - 1):
			var a := v[q[0][0]]
			var b := v[q[0][k]]
			var d := v[q[0][k + 1]]
			if minf(a.z, b.z) > 0.0 or absf(a.x) > 0.2:
				continue
			for s in 13:
				for t in 13 - s:
					var p := a + (b - a) * s / 12.0 + (d - a) * t / 12.0
					var key := Vector2i((Vector2(p.x, p.y) / CELL).round())
					front[key] = minf(front.get(key, 1.0), p.z)


## Jacket surface under (x, y), bridging small gaps
func at(x: float, y: float) -> float:
	var s := 0.0
	var n := 0
	var m := Vector2i((Vector2(x, y) / CELL).round())
	for r in [1, 3, 6, 10]:
		for i in range(-r, r + 1):
			for j in range(-r, r + 1):
				var z: float = front.get(m + Vector2i(i, j), 1.0)
				if z < 0.5:
					s += z
					n += 1
		if n > 0:
			return s / n
	return -0.08


func _chest(y: float) -> Dictionary:
	return {"Spine": 1.0} if y > 1.1 else {"Spine": clampf((y - 0.9) / 0.2, 0.35, 1.0), "Hips": 1.0 - clampf((y - 0.9) / 0.2, 0.35, 1.0)}


## Ribbon lying on the jacket; col.a 0 = self-lit
func ribbon(pts: Array, width: float, lift: float, col: Color, far := Color.TRANSPARENT, flip := false) -> void:
	var ends := [col, col, col]
	if far.a > 0.0:
		ends = [far, col.lerp(far, 0.4), col] if flip else [col, col.lerp(far, 0.4), far]
	var last := []
	for i in pts.size():
		var a: Vector3 = pts[i]
		var d: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		var side := d.cross(Vector3(0, 0, -1)).normalized() * width * 0.5
		var w := _chest(a.y)
		var up := Vector3(0, 0, -lift)
		var ids := [_add(a - side, _flat(a), w, ends[0]), _add(a + up, _flat(a), w, ends[1]), _add(a + side, _flat(a), w, ends[2])]
		if last:
			for k in 2:
				var q := PackedInt32Array([last[k], last[k + 1], ids[k + 1], ids[k]])
				f.append([q, q])
		last = ids


static func _flat(a: Vector3) -> Vector2:
	return Vector2(0.75 + a.x * 0.9, 1.0 - (a.y - 0.85) / 0.6)


func line(x0: float, y0: float, x1: float, y1: float, lift: float) -> Array:
	var out := []
	for i in 9:
		var x := lerpf(x0, x1, i / 8.0)
		var y := lerpf(y0, y1, i / 8.0)
		out.append(Vector3(x, y, at(x, y) - lift))
	return out


func trim(teal: Color) -> void:
	var steel := Color(0.34, 0.34, 0.36, 0.5)
	for s: float in [-1.0, 1.0]:
		# Folded collar leaf and wide lapel: [y, outer x], bottom to top, with the notch between
		var lapel := [[1.10, 0.066], [1.17, 0.086], [1.24, 0.106], [1.305, 0.126], [1.318, 0.125], [1.345, 0.088], [1.352, 0.07]]
		var collar := [[1.345, 0.078], [1.352, 0.108], [1.362, 0.112], [1.40, 0.094], [1.43, 0.082], [1.452, 0.072]]
		for leaf in [[lapel, 0.013], [collar, 0.018]]:
			var rows: Array = leaf[0]
			var rim := []
			var last := PackedInt32Array()
			for r in range(0, (rows.size() - 1) * 4 + 1):
				var k := mini(r / 4, rows.size() - 2)
				var t := r / 4.0 - k
				var y: float = lerpf(rows[k][0], rows[k + 1][0], t)
				var xo: float = lerpf(rows[k][1], rows[k + 1][1], t)
				var xi := edge(y) - 0.004
				var ids := PackedInt32Array()
				for j in 6:
					var m := j / 5.0
					var x := lerpf(xi, maxf(xo, xi + 0.002), m)
					var lift: float = leaf[1] * sin(lerpf(0.5, 2.5, m)) * 0.8 + 0.004
					var z := at(x * s, y) - lift
					ids.append(_add(Vector3(x * s, y, z), Vector2(0.75 + x * 0.9, 1.0 - (y - 0.85) / 0.6), _chest(y), Color(1.06, 1.06, 1.06)))
					if j == 5:
						rim.append(Vector3(x * s, y, z - 0.0012))
				if last:
					for j in 5:
						var q := PackedInt32Array([last[j], last[j + 1], ids[j + 1], ids[j]])
						if s > 0.0:
							q.reverse()
						f.append([q, q])
				last = ids
			var shade := []
			for q in rim:
				shade.append(Vector3(q.x + 0.006 * s, q.y - 0.002, at(q.x + 0.006 * s, q.y) - 0.002))
			ribbon(shade.slice(0, shade.size() - 4), 0.012, 0.0003, Color(0.6, 0.58, 0.57), Color.WHITE, s < 0.0)
			ribbon(rim.slice(0, rim.size() - (3 if leaf[0] == lapel else 8)), 0.0036, 0.0015, teal)
		# Front zip below the lapel, pocket zips, shoulder seam light
		var zip := []
		for i in 15:
			var y := lerpf(HEM + 0.002, 1.12, i / 14.0)
			zip.append(Vector3((edge(y) + 0.003) * s, y, at((edge(y) + 0.006) * s, y) - 0.003))
		ribbon(zip, 0.007, 0.002, steel)
		ribbon(line(0.098 * s, 0.985, 0.122 * s, 1.085, 0.004), 0.0045, 0.002, teal)
		ribbon(line(0.118 * s, 1.10, 0.124 * s, 1.20, 0.004), 0.004, 0.002, steel)
	# Back half of the collar
	var last := PackedInt32Array()
	for i in 25:
		var a := lerpf(-2.25, 2.25, i / 24.0)
		var o := Vector3(sin(a), 0, cos(a) * 0.95)
		var ids := PackedInt32Array()
		for r in [[0.062, 1.43], [0.066, 1.462], [0.074, 1.468], [0.092, 1.442], [0.112, 1.408]]:
			ids.append(_add(o * r[0] + Vector3(0, r[1] - 0.012 * (1.0 - cos(a)) , 0.032), Vector2(0.75 + a * 0.1, 0.1), {"Spine": 1.0}, Color(1.04, 1.04, 1.04)))
		if last:
			for j in 4:
				var q := PackedInt32Array([last[j], last[j + 1], ids[j + 1], ids[j]])
				f.append([q, q])
		last = ids
