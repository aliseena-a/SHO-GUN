# Code Map

This guide helps you find the main parts of SHO-GUN. The Odin source is in `src/`, level data is in `assets/levels/`, and editable gameplay values are in `assets/config/balance.json`.

## How a frame runs

1. `src/main.odin` creates the game, loads audio and graphics, loads the starting level, and starts the frame loop.
2. `src/game_states.odin` reads input, advances screen transitions, and calls the gameplay systems.
3. Movement and combat systems update the player, enemies, boss, and projectiles.
4. `src/audio.odin` selects and updates the music for the current game state.
5. `src/render.odin` draws the current screen and gameplay.

## Source files

- `src/main.odin`: Program startup, asset loading, cleanup, and the frame loop.
- `src/data.odin`: Shared game data structures and enums. `Game` contains most of the live game state.
- `src/game_states.odin`: Title, settings, pause, death, and victory screens, level resets, and the order gameplay updates run.
- `src/level.odin`: Reads LDtk JSON, loads tiles and entities, builds collision shapes, handles pickups, and changes levels.
- `src/player.odin`: Player damage, movement, jumping, gravity, and collisions with platforms and enemies.
- `src/combat.odin`: Shotgun pellets, projectile collisions, impact effects, and Sorcerer orb movement and hits.
- `src/sword.odin`: Sword input, swing timing, hit checks, and slash effects.
- `src/enemy.odin`: Shared enemy sizing, damage, knockback, and health-based movement speed.
- `src/knight.odin`: Shared enemy update loop and Knight patrol, chase, attack, hurt, and death behavior.
- `src/sorcerer.odin`: Sorcerer movement, casting, and orb creation.
- `src/gollux.odin`: Gollux movement, collision, attacks, and animation selection.
- `src/boss.odin`: Demon Lord animation timing, hitboxes, attacks, movement, gravity, and damage.
- `src/balance.odin`: Reads and validates values from the gameplay balance JSON.
- `src/audio.odin`: Music selection, playback, pause/resume, volume, and shared menu sound playback.
- `src/render.odin`: Camera, sprites, levels, screens, interface, and debug drawing.

## Data and other project files

- `assets/config/balance.json`: Player, weapon, and enemy tuning values. The game checks these values at startup.
- `assets/levels/world.ldtk`: Level layouts, tile layers, collision IntGrid, portals, and entity placements.
- `assets/art/`: Sprite sheets, backgrounds, tilesets, and visual effects loaded by `src/main.odin`.
- `assets/audio/`: Sound effects and background music loaded by `src/main.odin`. Damage and attack sounds play from the matching gameplay systems.
- `docs/gdd.md`: Game design scope and planned features.
- `docs/postmortem.md`: Project reflection and notes on development and AI assistance.
- `README.md`: How to run the game, controls, and a short project overview.

## Common changes

- To change player, enemy, or weapon tuning, edit `assets/config/balance.json`.
- To move entities or change level geometry, edit `assets/levels/world.ldtk` in LDtk.
- To change the behavior after an input or a game-state change, look in `src/game_states.odin`.
- To change how an entity moves or fights, look in its matching source file, such as `src/knight.odin` or `src/boss.odin`.
- To change what appears on screen, look in `src/render.odin`.
- To change which music plays, edit `background_music_for_game` in `src/audio.odin`. To load another audio file, add it in `src/main.odin`.

## Checking your changes

The test files were removed from this project, so there is no automated gameplay test suite at the moment. Before sharing code changes, use these commands from the repository root:

```powershell
odin check src
odin build src
```

Run the game with `odin run src` and try the behavior you changed.
