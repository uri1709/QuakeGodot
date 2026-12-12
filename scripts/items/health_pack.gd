extends Area3D
## Pick-up health pack. Spins slowly, heals a hurt player, then hides and
## respawns after a delay.

@export var heal_amount: int = 25
@export var respawn_time: float = 10.0
@export var spin_speed: float = 2.0

@onready var mesh: MeshInstance3D = $MeshInstance3D

var _available: bool = true


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	mesh.rotate_y(spin_speed * delta)


func _on_body_entered(body: Node3D) -> void:
	if not _available:
		return
	if not body.has_method("heal"):
		return
	var current_health = body.get("health")
	if current_health == null or int(current_health) >= 100:
		return
	body.heal(heal_amount)
	_pickup()


func _pickup() -> void:
	_available = false
	visible = false
	set_deferred("monitoring", false)
	await get_tree().create_timer(respawn_time).timeout
	_available = true
	visible = true
	set_deferred("monitoring", true)
