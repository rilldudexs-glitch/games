# Next System Work Plan

**Status:** Planning document; no gameplay or source-code changes authorized by this document.  
**Branch:** `main`  
**Date:** 2026-12-27  
**Scope:** Next engineering stages after the system audits and initial device smoke test.  
**Performance optimization:** Deferred by user request.

## 1. Current project position

The project already has the core gameplay systems represented in the current build: progression, combat, equipment/forge, gathering/resources, quests, economy/rewards, world exploration, UI, and save/load.

The recent analysis documents describe existing behavior, risks, and recommendations. They do not mean every recommendation has been implemented.

The latest released `world-forge.apk` was confirmed by the user to launch and run on the target phone without a reported blocking issue. The user estimates approximately 15–25 FPS. This is an initial device smoke test, not full gameplay or persistence validation.

## 2. Next work is system hardening, not feature expansion

The immediate objective is to make existing systems reliable and consistent before adding new gameplay content.

### Workstream A — Save safety and recovery

**Purpose:** protect player progress before destructive testing or risky refactors.

Tasks:
- Identify the Android save location and the actual save schema used by the current build.
- Back up the user's real save without modifying it.
- Verify that the backup can be restored.
- Use a separate test profile for malformed or extreme save data.
- Record fresh-profile, resume, and save/restore test results.

**Important:** no device-side save backup/restore has yet been verified. Do not claim this workstream is complete based only on source inspection or successful APK export.

### Workstream B — Forge transaction integrity

**Purpose:** ensure a forge operation either completes exactly once or has no effect.

Tasks:
- Validate the selected materials and their available quantities.
- Calculate the forge result from validated inputs.
- Apply material deduction, weapon creation, auto-equip, and rewards as one controlled transaction.
- Ensure cancel and invalid-input paths consume nothing.
- Remove main-script dependence on Forge private/session fields.
- Make close/cancel cleanup safe to repeat.

**Constraint:** preserve current recipes, minigame behavior, quality formula, rewards, and player-facing behavior unless a separate design decision approves a change.

### Workstream C — Save/load implementation hardening

**Purpose:** make persistence reliable after the real save has been safely backed up.

Tasks:
- Centralize save/load responsibility behind a narrow service boundary.
- Add a schema version and explicit defaults/migration rules.
- Validate types, ranges, and cross-field invariants.
- Use a safer write/verify/replace sequence supported by the project's Godot version.
- Preserve a recoverable previous save where practical.
- Report save failures instead of silently treating them as success.
- Remove nested persistence side effects from low-level reward/progression functions.

**Constraint:** preserve valid existing player progress. Never test corruption or migration against the only copy of a real save.

### Workstream D — Architecture and ownership cleanup

**Purpose:** reduce excessive coupling without a broad rewrite.

Candidate boundaries:
- Progression: XP thresholds, level-ups, stat points, stat effects.
- Quest: objective tracking, completion, reward result.
- Combat: hit validation, damage resolution, defeat/respawn outcomes.
- Forge: session state and validated result only; main/game state remains the inventory owner.
- Save: serialization, validation, migration, and persistence.

Move one responsibility at a time. Keep existing formulas and behavior stable, and add regression checks after each extraction. Do not introduce a global event bus, full ECS, or mass Dictionary-to-class conversion without evidence.

### Workstream E — Cross-system integration

Verify that state changes propagate correctly across:
- Gathering → inventory → quest progress → save.
- Combat → enemy defeat → XP/rewards → quest progress → save.
- Forge → material deduction → weapon inventory/equip → rewards → save.
- Level-up/stat allocation → derived stats → HUD → save/load.
- Quest completion → rewards → inventory/progression → save.

Each operation should have a clear owner and a defined commit point. Avoid duplicate rewards, duplicate saves, stale HUD values, and partial transactions.

### Workstream F — Gameplay depth and balance

Only after core integrity is stable:
- Measure build differences (STR-focused, VIT-focused, AGI-focused, balanced).
- Measure time-to-kill, survivability, and EXP per minute for repeatable activities.
- Measure material and currency acquisition rates.
- Review quest objective semantics and repeatability.
- Identify content gaps and propose new activities, enemy variations, or meaningful rewards.

Do not change formulas, add coin sinks, enemy scaling, stat caps, or new progression rules based only on assumptions. Document proposals separately for approval.

### Workstream G — Regression QA

After each implementation phase, run the relevant tests and record evidence:
- Project import/parser and startup.
- Fresh save and existing-save resume.
- Save backup/restore and invalid-save recovery.
- Forge success, cancel, invalid input, repeated session.
- Gathering, combat, rewards, quest progress, level-up.
- HUD synchronization and touch input.
- Extended stability on the target device.

Use explicit outcomes: **PASS**, **FAIL**, **BLOCKED**, or **NOT RUN**. A successful build is not proof that runtime behavior passed.

## 3. Recommended execution order

1. **Protect the real save:** create and restore-test a backup using the current device build.
2. **Harden Forge transactions:** fix the clearly bounded inventory/material transaction risks.
3. **Harden save/load:** implement schema validation, safe writes, recovery, and explicit failure handling.
4. **Extract progression and quest ownership:** preserve current behavior and remove hidden save side effects.
5. **Extract combat/target ownership:** preserve current combat rules and make outcomes explicit.
6. **Integrate and regression-test all systems.**
7. **Measure balance and propose gameplay-depth improvements.**
8. **Return to performance profiling/optimization later:** explicitly deferred for now.

This order distinguishes the immediate operational requirement (back up the real save first) from the code implementation sequence already described in `risk-register-refactor-roadmap.md`. The existing roadmap places Forge API/transaction work before SaveService implementation; this plan retains that order while adding a mandatory save-backup gate before risky testing or refactoring.

## 4. Deferred scope

Until separately approved, do not:
- Add major new gameplay systems or expand the world.
- Redesign progression formulas, enemy scaling, rewards, or forge quality.
- Add a shop merely to create a coin sink.
- Add multiplayer, cloud saves, accounts, or anti-cheat.
- Perform a broad architecture rewrite.
- Optimize FPS, rendering, shadows, shaders, or memory.

## 5. Completion rule

A workstream is complete only when:
1. Its code changes are committed (if implementation was authorized).
2. Its documentation reflects the actual code, not only the intended design.
3. Relevant tests have recorded results.
4. Existing behavior and save compatibility have been checked.
5. Any unresolved limitation is explicitly listed.

**Current decision:** proceed with save backup/restore verification first. Then begin Forge transaction integrity work. Performance optimization remains deferred.
