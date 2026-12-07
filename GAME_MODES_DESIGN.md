# Slashing World — Game Modes & Multiplayer Design

This document is the implementation contract for the 15 planned modes. All matches are designed around two players on the same local Wi-Fi network. Modes may be competitive, cooperative, or deliberately chaotic.

## Shared match flow
1. Host creates a room; the second player joins using the host's LAN IPv4 address and port.
2. Both players enter the lobby. Host selects the mode and arena; players confirm readiness.
3. Host starts a 3-second countdown. The host is authoritative for match state, timer, score, eliminations, checkpoints, and result.
4. Both clients receive the same match state and display their own camera/player view.
5. Results show winner (or draw), scores, elapsed time, and reason. Host may rematch or return to lobby.

## Shared defaults
- Players: 2; no public matchmaking or internet dependency.
- Competitive rounds: best of 3 (first to 2 round wins).
- Standard timed modes: timer starts only after countdown.
- Disconnect: host ends the match as abandoned; a client leaving is removed from the lobby.
- Ties: timed score modes end in a draw unless a mode defines a tiebreak.
- No permanent progression/stat changes from local match modes.

## Competitive
### Slashing Duel
- Arena: compact ruins arena; mirrored spawn points.
- Goal: defeat the rival. First to 2 round wins.
- Round: 180 seconds; timeout compares remaining HP percentage, then draw.
- Respawn and reset HP/position between rounds.

### Last One Standing
- Arena: survival ring with environmental pressure.
- Goal: be the last player alive; falling or reaching zero HP eliminates.
- Round: 180 seconds; shrinking danger zone can force engagement.
- First to 2 round wins.

### Combo Challenge
- Arena: training arena with respawning practice targets.
- Goal: highest style score in 90 seconds.
- Score: light hit 5, heavy hit 12, aerial hit 10, perfect dodge 18, style rank 25, kill 8.
- Score target 1,000 ends the round immediately; otherwise timer decides.

### Boss Race
- Arena: identical boss encounter for both players, with separate boss instances.
- Goal: fastest boss defeat within 300 seconds.
- Each player's clear time is recorded independently; winner is the lower time.
- If only one clears before timeout, that player wins; if neither clears, draw.

## Chaos
### Chaos Arena
- Arena: combat arena with a rotating rule modifier every 18 seconds.
- Modifiers: low gravity, slippery floor, double score, fast enemies, random style, moving hazards.
- Goal: win the duel; best of 3 rounds.

### Treasure Hunt
- Arena: arena with treasure pickups and hostile monsters.
- Goal: collect the most treasure points in 180 seconds.
- Treasure pickup: 10 points; monster defeat: 2 points.
- Rival interference is allowed; score tie is a draw.

### Random Weapon
- Arena: duel arena; forced combat style changes every 12 seconds.
- Goal: win the duel; best of 3 rounds.
- The mode chooses the active style; manual style switching is disabled during the match.

### King of the Hill
- Arena: central capture zone with clear boundary.
- Goal: accumulate control points by holding the zone.
- Each uncontested second awards 1 point; simultaneous presence contests the zone.
- Highest score after 180 seconds wins.

### Dodge Master
- Arena: timed hazard course with optional opponent pressure.
- Goal: score the most points in 90 seconds.
- Perfect dodge: 15 points; failed dodge: no points.
- Tie is a draw.

### Death Roulette
- Arena: duel arena; a random rule changes every 25 seconds.
- Rules: no jump, dodge-only scoring, heavy attacks only, low HP, double damage, short round.
- Goal: win the most rounds; best of 3.

## Co-op
### Monster Rush
- Arena: wave arena; enemies spawn in escalating waves.
- Goal: survive and clear as many waves as possible in 240 seconds.
- Team score: normal enemy 10, boss 50; both players share the objective.
- Match ends on team wipe or timer; contribution scores are shown separately.

### Boss Hunter
- Arena: one shared boss arena.
- Goal: defeat the boss together within 300 seconds.
- Shared team result; if both players are eliminated, team wipe.
- Individual damage/contribution is displayed, but no player-versus-player winner.

### Survival Co-op
- Arena: survival arena with escalating enemy pressure.
- Goal: survive together as long as possible, up to 300 seconds.
- Team wipe ends the match; shared survival time and contribution scores are shown.

## Challenge
### Target Practice
- Arena: target range with moving and stationary targets.
- Goal: highest accuracy score in 60 seconds.
- Hit: 10 points; streak and time bonuses may be added by the target system.
- Misses do not subtract points; tie is a draw.

### Obstacle Race (replaces Race Arena)
- Arena: obstacle course with a shared start and finish.
- Goal: reach the finish first within 180 seconds.
- Course elements: moving platforms, timed traps, collapsing paths, jump gaps, rotating hazards, and optional push/knockback zones.
- Checkpoints prevent a full restart after a fall; falling returns the racer to the latest checkpoint with a time penalty.
- First valid finish wins. If neither finishes, furthest checkpoint wins, then shortest remaining distance; exact tie is a draw.

## Arena themes
- Ruins Run: broken stone bridges and rotating pillars.
- Lava Rush: timed platforms above a lava floor.
- Sky Bridge: narrow floating platforms and moving bridges.
- Ice Run: slippery turns and breakable ice.
- Chaos Course: randomized obstacle sequence from approved pieces.

## Technical implementation notes
- The existing project is a single-player 3D combat prototype. The mode catalog/session and LAN lobby helper are foundations, not a finished two-player gameplay conversion.
- Player replication, remote avatar spawning, host-authoritative combat, per-player camera/input separation, mode-specific arena construction, and Android two-device QA remain integration tasks.
- Keep the current single-player main scene intact until those systems can be integrated and tested without breaking it.
