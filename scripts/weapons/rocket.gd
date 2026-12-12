extends Area3D
## Rocket projectile. Flies straight ahead, explodes on impact with a wall or
## an enemy, damaging every nearby node that has take_damage(amount) and
## pushing the player away (rocket jump).

@export var speed: float = 35.0
@export var lifetime: float = 5.0
@export var explosion_radius: float = 4.0
@export var explosion_damage: int = 90
@export var explosion_force: float = 18.0

var direction: Vector3 = Vector3.FORWARD
var shooter: Node3D = null

var _exploded: bool = false


func setup(new_direction: Vector3, who: Node3D) -> void:
	direction = new_direction.normalized()
	shooter = who


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	get_tree().create_timer(lifetime).timeout.connect(_explode)


func _physics_process(delta: float) -> void:
	global_position += direction * speed * delta
	if direction.cross(Vector3.UP).length() > 0.001:
		look_at(global_position + direction, Vector3.UP)


func _on_body_entered(body: Node3D) -> void:
	if body == shooter:
		return
	_explode()


func _on_area_entered(area: Area3D) -> void:
	if area == shooter:
		return
	_explode()


func _explode() -> void:
	if _exploded:
		return
	_exploded = true
	set_physics_process(false)
	_apply_explosion()
	_spawn_effect()
	_spawn_sound()
	queue_free()


func _spawn_sound() -> void:
	var stream: AudioStream = load("res://assets/audio/explosion.wav")
	if stream == null:
		return
	var player := AudioStreamPlayer3D.new()
	player.stream = stream
	player.volume_db = 2.0
	player.max_distance = 60.0
	_spawn_root().add_child(player)
	player.global_position = global_position
	player.play()
	player.finished.connect(player.queue_free)


func _apply_explosion() -> void:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var shape := SphereShape3D.new()
	shape.radius = explosion_radius
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = shape
	params.transform = Transform3D(Basis(), global_position)
	params.collide_with_bodies = true
	params.collide_with_areas = true
	var hits: Array[Dictionary] = space.intersect_shape(params, 64)
	var processed: Dictionary = {}
	for hit in hits:
		var collider = hit.get("collider")
		if collider == null:
			continue
		var damageable: Node = _find_damageable(collider)
		if damageable == null:
			continue
		var id: int = damageable.get_instance_id()
		if processed.has(id):
			continue
		processed[id] = true
		var distance: float = global_position.distance_to(damageable.global_position)
		var falloff: float = clampf(1.0 - distance / explosion_radius, 0.0, 1.0)
		var damage: int = int(round(explosion_damage * falloff))
		if damage > 0:
			damageable.take_damage(damage)
	# Rocket jump: push the player away from the blast.
	var player: Node = get_tree().get_first_node_in_group("player")
	if player != null and player.has_method("apply_explosion"):
		player.apply_explosion(global_position, explosion_force, explosion_radius)


func _find_damageable(node: Node) -> Node:
	var current: Node = node
	while current != null:
		if current.has_method("take_damage"):
			return current
		current = current.get_parent()
	return null


func _spawn_effect() -> void:
	var effect := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = explosion_radius * 0.5
	sphere.height = explosion_radius
	effect.mesh = sphere
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(1.0, 0.6, 0.1, 0.6)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	effect.material_override = material
	_spawn_root().add_child(effect)
	effect.global_position = global_position
	var tween: Tween = effect.create_tween()
	tween.tween_property(effect, "scale", Vector3(2.0, 2.0, 2.0), 0.25)
	tween.parallel().tween_property(material, "albedo_color:a", 0.0, 0.25)
	tween.tween_callback(effect.queue_free)


## Where the explosion flash is attached. Prefers the current scene but falls
## back to the scene tree root so the effect always spawns.
func _spawn_root() -> Node:
	var scene: Node = get_tree().current_scene
	if scene == null:
		scene = get_tree().root
	return scene
