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

The prototype opens on a title menu. Use **Up/Down** (or **W/S**) to select **Start Game** or **Tutorial**, then press **Enter**. The tutorial explains the controls and returns to the menu with **Enter**, **Backspace**, or **Esc**. In-game, move with **A/D** or the **left/right arrow keys**, jump with **Space**, **W**, or **Up**, and press **M** or **Esc** to pause. The red enemies patrol platforms. This basic platforming is a starting scaffold; shotgun recoil traversal remains part of the locked design scope and will be implemented later.

## Source Tour

- `src/data.odin` defines `Player`, `Enemy`, and `Platform` structs; `Game` keeps enemies and platforms in dynamic collections.
- `src/game_states.odin` defines the menu/play state update logic.
- `src/render.odin` draws the current state separately from the update logic.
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
