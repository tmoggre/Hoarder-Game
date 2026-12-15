class_name WorldEventEffect
extends Resource
## One effect of a world event (docs/BUILD_GUIDE.md phase 7, step 6). Subclasses override apply().


## Applies the effect. `shops` is a Callable(shop_id: StringName) -> ShopState (or null).
func apply(_market: Market, _shops: Callable) -> void:
	pass


func describe() -> String:
	return ""
