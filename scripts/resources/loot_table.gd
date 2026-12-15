class_name LootTable
extends Resource
## Weighted drops. Each roll picks one entry by weight (or nothing, by `nothing_weight`);
## guaranteed entries always drop once per call to roll().

@export var id: StringName = &""
@export var entries: Array[LootEntry] = []
## Weight of dropping nothing on a roll.
@export var nothing_weight: float = 0.0
@export var guaranteed: Array[LootEntry] = []


func total_weight() -> float:
	var total: float = nothing_weight
	for entry: LootEntry in entries:
		total += maxf(entry.weight, 0.0)
	return total


## Picks one entry by weight. `roll` is uniform in 0..1. Returns null for "nothing".
func pick(roll: float) -> LootEntry:
	var total: float = total_weight()
	if total <= 0.0:
		return null
	var point: float = roll * total
	for entry: LootEntry in entries:
		var weight: float = maxf(entry.weight, 0.0)
		if point < weight:
			return entry
		point -= weight
	return null


## Rolls the table `rolls` times and adds the guaranteed drops. Stacks of the same item are merged.
func roll(rng: RandomNumberGenerator, rolls: int = 1) -> Array[ItemStack]:
	var counts: Dictionary[StringName, int] = {}
	for entry: LootEntry in guaranteed:
		_add(counts, entry, rng)
	for i: int in rolls:
		var entry: LootEntry = pick(rng.randf())
		if entry != null:
			_add(counts, entry, rng)
	var result: Array[ItemStack] = []
	for item_id: StringName in counts:
		if counts[item_id] > 0:
			result.append(ItemStack.new(item_id, counts[item_id]))
	return result


static func _add(counts: Dictionary[StringName, int], entry: LootEntry, rng: RandomNumberGenerator) -> void:
	var count: int = rng.randi_range(mini(entry.min_count, entry.max_count), maxi(entry.min_count, entry.max_count))
	counts[entry.item_id] = counts.get(entry.item_id, 0) + count
