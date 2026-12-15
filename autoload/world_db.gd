extends Node
## Loads every NpcData from res://data/npcs/ and every ActivityData from res://data/activities/.

const NPCS_PATH: String = "res://data/npcs"
const ACTIVITIES_PATH: String = "res://data/activities"

var npcs := ResourceCatalog.new("WorldDB npcs")
var activities := ResourceCatalog.new("WorldDB activities")


func _init() -> void:
	npcs.load_folder(NPCS_PATH, NpcData)
	activities.load_folder(ACTIVITIES_PATH, ActivityData)


func get_npc(npc_id: StringName) -> NpcData:
	return npcs.get_entry(npc_id) as NpcData


func get_activity(activity_id: StringName) -> ActivityData:
	return activities.get_entry(activity_id) as ActivityData
