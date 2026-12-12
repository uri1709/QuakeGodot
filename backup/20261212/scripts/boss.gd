extends Enemy
## Boss: faster, tougher and far more aggressive. Constantly orbits the player,
## swapping strafe direction to stay mobile. Headshots still kill instantly.

var _hud: Node = null


func _ready() -> void:
	super._ready()
	add_to_group("boss")
	_hud = get_tree().get_first_node_in_group("hud")
	_refresh_bar()


func _update_combat(delta: float) -> void:
	var to_player: Vector3 = _player.global_position - global_position
	var flat: Vector3 = Vector3(to_player.x, 0.0, to_player.z)
	var distance: float = flat.length()
	_face(flat, delta)
	_fire_timer -= delta

	if distance > 0.01:
		var toward: Vector3 = flat.normalized()
		var right: Vector3 = Vector3(-toward.z, 0.0, toward.x)
		var radial: float = 0.0
		if distance > preferred_distance + 2.0:
			radial = 1.0
		elif distance < preferred_distance - 2.0:
			radial = -1.0
		velocity.x = (toward.x * radial + right.x * _strafe_dir) * move_speed
		velocity.z = (toward.z * radial + right.z * _strafe_dir) * move_speed
	if randf() < 0.03:
		_strafe_dir = -_strafe_dir

	if distance <= attack_range and _fire_timer <= 0.0 and _has_line_of_sight():
		_shoot()
		_fire_timer = fire_cooldown


func take_damage(amount: int) -> void:
	super.take_damage(amount)
	_refresh_bar()


func _refresh_bar() -> void:
	if _hud != null and _hud.has_method("set_boss_health"):
		_hud.set_boss_health(health, max_health)


func _die() -> void:
	_alive = false
	set_physics_process(false)
	collision.set_deferred("disabled", true)
	FX.spawn_impact(global_position + Vector3(0.0, 2.0, 0.0), Vector3.UP, Color(1.0, 0.3, 0.6))
	if _hud != null and _hud.has_method("hide_boss"):
		_hud.hide_boss()
	Game.on_boss_killed()
	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(self, "scale", Vector3(0.1, 0.1, 0.1), 0.6)
	tween.tween_property(self, "rotation:y", rotation.y + TAU, 0.6)
	tween.chain().tween_callback(queue_free)
