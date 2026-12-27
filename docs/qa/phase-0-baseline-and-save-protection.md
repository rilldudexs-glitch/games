# Phase 0 — Baseline & Save Protection

**Status:** CI build/import/export PASS; APK runtime launch/play test on the user's phone PASS with approximately 15–25 FPS. Phase 0 remains PARTIAL because save backup/restore and broader gameplay baseline are still unverified.  
**Branch:** `main`  
**Baseline commit:** `a3c2a169bb5927d77ec3be5083f336c052d17ba7`  
**Captured:** 2026-12-27  
**Code changes:** None.  
**Gameplay changes:** None.

## 1. Purpose

Establish a reproducible reference before Phase 1 changes Forge contracts or transaction handling. The baseline must identify the exact source revision, project configuration, build status, runtime environment, and save recovery point.

This document separates repository facts from runtime facts. A successful GitHub fetch does not prove that the project parses, exports, launches, or behaves correctly on a device.

## 2. Verified repository baseline

| Field | Verified value |
|---|---|
| Repository | `rilldudexs-glitch/games` |
| Branch | `main` |
| Latest commit at capture | `a3c2a169bb5927d77ec3be5083f336c052d17ba7` |
| Latest commit message | `docs: add consolidated risk register and refactor roadmap` |
| Latest commit time | `2026-12-27T13:43:42Z` |
| Project config | `project.godot` |
| Project name | `World Forge` |
| Main scene | `res://main.tscn` |
| Godot feature version declared | `4.7` |
| Renderer | `GL Compatibility` |
| Viewport | `1280 × 720` |
| Stretch mode | `canvas_items` |
| Stretch aspect | `expand` |
| Touch emulation | `pointing/emulate_touch_from_mouse=true` |
| Handheld orientation | `0` (project setting; device behavior not tested) |

**Important:** the baseline commit is a documentation-only commit. It identifies the current repository head captured for this phase; it is not a verified APK build revision.

## 3. Build/CI observation

A GitHub Actions run was found for the baseline commit:

- Workflow: `Build APK`
- Run ID: `52117459931`
- Run number: `116`
- Status at inspection: `in_progress`
- Conclusion: not available at inspection time
- Run URL: https://github.com/rilldudexs-glitch/games/actions/runs/52117459931

The baseline run completed with FAILURE. The build job stopped during `Import project and configure Godot`; test and APK export steps were skipped. The detailed log reports `SCRIPT ERROR: Parse Error: Cannot infer the type of damage variable because the value doesn't have a set type.` at `res://main.gd:751`. The current source declares `var damage := (weapons[equipped].dmg if equipped >= 0 else 1) + _level_damage() if best.enemy else 1`. This is a confirmed build blocker under the workflow's Godot 4.7.2 runtime. The minimal correction has now been committed in `0a4c8f3f99ef32297c16193c2c21b27d2850c13c`: `damage` is explicitly declared as `int`, and the weapon damage value is explicitly converted with `int(...)`. This preserves the current integer damage model. The corrected source was fetched again and the changed line verified. The fix commit triggered GitHub Actions run #120 (ID `52117990034`): https://github.com/rilldudexs-glitch/games/actions/runs/52117990034. Its `build` job completed with SUCCESS. Godot import/configuration, the workflow's game test step, APK export/signing/verification, and release publication all completed successfully. The exported file was `build/world-forge.apk` (28,329,234 bytes) and was passed to the release creation command. The workflow's artifact-upload step could not store a second copy because GitHub Actions artifact storage quota was exhausted; therefore the Actions artifact list is empty. This storage-quota issue did not prevent the release step from publishing the APK. Release: https://github.com/rilldudexs-glitch/games/releases/tag/terbaru. The earlier run 116 still failed because it tested the pre-fix commit.

## 4. Runtime environment — initial user test recorded

| Field | Value | Status |
|---|---|---|
| APK | `world-forge.apk`, release `terbaru` | Downloaded and launched by user |
| APK source revision | Release metadata identifies commit `2db4a79` | Recorded |
| Device | User's currently reported Redmi 7 | Reported device; exact build environment not independently measured |
| Android version / RAM | Android 9 / 3 GB RAM (latest reported device details) | User-reported |
| Launch / basic play | Runs on device; user reports no blocking issue | PASS (user-reported) |
| FPS | Approximately 15–25 FPS | User estimate; measurement method and scene not specified |
| Device resolution / refresh rate | Not measured | NOT RUN |
| Peak RAM / storage use | Not measured | NOT RUN |
| Startup time | Not measured | NOT RUN |
| 15-minute stability session | Not confirmed | NOT RUN |

This is a real device-runtime confirmation, but it is only an initial smoke test. It does not establish that every quest, save/load path, combat state, or extended play session has passed.

## 5. Save protection procedure

No player save file was accessed or copied during this repository-only phase. The actual `user://save.json` belongs to the running app's device storage and cannot be backed up through a source-code repository inspection.

Before any destructive, malformed-save, or migration test:

1. Identify the exact save location for the exported Android build.
2. Close the game cleanly before copying the save.
3. Create a byte-for-byte backup outside the app's writable save location.
4. Record backup filename, file size, timestamp, and checksum if available.
5. Confirm the backup can be copied back to the original location.
6. Use a separate test profile/save for corrupted JSON, wrong types, extreme values, or interrupted-write tests.
7. Never overwrite the only real player save with a test fixture.

