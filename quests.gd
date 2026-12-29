extends RefCounted
# NPC selain Master Brom dan misinya. State per NPC: {"i": urutan, "n": hitungan, "on": diambil, "day": tanggal (papan)}.

const Items := preload("res://items.gd")

# id -> [nama, julukan, posisi, warna baju, warna tulisan]
# Dodo berdiri di mulut Stone Cave (x = 40 + 10).
const NPCS := {
	"tetua": ["Tetua Wira", "Misi Cerita", Vector3(-4.5, 0, -2.5), Color(0.3, 0.2, 0.45), Color(0.8, 0.65, 1.0)],
	"pemburu": ["Raka", "Pemburu (misi ulang)", Vector3(-12, 0, 3), Color(0.25, 0.35, 0.2), Color(0.6, 0.95, 0.5)],
	"pedagang": ["Dimas", "Pedagang (misi ulang)", Vector3(13, 0, 2.8), Color(0.15, 0.4, 0.5), Color(0.55, 0.85, 1.0)],
	"papan": ["Papan Harian", "3 misi tiap hari", Vector3(-3, 0, 4.5), Color(0.4, 0.25, 0.13), Color(1.0, 0.85, 0.3)],
	"dodo": ["Dodo", "Penambang tersesat", Vector3(50, 0, -6), Color(0.55, 0.4, 0.15), Color(1.0, 0.7, 0.4)],
}

const QUESTIONS := ["Apa", "Siapa", "Kapan", "Di mana", "Kenapa", "Bagaimana"]

# cerita gua 1: tiap misi menjawab satu pertanyaan (kadang jawabannya bohong)
const STORY := [
	{"type": "talk", "target": "dodo", "n": 1, "text": "Apa yang terjadi? Tanya Dodo di Stone Cave", "talk": "Warga bangun dengan kaki jadi batu. Dodo yang pertama melihat. Cari dia di mulut gua.", "answer": "Warga berubah jadi batu, mulai dari kaki."},
	{"type": "break", "rock": 1, "biome": 0, "n": 3, "text": "Siapa korban pertama? Pecahkan 3 Rock", "talk": "Dodo bilang ada yang terkubur di balik batu berurat. Pecahkan, cari tandanya.", "answer": "Anak penambang. Gelang namanya ada di dalam batu."},
	{"type": "kill", "n": 5, "text": "Kapan mulainya? Kalahkan 5 monster", "talk": "Para kerangka membawa catatan ronda. Rebut dari 5 ekor.", "answer": "Malam pertama sejak kau datang ke desa."},
	{"type": "break", "rock": 2, "biome": 0, "n": 2, "text": "Di mana sumbernya? Pecahkan 2 Boulder", "talk": "Catatan itu menunjuk batu raksasa di Stone Cave. Belah dua.", "answer": "Jejak abu dari Boulder mengarah ke desa, bukan ke gua."},
	{"type": "mine", "ore": 2, "n": 6, "text": "Kenapa membatu? Bawa 6 Coal", "talk": "Master Brom bilang ini ulah monster. Bawa 6 Coal, kita bakar abunya untuk bukti.", "answer": "Kata Master Brom: kutukan monster. (Benarkah?)"},
	{"type": "forge", "n": 1, "text": "Bagaimana menyembuhkan? Tempa 1 senjata", "talk": "Master bilang api tempaan bisa jadi penawar. Tempa sesuatu.", "answer": "Satu warga sembuh di dekat tungku. Besoknya, satu warga lain membatu."},
]

const DODO := [
	{"type": "break", "rock": 2, "biome": 0, "n": 1, "text": "Buka jalan: pecahkan 1 Boulder", "talk": "Kakiku terjepit sejak runtuhan. Pecahkan satu Boulder dulu!"},
	{"type": "mine", "ore": 3, "n": 5, "text": "Bawa 5 Copper ke Dodo", "talk": "Lampuku rusak. 5 Copper cukup untuk bikin yang baru."},
	{"type": "kill", "n": 10, "text": "Bersihkan 10 monster", "talk": "Aku tak bisa tidur, mereka terus mendekat."},
	{"type": "mine", "ore": 7, "n": 1, "text": "Cari 1 River Jade (langka)", "talk": "Istriku menunggu oleh-oleh. River Jade, satu saja. Pakai hokimu."},
]

# misi berikutnya milik NPC id; {} kalau sudah habis. Misi harian bergantung tanggal.
static func get_quest(id: String, s: Dictionary) -> Dictionary:
	var i: int = s.get("i", 0)
	var q := {}
	match id:
		"tetua":
			if i < STORY.size():
				q = STORY[i].duplicate()
				q.reward = 80 + 60 * i
		"dodo":
			if i < DODO.size():
				q = DODO[i].duplicate()
				q.reward = 100 + 120 * i
		"pemburu":
			var n := mini(6 + i * 2, 20)
			q = {"type": "kill", "n": n, "text": "Buru %d monster" % n, "talk": "Monster datang lagi. %d ekor, bayaran tunai." % n, "reward": n * (14 + mini(i, 30) * 2)}
		"pedagang":
			var ore: int = [0, 1, 2, 3, 4][i % 5]
			var n := mini(8 + i, 20)
			q = {"type": "mine", "ore": ore, "n": n, "text": "Kirim %d %s" % [n, Items.ore_name(ore)], "talk": "Pesanan baru: %d %s. Kubayar dua kali harga pasar." % [n, Items.ore_name(ore)], "reward": n * Items.ore_price(ore) * 2}
		"papan":
			if i < 3:
				var r := RandomNumberGenerator.new()
				r.seed = hash("%s %d" % [s.get("day", ""), i])
				var kind: int = [r.randi_range(0, 1), 2, 3][i]
				match kind:
					0: q = {"type": "break", "rock": 0, "biome": 0, "n": r.randi_range(8, 12), "text": "Harian: pecahkan Pebble"}
					1: q = {"type": "break", "rock": 1, "biome": 0, "n": r.randi_range(4, 7), "text": "Harian: pecahkan Rock"}
					2: q = {"type": "kill", "n": r.randi_range(6, 10), "text": "Harian: kalahkan monster"}
					3: q = {"type": "forge", "n": 1, "text": "Harian: tempa 1 senjata"}
				q.talk = "%s (%d/3 hari ini)" % [q.text, i + 1]
				q.reward = 150 + 100 * i
	return q
