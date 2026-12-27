# Resource & Gathering Progression — Analysis

> Status: analysis/reference only. Findings are based on static review of the current `main` branch. Recommendations are proposals, not approved designs. No gameplay code is changed by this document.

## Audit scope

Reviewed:
- `main.gd`: resource target spawning, gathering interaction, node HP/damage, inventory rewards, and respawn.
- `items.gd`: material definitions, tiers, node HP values, and forge material list.
- `world.gd`: current resource-area geography and visual environment.
- `forge.gd`: material demand and three-material recipe.

This is a static source review. No runtime tests, gathering-time measurements, or player-economy simulations were performed.

## 1. Current resource catalogue

| Resource | Tier | Node HP | Current role |
|---|---:|---:|---|
| Kayu | 0 | 3 | Quest material; gathered from trees |
| Batu | 0 | 3 | Basic forge material |
| Besi | 1 | 4 | Higher-tier forge material |
| Emas | 2 | 5 | Higher-tier forge material |
| Kristal | 3 | 6 | Higher-tier forge material |
| Inti Bara | 4 | 8 | Highest-tier forge material; also boss reward |

The forge accepts `batu`, `besi`, `emas`, `kristal`, and `inti`. Wood is not in the forge's `ORES` list.

The material tier currently affects:
- The forge's average-tier calculation.
- The displayed material identity when it becomes the dominant ingredient.
- Material color and rarity presentation.
- EXP gained from gathering: `8 + material tier * 4`.

## 2. Resource placement in the current world

The current startup setup creates fixed resource targets:
- 8 wood nodes in the western forest.
- 6 stone nodes in the eastern mine area.
- 4 iron nodes in the cave.
- 3 gold nodes deeper in the cave.
- 2 crystal nodes farther into the cave.
- 1 Ember Core node near the boss arena.
- The boss also awards one Ember Core when defeated.

The world layout visually separates the forest, mine, and cave. Higher-tier ore nodes are placed deeper into the cave, creating a basic spatial progression.

Important distinction: the code uses fixed target positions. The environment's decorative trees and rocks are not automatically gatherable resources unless a corresponding target is spawned in `main.gd`.

## 3. Gathering interaction and tool behavior

The action system selects:
- Axe for wood.
- Pickaxe for non-wood resource nodes.
- Sword for enemies when a weapon is equipped; otherwise the fallback is an axe.

However, the reviewed impact calculation applies a fixed damage value of 1 to every non-enemy resource node. The selected axe or pickaxe does not currently contribute a different gathering-damage value.

No gathering-tool tier, durability, mastery, or upgrade progression was found in the reviewed source.

**Finding:** tool selection currently communicates the correct action visually, but it does not create a meaningful efficiency progression for gathering.

## 4. Node durability, respawn, and resource supply

Each material node uses its material definition's HP:
- Wood and stone: 3 hits at current gathering damage.
- Iron: 4 hits.
- Gold: 5 hits.
- Crystal: 6 hits.
- Ember Core: 8 hits.

After a resource node is depleted:
- One unit of that material is added to inventory.
- Gathering EXP is awarded.
- The node is hidden and its respawn timer is set to 8 seconds.
- Once the timer ends, its HP is restored and it reappears at its original position.

This means the current resource supply is renewable and location-based. The source does not show a finite deposit, node depletion state saved across sessions, or a resource respawn schedule that varies by material tier.

## 5. Relationship with forging

A forge attempt requires exactly three ore materials selected from the forge list. The player can use repeated copies of the same ore or mix different tiers.

The forge's tier is calculated from the rounded average of the three selected material tiers. The dominant material determines the displayed weapon material identity when counts are tied by frequency and tier.

Consequences:
- Higher-tier materials are valuable because they raise the average forge tier.
- Lower-tier materials can dilute the average tier when mixed with higher-tier materials.
- The player has no other major material sink shown in the reviewed forge path.
- The Ember Core is especially important because it is the only tier-4 material and comes from both a fixed cave node and the boss reward.

The current system therefore has a direct resource-to-forge relationship, but not a broad crafting economy.

## 6. Main findings and risks

### A. Gathering tools do not provide efficiency progression

The axe and pickaxe are selected according to node type, but all resource nodes receive the same one-point hit damage.

**Risk:** the player does not feel stronger or more efficient at gathering as progression advances. Higher-tier resources take longer only because their node HP is higher.

### B. Resource difficulty is mostly distance and hit count

