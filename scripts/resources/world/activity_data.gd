class_name ActivityData
extends Resource
## A minigame or side activity (docs/BUILD_GUIDE.md phase 5, step 9). Content lives in
## res://data/activities/*.tres; subclasses hold each minigame's settings.

@export var id: StringName = &""
@export var display_name: String = ""
@export_multiline var description: String = ""
## The Minigame scene that runs it.
@export_file("*.tscn") var scene_path: String = ""
## In-game hours before the activity can be played again (0: right away).
@export var cooldown_hours: int = 0
