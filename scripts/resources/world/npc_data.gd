class_name NpcData
extends Resource
## An NPC. Content lives in res://data/npcs/*.tres. The quests an NPC gives are the QuestData
## whose giver_npc_id is this id; `shop_id` and `activity_id` add a shop and an activity to the talk menu.

@export var id: StringName = &""
@export var display_name: String = ""
@export var dialogue: DialogueData
@export var shop_id: StringName = &""
@export var activity_id: StringName = &""
@export var tint: Color = Color.WHITE
## The FactionData this NPC belongs to (phase 7).
@export var faction_id: StringName = &""
