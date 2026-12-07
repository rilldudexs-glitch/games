# Local Wi-Fi Multiplayer Foundation

## Lobby scene
Open and run `res://multiplayer_lobby.tscn` to test the standalone lobby UI.

1. Connect both Android devices to the same Wi-Fi network.
2. On the host device, press **CREATE ROOM**.
3. Find the host device's local IPv4 address in its Wi-Fi network details and share it with the second player.
4. On the second device, enter that address and press **JOIN ROOM**.
5. Both players press **READY**. The host chooses one of the 15 modes and presses **START MATCH**.

Default ENet port: `24560`. The host device/router must allow local UDP traffic on that port. No internet matchmaking or external server is used.

## Integration status
- `game_mode_catalog.gd`: complete 15-mode catalog, categories, objectives, scoring, timers, arena identifiers, and mode-specific rule metadata.
- `game_mode_session.gd`: reusable match timer, scoring, rounds, eliminations, modifiers, boss clear timing, obstacle checkpoints/finish resolution, co-op results, and tie-break logic.
- `local_wifi_lobby.gd`: ENet host/join, two-player room state, ready checks, host-selected mode, and synchronized start request.
- `multiplayer_lobby_ui.gd` + `multiplayer_lobby.tscn`: standalone room creation/join and mode-selection UI.

## Not yet connected
The existing `main.tscn` remains the original single-player combat prototype. This foundation does **not** yet replicate player movement, attacks, enemy/boss state, per-player camera/input, or construct the 15 mode-specific arenas. The lobby emits `match_requested(mode_id)`; the game scene still needs to consume that signal and spawn the correct networked match. Do not treat the current lobby as proof that two-device gameplay is complete.

Host-authoritative networking should be retained when implementing the match scene: clients send validated input/intent; host simulates combat, timers, scores, checkpoints and results; host broadcasts snapshots/events to clients.
