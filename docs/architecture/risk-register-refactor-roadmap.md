# Risk Register & Refactor Roadmap

**Status:** Roadmap proposal; not authorization to change gameplay design or formulas.  
**Branch:** `main`  
**Tanggal:** 2026-12-27  
**Sumber:** Current source plus architecture, data-flow, system-integration, persistence, and runtime QA documents.  
**Method:** Consolidation and prioritization of existing static findings. No runtime test, profiler run, or automated test was executed for this roadmap.  
**Code changes:** None.

## 1. Executive decision

The project should not begin with a broad rewrite or feature expansion. The safest sequence is:

1. Establish a reproducible baseline and protect save data.
2. Close Forge transaction and API-boundary risks.
3. Make save/load behavior reliable and explicitly validated.
4. Run progression and combat balance tests before changing formulas.
5. Refactor domain ownership in small, behavior-preserving steps.
6. Profile performance before optimizing world generation, effects, or caches.

A **P0 build blocker is now confirmed** by GitHub Actions run 116: Godot 4.7.2 fails to parse `main.gd:751` because it cannot infer the type of `damage`. APK export and later steps were skipped. Other P1 risks remain serious, but their runtime impact has not been reproduced. Priority labels describe risk and order of work, not proof that a bug has occurred.

## 2. Rules for interpreting this roadmap

- **Confirmed finding:** directly visible in the reviewed source or existing test plan.
- **Risk:** a plausible failure mode supported by code structure, but not reproduced.
- **Unknown:** evidence is insufficient; requires runtime measurement or a design decision.
- **Proposal:** recommended work, not an approved gameplay rule.
- **Gate:** evidence required before the next phase starts.
- **No behavior change:** refactor must preserve current formulas, rewards, timing, and player-facing behavior unless a separate design decision explicitly changes them.

Severity:
- **P0 — Blocker:** confirmed loss/corruption across normal play, crash, or game loop blocked.
- **P1 — Critical:** high-impact integrity, transaction, or balance risk.
- **P2 — Major:** cross-system inconsistency or maintainability risk likely to grow.
- **P3 — Minor:** future scalability, UX, or performance concern needing evidence.
- **P4 — Observation:** design question or measurement request, not necessarily a defect.

## 3. Consolidated risk register

