# Equipment Progression — Analysis

> Status: analysis/reference only. This document does not approve a redesign or authorize implementation. No gameplay code is changed by this analysis.

## Audit scope and evidence

Reviewed the current `main` branch source:
- `items.gd`: material tiers, rarity/quality labels, and forge result calculation.
- `forge.gd`: material selection and the forging minigame.
- `main.gd`: weapon inventory, equipment selection, damage calculation, rewards, and save/load.
- `character.gd` was previously reviewed for character appearance/outfit handling; outfits are visual customization, not stat-bearing armor in the current system.

This is a static code review. It does not establish runtime balance, actual player experience, or performance.

## 1. Existing equipment structure

### Weapons

The current equipment system stores forged weapons in the `weapons` array. Each weapon contains:
- `name`
- `ore` (dominant material)
- `tier`
- `quality`
- `dmg`

The player can view the weapon list in the inventory and equip a selected entry. The currently equipped weapon is saved and restored.

### Other equipment categories

- Armor: no stat-bearing armor equipment was found in the reviewed code.
- Accessories: no accessory equipment system was found.
- Outfits: selectable cosmetic appearances exist, but they do not currently provide equipment stats.
- Gathering tools: pickaxe, axe, and hammer are selectable tools for actions; they are not part of the forged weapon progression and do not have a tier-upgrade system in the reviewed implementation.

**Finding:** current equipment progression is effectively weapon-only. Cosmetic outfits and gathering tools should not be counted as armor/accessory progression.

## 2. How forging determines a weapon

The player selects exactly three materials from the available forge materials:
- Stone — tier 0
- Iron — tier 1
- Gold — tier 2
- Crystal — tier 3
- Ember Core — tier 4

Wood exists as a material/resource but is not included in the forge's `ORES` list.

The forge minigame has material selection, melting, pouring, six hammer hits, quenching, and a result screen. The score is calculated from the pouring and hammering stages:
- Pouring contributes 25%.
- The second recorded score contributes 25%.
- The six hammer scores together contribute 50%.

The result calculation in `Items.forge()` then:
1. Adds the three material tiers and rounds their average to produce the weapon tier.
2. Chooses the dominant material as the most frequently selected material; ties favor the higher-tier material.
3. Converts the overall minigame score into one of three quality levels:
   - Below 0.45: ordinary.
   - 0.45 to below 0.75: good.
   - 0.75 and above: perfect.
4. Calculates damage as `2 + tier * 3 + quality_bonus`, where the quality bonus is 0, 2, or 4.

The displayed rarity label is derived from the weapon tier. Quality and rarity are separate properties in the data, even though both affect how the result is presented.

## 3. How equipment affects character power

Enemy damage received from a player hit is calculated as:

`weapon damage + STR`

If no weapon is equipped, the base damage is 1, with STR added. The weapon therefore provides the main direct damage value, while STR adds a separate flat bonus.

No reviewed calculation showed weapon requirements based on player level, weapon mastery, class, or stat specialization. No reviewed calculation showed armor mitigation, accessory effects, elemental effects, or weapon-specific movesets.

When a new weapon is forged, it is automatically equipped if there is no current weapon or if its damage is equal to or greater than the currently equipped weapon's damage. A weaker weapon remains in inventory and can still be manually selected.

## 4. Acquisition, rewards, and persistence

- Forging consumes the three selected materials.
- Forging grants EXP based on the minigame score.
- Mining nodes provide materials and EXP.
- Normal enemies and the boss provide EXP and coins; the boss also provides an Ember Core.
- Quest rewards provide coins and EXP.
- The current save data stores the weapon list and equipped weapon index.

No reviewed flow showed weapons dropping directly from enemies, being sold, dismantled, repaired, or upgraded after creation. The current equipment acquisition path is therefore primarily the forge.

## 5. Main design findings

### A. Material choice changes numbers, but not weapon identity

Material composition influences tier and dominant material naming/color. However, all forged results are still swords with the same general combat role. The choice currently changes damage, tier, quality, and presentation more than it changes how the player fights.

**Risk:** repeated forging can become a search for a higher damage number rather than a meaningful build decision.

