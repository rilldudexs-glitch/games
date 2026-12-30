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

# bab gua 2-10, sambungan cerita Tetua. Tiap bab 6 langkah sesuai QUESTIONS:
# [jenis, jumlah, judul, ucapan, jawaban]. Lima langkah pertama lanjut otomatis, yang ke-6 disetor.
const CHAPTERS := [
	["Peti dari Bengkel", [
		["kill", 6, "Apa isi tambang itu? Kalahkan 6 monster", "Tambang lama ditutup Brom sendiri. Masuk dan lihat apa yang berkeliaran.", "Peti-peti berisi senjata patah, semuanya berubah jadi batu."],
		["rock", 4, "Siapa pengangkutnya? Pecahkan 4 Rock", "Ada kusir yang tak pernah pulang. Cari jejaknya di batu berurat.", "Seorang kusir arang. Daftar muatannya masih ada."],
		["ore0", 6, "Kapan dikirim? Kumpulkan 6 %s", "Karat di bijih bisa menunjukkan umur peti. Bawakan contohnya.", "Sebulan sebelum warga pertama membatu."],
		["boulder", 3, "Di mana peti dibuang? Pecahkan 3 Boulder", "Kusir itu menimbun sesuatu di balik batu besar.", "Di lorong terdalam, ditimbun tergesa-gesa."],
		["boss", 1, "Kenapa dibuang? Temui Kusir Arang", "Dia masih menjaga muatannya. Paksa dia bicara.", "Kusir: petinya datang dari bengkel Brom."],
		["forge", 1, "Bagaimana memeriksanya? Tempa pakai ore tambang", "Tempa dengan bijih dari sana. Lihat apakah logamnya ikut membatu.", "Bilahnya berurat abu-abu. Brom bilang itu biasa."]]],
	["Benih di Rimba", [
		["kill", 7, "Apa yang tumbuh di rimba? Kalahkan 7 monster", "Jamur di Spore Wilds tumbuh di atas batu. Periksa.", "Batu yang tumbuh. Seperti makhluk hidup."],
		["rock", 4, "Siapa yang menanamnya? Pecahkan 4 Rock", "Spora tak jalan sendiri. Ada yang membawanya.", "Serpihan bilah tertancap di tiap rumpun."],
		["ore0", 7, "Kapan menyebar? Kumpulkan 7 %s", "Lumut tua menyimpan musim. Ambil beberapa.", "Menyebar tiap kali ada senjata baru keluar desa."],
		["boulder", 3, "Di mana induknya? Pecahkan 3 Boulder", "Akar mengarah ke batu besar. Belah.", "Semua akar menuju satu ibu."],
		["boss", 1, "Kenapa menyebar? Temui Ibu Spora", "Induk itu lebih tua dari desa. Dengar ucapannya.", "Ibu Spora: batu itu bukan penyakit, tapi benih."],
		["forge", 1, "Bagaimana membunuh benih? Tempa pakai ore rimba", "Mungkin api bisa mematikan benih. Coba di tungku.", "Benihnya tidak mati di api. Dia berdenyut."]]],
	["Penunggu yang Jujur", [
		["kill", 8, "Apa yang membeku di jurang? Kalahkan 8 monster", "Ada orang di dalam es, kata pemburu. Turunlah.", "Penambang lama, membatu lalu membeku. Masih bernapas."],
		["rock", 4, "Siapa mereka? Pecahkan 4 Rock", "Cari tanda nama di sekitar es.", "Para pembeli pertama senjata Brom."],
		["ore0", 8, "Kapan mereka pergi? Kumpulkan 8 %s", "Lapisan es bisa dibaca seperti cincin pohon.", "Tiga musim dingin lalu, jauh sebelum kau datang."],
		["boulder", 3, "Di mana jurnal mereka? Pecahkan 3 Boulder", "Penambang selalu menyimpan catatan di bawah batu.", "Halaman terakhir: jangan percaya api Brom."],
		["boss", 1, "Kenapa dia menunggu? Temui Raksasa Beku", "Raksasa itu tidak menyerang desa. Cari tahu alasannya.", "Raksasa: aku menunggu orang yang jujur."],
		["forge", 1, "Bagaimana membuktikan diri? Tempa pakai ore beku", "Tempa sendiri, tanpa bantuan Brom.", "Senjata buatanmu sendiri pun berurat batu."]]],
	["Nama yang Dihapus", [
		["kill", 9, "Apa yang tertulis di makam? Kalahkan 9 monster", "Dinding makam penuh tulisan. Ada yang mirip tulisan Brom.", "Resep tempaan, ditulis dengan tangan yang mirip Brom."],
		["rock", 5, "Siapa yang dikubur? Pecahkan 5 Rock", "Satu nama dipahat lalu digores habis.", "Raja yang namanya dihapus dari semua catatan."],
		["ore0", 8, "Kapan namanya hilang? Kumpulkan 8 %s", "Pasir menutup goresan. Kumpulkan untuk dibandingkan.", "Goresannya baru. Belum setahun."],
		["boulder", 4, "Di mana tulisan aslinya? Pecahkan 4 Boulder", "Pemahat menyimpan cetakan di ruang tersembunyi.", "Cetakan asli beda satu huruf dengan surat Brom."],
		["boss", 1, "Kenapa dihapus? Temui Firaun Tanpa Nama", "Hanya dia yang tahu siapa penghapusnya.", "Firaun: tangan itu meniru tulisanku."],
		["forge", 1, "Bagaimana menguji surat? Tempa pakai ore makam", "Ikuti resep dinding, lihat hasilnya.", "Resep itu bukan penawar. Itu cara memberi makan batu."]]],
	["Surat Palsu", [
		["kill", 10, "Apa isi katedral? Kalahkan 10 monster", "Ada surat bertanda Brom ditemukan di Geode. Selidiki.", "Puluhan surat perintah, semua bertanda Brom."],
		["rock", 5, "Siapa penerimanya? Pecahkan 5 Rock", "Surat-surat itu dikirim ke seseorang.", "Para biarawan yang menyimpan senjata bekas."],
		["ore0", 9, "Kapan ditulis? Kumpulkan 9 %s", "Kristal menyimpan tinta. Bandingkan umurnya.", "Ditulis saat Brom sedang sakit di tempat tidur."],
		["boulder", 4, "Di mana penulisnya? Pecahkan 4 Boulder", "Pena dan tinta pasti disembunyikan dekat sini.", "Meja tulis kecil, dengan jejak cakar."],
		["boss", 1, "Kenapa dipalsukan? Temui Uskup Kristal", "Uskup membaca semua surat itu.", "Uskup: surat itu bukan ditulis Master."],
		["forge", 1, "Bagaimana mengenali peniru? Tempa pakai ore geode", "Kristal memantulkan yang asli. Tempa cerminnya.", "Di pantulan bilah ada sosok setengah monster."]]],
	["Untuk Apa Ditempa", [
		["kill", 11, "Apa yang ada di tungku tua? Kalahkan 11 monster", "Brom pernah punya tungku kedua di Magma Maw.", "Dua landasan, dua palu. Brom tidak bekerja sendiri."],
		["rock", 5, "Siapa pandai besi kedua? Pecahkan 5 Rock", "Cari milik orang itu.", "Saudara Brom, separuh manusia separuh monster."],
		["ore0", 9, "Kapan mereka berpisah? Kumpulkan 9 %s", "Abu tungku bisa dihitung umurnya.", "Saat desa mengusir sang saudara."],
		["boulder", 4, "Di mana janji mereka? Pecahkan 4 Boulder", "Saudara biasanya memahat janji di batu.", "Dipahat: kau menempa, aku yang menulis."],
		["boss", 1, "Kenapa Brom diam? Temui Raja Bara", "Raja Bara menyaksikan semuanya.", "Raja: tanya siapa yang menempa senjatamu, dan untuk apa."],
		["forge", 1, "Bagaimana apinya bekerja? Tempa pakai ore magma", "Nyalakan sekali lagi dan perhatikan.", "Tiap tempaan mengirim abu wabah ke udara."]]],
	["Yang Tenggelam", [
		["kill", 12, "Apa yang tenggelam? Kalahkan 12 monster", "Brom membuang sesuatu ke palung tiap bulan.", "Ratusan senjata, semuanya tumbuh batu."],
		["rock", 6, "Siapa yang membuangnya? Pecahkan 6 Rock", "Cari cap di gagangnya.", "Cap Brom. Sebagian capmu."],
		["ore0", 10, "Kapan dibuang? Kumpulkan 10 %s", "Karang tumbuh pelan. Ukur.", "Yang terbaru minggu lalu."],
		["boulder", 4, "Di mana arus membawanya? Pecahkan 4 Boulder", "Ikuti arusnya.", "Ke bawah, menuju Plagueheart."],
		["boss", 1, "Kenapa Brom membuang? Temui Induk Kepiting", "Dia bersarang di atas tumpukan itu.", "Induk: semua senjata buatanmu tenggelam di sini."],
		["forge", 1, "Bagaimana menahannya? Tempa pakai ore palung", "Coba tempaan yang tidak menumbuhkan batu.", "Lebih lambat, tapi tetap tumbuh."]]],
	["Si Peniru", [
		["kill", 12, "Apa yang mengintai dalam gelap? Kalahkan 12 monster", "Sesuatu di Lightless Hollow menulis surat. Cari.", "Ribuan latihan tulisan tangan di dinding."],
		["rock", 6, "Siapa Si Peniru? Pecahkan 6 Rock", "Cari barang masa kecilnya.", "Saudara Brom. Ada gambar dua anak di satu landasan."],
		["ore0", 10, "Kapan dia mulai meniru? Kumpulkan 10 %s", "Tinta dan jelaga menyimpan waktu.", "Sejak tubuhnya mulai membatu."],
		["boulder", 5, "Di mana suratnya yang terakhir? Pecahkan 5 Boulder", "Ada surat yang belum dikirim.", "Untuk Brom: berhenti, atau kita semua jadi batu."],
		["boss", 1, "Kenapa dia meniru? Temui Si Peniru", "Waktunya bicara langsung.", "Peniru: aku meniru tulisannya. Dia yang memintaku."],
		["forge", 1, "Bagaimana menghentikan Brom? Tempa pakai ore hollow", "Buktikan kau tahu seluruh ceritanya.", "Brom mengaku: ia menempa agar saudaranya tetap hidup."]]],
	["Jantung Wabah", [
		["kill", 14, "Apa yang berdenyut di dasar? Kalahkan 14 monster", "Semua akar, arus, dan abu berakhir di Plagueheart.", "Sebuah jantung batu yang makan dari tempaan."],
		["rock", 6, "Siapa yang memberinya makan? Pecahkan 6 Rock", "Lihat apa yang menancap di uratnya.", "Senjatamu. Setiap satu yang pernah kau tempa."],
		["ore0", 12, "Kapan ia bangun penuh? Kumpulkan 12 %s", "Hitung denyutnya dari urat bijih.", "Malam ini, kalau tidak dihentikan."],
		["boulder", 5, "Di mana intinya? Pecahkan 5 Boulder", "Buka jalan ke pusatnya.", "Di balik dinding terakhir."],
		["boss", 1, "Kenapa harus kau? Hadapi Jantung Wabah", "Hanya yang memberinya makan yang bisa membuatnya kelaparan.", "Jantung: setiap senjata yang kau tempa memberiku makan."],
		["forge", 1, "Bagaimana mengakhirinya? Tempa pakai ore Plagueheart", "Satu tempaan terakhir, dengan bahan dari jantungnya sendiri.", "Jantung diam. Warga bangun. Brom memadamkan tungkunya."]]],
]

static func story_size() -> int:
	return STORY.size() + CHAPTERS.size() * 6

# langkah ke-i cerita Tetua, i sudah melewati gua 1
static func chapter_step(i: int) -> Dictionary:
	var at := i - STORY.size()
	var b := at / 6 + 1
	var s := at % 6
	var e: Array = CHAPTERS[b - 1][1][s]
	var q := {"n": e[1], "text": e[2], "talk": "Bab %d, %s. %s" % [b + 1, CHAPTERS[b - 1][0], e[3]], "answer": e[4], "biome": b, "auto": s < 5, "reward": 150 * b + 60 * s}
	match e[0]:
		"kill":
			q.merge({"type": "kill", "at": b})
		"rock", "boulder":
			q.merge({"type": "break", "rock": 1 if e[0] == "rock" else 2})
		"ore0":
			q.merge({"type": "mine", "ore": Items.ore_key(b, 0)})
			q.text = q.text % Items.ore_name(q.ore)
		"boss":
			q.merge({"type": "boss", "at": b})
		"forge":
			q.merge({"type": "forge", "at": b})
	return q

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
			elif i < story_size():
				q = chapter_step(i)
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
