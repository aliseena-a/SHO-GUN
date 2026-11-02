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
The shotgun and impact textures are loaded during startup before the first frame; the title screen shows whether both loaded successfully.

## Source Tour

- `src/data.odin` defines the player animation state and `Enemy`, `Shotgun`, `Projectile`, `Impact_Effect`, and `Platform` data.
- `src/game_states.odin` updates player walk/run/jump/fall animation alongside mouse aiming, projectile firing/collision, and shotgun recoil.
- `src/render.odin` follows the player with the camera and draws the player spritesheet, smaller attached shotgun, projectiles, and terrain impact animations separately from update logic.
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
