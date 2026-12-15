class_name EnemySpawner
extends Marker2D
## Spawns one enemy of `enemy_data` here, and a new one `respawn_delay` seconds after it dies.

const ENEMY_SCENE_PATH: String = "res://scenes/enemies/enemy.tscn"

signal spawned(enemy: Enemy)

@export var enemy_data: EnemyData
@export var respawn_delay: float = 6.0
@export var spawn_on_ready: bool = true

var enemy: Enemy
var _respawn_left: float = -1.0


func _ready() -> void:
	if spawn_on_ready:
		spawn.call_deferred()


func _physics_process(delta: float) -> void:
	if _respawn_left < 0.0:
		return
	_respawn_left -= delta
	if _respawn_left <= 0.0:
		_respawn_left = -1.0
		spawn()


func spawn() -> Enemy:
	if enemy_data == null:
		push_error("EnemySpawner %s has no enemy_data" % name)
		return null
	enemy = (load(ENEMY_SCENE_PATH) as PackedScene).instantiate()
	enemy.data = enemy_data
	add_child(enemy)
	enemy.killed.connect(func(_enemy: Enemy, _killer: Node) -> void: _respawn_left = respawn_delay)
	spawned.emit(enemy)
	return enemy
