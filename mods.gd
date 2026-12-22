extends RefCounted
# 100 mode tambahan. Satu mesin, banyak mode: tiap mode = tujuan + aturan gila + musuh + peta.
# Tujuan: kill, survive, collect, hold, protect, deliver, avoid, king.

const Enemy = preload("res://enemy.gd")
const Fx = preload("res://fx.gd")
const Sfx = preload("res://sfx.gd")
const Absurd = preload("res://absurd.gd")

const CATS := ["TUJUAN", "FISIKA", "LOMBA", "SENJATA", "SOSIAL", "TEMA"]
const POOL := ["lowgrav", "highgrav", "ice", "fast", "slow", "bigjump", "huge", "tiny", "wind", "slowmo"]

static var DEFS := {}
static var ORDER: Array = []


static func _a(id: String, nm: String, desc: String, cat: int, obj: String, p: Dictionary = {}) -> void:
	var d := p.duplicate()
	d["n"] = nm
	d["d"] = desc
	d["c"] = cat
	d["obj"] = obj
	DEFS[id] = d
	ORDER.append(id)


static func init() -> void:
	if not DEFS.is_empty():
		return
	# ---- TUJUAN (1-20)
	_a("x01", "PENCURI AYAM", "Curi ayam dari kandang, bawa ke zona hijau. 4 ayam!", 0, "deliver", {"t": 120, "goal": 4, "foe": ["minion"], "cap": 3, "map": "farm", "item": Color(1.0, 0.95, 0.6)})
	_a("x02", "BOM ESTAFET", "Bom jatuh makin cepat. Lari terus 45 detik!", 0, "avoid", {"t": 45, "haz": "bomb", "rules": ["fast"], "map": "bunker"})
	_a("x03", "RAJA MAHKOTA", "Pegang mahkota 40 detik. Kena hit, mahkota jatuh!", 0, "king", {"goal": 40, "t": 120, "foe": ["bot"], "cap": 4, "map": "colosseum"})
	_a("x04", "PENJAGA TELUR", "Lindungi telur dari serbuan selama 60 detik!", 0, "protect", {"t": 60, "foe": ["runner", "minion"], "cap": 5, "map": "farm"})
	_a("x05", "TUKAR BADAN", "Tiap 12 detik posisimu tertukar dengan musuh. Kalahkan 14!", 0, "kill", {"goal": 14, "t": 100, "foe": ["minion", "warrior"], "cap": 5, "rules": ["swap"]})
	_a("x06", "KURSI MUSIK", "Zona aman pindah-pindah. Berdiri di dalamnya 25 detik total!", 0, "hold", {"goal": 25, "t": 90, "move": 6.0, "foe": ["runner"], "cap": 3, "map": "carnival"})
	_a("x07", "LAMPU MERAH", "Saat layar merah, musuh kebal. Pukul saat hijau! 12 musuh.", 0, "kill", {"goal": 12, "t": 100, "foe": ["warrior", "minion"], "cap": 5, "rules": ["redlight"]})
	_a("x08", "HANTU", "Gelap total, hanya sekitarmu yang terlihat. Kalahkan 12!", 0, "kill", {"goal": 12, "t": 100, "foe": ["runner"], "cap": 5, "rules": ["dark"], "tint": Color(0.9, 0.95, 1.0)})
	_a("x09", "PEMADAM", "Api menyebar di lantai. Menghindar 50 detik!", 0, "avoid", {"t": 50, "haz": "fire", "map": "camp"})
	_a("x10", "TUKANG POS", "Antar 6 paket ke zona hijau di kota!", 0, "deliver", {"t": 110, "goal": 6, "foe": ["minion"], "cap": 2, "map": "city", "item": Color(0.75, 0.55, 0.3)})
	_a("x11", "PENYELAMAT", "Bawa 5 korban ke zona aman, musuh mengejar!", 0, "deliver", {"t": 120, "goal": 5, "foe": ["runner", "minion"], "cap": 4, "map": "camp", "item": Color(1.0, 0.55, 0.75)})
	_a("x12", "KEMBAR BAYANGAN", "Gaya bertarung acak tiap 9 detik. Habisi 12 bot!", 0, "kill", {"goal": 12, "t": 110, "foe": ["bot"], "cap": 3, "rules": ["rndstyle"]})
	_a("x13", "PENYUSUP", "Kardus palsu dan musuh asli bercampur. Hancurkan 14!", 0, "kill", {"goal": 14, "t": 90, "foe": ["box", "minion"], "cap": 6, "still": ["box"], "map": "harbor"})
	_a("x14", "CERMIN", "Dikepung bot yang tiap gerak meniru gayamu. Bertahan 40 detik!", 0, "survive", {"t": 40, "foe": ["bot"], "cap": 3, "rules": ["rndstyle"]})
	_a("x15", "PENCURI TOPI", "Kumpulkan 14 topi emas sebelum 60 detik!", 0, "collect", {"goal": 14, "t": 60, "foe": ["runner"], "cap": 3, "item": Color(1.0, 0.8, 0.1)})
	_a("x16", "SANDERA WAKTU", "Waktu hanya 25 detik, tiap kill +4 detik. Kalahkan 20!", 0, "kill", {"goal": 20, "t": 25, "foe": ["minion", "runner"], "cap": 5, "bonus": 4.0})
	_a("x17", "PEMANEN", "Jaga benih sampai tumbuh 55 detik dari serbuan ayam!", 0, "protect", {"t": 55, "foe": ["chicken"], "cap": 7, "map": "farm", "egg": Color(0.4, 0.9, 0.3)})
	_a("x18", "PENJINAK BOM", "Kumpulkan 10 kunci sambil bom berjatuhan!", 0, "collect", {"goal": 10, "t": 70, "haz": "bomb", "map": "bunker", "item": Color(0.3, 0.8, 1.0)})
	_a("x19", "PENJAGA GERBANG", "Lindungi gerbang (inti) selama 50 detik!", 0, "protect", {"t": 50, "foe": ["shield", "runner"], "cap": 5, "egg": Color(0.5, 0.6, 1.0), "map": "colosseum"})
	_a("x20", "PEMBOBOL", "Hancurkan 25 peti secepat mungkin dalam 50 detik!", 0, "kill", {"goal": 25, "t": 50, "foe": ["box"], "cap": 9, "still": ["box"], "noatk": true, "hpm": 0.5})
	# ---- FISIKA (21-40)
	_a("x21", "KARET", "Semua orang mental seperti bola. Kalahkan 15 musuh!", 1, "kill", {"goal": 15, "t": 100, "foe": ["minion", "runner"], "cap": 6, "rules": ["bigjump", "lowgrav"]})
	_a("x22", "MAGNET", "Musuh menempel ke arahmu cepat. Bertahan 40 detik!", 1, "survive", {"t": 40, "foe": ["runner"], "cap": 8, "rules": ["fast"]})
	_a("x23", "ES LICIN", "Lantai licin! Kalahkan 14 musuh sambil meluncur.", 1, "kill", {"goal": 14, "t": 100, "foe": ["minion", "warrior"], "cap": 5, "rules": ["ice"], "map": "arctic"})
	_a("x24", "TRAMPOLIN", "Lompat super tinggi. Kumpulkan 12 bola di udara!", 1, "collect", {"goal": 12, "t": 60, "rules": ["bigjump"], "item": Color(0.4, 1.0, 0.6), "air": true})
	_a("x25", "BULAN", "Gravitasi rendah. Kalahkan 16 musuh melayang!", 1, "kill", {"goal": 16, "t": 100, "foe": ["minion"], "cap": 6, "rules": ["lowgrav"], "map": "bunker"})
	_a("x26", "BERAT JENIS", "Gravitasi berat, gerak lambat. Bertahan 40 detik.", 1, "survive", {"t": 40, "foe": ["warrior", "minion"], "cap": 5, "rules": ["highgrav", "slow"]})
	_a("x27", "BALON", "Musuh membesar jadi balon. Habisi 15 dalam 70 detik!", 1, "kill", {"goal": 15, "t": 70, "foe": ["chicken"], "cap": 8, "rules": ["lowgrav"], "tint": Color(1.0, 0.5, 0.7), "map": "carnival"})
	_a("x28", "ANGIN BERPUTAR", "Angin dorong dari arah berganti. Bertahan 45 detik!", 1, "survive", {"t": 45, "foe": ["minion", "runner"], "cap": 4, "rules": ["wind"], "map": "desert"})
	_a("x29", "PULAU MENGAMBANG", "Arena makin mengecil. Bertahan 50 detik!", 1, "survive", {"t": 50, "foe": ["runner", "warrior"], "cap": 4, "rules": ["shrink"]})
	_a("x30", "LANTAI HILANG", "Lantai terbakar tiap beberapa detik. Pindah terus 45 detik!", 1, "avoid", {"t": 45, "haz": "fire", "rules": ["fast"], "map": "desert"})
	_a("x31", "PENDULUM", "Balok raksasa berputar di tengah. Lompati 50 detik!", 1, "avoid", {"t": 50, "haz": "sweep", "map": "colosseum"})
	_a("x32", "GELINDING", "Bola-bola raksasa menggelinding. Hindari 45 detik!", 1, "avoid", {"t": 45, "haz": "balls", "map": "park"})
	_a("x33", "LEDAKAN BERANTAI", "Musuh meledak saat mati dan melukai musuh lain. Kalahkan 18!", 1, "kill", {"goal": 18, "t": 90, "foe": ["minion", "runner"], "cap": 7, "rules": ["explode"], "map": "bunker"})
	_a("x34", "PEGAS RAKSASA", "Lompat tinggi dan gravitasi rendah. Habisi 14!", 1, "kill", {"goal": 14, "t": 90, "foe": ["warrior"], "cap": 4, "rules": ["bigjump", "lowgrav"]})
	_a("x35", "ROKET", "Lari sangat cepat. Kumpulkan 14 bintang!", 1, "collect", {"goal": 14, "t": 55, "rules": ["fast"], "item": Color(1.0, 0.4, 0.2)})
	_a("x36", "SIHIR KECIL", "Kamu mengecil, musuh membesar. Kalahkan 10!", 1, "kill", {"goal": 10, "t": 100, "foe": ["minion"], "cap": 4, "rules": ["tiny", "giant"]})
	_a("x37", "RAKSASA BERGILIR", "Kamu raksasa! Hancurkan 22 musuh mini.", 1, "kill", {"goal": 22, "t": 70, "foe": ["minion", "chicken"], "cap": 9, "rules": ["huge", "mini"]})
	_a("x38", "BUMI BERGOYANG", "Angin dan gravitasi berganti. Bertahan 45 detik.", 1, "survive", {"t": 45, "foe": ["minion"], "cap": 5, "rules": ["wind", "chaos"]})
	_a("x39", "PUTARAN", "Aturan acak berganti tiap 20 detik. Bertahan 60 detik!", 1, "survive", {"t": 60, "foe": ["runner", "minion"], "cap": 5, "rules": ["chaos"]})
	_a("x40", "TARIK MENARIK", "Zona penarik berpindah. Berdiri di zona 25 detik!", 1, "hold", {"goal": 25, "t": 90, "move": 8.0, "foe": ["warrior"], "cap": 3, "rules": ["wind"]})
	# ---- LOMBA (41-55)
	_a("x41", "LARI MENEMBUS", "Kumpulkan 12 bintang sambil menerobos musuh!", 2, "collect", {"goal": 12, "t": 55, "foe": ["runner"], "cap": 6, "item": Color(1.0, 0.85, 0.2), "map": "track"})
	_a("x42", "SLALOM", "Kumpulkan 15 bola berurutan, hindari musuh!", 2, "collect", {"goal": 15, "t": 60, "foe": ["runner", "runner"], "cap": 4, "item": Color(0.3, 0.9, 1.0), "map": "park"})
	_a("x43", "TANGGA NAIK", "Antar 5 paket sambil lompat-lompat!", 2, "deliver", {"t": 110, "goal": 5, "rules": ["bigjump"], "foe": ["minion"], "cap": 2, "item": Color(0.9, 0.5, 0.2), "map": "park"})
	_a("x44", "TEROWONGAN", "Kejar dan habisi 14 ayam yang kabur!", 2, "kill", {"goal": 14, "t": 70, "foe": ["chicken"], "cap": 6, "flee": true, "noatk": true, "tint": Color(1.0, 0.85, 0.2), "map": "farm"})
	_a("x45", "PASIR HISAP", "Gerak lambat! Kumpulkan 10 koin dari serbuan.", 2, "collect", {"goal": 10, "t": 70, "foe": ["minion"], "cap": 4, "rules": ["slow"], "item": Color(1.0, 0.8, 0.2), "map": "desert"})
	_a("x46", "JEMBATAN PUTUS", "Arena menyusut, kumpulkan 10 koin dan bertahan!", 2, "collect", {"goal": 10, "t": 70, "rules": ["shrink"], "item": Color(1.0, 0.8, 0.2)})
	_a("x47", "ROLLER COASTER", "Bola menggelinding, kumpulkan 10 koin!", 2, "collect", {"goal": 10, "t": 70, "haz": "balls", "item": Color(1.0, 0.8, 0.2), "map": "carnival"})
	_a("x48", "SELANCAR", "Seluruh lantai licin. Kumpulkan 14 bintang!", 2, "collect", {"goal": 14, "t": 60, "rules": ["ice"], "item": Color(0.4, 0.9, 1.0), "map": "arctic"})
	_a("x49", "LABIRIN", "Cari dan antar 5 paket dengan layar gelap!", 2, "deliver", {"t": 120, "goal": 5, "rules": ["dark"], "foe": ["minion"], "cap": 3, "item": Color(1.0, 0.8, 0.3)})
	_a("x50", "PINTU RAHASIA", "Zona aman pindah tiap 5 detik. Tahan 22 detik!", 2, "hold", {"goal": 22, "t": 80, "move": 5.0, "foe": ["runner"], "cap": 3, "map": "colosseum"})
	_a("x51", "LOMPAT AWAN", "Kumpulkan 12 bola di udara dengan gravitasi rendah!", 2, "collect", {"goal": 12, "t": 60, "rules": ["lowgrav", "bigjump"], "item": Color(0.9, 0.95, 1.0), "air": true})
	_a("x52", "SIRKUIT SUMO", "Zona ring pindah, dorong semua orang keluar zona!", 2, "hold", {"goal": 28, "t": 100, "move": 9.0, "foe": ["bot"], "cap": 3, "map": "colosseum"})
	_a("x53", "SUNGAI DERAS", "Arus (angin) deras. Kumpulkan 10 koin!", 2, "collect", {"goal": 10, "t": 65, "rules": ["wind"], "item": Color(0.3, 0.8, 1.0), "map": "harbor"})
	_a("x54", "SKI", "Licin, kumpulkan 12 bintang dari lereng salju!", 2, "collect", {"goal": 12, "t": 60, "rules": ["ice", "fast"], "item": Color(1.0, 1.0, 1.0), "map": "arctic"})
	_a("x55", "PARASUT", "Gravitasi rendah, kumpulkan 14 bintang melayang!", 2, "collect", {"goal": 14, "t": 60, "rules": ["lowgrav"], "item": Color(1.0, 0.6, 0.2), "air": true})
	# ---- SENJATA (56-70)
	_a("x56", "TONGKAT PEMUKUL", "Hanya tinju. Pukul 15 musuh sampai terlempar!", 3, "kill", {"goal": 15, "t": 90, "foe": ["minion", "runner"], "cap": 5, "style": 1})
	_a("x57", "SAPU TERBANG", "Kungfu dengan gravitasi rendah. Kalahkan 15!", 3, "kill", {"goal": 15, "t": 90, "foe": ["runner", "minion"], "cap": 5, "style": 3, "rules": ["lowgrav"]})
	_a("x58", "JARING", "Sumo dorong. Habisi 14 musuh besar!", 3, "kill", {"goal": 14, "t": 90, "foe": ["shield", "minion"], "cap": 5, "style": 4})
	_a("x59", "PALU RAKSASA", "Kamu raksasa bergaya sumo. Kalahkan 18!", 3, "kill", {"goal": 18, "t": 90, "foe": ["minion", "bot"], "cap": 6, "style": 4, "rules": ["huge"]})
	_a("x60", "TALI", "Tembak saja! Kalahkan 16 musuh dari jauh.", 3, "kill", {"goal": 16, "t": 100, "foe": ["minion", "runner"], "cap": 5, "style": 2})
	_a("x61", "BOOMERANG", "Tembak dan ledakkan. Kalahkan 18 musuh!", 3, "kill", {"goal": 18, "t": 100, "foe": ["minion", "runner"], "cap": 6, "style": 2, "rules": ["explode"]})
	_a("x62", "KIPAS", "Angin kencang meniup semua. Kalahkan 14!", 3, "kill", {"goal": 14, "t": 90, "foe": ["minion"], "cap": 5, "style": 5, "rules": ["wind"]})
	_a("x63", "MIKROFON", "Gaya ngawur. Teriak, tampar, joget, 15 musuh!", 3, "kill", {"goal": 15, "t": 90, "foe": ["minion", "bot"], "cap": 5, "style": 5})
	_a("x64", "SENDOK", "Musuh kecil beterbangan. Hajar 24 musuh mini!", 3, "kill", {"goal": 24, "t": 70, "foe": ["chicken", "minion"], "cap": 10, "style": 5, "rules": ["mini"]})
	_a("x65", "RAKET", "Tinju cepat. Habisi 16 pelari!", 3, "kill", {"goal": 16, "t": 80, "foe": ["runner"], "cap": 6, "style": 1, "rules": ["fast"]})
	_a("x66", "YOYO", "Tembak sambil lari. Kalahkan 15!", 3, "kill", {"goal": 15, "t": 90, "foe": ["runner", "thrower"], "cap": 5, "style": 2, "rules": ["fast"]})
	_a("x67", "TAMENG", "Kungfu dengan satu nyawa tipis. Kalahkan 12!", 3, "kill", {"goal": 12, "t": 100, "foe": ["warrior"], "cap": 4, "style": 3, "rules": ["glass"]})
	_a("x68", "PISTOL AIR", "Tembak! Habisi 20 musuh pelempar.", 3, "kill", {"goal": 20, "t": 100, "foe": ["thrower", "minion"], "cap": 6, "style": 2})
	_a("x69", "JANGKAR", "Sumo berat dan gravitasi kuat. 12 musuh!", 3, "kill", {"goal": 12, "t": 90, "foe": ["warrior"], "cap": 4, "style": 4, "rules": ["highgrav"]})
	_a("x70", "KEMBANG API", "Tembak dan ledakkan musuh bertubi-tubi. 20 kill!", 3, "kill", {"goal": 20, "t": 90, "foe": ["minion", "runner"], "cap": 8, "style": 2, "rules": ["explode"], "map": "carnival"})
	# ---- SOSIAL (71-85)
	_a("x71", "ESTAFET PUKULAN", "Gaya bergantian tiap 9 detik. 16 musuh!", 4, "kill", {"goal": 16, "t": 100, "foe": ["bot", "minion"], "cap": 5, "rules": ["rndstyle"]})
	_a("x72", "JAGA TEMAN", "Lindungi teman lemah (inti) 55 detik!", 4, "protect", {"t": 55, "foe": ["minion", "runner"], "cap": 5, "egg": Color(1.0, 0.6, 0.8)})
	_a("x73", "PASANGAN TERIKAT", "Antar 5 paket dengan layar licin.", 4, "deliver", {"t": 120, "goal": 5, "rules": ["ice"], "foe": ["minion"], "cap": 3, "item": Color(1.0, 0.5, 0.5), "map": "arctic"})
	_a("x74", "TUKAR GAYA", "Gaya berubah tiap 9 detik dan posisi tertukar. 14 musuh!", 4, "kill", {"goal": 14, "t": 100, "foe": ["bot", "runner"], "cap": 5, "rules": ["rndstyle", "swap"]})
	_a("x75", "BOS BERGILIR", "Lawan 3 boss ayam satu per satu.", 4, "kill", {"goal": 3, "t": 150, "foe": ["boss"], "cap": 1, "hpm": 0.6, "map": "barn"})
	_a("x76", "KAPTEN", "Lindungi kapten (inti) di kolosium 60 detik!", 4, "protect", {"t": 60, "foe": ["shield", "bot"], "cap": 5, "egg": Color(1.0, 0.8, 0.2), "map": "colosseum"})
	_a("x77", "DUEL KEHORMATAN", "Bot menantang satu per satu. Kalahkan 10 duelis!", 4, "kill", {"goal": 10, "t": 120, "foe": ["bot"], "cap": 1, "map": "colosseum"})
	_a("x78", "ARENA PANGGUNG", "Penonton melempar bola, bertahan 40 detik!", 4, "avoid", {"t": 40, "haz": "balls", "rules": ["fast"], "map": "carnival"})
	_a("x79", "JURI", "Gaya acak. Habisi 20 musuh secepat mungkin dalam 70 detik!", 4, "kill", {"goal": 20, "t": 70, "foe": ["minion", "runner", "warrior"], "cap": 7, "rules": ["rndstyle"]})
	_a("x80", "LOMBA TERIAK", "Kill beruntun menambah waktu. 22 kill!", 4, "kill", {"goal": 22, "t": 30, "foe": ["minion", "runner"], "cap": 7, "bonus": 3.0})
	_a("x81", "KERJA SAMA BOLA", "Antar 6 paket ke zona hijau dari lapangan.", 4, "deliver", {"t": 120, "goal": 6, "foe": ["runner"], "cap": 3, "item": Color(1.0, 1.0, 1.0), "map": "pitch"})
	_a("x82", "PENJAGA PINTU", "Jaga gawang (inti) dari musuh 50 detik.", 4, "protect", {"t": 50, "foe": ["runner", "minion"], "cap": 6, "egg": Color(0.9, 0.9, 0.9), "map": "pitch"})
	_a("x83", "KOMANDAN", "Kuasai zona yang berpindah selama 28 detik!", 4, "hold", {"goal": 28, "t": 100, "move": 10.0, "foe": ["bot", "minion"], "cap": 4})
	_a("x84", "LEMPAR PELUKAN", "Antar 5 bayi ayam ke zona aman!", 4, "deliver", {"t": 120, "goal": 5, "foe": ["chicken"], "cap": 4, "item": Color(1.0, 0.95, 0.5), "map": "farm"})
	_a("x85", "TURNAMEN GILA", "Aturan acak tiap 20 detik. Kalahkan 20 musuh!", 4, "kill", {"goal": 20, "t": 120, "foe": ["minion", "bot", "warrior"], "cap": 6, "rules": ["chaos", "rndstyle"]})
	# ---- TEMA (86-100)
	_a("x86", "DUNIA PERMEN", "Arena manis. Kumpulkan 15 permen sambil dikejar!", 5, "collect", {"goal": 15, "t": 60, "foe": ["runner"], "cap": 4, "item": Color(1.0, 0.4, 0.75), "map": "carnival"})
	_a("x87", "DUNIA ES", "Kutub licin. Bertahan 45 detik dari serbuan!", 5, "survive", {"t": 45, "foe": ["minion", "warrior"], "cap": 5, "rules": ["ice"], "map": "arctic", "tint": Color(0.7, 0.85, 1.0)})
	_a("x88", "DUNIA DAPUR", "Pecahkan 22 panci (kardus) dalam 45 detik!", 5, "kill", {"goal": 22, "t": 45, "foe": ["box"], "cap": 9, "still": ["box"], "noatk": true, "hpm": 0.5, "map": "harbor"})
	_a("x89", "DUNIA MAINAN", "Mainan mini menyerang. Habisi 24!", 5, "kill", {"goal": 24, "t": 80, "foe": ["minion", "runner"], "cap": 10, "rules": ["mini"], "map": "carnival"})
	_a("x90", "DUNIA BAWAH TANAH", "Gelap, kumpulkan 10 kristal!", 5, "collect", {"goal": 10, "t": 80, "foe": ["minion"], "cap": 3, "rules": ["dark"], "item": Color(0.5, 0.9, 1.0), "map": "bunker"})
	_a("x91", "DUNIA LANGIT", "Gravitasi rendah, 14 bintang melayang!", 5, "collect", {"goal": 14, "t": 60, "rules": ["lowgrav", "bigjump"], "item": Color(1.0, 0.9, 0.5), "air": true, "map": "park"})
	_a("x92", "DUNIA AYAM", "Lautan ayam! Kalahkan 28 ayam.", 5, "kill", {"goal": 28, "t": 70, "foe": ["chicken"], "cap": 12, "map": "farm"})
	_a("x93", "DUNIA ROBOT", "Bot logam menyerbu. Kalahkan 14.", 5, "kill", {"goal": 14, "t": 100, "foe": ["bot"], "cap": 4, "tint": Color(0.7, 0.75, 0.85), "map": "bunker"})
	_a("x94", "DUNIA HANTU", "Gelap dan hantu berlari. Bertahan 40 detik!", 5, "survive", {"t": 40, "foe": ["runner"], "cap": 6, "rules": ["dark"], "tint": Color(0.9, 0.95, 1.0), "map": "camp"})
	_a("x95", "DUNIA PASAR", "Antar 6 barang di pasar kota!", 5, "deliver", {"t": 120, "goal": 6, "foe": ["minion"], "cap": 3, "item": Color(0.9, 0.6, 0.3), "map": "city"})
	_a("x96", "DUNIA SIRKUS", "Api dan bola di sirkus. Hindari 50 detik!", 5, "avoid", {"t": 50, "haz": "fire", "rules": ["wind"], "map": "carnival"})
	_a("x97", "DUNIA ZAMAN BATU", "Sumo gaya batu. Kalahkan 14 musuh besar!", 5, "kill", {"goal": 14, "t": 100, "foe": ["shield", "minion"], "cap": 5, "style": 4, "map": "desert", "tint": Color(0.6, 0.5, 0.4)})
	_a("x98", "DUNIA LUAR ANGKASA", "Gravitasi sangat rendah. Kumpulkan 12 bintang!", 5, "collect", {"goal": 12, "t": 60, "rules": ["lowgrav", "slowmo"], "item": Color(1.0, 0.9, 0.3), "air": true, "map": "bunker"})
	_a("x99", "DUNIA BAWAH LAUT", "Gerak lambat dan gelembung. Kalahkan 14!", 5, "kill", {"goal": 14, "t": 100, "foe": ["minion", "runner"], "cap": 5, "rules": ["slow", "lowgrav"], "map": "harbor", "tint": Color(0.5, 0.8, 0.9)})
	_a("x100", "DUNIA KACAU", "Semua aturan acak tiap 20 detik. Bertahan 70 detik!", 5, "survive", {"t": 70, "foe": ["minion", "runner", "warrior", "bot"], "cap": 6, "rules": ["chaos", "rndstyle"]})