| ID | Priority | Risk / finding | Evidence | Status | Proposed response |
|---|---|---|---|---|---|
| R-00 | P0 | Current main branch does not pass Godot script import; `main.gd:751` cannot infer type of `damage` | GitHub Actions run 116 failed at import under Godot 4.7.2; APK export skipped | Build failure reproduced in CI log; explicit integer declaration committed in `0a4c8f3f99ef32297c16193c2c21b27d2850c13c`; CI verification pending | Obtain a successful import and APK export for the fix commit before Phase 1 |
| R-01 | P1 | Forge transaction accepts weakly validated data at the commit boundary | `Items.forge()` assumes three valid ore keys; main consumes ore before defensively validating the whole payload | Code path confirmed; failure untested | Validate payload and stock, calculate result once, then commit all changes |
| R-02 | P1 | Save writes directly over the main file and gives no actionable failure feedback | `_save()` opens WRITE and writes JSON; no atomic replacement/backup/result path in reviewed function | Code path confirmed; corruption untested | SaveService, temporary write, verification, backup, explicit error handling |
| R-03 | P1 | Progression save fields are not cross-validated | Load clamps individual fields but does not reconcile XP/level/stat points/stats/weapon damage | Confirmed | Define invariants and versioned normalization before accepting loaded data |
| R-04 | P1 | STR damage can outgrow fixed enemy HP | +1 damage per STR; no runtime cap found; enemy HP fixed | Mathematical risk confirmed; play impact unmeasured | Run STR/VIT/AGI/balanced tests before changing balance |
| R-05 | P1 | Activity EXP efficiency is unknown | Multiple repeatable EXP sources; no time-per-activity data | Unknown | Measure EXP/minute including travel, respawn and forge time |
| R-06 | P2 | Main owns too many domains and state transitions | `main.gd` handles input, world, combat, quest, progression, UI, forge coordination, save | Confirmed | Extract only after baseline; one domain per change |
| R-07 | P2 | Main depends on Forge private/session fields | Main reads Forge step and camera internals | Confirmed | Replace with public API and explicit lifecycle signals |
| R-08 | P2 | Inventory is shared by reference across main and Forge | Forge receives main Dictionary; commit returns ore list | Confirmed | Keep one inventory owner; Forge receives read-only snapshot and returns validated result |
| R-09 | P2 | Forge lifecycle cleanup is split across two scripts | Forge closes stage; main detects empty step and restores NPC/tool/camera | Confirmed | Centralize finish/cancel cleanup and make it idempotent |
| R-10 | P2 | Target state uses free-form Dictionary mixing Node and gameplay fields | `targets` carries kind/node/home/enemy/size/hp/max/dead/bite | Confirmed | Add validation/typed model only when useful; avoid mass migration |
| R-11 | P2 | Quest objectives have different progress semantics | Inventory count, total weapon count, active quest kill counter | Confirmed | Document and test current semantics; decide consistent future rules separately |
| R-12 | P2 | Reward flows trigger nested/repeated saves | `_gain_xp()` saves; callers also save after completing broader operation | Confirmed | Remove persistence side effects from low-level progression functions |
| R-13 | P2 | Forge output quality path may have a surprising full-pour fallback | Full pour calls `_poured(0.2)`; early release calculates score from current value | Code path confirmed; intended design unknown | Test score curve and decide desired minigame semantics |
| R-14 | P2 | Coin counter has no implemented spending sink | Reward sources exist; no shop/service expenditure found | Confirmed current state; design intent unknown | Do not add shop until a real gameplay purpose is approved |
| R-15 | P2 | Renewable Inti from node and boss changes top-tier material supply | Node and boss respawn/reward logic | Confirmed; pacing impact unknown | Measure material/minute and intended rarity before changing respawn |
| R-16 | P3 | HUD reads shared main state and relies on manual refresh for panels | HUD updates each frame; bag panels rebuilt in selected paths | Confirmed architecture; stale display unverified | Add explicit refresh contract only for demonstrated stale UI |
| R-17 | P3 | All world regions are built at startup; distance handling is visibility culling | `world.gd` builds regions/MultiMesh; main toggles visibility | Confirmed | Profile startup/RAM before introducing streaming |
| R-18 | P3 | Procedural texture/material cache has no eviction policy | Static dictionaries in `tex.gd` | Confirmed structure; leak not proven | Record cache key count and memory before adding eviction |
| R-19 | P3 | Character visual rebuild clears all children | `Character.dress()` removes child nodes | Confirmed structure; regression only if nonvisual children added | Separate visual subtree when attachment architecture needs it |
| R-20 | P3 | Fixed pixel UI dimensions may not fit all phone aspect ratios | Static dimensions in UI construction | Code evidence; device behavior untested | Test supported resolutions and safe areas |

### Risk interpretation

- R-01 through R-03 concern data integrity and transaction boundaries; they are the highest engineering priorities.
- R-04 and R-05 concern balance. They must be measured before formula changes.
- R-06 through R-12 concern architecture and maintainability; refactor only after behavior is recorded.
- R-13 through R-20 should not displace integrity work unless runtime evidence elevates their severity.
- No evidence currently justifies adding a shop, enemy level scaling, a global event bus, world streaming, or a full entity framework.

## 4. Dependency map and work order

The phases are deliberately ordered. Later work depends on evidence and stable contracts from earlier work.

```mermaid
flowchart TD
    A[Phase 0: Baseline and protect data] --> B[Phase 1: Forge contract and transaction]
    B --> C[Phase 2: Save/load integrity]
    C --> D[Phase 3: Progression and economy measurement]
    D --> E[Phase 4: Extract progression and quest ownership]
    E --> F[Phase 5: Combat and target model]
    F --> G[Phase 6: HUD and UI synchronization]
    G --> H[Phase 7: Performance profiling and conditional optimization]
```

Phase 3 measurement can run in parallel with the save work if test builds and isolated test saves are available. Do not change progression formulas until its evidence is reviewed.

## 5. Detailed refactor roadmap

### Phase 0 — Baseline, source freeze, and save protection

**Goal:** know exactly what current behavior must remain stable.

