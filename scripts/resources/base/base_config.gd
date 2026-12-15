class_name BaseConfig
extends Resource
## What a new base starts with, before upgrades. res://data/base/base_config.tres.

@export var start_containers: int = 1
@export var start_slots_per_container: int = 18
## Stations usable without an upgrade.
@export var start_stations: Array[StringName] = []
## Containers placed in the base scene; upgrades cannot add more than this.
@export var max_containers: int = 4
