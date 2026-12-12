extends Area3D
## Damageable body-part hitbox. Forwards hits to the owning enemy. A head hitbox
## (is_head = true) kills instantly.

var target_enemy: Node = null
var is_head: bool = false


func receive_hit(amount: int) -> void:
	if target_enemy == null or not is_instance_valid(target_enemy):
		return
	if is_head:
		target_enemy.headshot()
	else:
		target_enemy.take_damage(amount)