# ---------------------------------------------------------------- mesin

var main: Node
var def: Dictionary = {}
var _root: Node3D
var _player: Node3D
var _t := 0.0
var _el := 0.0
var _cnt := 0.0
var _goal := 1.0
var _done := false
var _rules: Array = []
var _chaos_t := 20.0
var _swap_t := 12.0
var _style_t := 9.0
var _drain_t := 1.5
var _wind_a := 0.0
var _light_t := 4.0
var _red := false
var _tint_rect: ColorRect
var _dark_layer: CanvasLayer
var _spawn_t := 0.0
var _seq := 0
var _orbs: Array = []
var _zone: MeshInstance3D
var _zone_pos := Vector3.ZERO
var _zone_t := 0.0
var _item: MeshInstance3D
var _carry := false
var _egg: Node3D
var _crown: MeshInstance3D
var _crown_on := false
var _crown_cd := 0.0
var _last_hp := 0
var _haz: Array = []
var _haz_t := 1.0
var _bar: MeshInstance3D
var _bar_a := 0.0
var _ring: MeshInstance3D
var _hit_cd := 0.0
var _static_rules: Array = []
var _egg_lbl: Label3D
var _last_sec := 99


func start(m: Node, d: Dictionary) -> void:
	main = m
	def = d
	_player = m._player
	_root = m._world
	_t = float(d.get("t", 60.0))
	_goal = float(d.get("goal", 1))
	_cnt = 0.0
	_el = 0.0
	_done = false
	_orbs.clear()
	_haz.clear()
	_rules = []
	_static_rules = Array(d.get("rules", []))
	_apply(_static_rules)
	if "chaos" in _static_rules:
		_chaos_t = 20.0
	if d.has("style"):
		_player.style_idx = int(d["style"])
		_player.style_changed.emit(int(d["style"]))
	_last_hp = _player.hp
	match String(d["obj"]):
		"hold":
			_make_zone(5.0)
			_move_zone()
		"deliver":
			_make_zone(3.2, Color(0.3, 1.0, 0.4))
			_zone_pos = _spot(14.0, 20.0)
			_zone.position = Vector3(_zone_pos.x, 0.03, _zone_pos.z)
			_new_item()
		"protect":
			_make_egg()
		"king":
			_crown = _make_orb(Color(1.0, 0.85, 0.1), 0.6)
			_crown.position = Vector3(0, 1.2, -8)
			_pillar(_crown, Color(1.0, 0.85, 0.1), 12.0)
			_crown_on = false
		"avoid":
			if String(d.get("haz", "")) == "sweep":
				_make_bar()
	if String(d.get("haz", "")) == "sweep" and _bar == null:
		_make_bar()
	if "shrink" in _static_rules:
		_make_ring()
	if "dark" in _static_rules:
		_make_dark()
	if "redlight" in _static_rules:
		_make_tint()


