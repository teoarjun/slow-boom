class_name GroundLight
## Flat soft-edged patches on the ground: blob shadows under everything that moves. Quads, not
## Decals: the Mobile renderer allows 8 decals per mesh and one road carries 30+ characters.

static var _tex: GradientTexture2D
static var _mats := {}


static func soft() -> GradientTexture2D:
	if _tex == null:
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.35, 0.7, 1.0])
		g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.55), Color(1, 1, 1, 0.13), Color(1, 1, 1, 0)])
		_tex = GradientTexture2D.new()
		_tex.gradient = g
		_tex.fill = GradientTexture2D.FILL_RADIAL
		_tex.fill_from = Vector2(0.5, 0.5)
		_tex.fill_to = Vector2(1.0, 0.5)
		_tex.width = 64
		_tex.height = 64
	return _tex


static func _material(add: bool) -> StandardMaterial3D:
	if not _mats.has(add):
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if add else BaseMaterial3D.BLEND_MODE_MIX
		m.albedo_texture = soft()
		m.vertex_color_use_as_albedo = true
		m.vertex_color_is_srgb = true
		_mats[add] = m
	return _mats[add]


## Contact shadow, parented to whatever stands on the ground.
static func blob(size: Vector2) -> MeshInstance3D:
	var mi := lights([[Vector3(0, 0.125, 0), size, Color(0, 0, 0, 0.75)]], false)
	mi.visibility_range_end = 45.0
	return mi


## Many patches in one draw call. Each is [position, size, colour].
static func lights(list: Array, add := true) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for e in list:
		var h: Vector2 = e[1] * 0.5
		for q in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			st.set_color(e[2])
			st.set_uv(q * 0.5 + Vector2(0.5, 0.5))
			st.set_normal(Vector3.UP)
			st.add_vertex(e[0] + Vector3(q.x * h.x, 0, q.y * h.y))
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _material(add)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi
