# SHO-GUN

SHO-GUN is a 2D action platformer about revenge. Fight through dangerous caves with a shotgun and sword. The shotgun's recoil is also a movement tool, so every shot can damage enemies or help you cross a gap. There are no checkpoints: when you die, you start the run over.

Built with [Odin](https://odin-lang.org/) and [raylib](https://www.raylib.com/).

## Requirements

- PC
- [Odin compiler](https://odin-lang.org/)
- Keyboard and mouse

Run commands from the project root so the game can find its assets.

## Build and run
In the project directory, enter the src folder

```powershell
cd src/
```


Run it by:

```powershell
odin run src
```

## Controls

| Input | Action |
|---|---|
| A / D or Left / Right Arrow | Move |
| Space, W, or Up Arrow | Jump |
| Mouse | Aim |
| Left Mouse Button | Fire shotgun or light sword slash |
| Hold Left Mouse Button | Repeating group sword slashes |
| Right Mouse Button | Regular sword slash |
| Q | Switch between shotgun and sword |
| M or Esc | Pause or resume |
| R | Restart the current level |
| E | Return to the title menu from pause, death, or victory |
| Space | Restart from the beginning on the death or victory screen |
| F3 | Toggle debug mode |

## Project notes

- Edit `assets/config/balance.json` to adjust gameplay values, then restart the game.
- Edit `assets/levels/world.ldtk` to work on level layouts.
- See [docs/code-map.md](docs/code-map.md) for a guide to the source files.
- See [docs/gdd.md](docs/gdd.md) for the game design document.