### B. The material recipe has limited strategic trade-offs

The player spends three materials per attempt. The formula rewards higher average material tier, while the dominant material influences the displayed weapon identity. There is no reviewed system for choosing between distinct weapon properties such as speed, reach, defense-breaking, or special effects.

**Risk:** once high-tier materials become available, lower-tier materials may lose relevance for forging unless another use is introduced.

### C. Minigame quality is a second power input, but its value needs balance testing

The score can add up to four damage through quality. That is a meaningful bonus relative to the tier formula, but the source review cannot establish whether the minigame is fair, reliably achievable on touch controls, or balanced against material scarcity.

**Risk:** a timing challenge could create disproportionate power differences unrelated to resource planning or combat skill.

### D. Equipment progression and character progression are only loosely connected

STR adds flat damage, while weapon damage comes from the forge formula. The reviewed code does not establish level requirements or equipment progression milestones.

**Risk:** weapon upgrades and STR upgrades may stack into damage growth without a clear difficulty/readiness model. This needs numerical testing before any new gear system is designed.

### E. There is no broader equipment economy

The reviewed system has no weapon sale, dismantling, repair, upgrade, or alternate use for unwanted forged weapons. Coins are earned from enemies, bosses, and quests, but no equipment-related coin sink was found in the reviewed flows.

**Risk:** old weapons accumulate as inventory entries, while the player has little reason to consider a weaker result beyond keeping or equipping it.

### F. Cosmetic customization should remain distinct from gear power

Outfits currently provide visual variety. Turning every outfit into armor would change the role of cosmetic customization and could make appearance choices feel like mandatory stat choices.

**Risk:** mixing cosmetics and equipment stats can undermine player freedom unless the distinction is deliberate.

## 6. Recommendations — proposals, not approved decisions

1. **Stabilize the existing sword forge first.** Verify material costs, tier rounding, quality thresholds, damage progression, and touch-control fairness before adding more categories.
2. **Give material combinations readable trade-offs.** If the design later expands beyond raw damage, make each property understandable before the player commits scarce materials.
3. **Keep cosmetic outfits separate from stat-bearing equipment unless there is a deliberate reason to combine them.**
4. **Define the role of old and unwanted weapons.** Consider whether they should simply remain collectible, or whether a future economy needs a controlled use for them. Do not add selling/dismantling automatically; first decide whether that supports the intended loop.
5. **Connect equipment power to encounter readiness.** Test how weapon damage and STR together compare with enemy HP and damage across the current world.
6. **Do not add armor, accessories, elemental affixes, weapon classes, and upgrade tiers all at once.** Add a category only when it creates a distinct decision that the current weapon system cannot provide.

## 7. Counterargument and scope guardrail

More equipment slots and weapon types may look like obvious RPG progression, but adding them now could multiply balance work before the existing forge is proven. Armor, accessories, and multiple weapon classes would each need acquisition, UI, save compatibility, stat interactions, and enemy balance. More content is not automatically more depth.

The safer approach is to validate the current weapon loop first, then add only the smallest missing layer that creates a real choice.

## 8. Validation required before implementation

- Measure damage outcomes for every possible three-material combination.
- Verify tie-breaking and tier rounding behave as intended.
- Measure how often each quality level is achieved on touch controls.
- Compare weapon damage growth with enemy HP and STR growth.
- Check whether common materials remain useful after higher-tier materials become available.
- Test inventory behavior with many forged weapons and save/load compatibility.
- Confirm whether coins have any equipment-related sink elsewhere in the full project before concluding the economy has none.

## Current conclusion

The prototype already has a functional weapon acquisition loop: gather materials → forge a sword → receive a tier/quality/damage result → equip it → use it in combat. Its weakness is not the absence of a forging activity; it is the narrowness of the resulting equipment decisions. The next design step should be to validate and deepen meaningful choices inside this existing loop before expanding the number of equipment categories.

## Next analysis topic

**Resource & Gathering Progression** — examine how resource nodes, material tiers, gathering tools, respawn, and material demand support (or bottleneck) the forge loop.
