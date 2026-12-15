class_name DiscoveryMap
extends RefCounted
## Which parts of the map a player has seen, in cells of `cell_pixels` world pixels.
## The map and minimap draw undiscovered cells as fog.

signal changed

var size: Vector2i
var cell_pixels: float
var _cells: PackedByteArray


func _init(p_size: Vector2i, p_cell_pixels: float) -> void:
	size = p_size
	cell_pixels = p_cell_pixels
	_cells.resize(size.x * size.y)
	_cells.fill(0)


func cell_of(world_position: Vector2) -> Vector2i:
	return Vector2i(floori(world_position.x / cell_pixels), floori(world_position.y / cell_pixels))


func is_discovered(cell: Vector2i) -> bool:
	if cell.x < 0 or cell.y < 0 or cell.x >= size.x or cell.y >= size.y:
		return false
	return _cells[cell.y * size.x + cell.x] != 0


func discovered_count() -> int:
	return _cells.count(1)


## Marks every cell whose center is within `radius` pixels of a world position. Returns true if any was new.
func reveal(world_position: Vector2, radius: float) -> bool:
	var center: Vector2i = cell_of(world_position)
	var reach: int = ceili(radius / cell_pixels)
	var any: bool = false
	for y: int in range(maxi(0, center.y - reach), mini(size.y, center.y + reach + 1)):
		for x: int in range(maxi(0, center.x - reach), mini(size.x, center.x + reach + 1)):
			var cell_center := Vector2((x + 0.5) * cell_pixels, (y + 0.5) * cell_pixels)
			if cell_center.distance_to(world_position) <= radius and _cells[y * size.x + x] == 0:
				_cells[y * size.x + x] = 1
				any = true
	if any:
		changed.emit()
	return any


## An image with one pixel per cell: transparent where discovered, `fog` elsewhere.
func fog_image(fog: Color) -> Image:
	var image := Image.create(maxi(1, size.x), maxi(1, size.y), false, Image.FORMAT_RGBA8)
	for y: int in size.y:
		for x: int in size.x:
			image.set_pixel(x, y, Color(0, 0, 0, 0) if _cells[y * size.x + x] != 0 else fog)
	return image


func to_save_dict() -> Dictionary:
	return {"size": [size.x, size.y], "cells": Marshalls.raw_to_base64(_cells.compress(FileAccess.COMPRESSION_DEFLATE)), "raw_size": _cells.size()}


## Ignores saves made for a map of another size.
func load_save_dict(data: Dictionary) -> void:
	var saved_size: Array = data.get("size", [])
	if saved_size.size() != 2 or Vector2i(int(saved_size[0]), int(saved_size[1])) != size:
		return
	var raw: PackedByteArray = Marshalls.base64_to_raw(str(data.get("cells", "")))
	var cells: PackedByteArray = raw.decompress(int(data.get("raw_size", 0)), FileAccess.COMPRESSION_DEFLATE)
	if cells.size() == _cells.size():
		_cells = cells
		changed.emit()
