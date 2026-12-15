class_name CollisionLayers
extends RefCounted
## Bit values of the named physics layers (docs/BUILD_GUIDE.md section 4.4).

const WORLD: int = 1 << 0
const PLAYER: int = 1 << 1
const ENEMY: int = 1 << 2
const PLAYER_HURTBOX: int = 1 << 3
const ENEMY_HURTBOX: int = 1 << 4
const PLAYER_HITBOX: int = 1 << 5
const ENEMY_HITBOX: int = 1 << 6
const PICKUP: int = 1 << 7
const INTERACTABLE: int = 1 << 8
const WATER: int = 1 << 9
