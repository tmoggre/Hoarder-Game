class_name DialogueData
extends Resource
## What an NPC says when you talk to them: pages shown one after another, then the NPC's options
## (quests, shop, activity, goodbye).

@export var id: StringName = &""
@export_multiline var pages: Array[String] = []
