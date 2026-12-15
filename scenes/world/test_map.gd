extends Node2D
## Test map. Binds the HUD and the inventory screen to the local player and sets camera limits to the map.

## Money put in an empty wallet when the map starts, so upgrades can be tried before shops exist
## (phase 5). Loading a save replaces it.
@export var starting_money: int = 2000

@onready var ground: TileMapLayer = $Ground
@onready var hud: Hud = $HUD
@onready var inventory_screen: InventoryScreen = $InventoryScreen


func _ready() -> void:
	if GameState.wallet == 0 and starting_money > 0:
		GameState.add_money(starting_money)
	var used: Rect2i = ground.get_used_rect()
	var tile_size: Vector2i = ground.tile_set.tile_size
	var bounds := Rect2i(used.position * tile_size, used.size * tile_size)
	for node: Node in get_tree().get_nodes_in_group(&"players"):
		var player: Player = node as Player
		if player == null:
			continue
		player.set_camera_limits(bounds)
		# Single local HUD for now; split-screen co-op will give each local player its own.
		if hud.player == null:
			hud.bind_player(player)
			inventory_screen.bind_player(player)
