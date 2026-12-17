class_name Avatar
extends Node3D
## One shared skeleton + one shared animation set. `setup(def)` only swaps the skinned mesh,
## so any avatar can play any animation. Faces -Z.

const BONES := [
	["Hips", "", Vector3(0.000, 0.880, 0)],
	["Spine", "Hips", Vector3(0.000, 1.000, 0)],
	["Head", "Spine", Vector3(0.000, 1.470, 0)],
	["ArmR", "Spine", Vector3(0.225, 1.385, 0)],
	["ForeR", "ArmR", Vector3(0.245, 1.110, 0)],
	["HandR", "ForeR", Vector3(0.250, 0.870, 0)],
	["ArmL", "Spine", Vector3(-0.225, 1.385, 0)],
	["ForeL", "ArmL", Vector3(-0.245, 1.110, 0)],
	["HandL", "ForeL", Vector3(-0.250, 0.870, 0)],
	["LegR", "Hips", Vector3(0.095, 0.880, 0)],
	["ShinR", "LegR", Vector3(0.095, 0.473, 0)],
	["LegL", "Hips", Vector3(-0.095, 0.880, 0)],
	["ShinL", "LegL", Vector3(-0.095, 0.473, 0)],
]

static var _mesh_cache := {}
static var _legs: AnimationLibrary
static var _arms: AnimationLibrary

var skel: Skeleton3D
var body: MeshInstance3D
var legs: AnimationPlayer
var arms: AnimationPlayer
var def: Dictionary


func _init() -> void:
	skel = Skeleton3D.new()
	skel.name = "Skel"
	add_child(skel)
	for b in BONES:
		var id := skel.add_bone(b[0])
		var pos: Vector3 = b[2]
		if b[1] != "":
			var pid := skel.find_bone(b[1])
			skel.set_bone_parent(id, pid)
			pos -= BONES[pid][2]
		skel.set_bone_rest(id, Transform3D(Basis.IDENTITY, pos))
	skel.reset_bone_poses()
	body = MeshInstance3D.new()
	body.name = "Body"
	skel.add_child(body)
	if _legs == null:
		_build_animations()
	legs = _player("Legs", _legs, "idle")
	arms = _player("Arms", _arms, "relax")


func _player(id: String, lib: AnimationLibrary, first: String) -> AnimationPlayer:
	var p := AnimationPlayer.new()
	p.name = id
	p.playback_default_blend_time = 0.15
	p.add_animation_library("", lib)
	p.autoplay = first
	add_child(p)
	return p


func setup(d: Dictionary) -> void:
	def = d
	var own: Dictionary = Meera.JOINTS if d.has("model") else {}
	var at: Array[Vector3] = []
	for i in BONES.size():
		at.append(own.get(BONES[i][0], BONES[i][2]))
		var parent := skel.get_bone_parent(i)
		skel.set_bone_rest(i, Transform3D(Basis.IDENTITY, at[i] - (at[parent] if parent >= 0 else Vector3.ZERO)))
		skel.set_bone_pose_position(i, skel.get_bone_rest(i).origin)
	if not _mesh_cache.has(d.name):
		_mesh_cache[d.name] = Meera.mesh() if d.has("model") else _build_mesh(d)
	body.mesh = _mesh_cache[d.name]
	body.skin = skel.create_skin_from_rest_transforms()
	body.skeleton = NodePath("..")


func attach(bone: String, node: Node3D) -> void:
	var a := BoneAttachment3D.new()
	a.bone_name = bone
	skel.add_child(a)
	# Children are authored in model space; the bone origin is subtracted here.
	node.position -= BONES[skel.find_bone(bone)][2]
	a.add_child(node)


func play_legs(id: String, rate := 1.0) -> void:
	if legs.current_animation != id:
		legs.play(id)
	legs.speed_scale = rate


func play_arms(id: String, restart := false) -> void:
	if restart:
		arms.stop(true)
	if restart or arms.current_animation != id:
		arms.play(id)


static func _r(x: float, y: float, z: float, rx: float, rz: float) -> Array:
	return [Vector3(x, y, z), rx, rz]


