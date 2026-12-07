# Project Postmortem

## Mechanic

SHO-GUN is a 2D action platformer where the shotgun's recoil is also a movement tool, and the sword gives the player a close-range option.

## Course patterns and techniques

- **AI decision-making:** I used states to organize enemy behavior. A Knight can patrol, chase, attack, get hurt, or die depending on what is happening in the game. This gave me a clear way to decide what an enemy should do in different situations. The boss needed more involved behavior, but the same idea helped keep its movement and attacks organized.
- **LDtk and sprite rendering:** I used LDtk to build levels and place entities such as enemies and player starts, then used sprite sheets for animations. Keeping level layout in LDtk meant I could change the level without rebuilding it all in code. I also looked back at side quests like Ninja Village as references for what I had learned before, while adapting those lessons to this project.
- **Collision:** I had to treat walls, platforms, hazards, projectiles, and enemy hitboxes differently. For example, a projectile should stop at a wall but pass through a one-way platform. Separating those cases helped movement and combat behave more consistently.

## What went well

- The shotgun recoil became a distinctive mechanic because each shot can help reposition the player as well as damage enemies.
- Combining the shotgun and sword gave combat more variety. Different enemy behaviors and the boss also gave me a reason to use both weapons.
- I got the main pieces working together, including LDtk levels, enemy behaviors, the weapons, and a final boss. I also made changes based on what felt wrong during play, such as making the boss harder to avoid and showing its health during the fight.

## What did not go well

- After checkpoint 5, I became more reliant on AI. At first, I mostly used it to help me understand the code, but later I started accepting more suggestions without taking enough time to understand how the systems connected. I also became reluctant to make changes and lost track of how parts of the game interacted. For example, a hit on the boss could involve weapon collision, boss health, hurt or death animations, and the health bar. When something went wrong, I had to trace those connections again, and I felt less confident making changes myself.
- I mostly followed ideas as they came up. That made the code harder to understand as the project grew, and I had to organize parts of it later.
- I spent more time on rendering and balancing than I intended, including designing levels in LDtk, finding assets, and making them work in the game. Tuning enemy, projectile, and player values was also tedious. As a result, I did not get to ideas I wanted to implement, such as dialogue and more level changes.
