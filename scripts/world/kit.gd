class_name Kit
extends RefCounted
## Shared meshes and materials (built by tools/build_models.gd), loaded once.

static var _meshes := {}
static var _mats := {}


static func mesh(name: String) -> Mesh:
	if not _meshes.has(name):
		_meshes[name] = load("res://assets/models/%s.res" % name)
	return _meshes[name]


static func mat(name: String) -> Material:
	if not _mats.has(name):
		_mats[name] = load("res://resources/materials/%s.tres" % name)
	return _mats[name]


## A MeshInstance3D with a shared mesh and material, ready to add.
static func make(mesh_name: String, mat_name: String, pos := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh(mesh_name)
	mi.material_override = mat(mat_name)
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


## Columns are files 0..8; the board is centred on x = 0.
static func file_x(col: float) -> float:
	return col - 4.0
