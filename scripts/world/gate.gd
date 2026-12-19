class_name Gate
extends StaticBody3D
## Old-fort style gate at the end of a street. Opens when enough goons are beaten.

signal reached

var level: Level
var is_open := false
var _door: MeshInstance3D
var _door_shape: CollisionShape3D
var _glow: MeshInstance3D


func _ready() -> void:
	collision_layer = Game.LAYER_WORLD
	collision_mask = 0
	add_child(stonework(false).node())
	add_child(flanks())
	for s in [-1, 1]:
		_box(Vector3(5.5 * s, 4, 0), Vector3(4.6, 8, 4.6))
		_box(Vector3(11.0 * s, 2.6, 0), Vector3(8.0, 5.2, 1.1))
		_box(Vector3(14.75 * s, 3, 0), Vector3(3.1, 6, 3.0))
	_box(Vector3(0, 6.6, 0), Vector3(7, 2.2, 2.4))
	_door = doors().node()
	add_child(_door)
	_door_shape = _box(Vector3(0, 2.7, 0), Vector3(6.4, 5.4, 0.6))
	_glow = MeshInstance3D.new()
	var q := BoxMesh.new()
	q.size = Vector3(6.2, 5.4, 0.1)
	_glow.mesh = q
	_glow.position = Vector3(0, 2.7, -0.4)
	_glow.material_override = MeshKit.glow(Color("40f2f5"), 0.16)
	_glow.visible = false
	add_child(_glow)


## Shaniwar Wada's Delhi gate: bastions, pointed arch, timber gallery and flag.
## Static so the menu hologram can reuse it.
static func stonework(wings := true) -> MeshKit:
	var k := MeshKit.new()
	k.grime = 0.35
	var stone := Color("b8946c")
	var hi := Color("d3b080")
	var timber := Color("8f5028")
	for s in [-1, 1]:
		k.cyl(Vector3(5.5 * s, 3.9, 0), 2.75, 2.25, 7.8, stone, Vector3.ZERO, 18)
		for y in [1.0, 3.6, 6.4]:
			var r := lerpf(2.75, 2.25, y / 7.8) + 0.07
			k.cyl(Vector3(5.5 * s, y, 0), r, r, 0.16, hi, Vector3.ZERO, 18)
		k.cyl(Vector3(5.5 * s, 7.9, 0), 2.35, 2.6, 0.5, hi, Vector3.ZERO, 18)
		for a in 12:  # leaf-shaped merlons
			var t := a * TAU / 12
			k.box(Vector3(5.5 * s + cos(t) * 2.38, 8.55, sin(t) * 2.38), Vector3(0.3, 0.85, 0.82), stone.lightened(0.05), Vector3(0, -t, 0), Vector2(0.8, 0.45))
		if wings:
			k.box(Vector3(10.5 * s, 3, 0), Vector3(6, 6, 1.4), stone.darkened(0.12))
			for a in 5:
				k.box(Vector3((8.4 + a * 1.1) * s, 6.35, 0), Vector3(0.75, 0.75, 1.2), stone, Vector3.ZERO, Vector2(0.45, 0.8))
		k.lit().box(Vector3(3.35 * s, 3.3, 1.5), Vector3(0.14, 0.34, 0.14), Color("ffa33a"))
		k.box(Vector3(3.35 * s, 3.55, 1.42), Vector3(0.22, 0.08, 0.3), Color("2b2d4a"))
		# Spandrels turn the square opening into a pointed arch
		for t in 5:
			k.box(Vector3((3.0 - t * 0.6) * s, 5.25 + t * 0.13, 0.5), Vector3(0.62, 1.0 - t * 0.2, 1.5), hi if t % 2 else stone)
	k.box(Vector3(0, 6.6, 0), Vector3(7, 2.2, 2.4), stone)
	k.box(Vector3(0, 5.75, 1.25), Vector3(7.0, 0.18, 0.2), hi)
	# Timber gallery
	k.box(Vector3(0, 7.85, -0.1), Vector3(8.0, 0.22, 3.4), timber)
	k.lit().box(Vector3(0, 8.9, -0.6), Vector3(6.6, 1.5, 0.1), Color("ee842b"))
	for t in 8:
		var x := -3.6 + t * 1.029
		k.cyl(Vector3(x, 8.9, 1.2), 0.08, 0.07, 1.9, timber, Vector3.ZERO, 8)
		k.box(Vector3(x, 9.72, 1.2), Vector3(0.5, 0.14, 0.2), timber)
		if t < 7:
			k.box(Vector3(x + 0.51, 8.35, 1.25), Vector3(0.95, 0.05, 0.05), timber)
			for q in 4:
				k.box(Vector3(x + 0.15 + q * 0.25, 8.15, 1.25), Vector3(0.035, 0.4, 0.035), timber)
	k.box(Vector3(0, 9.9, -0.1), Vector3(8.4, 0.16, 3.7), timber)
	k.roof(Vector3(0, 10.4, -0.1), Vector3(8.8, 0.9, 4.1), Color("a63e1e"))
	k.cyl(Vector3(0, 12.4, -0.1), 0.05, 0.04, 3.4, Color("2b2d4a"), Vector3.ZERO, 6)
	k.box(Vector3(0.72, 13.6, -0.1), Vector3(1.4, 0.8, 0.03), Color("e67729"), Vector3(0, 0.15, 0), Vector2(0.96, 1))
	return k


## Fort walls that run out from both bastions, each ending in a tower.
static func flanks() -> Node3D:
	var n := Node3D.new()
	for s in [-1, 1]:
		var w := Props.sculpt("wall_fort_half")
		w.scale = Vector3.ONE * 1.5
		w.position.x = 7.0 * s
		w.rotation.y = PI if s > 0 else 0.0
		w.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(w)
	return n


static func doors() -> MeshKit:
	var d := MeshKit.new()
	d.grime = 0.3
	for s in [-1, 1]:
		d.box(Vector3(1.6 * s, 2.7, 0), Vector3(3.12, 5.4, 0.4), Color("894922"))
		for y in 3:
			d.box(Vector3(1.6 * s, 0.9 + y * 1.8, 0.22), Vector3(3.1, 0.2, 0.08), Color("2b2d4a"))
		for y in 6:
			for x in 5:  # iron spikes against elephants
				d.cyl(Vector3(1.6 * s + (x - 2) * 0.56, 0.5 + y * 0.88, 0.3), 0.06, 0.005, 0.28, Color("878e9c"), Vector3(PI / 2, 0, 0), 6)
	return d


func _box(pos: Vector3, size: Vector3) -> CollisionShape3D:
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	cs.shape = b
	cs.position = pos
	add_child(cs)
	return cs


func open() -> void:
	if is_open:
		return
	is_open = true
	_glow.visible = true
	_door_shape.set_deferred("disabled", true)
	create_tween().tween_property(_door, "position:y", 5.2, 1.4).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)


func _physics_process(_delta: float) -> void:
	if is_open and level.player.active:
		var p := to_local(level.player.global_position)
		if absf(p.x) < 3.2 and p.z < 1.2 and p.z > -3.0:
			set_physics_process(false)
			reached.emit()
