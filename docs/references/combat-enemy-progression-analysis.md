# Combat & Enemy Progression — Analysis

> Status: analysis/reference only. This document records the current implementation and proposals for later review. No gameplay code is changed and no proposed mechanic is approved by this document.

## Audit scope and method

Static review of the current `main` branch:
- `items.gd`: enemy definitions, HP, damage, speed, respawn, and quest targets.
- `main.gd`: enemy placement, detection/chase, contact damage, player defeat handling, kill rewards, and quest kill counting.
- `character.gd`: player swing timing and animation trigger.

This is a code audit, not a runtime playtest. Actual difficulty, hit reliability, and player experience still require testing.

## 1. Current enemy roster

| Enemy | HP | Contact damage | Movement speed | Respawn | Current role |
|---|---:|---:|---:|---:|---|
| Slime | 3 | 1 | 2.5 | 8 s | Early enemy in the northern swamp |
| Golem Gua | 14 | 2 | 1.8 | 15 s | Stronger cave enemy |
| Golem Bara (boss) | 50 | 3 | 1.7 | 60 s | Current main boss |

These values are fixed in `Items.ENEMIES`. They do not scale with player level.

## 2. Enemy placement

The current world setup spawns:
- 4 Slimes around the swamp at approximately `(-6, -36)`, `(5, -39)`, `(0, -45)`, and `(-10, -44)`.
- 3 Golem Gua enemies in the cave at approximately `(46, 0)`, `(58, 2)`, and `(66, 0)`.
- 1 Golem Bara boss at approximately `(75, 0, 0)`.

The progression is primarily geographical: the player encounters the swamp enemy group earlier, then stronger enemies in the cave, with the boss at the far end.

There is no reviewed enemy-level requirement or player-level gate attached to these encounters.

## 3. Current enemy behavior

All three enemy types share the same basic update logic:
1. Measure distance from enemy to player.
2. If the player is within 7 world units, move toward the player.
3. If the player is farther away, move back toward the enemy's original spawn position.
4. Stop moving when within a type-dependent distance:
   - Normal enemies: 1.2 units.
   - Boss: 2.0 units.
5. Deal contact damage when close enough, subject to a 1.4-second attack timer.

The boss has a larger visual scale and a larger stopping/attack distance, but it does not have a separate behavior pattern in the reviewed logic.

No separate patrol, alert, wind-up, attack, recovery, stagger, retreat, or phase states were found. The current enemy behavior is a simple proximity chase followed by periodic contact damage.

## 4. Player combat interaction

The player begins a swing through the character animation system. The swing animation lasts 0.8 seconds, and the hit event is emitted at approximately 0.52 seconds. The player cannot move while the swing is active.

The action system chooses the nearest target in interaction range. Enemy damage is applied when the animation reaches its hit event and the target is still within the impact distance.

The enemy does not show a distinct reviewed reaction state after being hit. The shared target feedback is a brief scale change and debris effect. The enemy health bar is shown for the last enemy target tracked by the HUD.

## 5. Rewards and quest connection

| Enemy | EXP | Coins | Additional reward |
|---|---:|---:|---|
| Slime | 10 | 1 | Counts toward the Slime quest while that quest is active |
| Golem Gua | 15 | 3 | No dedicated quest target in the current quest list |
| Golem Bara | 100 | 30 | 1 Ember Core; counts toward the boss quest |

Enemy rewards are fixed. There is no reviewed reward scaling based on player level, enemy level, or combat performance.

The quest chain includes a Slime objective requiring two kills and a boss objective requiring one boss kill. Golem Gua is currently an optional combat encounter rather than a quest requirement.

Kill tracking is narrow: the code increments a kill counter only when the active quest's target matches the defeated enemy. The initial kill dictionary includes Slime and boss, but not Golem Gua.

## 6. Defeat and respawn behavior

When an enemy is defeated, it is hidden and its respawn timer begins. On respawn, its HP is restored and it returns to its original position.

When the player's HP reaches zero:
- HP is restored to the player's current maximum.
- The player is moved back to the village spawn.
- The active swing and pending target are cleared.
- A short defeat message is shown.

The reviewed defeat path does not subtract coins, EXP, inventory, or equipment. It also does not record a death count or use a checkpoint system.

## 7. Main findings

### A. Enemy variety is currently mostly numerical

The three enemy types differ in HP, contact damage, speed, respawn time, visual scale, and location. Their core behavior remains the same.

**Risk:** combat encounters may feel like the same interaction with enemies that take longer to defeat, rather than distinct challenges.

### B. The boss is currently a larger, stronger version of the normal chase enemy

The boss has more HP, higher contact damage, a larger stopping distance, and a longer respawn. It does not have a separate attack pattern, phase change, arena mechanic, or readable warning sequence in the reviewed logic.

