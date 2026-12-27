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

# ---------- tempa: jumlah ore -> jenis, multiplier ore -> kekuatan ----------

const MIN_ORE := 3
const MAX_ORE := 30
const WEAPON_IDEAL := [3, 6, 16, 25, 12, 20, 9, 30]  # jumlah ore paling pas per model
const ARMOR_IDEAL := [3, 18, 9]  # helm, zirah, sepatu
const QUALITY_MULT := [0.9, 1.0, 1.15]

static func ore_mult(k: int) -> float:
	return snappedf(pow(1.32, k / 2) * (1.25 if k % 2 else 1.0), 0.01)

static func mix_mult(used: Array) -> float:
	var sum := 0.0
	for o in used:
		sum += ore_mult(o)
	return sum / maxi(used.size(), 1)

# peluang tiap jenis untuk n ore: [[indeks, peluang 0..1], ...] dari yang terbesar
static func odds(armor: bool, n: int) -> Array:
	var ideal: Array = ARMOR_IDEAL if armor else WEAPON_IDEAL
	var spread := 9.0 if armor else 5.0
	n = mini(n, ideal.max())  # lewat ukuran terbesar tetap jadi yang terbesar
	var out := []
	var total := 0.0
	for i in ideal.size():
		var w := pow(maxf(0.0, 1.0 - absf(n - ideal[i]) / spread), 2)
		if w > 0:
			out.append([i, w])
			total += w
	for e in out:
		e[1] /= total
	out.sort_custom(func(a: Array, b: Array) -> bool: return a[1] > b[1])
	return out

static func forge_item(armor: bool, used: Array, score: float, rng: RandomNumberGenerator) -> Dictionary:
	var list := odds(armor, used.size())
	var x := rng.randf()
	var kind: int = list[0][0]
	for e in list:
		x -= e[1]
		if x <= 0:
			kind = e[0]
			break
	var quality := 2 if score >= 0.75 else (1 if score >= 0.45 else 0)
	# tampilan bahan mengikuti multiplier campuran
	var variant := clampi(roundi(log(mix_mult(used)) / log(ore_mult(19)) * 15.0), 0, 15)
	return {("slot" if armor else "model"): kind, "variant": variant, "quality": quality, "ores": used.duplicate(), "f": 2}

# senjata lama (tanpa "f") tetap pakai rumus lama supaya kekuatannya tidak berubah
static func weapon_damage(w: Dictionary) -> int:
	if w.get("f", 1) == 2:
		return maxi(1, int(round(4.0 * MODEL_POWER[w.model] * mix_mult(w.ores) * QUALITY_MULT[w.quality])))
	return int(round((3 + w.variant * 2.2) * MODEL_POWER[w.model])) + w.quality * 2

# batu: [nama, peluang dapat ore kedua, peluang ore gua berikutnya, pengali HP]
const ROCKS := [["Batu biasa", 0.1, 0.0, 1.0], ["Urat ore", 0.75, 0.03, 1.4], ["Batu kristal", 0.7, 0.3, 2.0]]

# isi satu batu: [kunci ore, jumlah]
static func roll_drop(biome: int, rock: int, luck: float, rng: RandomNumberGenerator) -> Array:
	var bonus := 1.0 + luck / 100.0
	var key := ore_key(biome, 0)
	if biome < BIOMES.size() - 1 and rng.randf() < ROCKS[rock][2] * bonus:
		key = ore_key(biome + 1, 0)
	elif rng.randf() < ROCKS[rock][1] * bonus:
		key = ore_key(biome, 1)
	var count := rng.randi_range(1, 3) + (1 if rng.randf() < luck / 100.0 else 0)
	return [key, count]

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

# ---------- armor, trait ore, rune, ras ----------
# Semua bonus dalam persen: dmg, crit, leech, hp, def, speed, luck, mine

