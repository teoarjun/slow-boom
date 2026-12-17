extends RefCounted
## Long layered waves as textured strand cards. Each card grows from the parting, hugs the
## skull, then falls and is pushed out of the shoulders and jacket.

const MID := Vector3(0, 1.60, 0.015)
const RAYS := Vector2i(72, 36)

var v := PackedVector3Array()
var n := PackedVector3Array()
var uv := PackedVector2Array()
var c := PackedColorArray()
var g: Array = []
var f: Array = []
var rng := RandomNumberGenerator.new()
var skull := PackedFloat32Array()   ## distance from MID per direction
var trunk := {}                     ## (angle, y) -> radius round the spine
const AXIS := Vector3(0, 0, 0.02)
const TA := 60
const TY := 0.02


func solid(sets: Array) -> void:
	skull.resize(RAYS.x * RAYS.y)
	for s in sets:
		for q in s.f:
			for k in range(1, q[0].size() - 1):
				var a: Vector3 = s.v[q[0][0]]
				var b: Vector3 = s.v[q[0][k]]
				var d: Vector3 = s.v[q[0][k + 1]]
				for i in 5:
					for j in 5 - i:
						var p := a + (b - a) * i / 4.0 + (d - a) * j / 4.0
						if p.y > 1.46:
							var r := _ray(p - MID)
							skull[r] = maxf(skull[r], (p - MID).length())
						if p.y < 1.56:
							var t := Vector2i(int(floor(fposmod(atan2(p.x, p.z), TAU) / TAU * TA)) % TA, int(p.y / TY))
							trunk[t] = maxf(trunk.get(t, 0.0), Vector2(p.x - AXIS.x, p.z - AXIS.z).length())
	for pass_id in 3:  # fill holes
		for i in skull.size():
			if skull[i] == 0.0:
				for o in [1, -1, RAYS.x, -RAYS.x]:
					var j := clampi(i + o, 0, skull.size() - 1)
					skull[i] = maxf(skull[i], skull[j])


func _ray(d: Vector3) -> int:
	d = d.normalized()
	return clampi(int((asin(clampf(d.y, -1, 1)) / PI + 0.5) * RAYS.y), 0, RAYS.y - 1) * RAYS.x + int(fposmod(atan2(d.x, d.z), TAU) / TAU * RAYS.x) % RAYS.x


func _skull(d: Vector3) -> float:  # smooth lookup
	var s := 0.0
	var u := d.normalized()
	var t := u.cross(Vector3.UP if absf(u.y) < 0.9 else Vector3.RIGHT).normalized()
	var b := u.cross(t)
	for o in [Vector3.ZERO, t * 0.09, -t * 0.09, b * 0.09, -b * 0.09]:
		s += skull[_ray(u + o)]
	return s / 5.0


func _trunk(p: Vector3) -> float:
	var a := fposmod(atan2(p.x - AXIS.x, p.z - AXIS.z), TAU) / TAU * TA - 0.5
	var y := p.y / TY - 0.5
	var s := 0.0
	var w := 0.0
	for i in range(-1, 3):
		for j in range(-1, 3):
			var k := Vector2i(posmod(int(floor(a)) + i, TA), int(floor(y)) + j)
			if trunk.has(k):
				var q := 1.0 / (0.3 + Vector2(floor(a) + i - a, floor(y) + j - y).length_squared())
				s += trunk[k] * q
				w += q
	return s / w if w > 0.0 else 0.0


func push(p: Vector3, gap: float) -> Vector3:
	if p.y > 1.50:
		var d := p - MID
		var r := _skull(d) + gap
		if d.length() < r:
			p = MID + d.normalized() * r
	if p.y < 1.52:
		var o := Vector3(p.x - AXIS.x, 0, p.z - AXIS.z)
		var r := _trunk(p) + gap + 0.006
		if o.length() < r:
			o = o.normalized() * lerpf(o.length(), r, smoothstep(1.54, 1.46, p.y))
			p = Vector3(o.x + AXIS.x, p.y, o.z + AXIS.z)
	return p


## way: direction it leaves the parting; fall: target (x, z) the hair drifts toward
func card(root: Vector3, way: Vector3, fall: Vector2, length: float, width: float, gap: float, tone: float, col: int) -> void:
	var p := push(MID + (root - MID).normalized() * 0.05, gap + 0.003)
	var d := way.normalized()
	var steps := int(length / 0.022)
	var ph := rng.randf() * TAU
	var curl := rng.randf_range(0.5, 1.0)
	var last := []
	var side := Vector3.ZERO
	var flip := rng.randf() < 0.5
	for i in steps + 1:
		var t := i / float(steps)
		var down := smoothstep(0.02, 0.18, i * 0.022)
		var out := p - MID
		if p.y < 1.5:
			out = Vector3(p.x, 0.0, p.z - 0.02)
		out = out.normalized()
		var want := Vector3((fall.x - p.x) * 2.2, -1.0, (fall.y - p.z) * 2.2).normalized()
		d = d.lerp(want, 0.24 * down + 0.03).normalized()
		d = (d - out * minf(d.dot(out), 0.0) * 0.9).normalized()
		var s := d.cross(out).normalized()
		side = s if i == 0 else side.lerp(s, 0.5).normalized()
		var wave := sin(i * 0.022 * 24.0 + ph) * 0.017 * curl * smoothstep(0.12, 0.5, t)
		var lift := cos(i * 0.022 * 21.0 + ph * 1.7) * 0.009 * curl * smoothstep(0.1, 0.4, t)
		var q := p + side * wave + out * lift
		var wide := width * 1.12 * (0.55 + 0.6 * smoothstep(0.0, 0.2, t) - 0.35 * smoothstep(0.6, 1.0, t))
		var w := smoothstep(1.36, 1.52, q.y)
		var low := {"Head": w, "Spine": 1.0 - w} if w < 1.0 else {"Head": 1.0}
		var ids := []
		for e in 3:
			var m := e - 1.0
			v.append(q + side * wide * 0.5 * m - out * absf(m) * wide * 0.12)
			n.append((out + side * m * 0.55 + Vector3.UP * 0.25).normalized())
			var u := (e * 0.5 if flip else 1.0 - e * 0.5)
			uv.append(Vector2((col + 0.02 + 0.96 * u) / 4.0, t))
			var ao := tone * lerpf(1.0, 0.82, smoothstep(1.56, 1.48, q.y) * smoothstep(0.12, 0.07, Vector2(q.x, q.z).length()))
			c.append(Color(ao, ao, ao))
			g.append(low)
			ids.append(v.size() - 1)
		if last:
			for e in 2:
				var a := PackedInt32Array([last[e], last[e + 1], ids[e + 1], ids[e]])
				f.append([a, a])
		last = ids
		p = push(p + d * 0.022, gap * (1.0 + 1.6 * t))
		var free := smoothstep(1.60, 1.53, p.y)  # lies on the skull until below the ears
		var o := p - MID
		if free < 1.0:
			p = MID + o.normalized() * minf(o.length(), _skull(o) + gap * 1.6 + 0.004 + free * 0.2)


