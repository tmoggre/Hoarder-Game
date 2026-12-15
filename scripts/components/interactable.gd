class_name Interactable
extends Area2D
## Something a player can use with `interact` when standing next to it (layer `interactable`).
## Players find these with their InteractArea and call interact() with themselves.


func interact(_player: Player) -> void:
	pass


## Short text for a prompt, for example "Recover items".
func prompt() -> String:
	return ""


## False hides it from players (for example an opened chest).
func is_available() -> bool:
	return true
