class_name ReputationRules
extends Resource
## Tunable numbers for reputation (docs/BUILD_GUIDE.md phase 7, steps 2 to 4).
## Content: res://data/factions/reputation_rules.tres.

@export var min_value: float = -100.0
@export var max_value: float = 100.0

@export_group("Tiers")
## Below this is Hostile.
@export var hostile_below: float = -50.0
## Below this (and not Hostile) is Unfriendly.
@export var unfriendly_below: float = -10.0
## Above this is Friendly.
@export var friendly_above: float = 25.0
## Above this is Honored.
@export var honored_above: float = 70.0

@export_group("Prices")
## Buy price multiplier per tier. Hostile refuses trade, so it has none.
@export var unfriendly_multiplier: float = 1.3
@export var neutral_multiplier: float = 1.0
@export var friendly_multiplier: float = 0.9
@export var honored_multiplier: float = 0.8
## Buy price multiplier on monopoly items in the owning faction's shops.
@export var monopoly_markup: float = 1.5

@export_group("Changes")
## Reputation lost with a faction for killing one of its members.
@export var kill_penalty: float = 5.0
## Reputation lost with each ally of the killed member's faction.
@export var ally_kill_penalty: float = 2.0
## Reputation gained with each faction that counts the killed member's faction as an enemy.
@export var enemy_kill_bonus: float = 1.0
## Money traded (bought or sold) per reputation point with the shop's faction.
@export var trade_value_per_point: float = 100.0
## Most reputation one trade can give.
@export var trade_max_points: float = 3.0
