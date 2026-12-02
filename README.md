# SHO-GUN

A fast-paced 2D melee/shooter about revenge. Weakened and betrayed, you fight your way back using a dual sword-and-shotgun combo where the shotgun's recoil is as much a movement tool as a weapon. Limited lives, no checkpoints: die, and you start over from the very beginning.

Built in [Odin](https://odin-lang.org/) with [raylib](https://www.raylib.com/).

## Status
Early development — see `docs/gdd.md` for full design details and current scope.

## Running the Project
Install the Odin compiler, then run from the repository root:

```powershell
odin run src
```

Press **R** during gameplay or while paused to restart the level.
Press **Q** during gameplay to switch between the shotgun and sword. With the sword selected, click left for a light slash, hold left for repeating group slashes, or click right for a regular slash. The armed player sheet supplies the sword's idle and swing animations; slash effects begin on the matching animation frames.
Gameplay balance values are loaded from `assets/config/balance.json` at startup. Edit that file and restart the game to retune player, weapon, Knight, Sorcerer, and Gollux values without recompiling. Missing, invalid, or out-of-range settings stop startup with an error.
Enemies briefly flash and get a small directional knockback when hit by either weapon.
Knight enemies use idle, patrol, chase, attack, hurt, and death states. They detect the player, chase into range, attack once per animation, and play a death animation before removal.
Sorcerers placed with `Enemy2` have gravity, stay supported by platforms while slowly backing away from nearby players, pause retreat while casting, and launch orbs that home for one second before flying straight.
Place an `Enemy3` entity in LDtk to spawn Gollux. Gollux slowly approaches the player and uses a slow, visual-only attack; its body blocks the player, but it does not deal contact or attack damage.
Place a `Boss` entity in LDtk to spawn the Ember Fire Demon. This first version is a single phase: it taunts on arrival, uses gravity and platform collisions, runs toward the player from farther away, and attacks from a larger range with a short cooldown. Its attacks lunge forward, and it repeats the Attack/Attack2 combo while the player stays close. The boss is drawn at 1.5x scale and gets a small directional knockback when damaged. Debug mode (F3) shows entity and collision bounds and prevents player damage; turning it off restores normal damage. Both weapons deal 1 damage per hit; active boss hitboxes deal 1 damage to the player, with a brief hit-stop and shake on impact.
Touch a `Portal` entity to load the level index in its `level_destination` field. The destination level needs a `PlayerStart` whose `spawn_destination` matches the level the player came from. The initial level uses `PlayerSpawn`.
Paint `spikes` IntGrid cells in the `Wall` layer to damage the player on contact; they are hazards, not solid platforms.
All player, weapon, enemy, boss, slash, and impact textures are loaded during startup before the first frame; the title screen shows whether they loaded successfully.

## Source Tour

- `src/data.odin` defines player and weapon state, slash effects, enemy and boss data, projectiles, sorcerer orbs, impacts, and platforms.
- `src/balance.odin` loads and validates the external gameplay tuning file.
- `src/game_states.odin` coordinates menus, level reset, screen shake, and per-frame gameplay updates.
- `src/player.odin` handles player movement, jumping, gravity, platform collision, and movement constants.
- `src/sword.odin` contains sword input, slash timing, directional damage, and sword animation/effect constants.
- `src/combat.odin` handles shotgun firing, projectiles that pass through one-way platforms and stop at walls, sorcerer orb steering/damage, impact cleanup, and related constants.
- `src/enemy.odin` contains shared enemy damage and collision helpers.
- `src/knight.odin`, `src/sorcerer.odin`, and `src/gollux.odin` contain each enemy's movement, attacks, and animation tuning.
- `src/boss.odin` contains the Ember Fire Demon's movement, frame-timed animations, combo hitboxes, and damage rules.
- `src/level.odin` loads `assets/levels/world.ldtk`, applies its background image crop and scale, renders background and foreground tile layers, converts `wall` IntGrid cells to solid blockers and `platform` cells to one-way platforms, and reads spawn entities.
- `src/render.odin` follows the player while clamping the camera to the LDtk level bounds, and draws player/enemy animation strips, slash animations, the shotgun, projectiles, and terrain impacts separately from update logic.
- `src/main.odin` initializes the game and runs the update/render loop.
- Odin test files stay beside the source they test so they can access the same package internals. Run them with `odin test src`.
- `docs/gdd.md` contains the locked project scope and cut line.

## Design Pillars
1. **Recoil-driven mobility** — the shotgun's kickback is the core traversal tool.
2. **Weapon-matched combat** — enemies are only vulnerable to specific weapons, forcing constant switching.
3. **Irreversible commitment** — no checkpoints; death sends you back to the start.

See `docs/gdd.md` for the full breakdown, including the ranked scope and cut line.

## 

- Made by Aliseena Ahmar
- ID: 100870078
