class_name WeaponData
extends Resource
## Attack data of a weapon item (ItemData.weapon). The item's category says whether it is
## melee or ranged. While held, `damage` is added to the player's `melee_damage` or
## `ranged_damage` stat with source `held`, so accessories and upgrades scale it.

@export var damage: float = 5.0
## Seconds between attacks, divided by the `attack_speed` stat.
@export var cooldown: float = 0.5
@export var knockback: float = 100.0

@export_group("Melee")
@export var arc_degrees: float = 100.0
## Radius of the swing in pixels, from the player's center.
@export var reach: float = 22.0
## Seconds the swing's hitbox stays active. Each enemy is hit at most once per swing.
@export var active_time: float = 0.12

@export_group("Ranged")
@export var projectile_speed: float = 250.0
## Pixels a projectile flies before it disappears.
@export var max_range: float = 200.0
## How many extra enemies a projectile passes through.
@export var pierce: int = 0
## Ammo taken from the ammo slots per shot. Empty means no ammo needed.
@export var ammo_id: StringName = &""
