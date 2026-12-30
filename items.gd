extends RefCounted
# Biome, ore, pickaxe, senjata, quest, dan harga.

const RARITY := ["Common", "Uncommon", "Rare", "Epic", "Legendary", "Mythic", "Secret", "Divine", "Celestial"]
const COLOR := [Color(0.78, 0.78, 0.78), Color(0.35, 0.85, 0.35), Color(0.3, 0.62, 1.0), Color(0.75, 0.42, 1.0), Color(1.0, 0.75, 0.15), Color(1.0, 0.25, 0.2), Color(0.2, 0.9, 0.75), Color(1.0, 0.95, 0.75), Color(0.55, 0.55, 1.0)]

# nama, warna dinding, warna langit, musuh, [aksen 1], [aksen 2], julukan batu
const BIOMES := [
	["Stone Cave", Color(0.55, 0.52, 0.5), Color(0.21, 0.13, 0.14), "Kerangka", ["", Color("3fe6dc")], ["", Color("f28c4e")], "Stone"],
	["Abandoned Mine", Color(0.48, 0.44, 0.46), Color(0.1, 0.1, 0.16), "Kerangka Hangus", ["", Color("d9a98c")], ["", Color("9eb8cc")], "Mine"],
	["Spore Wilds", Color(0.34, 0.46, 0.36), Color(0.07, 0.13, 0.1), "Slime", ["", Color("eef3ff")], ["", Color("33f273")], "Spore"],
	["Frozen Abyss", Color(0.66, 0.78, 0.9), Color(0.14, 0.22, 0.34), "Golem Es", ["", Color("3373ff")], ["", Color("99f2ff")], "Frost"],
	["Sand Tomb", Color(0.72, 0.58, 0.36), Color(0.2, 0.15, 0.08), "Mumi", ["", Color("ffd133")], ["", Color("ff9e1a")], "Sand"],
	["Geode Cathedral", Color(0.46, 0.36, 0.6), Color(0.12, 0.07, 0.2), "Golem Kristal", ["", Color("b866ff")], ["", Color("ffb3f2")], "Geode"],
	["Magma Maw", Color(0.34, 0.2, 0.18), Color(0.2, 0.06, 0.03), "Iblis Lava", ["", Color("ff2640")], ["", Color("5a3380")], "Magma"],
	["Sunken Trench", Color(0.24, 0.46, 0.54), Color(0.03, 0.14, 0.2), "Kepiting Gua", ["", Color("f2e6f2")], ["", Color("33e6d9")], "Coral"],
	["Lightless Hollow", Color(0.2, 0.18, 0.28), Color(0.03, 0.02, 0.06), "Hantu", ["", Color("8033e6")], ["", Color("f233d9")], "Hollow"],
	["Plagueheart", Color(0.3, 0.24, 0.26), Color(0.16, 0.05, 0.02), "Golem Bara", ["", Color("ff660d")], ["", Color("fff299")], "Plague"],
]

