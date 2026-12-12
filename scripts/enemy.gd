class_name Enemy
extends CharacterBody3D
## Simple enemy soldier with a procedural humanoid body. Chases the player and
## fires energy bolts. A shot to the head kills instantly.

@export var max_health: int = 60
@export var move_speed: float = 3.5
@export var preferred_distance: float = 12.0
@export var detection_range: float = 45.0
@export var attack_range: float = 32.0
@export var fire_cooldown: float = 1.6
@export var bolt_damage: int = 12
@export var bolt_scene: PackedScene

var health: int = 60
var _alive: bool = true
var _fire_timer: float = 0.0
var _strafe_dir: float = 1.0
var _player: Node3D = null

@onready var body: Humanoid = $Body
@onready var muzzle: Marker3D = $Muzzle
@onready var collision: CollisionShape3D = $CollisionShape3D


func _ready() -> void:
	health = max_health
	add_to_group("enemies")
	body.setup_hitbox(self)


func _physics_process(delta: float) -> void:
	if not _alive:
		return
	if not is_on_floor():
		velocity.y -= 22.0 * delta
	else:
		velocity.y = 0.0

	_player = get_tree().get_first_node_in_group("player")
	if _player != null and is_instance_valid(_player):
		_update_combat(delta)
	else:
		velocity.x = move_toward(velocity.x, 0.0, 20.0 * delta)
		velocity.z = move_toward(velocity.z, 0.0, 20.0 * delta)

	move_and_slide()
	body.set_move_speed(Vector2(velocity.x, velocity.z).length())


func _update_combat(delta: float) -> void:
	var to_player: Vector3 = _player.global_position - global_position
	var flat: Vector3 = Vector3(to_player.x, 0.0, to_player.z)
	var distance: float = flat.length()
	_face(flat, delta)
	_fire_timer -= delta

	if distance > preferred_distance:
		var dir: Vector3 = flat.normalized()
		velocity.x = dir.x * move_speed
		velocity.z = dir.z * move_speed
	elif distance < preferred_distance * 0.6:
		var dir: Vector3 = -flat.normalized()
		velocity.x = dir.x * move_speed
		velocity.z = dir.z * move_speed
	else:
		var dir: Vector3 = flat.normalized()
		var right: Vector3 = Vector3(-dir.z, 0.0, dir.x)
		velocity.x = right.x * move_speed * _strafe_dir * 0.7
		velocity.z = right.z * move_speed * _strafe_dir * 0.7
		if randf() < 0.01:
			_strafe_dir = -_strafe_dir

	if distance <= attack_range and _fire_timer <= 0.0 and _has_line_of_sight():
		_shoot()
		_fire_timer = fire_cooldown


func _face(flat: Vector3, delta: float) -> void:
	if flat.length() < 0.01:
		return
	var target_yaw: float = atan2(flat.x, flat.z)
	rotation.y = lerp_angle(rotation.y, target_yaw, 8.0 * delta)


func _has_line_of_sight() -> bool:
	if _player == null:
		return false
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var from: Vector3 = muzzle.global_position
	var to: Vector3 = _player.global_position + Vector3(0.0, 1.0, 0.0)
	var query := PhysicsRayQueryParameters3D.create(from, to)
	var exclude: Array[RID] = [get_rid()]
	if _player is CollisionObject3D:
		exclude.append((_player as CollisionObject3D).get_rid())
	query.exclude = exclude
	query.collision_mask = 1 | 2 | 4
	var result: Dictionary = space.intersect_ray(query)
	return result.is_empty()


func _shoot() -> void:
	if bolt_scene == null or _player == null:
		return
	var bolt: Node3D = bolt_scene.instantiate()
	_spawn_root().add_child(bolt)
	bolt.global_position = muzzle.global_position
	var aim: Vector3 = (_player.global_position + Vector3(0.0, 1.2, 0.0) - muzzle.global_position).normalized()
	if bolt.has_method("setup"):
		bolt.setup(aim)
	if bolt.has_method("set_damage"):
		bolt.set_damage(bolt_damage)
	FX.spawn_flash(muzzle.global_position, Color(1.0, 0.35, 0.2))


func take_damage(amount: int) -> void:
	if not _alive:
		return
	health = maxi(health - amount, 0)
	body.flash()
	if health == 0:
		_die()


func headshot() -> void:
	if not _alive:
		return
	health = 0
	body.flash()
	_die()


func _die() -> void:
	_alive = false
	set_physics_process(false)
	collision.set_deferred("disabled", true)
	FX.spawn_impact(global_position + Vector3(0.0, 1.6, 0.0), Vector3.UP, Color(1.0, 0.4, 0.1))
	Game.register_kill()
	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "scale", Vector3(0.1, 0.1, 0.1), 0.3)
	tween.tween_property(self, "rotation:y", rotation.y + PI, 0.3)
	tween.chain().tween_callback(queue_free)


func _spawn_root() -> Node:
	var scene: Node = get_tree().current_scene
	if scene == null:
		scene = get_tree().root
	return scene
