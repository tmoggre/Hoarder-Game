# Tools

Scripts run from the command line with Godot. Run them from the repository root.

| Script | What it does |
| --- | --- |
| `setup_input_map.gd` | Writes the Input Map (guide section 4.3) into `project.godot`. Edit the table in the script and re-run, instead of editing `project.godot` by hand. |
| `generate_placeholder_art.gd` | Draws the placeholder player sprite sheet and terrain tiles as PNGs. |
| `build_test_content.gd` | Builds `player_frames.tres`, `terrain_tileset.tres` and `scenes/world/test_map.tscn` (with the inventory UI and demo pickups) from those PNGs. |
| `generate_item_icons.gd` | Draws the placeholder item icons into `assets/sprites/items.png`. |
| `build_item_content.gd` | Wrote the phase 2 placeholder items and recipes in `data/`. Do not re-run: items and recipes come from the CSVs since phase 6 (see `import_items.tscn`). |
| `generate_enemy_art.gd` | Draws the placeholder enemy sprites (4 types, 2 frames each) into `assets/sprites/enemies.png`. |
| `generate_placeholder_audio.gd` | Writes placeholder sound effects (the dry-fire click) into `assets/audio/`. |
| `build_combat_content.tscn` | Wrote the phase 3 content: weapon data on the sword and bow, potion healing, the accessories, loot tables and the 12 enemies. Runs as a scene (not `--script`) because abilities need the autoloads. Re-running overwrites them, so edit the `.tres` files instead. |
| `build_upgrade_content.gd` | Wrote the phase 4 upgrade tracks in `data/upgrades/`. Re-running overwrites them, so edit the `.tres` files instead. |
| `build_test_arena.gd` | Builds `scenes/world/test_arena.tscn` with one spawner per enemy type and tier. |
| `build_world_content.tscn` | Wrote the phase 5 content: fish, sea loot and quest-only items, underwater enemies, loot tables, shops, NPCs with dialogue, quests and activities. Runs as a scene. Re-running overwrites them, so edit the `.tres` files instead. |
| `import_items.tscn` | **Phase 6: the item pipeline.** Items and recipes now live in `data_source/items.csv` and `data_source/recipes.csv` (column formats are documented at the top of `scripts/systems/content_csv.gd`). Edit the CSVs, then run this to regenerate `data/items/*.tres` and `data/recipes/*.tres`. `-- --check` exits with 1 if the `.tres` files are out of date (CI runs it, and `test_content_csv.gd` checks the same); `-- --export` rewrites the CSVs from the `.tres` files. New items need an icon column in `items.png`: add the id to `ICONS` (and a `SHAPES` entry or a `_draw_<id>` function) in `generate_item_icons.gd`. |
| `build_base_content.tscn` | Wrote the phase 6 content: base config, base upgrade tracks, leaderboard rules, regions with forage loot tables, and new raw materials in enemy loot, chests and shops. Edit the `.tres` files afterwards. |
| `build_faction_content.tscn` | Wrote the phase 7 content: factions and reputation rules (`data/factions/`), the economy config, supply sources and sinks (`data/economy/`), world events (`data/world_events/`), the mine and supplier quests, faction ids on NPCs and enemies, reputation rewards on quests and reputation-locked shop stock. Edit the `.tres` files afterwards. |
| `build_base.tscn` | Builds `scenes/base/base.tscn` (room, chests, stations, board, gate, menus). Re-running overwrites it. |
| `build_overworld.tscn` | Builds the world from the tables in `build_overworld.gd`: the 12 chunk scenes in `scenes/world/chunks/`, the underwater level `scenes/world/underwater/sunken_grotto.tscn`, the map `data/world/overworld_map.tres` (overview image and markers) and `scenes/world/overworld.tscn`. Re-running overwrites them. |

```sh
godot --headless --path . --script res://tools/setup_input_map.gd
godot --headless --path . --script res://tools/generate_placeholder_art.gd
godot --headless --import
godot --headless --path . --script res://tools/build_test_content.gd
godot --headless --path . --script res://tools/generate_item_icons.gd
godot --headless --import
godot --headless --path . --script res://tools/build_item_content.gd
godot --headless --path . --script res://tools/generate_enemy_art.gd
godot --headless --path . --script res://tools/generate_placeholder_audio.gd
godot --headless --import
godot --headless --path . res://tools/build_combat_content.tscn
godot --headless --path . --script res://tools/build_test_arena.gd
godot --headless --path . --script res://tools/build_upgrade_content.gd
godot --headless --path . res://tools/build_world_content.tscn
godot --headless --path . res://tools/build_overworld.tscn
godot --headless --path . res://tools/import_items.tscn
godot --headless --path . res://tools/build_base_content.tscn
godot --headless --path . res://tools/build_base.tscn
godot --headless --path . res://tools/build_faction_content.tscn
```

Scripts run with `--script` cannot use the autoloads (`ItemDB`, `Events`, ...), so they must not reference classes that do, such as `Player` or `Enemy`. That is why `ItemData.ability` is typed as `Resource`.

When real art replaces the placeholders, keep the sheet layout (16x24 frames, rows of animation x facing) or edit the SpriteFrames in the editor and stop regenerating them.
Re-running `build_test_content.gd` overwrites the test map, `build_test_arena.gd` the test arena and `build_overworld.tscn` the overworld, its chunks and the underwater level, so hand edits to them made in the editor are lost. To change the world, edit the tables at the top of `build_overworld.gd` and re-run it, or stop regenerating and edit the chunk scenes in the editor (each is a normal scene with a `Ground` TileMapLayer).
