# SHO-GUN

A fast-paced 2D melee/shooter about revenge. Weakened and betrayed, you fight your way back using a dual sword-and-shotgun combo — where the shotgun's recoil is as much a movement tool as a weapon. Limited lives, no checkpoints: die, and you start over from the very beginning.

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
All player, weapon, slash, and impact textures are loaded during startup before the first frame; the title screen shows whether they loaded successfully.

## Source Tour

- `src/data.odin` defines player and weapon state, slash effects, and `Enemy`, `Projectile`, `Impact_Effect`, and `Platform` data.
- `src/game_states.odin` updates movement, mouse aiming, armed sword animation and slash hit detection, projectile firing/collision, and shotgun recoil.
- `src/render.odin` follows the player with the camera and draws the selected player spritesheet, slash animations, shotgun, projectiles, and terrain impact animations separately from update logic.
- `src/main.odin` initializes the game and runs the update/render loop.
- `docs/gdd.md` contains the locked project scope and cut line.

## Design Pillars
1. **Recoil-driven mobility** — the shotgun's kickback is the core traversal tool.
2. **Weapon-matched combat** — enemies are only vulnerable to specific weapons, forcing constant switching.
3. **Irreversible commitment** — no checkpoints; death sends you back to the start.

See `docs/gdd.md` for the full breakdown, including the ranked scope and cut line.

## 

- Made by Aliseena Ahmar
- ID: 100870078
