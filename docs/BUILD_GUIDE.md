# Hoarder game build guide

A step-by-step guide for building the hoarder game in Godot 4, one phase per work session. It is written to be followed by Claude (or any developer) without other context. Copy it into the game repository as `docs/BUILD_GUIDE.md`, and copy the "Rules for every session" section into the repository's `CLAUDE.md`.

The game: a 2D pixel art top-down hoarder game. Leave your base, explore one big open world, collect and craft as much as you can, and climb a global net worth leaderboard.

---

## 1. How to use this guide

1. Work on exactly one phase per session (one branch, one pull request). Large phases may be split into the numbered steps listed in that phase.
2. Before starting, read: section 2 (locked decisions), section 3 (rules), section 4 (project setup), section 5 (architecture), and the phase you are working on. Read the progress log in `docs/PROGRESS.md` to see what is already built.
3. Do the steps in order. Each step lists the files it creates or changes.
4. A phase is done only when every acceptance check in that phase passes. Automated checks must pass in CI. Manual checks are listed in the pull request for the owner to try.
5. At the end of the phase, update `docs/PROGRESS.md`: what was built, what deviates from this guide and why, and known issues.
6. If a step conflicts with a locked decision, the locked decision wins. If something is unclear and not covered here, pick the simplest option that keeps later phases possible, and note it in the pull request.

---

## 2. Locked decisions

These were decided by the owner. Do not change them without asking.