# ---------------------------------------------------------------- aturan

func _clear_rules() -> void:
	Absurd.grav = 1.0
	Absurd.ice = false
	Absurd.spd = 1.0
	Absurd.jump = 1.0
	Engine.time_scale = 1.0
	_player.scale = Vector3.ONE


func _apply(rules: Array) -> void:
	_clear_rules()
	_rules = rules.duplicate()
	for r in rules:
		match String(r):
			"lowgrav":
				Absurd.grav = 0.3
			"highgrav":
				Absurd.grav = 2.2
				Absurd.jump = 1.5
			"ice":
				Absurd.ice = true
			"fast":
				Absurd.spd = 1.5
			"slow":
				Absurd.spd = 0.65
			"bigjump":
				Absurd.jump = 1.9
			"slowmo":
				Engine.time_scale = 0.65
			"huge":
				_player.scale = Vector3.ONE * 1.7
			"tiny":
				_player.scale = Vector3.ONE * 0.6


func _tick_rules(delta: float) -> void:
	if "chaos" in _static_rules:
		_chaos_t -= delta
		if _chaos_t <= 0.0:
			_chaos_t = 20.0
			var pick: Array = []
			var pool := POOL.duplicate()
			pool.shuffle()
			pick = pool.slice(0, 2)
			var base: Array = []
			for r in _static_rules:
				if r != "chaos":
					base.append(r)
			_apply(base + pick)
			main._show_banner("ATURAN BARU!\n" + ", ".join(pick).to_upper(), 2.0)
	if "wind" in _rules:
		_wind_a += delta * 0.6
		_player.position += Vector3(cos(_wind_a), 0.0, sin(_wind_a)) * 3.2 * delta
		_player._clamp_arena()
	if "swap" in _static_rules:
		_swap_t -= delta
		if _swap_t <= 0.0:
			_swap_t = 12.0
			var best: Node3D = null
			var bd := 1e9
			for e in main.get_tree().get_nodes_in_group("enemies"):
				if is_instance_valid(e) and not e._dead:
					var dd: float = e.global_position.distance_to(_player.global_position)
					if dd < bd:
						bd = dd
						best = e
			if best != null:
				var a: Vector3 = _player.position
				_player.position = best.position
				best.position = a
				Fx.ring(main, _player.global_position, Color(0.8, 0.5, 1.0), 4.0)
				main._show_banner("TUKAR TEMPAT!", 1.2)
	if "rndstyle" in _static_rules:
		_style_t -= delta
		if _style_t <= 0.0:
			_style_t = 9.0
			var n: int = [1, 2, 3, 4, 5].pick_random()
			_player.style_idx = n
			_player.style_changed.emit(n)
	if "drain" in _static_rules:
		_drain_t -= delta
		if _drain_t <= 0.0:
			_drain_t = 1.5
			_player.take_damage(2)
	if "glass" in _static_rules:
		_player.hp = mini(_player.hp, 15)
	if "redlight" in _static_rules:
		_light_t -= delta
		if _light_t <= 0.0:
			_red = not _red
			_light_t = 3.0 if _red else 4.5
			if _tint_rect != null:
				_tint_rect.visible = _red
			main._show_banner("MERAH! KEBAL" if _red else "HIJAU! SERANG", 1.0)
		if _red:
			for e in main.get_tree().get_nodes_in_group("enemies"):
				if is_instance_valid(e) and not e._dead:
					e.hp = e.max_hp
	if "shrink" in _static_rules:
		var k := clampf(_el / maxf(float(def.get("t", 60.0)), 1.0), 0.0, 1.0)
		var s := lerpf(25.0, 10.0, k)
		Absurd.lim_x0 = -s
		Absurd.lim_x1 = s
		Absurd.lim_z0 = -s
		Absurd.lim_z1 = s
		if _ring != null:
			_ring.scale = Vector3(s, 1.0, s)
		_player._clamp_arena()