**Risk:** the boss may feel like a damage/HP check instead of a distinct milestone.

### C. Aggro and leash behavior are simple

Enemies react based on a single 7-unit distance check. When the player moves outside that distance, enemies return toward their original position.

**Risk:** the player may not understand why an enemy stops pursuing, especially if the boundary is not communicated. The behavior also gives every enemy the same detection rule.

### D. Enemy difficulty is not connected to player progression

Enemy stats are fixed and there are no enemy levels or explicit area-level requirements in the reviewed definitions.

**Risk:** player level and equipment can make encounters trivial or unexpectedly difficult, depending on when the player reaches an area. This is not automatically a problem: fixed geographical difficulty can be clearer than hidden level scaling, but the intended progression bands must be defined.

### E. Contact damage has limited readability

Enemies damage the player when close enough and their attack timer expires. No separate wind-up cue, attack animation event, or attack-area indicator was found in the reviewed enemy logic.

**Risk:** damage may feel automatic rather than avoidable, particularly when several enemies approach at once.

### F. Defeat has almost no persistent consequence

The player returns to the village with restored HP, while the reviewed path does not remove progress or resources.

**Risk:** combat failure may have little consequence. Counterpoint: a forgiving defeat rule can be appropriate for an early prototype and avoids frustrating resource loss. A penalty should not be added without deciding what experience the game is meant to create.

### G. Enemy rewards are not yet a complete progression structure

Slime and Golem Gua rewards are modest fixed amounts, while the boss gives a much larger fixed reward and a unique material. There is no reviewed drop table, enemy-specific equipment reward, or reward scaling.

**Risk:** combat may become an EXP/coin farming loop rather than a source of varied progression decisions.

## 8. Recommendations — proposals, not approved decisions

1. **Keep geographical difficulty as the baseline unless testing proves it insufficient.** Fixed area strength can make exploration readable; do not add automatic level scaling by default.
2. **Differentiate enemy roles before adding more enemy count.** A new enemy should create a distinct player-facing challenge, not only a different HP value.
3. **Give the boss one or two clear, learnable mechanics before adding multiple phases.** The goal is to make the encounter distinct, not merely longer.
4. **Improve attack readability before increasing damage.** Players should be able to understand when an enemy is about to deal damage and why they were hit.
5. **Review enemy pursuit boundaries.** Decide whether each enemy should guard a small territory, pursue farther, or return home, then communicate that behavior consistently.
6. **Connect combat rewards to the broader progression loop.** Ensure rewards give players a meaningful reason to fight without making combat the only efficient way to level.
7. **Decide the intended defeat philosophy.** Keep the current forgiving return-to-village behavior if low-friction experimentation is the goal; only add a penalty if it serves a clear design purpose.
8. **Track encounter data before tuning numbers.** Record time-to-defeat, damage received, player level, equipped weapon strength, and EXP/coins earned per encounter.

## 9. Counterargument and scope guardrail

Adding complex enemy AI, multiple attack patterns, status effects, elite variants, and boss phases can create more content, but it also increases animation, UI, testing, and balancing costs. The current prototype has only three enemy types. Building a large combat framework before the basic encounter loop is tested would be premature.

A better next step is to make the existing three roles understandable and measurably different, then expand only where playtesting identifies a real gap.

## 10. Validation required before implementation

- Test each enemy at several player levels and equipment strengths.
- Measure time-to-defeat and player damage received for each enemy.
- Verify whether the 7-unit pursuit boundary behaves consistently around obstacles and cave entrances.
- Test simultaneous encounters and determine whether multiple contact-damage timers create unavoidable damage.
- Confirm the player's hit event always occurs once per swing and only affects the intended target.
- Measure EXP and coin gain per minute from Slime, Golem Gua, boss, gathering, and quests.
- Test whether the boss can be defeated through the same interaction as a normal enemy without learning a distinct mechanic.
- Verify enemy respawn and player defeat behavior across save/load and scene reloads.

## Current conclusion

The prototype has a working basic combat loop: enemies detect the player nearby, approach, deal periodic contact damage, can be hit during the player's swing event, respawn after defeat, and grant fixed rewards. Its main limitation is enemy identity: Slime, Golem Gua, and Golem Bara mostly share the same behavior and differ primarily through numbers and placement.

The most important next improvement is not adding many enemies or inflating stats. It is establishing distinct, readable enemy roles and a boss encounter that tests something beyond damage output. This should be validated through playtests before any implementation is approved.

## Next analysis topic

**Quest & Objective Progression** — examine the current quest chain, completion checks, reward structure, kill tracking, and how objectives guide the player through the world.