# 9 ore per gua, urut dari paling biasa ke paling langka
const ORES := [
	["Gravel", "b9b4ac"], ["Clay", "c98a63"], ["Coal", "5a5a66"], ["Copper", "f28c4e"], ["Tin", "b8c4cf"], ["Zinc", "9fb7a8"], ["Brass", "dcb45a"], ["River Jade", "4fd19a"], ["Mountain Heart", "ff6a3d"],
	["Rust", "b5603a"], ["Iron", "d9a98c"], ["Nickel", "c9d1b8"], ["Old Steel", "8fa0b0"], ["Cobalt", "3a6ff0"], ["Titanium", "dfe6f2"], ["Ghost Gear", "8ff0d0"], ["Meteoric Iron", "7a5cc0"], ["Oathnail", "e0344a"],
	["Mossrock", "7fa05a"], ["Silver", "eef3ff"], ["Amber", "ffb12e"], ["Emerald", "2ff273"], ["Ancient Sap", "c8791f"], ["Sporeglass", "b8ff8a"], ["Ironroot", "8a6a4a"], ["Fungal Eye", "ff5fb0"], ["Wildheart", "58ffcf"],
	["Murky Ice", "9db4c4"], ["Snow Quartz", "f4f8ff"], ["Sapphire", "3373ff"], ["Frostsilver", "bcd8ff"], ["Evergleam", "7af0ff"], ["Frostfang", "5ab8e8"], ["Aurora", "8affc1"], ["Dragonbreath", "b59cff"], ["Winter's Tear", "e8fbff"],
	["Sandstone", "d9bd84"], ["Gold", "ffd133"], ["Topaz", "ff9e1a"], ["Lapis", "2f55c8"], ["Royal Bronze", "b9813f"], ["Scarab Gold", "c8e04a"], ["Desert Glass", "ffe9a8"], ["Pharaoh's Mask", "2fd0c0"], ["Eternal Hourglass", "ffef6e"],
	["Quartz", "ffd6f2"], ["Amethyst", "b866ff"], ["Citrine", "ffe14d"], ["Opal", "c7fff0"], ["Prism", "ff8ad8"], ["Chime Crystal", "8ad8ff"], ["Diamond", "e6ffff"], ["Soul Mirror", "a99bff"], ["Crown of Light", "fff6b0"],
	["Basalt", "6d6670"], ["Sulfur", "e8e23a"], ["Obsidian", "5a3380"], ["Ruby", "ff2640"], ["Magmite", "ff6a14"], ["Dragonscale", "c43b2a"], ["Mountain Blood", "a8001e"], ["Eruption Core", "ffa022"], ["Demon Fang", "ff2fd0"],
	["Coral", "ff7f72"], ["Shell Iron", "8fc0b8"], ["Pearl", "f2e6f2"], ["Aquamarine", "33e6d9"], ["Wreck Coin", "d8b04a"], ["Black Pearl", "4a4a78"], ["Leviathan Scale", "1fa88a"], ["Broken Trident", "6ec8ff"], ["Ocean Heart", "2a7bff"],
	["Soot", "4c4652"], ["Shadow", "8033e6"], ["Blackbone", "b9b0a0"], ["Void", "f233d9"], ["Whisper", "8fa8ff"], ["Eclipse", "ff8a2a"], ["Hollow Eye", "d0ff3a"], ["Nightmare", "d0103a"], ["Forgotten Name", "cfd0ff"],
	["Stoneflesh", "b08a86"], ["Ember Core", "ff660d"], ["Villager's Tear", "9fd8ff"], ["Fallen Star", "fff299"], ["Plague Vein", "9dff2a"], ["Broken Seal", "ff3a7a"], ["Dead Sun", "ff9a5a"], ["Master's Oath", "ffd86b"], ["Genesis", "ffffff"],
]
const PER_CAVE := 9
const ORE_COUNT := 90
# rarity tiap urutan ore, per gua (Secret 6, Divine 7, Celestial 8)
const ORE_RARITY := [
	[0, 0, 0, 0, 1, 1, 1, 1, 6], [0, 0, 0, 0, 1, 1, 1, 1, 6], [0, 0, 1, 1, 2, 2, 3, 3, 6],
	[2, 2, 2, 2, 3, 3, 3, 3, 6], [2, 2, 2, 2, 3, 3, 3, 3, 6], [2, 2, 3, 3, 4, 4, 5, 5, 6],
	[4, 4, 4, 4, 5, 5, 5, 5, 6], [4, 4, 4, 5, 5, 5, 6, 7, 7], [4, 4, 4, 5, 5, 5, 6, 7, 7],
	[4, 5, 5, 6, 6, 7, 7, 8, 8],
]
const DROP_WEIGHT := [45.0, 20.0, 12.0, 9.0, 6.0, 4.0, 2.5, 1.2, 0.3]

const MODELS := ["Belati", "Pedang", "Longsword", "Greatsword", "Katana", "Sabit", "Pedang Ganda", "Palu Godam"]
const MODEL_POWER := [0.8, 1.0, 1.15, 1.45, 1.1, 1.25, 1.2, 1.55]
# urut dari biasa ke sangar
const VARIANTS := ["Kayu", "Batu", "Tembaga", "Besi", "Perak", "Emas", "Es", "Zamrud", "Safir", "Ametis", "Rubi", "Obsidian", "Tulang Naga", "Bayangan", "Bara", "Semesta"]
const PICK_PRICE := [0, 150, 400, 900, 1800, 3200, 5500, 9000, 15000, 24000, 36000, 52000, 75000, 110000, 160000, 250000]
const QUALITY := ["Biasa", "Bagus", "Sempurna"]