# ---------------------------------------------------------------- objek

func _make_orb(c: Color, r: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = r
	sp.height = r * 2.0
	m.mesh = sp
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	mat.emission_enabled = true
	mat.emission = c
	mat.emission_energy_multiplier = 1.4
	m.material_override = mat
	_root.add_child(m)
	return m


func _pillar(parent: Node3D, c: Color, h: float = 16.0) -> void:
	var m := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.3
	cm.bottom_radius = 0.45
	cm.height = h
	m.mesh = cm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(c.r, c.g, c.b, 0.22)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = c
	mat.emission_energy_multiplier = 0.9
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.material_override = mat
	m.position.y = h * 0.5
	parent.add_child(m)


func _float(text: String, pos: Vector3, c: Color) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = 96
	l.pixel_size = 0.012
	l.modulate = c
	l.outline_size = 24
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.position = pos
	main.add_child(l)
	var tw := l.create_tween()
	tw.tween_property(l, "position:y", pos.y + 2.0, 0.8)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.8)
	tw.tween_callback(l.queue_free)


func _make_disc(rad: float, c: Color, alpha: float) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = rad
	cm.bottom_radius = rad
	cm.height = 0.05
	m.mesh = cm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(c.r, c.g, c.b, alpha)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = c
	mat.emission_energy_multiplier = 0.8
	m.material_override = mat
	_root.add_child(m)
	return m


