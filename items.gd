extends RefCounted
# Data bahan, musuh, quest, dan hasil tempaan.

const RARITY := ["Common", "Uncommon", "Rare", "Epic", "Mythic"]
const COLOR := [Color(0.75, 0.75, 0.75), Color(0.35, 0.85, 0.35), Color(0.3, 0.6, 1.0), Color(0.75, 0.4, 1.0), Color(1.0, 0.25, 0.2)]
const MATS := {
	"kayu": {"name": "Kayu", "tier": 0, "hp": 3, "color": Color(0.6, 0.4, 0.2)},
	"batu": {"name": "Batu", "tier": 0, "hp": 3, "color": Color(0.7, 0.7, 0.75)},
	"besi": {"name": "Besi", "tier": 1, "hp": 4, "color": Color(0.85, 0.62, 0.48)},
	"emas": {"name": "Emas", "tier": 2, "hp": 5, "color": Color(1.0, 0.82, 0.2)},
	"kristal": {"name": "Kristal", "tier": 3, "hp": 6, "color": Color(0.65, 0.45, 1.0)},
	"inti": {"name": "Inti Bara", "tier": 4, "hp": 8, "color": Color(1.0, 0.3, 0.1)},
}
const ORES := ["batu", "besi", "emas", "kristal", "inti"]
const ENEMIES := {
	"slime": {"name": "Slime", "hp": 3, "dmg": 1, "speed": 2.5, "respawn": 8.0},
	"golem": {"name": "Golem Gua", "hp": 14, "dmg": 2, "speed": 1.8, "respawn": 15.0},
	"boss": {"name": "Golem Bara", "hp": 50, "dmg": 3, "speed": 1.7, "respawn": 60.0},
}
# [kunci hitungan, jumlah, teks, dialog]
const QUESTS := [
	["kayu", 3, "Kumpulkan kayu", "Tungkuku kedinginan. Bawakan 3 kayu dari Hutan Barat."],
	["batu", 3, "Tambang batu", "Ayunkan beliungmu, bawakan 3 batu!"],
	["slime", 2, "Kalahkan slime", "Slime di Rawa Utara mengganggu pedagang. Habisi 2."],
	["pedang", 1, "Tempa senjata", "Saatnya belajar. Tempa 1 pedang di landasanku."],
	["boss", 1, "Kalahkan Golem Bara", "Golem Bara bangun di Gua Timur. Kalahkan dia!"],
]
const QUALITY := [["Biasa", 0], ["Bagus", 2], ["Sempurna", 4]]

# ores: 3 kunci dari ORES, score: 0..1 dari minigame
static func forge(ores: Array, score: float) -> Dictionary:
	var tier_sum := 0
	var main_ore: String = ores[0]
	for o in ores:
		tier_sum += MATS[o].tier
		var n := ores.count(o)
		if n > ores.count(main_ore) or (n == ores.count(main_ore) and MATS[o].tier > MATS[main_ore].tier):
			main_ore = o
	var tier := roundi(tier_sum / 3.0)
	var q := 2 if score >= 0.75 else (1 if score >= 0.45 else 0)
	return {"name": "Pedang %s" % MATS[main_ore].name, "ore": main_ore, "tier": tier, "quality": q, "dmg": 2 + tier * 3 + QUALITY[q][1]}
