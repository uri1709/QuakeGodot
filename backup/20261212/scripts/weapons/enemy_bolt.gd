extends Area3D
## Enemy energy bolt. Flies straight and damages the player on contact.

@export var speed: float = 32.0
@export var lifetime: float = 3.0
@export var damage: int = 12

var direction: Vector3 = Vector3.FORWARD


func setup(new_direction: Vector3) -> void:
	direction = new_direction.normalized()


func set_damage(value: int) -> void:
	damage = value


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	get_tree().create_timer(lifetime).timeout.connect(_expire)


func _physics_process(delta: float) -> void:
	global_position += direction * speed * delta


func _on_body_entered(body: Node3D) -> void:
	if body.has_method("take_damage"):
		body.take_damage(damage)
	FX.spawn_impact(global_position, -direction, Color(1.0, 0.4, 0.2))
	queue_free()


func _expire() -> void:
	queue_free()
