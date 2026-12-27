extends RefCounted
# Biome, ore, pickaxe, senjata, quest, dan harga.

const RARITY := ["Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic"]
const COLOR := [Color(0.78, 0.78, 0.78), Color(0.35, 0.85, 0.35), Color(0.3, 0.62, 1.0), Color(0.75, 0.42, 1.0), Color(1.0, 0.75, 0.15), Color(1.0, 0.25, 0.2)]

# nama, warna dinding, warna langit, musuh, [ore 1, warna], [ore 2, warna]
const BIOMES := [
	["Gua Batu", Color(0.55, 0.52, 0.5), Color(0.13, 0.13, 0.17), "Kerangka", ["Batu", Color(0.75, 0.75, 0.78)], ["Tembaga", Color(0.95, 0.55, 0.3)]],
	["Gua Besi", Color(0.48, 0.44, 0.46), Color(0.1, 0.1, 0.16), "Kerangka Hangus", ["Besi", Color(0.85, 0.66, 0.55)], ["Timah", Color(0.62, 0.72, 0.8)]],
	["Gua Jamur", Color(0.34, 0.46, 0.36), Color(0.07, 0.13, 0.1), "Slime", ["Perak", Color(0.92, 0.95, 1.0)], ["Zamrud", Color(0.2, 0.95, 0.45)]],
	["Gua Es", Color(0.66, 0.78, 0.9), Color(0.14, 0.22, 0.34), "Golem Es", ["Safir", Color(0.2, 0.45, 1.0)], ["Kristal Es", Color(0.6, 0.95, 1.0)]],
	["Gua Gurun", Color(0.72, 0.58, 0.36), Color(0.2, 0.15, 0.08), "Mumi", ["Emas", Color(1.0, 0.82, 0.2)], ["Topaz", Color(1.0, 0.62, 0.1)]],
	["Gua Kristal", Color(0.46, 0.36, 0.6), Color(0.12, 0.07, 0.2), "Golem Kristal", ["Ametis", Color(0.72, 0.4, 1.0)], ["Kuarsa", Color(1.0, 0.7, 0.95)]],
	["Gua Lava", Color(0.34, 0.2, 0.18), Color(0.2, 0.06, 0.03), "Iblis Lava", ["Rubi", Color(1.0, 0.15, 0.25)], ["Obsidian", Color(0.35, 0.2, 0.5)]],
	["Gua Laut", Color(0.24, 0.46, 0.54), Color(0.03, 0.14, 0.2), "Kepiting Gua", ["Mutiara", Color(0.95, 0.9, 0.95)], ["Akuamarin", Color(0.2, 0.9, 0.85)]],
	["Gua Bayangan", Color(0.2, 0.18, 0.28), Color(0.03, 0.02, 0.06), "Hantu", ["Bayangan", Color(0.5, 0.2, 0.9)], ["Void", Color(0.95, 0.2, 0.85)]],
	["Gua Bara", Color(0.3, 0.24, 0.26), Color(0.16, 0.05, 0.02), "Golem Bara", ["Inti Bara", Color(1.0, 0.4, 0.05)], ["Bintang", Color(1.0, 0.95, 0.6)]],
]

const MODELS := ["Belati", "Pedang", "Longsword", "Greatsword", "Katana", "Sabit", "Pedang Ganda", "Palu Godam"]
const MODEL_POWER := [0.8, 1.0, 1.15, 1.45, 1.1, 1.25, 1.2, 1.55]
# urut dari biasa ke sangar
const VARIANTS := ["Kayu", "Batu", "Tembaga", "Besi", "Perak", "Emas", "Es", "Zamrud", "Safir", "Ametis", "Rubi", "Obsidian", "Tulang Naga", "Bayangan", "Bara", "Semesta"]
const PICK_PRICE := [0, 150, 400, 900, 1800, 3200, 5500, 9000, 15000, 24000, 36000, 52000, 75000, 110000, 160000, 250000]
const QUALITY := ["Biasa", "Bagus", "Sempurna"]

static func ore_key(biome: int, i: int) -> int:
	return biome * 2 + i

static func ore_name(k: int) -> String:
	return BIOMES[k / 2][4 + k % 2][0]

static func ore_color(k: int) -> Color:
	return BIOMES[k / 2][4 + k % 2][1]

static func ore_tier(k: int) -> int:
	return k / 2

static func ore_price(k: int) -> int:
	return int(8 * pow(1.6, k / 2) * (1.0 + 0.5 * (k % 2)))

static func rarity(variant: int) -> int:
	return [0, 0, 0, 1, 1, 1, 2, 2, 2, 3, 3, 3, 4, 4, 5, 5][variant]

static func pick_name(i: int) -> String:
	return "Pickaxe %s" % VARIANTS[i]

static func pick_power(i: int) -> float:
	return 1.0 + i * 0.6

static func weapon_name(w: Dictionary) -> String:
	return "%s %s" % [MODELS[w.model], VARIANTS[w.variant]]

static func weapon_damage(w: Dictionary) -> int:
	return int(round((3 + w.variant * 2.2) * MODEL_POWER[w.model])) + w.quality * 2

# score 0..1 dari minigame, luck 0..1
static func forge(model: int, ores: Array, score: float, luck: float) -> Dictionary:
	var sum := 0.0
	for o in ores:
		sum += ore_tier(o)
	var quality := 2 if score >= 0.75 else (1 if score >= 0.45 else 0)
	var variant := clampi(roundi(sum / ores.size() * 1.35) + quality + int(luck * 2.0), 0, 15)
	return {"model": model, "variant": variant, "quality": quality}

static func quests() -> Array:
	var q := [
		{"type": "mine", "ore": 0, "n": 5, "text": "Tambang Batu", "talk": "Tungkuku lapar. Masuk gua di timur, tambang 5 Batu."},
		{"type": "kill", "n": 3, "text": "Kalahkan monster", "talk": "Gua itu penuh kerangka. Bereskan 3."},
		{"type": "forge", "n": 1, "text": "Tempa senjata", "talk": "Saatnya menempa. Buat 1 senjata."},
	]
	for b in range(1, 10):
		q.append({"type": "buy", "pick": b, "n": 1, "text": "Beli %s" % pick_name(b), "talk": "Batu di %s terlalu keras. Beli pickaxe baru di toko." % BIOMES[b][0]})
		q.append({"type": "mine", "ore": ore_key(b, 0), "n": 5, "text": "Tambang %s" % BIOMES[b][4][0], "talk": "Pergi ke %s, bawakan aku 5 %s." % [BIOMES[b][0], BIOMES[b][4][0]]})
	for i in q.size():
		q[i]["reward"] = int(60 * pow(1.3, i))
	return q