func _spot(rmin: float, rmax: float) -> Vector3:
	var a := randf() * TAU
	var r := randf_range(rmin, rmax)
	var p := Vector3(cos(a) * r, 0.0, sin(a) * r)
	p.x = clampf(p.x, Absurd.lim_x0 + 2.0, Absurd.lim_x1 - 2.0)
	p.z = clampf(p.z, Absurd.lim_z0 + 2.0, Absurd.lim_z1 - 2.0)
	return p


func _make_zone(rad: float, c: Color = Color(1.0, 0.9, 0.2)) -> void:
	_zone = _make_disc(rad, c, 0.45)
	_zone.set_meta("rad", rad)
	_pillar(_zone, c)


func _move_zone() -> void:
	_zone_pos = _spot(0.0, 17.0)
	_zone.position = Vector3(_zone_pos.x, 0.03, _zone_pos.z)
	_zone_t = float(def.get("move", 8.0))
	Fx.ring(main, _zone_pos + Vector3(0, 0.3, 0), Color(1.0, 0.9, 0.2), 6.0)


func _new_item() -> void:
	if _item != null:
		_item.queue_free()
	var c: Color = def.get("item", Color(1.0, 0.8, 0.3))
	_item = _make_orb(c, 0.55)
	var p := _spot(5.0, 18.0)
	_item.position = Vector3(p.x, 0.9, p.z)
	_pillar(_item, c, 12.0)
	_carry = false


