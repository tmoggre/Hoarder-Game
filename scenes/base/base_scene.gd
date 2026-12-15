class_name BaseScene
extends Node2D
## The player's base (docs/BUILD_GUIDE.md phase 6, step 1): its own scene (locked decision "Base").
## Storage chests, crafting stations, the base board and the gate to the overworld. Players
## respawn here after dying in the overworld. Built by tools/build_base.tscn.

const GROUP_GAME_SCENES: StringName = &"game_scenes"
const STARTING_MONEY_FLAG: String = "starting_money_given"

## Money for a brand new game (only once per save).
@export var starting_money: int = 100
## Camera limits of the base room, in pixels.
@export var bounds: Rect2i = Rect2i(0, 0, 512, 320)

@onready var entities: Node2D = $Entities
@onready var hud: Hud = $HUD
@onready var inventory_screen: InventoryScreen = $InventoryScreen


func _ready() -> void:
	add_to_group(GROUP_GAME_SCENES)
	Events.level_changed.emit(&"base")
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player == null:
			continue
		player.in_sublevel = false
		player.set_camera_limits(bounds)
		if hud.player == null:
			hud.bind_player(player)
			inventory_screen.bind_player(player)
	if not SaveManager.arrive():
		give_starting_money(starting_money)


## The first visit of a new game puts `amount` in the wallet.
static func give_starting_money(amount: int) -> void:
	if amount > 0 and not GameState.flags.has(STARTING_MONEY_FLAG):
		GameState.flags[STARTING_MONEY_FLAG] = true
		GameState.add_money(amount)
