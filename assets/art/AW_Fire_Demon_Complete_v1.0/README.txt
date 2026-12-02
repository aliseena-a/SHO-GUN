AW - FIRE DEMON: COMPLETE PACK
by artistworld

Big fire demon enemy / boss for side-view 2D games: 10 animations, 116 frames, variable frame timing.
Palettes: Ember, Azure, Venom, Obsidian. With FX, No FX and FX-only layers, separate shadow.

------------------------------------------------------------
SIZE
------------------------------------------------------------
Character: ~80 px tall. Cells: 128x112 (Idle, Run, Hurt, Walk, IdleToRun, RunToIdle, Taunt), 200x112 (Attack, Attack2), 160x112 (Death).
Recommended tiles: 16 or 32 px. Looks right in games rendered at 320x180, 384x216, 480x270 or 640x360
(scale up by whole numbers).
Suggested collision: about 40x60 px at the feet pivot (exact per-frame boxes in Data/demon.json).

------------------------------------------------------------
FOLDERS
------------------------------------------------------------
<Palette>/With_FX/Strips/   one horizontal strip per animation (equal cells, 1 row)
<Palette>/With_FX/Frames/   the same as single PNG frames
<Palette>/With_FX/Sheet.png all animations, one row each (row layout in Data/demon.json)
<Palette>/No_FX/            same structure, body only
<Palette>/FX_Only/          effect layer only (same cells and pivot)
Shadow/Strips/              shadow strips (same for every palette)
Previews/       one GIF per animation (3x, real timing)
Data/demon.json frame times, pivot, loops, hurtbox / hitbox per frame
Animation_Guide.txt   frame-by-frame notes (impact frame, cancel window, run speed)
Palettes.png   the colors
Godot/          ready-made SpriteFrames (.tres) + example scene (tested in Godot 4.7.2)

------------------------------------------------------------
HOW TO IMPORT
------------------------------------------------------------
1. Nearest-neighbour / point filtering, no compression, no mipmaps.
   Godot 4: Project Settings > Rendering > Textures > Default Texture Filter = Nearest.
2. Slice each strip by its cell size (in the file name: _<W>x<H>_<N>f).
3. Use the per-frame ms in Animation_Guide.txt / demon.json (or about 10 fps if your engine needs a fixed rate).
4. Place the node at the feet pivot (59, 108 inside the cell). All animations line up.

All sprites: PNG, transparent background, no semi-transparent pixels.
Version 1.0. More: https://artistworld.itch.io
License: see LICENSE.txt
