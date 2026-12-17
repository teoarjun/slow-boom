class_name Building
extends StaticBody3D
## Pre-fractured block building. Looks like one mesh until hit; then cells in the blast
## shatter, and every cell that lost its support falls. Front is +Z. Origin: ground centre.

const C := 3.0  ## cell size

var cells := Vector3i(3, 3, 2)  ## width, floors, depth
var wall := Color("c8a26d")
var trim := Color("d3c199")
var awning := Color("983129")
var sign_text := ""
var glass := false  ## airport terminal look
var tiled := true
var level: Level
var broken := false
var _alive := {}
var _view: MeshInstance3D
var _fine: MeshInstance3D  ## shop goods, rails and bars: only drawn up close
var _occluder: OccluderInstance3D
var _sign: Label3D


func _ready() -> void:
	add_to_group("blastable")
	collision_layer = Game.LAYER_WORLD
	collision_mask = 0
	for x in cells.x:
		for y in cells.y:
			for z in cells.z:
				_alive[Vector3i(x, y, z)] = true
	if sign_text != "":
		_sign = Label3D.new()
		_sign.text = sign_text
		_sign.font_size = 96
		_sign.outline_size = 0
		_sign.pixel_size = 0.0075 if not glass else 0.02
		_sign.modulate = Color("ffdfb1") if not glass else Color("cefaff")
		_sign.position = Vector3(0, C * 0.94 if not glass else cells.y * C + 1.5, cells.z * C / 2 + (0.2 if not glass else 0.1))
		_sign.visibility_range_end = 60.0 if not glass else 0.0
		add_child(_sign)
	_view = MeshInstance3D.new()
	_fine = MeshInstance3D.new()
	_fine.visibility_range_end = 32.0
	for n: MeshInstance3D in [_view, _fine]:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF  # shade is baked, see Level.bake_shade
		add_child(n)
	var box := BoxOccluder3D.new()
	box.size = Vector3(cells) * C - Vector3.ONE * 0.3
	_occluder = OccluderInstance3D.new()
	_occluder.occluder = box
	_occluder.position.y = cells.y * C * 0.5
	add_child(_occluder)
	_redraw()
	_shape(Vector3(0, cells.y * C / 2, 0), Vector3(cells) * C)


func _shape(pos: Vector3, size: Vector3) -> void:
	var cs := CollisionShape3D.new()
	var b := BoxShape3D.new()
	b.size = size
	cs.shape = b
	cs.position = pos
	add_child(cs)


func _centre(c: Vector3i) -> Vector3:
	return Vector3((c.x + 0.5 - cells.x * 0.5) * C, (c.y + 0.5) * C, (c.z + 0.5 - cells.z * 0.5) * C)


func _redraw() -> void:
	var k := MeshKit.new()
	var d := MeshKit.new()
	for c: Vector3i in _alive:
		_cell(k, d, c, _centre(c))
	if _sign and not glass:
		k.box(Vector3(0, C * 0.94, cells.z * C / 2 + 0.1), Vector3(cells.x * C * 0.82, 0.62, 0.14), awning.darkened(0.1))
		k.lit().box(Vector3(0, C * 0.94 - 0.34, cells.z * C / 2 + 0.12), Vector3(cells.x * C * 0.82, 0.03, 0.14), Color(["ffa64d", "62e6e8", "ff6a5a"][sign_text.length() % 3]))
	_view.mesh = k.mesh()
	_view.visible = not _alive.is_empty()
	_fine.mesh = d.mesh()
	_fine.visible = _view.visible