func _make_egg() -> void:
	var e := Egg.new()
	var c: Color = def.get("egg", Color(1.0, 1.0, 0.9))
	var mi := MeshInstance3D.new()
	var sp := SphereMesh.new()
	sp.radius = 0.8
	sp.height = 1.6
	mi.mesh = sp
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	mat.emission_enabled = true
	mat.emission = c
	mat.emission_energy_multiplier = 0.6
	mi.material_override = mat
	mi.position.y = 0.8
	e.add_child(mi)
	e.position = Vector3(0, 0, -4)
	_pillar(e, c, 12.0)
	_egg_lbl = Label3D.new()
	_egg_lbl.font_size = 72
	_egg_lbl.pixel_size = 0.012
	_egg_lbl.outline_size = 20
	_egg_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_egg_lbl.no_depth_test = true
	_egg_lbl.position = Vector3(0, 2.4, 0)
	e.add_child(_egg_lbl)
	_root.add_child(e)
	_egg = e


func _make_bar() -> void:
	_bar = MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(44.0, 0.8, 0.8)
	_bar.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.9, 0.25, 0.2)
	mat.emission_enabled = true
	mat.emission = Color(0.9, 0.25, 0.2)
	_bar.material_override = mat
	_bar.position = Vector3(0, 0.4, 0)
	_root.add_child(_bar)


func _make_ring() -> void:
	_ring = MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.985
	tm.outer_radius = 1.0
	_ring.mesh = tm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.3, 0.2)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.3, 0.2)
	_ring.material_override = mat
	_ring.position.y = 0.05
	_root.add_child(_ring)


func _make_dark() -> void:
	_dark_layer = CanvasLayer.new()
	_dark_layer.layer = 3
	var cr := ColorRect.new()
	cr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = "shader_type canvas_item;\nvoid fragment(){ vec2 u = UV - vec2(0.5, 0.55); u.x *= 1.78; float d = length(u); COLOR = vec4(0.0, 0.0, 0.03, smoothstep(0.16, 0.42, d) * 0.94); }"
	var smat := ShaderMaterial.new()
	smat.shader = sh
	cr.material = smat
	_dark_layer.add_child(cr)
	_root.add_child(_dark_layer)


func _make_tint() -> void:
	var cl := CanvasLayer.new()
	cl.layer = 3
	_tint_rect = ColorRect.new()
	_tint_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_tint_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tint_rect.color = Color(1.0, 0.1, 0.1, 0.22)
	_tint_rect.visible = false
	cl.add_child(_tint_rect)
	_root.add_child(cl)


# ---------------------------------------------------------------- musuh