| Topic | Decision |
| --- | --- |
| Engine | Godot 4 (latest stable 4.x), GDScript with static typing |
| Multiplayer | Single player first, co-op later. Never assume there is exactly one player in game logic |
| Economy | Separate economy per save file |
| Death | Respawn at base. Carried items drop where you died; weapons, armor and accessories are kept. Base storage and wallet are safe |
| Dropped items | Retrievable for 5 minutes (real play time), then they disappear. Map marker and HUD countdown |
| Stamina | Used by sprinting only. Max stamina is upgradeable. Swimming is free |
| Dash | No stamina cost, 4 second cooldown, invincibility frames |
| Upgrade costs | Per level: money, materials, or both |
| Controls | Keyboard and mouse plus controller from the start, for gameplay and every menu |
| Pixel scale | 16x16 tiles, 640x360 base viewport, integer scaling |
| Weapons | Non-stackable items. The item selected on the hotbar is used to attack. No weapon slots in the character screen |
| Attack aiming | All attacks, melee and ranged, aim at the mouse cursor (direction from the player to the cursor's world position). On a controller they aim with the right stick, falling back to the facing direction when the stick is centered |
| Ammo | 5 dedicated ammo slots next to the inventory, stack size 5000 |
| Stack sizes | 99 for normal items, 5000 for ammo, 1 for weapons, armor and accessories |
| Equipment slots | Helmet, chest, legs, boots, and 4 accessory slots |
| Buildings | Entered seamlessly in the open world, no scene change |
| Base | Its own scene. Leaving it loads the open world |
| Whirlpools | Lead to separate underwater levels (scene change is fine) |
| Net worth | Value of items in base storage and inventory plus wallet |

---

## 3. Rules for every session

Put this section in the repository's `CLAUDE.md`.

### Code style

- GDScript only, with static types everywhere: `var speed: float = 80.0`, `func take_damage(amount: int) -> void:`.
- One `class_name` per script that other scripts reference. File names in `snake_case`, class names in `PascalCase`.
- Tunable numbers are `@export` variables or live in a `Resource`, never inline magic numbers.
- Systems talk through signals and the `Events` bus, not through `get_node("../../..")` paths. A node may reference its own children directly.
- Gameplay logic that can be tested without a scene (inventory, crafting, stats, economy, quests, saves) lives in plain classes extending `RefCounted` or `Resource`, so it can be unit tested.
- Every input goes through the Input Map action names in section 4.3. Never check raw keys or joypad buttons in game code.
- No code may assume a single player. Use the `players` group (`get_tree().get_nodes_in_group("players")`) and pass the acting player as an argument.

### Content

- All content (items, recipes, enemies, upgrades, quests, shops, factions) is data in `.tres` resources under `res://data/`. Adding content must not require code changes.
- Every item has a unique, stable string `id` (for example `iron_ore`). Save files store ids, never resource paths.

### Testing and CI

- Unit tests use GUT (Godot Unit Test) in `res://tests/`. Every testable system gets tests in the same pull request.
- CI (GitHub Actions) runs on every pull request: import the project headless, then run all GUT tests headless. A failing test blocks the merge.
- Never skip, disable or delete a test to make CI pass.

### Git

- One branch per phase step, named `phase-N/short-description`. Small, focused commits.
- Pull request description lists: what was built, acceptance checks with their status, and manual checks for the owner.

---

## 4. Project setup (do this at the start of phase 1)

### 4.1 Project settings

| Setting | Value |
| --- | --- |
| `display/window/size/viewport_width` x `viewport_height` | 640 x 360 |
| `display/window/size/window_width_override` x `window_height_override` | 1280 x 720 |
| `display/window/stretch/mode` | `viewport` |
| `display/window/stretch/scale_mode` | `integer` |
| `rendering/textures/canvas_textures/default_texture_filter` | `Nearest` |
| `rendering/2d/snap/snap_2d_transforms_to_pixel` | on |
| `physics/2d/default_gravity` | 0 (top-down) |

### 4.2 Folder layout

```
res://
  autoload/          # singletons (section 5.1)
  data/              # .tres content
    items/  recipes/  enemies/  upgrades/  quests/  shops/  factions/  loot_tables/
  scenes/
    player/  enemies/  items/  projectiles/  world/  base/  ui/  npc/  minigames/
  scripts/
    components/      # Health, Hitbox, Hurtbox, Stats, StateMachine, ...
    systems/         # Inventory, Crafting, Economy, Quests, Save ...
    resources/       # ItemData, Recipe, EnemyData, ... class definitions
  assets/
    sprites/  tilesets/  audio/  fonts/
  tests/             # GUT tests, test_*.gd
  tools/             # import scripts (spreadsheet to .tres)
docs/
  BUILD_GUIDE.md  PROGRESS.md
```

### 4.3 Input Map

Every action has a keyboard or mouse binding and a controller binding. Use the Xbox button names; Godot maps them to other pads.

| Action | Keyboard / mouse | Controller |
| --- | --- | --- |
| `move_up` / `move_down` / `move_left` / `move_right` | W / S / A / D | Left stick |
| `aim_up` / `aim_down` / `aim_left` / `aim_right` | (mouse position) | Right stick |
| `sprint` | Shift | Left stick click (L3) |
| `dash` | Space | A |
| `attack` | Left mouse | Right trigger |
| `interact` | F | X |
| `inventory` | E or Tab | Y |
| `hotbar_next` / `hotbar_prev` | Mouse wheel | RB / LB |
| `hotbar_1` ... `hotbar_9` | 1 ... 9 | (none) |
| `pause` | Esc | Start |
| `map` | M | Back / View |
| `ui_split_stack` | Right mouse | B (in menus) |
| `ui_quick_move` | Shift + click | Right stick click (R3) in menus |

`autoload/input_device.gd` tracks the last used device (`keyboard_mouse` or `controller`) and emits `Events.input_device_changed`. UI shows matching button prompts, and aiming uses the mouse or the right stick to match.

### 4.4 Collision layers

| Layer | Name | Used by |
| --- | --- | --- |
| 1 | world | walls, buildings, props |
| 2 | player | player bodies |
| 3 | enemy | enemy bodies |
| 4 | player_hurtbox | areas that receive damage on the player |
| 5 | enemy_hurtbox | areas that receive damage on enemies |
| 6 | player_hitbox | player attacks and projectiles |
| 7 | enemy_hitbox | enemy attacks and projectiles |
| 8 | pickup | items on the ground |
| 9 | interactable | NPCs, doors, chests, whirlpools, shops |
| 10 | water | water detection areas (if not using tile data) |

---

## 5. Architecture

### 5.1 Autoloads

| Autoload | Added in | Job |
| --- | --- | --- |
| `Events` | Phase 1 | Global signal bus. Only signals, no logic |
| `InputDevice` | Phase 1 | Tracks keyboard/mouse versus controller |
| `ItemDB` | Phase 2 | Loads every `ItemData` from `res://data/items/`, lookup by id |
| `RecipeBook` | Phase 2 | Loads every `Recipe`, finds the recipe matching a crafting grid |
| `SaveManager` | Phase 2 | Save slots, saving and loading, save format versioning |
| `GameState` | Phase 2 | Wallet, play time, current save slot, flags |
| `QuestManager` | Phase 5 | Active and completed quests, listens to `Events` |
| `WorldTime` | Phase 5 | In-game clock for restocks, timers and economy ticks |
| `Economy` | Phase 7 | Item supply, prices, price history |
| `FactionManager` | Phase 7 | Reputation per faction |

### 5.2 Events bus signals

Add signals as phases need them. Initial list:

```gdscript
# autoload/events.gd
extends Node

signal input_device_changed(device: StringName)
signal item_picked_up(player: Node, item_id: StringName, count: int)
signal item_crafted(player: Node, item_id: StringName, count: int)
signal item_sold(player: Node, item_id: StringName, count: int, shop_id: StringName)
signal item_bought(player: Node, item_id: StringName, count: int, shop_id: StringName)
signal enemy_killed(player: Node, enemy_id: StringName, faction_id: StringName)
signal player_died(player: Node, position: Vector2)
signal quest_completed(quest_id: StringName)
signal world_event(event_id: StringName)
signal wallet_changed(new_amount: int)
```

### 5.3 Stats system (central, built in phase 2)

Every stat on an actor is computed the same way, whatever the source (base, armor, held weapon, accessory, upgrade):

```
final = (base + sum(flat modifiers)) * (1 + sum(percent modifiers))
```

- `StatModifier` (Resource): `stat: StringName`, `kind: FLAT or PERCENT`, `value: float`, `source: StringName`.
- `Stats` (component Node): base values from an exported dictionary, `add_modifier()`, `remove_modifiers_from(source)`, `get_stat(name) -> float`, signal `stat_changed(name, value)`.
- Stat names: `max_hp`, `max_stamina`, `stamina_regen`, `defense`, `melee_damage`, `ranged_damage`, `move_speed`, `sprint_multiplier`, `swim_speed`, `attack_speed`, `crit_chance`. Add more only when a feature needs one.
- Equipping, holding a weapon, accessories and upgrades all just add and remove modifiers with their own `source`. No other system computes stats.

### 5.4 Save format

- JSON, one file per slot at `user://saves/slot_N.json`, with `"version": <int>` at the top. `SaveManager` runs migrations when loading an older version.
- Each saveable system implements `to_save_dict() -> Dictionary` and `load_save_dict(data: Dictionary) -> void`.
- Items are saved as `{"id": "iron_ore", "count": 12}`. Unknown ids on load are logged and skipped, never crash.
- Saves are written atomically: write to `slot_N.tmp`, then rename.

### 5.5 Player state machine

`StateMachine` component with one node per state. States: `Idle`, `Walk`, `Sprint`, `Dash`, `Swim`, `Attack` (phase 3), `Hurt` (phase 3), `Dead` (phase 3). Each state implements `enter()`, `exit()`, `physics_update(delta)`, and returns the next state name or nothing.

---

## 6. Phases

Each phase lists its goal, steps, and acceptance checks. "Out of scope" lists what not to build yet.

---

### Phase 1: Character movement

**Goal:** a character that walks, sprints, dashes and swims around a test map with keyboard or controller, and feels good to control.

**Steps**

1. **Project setup.** Create the project with the settings, folders, Input Map and collision layers from section 4. Add `Events` and `InputDevice` autoloads. Install GUT in `addons/gut`. Add the CI workflow (`.github/workflows/ci.yml`) that imports the project headless and runs GUT headless. Create `docs/PROGRESS.md`.
2. **Player scene.** `scenes/player/player.tscn`: `CharacterBody2D` (in group `players`) with `AnimatedSprite2D`, `CollisionShape2D` (small, at the feet), `Camera2D` with position smoothing, and a `StateMachine`. Placeholder 16x16 or 16x24 sprites are fine.
3. **Walking.** `Input.get_vector("move_left", "move_right", "move_up", "move_down")` gives a normalized direction, so diagonal speed equals straight speed. Use `move_toward` on velocity for acceleration (about 800 px/s²) and friction (about 1000 px/s²). Walk speed about 80 px/s. All numbers are exports.
4. **Stamina and sprint.** Add a minimal `Stats` component now with `max_stamina` (100), `stamina_regen` (25/s), `move_speed` (80), `sprint_multiplier` (1.6). Holding `sprint` while moving drains stamina (30/s) and multiplies speed. At 0 stamina, sprint stops until `sprint` is released and pressed again. Regen starts 1 s after the last stamina use. Stamina bar in the HUD (`scenes/ui/hud.tscn`), hidden when full.
5. **Dash.** `dash` triggers a burst in the movement direction (or facing direction if standing still): about 0.2 s at about 260 px/s. Cooldown 4 s, no stamina cost. Invincibility frames for the dash duration (a flag `is_invincible` on the player, used in phase 3). HUD shows the cooldown. Dash is not allowed in water.
6. **Swimming.** The `TileSet` has a custom data layer `is_water: bool`. Each physics frame, read the tile under the player's feet. On water, enter `Swim`: speed `swim_speed` (about 50 px/s), swim animation, no sprint, no dash, no stamina use. Leaving water returns to `Idle` or `Walk`.
7. **Animations.** 4-direction idle, walk, sprint, dash and swim animations (placeholders allowed). Facing follows movement, or aim direction when aiming (phase 3).
8. **Test map.** `scenes/world/test_map.tscn`: a `TileMapLayer` with grass, walls and a lake, about 60x40 tiles.

**Acceptance checks**

- Automated: unit tests for the stamina logic (drain, regen delay, lockout at 0) and that the movement vector length is 1.0 for diagonal input. CI is green.
- Manual: diagonal movement is not faster than straight movement. Sprint stops when stamina runs out. Dash goes through a 1-tile gap and then is unavailable for 4 s. Swimming across the lake uses no stamina and blocks dash and sprint. Everything above works with a controller, with no keyboard touched.

**Out of scope:** combat, items, any UI except the HUD bars.

---

### Phase 2: Inventory, crafting and equipment

**Goal:** pick up items, organize them, craft new ones, equip armor and accessories, with everything saved to disk.

**Steps**

1. **Item data.** `scripts/resources/item_data.gd` (`ItemData`): `id`, `display_name`, `description`, `icon`, `category` (enum: MATERIAL, CONSUMABLE, AMMO, MELEE_WEAPON, RANGED_WEAPON, HELMET, CHEST, LEGS, BOOTS, ACCESSORY, QUEST, VALUABLE), `rarity`, `max_stack` (derived from category: 99, 5000 for AMMO, 1 for weapons, armor and accessories), `base_value: int`, `modifiers: Array[StatModifier]`. `ItemDB` autoload loads `res://data/items/`. Make 10 to 15 placeholder items covering every category.
2. **Inventory logic.** `scripts/systems/inventory.gd` (`Inventory`, a `RefCounted`): an array of `ItemStack` (`item_id`, `count`), optional category filter per slot, signal `changed`. Methods: `add(item_id, count) -> int` (returns leftover; fills existing stacks first, then empty slots), `remove(item_id, count) -> bool`, `count_of(item_id)`, `move(from, to)`, `split(index)`, `swap(a, b)`, `can_accept(slot, item_id)`. Unit test all of them, including stack limits of 99, 5000 and 1.
3. **Player inventory layout.** One `PlayerInventory` with three sections: hotbar (9 slots), main (27 slots), ammo (5 slots, AMMO only). Pickups of ammo go to ammo slots first, then main.
4. **World pickups.** `scenes/items/pickup.tscn`: an `Area2D` on the pickup layer that shows the item icon and count, is magnetized toward a nearby player, and calls `add()`. Leftovers stay on the ground. Emits `Events.item_picked_up`.
5. **Hotbar.** HUD hotbar showing 9 slots and the selected slot. `hotbar_1` to `hotbar_9`, `hotbar_next`, `hotbar_prev` change selection. The selected item is "held": if it has modifiers (a weapon), they are added to `Stats` with source `held`, and removed when the selection changes.
6. **Inventory screen.** `scenes/ui/inventory_screen.tscn`, opened with `inventory`: main grid, hotbar row, ammo column of 5, equipment panel, crafting grid, stats panel, and an Upgrades tab placeholder. Mouse: left-click pick up and place, right-click split or place one, shift-click quick-move between sections. Controller: a slot cursor moved with the d-pad or left stick, `ui_accept` to pick up and place, `ui_split_stack` to split, `ui_quick_move` to quick-move. Tooltips show name, count, value and stats.
7. **Equipment.** Slots: helmet, chest, legs, boots, accessory 1 to 4. Each accepts only its category. Equipping adds the item's modifiers to `Stats` with source `equip_<slot>`. The stats panel shows final values and updates live.
8. **Crafting logic.** `Recipe` resource: `pattern: Array` of 9 cells, each empty or `{item_id, count}`; `shaped: bool`; `output_id`; `output_count`; optional `required_station` (used in phase 6). Matching in `RecipeBook.find_match(grid)`:
    - Shaped: trim empty rows and columns from both the recipe and the grid, compare sizes, then compare cells. A cell matches if the item is the same and the grid count is at least the recipe count.
    - Shapeless: the multiset of (item, count) must be covered by the grid, with no extra items.
    - Crafting removes exactly the required count from each cell. `craft_max()` repeats while the recipe still matches and the output fits.
    - Unit test: a 2x2 shaped recipe placed in each corner, a recipe needing 5 iron in one cell (fails with 4, works with 7 and leaves 2), shapeless recipes, and an extra stray item blocking a match.
9. **Crafting UI.** 3x3 grid and one output slot in the inventory screen. Output shows a preview. Taking the output crafts once; quick-move on it crafts the maximum.
10. **Save and load.** `SaveManager` and `GameState` autoloads. Saves inventory (all sections), equipment, wallet, player position, play time. Pause menu has Save, Load and Quit. Unit test round-tripping each section.

**Acceptance checks**

- Automated: inventory, crafting and save round-trip tests pass. CI is green.
- Manual: pick up 150 of an item and see 99 + 51. Pick up 6000 ammo and see 5000 + 1000 in two ammo slots. A weapon on the hotbar changes the stats panel when selected. Craft a recipe that needs 5 of an item in one slot. Equip armor and see defense change. Save, quit, reload, and everything is the same. The whole inventory screen works with only a controller.

**Out of scope:** attacking, upgrade purchases, shops.

---

### Phase 3: Combat and accessories

**Goal:** fight a ladder of enemies with melee and ranged weapons from the hotbar, using accessories that change how you play. Death and dropped items work.

**Steps**

1. **Damage components.** `Health` (signals `damaged(amount, source)`, `died`), `Hurtbox` and `Hitbox` (`Area2D`s on the layers in section 4.4). Damage formula: `damage = max(1, round(attack * (100 / (100 + defense))))`. Hit flash, knockback, and 0.5 s invincibility after being hit. Respect `is_invincible` from dash.
2. **Aiming and melee.** Add `Player.get_aim_direction() -> Vector2`, shared by melee and ranged: with `keyboard_mouse` it is the direction from the player to `get_global_mouse_position()`; with `controller` it is the right stick (`aim_*` actions), falling back to facing when the stick is centered. While attacking, facing follows the aim direction. Unit test the direction logic as a pure function. With a MELEE_WEAPON held, `attack` swings toward the aim direction (see "Attack aiming" in section 2: the mouse cursor, or the right stick on a controller, falling back to facing). Weapon data: `damage`, `cooldown`, `arc_degrees`, `reach`, `knockback`. Hitbox active for a few frames; each enemy is hit at most once per swing.
3. **Ranged.** With a RANGED_WEAPON held, `attack` fires `scenes/projectiles/projectile.tscn` toward the aim direction (the mouse cursor, or the right stick on a controller, falling back to facing), the same aim as melee. Weapon data: `damage`, `cooldown`, `projectile_speed`, `range`, `pierce`, `ammo_id`. Firing takes one `ammo_id` from the ammo slots and does nothing (with a click sound) if there is none. Controller aim assist: bend the aim up to 10 degrees toward the nearest enemy in a cone.
4. **Enemies.** `EnemyData` resource: `id`, `max_hp`, `damage`, `speed`, `detection_range`, `attack_range`, `tier`, `loot_table`, `faction_id` (used in phase 7). One base scene `scenes/enemies/enemy.tscn` with states Idle/Wander, Chase, Attack, Hurt, Dead, targeting the nearest player in the `players` group. Make 4 types (melee brute, fast runner, ranged shooter, tank), each in 3 tiers with rising HP and damage. Emit `Events.enemy_killed`.
5. **Loot tables.** `LootTable` resource: entries of `item_id`, `weight`, `min`, `max`, plus guaranteed drops. Enemies drop pickups on death.
6. **Accessories.** Accessory items carry stat modifiers and an optional `ability: Script`. `AccessoryAbility` base class with hooks: `on_hit(target, damage)`, `on_kill(target)`, `on_dash()`, `on_damaged(amount)`, `on_enter_water()`, `on_tick(delta)`. The player calls the hooks for every equipped accessory. Make 6 accessories, for example: life steal on kill, damaging dash trail, faster swimming, ammo saver (20% chance not to use ammo), thorns, crit chance.
7. **Death.** On HP 0: emit `Events.player_died`, drop every item in hotbar, main and ammo sections except weapons, as one `DeathBag` at the death position. Equipment slots and weapons are kept. Respawn at the spawn point (the base from phase 6) with full HP. The `DeathBag` lasts 5 minutes of play time, shows on the HUD with a countdown and on the map (phase 5), and gives everything back when interacted with. Save it with the game.
8. **Test arena.** `scenes/world/test_arena.tscn` with a spawner for each enemy type and tier.

**Acceptance checks**

- Automated: damage formula tests, loot table distribution test (10,000 rolls within 2% of expected weights), death drop test (weapons, armor and accessories kept; everything else in the bag).
- Manual: kill every enemy tier in the arena with melee and with ranged. Running out of ammo stops ranged attacks. Dash avoids a hit. Each accessory does what it says. Die, get back to the bag within 5 minutes and recover everything; wait past 5 minutes and it is gone. Works with a controller.

**Out of scope:** upgrades, the open world, NPCs.

---

### Phase 4: Character upgrades

**Goal:** permanent upgrades that stack on top of whatever gear you wear.

**Steps**

1. **Upgrade data.** `UpgradeData` resource: `id`, `display_name`, `stat`, `kind` (FLAT or PERCENT), `value_per_level`, `max_level`, and `costs: Array[UpgradeCost]` with one entry per level. `UpgradeCost`: `money: int` (can be 0) and `materials: Array` of `{item_id, count}` (can be empty). Any level can cost money only, materials only, or both.
2. **Tracks.** Create five upgrades with 10 levels each: melee damage, ranged damage, armor (defense), max HP, max stamina. Fill in placeholder costs.
3. **Upgrade logic.** `PlayerUpgrades` (`RefCounted`): levels per upgrade, `can_buy(id, wallet, inventory)`, `buy(id)` that takes the money and materials and adds modifiers to `Stats` with source `upgrade_<id>`. Saved with the player, kept on death.
4. **Upgrades tab.** Fill in the tab from phase 2: each track shows current level, current bonus, next level bonus, cost (with owned counts in red or green), and a buy button. Works with a controller.

**Acceptance checks**

- Automated: buying deducts the exact cost, fails without enough money or materials, stops at max level; upgrade modifiers combine with gear per the formula in 5.3.
- Manual: buy a melee upgrade, swap weapons, and the bonus stays. Buy a stamina upgrade and the stamina bar grows. Upgrades survive death and reload.

---

### Phase 5: Open world, NPCs, shops and activities

**Goal:** one large seamless map with towns, walk-in buildings, lakes with whirlpools, quest givers, shops and side activities.

**Steps**

1. **World streaming.** `scenes/world/overworld.tscn` with the map split into chunks of 64x64 tiles. `ChunkManager` keeps chunks within a radius of each player loaded and frees the rest, saving their state (opened chests, picked-up items). Enemies outside active chunks are paused. Target: steady 60 fps with 9 chunks loaded.
2. **Seamless buildings.** Each building has an exterior roof layer and an interior on the same map. An `Area2D` at the interior detects a player entering: fade the roof to transparent, dim everything outside, and switch the camera limits to the building. Leaving reverses it. No scene change.
3. **Water and whirlpools.** Lakes use phase 1 swimming. `Whirlpool` interactable in deep water: `interact` fades out and loads an underwater level scene (`scenes/world/underwater/*.tscn`). Underwater levels have their own enemies and loot and an exit back to the same whirlpool.
4. **Map and minimap.** Minimap in a HUD corner, full map on `map`. Shows the player, discovered areas, the death bag, active quest targets, shops.
5. **WorldTime.** Autoload with an in-game clock (1 real minute = 1 in-game hour by default) for restocks and economy ticks.
6. **NPCs and dialogue.** `NPC` scene with an `interact` prompt and a dialogue resource (either a small custom `DialogueData` resource or the Dialogue Manager plugin). Dialogue works with a controller.
7. **Quests.** `QuestData`: `id`, `giver_npc_id`, `objectives`, `rewards` (money, items, reputation in phase 7), `repeatable`. Objective types: `GatherObjective` (have N of item X, items are taken on turn-in) and `KillObjective` (kill N of enemy Y, counts `Events.enemy_killed`). `QuestManager` tracks progress and saves it. Quest log UI. Special loot items that only come from quests.
8. **Shops.** `ShopData`: `id`, `stock` (item, count, restock time), `category_multipliers` (category to float, default 1.0), `buy_markup` (default 1.25). Buy price = `base_value * buy_markup`. Sell price = `base_value * category_multiplier * 0.5`. Any shop buys any item. Shop UI with buy and sell tabs, drag from inventory, and counts. Emits `item_bought` and `item_sold`. (Phase 7 replaces `base_value` with the economy price.)
9. **Minigames.** `Minigame` base scene with `start(player)`, `finished(reward)` signal, and a clean return to the world. Build 2: fishing (timing bar) and a timed delivery run.
10. **Content pass.** One town with 3 shops and 3 quest NPCs, one lake with a whirlpool, two wild areas with enemy tiers 1 to 2.

**Acceptance checks**

- Automated: shop price tests, quest progress tests (gather and kill), chunk save state test.
- Manual: walk from a field into a shop with no loading screen. Take a kill quest, complete it, get the reward. Sell an item at two shops and get more at the one that specializes in it. Dive through a whirlpool and come back. Play a minigame. Frame rate stays at 60 while walking across the map.

---

### Phase 6: Base, core loop and net worth

**Goal:** the full hoarder loop. Leave the base, gather and craft, bring loot home, and see net worth grow on a leaderboard.

**Steps**

1. **Base scene.** `scenes/base/base.tscn`. The gate loads the overworld at the base entrance, and the overworld entrance loads the base. The player respawns here after death.
2. **Storage.** `StorageContainer` (an `Inventory` in a placeable chest) with a slot count. Base upgrades increase slots per container and the number of containers. Storage UI with quick-move between player and storage, and a "deposit all materials" button.
3. **Base upgrades.** `BaseUpgradeData`: `id`, `levels` with `UpgradeCost` and effect (storage slots, unlock station, and so on). Stations: workbench (basic recipes), forge, workshop, and more later. `Recipe.required_station` locks recipes to a station. Base upgrade UI at a terminal or board in the base.
4. **Item pipeline.** `tools/import_items.gd` (an `EditorScript`) reads `data_source/items.csv` and `data_source/recipes.csv` and generates the `.tres` files. From now on, content is added in the CSVs. Add a CI check that the generated files are up to date.
5. **Tech tree.** Expand to around 100 items and 60 recipes with chains at least 3 levels deep (raw, intermediate, component, advanced). Every craftable item has a `base_value` higher than the sum of its inputs.
6. **Recipe browser.** UI to search items, see "how to make" (recipe, station) and "used in", and jump between them. Works with a controller.
7. **Net worth.** `NetWorth.calculate()` = sum of `count x current_value` over base storage, inventory and equipment, plus wallet. Recalculate on storage, wallet or price changes. Show in the HUD and on a board in the base.
8. **Leaderboard.** `LeaderboardService` interface with `submit(score)` and `fetch_top(n)`, so the backend can be swapped. First implementation: Steam leaderboards if the game ships on Steam, otherwise a small hosted service. Each save slot submits separately with a save id. Basic protection: signed submissions, a server-side limit on how fast net worth can rise per hour of play time, the ability to wipe the board, and a ban list. (Megabonk's leaderboard was flooded with cheated scores shortly after launch in 2025 and had to be wiped and given a ban list, so build these in from the start.)
9. **Spawn tables.** Each overworld region has a `RegionData` with item spawn tables and enemy tiers, so better loot is further from the base.

**Acceptance checks**

- Automated: net worth calculation test, CSV import round trip, recipe tree test (every recipe input is obtainable from drops, shops or another recipe).
- Manual: a full run (leave base, loot, craft a 3-level-deep item at a station, return, store it) raises net worth. The leaderboard shows your rank. A storage upgrade adds slots.

---

### Phase 7: Factions, reputation and a living economy

**Goal:** factions control regions and trade, reputation decides what they sell you, and prices move with supply and with your actions.

**Steps**

1. **Factions.** `FactionData`: `id`, `display_name`, `regions`, `shops`, `allies`, `enemies`, `monopoly_items`. Assign every region, shop, NPC and enemy to a faction.
2. **Reputation.** `FactionManager`: reputation per faction from -100 to 100, tiers Hostile (< -50), Unfriendly (< -10), Neutral, Friendly (> 25), Honored (> 70). Changes from quests (quest rewards can include reputation), killing a faction's members (-) or its enemies (+), and trading (small +). Saved per save file.
3. **Reputation effects.** Each shop item has a `min_tier`. Price multiplier by tier: Hostile refuses trade, Unfriendly 1.3, Neutral 1.0, Friendly 0.9, Honored 0.8. Hostile faction members attack on sight in their territory. Reputation screen in the character menu.
4. **Monopolies.** Monopoly items are only stocked by the owning faction's shops, with a 1.5x markup. Other shops still buy them. Quests can break a monopoly (a world event that adds the item to another faction's stock).
5. **Economy.** `Economy` autoload, per save file. For each item: `current_supply`, `target_supply`, list of `SupplySource` (production per in-game hour, for example a mine) and sinks (crafting, consumption, shop sales to NPCs). Every in-game hour, apply sources and sinks. Price:

    ```
    price = base_value * clamp((target_supply / max(current_supply, 1)) ^ 0.5, 0.25, 4.0)
    ```

    Shops use `price * shop_multiplier * reputation_multiplier` in place of `base_value`.
6. **World events.** `WorldEventData`: `id`, effects such as "disable supply source X", "multiply production of item Y by Z for N days", "add item to shop stock". Fired by quests through `Events.world_event`. Example quest: blow up the mine, which disables the iron mine source so iron gets scarcer and pricier over the next in-game days.
7. **Price history.** Store daily prices for the last 30 in-game days per item. Shops show a small price graph in the item tooltip.
8. **Net worth link.** Net worth uses a 3-day moving average of each item's price, so one spike does not swing the leaderboard. Note this in the leaderboard rules shown to players.
9. **Debug panel.** Developer-only overlay showing supply, target and price per item, and a time fast-forward control.

**Acceptance checks**

- Automated: price formula tests (clamps at 0.25x and 4x), supply tick tests, reputation tier tests, world event test (disabling a source raises price within N ticks).
- Manual: complete the mine quest and see iron prices climb at every shop over the next days. Anger a faction until it refuses to sell its monopoly item. Reach Honored and see cheaper prices and new stock.

---

## 7. Progress log template

`docs/PROGRESS.md`:

```markdown
# Progress

## Phase N: <name> — <status: not started / in progress / done>
- Built: ...
- Deviations from the guide: ...
- Known issues: ...
- PR: <link>
```
