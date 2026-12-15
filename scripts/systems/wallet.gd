class_name Wallet
extends RefCounted
## Money held by a save (the GameState autoload owns the game's wallet). Never goes below 0.

signal changed(amount: int)

var amount: int = 0


func _init(p_amount: int = 0) -> void:
	amount = maxi(0, p_amount)


func can_afford(cost: int) -> bool:
	return cost <= amount


func add(value: int) -> void:
	if value == 0:
		return
	amount = maxi(0, amount + value)
	changed.emit(amount)


## Takes money. Returns false and takes nothing if there is not enough.
func spend(cost: int) -> bool:
	if cost < 0 or cost > amount:
		return false
	if cost > 0:
		amount -= cost
		changed.emit(amount)
	return true


func set_amount(value: int) -> void:
	amount = maxi(0, value)
	changed.emit(amount)