func _spawn() -> void:
	var foes: Array = def.get("foe", [])
	if foes.is_empty():
		return
	var kind: String
	if bool(def.get("seq", false)):
		kind = String(foes[_seq % foes.size()])
		_seq += 1
	else:
		kind = String(foes.pick_random())
	var e: Node3D = Enemy.new()
	e.kind = kind
	e.hp_mult = float(def.get("hpm", 0.8))
	e.target = _player
	if kind in Array(def.get("still", [])):
		e.still = true
	if bool(def.get("noatk", false)):
		e.no_attack = true
	if bool(def.get("flee", false)):
		e.flee_from = _player
		e.no_attack = true
	if def.has("tint"):
		e.tint_override = def["tint"]
	e.killed.connect(main._on_enemy_killed)
	e.killed.connect(_on_kill)
	e.position = _spot(12.0, 20.0)
	main.add_child(e)
	if "giant" in _static_rules:
		e.scale = Vector3.ONE * 1.6
	elif "mini" in _static_rules:
		e.scale = Vector3.ONE * 0.6
	if _egg != null and is_instance_valid(_egg) and randf() < 0.7 and kind != "thrower":
		e.target = _egg


func _on_kill(e) -> void:
	if _done:
		return
	if String(def["obj"]) == "kill":
		_cnt += 1.0
		var b := float(def.get("bonus", 0.0))
		if b > 0.0:
			_t += b
			_float("+%ds" % int(b), _player.global_position + Vector3(0, 2.8, 0), Color(0.5, 1.0, 0.6))
	if "explode" in _static_rules and is_instance_valid(e):
		var p: Vector3 = e.global_position
		Fx.ring(main, p + Vector3(0, 0.5, 0), Color(1.0, 0.6, 0.2), 5.0)
		Fx.spark(main, p + Vector3(0, 0.8, 0), Color(1.0, 0.7, 0.2), 16, 6.0)
		for o in main.get_tree().get_nodes_in_group("enemies"):
			if o != e and is_instance_valid(o) and not o._dead and o.global_position.distance_to(p) < 4.5:
				o.take_damage(25, p, 3.0, true)


func _alive() -> int:
	return main._count_enemies()


# ---------------------------------------------------------------- bahaya

func _hurt(amount: int, src: Vector3) -> void:
	if _hit_cd > 0.0:
		return
	_hit_cd = 0.7
	_player.take_damage(amount, src, 5.0, true)


func _tick_haz(delta: float) -> void:
	var kind := String(def.get("haz", ""))
	if kind == "":
		return
	_hit_cd = maxf(_hit_cd - delta, 0.0)
	var pp: Vector3 = _player.position
	match kind:
		"bomb":
			_haz_t -= delta
			if _haz_t <= 0.0:
				_haz_t = maxf(0.35, 1.0 - _el * 0.012)
				var p := pp + Vector3(randf_range(-6, 6), 0, randf_range(-6, 6)) if randf() < 0.6 else _spot(0.0, 22.0)
				p.x = clampf(p.x, Absurd.lim_x0, Absurd.lim_x1)
				p.z = clampf(p.z, Absurd.lim_z0, Absurd.lim_z1)
				var disc := _make_disc(3.0, Color(1.0, 0.2, 0.2), 0.5)
				disc.position = Vector3(p.x, 0.05, p.z)
				_haz.append({"n": disc, "t": 1.1, "p": p})
			for h in _haz.duplicate():
				h["t"] = float(h["t"]) - delta
				if float(h["t"]) <= 0.0:
					var hp: Vector3 = h["p"]
					Fx.ring(main, hp + Vector3(0, 0.4, 0), Color(1.0, 0.5, 0.2), 6.0)
					Fx.spark(main, hp + Vector3(0, 0.6, 0), Color(1.0, 0.6, 0.2), 14, 6.0)
					Sfx.play(main, "bonk", -2.0, 0.6)
					if Vector2(pp.x - hp.x, pp.z - hp.z).length() < 3.3:
						_hurt(12, hp)
					(h["n"] as Node).queue_free()
					_haz.erase(h)
		"fire":
			_haz_t -= delta
			if _haz_t <= 0.0:
				_haz_t = maxf(0.5, 1.4 - _el * 0.015)
				var p2 := pp + Vector3(randf_range(-4, 4), 0, randf_range(-4, 4))
				p2.x = clampf(p2.x, Absurd.lim_x0, Absurd.lim_x1)
				p2.z = clampf(p2.z, Absurd.lim_z0, Absurd.lim_z1)
				var d2 := _make_disc(2.2, Color(1.0, 0.45, 0.1), 0.6)
				d2.position = Vector3(p2.x, 0.05, p2.z)
				_haz.append({"n": d2, "t": 4.5, "p": p2})
			for h in _haz.duplicate():
				h["t"] = float(h["t"]) - delta
				var hp2: Vector3 = h["p"]
				if Vector2(pp.x - hp2.x, pp.z - hp2.z).length() < 2.2 and pp.y < 0.8:
					_hurt(8, hp2)
				if float(h["t"]) <= 0.0:
					(h["n"] as Node).queue_free()
					_haz.erase(h)
		"sweep":
			_bar_a += delta * (1.1 + _el * 0.02)
			if _bar != null:
				_bar.rotation.y = _bar_a
				var dir := Vector3(cos(_bar_a), 0.0, -sin(_bar_a))
				var perp := absf(pp.x * dir.z - pp.z * dir.x)
				if perp < 0.9 and pp.y < 0.9:
					_hurt(10, Vector3.ZERO)
		"balls":
			_haz_t -= delta
			if _haz_t <= 0.0:
				_haz_t = 1.3
				var b := _make_orb(Color(0.9, 0.3, 0.3), 1.0)
				var side := randf() < 0.5
				var z := randf_range(Absurd.lim_z0 + 3, Absurd.lim_z1 - 3)
				b.position = Vector3(-27.0 if side else 27.0, 1.0, z)
				_haz.append({"n": b, "v": Vector3(9.0 if side else -9.0, 0, 0)})
			for h in _haz.duplicate():
				var bn: Node3D = h["n"]
				bn.position += (h["v"] as Vector3) * delta
				bn.rotation.z -= delta * 6.0
				var dd := Vector2(pp.x - bn.position.x, pp.z - bn.position.z).length()
				if dd < 1.5 and pp.y < 1.4:
					_hurt(10, bn.position)
				if absf(bn.position.x) > 30.0:
					bn.queue_free()
					_haz.erase(h)


# ---------------------------------------------------------------- tujuan

func _label() -> String:
	return "%d/%d" % [int(_cnt), int(_goal)]