Higher-tier ores are placed deeper in the cave and have more HP. There are no reviewed player-level requirements, tool requirements, mining skill checks, or resource-specific hazards that govern access.

**Risk:** spatial placement alone may not provide enough progression once the cave is reached.

### C. Eight-second respawn makes supply effectively renewable

All depleted resource nodes use the same 8-second respawn delay, regardless of material.

**Risk:** high-tier material supply may be limited more by travel and hit count than by scarcity. This could undermine the intended value of rare materials, depending on actual gathering routes and player behavior.

Counterpoint: fast respawn can reduce frustrating waiting and is useful in a small prototype. It should not be changed solely because it is simple.

### D. Material tiers are not supported by multiple resource uses

The forge is the primary consumer of ore materials. Wood and stone also support early quests, but no broader recipe network was found in the reviewed code.

**Risk:** resource value becomes almost entirely equivalent to its forge contribution. Once the player has a preferred weapon tier, gathering may feel repetitive.

### E. The current map has a small fixed number of resource targets

The source spawns a limited set of nodes at fixed coordinates. The forest has multiple wood targets, while cave ore targets are fewer and placed along a deeper route.

**Risk:** repeated loops may become predictable, and a small number of high-tier nodes may become a bottleneck—or, with the short respawn, an easy repeated farming route.

### F. Gathering EXP also contributes to character leveling

Every gathered material grants EXP according to its tier. This connects resource collection to player progression, not only forging.

**Risk:** if high-tier nodes can be farmed safely and repeatedly, gathering may become an efficient leveling method even when the player is not engaging with combat or quests. This requires measurement, not assumption.

## 7. Recommendations — proposals, not approved decisions

1. **Validate gathering efficiency before adding a tool-upgrade system.** Measure hits and elapsed time per material type, then determine whether gathering currently feels too slow or too trivial.
2. **Give gathering tools a clear progression role only if needed.** A tool upgrade should change a meaningful outcome—such as gathering efficiency or access—not merely add another inventory number.
3. **Review respawn timing by resource tier and world scale.** Do not automatically make rare nodes slow to respawn; test whether scarcity improves decisions without creating idle waiting.
4. **Give materials more than one meaningful use only where the game needs it.** Additional recipes should create decisions, not just consume inventory for its own sake.
5. **Make access progression legible.** If deeper resources are intended to require preparation, communicate the requirement clearly and ensure it is supported by actual mechanics.
6. **Preserve the distinction between decorative scenery and harvestable nodes.** If more trees or rocks become interactive later, consider performance and target-management costs before multiplying active nodes.
7. **Check EXP efficiency across activities.** Compare EXP per minute from gathering, normal enemies, bosses, and quests before changing material EXP values.

## 8. Counterargument and scope guardrail

A large gathering system with tool tiers, durability, resource rarity, deposits, respawn rules, and many crafting recipes may sound deeper, but it can also create unnecessary grind and more balancing work. The current prototype may benefit more from a small number of clearly differentiated resources and a reliable gathering loop than from a complex simulation.

Do not add tool durability, random node quality, finite deposits, or a large recipe tree until testing proves the existing loop needs them.

## 9. Validation required before implementation

- Confirm the exact number and positions of active resource nodes in the current startup world.
- Measure time-to-gather and hits required for each resource.
- Measure gathering EXP per minute against combat and quest EXP.
- Test how quickly a player can collect three high-tier materials through repeated routes.
- Determine whether the 8-second respawn timer makes rare materials too available.
- Check whether any other scripts or scenes consume wood, stone, or ores beyond the reviewed forge and quest flows.
- Test inventory and save/load behavior after repeated gathering and forging sessions.
- Verify whether the current cave layout creates a meaningful risk/reward trade-off or only adds travel time.

## Current conclusion

The prototype has a simple resource progression based on material tiers and cave depth. Its main weakness is that gathering itself does not progress: the axe and pickaxe are action selectors, resource nodes all take one damage per hit, and all nodes respawn after the same short delay. Resource progression is therefore mostly about reaching and repeatedly harvesting fixed locations, then spending three ores at the forge.

The next step should be to validate gathering speed, material availability, and EXP efficiency before deciding whether tool upgrades, scarcity rules, or additional crafting uses are justified.

## Next analysis topic

**Combat & Enemy Progression** — examine enemy placement, HP/damage growth, aggro behavior, rewards, boss structure, and how combat difficulty relates to player and equipment progression.
