class_name Building
extends StaticBody3D
## Pre-fractured block building. Looks like one mesh until hit; then cells in the blast
## shatter, and every cell that lost its support falls. Front is +Z. Origin: ground centre.

const C := 3.0  ## cell size

var cells := Vector3i(3, 3, 2)  ## width, floors, depth
var wall := Color("ffb35c")
var trim := Color("fff3d6")
var awning := Color("e8344e")
var sign_text := ""
var glass := false  ## airport terminal look
var tiled := true
var night := false  ## lit windows and shop fronts
var level: Level
var broken := false
var _alive := {}
var _view: MeshInstance3D
var _sign: Label3D


func _ready() -> void:
	add_to_group("blastable")
	collision_layer = Game.LAYER_WORLD
	collision_mask = 0
	for x in cells.x:
		for y in cells.y:
			for z in cells.z:
				_alive[Vector3i(x, y, z)] = true
	_view = MeshInstance3D.new()
	add_child(_view)
	_redraw()
	_shape(Vector3(0, cells.y * C / 2, 0), Vector3(cells) * C)
	if sign_text != "":
		_sign = Label3D.new()
		_sign.text = sign_text
		_sign.font_size = 110
		_sign.outline_size = 26
		_sign.pixel_size = 0.0075 if not glass else 0.02
		_sign.modulate = Color.WHITE
		_sign.outline_modulate = Color("2b1b3d")
		_sign.position = Vector3(0, C * 0.93 if not glass else cells.y * C + 1.4, cells.z * C / 2 + 0.3)
		add_child(_sign)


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
	for c: Vector3i in _alive:
		_cell(k, c, _centre(c))
	_view.mesh = k.mesh(false)
	_view.visible = not k.is_empty()


func _cell(k: MeshKit, c: Vector3i, o: Vector3) -> void:
	var tone := wall if (c.y % 2 == 0 or glass) else wall.lightened(0.12)
	k.box(o, Vector3.ONE * C, tone)
	k.box(o + Vector3(0, C * 0.47, 0), Vector3(C + 0.12, 0.18, C + 0.12), trim)
	var ink := Color("3b2a55")
	var pane := Color("7fdcff")
	if c.z == cells.z - 1:
		var f := o + Vector3(0, 0, C * 0.5)
		if glass:
			k.box(f + Vector3(0, -0.05, 0.03), Vector3(2.5, 2.3, 0.1), pane)
			k.box(f + Vector3(0, -0.05, 0.08), Vector3(0.12, 2.3, 0.08), trim)
		elif c.y == 0:
			# Shop front with shutter and awning
			(k.lit() if night else k).box(f + Vector3(0, -0.35, 0.03), Vector3(2.4, 2.2, 0.08), Color("ffb65c") if night else ink)
			k.box(f + Vector3(0, -1.1, 0.25), Vector3(2.3, 0.7, 0.45), trim.darkened(0.1))
			for s in 4:
				k.box(f + Vector3(-0.9 + s * 0.6, 0.72, 0.55), Vector3(0.6, 0.08, 1.15), awning if s % 2 == 0 else Color.WHITE, Vector3(0.35, 0, 0))
			for s in 3:
				k.ball(f + Vector3(-0.7 + s * 0.7, -0.6, 0.3), Vector3(0.2, 0.17, 0.17), [Color("ff9a1f"), Color("5ed15a"), Color("ffd23f")][(c.x + s) % 3], 8, 5)
		else:
			# Window with shutters and a small balcony
			k.box(f + Vector3(0, 0.1, 0.02), Vector3(1.3, 1.6, 0.1), trim)
			var on := night and (c.x * 5 + c.y * 3 + cells.x) % 4 != 0
			(k.lit() if on else k).box(f + Vector3(0, 0.1, 0.06), Vector3(1.0, 1.3, 0.08), (Color("ffd98a") if (c.x + c.y) % 3 else Color("6fe6ff")) if on else pane if (c.x + c.y) % 3 else Color("ffe27a"))
			for s in [-1, 1]:
				k.box(f + Vector3(0.88 * s, 0.1, 0.07), Vector3(0.42, 1.5, 0.1), awning.lerp(ink, 0.15))
			if (c.x + c.y) % 2 == 0:
				k.box(f + Vector3(0, -0.95, 0.4), Vector3(2.4, 0.12, 0.8), trim)
				k.box(f + Vector3(0, -0.35, 0.78), Vector3(2.4, 0.08, 0.06), ink)
				for s in 7:
					k.box(f + Vector3(-1.14 + s * 0.38, -0.65, 0.78), Vector3(0.06, 0.55, 0.06), ink)
	for side in [[0, -1.0], [cells.x - 1, 1.0]]:
		if c.x == side[0] and c.y > 0:
			k.box(o + Vector3(C * 0.5 * side[1], 0.1, 0), Vector3(0.1, 1.3, 1.1), pane)
	if c.y == cells.y - 1:
		if tiled and not glass:
			k.roof(o + Vector3(0, C * 0.5 + 0.55, 0), Vector3(C, 1.0, C + 0.5), Color("d9603b"))
		else:
			k.box(o + Vector3(0, C * 0.5 + 0.25, (C * 0.5 - 0.1) * (1.0 if c.z == cells.z - 1 else -1.0)), Vector3(C, 0.5, 0.2), trim)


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
		_cell(k, c, Vector3.ZERO)
		var xf := global_transform * Transform3D(Basis.IDENTITY, _centre(c))
		var lean := global_basis.z * randf_range(1.2, 3.2) + global_basis.x * randf_range(-0.8, 0.8)
		Debris.spawn(level, k.mesh(false), Vector3.ONE * C * 0.96, xf, lean, true)
	for n in get_children():
		if n is CollisionShape3D:
			n.queue_free()
	for c: Vector3i in _alive:
		_shape(_centre(c), Vector3.ONE * C)
	_redraw()
	if _sign:
		_sign.queue_free()
		_sign = null


func _shatter(c: Vector3i, pos: Vector3) -> void:
	var h := C * 0.5
	for x in 2:
		for y in 2:
			var col: Color = [wall, trim, wall.darkened(0.15), Color("c9573a")][randi() % 4]
			var size := Vector3(h * 0.95, h * 0.95, C * 0.6)
			var off := Vector3((x - 0.5) * h, (y - 0.5) * h, 0)
			var xf := global_transform * Transform3D(Basis.IDENTITY, _centre(c) + off)
			var away := (xf.origin - pos)
			var vel := away.normalized() * randf_range(5, 11) + Vector3.UP * randf_range(2, 6)
			var k := MeshKit.new().box(Vector3.ZERO, size, col).box(Vector3(0, 0, h * 0.5), size * Vector3(0.7, 0.7, 0.3), Color("c9573a"))
			Debris.spawn(level, k.mesh(false), size, xf, vel, true)