Tasks:
1. Record the tested commit SHA, Godot version, export template, Android device, screen resolution, and build ID.
2. Create a backup copy of any real player save before testing.
3. Prepare isolated fresh, STR-heavy, VIT-heavy, AGI-heavy, balanced, and high-level test saves.
4. Run parser/startup smoke test and mark each QA case PASS, FAIL, BLOCKED, or NOT RUN.
5. Record current forge result, rewards, quest semantics, combat damage, and save/load behavior.
6. Do not use the only player save for malformed-data or crash tests.

**Required test references:** SAVE-01 to SAVE-10, FORGE-01 to FORGE-10, QUEST-01 to QUEST-07, COMBAT-01 to COMBAT-06.

**Exit gate:**
- Baseline commit and build are recorded.
- Save backup exists and can be restored.
- Critical smoke tests have actual results; unknown tests remain explicitly BLOCKED/NOT RUN.
- No untracked baseline gameplay change is mixed into refactor work.

**Deliverable:** update QA results and baseline metadata. No gameplay design change.

### Phase 1 — Forge API and transaction integrity

**Goal:** make one forge completion atomic from the player's perspective and remove main's dependence on Forge internals.

Tasks:
1. Define a public Forge interface: open with a read-only material snapshot, active/session state, camera request, completed result, cancelled/closed lifecycle.
2. Ensure Forge cannot mutate main inventory directly.
3. Validate exactly three ore entries, allowed ore keys, available stock, and finite score in range 0..1.
4. Calculate output once from validated inputs.
5. Commit material deduction, weapon insertion, auto-equip, and EXP only after validation succeeds.
6. Ensure cancel at every stage consumes nothing and grants nothing.
7. Centralize cleanup so stage, camera, NPC, tool, pending input, and player state are restored once.
8. Make invalid transaction rejection leave every gameplay field unchanged.

**Required tests:** FORGE-01 through FORGE-10; specifically cancel at every stage, duplicate completion, invalid payload, stock change during session, repeated open/cancel/finish.

**Exit gate:**
- One successful forge consumes exactly three materials, adds exactly one weapon, and grants exactly one EXP reward.
- Every cancel path consumes zero materials and adds no weapon/EXP.
- Invalid payload changes no player state.
- Main no longer reads Forge private fields.
- Forge open/close lifecycle can repeat without stale stage or camera state.

**Non-goals:** no new recipe types, weapon classes, minigame redesign, or quality formula changes.

### Phase 2 — SaveService and data invariants

**Goal:** make persistence failures detectable and loaded data internally coherent.

Tasks:
1. Centralize serialization/deserialization behind a SaveService boundary.
2. Add a schema version and explicit migration/default policy.
3. Define valid types/ranges and cross-field invariants for inventory, quest, weapons, equipped index, level, XP, stats, and stat points.
4. Decide whether weapon damage is recomputed from trusted recipe fields or preserved for backward compatibility; do not silently change old saves.
5. Write to a temporary file, verify the write, then replace the primary save using a safe Godot-supported sequence.
6. Keep a backup generation if storage cost is acceptable.
7. Return success/failure from save operations and expose a clear recovery path if writing fails.
8. Remove save side effects from low-level functions such as EXP calculation; save only after a complete higher-level operation commits.

**Required tests:** SAVE-01 through SAVE-10, including malformed JSON, wrong types, interrupted writes, old schema, inconsistent values, and restore from backup.

**Exit gate:**
- Valid old save loads without losing legitimate progress.
- Invalid/corrupt save does not crash or silently overwrite the only recoverable copy.
- Save failure is observable and does not falsely report success.
- Every completed reward/forge/quest transaction is saved once after final state is established.
- Load invariants are documented and tested.

**Non-goals:** cloud saves, accounts, anti-cheat, multiplayer authority, or save encryption.

### Phase 3 — Progression, combat, and economy measurement

**Goal:** replace assumptions about balance with measured results.

Tasks:
1. Compare STR-heavy, VIT-heavy, AGI-heavy, and balanced builds at multiple levels.
2. Record hits-to-kill, time-to-kill, incoming damage, survival time, and time to complete each encounter.
3. Measure EXP/minute for gathering, each enemy type, boss, forge, and quests; include travel, waiting, and failed attempts.
4. Measure coins/minute and Inti acquisition rate.
5. Record forge material cost, elapsed time, score distribution, weapon damage, and EXP reward.
6. Check whether current quest semantics produce confusing pre-owned item/weapon completion or required repeat kills.
7. Create a balance report with raw observations and separate recommendations.

