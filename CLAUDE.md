# CLAUDE.md

This repository is a 2D pixel art top-down hoarder game in Godot 4. The full plan is in `docs/BUILD_GUIDE.md`; what is already built is in `docs/PROGRESS.md`. Read both before starting work.

## Rules for every session

### Code style

- GDScript only, with static types everywhere: `var speed: float = 80.0`, `func take_damage(amount: int) -> void:`.
- One `class_name` per script that other scripts reference. File names in `snake_case`, class names in `PascalCase`.
- Tunable numbers are `@export` variables or live in a `Resource`, never inline magic numbers.
- Systems talk through signals and the `Events` bus, not through `get_node("../../..")` paths. A node may reference its own children directly.
- Gameplay logic that can be tested without a scene (inventory, crafting, stats, economy, quests, saves) lives in plain classes extending `RefCounted` or `Resource`, so it can be unit tested.
- Every input goes through the Input Map action names in section 4.3 of `docs/BUILD_GUIDE.md`. Never check raw keys or joypad buttons in game code.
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

## Commands

- Import the project: `godot --headless --import`
- Run all tests: `godot --headless -s addons/gut/gut_cmdln.gd -gexit` (config in `.gutconfig.json`)
- Regenerate placeholder art and the test map: see `tools/README.md`
