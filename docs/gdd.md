# SHO-GUN - Game Design Document

**Student Name:** Aliseena Ahmar - 100870078

**Repository Link:** https://github.com/aliseena-a/SHO-GUN.git

---

## Description

Betrayed and left for dead, you are revived by rage alone. Weakened, but armed with a shotgun and sword, you cut and blast your way back through those who wronged you, knowing that if you fall again, you start from nothing.

**Genre:** 2D action melee/shooter

---

## Core Gameplay Loop

### The Gameplay Loop
The player fuses offense and mobility through weapon recoil. The shotgun is not just a ranged weapon, it is the player's only means of fast traversal: firing pushes the weakened character's body forward or backward depending on aim direction. Levels, encounters, and damage-avoidance are all built around this recoil-as-movement loop rather than a conventional jump/dash kit. In combat, enemies are grouped by weakness (sword-only, gun-only, or vulnerable to both), so the player must read each encounter and switch stance mid-fight instead of relying on one weapon throughout. There are no checkpoints or extra lives beyond, dying sends the player back to the very begi  nning of the game, not the level, making every run feel irreversible.

### Primary Mechanics
- **Sword** — melee attacks and parry/block for defense; short-range but no ammo cost.
- **Shotgun** — ranged damage and the core movement tool; firing while aiming down pushes the player up/forward, firing while aiming away from a ledge propels them across gaps.
- **Weapon-locked enemies** — enemies are only damaged by a specific weapon (sword, gun, or either), forcing constant weapon-switch decisions.

### Secondary Mechanics
- Limited shotgun ammo/cooldown, to keep recoil-traversal meaningful rather than spammable.
- Permadeath-to-start across multiple levels of increasing difficulty, leading to a final confrontation.
- Level obstacles that interact with recoil movement (gaps, ledges, etc.).

### Tertiary Mechanics
- Final boss with multiple forms and level changes as the fight progresses.
- Quick-time events during fights (stretch feature — undecided).

---

## MDA Framework

### Mechanics
Sword melee/parry, shotgun ranged attack + recoil-based movement, weapon-locked enemy types, limited shotgun ammo/cooldown, permadeath-to-start across multiple levels, a multi-form boss encounter.

### Dynamics
Players oscillate between melee and ranged stances as they read enemy vulnerabilities mid-fight. Recoil creates a rhythm of aggressive forward pushes and defensive retreats, letting skilled players chain shots to traverse gaps and reposition in combat simultaneously. Because death resets progress to the very start, tension and caution build the further a player gets, encouraging more deliberate play in later levels.

### Aesthetics
Challenge and tension (permadeath stakes), Sensation (very noticeable feedback from sword/shotgun impacts and recoil movement), and Narrative (a minimally-told revenge story) are the primary pleasures the game targets.

---

## Player Experience

### How should they feel? (Leblanc's Taxonomy)
Primarily **Challenge** and **Sensation** — the constant threat of restarting from zero should keep players tense and deliberate, while sword/shotgun impacts and recoil movement should feel punchy and satisfying. **Narrative** plays a smaller supporting role through the revenge framing.

### Game Inspirations
- OvO flash game on CoolMathGames 
- Getting Over It With Bennett Foddy


### Non-Game Inspirations
- n/a


### Target Audience (Bartle's Taxonomy)
- likely **Killers/Achievers** given the combat focus and permadeath stakes

### Progression Over Time
Player power/skill is expected to grow through practice of weapon-switching and recoil movement rather than stat upgrades, while levels increase in difficulty and enemy variety, culminating in a multi-form final boss.

### Themes
- Betrayal and Revenge
- Irreversible Consequences


### Platform & Tools
PC. Built in Odin with Raylib. Git for version control, Photoshop (or similar) for art assets.

### Anything else unusual that needs explaining
The shotgun's dual role as both the primary damage tool and the only means of movement is the core design pillar — the game has no separate jump or dash. All traversal challenges are built to be solved through aimed shots.

---

## Scope & Cut Line

**Scope status: LOCKED .** The features listed as in scope below define the agreed project boundary. Adding, removing, or changing a feature requires a conversation and agreement before implementation; a code commit alone does not change this scope.

| Rank | Feature | Status |
|---|---|---|
| 1 | Sword + shotgun combat (attack, parry, recoil-movement) | **In scope — core** |
| 2 | Weapon-locked enemy types (sword-only / gun-only / both) | **In scope — core** |
| 3 | Permadeath-to-start across multiple levels | **In scope — core** |
| 4 | Recoil-based traversal (basic version: recoil = directional push) | **In scope — core** |
| 5 | Boss with multiple forms + level changes | **In scope — core** |
| 6 | Level obstacles | **In scope — core** |
| — | **— cut line — everything below is out of scope —** | |
| 7 | Quick-time events | **Out of scope** |
| 8 | Full cutscene/dialogue narrative delivery | **Out of scope** — use minimal text/environmental storytelling instead |
| 9 | Time-limited stages | **Out of scope** |

The current source demo is an architecture checkpoint, not a claim that every in-scope feature is implemented: it demonstrates entity structs stored as game data, a menu/play state transition, and separate update and render passes. Basic jumping and platforms are temporary prototype scaffolding; they do not replace the in-scope shotgun recoil traversal, which remains planned for implementation.