**Required tests:** XP-01 to XP-05, STAT-01 to STAT-04, COMBAT-01 to COMBAT-06, GATH-01 to GATH-05, FORGE-05 to FORGE-10, QUEST-01 to QUEST-07.

**Exit gate:**
- At least one repeatable data set per build profile and activity is recorded.
- No formula change is justified solely by theoretical arithmetic or intuition.
- Decisions are documented for STR scaling, enemy fixed HP, Inti renewal, forge EXP, and quest counting semantics.

**Non-goals:** automatically add enemy scaling, stat caps, coin sinks, or material scarcity. Each needs a separate design decision.

### Phase 4 — Progression and quest ownership extraction

**Goal:** reduce main's domain logic without changing player-facing behavior.

Tasks:
1. Define a narrow Progression component for XP threshold, level-up, stat points, stat effects, and max HP calculation.
2. Define a Quest component for accept, objective progress, completion, and reward result.
3. Keep main responsible for coordinating world interaction and displaying results, not implementing every rule.
4. Replace implicit nested save calls with explicit result/commit flow.
5. Keep existing objective semantics until a design decision changes them.
6. Add focused tests for each component using known input/output cases.

**Exit gate:**
- Existing five quests behave identically on the same test sequence.
- EXP threshold, level-up count, stat points, STR/VIT/AGI effects, and healing match baseline.
- No component writes save independently.
- Main consumes explicit results rather than relying on hidden side effects.

**Non-goals:** quest branching, repeatable quest framework, new stats, or progression redesign.

### Phase 5 — Combat ownership and target data

**Goal:** make hit resolution and target lifecycle easier to validate.

Tasks:
1. Define the minimum target contract and validate it at spawn.
2. Separate static target definition from runtime HP/cooldown/dead/respawn state if this simplifies real use.
3. Move hit validation and damage resolution behind a narrow Combat API.
4. Keep character animation responsible for visual timing; communicate hit event through a clear contract.
5. Keep reward and quest progress as explicit outputs rather than hidden cross-domain mutations.
6. Preserve current aggro radius, contact interval, damage, HP, and respawn until balance decisions are approved.

**Exit gate:**
- One valid hit causes one damage-resolution event.
- Invalid, dead, or out-of-range targets receive no damage/reward.
- Each enemy defeat grants one reward and one eligible quest kill.
- Respawn restores the same target once at its home position.
- Existing combat behavior matches baseline.

**Non-goals:** advanced AI states, status effects, boss phases, enemy level scaling, or a complete ECS architecture.

### Phase 6 — HUD and UI synchronization

**Goal:** remove stale information risks while keeping the mobile HUD readable.

Tasks:
1. Define explicit refresh points for inventory, stats, quest, equipped weapon, and HP panels.
2. Ensure every mutation refreshes an open dependent panel.
3. Test touch input and HUD layout on supported aspect ratios.
4. Preserve contextual HUD; do not add panels just to display every state.
5. Add accessibility/customization only if device testing identifies a concrete need.

**Exit gate:**
- Bag values match gameplay state after gather, forge, quest, equip, outfit, and stat changes.
- No key control is clipped or blocked on supported screen sizes.
- Touch input remains reliable during camera drag and movement.

**Non-goals:** full HUD editor, minimap, quest journal, notification center, or new visual theme.

### Phase 7 — Performance profiling and conditional optimization

**Goal:** optimize only measured bottlenecks.

Tasks:
1. Capture startup time, steady-state FPS/frame time, peak memory, and long-session behavior on target hardware.
2. Profile procedural texture creation, MultiMesh setup, effects/tweens, and per-frame loops.
3. Compare performance with shadows/effects separately before removing visual features.
4. Add pooling, cache limits, or region streaming only when a repeatable measurement justifies them.
5. Preserve readable hit and forge feedback while reducing unnecessary work.

**Exit gate:**
- Before/after metrics show a repeatable improvement.
- No regression in visual clarity, collision, region visibility, or startup correctness.
- Long-session stability test passes.

**Non-goals:** speculative optimization, removing all shadows/effects, or building a complex streaming framework without profiling.

## 6. Cross-phase regression gates

Run the relevant subset after every phase; run the full suite before merging a release candidate.

