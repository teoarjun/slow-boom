class_name Meera
## The one hero with a sculpted, textured model (tools/heroine builds it from CC0 data).

const DIR := "res://assets/characters/meera/"
## Where this body's joints sit; the skeleton itself is the shared one.
const JOINTS := {
	"Head": Vector3(0, 1.48, 0.012),
	"ArmR": Vector3(0.150, 1.352, 0.011), "ForeR": Vector3(0.175, 1.100, 0.016), "HandR": Vector3(0.182, 0.875, -0.006),
	"ArmL": Vector3(-0.150, 1.352, 0.011), "ForeL": Vector3(-0.175, 1.100, 0.016), "HandL": Vector3(-0.182, 0.875, -0.006),
	"LegR": Vector3(0.093, 0.900, 0.017), "ShinR": Vector3(0.101, 0.517, 0.009),
	"LegL": Vector3(-0.093, 0.900, 0.017), "ShinL": Vector3(-0.101, 0.517, 0.009),
}

static var _mesh: ArrayMesh


static func mesh() -> ArrayMesh:
	if _mesh == null:
		_mesh = load(DIR + "meera.res")
		for i in _mesh.get_surface_count():
			_mesh.surface_set_material(i, _material(_mesh.surface_get_name(i)))
	return _mesh


static func _material(id: String) -> Material:
	var m := StandardMaterial3D.new()
	if ResourceLoader.exists(DIR + id + ".png"):
		m.albedo_texture = load(DIR + id + ".png")
	m.roughness = 0.6
	m.metallic_specular = 0.35
	match id:
		"eyes":
			m.roughness = 0.12
			m.metallic_specular = 0.6
		"lashes", "brows":
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.roughness = 1.0
		"cloth":
			m.normal_enabled = true
			m.normal_texture = load(DIR + "cloth_n.png")
			m.roughness = 0.9
			m.metallic_specular = 0.2
		"jacket":
			var j := ShaderMaterial.new()
			j.shader = load("res://shaders/leather.gdshader")
			j.set_shader_parameter("albedo", m.albedo_texture)
			j.set_shader_parameter("bumps", load(DIR + "jacket_n.png"))
			return j
		"hair":
			m.vertex_color_use_as_albedo = true
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			m.alpha_scissor_threshold = 0.35
			m.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
			m.alpha_antialiasing_edge = 0.3
			m.cull_mode = BaseMaterial3D.CULL_DISABLED
			m.roughness = 0.55
			m.metallic_specular = 0.3
		"shoes":
			m.albedo_color = Color("17181c")
			m.roughness = 0.45
	return m