func grow() -> void:
	rng.seed = 12
	# The parting runs from the forehead to the crown, a little to her left (-X)
	var part := func(t: float) -> Vector3:
		var a := lerpf(0.5, 2.05, t)  # angle over the skull, front to back
		return MID + Vector3(-0.014 * (1.0 - t), sin(a) * 0.1, -cos(a) * 0.1)
	for layer in 4:
		var gap: float = [0.004, 0.008, 0.013, 0.018][layer]
		var tone: float = [0.82, 0.9, 0.97, 1.04][layer]
		var count: int = [15, 15, 14, 11][layer]
		for s: float in [1.0, -1.0]:
			for i in count:
				var t := clampf((i + rng.randf_range(0.1, 0.9)) / count, 0.0, 1.0)
				var root: Vector3 = part.call(t)
				# front locks sweep back off the face, the rest fans round the head
				var way := Vector3(s, 0.1, lerpf(0.42, 0.75, t))
				var fall: Vector2
				var length: float
				if s > 0.0:  # her right: the mass comes forward over the chest
					fall = Vector2(lerpf(0.085, 0.125, t), lerpf(-0.14, 0.13, smoothstep(0.35, 0.8, t)))
					length = rng.randf_range(0.62, 0.84)
				else:  # her left: behind the ear and over the back of the shoulder
					fall = Vector2(lerpf(-0.135, -0.06, t), lerpf(0.0, 0.15, smoothstep(0.0, 0.5, t)))
					length = lerpf(0.38, 0.6, t) * rng.randf_range(0.92, 1.08)
				card(root, way, fall + Vector2(rng.randfn(0, 0.024), rng.randfn(0, 0.014)), length, rng.randf_range(0.04, 0.056), gap, tone * rng.randf_range(0.9, 1.08), rng.randi() % 3)
		for i in 9:  # back of the head
			var a := lerpf(-1.0, 1.0, (i + rng.randf()) / 9.0)
			card(part.call(1.0), Vector3(sin(a * 1.3), 0.1, cos(a * 1.3)), Vector2(a * 0.11, 0.15), rng.randf_range(0.55, 0.68), 0.056, gap, tone * rng.randf_range(0.9, 1.05), rng.randi() % 3)
	for s: float in [1.0, -1.0]:  # fine hair along the hairline, combed back and out
		for i in 26:
			var a := lerpf(0.0, 1.25, i / 25.0) + rng.randf_range(-0.04, 0.04)
			var y := 1.648 - 0.04 * smoothstep(0.5, 1.15, a) - MID.y
			var root := MID + Vector3(sin(a) * s * 0.07 - 0.012, y + rng.randf_range(-0.005, 0.009), -cos(a) * 0.085)
			card(root, Vector3(s * 0.75, 0.55 - a * 0.45, 0.6), Vector2(0.12 * s, -0.12 if s > 0.0 and a < 0.8 else 0.06), rng.randf_range(0.4, 0.62) if s > 0.0 else 0.36, 0.034, 0.006 + 0.008 * rng.randf(), rng.randf_range(0.85, 1.05), rng.randi() % 3)
	for k in [[0.35, 1.0, 0.42], [0.55, 1.0, 0.5], [0.3, -1.0, 0.27], [0.5, -1.0, 0.32], [0.8, -1.0, 0.36]]:  # locks beside the face
		var root := MID + Vector3(sin(k[0]) * k[1] * 0.07, 0.066, -cos(k[0]) * 0.085)
		card(root, Vector3(k[1], -0.1, 0.0), Vector2(0.088 * k[1], -0.075), k[2], 0.03, 0.012, 1.08, 3)
	for i in 26:  # loose strands
		var s := 1.0 if i % 3 else -1.0
		var t := rng.randf_range(0.0, 0.6)
		card(part.call(t), Vector3(s, 0.15, 0.4), Vector2(0.13 * s, -0.1 if s > 0.0 else 0.06) + Vector2(rng.randfn(0, 0.03), rng.randfn(0, 0.03)), rng.randf_range(0.35, 0.66), 0.045, 0.026, 1.1, 3)


## A thin cap so skin never shows between the cards
func cap(body: Dictionary) -> void:
	var seen := {}
	for q in body.f:
		var ok := true
		for i in q[0]:
			ok = ok and _scalp(body.v[i]) > 0.0
		if not ok:
			continue
		var a := PackedInt32Array()
		for i in q[0]:
			if not seen.has(i):
				var p: Vector3 = body.v[i]
				seen[i] = v.size()
				v.append(p + (p - MID).normalized() * 0.003)
				n.append((p - MID).normalized())
				uv.append(Vector2(fposmod(p.z * 2.0, 0.16) + 0.04, 0.05 + 0.1 * absf(p.x) / 0.1))
				c.append(Color(0.55, 0.55, 0.55))
				g.append({"Head": 1.0})
			a.append(seen[i])
		f.append([a, a])


static func _scalp(p: Vector3) -> float:
	var a := absf(atan2(p.x, -(p.z - MID.z)))
	var y := 1.657 - 0.05 * smoothstep(0.55, 1.15, a) - 0.12 * smoothstep(1.75, 2.3, a)
	if p.y < 1.48:
		return -1.0
	return p.y - y
