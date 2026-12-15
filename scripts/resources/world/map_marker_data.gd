class_name MapMarkerData
extends Resource
## A point of interest on the world map. Markers live in the world's WorldMapData so the map can
## show places in chunks that are not loaded.

enum Kind { TOWN, SHOP, NPC, WHIRLPOOL, ENEMY_AREA, ACTIVITY, DELIVERY }

@export var id: StringName = &""
@export var kind: Kind = Kind.NPC
@export var label: String = ""
## World position in pixels.
@export var position: Vector2 = Vector2.ZERO
## The shop id, NPC id or activity id the marker stands for.
@export var ref_id: StringName = &""
## ENEMY_AREA: the EnemyData ids found there (kill quest targets).
@export var enemy_ids: Array[StringName] = []


static func create(p_id: StringName, p_kind: Kind, p_label: String, p_position: Vector2, p_ref_id: StringName = &"") -> MapMarkerData:
	var marker := MapMarkerData.new()
	marker.id = p_id
	marker.kind = p_kind
	marker.label = p_label
	marker.position = p_position
	marker.ref_id = p_ref_id
	return marker
