# Quest & Objective Progression — Analysis

> Status: analysis/reference only. This document records the current implementation and possible improvements. No quest design is approved here and no gameplay code is changed.

## Audit scope and method

Static review of the current `main` branch:
- `items.gd`: quest definitions and required objective counts.
- `main.gd`: quest acceptance, progress checks, turn-in, rewards, HUD display, kill tracking, and save/load.

This is a static code audit, not a runtime playtest. Dialogue clarity, navigation friction, and actual quest pacing still need to be tested in-game.

## 1. Current quest chain

The game currently has five sequential quests assigned by Master Brom:

| Order | Objective | Requirement | Instruction / location |
|---:|---|---:|---|
| 1 | Collect wood | 3 wood | West Forest |
| 2 | Mine stone | 3 stone | Use the pickaxe |
| 3 | Defeat Slimes | 2 Slimes | Northern Swamp |
| 4 | Forge a weapon | 1 sword | Master Brom's anvil |
| 5 | Defeat Golem Bara | 1 boss | Eastern Cave |

The sequence introduces gathering, mining, combat, forging, then a boss encounter. It is a guided tutorial chain rather than a broad quest system.

## 2. Quest lifecycle

The current quest flow is:
1. Player approaches Master Brom and chooses the context action to talk.
2. If the current quest has not been accepted, talking sets `accepted = true` and shows its instruction dialogue.
3. The HUD displays the current objective and progress.
4. When the requirement is met, the player must talk to Master Brom again.
5. The quest is completed, required inventory items are consumed when applicable, a reward is granted, and the next quest becomes available.
6. The player must talk again to accept the next quest.

There is no separate quest log, abandon option, multiple active quests, optional quest category, or independent quest giver in the reviewed implementation.

## 3. Progress tracking rules

Progress is calculated through a shared `count(key)` function:
- Materials: current inventory amount.
- Sword: total number of forged weapons in the weapon list.
- Enemy kills: values stored in the `kills` dictionary.

Important distinctions:
- Wood and stone already in the player's inventory can satisfy their objectives immediately after acceptance. The game does not require those items to be gathered after the quest is accepted.
- Slime and boss kills count only while the matching quest is active. Kills made before accepting the relevant quest do not count.
- The forge objective checks the total number of weapons owned, not whether a sword was forged specifically during that quest.
- Material objectives consume the required amount when the quest is turned in. The sword and kill objectives do not consume the weapon or remove kill history.

The initial kill-tracking dictionary contains Slime and boss counters. It does not contain a Golem Gua quest counter, which is consistent with the current five quest definitions.

## 4. Rewards

On each completed quest:
- Coins increase by `10 + quest_index_after_increment * 5`.
- EXP increases by `30 + quest_index_after_increment * 20`.
- Player HP is restored to maximum.
- The quest index advances and the player must accept the next quest separately.

Because the index is incremented before calculating the reward, the five quest rewards are:

| Quest completed | Coins | EXP |
|---|---:|---:|
| Collect wood | 15 | 50 |
| Mine stone | 20 | 70 |
| Defeat Slimes | 25 | 90 |
| Forge a weapon | 30 | 110 |
| Defeat Golem Bara | 35 | 130 |

These are in addition to rewards earned directly from gathering, enemy kills, or the boss. No separate item reward is granted by quest turn-in in the reviewed logic.

## 5. HUD and guidance

The HUD shows:
- Current quest title when accepted.
- A progress bar and a numeric count.
- A prompt to meet Master Brom when the current quest has not been accepted.
- A completed-quest count while waiting for the next acceptance.
- A final completion message after all five quests.

The HUD does not show a detailed quest description, destination marker, distance to target, optional objectives, or reward preview. The initial dialogue contains short instructions, but the objective panel itself is minimal.

## 6. Persistence

The save data includes:
- Current quest index.
- Whether the current quest has been accepted.
- Inventory and kill counters.
- Other player progression data.

On load, the quest index is clamped to the valid range and the acceptance flag is restored. Inventory and kill counters are restored key-by-key, defaulting missing keys to zero.

This means the current quest stage and progress can survive a normal save/load cycle. There is no reviewed quest-history record, completion timestamp, per-quest reward-claimed flag, or quest data version separate from the main save.

## 7. Main findings

### A. The quest chain is linear and tightly coupled to one NPC

All five quests come from Master Brom, must be completed in order, and require returning to him to accept and turn in objectives.

**Risk:** the world may feel like a sequence of errands centered on one NPC rather than a place with independent activities and discoveries.

### B. The chain teaches the core loop, but does not branch

The sequence introduces resource gathering, combat, forging, and a boss. However, there are no optional paths, alternate solutions, or choices that change later objectives.

**Risk:** once the player understands the tutorial chain, replay value and player agency are limited.

### C. Existing inventory can bypass the intended gathering step

