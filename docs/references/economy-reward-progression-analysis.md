# Economy & Reward Progression — Analysis

> Status: analysis/reference only. Findings describe the current code. Recommendations are proposals, not approved design decisions. No gameplay code is changed.

## Audit scope and method

Static review of `main.gd`, `items.gd`, and `forge.gd` on branch `main`. The audit covers coin sources and sinks, gathering materials, forge consumption, quest payouts, and persistence.

This is not a runtime economy test. No measured playtime, farming rate, or player behavior data is available.

## 1. Current economy structure

The current prototype has a coin counter and several reward sources, but no complete buy/sell economy.

### Coin sources

| Source | Coin reward | Conditions |
|---|---:|---|
| Slime | 1 | Per defeat |
| Golem Gua | 3 | Per defeat |
| Golem Bara (boss) | 30 | Per defeat |
| Quest 1: collect wood | 15 | Turn in quest |
| Quest 2: mine stone | 20 | Turn in quest |
| Quest 3: defeat Slimes | 25 | Turn in quest |
| Quest 4: forge weapon | 30 | Turn in quest |
| Quest 5: defeat boss | 35 | Turn in quest |

Completing all five quests awards 125 coins in total, separate from enemy-kill rewards.

Normal enemies and the boss respawn, so their coin rewards can be earned repeatedly. The reviewed code does not impose a daily limit, reward cap, or diminishing return.

### Coin sinks

No coin expenditure was found in the reviewed gameplay paths:
- Forging consumes three selected ore materials, not coins.
- Gathering consumes time and tool actions, not coins.
- Quest turn-in grants coins and does not charge a fee.
- No implemented shop purchase, material purchase, equipment purchase, repair fee, upgrade fee, or service fee was found in the reviewed files.

Therefore, coins currently accumulate without a defined gameplay use.

## 2. Materials and their economic role

The material inventory contains:
- Kayu
- Batu
- Besi
- Emas
- Kristal
- Inti Bara

The forge accepts three ores selected from Batu, Besi, Emas, Kristal, and Inti Bara. Kayu is not a forge input.

The forge consumes one unit of each selected ore and creates a weapon. Material tier contributes to the weapon tier and damage calculation. The material's practical value is therefore concentrated in forging.

No material sale value, vendor demand, conversion rate, crafting alternative, or direct coin value was found. Materials do not currently participate in a player-facing market.

## 3. Forge cost and reward relationship

The forge requires exactly three ore units. The selected materials are deducted when forging completes. There is no coin fee in the reviewed forge flow.

Weapon output depends on:
- The average tier of the three selected ores, rounded to the nearest integer.
- The dominant material, with ties favoring the higher-tier material.
- Minigame quality, which adds a damage bonus.

The resulting weapon damage is calculated as:

`2 + (tier × 3) + quality bonus`

Quality bonuses are 0 for Biasa, 2 for Bagus, and 4 for Sempurna.

This creates a material opportunity cost: ores used in a weapon are no longer available for another weapon. However, because no other ore use or sale system was found, that cost is currently limited to future forging options.

## 4. Reward distribution and repeatability

The current reward structure mixes:
- Repeatable coin rewards from respawning enemies.
- One-time coin rewards from the five-step quest chain.
- EXP and material rewards that also contribute to character and equipment progression.

Enemy rewards are fixed and do not scale with player level or enemy difficulty beyond the distinct reward values.

The code allows repeat farming because defeated enemies respawn. As a rough theoretical ceiling before travel and combat time:
- One Slime spawn can become available again after 8 seconds.
- One Golem Gua spawn can become available again after 15 seconds.
- The boss can become available again after 60 seconds.

These timers do not equal practical coins-per-minute. Actual rates depend on player damage, travel, enemy pursuit, and time spent fighting. A runtime test is needed before judging whether farming is excessive.

## 5. Persistence and display

Coins are:
- Stored in the main save JSON.
- Restored on load and clamped to a non-negative value.
- Displayed in the level/status line of the HUD.

No separate transaction history, spending confirmation, wallet capacity, or economic statistics panel was found.

## 6. Main findings

### A. Coins have no current spending purpose

This is the largest structural gap. The game awards coins but the reviewed systems do not provide a way to spend them.

