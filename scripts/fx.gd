extends Node
## Autoloaded visual-effects helper. Spawns short-lived, self-freeing meshes for
## muzzle flashes, railgun tracers and impact sparks. Everything is unshaded and
## emissive so shots glow and read clearly against the arena.

const BEAM_LIFETIME: float = 0.10
const FLASH_LIFETIME: float = 0.06
const IMPACT_LIFETIME: float = 0.30


func spawn_flash(at: Vector3, color: Color = Color(1.0, 0.85, 0.4)) -> void:
	var node: MeshInstance3D = _make_emissive_sphere(0.14, color, 4.0)
	_add(node, at)
	var tween: Tween = node.create_tween()
	tween.set_parallel(true)
	tween.tween_property(node, "scale", Vector3(2.0, 2.0, 2.0), FLASH_LIFETIME)
	tween.tween_method(func(a: float) -> void: _set_alpha(node, a), 1.0, 0.0, FLASH_LIFETIME)
	tween.chain().tween_callback(node.queue_free)


func spawn_beam(from: Vector3, to: Vector3, color: Color = Color(0.5, 0.8, 1.0)) -> void:
	var distance: float = from.distance_to(to)
	if distance < 0.01:
		return
	var node: MeshInstance3D = MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.035
	cylinder.bottom_radius = 0.035
	cylinder.height = distance
	cylinder.radial_segments = 8
	cylinder.rings = 0
	node.mesh = cylinder
	var material: StandardMaterial3D = _emissive_material(color, 4.0)
	node.material_override = material
	var mid: Vector3 = (from + to) * 0.5
	var dir: Vector3 = (to - from).normalized()
	var up: Vector3 = Vector3.UP if absf(dir.dot(Vector3.UP)) < 0.99 else Vector3.RIGHT
	var x_axis: Vector3 = up.cross(dir).normalized()
	var z_axis: Vector3 = x_axis.cross(dir).normalized()
	node.transform = Transform3D(Basis(x_axis, dir, z_axis), mid)
	_add(node, mid)
	var tween: Tween = node.create_tween()
	tween.tween_method(func(a: float) -> void: _set_alpha(node, a), 1.0, 0.0, BEAM_LIFETIME)
	tween.tween_callback(node.queue_free)


func spawn_impact(at: Vector3, normal: Vector3, color: Color = Color(1.0, 0.75, 0.25)) -> void:
	var node: MeshInstance3D = _make_emissive_sphere(0.12, color, 5.0)
	_add(node, at + normal * 0.05)
	var tween: Tween = node.create_tween()
	tween.set_parallel(true)
	tween.tween_property(node, "scale", Vector3(0.1, 0.1, 0.1), IMPACT_LIFETIME)
	tween.tween_method(func(a: float) -> void: _set_alpha(node, a), 1.0, 0.0, IMPACT_LIFETIME)
	tween.chain().tween_callback(node.queue_free)


func _add(node: Node3D, at: Vector3) -> void:
	var parent: Node = get_tree().current_scene
	if parent == null:
		parent = get_tree().root
	parent.add_child(node)
	node.global_position = at


func _make_emissive_sphere(radius: float, color: Color, energy: float) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	node.mesh = sphere
	node.material_override = _emissive_material(color, energy)
	return node


func _emissive_material(color: Color, energy: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return material


func _set_alpha(node: MeshInstance3D, alpha: float) -> void:
	var material: StandardMaterial3D = node.material_override
	material.albedo_color.a = alpha
	material.emission_energy_multiplier = 4.0 * alpha