Wood and stone progress is based on current inventory, not items gathered after quest acceptance. This is convenient and avoids forcing redundant work.

**Counterpoint:** if the intention is to teach the player where resources are and how to gather them, pre-existing inventory can bypass that lesson. The design must choose between convenience and tutorial control.

### D. Kill progress behaves differently from material progress

Material and weapon objectives use current ownership; enemy objectives use kills recorded only while the quest is active.

**Risk:** the player may defeat Slimes before accepting the quest and then need to defeat them again. That is a hidden rule unless the dialogue explains it.

### E. The weapon objective checks total weapon count, not quest-specific crafting

The objective checks whether the player owns at least one weapon. It does not record a forge event during the active quest.

**Risk:** the objective may be completed by an already-owned weapon, which can skip the intended forging tutorial. Conversely, if weapons can be removed in a future system, total-count checking may become fragile.

### F. Quest rewards are predictable but not meaningfully differentiated

Rewards increase in a simple linear pattern, and each turn-in also restores HP. The boss quest gives the largest reward, but there are no unique quest reward choices or unlocks in the reviewed turn-in logic.

**Risk:** rewards may feel like routine numeric payouts rather than milestones that change what the player can do.

### G. Quest completion and acceptance require repeated NPC interaction

The player talks to Brom once to accept, again to turn in, and again to accept the next quest.

**Risk:** repeated back-and-forth can become friction, especially if the player must travel a long distance to complete an objective.

**Counterpoint:** the repeated interaction creates a clear tutorial rhythm and keeps the NPC involved. It may be appropriate for a short first-time sequence.

### H. There is no broader quest framework yet

The reviewed implementation is a fixed array of five objectives. There are no side quests, repeatable contracts, quest prerequisites beyond sequence order, branching dialogue outcomes, or multi-part objectives.

**Risk:** adding many quests directly into the current array may become difficult to maintain and may not support richer objective types cleanly.

## 8. Recommendations — proposals, not approved decisions

1. **Keep the five-step chain as the introductory quest sequence for now.** It already introduces the main gameplay pillars. Do not expand the quest count before validating this tutorial.
2. **Make objective rules explicit.** Decide whether pre-owned materials/weapons should count and whether enemy kills before acceptance should count. Display or explain the rule consistently.
3. **Record objective events where ownership checks are insufficient.** For example, a forge-event counter is more precise if the intention is to teach forging during the quest. Only add event tracking where the design requires it.
4. **Improve objective guidance before adding a large quest log.** Clearer location hints and short contextual instructions may solve more than a complex tracking interface.
5. **Consider a small number of optional objectives only after the main chain works.** Optional objectives should add a meaningful choice or reward, not just inflate task counts.
6. **Make milestone rewards distinct when a milestone unlocks something.** A recipe, area access, or useful item could be more memorable than only increasing coins and EXP. These are candidate reward types, not approved additions.
7. **Review the repeated NPC round trips.** Preserve the accept/turn-in ritual if it supports the intended tone; reduce unnecessary trips if testing shows it interrupts play.
8. **Keep quest persistence robust as the system grows.** If branching, repeatable, or optional quests are introduced, use stable quest IDs and explicit completion/claim state rather than relying only on array position.

## 9. Counterargument and scope guardrail

A large quest system with branches, dialogue trees, markers, daily tasks, and many reward types could look like progression, but it would add content and maintenance before the current five-step tutorial is proven to work.

The current simple chain has a real advantage: it is easy to understand, easy to save, and directly introduces the prototype's existing mechanics. Do not replace it with a general quest framework unless future quest requirements actually exceed what the current structure can express.

## 10. Validation required before implementation

- Start a new save and complete all five quests in order.
- Test whether pre-owned wood, stone, and swords satisfy objectives as intended.
- Defeat Slimes and the boss before accepting their quests, then verify the expected progress behavior.
- Leave and reload during an active quest; confirm the acceptance state and progress remain correct.
- Verify that material requirements are consumed exactly once on turn-in.
- Verify each quest reward amount and HP restoration.
- Test whether the player can understand where to go from the dialogue and HUD without external guidance.
- Measure how much time is spent traveling back to Master Brom compared with time spent on the objective.
- Check that the final completed state remains stable after saving and reloading.

## Current conclusion

The current quest system is a compact, sequential tutorial chain of five objectives. It is easy to follow at a code level and persists its current stage, but it has limited player choice and several important tracking rules: materials and weapons are checked by current ownership, while enemy kills are counted only during the matching active quest.

The main priority should be clarifying and validating those rules, then improving objective guidance and milestone rewards only where testing identifies a real weakness. A large quest framework is not justified yet.

## Next analysis topic

**Economy & Reward Progression** — examine coin sources and sinks, material value, forge costs, purchase/sale systems, and whether rewards create meaningful spending decisions.