func tick(delta: float) -> void:
	if _done:
		return
	_el += delta
	_t -= delta
	var sec := ceili(_t)
	if sec <= 5 and sec > 0 and sec != _last_sec:
		_last_sec = sec
		Sfx.play(main, "bonk", -10.0, 1.8)
	elif sec > 5:
		_last_sec = 99
	_tick_rules(delta)
	_tick_haz(delta)
	var obj := String(def["obj"])
	var foes: Array = def.get("foe", [])
	var cap := int(def.get("cap", 4))
	if not foes.is_empty():
		_spawn_t -= delta
		if _spawn_t <= 0.0 and _alive() < cap:
			_spawn_t = 0.6
			_spawn()
	var pp: Vector3 = _player.position
	var ext := ""
	match obj:
		"kill":
			ext = "  Kill %s  %ds" % [_label(), maxi(ceili(_t), 0)]
			if _cnt >= _goal:
				_win()
				return
		"survive":
			ext = "  %ds" % maxi(ceili(_t), 0)
			if _t <= 0.0:
				_win()
				return
		"collect":
			var air := bool(def.get("air", false))
			while _orbs.size() < 6:
				var c: Color = def.get("item", Color(1.0, 0.8, 0.2))
				var o := _make_orb(c, 0.5)
				var p := _spot(4.0, 22.0)
				o.position = Vector3(p.x, 2.6 if air else 0.9, p.z)
				_orbs.append(o)
			for o in _orbs.duplicate():
				var on: Node3D = o
				on.rotation.y += delta * 3.0
				on.position.y += sin(_el * 4.0 + on.position.x) * delta * 0.5
				var near := Vector2(pp.x - on.position.x, pp.z - on.position.z).length() < 1.7
				var hy := absf((pp.y + 1.0) - on.position.y) < (2.2 if air else 2.6)
				if near and hy:
					_cnt += 1.0
					_float("+1", on.global_position + Vector3(0, 0.8, 0), Color(1.0, 0.9, 0.3))
					Fx.spark(main, on.global_position, Color(1.0, 0.9, 0.3), 8, 4.0)
					Sfx.play(main, "squeak", -6.0, randf_range(1.4, 1.9))
					on.queue_free()
					_orbs.erase(o)
			ext = "  Ambil %s  %ds" % [_label(), maxi(ceili(_t), 0)]
			if _cnt >= _goal:
				_win()
				return
		"hold":
			if def.has("move"):
				_zone_t -= delta
				if _zone_t <= 0.0:
					_move_zone()
			var rad := float(_zone.get_meta("rad"))
			var inside := Vector2(pp.x - _zone_pos.x, pp.z - _zone_pos.z).length() < rad
			_cnt = maxf(_cnt + (delta if inside else -delta * 0.3), 0.0)
			ext = "  Zona %ds/%ds  %ds" % [int(_cnt), int(_goal), maxi(ceili(_t), 0)]
			if _cnt >= _goal:
				_win()
				return
		"protect":
			if _egg != null and is_instance_valid(_egg):
				ext = "  Telur %d%%  %ds" % [_egg.hp, maxi(ceili(_t), 0)]
				_egg_lbl.text = "%d%%" % _egg.hp
				_egg_lbl.modulate = Color(0.4, 1.0, 0.4).lerp(Color(1.0, 0.25, 0.2), 1.0 - float(_egg.hp) / 100.0)
				if _egg.hp <= 0:
					_lose("Inti hancur")
					return
			if _t <= 0.0:
				_win()
				return
		"deliver":
			if _item != null and is_instance_valid(_item):
				if not _carry:
					_item.rotation.y += delta * 3.0
					if Vector2(pp.x - _item.position.x, pp.z - _item.position.z).length() < 1.8:
						_carry = true
						Sfx.play(main, "squeak", -6.0, 1.6)
				else:
					_item.position = pp + Vector3(0, 2.6, 0)
					if Vector2(pp.x - _zone_pos.x, pp.z - _zone_pos.z).length() < 3.4:
						_cnt += 1.0
						_float("ANTAR!", _zone_pos + Vector3(0, 2.5, 0), Color(0.5, 1.0, 0.5))
						Fx.confetti(main, _zone_pos + Vector3(0, 1.0, 0))
						Sfx.play(main, "win", -8.0)
						_zone_pos = _spot(14.0, 21.0)
						_zone.position = Vector3(_zone_pos.x, 0.03, _zone_pos.z)
						_new_item()
			ext = "  Antar %s  %ds" % [_label(), maxi(ceili(_t), 0)]
			if _cnt >= _goal:
				_win()
				return
		"avoid":
			ext = "  %ds" % maxi(ceili(_t), 0)
			if _t <= 0.0:
				_win()
				return
		"king":
			_crown_cd = maxf(_crown_cd - delta, 0.0)
			if _crown != null:
				if not _crown_on:
					_crown.rotation.y += delta * 3.0
					if _crown_cd <= 0.0 and Vector2(pp.x - _crown.position.x, pp.z - _crown.position.z).length() < 1.8:
						_crown_on = true
						Sfx.play(main, "win", -8.0)
				else:
					_crown.position = pp + Vector3(0, 2.4, 0)
					_cnt += delta
					if _player.hp < _last_hp:
						_crown_on = false
						_crown_cd = 2.0
						_crown.position = Vector3(pp.x + randf_range(-3, 3), 1.2, pp.z + randf_range(-3, 3))
						main._show_banner("MAHKOTA JATUH!", 1.0)
			ext = "  Mahkota %ds/%ds  %ds" % [int(_cnt), int(_goal), maxi(ceili(_t), 0)]
			if _cnt >= _goal:
				_win()
				return
	_last_hp = _player.hp
	_player.carrying = _carry
	main._extra = ext
	if _t <= 0.0 and obj in ["kill", "collect", "hold", "deliver", "king"]:
		_lose("Waktu habis")


func _win() -> void:
	if _done:
		return
	_done = true
	_cleanup()
	main._finish(true, String(def["n"]))


func _lose(info: String) -> void:
	if _done:
		return
	_done = true
	_cleanup()
	main._finish(false, info)


func _cleanup() -> void:
	_player.carrying = false
	_clear_rules()
	for e in main.get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e):
			e.queue_free()


func stop() -> void:
	_done = true
	if is_instance_valid(_player):
		_player.carrying = false
	_clear_rules()


# Inti yang dilindungi (telur/gerbang/kapten)
class Egg extends Node3D:
	var hp := 100
	var _dead := false

	func take_damage(amount: int, _src: Vector3 = Vector3.ZERO, _kb: float = 0.0, _launch: bool = false) -> void:
		hp = maxi(hp - amount, 0)
		if hp <= 0:
			_dead = true
		scale = Vector3.ONE * 1.12
		create_tween().tween_property(self, "scale", Vector3.ONE, 0.15)