func _build_mesh(d: Dictionary) -> ArrayMesh:
	var k := MeshKit.new()
	var shirt := Color(d.shirt)
	var pants := Color(d.pants)
	var ink := Color("14161c")
	var w: float = d.get("belly", 1.0)
	var top := shirt
	k.bone = 0
	k.loft([_r(0, 0.79, 0, 0.11, 0.095), _r(0, 0.87, 0, 0.165 * w, 0.118 * w), _r(0, 0.97, 0, 0.15 * w, 0.108 * w)], pants, 20)
	k.loft([_r(0, 0.955, 0, 0.156 * w, 0.114 * w), _r(0, 0.995, 0, 0.156 * w, 0.114 * w)], ink, 20)
	k.bone = 1
	if d.has("jacket"):
		top = Color(d.jacket)
		_torso(k, shirt, w, 0.002)
		_torso(k, top, w, 0.018, true)
		k.loft([_r(0, 1.42, 0.014, 0.13, 0.104), _r(0, 1.47, 0.018, 0.1, 0.096), _r(0, 1.515, 0.026, 0.084, 0.088)], top.darkened(0.12), 20, 17, 33)
		for s in [-1, 1]:
			k.box(Vector3(0.122 * s, 1.33, -0.112), Vector3(0.05, 0.17, 0.01), top.darkened(0.08), Vector3(0.12, -0.55 * s, 0.16 * s))
	else:
		_torso(k, top, w, 0.0)
	if d.has("trim"):
		var t := k.lit()
		var tc := Color(d.trim)
		for s in [-1, 1]:
			t.box(Vector3(0.101 * s * w, 1.1, -0.102 * w), Vector3(0.008, 0.24, 0.008), tc, Vector3(0.03, 0, 0))
			t.box(Vector3(0.12 * s, 1.31, 0.137), Vector3(0.07, 0.008, 0.008), tc, Vector3(0, 0, -0.45 * s))
	if d.get("vest", false):
		k.loft([_r(0, 1.04, 0, 0.178 * w, 0.142 * w), _r(0, 1.2, 0, 0.19 * w, 0.15 * w), _r(0, 1.36, 0, 0.17, 0.135)], ink.lightened(0.08), 10)
		for s in [-1, 0, 1]:
			k.box(Vector3(0.085 * s, 1.1, -0.145 * w), Vector3(0.065, 0.1, 0.04), ink.lightened(0.14))
	if d.has("scarf"):
		k.loft([_r(0, 1.41, 0, 0.13, 0.12), _r(0, 1.46, -0.01, 0.12, 0.115), _r(0, 1.53, 0, 0.085, 0.09)], Color(d.scarf), 10)
	_head(k, d)
	var sleeve := top
	var hand := Color(d.get("gloves", d.skin))
	for side in [[1, 3, 4, 9, 10], [-1, 6, 7, 11, 12]]:
		var s: int = side[0]
		k.bone = side[1]
		k.loft([_r(0.246 * s, 1.1, 0, 0.044, 0.046), _r(0.238 * s, 1.24, 0, 0.052, 0.056), _r(0.226 * s, 1.36, 0, 0.063, 0.068), _r(0.205 * s, 1.425, 0, 0.045, 0.055), _r(0.19 * s, 1.44, 0, 0.01, 0.01)], sleeve, 10)
		if d.has("trim"):
			k.lit().box(Vector3(0.297 * s, 1.27, 0), Vector3(0.008, 0.13, 0.012), Color(d.trim), Vector3(0, 0, 0.07 * s))
		k.bone = side[2]
		k.loft([_r(0.25 * s, 0.875, -0.005, 0.034, 0.036), _r(0.249 * s, 0.98, 0, 0.041, 0.043), _r(0.246 * s, 1.12, 0, 0.045, 0.047)], sleeve if not d.get("bare", false) else hand, 10)
		k.ball(Vector3(0.25 * s, 0.83, -0.008), Vector3(0.028, 0.062, 0.042), hand, 8, 6)
		k.ball(Vector3(0.232 * s, 0.84, -0.042), Vector3(0.014, 0.034, 0.016), hand, 6, 4)
		k.bone = side[3]
		k.loft([_r(0.095 * s, 0.46, 0, 0.056, 0.06), _r(0.095 * s, 0.62, 0, 0.068, 0.075), _r(0.092 * s, 0.82, 0, 0.083 * minf(w, 1.15), 0.092), _r(0.085 * s, 0.9, 0, 0.07, 0.08)], pants, 10)
		k.bone = side[4]
		var boot := Color(d.shoes)
		k.loft([_r(0.095 * s, 0.13, 0.012, 0.043, 0.047), _r(0.095 * s, 0.34, 0.014, 0.055, 0.063), _r(0.095 * s, 0.49, 0, 0.055, 0.059)], pants, 10)
		k.loft([_r(0.095 * s, 0.03, 0.005, 0.05, 0.07), _r(0.095 * s, 0.1, 0.01, 0.049, 0.06), _r(0.095 * s, 0.23, 0.012, 0.053, 0.058)], boot, 10)
		k.ball(Vector3(0.097 * s, 0.045, -0.085), Vector3(0.05, 0.047, 0.105), boot, 8, 6)
		k.box(Vector3(0.096 * s, 0.015, -0.05), Vector3(0.1, 0.03, 0.27), ink)
	return k.mesh()


