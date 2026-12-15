class_name FactionData
extends Resource
## A faction (docs/BUILD_GUIDE.md phase 7, step 1). Content lives in res://data/factions/*.tres.
## Regions and shops are listed here; NPCs and enemies name their faction in their own data
## (NpcData.faction_id, EnemyData.faction_id).

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
## RegionData ids this faction controls (its territory). Empty means it roams everywhere.
@export var regions: Array[StringName] = []
## ShopData ids this faction runs.
@export var shops: Array[StringName] = []
## Killing an ally's members also costs a little reputation with this faction.
@export var allies: Array[StringName] = []
## Killing these factions' members raises reputation with this faction.
@export var enemies: Array[StringName] = []
## Items only this faction's shops stock, at a markup (ReputationRules.monopoly_markup).
@export var monopoly_items: Array[StringName] = []
@export_range(-100.0, 100.0) var starting_reputation: float = 0.0
## Reputation never changes (wild animals, sea creatures).
@export var locked_reputation: bool = false
@export var color: Color = Color.WHITE
