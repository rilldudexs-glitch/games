# Slashing World — Progression System Analysis

**Status:** Analysis / reference document  
**Design approval:** Not approved; recommendations are proposals only.  
**Implementation status:** No gameplay code changed.  
**Repository:** `rilldudexs-glitch/games`  
**Scope:** Character progression from early game toward higher levels.

> Audit note: This document records findings from the earlier static code review in this conversation. A fresh file read could not be completed during this update, so the findings below should be revalidated against the current source before implementation.

## 1. Existing systems identified

The earlier code review identified these implemented progression elements:

- Player level and EXP.
- EXP rewards from mining, normal enemies, and bosses.
- An EXP requirement formula that increases with level:
  `40 + (level - 1) * 25 + int(pow(level - 1, 1.35) * 8.0)`.
- Three stat attributes: STR, VIT, and AGI.
- Three stat points awarded per level-up.
- STR contributes to damage.
- VIT adds 2 maximum HP per point.
- AGI adds 0.08 movement speed per point.
- Level-up restores HP to maximum.
- Boss rewards include EXP, coins, and one core item.
- Character progress is saved.

## 2. Main findings

### 2.1 Level progression is not yet demonstrated as a world-wide progression driver

Level and EXP exist, but the earlier review did not establish a strong, consistent relationship between player level and:
- access to new areas or activities;
- enemy threat and difficulty;
- readiness for major encounters;
- access to new equipment or character systems.

As a result, level risks functioning mainly as a numeric character-growth indicator rather than a driver of the wider game progression.

### 2.2 Stat progression has limited demonstrated build depth

STR, VIT, and AGI provide clear basic effects. However, the reviewed implementation did not establish whether different stat allocations create meaningfully distinct playstyles, trade-offs, or long-term build decisions.

This is a gap in demonstrated depth, not proof that every stat needs to be expanded.

### 2.3 EXP efficiency across activities is unknown

Mining and combat both grant EXP. This supports multiple progression routes in principle, but the available review did not measure EXP gained per unit of time, risk, or resource cost.

It is therefore not yet justified to claim that one activity is objectively the fastest leveling method.

### 2.4 Character power growth appears concentrated in a few channels

The previously reviewed systems show level, stat allocation, and forged weapons as the main visible power-growth channels. A broader ability or specialization progression system was not established by that review.

## 3. Risks

1. **Level becomes a number without enough gameplay consequences.** Players may level up without gaining access to meaningfully new challenges or opportunities.
2. **Stat choices may become routine.** If one attribute dominates, allocation can become an obvious repeated choice instead of a build decision.
3. **Activity balance may break.** If one activity gives substantially better EXP for its time and risk, other activities may become inefficient.
4. **Progression may feel narrow.** If most power comes from level and one weapon, long-term character development may lack variety.

## 4. Recommendations — proposals, not approved design

1. Connect player level to world progression where appropriate: area access, challenge readiness, and activity opportunities.
2. Preserve the distinct purpose of STR, VIT, and AGI; verify their balance before adding more attributes.
3. Measure EXP efficiency across mining, hunting, quests, and boss encounters before changing reward values.
4. Make equipment and character build choices meaningful alongside level, rather than allowing level alone to determine power.
5. Expand progression gradually. Avoid adding many new talent, skill, or attribute systems before the existing progression loop is balanced.

## 5. Counterpoint

Adding more progression systems is not automatically an improvement. More attributes, talents, and unlock trees increase balancing and UI complexity. The safer first step is to validate the existing level curve, stat value, and activity rewards.

## 6. Validation needed before implementation

- Verify the current EXP formula and all EXP reward sources in the latest source.
- Calculate EXP-per-minute for representative mining, enemy, quest, and boss activities.
- Compare the practical impact of STR, VIT, and AGI at several character levels.
- Check whether level gates or difficulty scaling already exist elsewhere in the project.
- Confirm how equipment power interacts with player stats.

## 7. Conclusion

The progression foundation exists, but the earlier review did not establish that it forms a sufficiently connected long-term progression system. The highest priorities are validating level's role in world progression, measuring EXP balance between activities, and checking whether stat allocation creates meaningful build differences.

**Next analysis topic:** Equipment Progression — how weapons, materials, forging, and other equipment affect player power.

---

## Revision log

- Initial analysis document created.
- No gameplay code, assets, or balance values changed.
