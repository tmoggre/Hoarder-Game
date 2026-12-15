# Hoarder Game

A 2D pixel art top-down hoarder game made with Godot 4. Leave your base, explore one big open world, collect and craft as much as you can, and climb a net worth leaderboard.

- Plan: [docs/BUILD_GUIDE.md](docs/BUILD_GUIDE.md)
- What is built so far: [docs/PROGRESS.md](docs/PROGRESS.md)

## Running

Open the folder in Godot 4.8 and press Play. The main scene is the phase 1 test map.

Controls: WASD or left stick to move, Shift or L3 to sprint, Space or A to dash.

## Tests

```sh
godot --headless --import
godot --headless -s addons/gut/gut_cmdln.gd -gexit
```
