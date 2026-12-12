class_name Humanoid
extends Node3D
## Procedurally built humanoid body: torso, head, two arms and two two-segment
## legs (thigh + shin) with a walking animation. Exposes a head hitbox so a
## shot to the head can be treated as an instant kill.

@export var body_color: Color = Color(0.72, 0.18, 0.18)
@export var limb_color: Color = Color(0.5, 0.12, 0.12)
@export var head_radius: float = 0.2

var head: MeshInstance3D
var head_hitbox: Area3D

var _materials: Array[StandardMaterial3D] = []
var _base_colors: Array[Color] = []
var _legs: Array = []
var _arms: Array[Node3D] = []
var _move_speed: float = 0.0
var _phase: float = 0.0
var _flash: float = 0.0


func _ready() -> void:
	_build()


func _build() -> void:
	var body_mat: StandardMaterial3D = _material(body_color)
	var limb_mat: StandardMaterial3D = _material(limb_color)

	var torso: MeshInstance3D = _box(Vector3(0.5, 0.7, 0.32), body_mat)
	torso.position = Vector3(0.0, 1.2, 0.0)
	add_child(torso)

	var neck: MeshInstance3D = _box(Vector3(0.16, 0.16, 0.16), limb_mat)
	neck.position = Vector3(0.0, 1.6, 0.0)
	add_child(neck)

	head = _sphere(head_radius, body_mat)
	head.position = Vector3(0.0, 1.86, 0.0)
	add_child(head)

	var arm_l: Node3D = _limb(Vector3(0.15, 0.62, 0.15), limb_mat, Vector3(0.36, 1.5, 0.0))
	var arm_r: Node3D = _limb(Vector3(0.15, 0.62, 0.15), limb_mat, Vector3(-0.36, 1.5, 0.0))
	add_child(arm_l)
	add_child(arm_r)
	_arms = [arm_l, arm_r]

	_legs = [
		_leg(0.15, limb_mat),
		_leg(-0.15, limb_mat),
	]

	_build_head_hitbox()


func _build_head_hitbox() -> void:
	head_hitbox = Area3D.new()
	head_hitbox.name = "HeadHitbox"
	head_hitbox.set_script(load("res://scripts/hitbox.gd"))
	head_hitbox.set("is_head", true)
	head_hitbox.collision_layer = 32
	head_hitbox.collision_mask = 0
	var col := CollisionShape3D.new()
	var shape := SphereShape3D.new()
	shape.radius = head_radius + 0.1
	col.shape = shape
	head_hitbox.add_child(col)
	head.add_child(head_hitbox)


func setup_hitbox(enemy: Node) -> void:
	if head_hitbox != null:
		head_hitbox.set("target_enemy", enemy)


func set_move_speed(speed: float) -> void:
	_move_speed = speed


func flash() -> void:
	_flash = 1.0


func _process(delta: float) -> void:
	var spd: float = _move_speed
	var amp: float = clampf(spd / 4.0, 0.0, 1.0) * 0.7
	if spd > 0.1:
		_phase += delta * (3.0 + spd)
	var swing: float = sin(_phase) * amp
	# Legs alternate; the trailing knee bends so the stride looks natural.
	for i in _legs.size():
		var leg: Dictionary = _legs[i]
		var side: float = 1.0 if i == 0 else -1.0
		var hip: Node3D = leg["hip"]
		var knee: Node3D = leg["knee"]
		hip.rotation.x = swing * side
		knee.rotation.x = maxf(0.0, -swing * side) * 1.4
	_arms[0].rotation.x = -swing * 0.8
	_arms[1].rotation.x = swing * 0.8
	# Subtle body bob while moving.
	position.y = absf(sin(_phase)) * 0.04 * amp
	# Damage flash decay.
	if _flash > 0.0:
		_flash = maxf(_flash - delta * 5.0, 0.0)
	for i in _materials.size():
		_materials[i].albedo_color = Color(1.0, 1.0, 1.0).lerp(_base_colors[i], 1.0 - _flash)


func _leg(x: float, mat: Material) -> Dictionary:
	var hip := Node3D.new()
	hip.position = Vector3(x, 0.85, 0.0)
	var thigh: MeshInstance3D = _box(Vector3(0.18, 0.42, 0.18), mat)
	thigh.position = Vector3(0.0, -0.21, 0.0)
	hip.add_child(thigh)
	var knee := Node3D.new()
	knee.position = Vector3(0.0, -0.42, 0.0)
	hip.add_child(knee)
	var shin: MeshInstance3D = _box(Vector3(0.16, 0.4, 0.16), mat)
	shin.position = Vector3(0.0, -0.2, 0.0)
	knee.add_child(shin)
	add_child(hip)
	return {"hip": hip, "knee": knee}


func _limb(size: Vector3, mat: Material, pivot_pos: Vector3) -> Node3D:
	var pivot := Node3D.new()
	pivot.position = pivot_pos
	var mesh: MeshInstance3D = _box(size, mat)
	mesh.position = Vector3(0.0, -size.y * 0.5, 0.0)
	pivot.add_child(mesh)
	return pivot


func _box(size: Vector3, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.material_override = mat
	_register(mat)
	return mi


func _sphere(radius: float, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	mi.mesh = sphere
	mi.material_override = mat
	_register(mat)
	return mi


func _material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	return mat


func _register(mat: StandardMaterial3D) -> void:
	if mat in _materials:
		return
	_materials.append(mat)
	_base_colors.append(mat.albedo_color)
