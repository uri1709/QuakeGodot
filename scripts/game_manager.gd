extends Node3D
## Level manager: spawns the 10 regular enemies, watches the kill count to spawn
## the boss, handles player death (restart the wave) and victory.

@export var enemy_scene: PackedScene
@export var boss_scene: PackedScene
@export var enemy_count: int = 10
@export var spawn_radius: float = 16.0

@onready var player: Node3D = $Player
@onready var hud: CanvasLayer = $Player/HUD
@onready var world_environment: WorldEnvironment = $WorldEnvironment
@onready var sun: DirectionalLight3D = $Sun

var _enemies: Array[Node] = []


func _ready() -> void:
	Game.reset()
	_configure_environment()
	Game.progress_changed.connect(_on_progress_changed)
	Game.boss_spawned.connect(_on_boss_spawned)
	Game.boss_defeated.connect(_on_boss_defeated)
	Game.player_died.connect(_on_player_died)
	_spawn_wave()


func _spawn_wave() -> void:
	_clear_enemies()
	var angle_step: float = TAU / float(enemy_count)
	for i in enemy_count:
		var angle: float = angle_step * float(i) + randf() * 0.3
		var pos: Vector3 = Vector3(cos(angle), 0.0, sin(angle)) * spawn_radius
		pos.y = 0.1
		_spawn_enemy(pos)
	Game.reset()


func _spawn_enemy(pos: Vector3) -> void:
	if enemy_scene == null:
		return
	var enemy: Node3D = enemy_scene.instantiate()
	add_child(enemy)
	enemy.global_position = pos
	_enemies.append(enemy)


func _clear_enemies() -> void:
	for enemy in _enemies:
		if is_instance_valid(enemy):
			enemy.queue_free()
	_enemies.clear()
	for node in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(node) and node.get_parent() == self:
			node.queue_free()


func _on_progress_changed(kills: int, goal: int) -> void:
	if hud.has_method("set_objective"):
		hud.set_objective("Enemies: %d / %d" % [kills, goal])


func _on_boss_spawned() -> void:
	if boss_scene == null:
		return
	var boss: Node3D = boss_scene.instantiate()
	add_child(boss)
	var angle: float = randf() * TAU
	boss.global_position = Vector3(cos(angle), 0.1, sin(angle)) * (spawn_radius + 4.0)
	if hud.has_method("show_boss"):
		hud.show_boss("BOSS")


func _on_boss_defeated() -> void:
	if hud.has_method("set_objective"):
		hud.set_objective("BOSS DEFEATED — YOU WIN! (F5 to restart)")
	if hud.has_method("hide_boss"):
		hud.hide_boss()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func _on_player_died() -> void:
	if hud.has_method("hide_boss"):
		hud.hide_boss()
	if player.has_method("respawn"):
		player.respawn()
	_spawn_wave()


## Applies the day or night look depending on Game.time_of_day.
func _configure_environment() -> void:
	if world_environment == null or world_environment.environment == null:
		return
	var env: Environment = world_environment.environment
	if Game.time_of_day == "day":
		env.background_mode = Environment.BG_SKY
		if env.sky != null and env.sky.sky_material is ProceduralSkyMaterial:
			var sky_mat: ProceduralSkyMaterial = env.sky.sky_material
			sky_mat.sky_top_color = Color(0.28, 0.5, 0.9)
			sky_mat.sky_horizon_color = Color(0.75, 0.85, 0.95)
			sky_mat.ground_bottom_color = Color(0.4, 0.42, 0.45)
			sky_mat.ground_horizon_color = Color(0.7, 0.7, 0.7)
		env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		env.ambient_light_energy = 1.0
		sun.light_energy = 1.4
		sun.light_color = Color(1.0, 0.97, 0.9)
	else:
		env.background_mode = Environment.BG_SKY
		if env.sky != null and env.sky.sky_material is ProceduralSkyMaterial:
			var sky_mat: ProceduralSkyMaterial = env.sky.sky_material
			sky_mat.sky_top_color = Color(0.15, 0.18, 0.28)
			sky_mat.sky_horizon_color = Color(0.35, 0.35, 0.4)
			sky_mat.ground_bottom_color = Color(0.08, 0.08, 0.1)
			sky_mat.ground_horizon_color = Color(0.2, 0.2, 0.22)
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(0.5, 0.55, 0.75)
		env.ambient_light_energy = 0.35
		sun.light_energy = 0.25
		sun.light_color = Color(0.7, 0.75, 1.0)
