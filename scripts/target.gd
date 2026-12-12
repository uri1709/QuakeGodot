extends StaticBody3D
## Training dummy / mannequin. Takes damage from the railgun and explosions.
## On death it tips over, sinks into the floor and respawns after a delay.

@export var max_health: int = 100
@export var respawn_time: float = 4.0

var health: int = 100
var _alive: bool = true

@onready var mesh: MeshInstance3D = $MeshInstance3D
@onready var collision: CollisionShape3D = $CollisionShape3D

var _base_color: Color = Color.WHITE
var _start_transform: Transform3D


func _ready() -> void:
	health = max_health
	add_to_group("targets")
	_start_transform = transform
	if mesh.material_override is StandardMaterial3D:
		_base_color = mesh.material_override.albedo_color


func take_damage(amount: int) -> void:
	if not _alive:
		return
	health = maxi(health - amount, 0)
	_flash()
	if health == 0:
		_die()


func _flash() -> void:
	if not mesh.material_override is StandardMaterial3D:
		return
	var material: StandardMaterial3D = mesh.material_override
	material.albedo_color = Color(1.0, 0.2, 0.2)
	var tween: Tween = create_tween()
	tween.tween_property(material, "albedo_color", _base_color, 0.3)


func _die() -> void:
	_alive = false
	# Stop being a valid target while dead.
	collision.set_deferred("disabled", true)
	# Tip over and sink into the floor.
	var fall: Transform3D = _start_transform
	fall.basis = _start_transform.basis.rotated(Vector3.FORWARD, deg_to_rad(90.0))
	var tween: Tween = create_tween()
	tween.tween_property(self, "transform:basis", fall.basis, 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_BOUNCE)
	tween.tween_property(self, "transform:origin:y", _start_transform.origin.y - 2.5, 0.6).set_ease(Tween.EASE_IN)
	await tween.finished
	visible = false
	await get_tree().create_timer(respawn_time).timeout
	_respawn()


func _respawn() -> void:
	transform = _start_transform
	health = max_health
	visible = true
	collision.set_deferred("disabled", false)
	_alive = true
	if mesh.material_override is StandardMaterial3D:
		var material: StandardMaterial3D = mesh.material_override
		material.albedo_color = _base_color
