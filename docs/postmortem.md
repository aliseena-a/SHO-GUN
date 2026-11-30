# Project Postmortem

## Project summary

SHO-GUN is a 2D platformer made with Odin, raylib, and LDtk. Its central idea is a shotgun whose recoil can damage enemies and move the player. The sword provides a close-range alternative, while Knight and Sorcerer enemies create different combat situations. The game has three levels connected by portals.

## What went well

- The shotgun recoil became a distinctive mechanic because each shot can help reposition the player as well as damage enemies.
- Combining the shotgun and sword gives combat more variety. Sorcerer homing orbs and enemy behaviors add further challenge.
- LDtk made it practical to build and revise level layouts, portals, player starts, platforms, walls, and spikes.
- Iterative playtesting and feedback helped identify concrete improvements, including larger-level bounds, missing spike art, and a clearer health display.
- Focused Odin tests helped verify gameplay behavior and catch regressions while features were being added.

## Development highlights

- Added player movement, gravity, jumping, weapon aiming, animation, and screen shake.
- Built shotgun combat around multiple pellets and recoil, then added sword slashes with light, regular, and held group attacks.
- Made shotgun pellets pass through one-way platforms like the Sorcerer orbs while still colliding with solid walls.
- Added Knight enemy states and balance settings, along with Sorcerer homing orbs and behavior changes: gravity, stopping to cast, slowly backing away, and staying on platforms.
- Moved gameplay tuning into an external JSON balance file so values such as health, movement speed, enemy stats, and weapon behavior can be adjusted separately from game logic.
- Built LDtk loading for world tiles, walls, one-way platforms, enemies, portals, player starts, and spike hazards. Portal starts account for which level the player came from, including two distinct return routes into Level 0.
- Added spike damage using IntGrid value 3, then loaded the separate spike tile layer and tileset so the hazards are visible as well as functional.
- Added drop-through behavior for one-way platforms, a debug mode on F3, and a three-health HUD with the four-state player icon, health sprites, damage shake, and low-health flicker.

## Challenges and changes in direction

- Portal transitions initially failed when the destination did not contain a `PlayerStart` with a `spawn_destination` matching the level the player came from. Level 0 also needed two starts because it is reached from two different routes.
- The larger LDtk levels exposed assumptions that the game world was always 960x540. Player movement and shotgun pellets used window bounds, so behavior broke outside that area. The relevant limits were changed to use the active level size.
- Level collision and visual art are separate LDtk data. Spike IntGrid cells could damage the player while the visual spike tiles remained invisible until their own layer and tileset were loaded.
- Level 1 and Level 2 were checked when sprites seemed missing. At that time, neither level had Enemy1 or Enemy2 entities, so enemy sprites could not appear there until enemies were placed. The tile artwork and gameplay bounds were separate issues.
- Ramp support was added and later removed at the user's request. The training dummy was also removed to keep it out of the game.

## Results

The project now has a playable combat loop, two weapon styles, Knight and Sorcerer behaviors, a three-level portal flow, LDtk collision and artwork loading, spike hazards, and one-way platforms. The player starts with three health points, displayed with the provided sprites. The F3 debug view shows runtime information and collision outlines.

## Lessons learned

- Treat screen dimensions and world dimensions as different things. Test movement, camera behavior, and projectiles in every level size.
- Test both the collision data and the visual layers when adding LDtk features.
- Use LDtk identifiers and destination fields deliberately; levels with multiple entrances need explicit spawn routing.
- Keep shared effects such as player damage in one place so health, invulnerability cooldown, and UI feedback stay synchronized.
- Confirm whether missing sprites are caused by rendering, bounds, or simply absent level entities before changing assets or code.
- Revisit prototypes when they no longer fit the desired game. Removing ramps and the training dummy was preferable to maintaining features the user no longer wanted.

## Planned improvements

- Add an ammo counter so players can tell how many shotgun shots remain.
- Improve UI readability and add a clear indicator when switching between the sword and shotgun.
- Review boundaries and camera framing so ammo and important sprites remain visible.
- Add more obstacles and finish filling out the levels.
- Place enemies in Levels 1 and 2 if those levels are intended to have enemy encounters.

## Features to keep

- Keep the shotgun recoil mechanic because it supports both combat and movement.
- Keep the sword-and-shotgun combination and Sorcerer homing orbs because they make combat more varied.
- Keep the LDtk workflow and portal progression, with explicit tests for level dimensions and spawn destinations.
