extends CharacterBody3D
## Player controller.
## Quake-style movement with strafe-jump (bunny hop), a hitscan railgun
## and a rocket launcher. The HUD is a child CanvasLayer updated from here.

const MAX_HEALTH: int = 100

# --- Movement tuning -------------------------------------------------------
@export var move_speed: float = 7.0
@export var jump_velocity: float = 5.5
@export var mouse_sensitivity: float = 0.0022
@export var ground_acceleration: float = 10.0
@export var air_acceleration: float = 1.5
@export var friction: float = 6.0
@export var gravity: float = 22.0

# --- Weapons ---------------------------------------------------------------
const WEAPON_RAILGUN: int = 0
const WEAPON_ROCKET: int = 1

@export var railgun_damage: int = 45
@export var railgun_range: float = 120.0
@export var railgun_cooldown: float = 0.15
@export var rocket_cooldown: float = 0.8
@export var rocket_scene: PackedScene

var health: int = MAX_HEALTH
var current_weapon: int = WEAPON_RAILGUN
var _can_fire: bool = true
var _fire_cooldown: float = 0.0

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var muzzle: Marker3D = $Head/Camera3D/Muzzle
@onready var railgun_sound: AudioStreamPlayer3D = $Head/Camera3D/RailgunSound
@onready var rocket_sound: AudioStreamPlayer3D = $Head/Camera3D/RocketSound
@onready var hud: CanvasLayer = $HUD


func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	add_to_group("player")
	_update_hud()


func _physics_process(delta: float) -> void:
	_handle_gravity(delta)
	_handle_jump()
	_handle_movement(delta)
	move_and_slide()
	_tick_cooldown(delta)


func _input(event: InputEvent) -> void:
	# Mouse look is handled in _input so no GUI control can swallow the motion.
	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		var motion: InputEventMouseMotion = event
		rotate_y(-motion.relative.x * mouse_sensitivity)
		head.rotate_x(-motion.relative.y * mouse_sensitivity)
		head.rotation.x = clampf(head.rotation.x, deg_to_rad(-89.0), deg_to_rad(89.0))


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("fire"):
		_fire()
	elif event.is_action_pressed("weapon_1"):
		_select_weapon(WEAPON_RAILGUN)
	elif event.is_action_pressed("weapon_2"):
		_select_weapon(WEAPON_ROCKET)
	elif event.is_action_pressed("toggle_fullscreen"):
		_toggle_fullscreen()


# --- Movement --------------------------------------------------------------

func _handle_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta


func _handle_jump() -> void:
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_velocity


func _handle_movement(delta: float) -> void:
	var wish_dir: Vector3 = _wish_dir()
	if is_on_floor():
		_apply_friction(delta)
		_accelerate(wish_dir, ground_acceleration, delta)
	else:
		# Low air acceleration is what makes strafe-jumping gain speed.
		_accelerate(wish_dir, air_acceleration, delta)


func _wish_dir() -> Vector3:
	var input := Vector2.ZERO
	if Input.is_action_pressed("move_forward"):
		input.y -= 1.0
	if Input.is_action_pressed("move_back"):
		input.y += 1.0
	if Input.is_action_pressed("move_left"):
		input.x -= 1.0
	if Input.is_action_pressed("move_right"):
		input.x += 1.0
	if input == Vector2.ZERO:
		return Vector3.ZERO
	input = input.normalized()
	var basis: Basis = head.global_transform.basis
	var forward: Vector3 = -basis.z
	var right: Vector3 = basis.x
	return (forward * -input.y + right * input.x).normalized()


func _accelerate(wish_dir: Vector3, accel: float, delta: float) -> void:
	if wish_dir == Vector3.ZERO:
		return
	var current_speed: float = velocity.dot(wish_dir)
	var add_speed: float = move_speed - current_speed
	if add_speed <= 0.0:
		return
	var accel_speed: float = minf(accel * move_speed * delta, add_speed)
	velocity += wish_dir * accel_speed


func _apply_friction(delta: float) -> void:
	var speed: float = Vector2(velocity.x, velocity.z).length()
	if speed <= 0.0:
		return
	var drop: float = speed * friction * delta
	var new_speed: float = maxf(speed - drop, 0.0)
	var factor: float = new_speed / speed
	velocity.x *= factor
	velocity.z *= factor


# --- Weapons ---------------------------------------------------------------

func _tick_cooldown(delta: float) -> void:
	if _can_fire:
		return
	_fire_cooldown -= delta
	if _fire_cooldown <= 0.0:
		_can_fire = true


