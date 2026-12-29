extends RefCounted
# Gua 2-10: musuh khas, boss, dan hiasan zona. Gerakan musuh ada di main.gd.

const Items := preload("res://items.gd")

# boss: nama, rangka (bone/golem), warna, aksesori, gerakan fase 1, gerakan fase 2, ucapan terakhir
# mob: nama, rangka, warna, serangan khas
const DATA := {
	1: {"boss": ["Kusir Arang", "golem", Color(0.2, 0.18, 0.2), "helm", ["charge", "sweep"], ["charge", "charge", "sweep"], "Aku cuma ngangkut... peti dari bengkel Brom."],
		"mob": ["Tukang Ledak", "bone", Color(0.45, 0.3, 0.25), "fuse"]},
	2: {"boss": ["Ibu Spora", "golem", Color(0.35, 0.6, 0.35), "jamur", ["rain", "ring"], ["rain", "rain", "sweep"], "Batu itu bukan penyakit... itu benih."],
		"mob": ["Kantung Spora", "slime", Color(0.75, 0.9, 0.4), "fuse"]},
	3: {"boss": ["Raksasa Beku", "golem", Color(0.6, 0.8, 1.0), "tanduk", ["slam", "rain"], ["slam", "sweep", "rain"], "Aku membeku menunggu orang yang jujur."],
		"mob": ["Pelempar Es", "bone", Color(0.7, 0.9, 1.0), "rain"]},
	4: {"boss": ["Firaun Tanpa Nama", "bone", Color(0.9, 0.75, 0.35), "mahkota", ["ring", "rain"], ["rain", "ring", "sweep"], "Namaku dihapus... oleh tangan yang meniru tulisanku."],
		"mob": ["Penjaga Balut", "golem", Color(0.8, 0.7, 0.5), "slam"]},
	5: {"boss": ["Uskup Kristal", "golem", Color(0.65, 0.45, 0.95), "mahkota", ["rain", "sweep"], ["rain", "slam", "sweep"], "Surat yang kau baca... bukan ditulis Master."],
		"mob": ["Biarawan Geode", "golem", Color(0.55, 0.4, 0.8), "sweep"]},
	6: {"boss": ["Raja Bara", "golem", Color(0.3, 0.12, 0.08), "tanduk", ["slam", "sweep"], ["rain", "slam", "charge", "sweep"], "Tanya siapa yang menempa senjatamu... dan untuk apa."],
		"mob": ["Anak Tungku", "slime", Color(1.0, 0.45, 0.1), "fuse"]},
	7: {"boss": ["Induk Kepiting", "golem", Color(0.75, 0.3, 0.25), "capit", ["charge", "sweep"], ["charge", "rain", "sweep"], "Di bawah sini tenggelam semua senjata buatanmu."],
		"mob": ["Kepiting Seruduk", "slime", Color(0.85, 0.4, 0.3), "charge"]},
	8: {"boss": ["Si Peniru", "bone", Color(0.3, 0.2, 0.45), "mahkota", ["charge", "ring"], ["rain", "charge", "ring", "sweep"], "Aku meniru tulisannya. Dia yang memintaku."],
		"mob": ["Arwah Pemanggil", "bone", Color(0.6, 0.4, 0.9), "ring"]},
	9: {"boss": ["Jantung Wabah", "golem", Color(0.55, 0.08, 0.1), "jantung", ["rain", "slam", "ring"], ["rain", "charge", "sweep", "rain", "slam"], "Setiap senjata yang kau tempa... memberiku makan."],
		"mob": ["Tabib Wabah", "bone", Color(0.25, 0.25, 0.22), "rain"]},
}