| Gate | Minimum checks |
|---|---|
| G0 — Project health | Parser/startup, fresh save, resume save |
| G1 — Forge | Cancel at every stage, successful forge, invalid payload, repeated session |
| G2 — Persistence | Save/load, corrupt save, wrong types, interrupted write, backup restore |
| G3 — Progression | XP threshold, multi-level gain, stat effects, each build profile |
| G4 — Quest | All five quests, pre-owned materials/weapon, kills before/after acceptance |
| G5 — Combat | Hit range, one-hit-one-reward, death handling, respawn, high STR |
| G6 — UI | Bag refresh, touch controls, supported screen sizes |
| G7 — Stability | 15-minute session, repeated forge, repeated region traversal, effect cleanup |

A phase is not complete because the code compiles alone. Its relevant regression gate must have a recorded result.

## 7. Work priority and sequencing rationale

1. **Restore a green parser/build baseline first — DONE:** the smallest typed declaration correction passed Godot import, workflow test step, APK export/signing/verification, and release publication in run #120. The Actions artifact duplicate was not stored because storage quota was exhausted; the release was published.
2. **Forge transaction before architecture extraction:** small boundary, clear expected behavior, and concrete failure cases.
3. **Save integrity before broad refactor:** all systems depend on persistence; refactor can otherwise make data loss harder to diagnose.
4. **Balance measurement before formula changes:** theoretical risk is real, but playtime and build impact remain unknown.
5. **Progression/quest extraction before combat extraction:** it removes reward/save coupling that combat currently depends on.
6. **Combat target model after stable progression contract:** combat can then return explicit outcomes without owning persistence.
7. **UI synchronization after state ownership stabilizes:** otherwise UI work will be redone as state moves.
8. **Performance last:** avoid optimizing unmeasured code while correctness is unsettled.

## 8. Explicitly deferred work

The following are not justified by current evidence and should remain out of scope until separately approved:
- New armor/accessory systems or additional weapon classes.
- A shop or coin economy redesign.
- Enemy scaling, stat caps, or stat formula changes.
- Large quest branching/repeatable quest framework.
- Global event bus, Autoload-per-system, dependency injection framework.
- Full Dictionary-to-class migration.
- World streaming, cache eviction, or object pooling without profiling.
- Multiplayer authority, anti-cheat, cloud save, or account systems.

## 9. Decision log

| Decision ID | Topic | Current position | What evidence/approval is needed |
|---|---|---|---|
| D-01 | Refactor scope | Incremental, one domain per phase | Keep each change behavior-preserving |
| D-02 | Forge ownership | Main owns inventory; Forge should not mutate it | Approve API/transaction contract before implementation |
| D-03 | Save policy | Versioned, validated, recoverable save is proposed | Decide backup and migration compatibility |
| D-04 | STR/enemy balance | No formula change yet | Runtime build-profile data and design target |
| D-05 | EXP efficiency | Unknown | Measured EXP/minute |
| D-06 | Coins | Keep as reward counter until a meaningful sink is approved | Actual intended player decision/use |
| D-07 | Quest semantics | Preserve current rules during refactor | Separate design decision if consistency should change |
| D-08 | World/performance | Profile first | Repeatable CPU/RAM/frame-time evidence |
| D-09 | Runtime test status | Existing suite remains NOT RUN unless results are recorded | Actual Godot build/device test evidence |
| D-10 | Build blocker | Resolved by behavior-preserving typing fix at `main.gd:751` | Run #120 passed import/test/export and published release `terbaru`; device QA remains required |

## 10. Current completion status

| Work item | Status |
|---|---|
| System-by-system static analysis | Documented |
| Cross-system balance/exploit audit | Documented |
| Runtime QA test plan | Documented; tests NOT RUN |
| Architecture/code-quality audit | Documented |
| Dependency/data-flow audit | Documented |
| Consolidated risk register | This document |
| Phase 0 baseline capture | CI build/import/export passed; device runtime and save backup/restore remain blocked |
| Refactor implementation | Not started |
| Runtime validation | Not performed |

**Final recommendation:** begin implementation with Phase 0, then Phase 1. Do not jump directly to extracting managers or changing combat numbers. The parser/build blocker is resolved and APK release `terbaru` is published. Do not begin Forge refactoring yet: first install and test this build on the target device, record runtime baseline, and verify save backup/restore. Then proceed to Forge API/transaction integrity with regression tests.
