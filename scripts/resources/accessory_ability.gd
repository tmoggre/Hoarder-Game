class_name AccessoryAbility
extends Resource
## Optional behavior of an equipped item (ItemData.ability). The player keeps its own copy per
## equipped item and calls the hooks below. Override the ones you need; numbers are @exports so
## each item's .tres can tune them.

## The player wearing the item. Set by Player when it equips the item.
var player: Player


func on_equip() -> void:
	pass


func on_unequip() -> void:
	pass


## The player's attack dealt `damage` to `target` (the target's actor node).
func on_hit(_target: Node, _damage: int) -> void:
	pass


## The player's attack killed `target`.
func on_kill(_target: Node) -> void:
	pass


func on_dash() -> void:
	pass


## The player took `amount` damage from `attacker` (may be null).
func on_damaged(_amount: int, _attacker: Node) -> void:
	pass


func on_enter_water() -> void:
	pass


func on_tick(_delta: float) -> void:
	pass