# hiasan khas. s = ukuran; tall = menghalangi jalan
static func prop(w: RefCounted, b: int, p: Vector3, s: float, tall: bool) -> void:
	var r: RandomNumberGenerator = w.rng
	var yr := r.randf() * TAU
	var glow: Color = Items.BIOMES[b][5][1]
	var up := func(y: float) -> Vector3: return p + Vector3(0, y * s, 0)
	match b:
		1:  # tambang terbengkalai: rangka penyangga dan peti
			if tall:
				for x in [-1.2, 1.2]:
					w.put("plank", Vector3(0.3, 3.6, 0.3) * s, p + Vector3(x, 1.8, 0) * s, w.DARKWOOD)
				w.put("plank", Vector3(3.0, 0.35, 0.35) * s, up.call(3.6), w.WOOD)
				w.put("glow", Vector3(0.35, 0.45, 0.35) * s, up.call(3.0), w.AMBER)
			else:
				for k in 3:
					w.put("plank", Vector3(0.8, 0.8, 0.8) * s, p + Vector3(k * 0.7 - 0.7, 0.4 + (k % 2) * 0.8, 0) * s, w._shade(w.WOOD, 0.3), yr)
		2:  # hutan spora: jamur raksasa dan polong
			if tall:
				w.put("plain", Vector3(0.6, 3.2, 0.6) * s, up.call(1.6), Color(0.85, 0.82, 0.7), 0.0, "drum")
				w.put("glow", Vector3(3.2, 1.1, 3.2) * s, up.call(3.6), Color(0.3, 0.85, 0.5).darkened(r.randf() * 0.3), 0.0, "cone")
			else:
				for k in 3:
					w.put("glow", Vector3(0.5, 0.6, 0.5) * s, p + Vector3(k * 0.6 - 0.6, 0.3, sin(k) * 0.4) * s, glow, k, "drum")
		3:  # jurang beku: paku es
			for k in (5 if tall else 3):
				var h := (4.0 if tall else 1.2) * r.randf_range(0.5, 1.0) * s
				w.put("glow" if k == 0 else "rock", Vector3(0.6 * s, h, 0.6 * s), p + Vector3(sin(k * 2.2) * 0.8 * s, h / 2, cos(k * 2.2) * 0.8 * s), Color(0.7, 0.9, 1.0).darkened(r.randf() * 0.25), yr, "prism")
		4:  # makam pasir: obelisk dan peti batu
			if tall:
				w.put("brick", Vector3(1.0, 4.5, 1.0) * s, up.call(2.25), Color(0.85, 0.68, 0.4), yr)
				w.put("glow", Vector3(1.0, 1.0, 1.0) * s, up.call(5.0), Color(1.0, 0.82, 0.25), yr, "cone")
			else:
				w.put("brick", Vector3(1.2, 0.7, 2.6) * s, up.call(0.35), Color(0.75, 0.6, 0.38), yr)
				w.put("glow", Vector3(0.7, 0.12, 1.9) * s, up.call(0.76), Color(1.0, 0.75, 0.2), yr)
		5:  # katedral geode: tiang kristal
			if tall:
				w.put("brick", Vector3(1.4, 0.5, 1.4) * s, up.call(0.25), Color(0.3, 0.24, 0.4))
				w.put("glow", Vector3(0.8, 4.6, 0.8) * s, up.call(2.8), Color(0.7, 0.45, 1.0).darkened(r.randf() * 0.3), yr, "drum")
				w.put("glow", Vector3(1.1, 1.3, 1.1) * s, up.call(5.7), Color(1.0, 0.7, 0.95), yr, "cone")
			else:
				for k in 4:
					w.put("glow", Vector3(0.3, 1.0 + k * 0.2, 0.3) * s, p + Vector3(k * 0.4 - 0.6, 0.5, 0) * s, glow, k, "prism", (k - 1.5) * 0.3)
		6:  # mulut magma: cerobong tungku dan landasan
			if tall:
				w.put("brick", Vector3(1.8, 3.6, 1.8) * s, up.call(1.8), Color(0.28, 0.16, 0.13), yr)
				w.put("glow", Vector3(1.9, 0.6, 1.0) * s, up.call(1.0), w.LAVA, yr)
				w.put("glow", Vector3(1.1, 0.9, 1.1) * s, up.call(3.9), w.AMBER, yr, "prism")
			else:
				w.put("plain", Vector3(0.6, 0.7, 0.6) * s, up.call(0.35), Color(0.15, 0.14, 0.16), yr)
				w.put("plain", Vector3(1.6, 0.35, 0.7) * s, up.call(0.85), Color(0.28, 0.27, 0.3), yr)
		7:  # palung tenggelam: karang dan tiang kapal
			if tall:
				w.put("plank", Vector3(0.45, 6.0, 0.45) * s, up.call(3.0), w.DARKWOOD, 0.0, "drum", 0.18)
				w.put("plank", Vector3(3.6, 0.25, 0.25) * s, up.call(4.6), w.DARKWOOD, yr)
				w.put("plain", Vector3(2.8, 1.8, 0.08) * s, up.call(3.6), Color(0.7, 0.72, 0.66), yr)
			else:
				for k in 4:
					w.put("glow", Vector3(0.25, 1.2 + r.randf(), 0.25) * s, p + Vector3(sin(k * 1.6) * 0.5, 0.6, cos(k * 1.6) * 0.5) * s, [Color(1.0, 0.45, 0.55), Color(0.2, 0.9, 0.85)][k % 2], k, "drum", 0.35)
		8:  # rongga tanpa cahaya: nisan dan lentera melayang
			if tall:
				w.put("plank", Vector3(0.5, 3.8, 0.5) * s, up.call(1.9), Color(0.08, 0.06, 0.1), yr, "drum", 0.1)
				for x in [-0.9, 0.9]:
					w.put("plank", Vector3(1.6, 0.18, 0.18) * s, p + Vector3(x, 3.0, 0) * s, Color(0.08, 0.06, 0.1))
				w.put("glow", Vector3(0.4, 0.55, 0.4) * s, p + Vector3(1.6, 2.4, 0) * s, Color(0.65, 0.35, 1.0))
			else:
				w.put("rock", Vector3(0.9, 1.3, 0.25) * s, up.call(0.65), Color(0.35, 0.34, 0.42), yr)
				w.put("glow", Vector3(0.22, 0.3, 0.22) * s, up.call(2.0 + r.randf()), Color(0.95, 0.3, 0.85), yr)
		9:  # jantung wabah: urat dan bisul menyala
			if tall:
				for k in 5:
					w.put("rock", Vector3(0.9 - k * 0.13, 1.3, 0.9 - k * 0.13) * s, p + Vector3(sin(k * 0.9) * 0.6, 0.6 + k * 1.1, cos(k * 0.9) * 0.3) * s, Color(0.35, 0.08, 0.1), k, "box", 0.25)
				w.put("glow", Vector3(1.0, 1.0, 1.0) * s, up.call(6.0), Color(1.0, 0.4, 0.05), yr)
			else:
				w.put("glow", Vector3(1.1, 0.5, 1.1) * s, up.call(0.2), Color(1.0, 0.35, 0.05), yr, "drum")
				w.put("glow", Vector3(2.6, 0.05, 0.2) * s, up.call(0.05), Color(0.8, 0.15, 0.05), yr)
	if tall:
		w.solid(p.x, p.z, 0.7 * s)

