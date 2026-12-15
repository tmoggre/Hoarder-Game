class_name Reputation
extends RefCounted
## Reputation tiers and their effects (docs/BUILD_GUIDE.md phase 7, steps 2 and 3).
## Hostile (< -50), Unfriendly (< -10), Neutral, Friendly (> 25), Honored (> 70); the numbers
## come from ReputationRules.

enum Tier { HOSTILE, UNFRIENDLY, NEUTRAL, FRIENDLY, HONORED }

const TIER_NAMES: Array[String] = ["Hostile", "Unfriendly", "Neutral", "Friendly", "Honored"]
const TIER_COLORS: Array[Color] = [Color("e05a5a"), Color("e0a05a"), Color("c9ccd6"), Color("8fd88f"), Color("f2c23d")]


static func tier_for(value: float, rules: ReputationRules) -> Tier:
	if value < rules.hostile_below:
		return Tier.HOSTILE
	if value < rules.unfriendly_below:
		return Tier.UNFRIENDLY
	if value > rules.honored_above:
		return Tier.HONORED
	if value > rules.friendly_above:
		return Tier.FRIENDLY
	return Tier.NEUTRAL


## Buy price multiplier for a tier. Hostile returns 0 (no trade).
static func price_multiplier(tier: Tier, rules: ReputationRules) -> float:
	match tier:
		Tier.UNFRIENDLY:
			return rules.unfriendly_multiplier
		Tier.NEUTRAL:
			return rules.neutral_multiplier
		Tier.FRIENDLY:
			return rules.friendly_multiplier
		Tier.HONORED:
			return rules.honored_multiplier
	return 0.0


static func can_trade(tier: Tier) -> bool:
	return tier != Tier.HOSTILE


static func tier_name(tier: int) -> String:
	return TIER_NAMES[clampi(tier, 0, TIER_NAMES.size() - 1)]


static func tier_color(tier: int) -> Color:
	return TIER_COLORS[clampi(tier, 0, TIER_COLORS.size() - 1)]