static func ore_key(biome: int, i: int) -> int:
	return biome * PER_CAVE + i

static func ore_name(k: int) -> String:
	return ORES[k][0]

static func ore_color(k: int) -> Color:
	return Color(ORES[k][1] as String)

static func ore_tier(k: int) -> int:
	return k / PER_CAVE

static func ore_rarity(k: int) -> int:
	return ORE_RARITY[k / PER_CAVE][k % PER_CAVE]

static func ore_price(k: int) -> int:
	return int(8 * pow(1.6, k / PER_CAVE) * (1.0 + 0.2 * (k % PER_CAVE)))

# save lama punya 2 ore per gua: ore pertama -> urutan 0, ore kedua -> urutan 3
static func migrate_ore(old: int) -> int:
	return ore_key(old / 2, 3 if old % 2 else 0)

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
	return snappedf(pow(1.32, k / PER_CAVE) * pow(1.09, k % PER_CAVE), 0.01)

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
	var variant := clampi(roundi(log(mix_mult(used)) / log(ore_mult(ORE_COUNT - 1)) * 15.0), 0, 15)
	return {("slot" if armor else "model"): kind, "variant": variant, "quality": quality, "ores": used.duplicate(), "f": 2}

# senjata lama (tanpa "f") tetap pakai rumus lama supaya kekuatannya tidak berubah
static func weapon_damage(w: Dictionary) -> int:
	return enchanted(_base_damage(w), w)

static func _base_damage(w: Dictionary) -> int:
	if w.get("f", 1) == 2:
		return maxi(1, int(round(4.0 * MODEL_POWER[w.model] * mix_mult(w.ores) * QUALITY_MULT[w.quality])))
	return int(round((3 + w.variant * 2.2) * MODEL_POWER[w.model])) + w.quality * 2

# batu: [nama, pengali peluang ore langka, peluang ore gua berikutnya, pengali HP, ukuran, ore min, ore max]
const ROCKS := [["Pebble", 1.0, 0.0, 1.0, 1.4, 1, 2], ["Rock", 1.6, 0.03, 1.6, 2.1, 1, 3], ["Boulder", 2.5, 0.1, 2.8, 3.4, 2, 4]]

static func rock_name(biome: int, rock: int) -> String:
	return "%s %s" % [BIOMES[biome][6], ROCKS[rock][0]]

# peluang tiap ore dari satu batu (kunci -> 0..1), sama dengan hitungan roll_drop
static func rock_odds(biome: int, rock: int, luck: float) -> Dictionary:
	var bonus := 1.0 + luck / 100.0
	var next := minf(ROCKS[rock][2] * bonus, 1.0) if biome < BIOMES.size() - 1 else 0.0
	var weights := []
	var total := 0.0
	for j in PER_CAVE:
		weights.append(DROP_WEIGHT[j] * (ROCKS[rock][1] * bonus if j >= 4 else 1.0))
		total += weights[j]
	var out := {}
	for j in PER_CAVE:
		out[ore_key(biome, j)] = (1.0 - next) * weights[j] / total
	if next > 0:
		out[ore_key(biome + 1, 0)] = next
	return out

# isi satu batu: [kunci ore, jumlah]
static func roll_drop(biome: int, rock: int, luck: float, rng: RandomNumberGenerator) -> Array:
	var bonus := 1.0 + luck / 100.0
	var key := -1
	if biome < BIOMES.size() - 1 and rng.randf() < ROCKS[rock][2] * bonus:
		key = ore_key(biome + 1, 0)
	else:
		var weights := []
		var total := 0.0
		for j in PER_CAVE:
			var w: float = DROP_WEIGHT[j] * (ROCKS[rock][1] * bonus if j >= 4 else 1.0)
			weights.append(w)
			total += w
		var x := rng.randf() * total
		for j in PER_CAVE:
			x -= weights[j]
			if x <= 0:
				key = ore_key(biome, j)
				break
		if key < 0:
			key = ore_key(biome, 0)
	var count := rng.randi_range(ROCKS[rock][5], ROCKS[rock][6]) + (1 if rng.randf() < luck / 100.0 else 0)
	return [key, count]