# halls = [mulut, aula 1, aula 2, api unggun, ruang boss]
static func decorate(w: RefCounted, b: int, centers: Array, open_spots: Array) -> void:
	var r: RandomNumberGenerator = w.rng
	for i in open_spots.size():  # isi terowongan dan aula
		var p: Vector3 = open_spots[i]
		prop(w, b, p, r.randf_range(0.8, 1.3), i % 3 == 0)
	for i in 8:  # aula 1: lingkaran monumen
		var a := TAU * i / 8.0 + 0.4
		prop(w, b, centers[1] + Vector3(sin(a) * 9.0, 0, cos(a) * 9.0), 1.3, i % 2 == 0)
	for i in 5:  # aula 2: dua barisan seperti jalan upacara
		for z in [-7.0, 7.0]:
			prop(w, b, centers[2] + Vector3(i * 4.5 - 9.0, 0, z), 1.0, i % 2 == 0)
	var fire: Vector3 = centers[3]
	for k in 4:
		w.put("plank", Vector3(0.3, 0.3, 1.8), fire + Vector3(0, 0.15 + k * 0.02, 0), w.DARKWOOD, k * PI / 4)
	for k in 3:
		w.put("glow", Vector3(0.7 - k * 0.18, 1.1 + k * 0.3, 0.7 - k * 0.18), fire + Vector3(0, 0.7 + k * 0.1, 0), [w.LAVA, w.AMBER, Color(1.0, 0.9, 0.4)][k], k * 0.7, "prism")
	var arena: Vector3 = centers[4]
	for i in 12:
		if i % 3 != 0:
			var a := TAU * i / 12.0
			prop(w, b, arena + Vector3(sin(a) * 13.0, 0, cos(a) * 13.0), 0.9, true)
	prop(w, b, arena + Vector3(15.0, 0, 0), 2.6, true)