func _select_weapon(index: int) -> void:
	if current_weapon == index:
		return
	current_weapon = index
	_update_hud()


func _fire() -> void:
	if not _can_fire:
		return
	match current_weapon:
		WEAPON_RAILGUN:
			_fire_railgun()
		WEAPON_ROCKET:
			_fire_rocket()


func _fire_railgun() -> void:
	var origin: Vector3 = camera.global_position
	var direction: Vector3 = -camera.global_transform.basis.z
	var beam_end: Vector3 = origin + direction * railgun_range
	var query := PhysicsRayQueryParameters3D.create(origin, beam_end)
	query.exclude = [self]
	query.collide_with_bodies = true
	query.collide_with_areas = true
	query.collision_mask = 1 | 4 | 32
	var result: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if not result.is_empty():
		beam_end = result["position"]
		_apply_hit(result["collider"], railgun_damage)
		FX.spawn_impact(result["position"], result["normal"])
	# Tracer beam from the muzzle to the hit point (or max range).
	FX.spawn_beam(muzzle.global_position, beam_end, Color(0.5, 0.8, 1.0))
	FX.spawn_flash(muzzle.global_position, Color(0.6, 0.85, 1.0))
	railgun_sound.play()
	_start_cooldown(railgun_cooldown)


## Applies damage to a hit collider. Body-part hitboxes expose receive_hit()
## (head hitboxes kill instantly); anything else is searched for take_damage().
func _apply_hit(collider: Object, amount: int) -> void:
	if collider == null:
		return
	if collider.has_method("receive_hit"):
		collider.receive_hit(amount)
		return
	var target: Node = _find_damageable(collider)
	if target != null:
		target.take_damage(amount)


func _fire_rocket() -> void:
	if rocket_scene == null:
		return
	var rocket: Node3D = rocket_scene.instantiate()
	var direction: Vector3 = -camera.global_transform.basis.z
	_spawn_root().add_child(rocket)
	rocket.global_position = muzzle.global_position
	if rocket.has_method("setup"):
		rocket.setup(direction, self)
	FX.spawn_flash(muzzle.global_position, Color(1.0, 0.7, 0.3))
	rocket_sound.play()
	_start_cooldown(rocket_cooldown)


func _start_cooldown(time: float) -> void:
	_can_fire = false
	_fire_cooldown = time


func _toggle_fullscreen() -> void:
	var mode: DisplayServer.WindowMode = DisplayServer.window_get_mode()
	if mode == DisplayServer.WINDOW_MODE_FULLSCREEN or mode == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)


func _find_damageable(node: Node) -> Node:
	var current: Node = node
	while current != null:
		if current.has_method("take_damage"):
			return current
		current = current.get_parent()
	return null


## Where spawned projectiles and effects are attached. Prefers the current
## scene but falls back to the scene tree root so firing never fails.
func _spawn_root() -> Node:
	var scene: Node = get_tree().current_scene
	if scene == null:
		scene = get_tree().root
	return scene


# --- Health / HUD ----------------------------------------------------------

func take_damage(amount: int) -> void:
	health = maxi(health - amount, 0)
	_update_hud()
	if health == 0:
		_die()


func heal(amount: int) -> void:
	health = mini(health + amount, MAX_HEALTH)
	_update_hud()


func apply_explosion(center: Vector3, force: float, radius: float) -> void:
	var diff: Vector3 = global_position - center
	var distance: float = diff.length()
	if distance > radius:
		return
	var falloff: float = 1.0 - distance / radius
	var direction: Vector3 = diff.normalized()
	if direction == Vector3.ZERO:
		direction = Vector3.UP
	velocity += direction * force * falloff


func _die() -> void:
	Game.register_player_death()


## Called by the level manager after death: full reset back to spawn.
func respawn() -> void:
	health = MAX_HEALTH
	velocity = Vector3.ZERO
	global_position = Vector3(0.0, 2.0, 0.0)
	rotation = Vector3.ZERO
	head.rotation = Vector3.ZERO
	_update_hud()


func _update_hud() -> void:
	if hud == null:
		return
	if hud.has_method("set_health"):
		hud.set_health(health)
	if hud.has_method("set_weapon_name"):
		hud.set_weapon_name(_weapon_name())


func _weapon_name() -> String:
	return "Railgun" if current_weapon == WEAPON_RAILGUN else "Rocket Launcher"