static func quests() -> Array:
	var q := [
		{"type": "mine", "ore": 0, "n": 5, "text": "Tambang Gravel", "talk": "Tungkuku lapar. Masuk gua di timur, tambang 5 Gravel."},
		{"type": "kill", "n": 3, "text": "Kalahkan monster", "talk": "Gua itu penuh kerangka. Bereskan 3."},
		{"type": "forge", "n": 1, "text": "Tempa senjata", "talk": "Saatnya menempa. Buat 1 senjata."},
	]
	for b in range(1, 10):
		q.append({"type": "buy", "pick": b, "n": 1, "text": "Beli %s" % pick_name(b), "talk": "Batu di %s terlalu keras. Beli pickaxe baru di toko." % BIOMES[b][0]})
		q.append({"type": "mine", "ore": ore_key(b, 0), "n": 5, "text": "Tambang %s" % ore_name(ore_key(b, 0)), "talk": "Pergi ke %s, bawakan aku 5 %s." % [BIOMES[b][0], ore_name(ore_key(b, 0))]})
	for i in q.size():
		q[i]["reward"] = int(60 * pow(1.3, i))
	return q

# ---------- armor, trait ore, rune, ras ----------
# Semua bonus dalam persen: dmg, crit, leech, hp, def, speed, luck, mine

const ARMOR := ["Helm", "Zirah", "Sepatu"]
const ARMOR_POWER := [0.8, 1.3, 0.7]
const STAT_NAME := {"dmg": "Damage", "crit": "Kritikal", "leech": "Sedot HP", "hp": "HP", "def": "Pertahanan", "speed": "Kecepatan", "luck": "Hoki", "mine": "Daya tambang"}
# ore urutan ke-4 tiap gua punya trait: [nama, bonus di senjata, bonus di armor]
const TRAITS := {
	3: ["Konduktif", {"speed": 6}, {"speed": 6}], 12: ["Kokoh", {"dmg": 10}, {"hp": 12}],
	21: ["Hoki", {"luck": 20}, {"luck": 20}], 30: ["Beku", {"crit": 12}, {"def": 15}],
	39: ["Rezeki", {"luck": 30}, {"luck": 30}], 48: ["Tajam", {"crit": 18}, {"hp": 18}],
	57: ["Ganas", {"dmg": 24}, {"def": 24}], 66: ["Arus", {"speed": 15}, {"speed": 15}],
	75: ["Hampa", {"crit": 24}, {"hp": 30}], 84: ["Semesta", {"dmg": 36}, {"def": 36}],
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
	var name: String = "%s %s" % [ARMOR[it.slot], VARIANTS[it.variant]] if is_armor(it) else weapon_name(it)
	return name + (" +%d" % it.plus if it.get("plus", 0) > 0 else "")

# enchant +1..+10: peluang berhasil per level berikutnya; gagal hanya menghanguskan koin
const ENCHANT_CHANCE := [100, 95, 90, 80, 70, 60, 50, 40, 30, 20]
const ENCHANT_STEP := 0.08  # tambahan DMG/DEF per level

static func enchant_price(level: int) -> int:
	return 150 * (level + 1) * (level + 1)

static func enchanted(base: int, it: Dictionary) -> int:
	var plus: int = it.get("plus", 0)
	return base if plus <= 0 else maxi(base + plus, int(round(base * (1.0 + ENCHANT_STEP * plus))))

static func armor_def(a: Dictionary) -> int:
	return enchanted(_base_def(a), a)

static func _base_def(a: Dictionary) -> int:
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

# ore yang menentukan tampilan barang: paling banyak dipakai, seri = yang paling mahal
static func look_ore(it: Dictionary) -> int:
	var used: Array = it.get("ores", [])
	var best := -1
	for o in used:
		if best < 0 or used.count(o) > used.count(best) or (used.count(o) == used.count(best) and ore_mult(o) > ore_mult(best)):
			best = o
	return best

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