const ARMOR := ["Helm", "Zirah", "Sepatu"]
const ARMOR_POWER := [0.8, 1.3, 0.7]
const STAT_NAME := {"dmg": "Damage", "crit": "Kritikal", "leech": "Sedot HP", "hp": "HP", "def": "Pertahanan", "speed": "Kecepatan", "luck": "Hoki", "mine": "Daya tambang"}
# ore kedua tiap biome punya trait: [nama, bonus di senjata, bonus di armor]
const TRAITS := {
	1: ["Konduktif", {"speed": 6}, {"speed": 6}], 3: ["Kokoh", {"dmg": 10}, {"hp": 12}],
	5: ["Hoki", {"luck": 20}, {"luck": 20}], 7: ["Beku", {"crit": 12}, {"def": 15}],
	9: ["Rezeki", {"luck": 30}, {"luck": 30}], 11: ["Tajam", {"crit": 18}, {"hp": 18}],
	13: ["Ganas", {"dmg": 24}, {"def": 24}], 15: ["Arus", {"speed": 15}, {"speed": 15}],
	17: ["Hampa", {"crit": 24}, {"hp": 30}], 19: ["Semesta", {"dmg": 36}, {"def": 36}],
}
# rune: [nama, tempat, stat, nilai dasar]
const RUNES := [
	["Rune Api", "senjata", "dmg", 8], ["Rune Taring", "senjata", "crit", 6], ["Rune Vampir", "senjata", "leech", 5],
	["Rune Perisai", "armor", "def", 10], ["Rune Nyawa", "armor", "hp", 8], ["Rune Angin", "armor", "speed", 4],
	["Rune Hantam", "pickaxe", "mine", 12], ["Rune Harta", "pickaxe", "luck", 10],
]
# ras: nama, peluang (dari 100), rarity, warna, bonus
const RACES := [
	["Manusia", 30, 0, {"luck": 3}], ["Elf", 22, 1, {"speed": 8, "luck": 6}], ["Kurcaci", 18, 1, {"mine": 18}],
	["Golem", 13, 2, {"hp": 18, "def": 12}], ["Iblis", 9, 3, {"dmg": 15, "leech": 4}],
	["Kitsune", 5, 4, {"speed": 12, "luck": 20, "crit": 10}], ["Malaikat", 3, 5, {"dmg": 15, "speed": 14, "luck": 15}],
]
const REROLL_PRICE := 500

static func is_armor(it: Dictionary) -> bool:
	return it.has("slot")

static func item_name(it: Dictionary) -> String:
	return "%s %s" % [ARMOR[it.slot], VARIANTS[it.variant]] if is_armor(it) else weapon_name(it)

static func armor_def(a: Dictionary) -> int:
	if a.get("f", 1) == 2:
		return maxi(1, int(round(2.0 * ARMOR_POWER[a.slot] * mix_mult(a.ores) * QUALITY_MULT[a.quality])))
	return int(round((1 + a.variant * 0.8) * ARMOR_POWER[a.slot])) + a.quality

static func armor_hp(a: Dictionary) -> int:
	if a.get("f", 1) == 2:
		return armor_def(a) * 2
	return int(round((2 + a.variant * 1.6) * ARMOR_POWER[a.slot])) + a.quality

# trait aktif mulai porsi 10%, penuh di 30% (item lama: sebanding porsi)
static func trait_share(used: Array, o: int, new_rule: bool) -> float:
	var share := float(used.count(o)) / maxi(used.size(), 1)
	if not new_rule:
		return share
	return 0.0 if share < 0.1 - 0.0001 else minf(share / 0.3, 1.0)

static func trait_bonus(it: Dictionary) -> Dictionary:
	var out := {}
	var used: Array = it.get("ores", [])
	var seen := []
	for o in used:
		if TRAITS.has(o) and not o in seen:
			seen.append(o)
			var power := trait_share(used, o, it.get("f", 1) == 2)
			if power > 0:
				var part: Dictionary = TRAITS[o][2 if is_armor(it) else 1]
				for k in part:
					out[k] = out.get(k, 0.0) + float(part[k]) * power
	return out

static func rune_slot(it: Dictionary) -> String:
	return "armor" if is_armor(it) else "senjata"

static func rune_bonus(r: Dictionary) -> Dictionary:
	if r.is_empty():
		return {}
	var out := {RUNES[r.id][2]: RUNES[r.id][3] * (1.0 + 0.5 * r.level)}
	if r.sub >= 0:
		out[RUNES[r.sub][2]] = out.get(RUNES[r.sub][2], 0.0) + RUNES[r.sub][3] * 0.5
	return out

# level 0..2; 40% dapat bonus kedua dari jenis tempat yang sama
static func roll_rune(tier: int, rng: RandomNumberGenerator) -> Dictionary:
	var id := rng.randi() % RUNES.size()
	var sub := -1
	if rng.randf() < 0.4:
		var others := range(RUNES.size()).filter(func(i: int) -> bool: return i != id and RUNES[i][1] == RUNES[id][1])
		sub = others[rng.randi() % others.size()]
	return {"id": id, "sub": sub, "level": clampi(rng.randi() % 2 + tier / 5, 0, 2)}

static func roll_race(rng: RandomNumberGenerator) -> int:
	var x := rng.randi_range(1, 100)
	for i in RACES.size():
		x -= RACES[i][1]
		if x <= 0:
			return i
	return 0

static func bonus_text(b: Dictionary) -> String:
	var parts := []
	for k in b:
		parts.append("%s +%d%%" % [STAT_NAME[k], roundi(b[k])])
	return ", ".join(parts)

static func sell_price(it: Dictionary) -> int:
	return int(20 * pow(1.35, it.variant)) * (1 + it.quality)
