# Attribution

All third-party assets, and tools used in this project that were not created by me.

## Engine & Libraries
| Name | Source | License |
|---|---|---|
| Odin | https://odin-lang.org/ | BSD-3-Clause |
| raylib | https://www.raylib.com/ | zlib/libpng |

## Art 
*No external art assets used yet — TBD as assets are sourced.*

| Asset | Source | Author | License |
|---|---|---|---|
| *(example)* | *(link)* | *(creator name)* | ** |
| Weapons Pack | https://asgaard42.itch.io/pixel-weapons-pack | Asgaard42 | ** |
| Medieval Fantasy Character Pack | https://oco.itch.io/medieval-fantasy-character-pack | OcO | ** |
| Fire Pixel Bullet 16x16 | https://bdragon1727.itch.io/fire-pixel-bullet-16x16 | bdragon1727 | ** | 
| Retro-Impact effect | https://bdragon1727.itch.io/retro-impact-effect-pack-2 | bdragon1727 | ** | 
| Effects and PX pixel | https://bdragon1727.itch.io/effect-and-fx-pixel-part-1 | bdragon1727 | ** | 
| Effect and FX Pixel Part 12 | https://bdragon1727.itch.io/effect-and-fx-pixel-part-12 | bdragon1727 | ** | 
| 2d Sword Combat FX | https://particleforgevfx.itch.io/2d-sword-combat-vfx-particle-prefabs | ParticleForgeVfx | ** | 
| Sword Slash | https://spikerman.itch.io/sword-slashes | SpikerMan  | ** | 
| Pixel Fantasy Caves | https://szadiart.itch.io/pixel-fantasy-caves | Szadi art | ** |
| Spikes | https://omniclause.itch.io/spikes | Omniclause | ** |
| Bosses - Gollux | https://admurin.itch.io/bosses-gollux | Admurin | ** |
| Free Rotating Key - Animated Pixel Art | https://frakassets.itch.io/free-rotating-key | frakassets | ** |
| 2D Health & Ammo Pickups | https://fightswithbears.itch.io/2d-health-and-ammo-pickups | fightswithbears | Creative Commons Zero v1.0 Universal |
| AW Fire Demon: Complete Pack | https://artistworld.itch.io/aw-fire-demon-complete-pack | artistworld | ** |


## Audio 
*No external audio assets used yet — TBD as assets are sourced.*

| Asset | Source | Author | License |
|---|---|---|---|
| DEVIL TOWER RPG MUSiC | https://surt-r.itch.io/devil-tower-bgm | Surt R. | Creative Commons Attribution_ShareAlike v4.0 International |
| UI Universal Soundpack | https://cyrex-studios.itch.io/universal-ui-soundpack | Nathan Gibson | License: Attribution 4.0 International (CC BY 4.0) | 
| 400+ Sounds Pack | https://ci.itch.io/400-sounds-pack | Chequered Ink | Creative Commons CC0 / Public Domain
| Snakes Second Authentic Gun Sounds | https://f8studios.itch.io/snakes-second-authentic-gun-sounds-pack | 	SnakeF8 | ** | 
| 086553_Bullet Hit | https://pixabay.com/sound-effects/film-special-effects-086553-bullet-hit-39853/ | Freesound Community | ** |
| Impact Thud | https://pixabay.com/sound-effects/film-special-effects-impact-thud-291047/ | Universfield | ** | 
| Punch Impact Hit | https://pixabay.com/sound-effects/film-special-effects-punch-impact-hit-567196/ | Universfield | ** | 
| Swinging staff whoosh (strong) 08 | https://pixabay.com/sound-effects/film-special-effects-swinging-staff-whoosh-strong-08-44658/ | Nightflame (Freesound) | ** |



## Fonts
*No external fonts used yet — TBD.*

| Font | Source | License |
|---|---|---|

## Code / AI Usage

**Model used:** GitHub Copilot

- I used Copilot to help understand and implement the shotgun's firing, recoil, and ammo behavior. I chose how those mechanics should work in the game and refined them as the project changed.
- Copilot helped draft Odin tests and explain compiler or syntax errors. The tests and builds were used to check changes, and failures sometimes showed that an assumption or an older test expectation needed to be revisited.
- I provided the boss sprite guide and used Copilot's help to connect its frame timings and hitboxes to the game. I also directed changes to enemy behavior, such as how Knights, Sorcerers, and the boss should react to the player.
- I used Copilot to work through LDtk loading, sprite animation, and collision issues, including the differences between walls, one-way platforms, spikes, and projectile hitboxes. I still made the level layouts and decided what I wanted those systems to do.
- Copilot also helped with debugging and follow-up features such as the boss health bar, menus, music, and death and victory screens. I described the intended behavior, then asked for adjustments when the result did not match what I wanted.

Copilot was a development aid, not a replacement for my decisions. I chose the features, supplied assets and design details, and guided revisions. I also learned that accepting help without understanding how systems connect can make later changes harder, so I need to spend more time reading, testing, and documenting the code myself.


---
