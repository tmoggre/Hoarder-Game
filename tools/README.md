# Tools

Scripts run from the command line with Godot. Run them from the repository root.

| Script | What it does |
| --- | --- |
| `setup_input_map.gd` | Writes the Input Map (guide section 4.3) into `project.godot`. Edit the table in the script and re-run, instead of editing `project.godot` by hand. |
| `generate_placeholder_art.gd` | Draws the placeholder player sprite sheet and terrain tiles as PNGs. |
| `build_test_content.gd` | Builds `player_frames.tres`, `terrain_tileset.tres` and `scenes/world/test_map.tscn` from those PNGs. |

```sh
godot --headless --path . --script res://tools/setup_input_map.gd
godot --headless --path . --script res://tools/generate_placeholder_art.gd
godot --headless --import
godot --headless --path . --script res://tools/build_test_content.gd
```

When real art replaces the placeholders, keep the sheet layout (16x24 frames, rows of animation x facing) or edit the SpriteFrames in the editor and stop regenerating them.
Re-running `build_test_content.gd` overwrites the test map, so hand edits to it made in the editor are lost.
