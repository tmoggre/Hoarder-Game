# Tools

Scripts run from the command line with Godot. Run them from the repository root.

| Script | What it does |
| --- | --- |
| `setup_input_map.gd` | Writes the Input Map (guide section 4.3) into `project.godot`. Edit the table in the script and re-run, instead of editing `project.godot` by hand. |
| `generate_placeholder_art.gd` | Draws the placeholder player sprite sheet and terrain tiles as PNGs. |
| `build_test_content.gd` | Builds `player_frames.tres`, `terrain_tileset.tres` and `scenes/world/test_map.tscn` (with the inventory UI and demo pickups) from those PNGs. |
| `generate_item_icons.gd` | Draws the placeholder item icons into `assets/sprites/items.png`. |
| `build_item_content.gd` | Wrote the phase 2 placeholder items and recipes in `data/`. Re-running overwrites them, so edit the `.tres` files instead once they exist. |
| `generate_enemy_art.gd` | Draws the placeholder enemy sprites (4 types, 2 frames each) into `assets/sprites/enemies.png`. |
| `generate_placeholder_audio.gd` | Writes placeholder sound effects (the dry-fire click) into `assets/audio/`. |
| `build_combat_content.tscn` | Wrote the phase 3 content: weapon data on the sword and bow, potion healing, the accessories, loot tables and the 12 enemies. Runs as a scene (not `--script`) because abilities need the autoloads. Re-running overwrites them, so edit the `.tres` files instead. |
| `build_upgrade_content.gd` | Wrote the phase 4 upgrade tracks in `data/upgrades/`. Re-running overwrites them, so edit the `.tres` files instead. |
| `build_test_arena.gd` | Builds `scenes/world/test_arena.tscn` with one spawner per enemy type and tier. |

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
```

Scripts run with `--script` cannot use the autoloads (`ItemDB`, `Events`, ...), so they must not reference classes that do, such as `Player` or `Enemy`. That is why `ItemData.ability` is typed as `Resource`.

When real art replaces the placeholders, keep the sheet layout (16x24 frames, rows of animation x facing) or edit the SpriteFrames in the editor and stop regenerating them.
Re-running `build_test_content.gd` overwrites the test map, and `build_test_arena.gd` the test arena, so hand edits to them made in the editor are lost.