func _torso(k: MeshKit, col: Color, w: float, g: float, open := false) -> void:
	k.loft([_r(0, 0.93, 0, 0.164 * w + g * 1.3, 0.12 * w + g * 1.3), _r(0, 1.04, 0, 0.142 * w + g, 0.104 * w + g), _r(0, 1.18, 0, 0.17 * maxf(w, 1.0) + g, 0.122 * w + g),
		_r(0, 1.31, 0, 0.192 + g, 0.122 + g), _r(0, 1.39, 0.004, 0.178 + g, 0.1 + g), _r(0, 1.44, 0.008, 0.11 + g, 0.08), _r(0, 1.47, 0.01, 0.06, 0.06)], col, 20, 17 if open else 0, 33 if open else 20)


func _head(k: MeshKit, d: Dictionary) -> void:
	var skin := Color(d.skin)
	var hair := Color(d.hair)
	var hat := Color(d.hat_col)
	var ink := Color("14161c")
	k.bone = 2
	k.loft([_r(0, 1.42, 0.012, 0.052, 0.054), _r(0, 1.56, 0.0, 0.048, 0.052)], skin.darkened(0.12), 10)
	k.xf = Transform3D(Basis.from_scale(Vector3.ONE * 1.1), Vector3(0, -0.153, 0))
	if d.get("robot", false):
		k.gloss().loft([_r(0, 1.535, -0.03, 0.035, 0.04), _r(0, 1.6, -0.01, 0.068, 0.085), _r(0, 1.7, 0, 0.078, 0.096), _r(0, 1.77, 0.005, 0.058, 0.072), _r(0, 1.795, 0.008, 0.01, 0.01)], skin, 14)
		k.gloss().loft([_r(0, 1.635, -0.022, 0.066, 0.085), _r(0, 1.725, -0.02, 0.066, 0.085)], ink, 14)
		k.lit().box(Vector3(0, 1.685, -0.107), Vector3(0.075, 0.007, 0.006), Color(d.trim))
		k.xf = Transform3D.IDENTITY
		return
	k.loft([_r(0, 1.532, -0.052, 0.018, 0.022), _r(0, 1.55, -0.04, 0.038, 0.046), _r(0, 1.59, -0.022, 0.056, 0.07), _r(0, 1.64, -0.008, 0.068, 0.088),
		_r(0, 1.69, 0.0, 0.073, 0.095), _r(0, 1.74, 0.005, 0.068, 0.088), _r(0, 1.78, 0.008, 0.045, 0.06), _r(0, 1.795, 0.01, 0.008, 0.01)], skin, 16)
	k.box(Vector3(0, 1.642, -0.1), Vector3(0.02, 0.05, 0.024), skin.lightened(0.04), Vector3(-0.22, 0, 0), Vector2(0.5, 0.35))
	k.ball(Vector3(0, 1.585, -0.087), Vector3(0.02, 0.0065, 0.009), skin.lerp(Color("8a3a38"), 0.45), 8, 5)
	for s in [-1, 1]:
		k.ball(Vector3(0.072 * s, 1.655, 0.008), Vector3(0.01, 0.024, 0.016), skin, 6, 5)
		var e := Vector3(0.029 * s, 1.672, -0.087)
		if d.get("glasses", false):
			k.gloss().box(e + Vector3(0.002 * s, 0, -0.008), Vector3(0.05, 0.028, 0.008), ink, Vector3(0, -0.2 * s, 0))
		else:
			k.ball(e, Vector3(0.0135, 0.0065, 0.006), Color("d8d4cf"), 8, 5)
			k.ball(e + Vector3(0, 0.0005, -0.004), Vector3(0.0062, 0.0064, 0.004), Color("2a1d18"), 6, 4)
			k.box(e + Vector3(0, 0.0085, -0.002), Vector3(0.03, 0.004, 0.01), ink, Vector3(0, -0.25 * s, -0.08 * s))
		k.box(e + Vector3(0.002 * s, 0.021, -0.003), Vector3(0.034, 0.007, 0.01), hair.darkened(0.2), Vector3(0, -0.25 * s, -0.12 * s))
	if d.get("beard", false):
		k.loft([_r(0, 1.522, -0.05, 0.02, 0.03), _r(0, 1.55, -0.04, 0.043, 0.052), _r(0, 1.583, -0.018, 0.0595, 0.071), _r(0, 1.63, 0.012, 0.0705, 0.066)], hair, 14)
	if d.get("moustache", false):
		for s in [-1, 1]:
			k.ball(Vector3(0.014 * s, 1.602, -0.094), Vector3(0.021, 0.007, 0.01), hair, 6, 4)
	if d.has("mask"):
		k.loft([_r(0, 1.515, -0.04, 0.035, 0.045), _r(0, 1.56, -0.03, 0.054, 0.066), _r(0, 1.6, -0.018, 0.068, 0.084), _r(0, 1.648, -0.004, 0.078, 0.098)], Color(d.mask), 14)
	if d.has("visor"):
		k.gloss().loft([_r(0, 1.655, -0.006, 0.077, 0.097), _r(0, 1.695, -0.004, 0.078, 0.099)], ink, 14)
		k.lit().box(Vector3(0, 1.676, -0.104), Vector3(0.085, 0.011, 0.006), Color(d.visor))
	match d.hat:
		"short":
			k.loft([_r(0, 1.64, 0.034, 0.072, 0.072), _r(0, 1.7, 0.018, 0.081, 0.09), _r(0, 1.75, 0.01, 0.08, 0.1), _r(0, 1.79, 0.0, 0.062, 0.086), _r(0, 1.812, 0.0, 0.025, 0.04)], hair, 14)
		"cap":
			k.loft([_r(0, 1.69, 0.012, 0.081, 0.1), _r(0, 1.75, 0.01, 0.08, 0.098), _r(0, 1.8, 0.012, 0.055, 0.068), _r(0, 1.812, 0.012, 0.01, 0.01)], hat, 14)
			k.ball(Vector3(0, 1.706, -0.115), Vector3(0.062, 0.008, 0.06), hat.darkened(0.15), 10, 4)
		"hood":
			k.loft([_r(0, 1.5, 0.03, 0.1, 0.09), _r(0, 1.6, 0.028, 0.092, 0.096), _r(0, 1.7, 0.022, 0.093, 0.102), _r(0, 1.78, 0.015, 0.075, 0.09), _r(0, 1.825, 0.02, 0.02, 0.03)], hat, 14)
		"long", "ponytail":
			k.loft([_r(0, 1.62, 0.045, 0.07, 0.064), _r(0, 1.69, 0.022, 0.083, 0.092), _r(0, 1.745, 0.01, 0.082, 0.1), _r(0, 1.79, 0.004, 0.062, 0.082), _r(0, 1.813, 0.004, 0.022, 0.03)], hair, 14)
			if d.hat == "long":
				# Loose waves, two tones, parted at the front
				for i in 11:
					var a := lerpf(-2.0, 2.0, i / 10.0)
					var o := Vector3(sin(a), 0, cos(a))
					var tone := hair.lightened(0.1) if i % 3 == 1 else hair.darkened(0.12) if i % 3 == 2 else hair
					var long := 1.31 + 0.05 * absf(sin(i * 2.3)) + 0.035 * absf(a)
					var q := func(y: float, r: float, wide: float) -> Array:
						var c := o * r + Vector3(sin(y * 26.0 + i) * 0.008, y, cos(y * 22.0 + i * 1.7) * 0.007 + 0.012)
						return [c, wide, wide * 0.8]
					k.loft([q.call(long, 0.098, 0.004), q.call(long + 0.07, 0.108, 0.026), q.call(1.5, 0.1, 0.03), q.call(1.6, 0.084, 0.03), q.call(1.7, 0.07, 0.028), q.call(1.77, 0.045, 0.022)], tone, 7)
			else:
				k.loft([_r(0, 1.4, 0.17, 0.006, 0.006), _r(0, 1.5, 0.185, 0.026, 0.024), _r(0, 1.62, 0.17, 0.034, 0.03), _r(0, 1.71, 0.125, 0.022, 0.022), _r(0, 1.73, 0.09, 0.02, 0.02)], hair, 8)
				k.ball(Vector3(0, 1.715, 0.118), Vector3(0.026, 0.02, 0.02), hat, 8, 5)
		"turban":
			for t in 4:
				var y := 1.715 + t * 0.026
				var r := 0.094 - t * t * 0.006
				k.loft([_r(0, y - 0.016, 0.01, r * 0.9, r * 1.06), _r(0.004 * (t % 2), y, 0.008, r, r * 1.2), _r(0, y + 0.02, 0.01, r * 0.86, r)], hat if t % 2 else hat.lightened(0.08), 14)
	k.xf = Transform3D.IDENTITY


