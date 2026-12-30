class_name Achievements
# Achievement dan title hadiahnya. Tiap baris: [id, nama, syarat, hitungan, target, title, warna]

const LIST := [
	["batu1", "Ayunan Pertama", "Pecahkan 1 batu", "rock", 1, "Penambang Baru", Color(0.8, 0.8, 0.8)],
	["batu100", "Tangan Kapalan", "Pecahkan 100 batu", "rock", 100, "Pemecah Batu", Color(0.55, 0.85, 0.55)],
	["batu1000", "Gunung pun Rata", "Pecahkan 1000 batu", "rock", 1000, "Raja Tambang", Color(1.0, 0.7, 0.2)],
	["langka", "Mata Jeli", "Dapat ore Mythic ke atas", "rare", 1, "Pemburu Permata", Color(0.4, 0.85, 1.0)],
	["tempa1", "Besi Panas", "Tempa 1 barang", "forge", 1, "Murid Pandai Besi", Color(0.9, 0.6, 0.35)],
	["tempa50", "Palu Tak Lelah", "Tempa 50 barang", "forge", 50, "Master Tempa", Color(1.0, 0.5, 0.15)],
	["kill10", "Berani Dulu", "Kalahkan 10 musuh", "kill", 10, "Petarung", Color(0.85, 0.85, 0.95)],
	["kill500", "Badai Pedang", "Kalahkan 500 musuh", "kill", 500, "Pembantai Gua", Color(1.0, 0.35, 0.3)],
	["boss1", "Raja Tumbang", "Kalahkan 1 boss", "boss", 1, "Penakluk Raja", Color(0.85, 0.5, 1.0)],
	["boss20", "Tak Ada Takhta", "Kalahkan 20 boss", "boss", 20, "Pemusnah Raja", Color(1.0, 0.3, 0.8)],
	["level10", "Mulai Kuat", "Capai level 10", "level", 10, "Petualang", Color(0.6, 0.9, 1.0)],
	["level50", "Legenda Hidup", "Capai level 50", "level", 50, "Legenda", Color(1.0, 0.85, 0.3)],
	["kaya", "Kantong Tebal", "Pegang 10000 koin", "money", 10000, "Saudagar", Color(1.0, 0.85, 0.3)],
	["mastery", "Satu Jiwa Senjata", "Mastery senjata 20", "mastery", 20, "Ahli Senjata", Color(0.5, 1.0, 0.9)],
	["cerita", "Jawaban Pertama", "Tamatkan cerita bab 1", "story", 6, "Pencari Kebenaran", Color(0.75, 0.65, 1.0)],
	["tamat", "Wabah Berakhir", "Tamatkan seluruh cerita", "story", 60, "World Forger", Color(1.0, 0.95, 0.6)],
]

static func find(id: String) -> Array:
	for a: Array in LIST:
		if a[0] == id:
			return a
	return []