**Impact:** coins are currently a score-like counter, not a functioning economy. Increasing coin rewards does not create more meaningful progression while there are no sinks.

### B. Repeatable enemy rewards create an unlimited coin source

Enemies respawn and grant fixed coins on each defeat. There is no reward cap or scaling rule in the reviewed code.

**Impact:** if future purchases have meaningful prices, repeatable enemy farming may become the dominant way to acquire purchasing power. Whether that is a real balance problem depends on actual combat and travel rates.

### C. Quest rewards are the only clear milestone coin payouts

The quest chain grants 125 coins across five turn-ins. These rewards are predictable and support the tutorial progression, but currently do not unlock a purchase or service.

**Impact:** the payout has no immediate economic decision attached to it.

### D. Materials have a crafting cost but no broader economic value

Ore has value because it improves forged weapons, but there is no alternative use or vendor value in the reviewed code.

**Impact:** material abundance and scarcity matter only in relation to forging. A future shop or crafting expansion could change that, but should not assume every material needs many uses.

### E. The forge uses materials, not coins

The player pays with gathered resources and minigame effort. Adding a coin fee would create a second cost, but it is not automatically an improvement.

**Counterpoint:** a material-only forge is easy to understand and ties crafting directly to exploration. Adding coin fees could make forging feel like an arbitrary tax unless coins have a clear source and purpose.

### F. There is no evidence yet for a need for a complex market

No buy/sell loop, price fluctuations, vendor stock, trading, or economy simulation is present.

**Impact:** implementing a large economy now would be premature. The immediate issue is simply that the coin counter has no use.

## 7. Recommendations — proposals, not approved decisions

1. **Do not increase coin rewards yet.** First define what coins are intended to buy or unlock.
2. **Choose a small number of useful coin sinks before building a full shop.** Possible categories include a limited set of services, cosmetic purchases, or convenience items. These are candidates, not approved features.
3. **Keep core progression materials meaningful.** Avoid allowing players to buy every high-tier ore cheaply if exploration and mining are intended to remain important.
4. **Measure repeatable income before balancing prices.** Test practical coins earned per minute from Slimes, Golem Gua, and the boss at several player power levels.
5. **Make milestone rewards support a clear next step.** Quest coin payouts should have a purpose once spending options exist; do not change their amounts in isolation.
6. **Avoid adding both a coin fee and heavy material cost to every activity.** Multiple costs can make progression feel grindy without adding meaningful choices.
7. **If shops are introduced, start with fixed prices and a small inventory.** Only consider dynamic prices, vendor stock cycles, or player trading if the game later needs them.
8. **Keep coin and item transaction handling centralized.** If spending is added, validate sufficient balance, deduct once, grant the purchase once, and save the resulting state.

## 8. Counterargument and scope guardrail

An economy is not automatically improved by adding vendors, dozens of items, fluctuating prices, taxes, repair fees, and multiple currencies. Those systems can create busywork and make balancing harder.

The current prototype may be better served by one clear purpose for coins, or even by keeping coins as a simple reward counter until a genuine spending need appears. Do not build a shop merely because a coin variable exists.

## 9. Validation required before implementation

- Measure real coins earned per minute from each repeatable enemy type.
- Compare coin income from combat with the total 125-coin quest payout.
- Check whether players can repeatedly defeat enemies without meaningful downtime.
- Identify the intended role of coins: convenience, cosmetics, progression unlocks, services, or something else.
- Test whether proposed purchases compete with one another and create meaningful choices.
- Check how much ore is available relative to the number of weapons players are likely to forge.
- Confirm that any future purchase saves correctly and cannot grant an item without deducting its cost.
- Verify whether players can reach desired content through gameplay without feeling forced to farm a single enemy.

## Current conclusion

The prototype currently has **coin rewards but not a functioning coin economy**. Coins come from repeatable enemy kills and one-time quest turn-ins; no coin sink was found in the reviewed files. Materials are consumed by forging, but have no broader market value or alternate economic use.

The most defensible next step is not to add a large shop or inflate rewards. First decide what useful purpose coins should serve, then test repeatable income and introduce only the smallest set of spending options that creates real player decisions.

## Next analysis topic

**World & Exploration Progression** — examine world layout, region connectivity, resource and enemy placement, cave progression, navigation guidance, and how the world communicates increasing challenge.
