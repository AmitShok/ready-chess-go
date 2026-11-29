class_name Atmosphere
extends Node3D
## What drifts in the air around the board for the chosen sky: snow, embers,
## ash, wisps or stars. Particles live in world space, so they stay put while
## the camera passes (no smearing); the emitter just follows the camera.
## Also builds the small spark trails some piece sets leave (see sparks()).

## kind -> [colour, amount, size, lifetime, gravity, velocity, spread, box half-extents, box centre y]
const KINDS := {
	"snow": [Color(0.9, 0.92, 1.0), 240, 0.05, 7.0, Vector3(0, -0.9, 0), Vector3(0.25, -0.5, 0), 25.0, Vector3(13, 0.5, 10), 6.0],
	"embers": [Color(1.0, 0.45, 0.15), 80, 0.045, 6.0, Vector3(0, 0.35, 0), Vector3(0, 0.45, 0), 40.0, Vector3(13, 1.0, 10), 0.2],
	"ash": [Color(0.55, 0.52, 0.5), 180, 0.05, 9.0, Vector3(0, -0.25, 0), Vector3(0.35, -0.15, 0), 60.0, Vector3(13, 0.5, 10), 6.0],
	"wisps": [Color(0.4, 1.0, 0.75), 45, 0.07, 8.0, Vector3.ZERO, Vector3(0.15, 0.05, 0), 180.0, Vector3(13, 0.8, 10), 1.2],
	"stars": [Color(0.85, 0.85, 1.0), 220, 0.04, 14.0, Vector3.ZERO, Vector3(0.0, 0.02, 0), 180.0, Vector3(16, 2.5, 12), -3.0],
}

## Piece-set sparks: smaller, tighter, around one piece.
const SPARKS := {
	"embers": [Color(1.0, 0.5, 0.15), 18, 0.04, 1.4, Vector3(0, 0.8, 0), Vector3(0, 0.6, 0), 35.0, Vector3(0.22, 0.3, 0.22), 0.5],
	"frost": [Color(0.8, 0.92, 1.0), 16, 0.035, 1.6, Vector3(0, -0.2, 0), Vector3(0, 0.1, 0), 180.0, Vector3(0.3, 0.45, 0.3), 0.5],
	"wisps": [Color(0.45, 1.0, 0.8), 8, 0.05, 2.5, Vector3(0, 0.25, 0), Vector3(0, 0.15, 0), 180.0, Vector3(0.3, 0.35, 0.3), 0.5],
	"stars": [Color(1.0, 0.95, 0.8), 12, 0.035, 1.2, Vector3.ZERO, Vector3(0, 0.05, 0), 180.0, Vector3(0.35, 0.5, 0.35), 0.55],
}

var kind := ""
var _emitter: CPUParticles3D


func set_kind(k: String) -> void:
	if k == kind and (_emitter != null or k == ""):
		return
	kind = k
	if _emitter:
		_emitter.queue_free()
		_emitter = null
	if KINDS.has(k):
		_emitter = make(KINDS[k])
		add_child(_emitter)


func follow(focus: Vector3) -> void:
	global_position = Vector3(0, 0, focus.z)


## A particle emitter from one of the tables above.
static func make(d: Array) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var mat := (Kit.mat("mote") as ShaderMaterial).duplicate() as ShaderMaterial
	mat.set_shader_parameter("albedo", d[0])
	p.mesh = Kit.mesh("mote")
	p.material_override = mat
	p.amount = d[1]
	p.scale_amount_min = d[2] * 0.6
	p.scale_amount_max = d[2] * 1.4
	p.lifetime = d[3]
	p.gravity = d[4]
	p.direction = (d[5] as Vector3).normalized() if (d[5] as Vector3).length() > 0.001 else Vector3.UP
	p.initial_velocity_min = (d[5] as Vector3).length() * 0.5
	p.initial_velocity_max = (d[5] as Vector3).length() * 1.5
	p.spread = d[6]
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = d[7]
	p.position = Vector3(0, d[8], 0)
	p.local_coords = false
	p.preprocess = d[3]
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p


static func sparks(k: String) -> CPUParticles3D:
	if not SPARKS.has(k):
		return null
	return make(SPARKS[k])
