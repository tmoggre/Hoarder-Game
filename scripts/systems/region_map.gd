class_name RegionMap
extends RefCounted
## Finds the RegionData at a world position. Where regions overlap, the smallest one wins.

var regions: Array[RegionData] = []
var tile_size: int = 16


func _init(p_regions: Array[RegionData] = [], p_tile_size: int = 16) -> void:
	regions = p_regions.duplicate()
	tile_size = p_tile_size
	regions.sort_custom(func(a: RegionData, b: RegionData) -> bool: return a.rect_tiles.get_area() < b.rect_tiles.get_area())


func region_at_tile(tile: Vector2i) -> RegionData:
	for region: RegionData in regions:
		if region.contains_tile(tile):
			return region
	return null


## Every region containing the tile, smallest first.
func regions_at_tile(tile: Vector2i) -> Array[RegionData]:
	var result: Array[RegionData] = []
	for region: RegionData in regions:
		if region.contains_tile(tile):
			result.append(region)
	return result


func regions_at(world_position: Vector2) -> Array[RegionData]:
	return regions_at_tile(Vector2i((world_position / float(tile_size)).floor()))


func region_at(world_position: Vector2) -> RegionData:
	return region_at_tile(Vector2i((world_position / float(tile_size)).floor()))


static func load_folder(path: String, p_tile_size: int = 16) -> RegionMap:
	var catalog := ResourceCatalog.new("RegionMap")
	catalog.load_folder(path, RegionData)
	var list: Array[RegionData] = []
	for resource: Resource in catalog.entries():
		list.append(resource as RegionData)
	return RegionMap.new(list, p_tile_size)
