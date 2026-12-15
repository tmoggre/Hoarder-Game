extends Node
## Per-save game state: wallet, play time, current save slot and flags.

@export var default_slot: int = 1

## The save's money. `wallet` reads and writes its amount.
var money: Wallet = Wallet.new()
var wallet: int:
	get:
		return money.amount
	set(value):
		money.set_amount(value)
var play_time: float = 0.0
var current_slot: int = 1
var flags: Dictionary = {}
## Identifies this save on the leaderboard (each save slot submits separately).
var save_id: String = ""
@export var default_player_name: String = "Hoarder"
var player_name: String = ""


func _ready() -> void:
	# Play time only counts while the game is not paused.
	process_mode = Node.PROCESS_MODE_PAUSABLE
	current_slot = default_slot
	player_name = default_player_name
	save_id = new_save_id()
	money.changed.connect(Events.wallet_changed.emit)


func _process(delta: float) -> void:
	play_time += delta


func add_money(amount: int) -> void:
	money.add(amount)


## Takes money from the wallet. Returns false and takes nothing if there is not enough.
func spend_money(amount: int) -> bool:
	return money.spend(amount)


func reset() -> void:
	wallet = 0
	play_time = 0.0
	flags = {}
	save_id = new_save_id()
	player_name = default_player_name


static func new_save_id() -> String:
	var bytes := PackedByteArray()
	for i: int in 8:
		bytes.append(randi() % 256)
	return bytes.hex_encode()


func to_save_dict() -> Dictionary:
	return {"wallet": wallet, "play_time": play_time, "flags": flags.duplicate(true), "save_id": save_id, "player_name": player_name}


func load_save_dict(data: Dictionary) -> void:
	wallet = int(data.get("wallet", 0))
	play_time = float(data.get("play_time", 0.0))
	flags = (data.get("flags", {}) as Dictionary).duplicate(true)
	# Saves from before phase 6 have no id yet: they get a new one.
	save_id = str(data.get("save_id", "")) if str(data.get("save_id", "")) != "" else new_save_id()
	player_name = str(data.get("player_name", default_player_name))
