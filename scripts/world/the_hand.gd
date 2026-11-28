class_name TheHand
extends Node3D
## The player's hand: whoever is playing this cursed game. Linger too long and
## its shadow spreads over your piece; fall behind and it reaches down and
## takes you off the board.

const DESCEND := 0.75
const CLOSE := 0.3
const LIFT := 1.5
const HOVER := 1.32   # palm height above the board when it closes on a piece

var _fingers: Array[Node3D] = []
var _tips: Array[Node3D] = []
var _thumb: Node3D
var _rig: Node3D
var _shadow: MeshInstance3D
var _shadow_mat: ShaderMaterial
var _t := -1.0
var _target: Node3D
var _carry_offset := 0.0


func _ready() -> void:
	_rig = Node3D.new()
	add_child(_rig)
	_rig.add_child(Kit.make("hand_palm", "skin"))
	var arm := Kit.make("hand_arm", "skin", Vector3(0, 0.05, 0.6))
	arm.rotation.x = 1.05
	_rig.add_child(arm)
	for i in 4:
		var pivot := Node3D.new()
		pivot.position = Vector3(-0.33 + i * 0.22, 0, -0.5)
		_rig.add_child(pivot)
		pivot.add_child(Kit.make("hand_finger", "skin"))
		var knuckle := Node3D.new()
		knuckle.position = Vector3(0, 0, -0.4 + (0.06 if i == 0 or i == 3 else 0.0))
		pivot.add_child(knuckle)
		knuckle.add_child(Kit.make("hand_tip", "skin"))
		_fingers.append(pivot)
		_tips.append(knuckle)
	_thumb = Node3D.new()
	_thumb.position = Vector3(-0.48, -0.02, 0.05)
	_thumb.rotation.y = 0.9
	_thumb.add_child(Kit.make("hand_finger", "skin"))
	_rig.add_child(_thumb)
	_shadow = Kit.make("quad", "hand_shadow")
	_shadow_mat = (Kit.mat("hand_shadow") as ShaderMaterial).duplicate()
	_shadow.material_override = _shadow_mat
	_shadow.top_level = true
	add_child(_shadow)
	hide_hand()


func hide_hand() -> void:
	_t = -1.0
	_target = null
	_rig.visible = false
	_set_curl(0.0)
	set_warning(0.0, Vector3.ZERO)


## The shadow that spreads over a dawdling piece (danger 0..1).
func set_warning(danger: float, at: Vector3) -> void:
	_shadow.visible = danger > 0.01
	_shadow.global_position = Vector3(at.x, 0.02, at.z + 0.1)
	var s := 1.3 + danger * 1.6
	_shadow.scale = Vector3(s, 1, s)
	_shadow_mat.set_shader_parameter("color", Color(0, 0, 0, clampf(danger * 0.85, 0.0, 0.85)))


func grab(target: Node3D) -> void:
	_target = target
	_t = 0.0
	_rig.visible = true
	_carry_offset = 0.0
	_place(target.global_position + Vector3(0, 10.0, 0))


func is_busy() -> bool:
	return _t >= 0.0


## Returns true once the piece has been carried up out of sight.
func step(delta: float) -> bool:
	if _t < 0.0 or _target == null:
		return false
	_t += delta
	var base := _target.global_position
	if _t < DESCEND:
		var k := _t / DESCEND
		k = 1.0 - pow(1.0 - k, 3.0)
		_place(Vector3(base.x, lerpf(10.0, HOVER, k), base.z))
		_set_curl(0.0)
		set_warning(0.6 + k * 0.4, base)
	elif _t < DESCEND + CLOSE:
		_place(Vector3(base.x, HOVER, base.z))
		_set_curl((_t - DESCEND) / CLOSE)
		_carry_offset = _target.global_position.y - HOVER
	else:
		var k := (_t - DESCEND - CLOSE) / LIFT
		var y := HOVER + k * k * 14.0
		_place(Vector3(base.x, y, base.z))
		_target.global_position.y = y + _carry_offset
		set_warning(maxf(0.0, 1.0 - k * 2.0), Vector3(base.x, 0, base.z))
		if k >= 1.0:
			return true
	return false


func _place(p: Vector3) -> void:
	_rig.global_position = p


func _set_curl(c: float) -> void:
	for f in _fingers:
		f.rotation.x = -c * 1.0
	for t in _tips:
		t.rotation.x = -c * 1.3
	if _thumb:
		_thumb.rotation.z = c * 0.9
