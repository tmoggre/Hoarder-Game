class_name WorldMapData
extends Resource
## The map of a world: an overview image (1 pixel per tile) and its points of interest.
## Built by tools/build_overworld.gd.

@export var id: StringName = &""
@export var size_pixels: Vector2 = Vector2.ZERO
@export var texture: Texture2D
@export var markers: Array[MapMarkerData] = []


func marker(marker_id: StringName) -> MapMarkerData:
	for entry: MapMarkerData in markers:
		if entry.id == marker_id:
			return entry
	return null


func markers_of(kind: MapMarkerData.Kind) -> Array[MapMarkerData]:
	var result: Array[MapMarkerData] = []
	for entry: MapMarkerData in markers:
		if entry.kind == kind:
			result.append(entry)
	return result