## k = walls and big shapes, d = small detail that disappears with distance.
func _cell(k: MeshKit, d: MeshKit, c: Vector3i, o: Vector3) -> void:
	var roll := (c.x * 7 + c.y * 13 + cells.x * 5 + cells.y * 3 + sign_text.length() * 11) % 10  # same every redraw
	var plinth := Color("b98f78")
	k.grime = 0.42 if c.y == 0 else 0.16
	k.box(o, Vector3.ONE * C, wall if (c.y > 0 or glass) else wall.lerp(plinth, 0.35))
	k.grime = 0.0
	k.box(o + Vector3(0, C * 0.47, 0), Vector3(C + 0.1, 0.14, C + 0.1), trim)
	var ink := Color("2b2d4a")
	var timber := Color("8c5431")
	var pane := Color("8fd8f5")
	if c.z == cells.z - 1:
		var f := o + Vector3(0, 0, C * 0.5)
		if glass:
			k.gloss().slab(f + Vector3(0, -0.05, 0.03), Vector3(2.72, 2.4, 0.08), pane.darkened(0.12 * (roll % 3)))
			for s in 3:
				d.slab(f + Vector3(-0.9 + s * 0.9, -0.05, 0.08), Vector3(0.06, 2.4, 0.08), ink)
			d.slab(f + Vector3(0, 0.45, 0.08), Vector3(2.72, 0.06, 0.08), ink)
		elif c.y == 0:
			_shop(k, d, f, roll, ink)
		else:
			# Tall wada window: timber frame, lintel, half-open shutters
			k.box(f + Vector3(0, 0.05, 0.03), Vector3(1.24, 1.86, 0.12), timber)
			k.gloss().slab(f + Vector3(0, 0.05, 0.08), Vector3(1.0, 1.6, 0.04), pane.darkened(0.16 * (roll % 3)))
			d.slab(f + Vector3(0, 0.05, 0.11), Vector3(0.05, 1.6, 0.04), timber)
			d.slab(f + Vector3(0, 0.4, 0.11), Vector3(1.0, 0.05, 0.04), timber)
			k.box(f + Vector3(0, 1.06, 0.12), Vector3(1.6, 0.12, 0.28), trim.darkened(0.1))
			if (c.x + c.y) % 2 == 0:
				k.box(f + Vector3(0, -0.98, 0.42), Vector3(2.6, 0.1, 0.85), timber.lightened(0.05))
				k.box(f + Vector3(0, -0.28, 0.8), Vector3(2.6, 0.06, 0.06), timber)
				for s in 9:
					d.slab(f + Vector3(-1.24 + s * 0.31, -0.62, 0.8), Vector3(0.05, 0.66, 0.045), timber, true)
				for s in [-1, 1]:
					d.box(f + Vector3(0.95 * s, -1.2, 0.3), Vector3(0.1, 0.4, 0.5), timber, Vector3(0.5, 0, 0))
			elif roll % 3 == 0:
				k.box(f + Vector3(0.95, -0.55, 0.22), Vector3(0.75, 0.5, 0.36), Color("b6b9ba"))
				d.cyl(f + Vector3(0.95, -0.55, 0.41), 0.19, 0.19, 0.02, ink, Vector3(PI / 2, 0, 0), 10)
	for side in [[0, -1.0], [cells.x - 1, 1.0]]:
		if c.x == side[0] and c.y > 0:
			k.box(o + Vector3(C * 0.5 * side[1], 0.1, 0), Vector3(0.08, 1.3, 0.9), timber)
			k.gloss().box(o + Vector3(C * 0.5 * side[1], 0.1, 0), Vector3(0.1, 1.1, 0.7), pane)
	if c.y == cells.y - 1:
		if tiled and not glass:
			k.roof(o + Vector3(0, C * 0.5 + 0.5, 0), Vector3(C, 0.9, C + 0.7), Color("b34520").lightened(0.03 * (roll % 3)))
		else:
			k.box(o + Vector3(0, C * 0.5 + 0.3, (C * 0.5 - 0.1) * (1.0 if c.z == cells.z - 1 else -1.0)), Vector3(C, 0.6, 0.16), wall.darkened(0.12))
			if not glass and roll < 4:
				# Black water tank on legs: no Pune roof without one
				k.box(o + Vector3(0, C * 0.5 + 0.3, 0), Vector3(1.0, 0.5, 1.0), Color("8d877d"))
				k.cyl(o + Vector3(0, C * 0.5 + 1.1, 0), 0.6, 0.6, 1.1, ink, Vector3.ZERO, 12)
				k.cyl(o + Vector3(0, C * 0.5 + 1.75, 0), 0.6, 0.2, 0.2, ink, Vector3.ZERO, 12)


