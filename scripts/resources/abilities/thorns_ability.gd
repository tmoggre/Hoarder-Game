class_name ThornsAbility
extends AccessoryAbility
## Reflects part of the damage taken back at the attacker (also at shooters).

@export_range(0.0, 2.0) var reflect_fraction: float = 0.4
@export var knockback: float = 60.0


func on_damaged(amount: int, attacker: Node) -> void:
	if attacker == null or not is_instance_valid(attacker) or attacker == player:
		return
	var hurtbox: Hurtbox = Hurtbox.find_on(attacker)
	if hurtbox == null:
		return
	var attack: float = maxf(1.0, amount * reflect_fraction)
	var direction: Vector2 = Vector2.ZERO
	if attacker is Node2D:
		direction = ((attacker as Node2D).global_position - player.global_position).normalized()
	var dealt: int = hurtbox.receive(HitInfo.create(attack, knockback, player, direction))
	if dealt > 0:
		player.report_hit(attacker, dealt, hurtbox.health.is_dead())
