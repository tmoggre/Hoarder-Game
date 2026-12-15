class_name EnemyData
extends Resource
## One enemy type at one tier. Content lives in res://data/enemies/*.tres.

enum Behavior { MELEE, RANGED }

@export var id: StringName = &""
@export var display_name: String = ""
@export var behavior: Behavior = Behavior.MELEE
@export var tier: int = 1
## The FactionData this enemy belongs to. Kills change reputation with it, its allies and its
## enemies, and members of a faction attack on sight only where the player is Hostile with it.
@export var faction_id: StringName = &""

@export_group("Combat")
@export var max_hp: int = 30
## Attack value of the enemy's hits, before the player's defense.
@export var damage: float = 8.0
@export var defense: float = 0.0
@export var knockback: float = 120.0
## 0 takes full knockback and is staggered by hits; at `stagger_immunity` or more it never staggers.
@export_range(0.0, 1.0) var knockback_resistance: float = 0.0
@export var stagger_immunity: float = 0.75

@export_group("Movement")
@export var speed: float = 45.0
@export var detection_range: float = 110.0
## Distance from the target at which the enemy starts an attack.
@export var attack_range: float = 18.0
## The enemy gives up the chase this far from its home point.
@export var leash_range: float = 220.0
@export var wander_radius: float = 32.0

@export_group("Attack")
@export var attack_cooldown: float = 1.2
## Seconds the enemy stands still and flashes before the attack lands. Dash through it.
@export var attack_windup: float = 0.35
## Seconds the melee hitbox stays active.
@export var attack_active_time: float = 0.15
@export var attack_recovery: float = 0.3
## Radius of the melee hitbox.
@export var attack_radius: float = 10.0
@export var projectile_speed: float = 140.0
@export var projectile_range: float = 180.0

@export_group("Loot")
@export var loot_table: LootTable
@export var loot_rolls: int = 1

@export_group("Look")
@export var texture: Texture2D
@export var hframes: int = 2
@export var tint: Color = Color.WHITE
@export var sprite_scale: float = 1.0
@export var body_radius: float = 5.0


func is_ranged() -> bool:
	return behavior == Behavior.RANGED