## Open shops spill warm light, closed ones show a roller shutter.
func _shop(k: MeshKit, d: MeshKit, f: Vector3, roll: int, ink: Color) -> void:
	var open := roll % 10 < 6
	k.slab(f + Vector3(0, -0.2, 0.02), Vector3(2.56, 2.5, 0.1), ink)
	if open:
		k.slab(f + Vector3(0, -0.3, 0.06), Vector3(2.36, 2.2, 0.04), Color("ffe9b0").darkened(0.07 * (roll % 3)))
		for s in 3:
			d.slab(f + Vector3(0, -0.1 + s * 0.4, 0.1), Vector3(2.3, 0.04, 0.06), Color("985329"))
			for t in 5:
				d.slab(f + Vector3(-0.92 + t * 0.46, 0.03 + s * 0.4, 0.1), Vector3(0.2 + 0.04 * ((t + s + roll) % 3), 0.2, 0.06), Color(["f0433f", "ffb02e", "22a6b3", "8e5bd6"][(t * 3 + s + roll) % 4]))
		k.box(f + Vector3(0, -1.0, 0.3), Vector3(2.3, 0.9, 0.5), Color("996c48"), Vector3.ZERO, Vector2(1.02, 1.05))
	else:
		for s in 9:
			d.slab(f + Vector3(0, -1.28 + s * 0.25, 0.09), Vector3(2.36, 0.2, 0.06), Color("989ea4").darkened(0.12 * (s % 2)))
		k.slab(f + Vector3(0, -0.2, 0.1), Vector3(2.36, 0.015, 0.06), ink)
	k.box(f + Vector3(0, 0.83, 0.52), Vector3(2.8, 0.05, 1.05), awning, Vector3(0.28, 0, 0))
	k.box(f + Vector3(0, 0.62, 1.0), Vector3(2.8, 0.2, 0.03), awning.darkened(0.2))


func on_blast(pos: Vector3, radius: float) -> void:
	if _alive.is_empty():
		return
	var lp := to_local(pos)
	var r := radius * 0.72
	var smashed: Array[Vector3i] = []
	for c: Vector3i in _alive:
		var d := (lp - _centre(c)).abs() - Vector3.ONE * C * 0.5
		if Vector3(maxf(d.x, 0), maxf(d.y, 0), maxf(d.z, 0)).length() < r:
			smashed.append(c)
	if smashed.is_empty():
		return
	broken = true
	if _occluder:
		_occluder.queue_free()
		_occluder = null
	for c in smashed:
		_alive.erase(c)
	# Ground floor mostly gone: the whole building comes down.
	var ground := 0
	for c: Vector3i in _alive:
		ground += int(c.y == 0)
	var collapse := ground < cells.x * cells.z * 0.5
	var falling: Array[Vector3i] = []
	for c: Vector3i in _alive:
		if c.y == 0:
			continue
		var unsupported := collapse
		for y in c.y:
			unsupported = unsupported or not _alive.has(Vector3i(c.x, y, c.z))
		if unsupported:
			falling.append(c)
	for c in falling:
		_alive.erase(c)
	for c in smashed:
		_shatter(c, pos)
	for c in falling:
		var k := MeshKit.new()
		_cell(k, k, c, Vector3.ZERO)
		var xf := global_transform * Transform3D(Basis.IDENTITY, _centre(c))
		var lean := global_basis.z * randf_range(1.2, 3.2) + global_basis.x * randf_range(-0.8, 0.8)
		Debris.spawn(level, k.mesh(), Vector3.ONE * C * 0.96, xf, lean, true)
	for n in get_children():
		if n is CollisionShape3D:
			n.queue_free()
	for c: Vector3i in _alive:
		_shape(_centre(c), Vector3.ONE * C)
	if _sign:
		_sign.queue_free()
		_sign = null
	_redraw()


func _shatter(c: Vector3i, pos: Vector3) -> void:
	var h := C * 0.5
	for x in 2:
		for y in 2:
			var col: Color = [wall, trim, wall.darkened(0.15), Color("e8835a")][randi() % 4]
			var size := Vector3(h * 0.95, h * 0.95, C * 0.6)
			var off := Vector3((x - 0.5) * h, (y - 0.5) * h, 0)
			var xf := global_transform * Transform3D(Basis.IDENTITY, _centre(c) + off)
			var away := (xf.origin - pos)
			var vel := away.normalized() * randf_range(5, 11) + Vector3.UP * randf_range(2, 6)
			var k := MeshKit.new().box(Vector3.ZERO, size, col).box(Vector3(0, 0, h * 0.5), size * Vector3(0.7, 0.7, 0.3), Color("b15634"))
			Debris.spawn(level, k.mesh(), size, xf, vel, true)