**Save backup status: BLOCKED.** No device-side save backup has been made or verified.

## 6. Baseline test execution record

| Check | Status | Evidence / reason |
|---|---|---|
| Repository head and recent commit history | PASS | GitHub commit search returned baseline SHA |
| Project configuration read | PASS | `project.godot` fetched from `main` |
| Runtime QA plan reviewed | PASS | Existing `docs/qa/runtime-qa-test-plan.md` |
| Build workflow discovered | PASS | Run 116 found for baseline commit |
| Build workflow result | PASS | Fix committed; no CI run for fix commit returned yet; run 116 tested pre-fix source |
| Godot parser/import check | PASS | Run #120 completed Import project and configure Godot successfully |
| Main scene startup | PASS (user-reported) | `world-forge.apk` launched on user's phone |
| Fresh-save test | NOT RUN | No runtime environment |
| Existing-save resume test | NOT RUN | No device save access |
| Save backup and restore | BLOCKED | No device save file accessed |
| Forge baseline behavior | NOT RUN | Requires running build |
| Combat/progression baseline | NOT RUN | Requires running build |
| Performance baseline | PARTIAL | User estimates approximately 15–25 FPS; no profiler/frame-time capture yet |

Do not change NOT RUN or BLOCKED to PASS based on static code review or a successful APK export.

## 7. Required baseline capture when a device build is available

Record the following before Phase 1:

### Build identity
- Exact commit SHA included in APK.
- GitHub Actions run URL and final conclusion.
- Artifact name, APK version, package identifier, and build timestamp.
- Godot version and export template version.

### Device identity
- Device model and Android version.
- Screen resolution and orientation.
- Available RAM/storage before launch.
- Graphics renderer reported by the build if available.

### Fresh profile
- Startup succeeds.
- Initial player state is recorded.
- First quest and initial inventory are recorded.
- No crash or blocking input issue.

### Existing profile
- Backup is created and restore-tested.
- Inventory, weapons/equipped index, level, EXP, stats, stat points, coins, and quest state are recorded before closing.
- The same fields are compared after relaunch.

### Gameplay baseline
- One successful gather for each available material tier.
- One normal enemy kill and one boss kill.
- One forge completion and one cancel at each accessible stage.
- One quest turn-in.
- One level-up, including multi-level EXP test on an isolated test save if feasible.

### Performance baseline
- Startup duration.
- FPS/frame time in village, resource areas, cave, combat, and forge.
- Memory before and after a 15-minute session.
- Any stutter, crash, thermal throttling, or visual/input regression.

## 8. Exit gate for Phase 0

Phase 0 is complete only when all conditions below are satisfied:

- [x] Repository baseline SHA recorded.
- [x] Project configuration captured.
- [x] Existing QA plan identified.
- [x] Build workflow run identified.
- [x] Build workflow final result recorded (run #120 SUCCESS).
- [x] APK exported from fix commit `0a4c8f3f99ef32297c16193c2c21b27d2850c13c` and published in release `terbaru`; Actions artifact duplicate unavailable due storage quota.
- [x] Initial device launch/basic play confirmed by user; device context recorded as Redmi 7 / Android 9 / 3 GB RAM based on latest user-reported device details.
- [x] Initial smoke test: game launches and runs without a reported blocking issue.
- [ ] Fresh-profile details and full smoke-test checklist recorded.
- [ ] Existing save backed up and restore-tested.
- [ ] Core gameplay baseline recorded across gathering, combat, forge, quests, and progression.
- [x] Initial FPS estimate recorded: approximately 15–25 FPS; instrumented performance measurements remain pending.

Until the unchecked items are completed, Phase 1 should not modify gameplay code. Static review can continue, but it must not be presented as runtime validation.

## 9. Phase 0 conclusion

**Repository baseline: captured.**  
**Build baseline: fix commit CI PASS; APK exported, signed, verified, and release published. Actions artifact upload copy was blocked by storage quota.**  
**Runtime baseline: initial smoke test captured; approximately 15–25 FPS reported by user, with no blocking issue. Instrumented profiling and broader gameplay checks remain pending.**  
**Save protection: not completed.**  
**Phase 0 overall: PARTIAL.**

The source correction, CI build gate, and initial device launch check are complete. Next: verify save backup/restore, record fresh-profile and core gameplay checks, and profile performance in representative scenes. Phase 1 Forge refactoring remains on hold until save protection and the remaining device-side baseline checks are completed.


## 10. User-reported device smoke test — 2026-12-27

The user confirmed that the released `world-forge.apk` was downloaded, installed/launched, and runs on their phone without a reported blocking issue. The user estimates performance at approximately **15–25 FPS**. This is recorded as a user-reported estimate, not a profiler measurement. It confirms basic device compatibility and moves the runtime baseline from NOT RUN to PARTIAL/PASS for launch only. It does **not** prove save backup/restore, all gameplay systems, extended stability, or minimum/average frame-time performance. Treat 15–25 FPS as the initial optimization baseline; identify the heaviest scene and profile before changing rendering or gameplay systems.