# --- Shared animations ------------------------------------------------------

static func _build_animations() -> void:
	var rx := func(a): return Vector3(a, 0, 0)
	_legs = AnimationLibrary.new()
	_legs.add_animation("idle", _anim(1.6, true, {
		"LegR": [rx.call(0.0)], "LegL": [rx.call(0.0)], "ShinR": [rx.call(0.0)], "ShinL": [rx.call(0.0)],
		"Spine": [rx.call(0.0), rx.call(0.04), rx.call(0.0)]}, [0.0, -0.012, 0.0]))
	_legs.add_animation("run", _anim(0.56, true, {
		"LegR": [rx.call(0.95), rx.call(0.0), rx.call(-0.8), rx.call(0.1), rx.call(0.95)],
		"LegL": [rx.call(-0.8), rx.call(0.1), rx.call(0.95), rx.call(0.0), rx.call(-0.8)],
		"ShinR": [rx.call(-0.3), rx.call(-0.1), rx.call(-0.6), rx.call(-1.5), rx.call(-0.3)],
		"ShinL": [rx.call(-0.6), rx.call(-1.5), rx.call(-0.3), rx.call(-0.1), rx.call(-0.6)],
		"Spine": [Vector3(-0.14, 0.1, 0), Vector3(-0.14, 0, 0), Vector3(-0.14, -0.1, 0), Vector3(-0.14, 0, 0), Vector3(-0.14, 0.1, 0)]},
		[-0.03, 0.05, -0.03, 0.05, -0.03]))
	_legs.add_animation("jump", _anim(0.3, false, {
		"LegR": [rx.call(0.9)], "LegL": [rx.call(-0.3)], "ShinR": [rx.call(-1.2)], "ShinL": [rx.call(-0.7)],
		"Spine": [rx.call(-0.1)]}, [0.0]))
	_arms = AnimationLibrary.new()
	_arms.add_animation("relax", _anim(1.6, true, {
		"ArmR": [Vector3(0.05, 0, 0.12), Vector3(-0.05, 0, 0.16), Vector3(0.05, 0, 0.12)], "ForeR": [rx.call(0.25)],
		"ArmL": [Vector3(-0.05, 0, -0.12), Vector3(0.05, 0, -0.16), Vector3(-0.05, 0, -0.12)], "ForeL": [rx.call(0.25)],
		"Head": [rx.call(0.0)]}))
	_arms.add_animation("swing", _anim(0.56, true, {
		"ArmR": [rx.call(-0.9), rx.call(0.9), rx.call(-0.9)], "ForeR": [rx.call(1.2)],
		"ArmL": [rx.call(0.9), rx.call(-0.9), rx.call(0.9)], "ForeL": [rx.call(1.2)],
		"Head": [rx.call(0.08)]}))
	var hr := Vector3(0.75, 0, 0.12)
	var hl := Vector3(1.25, -0.55, 0)
	_arms.add_animation("launcher", _anim(1.6, true, {
		"ArmR": [hr, hr + Vector3(0.05, 0, 0), hr], "ForeR": [rx.call(1.75)],
		"ArmL": [hl, hl + Vector3(0.05, 0, 0), hl], "ForeL": [rx.call(0.75)], "Head": [rx.call(0.0)]}))
	_arms.add_animation("hold", _anim(3.2, true, {
		"ArmR": [Vector3(0.5, 0, 0.3), Vector3(0.53, 0, 0.31), Vector3(0.5, 0, 0.3)], "ForeR": [Vector3(1.35, 0, 0.0)],
		"ArmL": [Vector3(-0.1, 0, -0.1), Vector3(-0.07, 0, -0.12), Vector3(-0.1, 0, -0.1)], "ForeL": [rx.call(0.22)],
		"Head": [Vector3(-0.05, -0.16, 0), Vector3(-0.08, -0.2, 0.02), Vector3(-0.05, -0.16, 0)]}))
	# Meera: projector up on the fingertips, face turned down toward it
	var look := Vector3(-0.2, -0.5, 0.14)
	_arms.add_animation("hold_look", _anim(4.0, true, {
		"ArmR": [Vector3(0.3, 0, 0.42), Vector3(0.32, 0, 0.43), Vector3(0.3, 0, 0.42)], "ForeR": [Vector3(1.7, -0.5, 0.0)], "HandR": [Vector3(0.0, 0, 0.0)],
		"ArmL": [Vector3(-0.1, 0, -0.1), Vector3(-0.08, 0, -0.11), Vector3(-0.1, 0, -0.1)], "ForeL": [rx.call(0.3)],
		"Head": [look, look + Vector3(-0.02, 0.05, 0.01), look]}))
	_arms.add_animation("fire", _anim(0.4, false, {
		"ArmR": [hr, hr + Vector3(-0.5, 0, 0.15), hr], "ForeR": [rx.call(1.75), rx.call(2.1), rx.call(1.75)],
		"ArmL": [hl, hl + Vector3(0.45, 0, 0), hl], "ForeL": [rx.call(0.75)],
		"Head": [rx.call(0.0), rx.call(0.3), rx.call(0.0)]}))
	_arms.add_animation("gun", _anim(1.2, true, {
		"ArmR": [rx.call(1.35), rx.call(1.4), rx.call(1.35)], "ForeR": [rx.call(0.15)],
		"ArmL": [Vector3(1.2, -0.5, 0)], "ForeL": [rx.call(0.35)], "Head": [rx.call(0.0)]}))
	_arms.add_animation("hands_up", _anim(0.5, true, {
		"ArmR": [Vector3(2.8, 0, 0.35), Vector3(2.8, 0, 0.1), Vector3(2.8, 0, 0.35)], "ForeR": [rx.call(0.2)],
		"ArmL": [Vector3(2.8, 0, -0.1), Vector3(2.8, 0, -0.35), Vector3(2.8, 0, -0.1)], "ForeL": [rx.call(0.2)],
		"Head": [Vector3(0.1, -0.2, 0), Vector3(0.1, 0.2, 0), Vector3(0.1, -0.2, 0)]}))


static func _anim(length: float, loop: bool, bones: Dictionary, hips := []) -> Animation:
	var a := Animation.new()
	a.length = length
	a.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	for b in bones:
		var t := a.add_track(Animation.TYPE_ROTATION_3D)
		a.track_set_path(t, "Skel:" + b)
		var keys: Array = bones[b]
		for k in keys.size():
			a.rotation_track_insert_key(t, length * k / maxi(keys.size() - 1, 1), Quaternion.from_euler(keys[k]))
	if hips:
		var t := a.add_track(Animation.TYPE_POSITION_3D)
		a.track_set_path(t, "Skel:Hips")
		for k in hips.size():
			a.position_track_insert_key(t, length * k / maxi(hips.size() - 1, 1), Vector3(0, 0.88 + hips[k], 0))
	return a
