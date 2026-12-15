# Progress

## Phase 2: Inventory, crafting and equipment — done (awaiting owner's manual checks)
- Built:
  - `StatModifier` resource and the section 5.3 formula in `StatBlock` (`RefCounted`), wrapped by the `Stats` component (`add_modifier`, `remove_modifiers_from`, `replace_source`). All 11 stat names have base values on the player.
  - `ItemData` (category enum, rarity, `max_stack` derived from category: 99 / 5000 ammo / 1 for weapons and gear, `base_value`, `modifiers`), `ItemCatalog`, and the `ItemDB` autoload loading `res://data/items/`. 17 placeholder items cover every category; icons are in `assets/sprites/items.png`.
  - `Inventory` (`RefCounted`): `add` (existing stacks first, then empty slots, returns leftover), `remove`, `count_of`, `move`, `split`, `swap`, `can_accept`, per-slot category filters, `changed` signal, save/load by id.
  - `PlayerInventory`: hotbar 9, main 27, ammo 5 (AMMO only). Ammo pickups go to ammo slots, then main; other items to the hotbar, then main. Tracks the selected hotbar slot.
  - `Equipment` (an `Inventory` with filtered slots): helmet, chest, legs, boots, accessory 1 to 4. Equipping applies modifiers with source `equip_<slot>`; the selected hotbar item applies its modifiers with source `held`.
  - `Recipe` resource and `Crafting` logic (shaped with trimming, shapeless, per-cell counts, `consume`, `craft_into`, `craft_max`), `RecipeBook` autoload. 6 placeholder recipes, including iron ingot from 5 iron ore in one cell.
  - `scenes/items/pickup.tscn`: magnetized toward the nearest player with room, leftovers stay, emits `Events.item_picked_up`.
  - HUD hotbar with the selected slot; `hotbar_1`..`hotbar_9`, `hotbar_next`, `hotbar_prev`.
  - `scenes/ui/inventory_screen.tscn`: main grid, hotbar row, ammo column, equipment, 3x3 crafting with output preview, live stats panel, details line, Upgrades tab placeholder. Mouse and controller (focus cursor, `ui_accept`, `ui_split_stack`, `ui_quick_move`). Pauses the game while open.
  - `SaveManager` and `GameState` autoloads, `SaveFile` (atomic JSON writes, version and migrations). Saves inventory sections, equipment, selected slot, wallet, play time, flags and player position. Pause menu with Resume, Save, Load and Quit.
  - Test map: 14 demo pickups south of the spawn point (150 wood, 6000 arrows, iron ore, gear, and so on).
  - Tests: inventory, player inventory, cursor rules, stats and equipment, crafting (2x2 in every corner, 5 iron in one cell, shapeless, stray items, craft max), saves (each section round trip, unknown ids, atomic write, migrations), SaveManager with a player, pickups, inventory screen, content checks. 131 tests pass headless.
- Deviations from the guide:
  - Branch is `claude/project-thread-t2gdx0` instead of `phase-2/...`, because the session could only push to that branch.
  - Godot's default `ui_accept` has no controller button, so the Input Map now adds A to it (Enter, keypad Enter and Space stay).
  - Items and recipes were generated once by `tools/build_item_content.gd` from tables in that script; edit the `.tres` files directly from now on (phase 6 replaces this with CSV import).
  - Quick-move rules: hotbar to main, main to hotbar (ammo to the ammo slots first), ammo to main, equipment and crafting back to the inventory. Armor and accessories quick-move into a free equipment slot first.
  - Closing the inventory returns crafting grid items and the held stack to the inventory; anything that does not fit is dropped as a pickup.
  - Opening the inventory or pause menu pauses the whole tree. Co-op will need per-player menus that do not pause.
  - One save slot is used from the pause menu (`GameState.current_slot`, default 1); `SaveManager` supports any slot number.
- Known issues:
  - Placeholder art and the default font at 8 px.
  - Load restores players by their order in the `players` group, which is fine for one player.
- PR: (see the pull request for this branch)

## Phase 1: Character movement — done (awaiting owner's manual checks)
- Built:
  - Project setup from guide section 4: Godot 4.8 project settings (640x360, integer scaling, nearest filtering, pixel snap, no gravity), folder layout, full Input Map with keyboard/mouse and controller bindings, named collision layers, `Events` and `InputDevice` autoloads, GUT 9.7.1 in `addons/gut`, GitHub Actions CI (headless import, then GUT).
  - `scenes/player/player.tscn`: `CharacterBody2D` in group `players`, feet-sized collision, smoothed camera, `Stats` component and `StateMachine` with `Idle`, `Walk`, `Sprint`, `Dash` and `Swim` states.
  - Walking with acceleration (800 px/s²) and friction (1000 px/s²) at 80 px/s; diagonal input is clamped to length 1.
  - Sprint (x1.6) with stamina: 100 max, drains 30/s, regenerates 25/s starting 1 s after the last use, locked out at 0 until sprint is released and pressed again. Logic in `scripts/systems/stamina.gd` (`Stamina`, a `RefCounted`).
  - Dash: 0.2 s at 260 px/s in the movement or facing direction, 4 s cooldown (`Cooldown`), no stamina cost, `is_invincible` during the dash, not allowed in water.
  - Swimming: the terrain `TileSet` has an `is_water` custom data layer; `TerrainQuery` reads the tile under the player's feet. Swimming is 50 px/s with no sprint, dash or stamina use.
  - Placeholder 4-direction animations for idle, walk, sprint, dash and swim; facing follows movement.
  - `scenes/ui/hud.tscn`: stamina bar (hidden when full) and dash cooldown bar (hidden when ready).
  - `scenes/world/test_map.tscn`: 60x40 tiles with grass, border walls, a wall with a 1-tile and a 3-tile gap, a small room with a 1-tile door, and a lake with a sand shore.
  - Tests: stamina (drain, regen delay, lockout), movement math (diagonal length 1.0, top speed), cooldown, input device detection and Input Map coverage, water detection, and player scene tests with simulated input (walk, sprint, dash, swimming).
- Deviations from the guide:
  - Branch is `claude/project-thread-e6nb3k` instead of `phase-1/...`, because the session that built it could only push to that branch.
  - The `Stats` component holds base values only. Modifiers and the section 5.3 formula come in phase 2, as the guide plans.
  - Placeholder art, the SpriteFrames, the TileSet and the test map are generated by scripts in `tools/` (see `tools/README.md`).
  - Movement input is read with `Input` in one method (`Player.read_move_input()`), so co-op can route input per device later.
- Known issues:
  - Placeholder art only.
  - The HUD binds to the first player; split-screen co-op will need one HUD per local player.
- PR: (see the pull request for this branch)
