class_name FactionsPanel
extends ScrollContainer
## The Factions tab of the inventory screen (docs/BUILD_GUIDE.md phase 7, step 3): every faction
## with the player's reputation (-100 to 100), tier, price multiplier and a bar.

var list: VBoxContainer


func _init() -> void:
	name = "Factions"
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override(&"separation", 2)
	add_child(list)


func _ready() -> void:
	if not FactionManager.changed.is_connected(refresh):
		FactionManager.changed.connect(refresh)
	refresh()


func refresh() -> void:
	for child: Node in list.get_children():
		list.remove_child(child)
		child.queue_free()
	var book: FactionBook = FactionManager.book
	for faction: FactionData in book.factions():
		var tier: Reputation.Tier = book.tier_of(faction.id)
		var row := HBoxContainer.new()
		row.add_theme_constant_override(&"separation", 4)
		var name_label: Label = MenuScreen.make_label(faction.display_name, faction.color)
		name_label.custom_minimum_size = Vector2(110, 0)
		row.add_child(name_label)
		var bar := ReputationBar.new()
		bar.value = book.value_of(faction.id)
		bar.rules = book.rules
		bar.custom_minimum_size = Vector2(80, 8)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(bar)
		row.add_child(MenuScreen.make_label(describe_tier(book, faction.id), Reputation.tier_color(tier)))
		list.add_child(row)
		if faction.description != "":
			var info: Label = MenuScreen.make_label("  " + faction.description, Color("9a9ab0"))
			info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			list.add_child(info)


## "Friendly 30, prices x0.90", "Hostile -80, no trade, attacks on sight".
static func describe_tier(book: FactionBook, faction_id: StringName) -> String:
	var tier: Reputation.Tier = book.tier_of(faction_id)
	var text: String = "%s %d" % [Reputation.tier_name(tier), roundi(book.value_of(faction_id))]
	var faction: FactionData = book.get_faction(faction_id)
	if tier == Reputation.Tier.HOSTILE:
		text += ", attacks on sight"
		if faction != null and not faction.shops.is_empty():
			text += ", no trade"
	elif faction != null and not faction.shops.is_empty():
		text += ", prices x%.2f" % Reputation.price_multiplier(tier, book.rules)
	if faction != null and faction.locked_reputation:
		text += " (fixed)"
	return text


## A bar from -100 to 100 with tick marks at the tier thresholds.
class ReputationBar:
	extends Control
	var value: float = 0.0
	var rules: ReputationRules

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.1, 0.1, 0.16))
		var span: float = rules.max_value - rules.min_value
		var mid: float = size.x * (0.0 - rules.min_value) / span
		var at: float = size.x * (value - rules.min_value) / span
		var color: Color = Reputation.tier_color(Reputation.tier_for(value, rules))
		draw_rect(Rect2(minf(mid, at), 1, absf(at - mid), size.y - 2), color)
		for threshold: float in [rules.hostile_below, rules.unfriendly_below, rules.friendly_above, rules.honored_above]:
			var x: float = size.x * (threshold - rules.min_value) / span
			draw_line(Vector2(x, 0), Vector2(x, size.y), Color(1, 1, 1, 0.35))
		draw_rect(Rect2(Vector2.ZERO, size), Color("5a5a7a"), false, 1.0)
