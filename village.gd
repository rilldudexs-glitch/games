class_name Village
extends RefCounted
# Ekstra desa: hadiah harian, quest ras, proyek bangunan, totem, index ore, slot tas, pulau.

const Items := preload("res://items.gd")
const Character := preload("res://character.gd")
const SLOT_START := 30
const SLOT_STEP := 10
const SLOT_MAX := 100
const ISLE_LUCK := 150.0
const ISLE_RESPAWN := 120.0
const ESSENCE_BOOST := 15  # +% peluang enchant
const ESSENCE_COST := 5
const STAT_NAME := {"rock": "Pecahkan batu", "kill": "Kalahkan musuh", "boss": "Kalahkan boss", "forge": "Tempa barang"}
# tiga langkah per ras, urutannya sama dengan Items.RACES
const RACE_QUEST := [
	[["rock", 50], ["forge", 5], ["boss", 2]], [["rock", 80], ["kill", 30], ["boss", 2]],
	[["rock", 150], ["forge", 10], ["boss", 3]], [["kill", 60], ["rock", 120], ["boss", 4]],
	[["kill", 100], ["forge", 10], ["boss", 5]], [["rock", 200], ["kill", 120], ["boss", 6]],
	[["kill", 150], ["forge", 20], ["boss", 8]],
]
# [nama, koin, gua asal ore, jumlah ore, bonus, posisi]
const PROJECTS := [
	["Air Mancur", 1000, 0, 20, {"hp": 10}, Vector3(1, 0, -33)],
	["Menara Jaga", 8000, 2, 30, {"def": 12}, Vector3(-8, 0, -36)],
	["Patung Pandai Besi", 30000, 4, 40, {"dmg": 12}, Vector3(9, 0, -32)],
	["Obelisk Bintang", 100000, 7, 50, {"luck": 20}, Vector3(18, 0, -33)],
]
# [nama, harga essence, bonus, warna]
const TOTEMS := [
	["Totem Api", 30, {"dmg": 10}, Color(1.0, 0.4, 0.15)], ["Totem Batu", 30, {"mine": 15}, Color(0.7, 0.65, 0.55)],
	["Totem Hijau", 60, {"luck": 15}, Color(0.35, 0.9, 0.45)], ["Totem Angin", 60, {"speed": 8}, Color(0.55, 0.85, 1.0)],
]
const TABS := ["Harian", "Ras", "Bangun", "Totem", "Index", "Slot Tas", "Pulau"]

var main: Node
var essence := 0
var slots := SLOT_START
var daily := ""
var streak := 0
var found := {}  # kunci ore -> true
var totem := -1
var owned := []  # totem yang sudah dibeli
var built := []  # indeks proyek selesai
var awake := []  # ras yang sudah bangkit
var race_at := {}  # ras -> [langkah, hitungan awal]
var tab := "Harian"
var page := 0
var totem_node: Node3D

func _init(main_: Node) -> void:
	main = main_

# ---------- simpan ----------

func save_data() -> Dictionary:
	return {"essence": essence, "slots": slots, "daily": daily, "streak": streak, "found": found.keys(), "totem": totem, "owned": owned, "built": built, "awake": awake, "race": race_at}

static func _ints(v: Variant, top: int) -> Array:
	var out := []
	for x in (v if v is Array else []):
		if (x is float or x is int) and int(x) >= 0 and int(x) < top and not out.has(int(x)):
			out.append(int(x))
	return out

func load_data(v: Variant) -> void:
	var d: Dictionary = v if v is Dictionary else {}
	essence = main._num(d.get("essence"))
	slots = main._num(d.get("slots"), SLOT_START, SLOT_START, SLOT_MAX)
	daily = d.daily if d.get("daily") is String else ""
	streak = main._num(d.get("streak"))
	for k: int in _ints(d.get("found"), Items.ORE_COUNT):
		found[k] = true
	owned = _ints(d.get("owned"), TOTEMS.size())
	totem = main._num(d.get("totem"), -1, -1, TOTEMS.size() - 1)
	if not owned.has(totem):
		totem = -1
	built = _ints(d.get("built"), PROJECTS.size())
	awake = _ints(d.get("awake"), Items.RACES.size())
	if d.get("race") is Dictionary:
		for k in d.race:
			var row: Variant = d.race[k]
			if row is Array and row.size() == 2:
				race_at[str(k)] = [main._num(row[0], 0, 0, 2), main._num(row[1])]

# ---------- bonus ----------

func bonus(kind: String) -> float:
	var total := 0.0
	for i: int in built:
		total += PROJECTS[i][4].get(kind, 0.0)
	if totem >= 0:
		total += TOTEMS[totem][2].get(kind, 0.0)
	if awake.has(main.race):  # ras bangkit: bonus ras +50%
		total += Items.RACES[main.race][3].get(kind, 0) * 0.5
	return total

# ---------- aturan ----------

func bag_full() -> bool:
	return main.weapons.size() + main.armors.size() >= slots

func slot_price() -> int:
	return 5000 * ((slots - SLOT_START) / SLOT_STEP + 1)

func buy_slots() -> void:
	if slots >= SLOT_MAX or main.money < slot_price():
		return
	main.money -= slot_price()
	slots += SLOT_STEP
	main._save()

static func today() -> String:
	return Time.get_date_string_from_system()

func claim_daily() -> bool:
	var now := today()
	if daily == now:
		return false
	var yesterday := Time.get_date_string_from_unix_time(Time.get_unix_time_from_datetime_string(now) - 86400)
	streak = streak + 1 if daily == yesterday else 1
	daily = now
	var day := (streak - 1) % 7 + 1
	main.money += 200 * day
	essence += 3 + (20 if day == 7 else 0)
	main.potions.sehat = mini(main.potions.sehat + 1, Potions.MAX_OWN)
	main.sfx.play("pickup")
	main._save()
	return true

# [langkah, maju, target, stat] untuk ras sekarang; kosong kalau belum diambil atau sudah bangkit
func race_step() -> Array:
	var key := str(main.race)
	if awake.has(main.race) or not race_at.has(key):
		return []
	var step: int = race_at[key][0]
	var goal: Array = RACE_QUEST[main.race][step]
	return [step, main.feats[goal[0]] - race_at[key][1], goal[1], goal[0]]

func take_race() -> void:
	if awake.has(main.race) or race_at.has(str(main.race)):
		return
	race_at[str(main.race)] = [0, main.feats[RACE_QUEST[main.race][0][0]]]
	main._save()

func finish_race_step() -> bool:
	var s := race_step()
	if s.is_empty() or s[1] < s[2]:
		return false
	var key := str(main.race)
	main.money += 1000 * (s[0] + 1)
	essence += 5 * (s[0] + 1)
	if s[0] >= 2:
		awake.append(main.race)
		race_at.erase(key)
		main._say("RAS BANGKIT! Bonus %s naik 50%%." % Items.RACES[main.race][0])
	else:
		race_at[key] = [s[0] + 1, main.feats[RACE_QUEST[main.race][s[0] + 1][0]]]
	main.sfx.play("pickup", 0.8)
	main._save()
	return true

func cave_ores(b: int) -> int:
	var total := 0
	for j in Items.PER_CAVE:
		total += main.ores[Items.ore_key(b, j)]
	return total

func build(i: int) -> bool:
	var p: Array = PROJECTS[i]
	if built.has(i) or main.money < p[1] or cave_ores(p[2]) < p[3]:
		return false
	main.money -= p[1]
	var left: int = p[3]
	for j in Items.PER_CAVE:  # ore paling umum dipakai dulu
		var k := Items.ore_key(p[2], j)
		var take := mini(left, main.ores[k])
		main.ores[k] -= take
		left -= take
	built.append(i)
	_raise(i)
	main.sfx.play("slam")
	main._save()
	return true

func use_totem(i: int) -> void:
	if not owned.has(i):
		if essence < TOTEMS[i][1]:
			return
		essence -= TOTEMS[i][1]
		owned.append(i)
		totem = i
	else:
		totem = -1 if totem == i else i
	show_totem()
	main._save()

# ---------- bentuk 3D ----------

func show_built() -> void:
	for i: int in built:
		_raise(i)
	show_totem()

func _raise(i: int) -> void:
	var n := Node3D.new()
	n.position = PROJECTS[i][5]
	main.lobby.add_child(n)
	var stone := Color(0.62, 0.6, 0.66)
	var gold := Color(1.0, 0.8, 0.3)
	var box := func(size: Vector3, at: Vector3, color: Color) -> void:
		Character.box(n, size, at, color)
	match i:
		0:
			box.call(Vector3(4, 0.6, 4), Vector3(0, 0.3, 0), stone)
			box.call(Vector3(3.4, 0.2, 3.4), Vector3(0, 0.65, 0), Color(0.3, 0.65, 1.0))
			box.call(Vector3(0.7, 2.0, 0.7), Vector3(0, 1.4, 0), stone)
			box.call(Vector3(1.6, 0.25, 1.6), Vector3(0, 2.4, 0), gold)
			box.call(Vector3(0.4, 0.8, 0.4), Vector3(0, 2.9, 0), Color(0.6, 0.85, 1.0))
		1:
			box.call(Vector3(2.6, 6, 2.6), Vector3(0, 3, 0), stone.darkened(0.15))
			box.call(Vector3(3.6, 0.5, 3.6), Vector3(0, 6.2, 0), Color(0.45, 0.3, 0.2))
			for x in [-1.5, 1.5]:
				for z in [-1.5, 1.5]:
					box.call(Vector3(0.3, 1.6, 0.3), Vector3(x, 7.2, z), Color(0.45, 0.3, 0.2))
			box.call(Vector3(4.2, 0.6, 4.2), Vector3(0, 8.2, 0), Color(0.65, 0.2, 0.18))
		2:
			box.call(Vector3(3, 1.2, 3), Vector3(0, 0.6, 0), stone)
			box.call(Vector3(1.4, 2.0, 0.9), Vector3(0, 2.8, 0), gold)
			box.call(Vector3(0.9, 0.9, 0.9), Vector3(0, 4.3, 0), gold)
			box.call(Vector3(0.3, 2.6, 0.3), Vector3(1.2, 3.6, 0), stone)
			box.call(Vector3(1.0, 0.6, 0.7), Vector3(1.2, 5.0, 0), gold)
		3:
			box.call(Vector3(3, 0.6, 3), Vector3(0, 0.3, 0), stone.darkened(0.3))
			for k in 4:
				var w := 1.6 - k * 0.32
				box.call(Vector3(w, 1.8, w), Vector3(0, 1.5 + k * 1.8, 0), Color(0.25, 0.2, 0.45).lightened(k * 0.1))
			box.call(Vector3(0.8, 0.8, 0.8), Vector3(0, 8.6, 0), gold)
	main.solids.append([PROJECTS[i][5], 2.3])

func show_totem() -> void:
	if totem_node:
		totem_node.queue_free()
		totem_node = null
	if totem < 0:
		return
	totem_node = Node3D.new()
	totem_node.position = Vector3(1.0, 1.7, -0.5)
	main.player.add_child(totem_node)
	var color: Color = TOTEMS[totem][3]
	Character.box(totem_node, Vector3(0.3, 0.45, 0.3), Vector3.ZERO, color.darkened(0.3))
	Character.box(totem_node, Vector3(0.38, 0.16, 0.38), Vector3(0, 0.32, 0), color)
	Character.box(totem_node, Vector3(0.14, 0.14, 0.14), Vector3(0, 0.55, 0), color.lightened(0.4))

# ---------- panel ----------

func open(name := "") -> void:
	if name != "":
		tab = name
	main.close_journal()
	var panel := PanelContainer.new()
	main.journal = panel
	panel.add_theme_stylebox_override("panel", main._style(Color(0.09, 0.07, 0.09, 0.97), 18, Color(0.9, 0.62, 0.2), 18))
	main.hud.add_child(panel)
	main._place(panel, Vector2(0.5, 0.5), Vector2(-500, -330), Vector2(1000, 660))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	panel.add_child(col)
	var head := HBoxContainer.new()
	col.add_child(head)
	var title: Label = main._text(head, 30, Color(1.0, 0.75, 0.3))
	title.text = "DESA & KOLEKSI    %d koin   %d essence" % [main.money, essence]
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	main._journal_button(head, "Tutup", main.close_journal)
	var tabs := HFlowContainer.new()
	col.add_child(tabs)
	for t: String in TABS:
		main._journal_button(tabs, "> %s" % t if t == tab else t, open.bind(t))
		(tabs.get_child(tabs.get_child_count() - 1) as Button).custom_minimum_size = Vector2(130, 50)
	col.add_child(HSeparator.new())
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(scroll)
	var rows := VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(rows)
	match tab:
		"Harian": _tab_daily(rows)
		"Ras": _tab_race(rows)
		"Bangun": _tab_build(rows)
		"Totem": _tab_totem(rows)
		"Index": _tab_index(rows)
		"Slot Tas": _tab_slots(rows)
		"Pulau": _tab_isle(rows)

# satu baris: teks di kiri, tombol di kanan (kosong = tanpa tombol), garis di bawah
func _row(rows: Node, text: String, color := Color.WHITE, button := "", action := Callable()) -> void:
	var row := HBoxContainer.new()
	rows.add_child(row)
	var label: Label = main._text(row, 23, color)
	label.text = text
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if button != "":
		main._journal_button(row, button, func() -> void:
			action.call()
			if main.journal != null:
				open())
	rows.add_child(HSeparator.new())

func _tab_daily(rows: Node) -> void:
	var day := streak % 7 + 1 if daily != today() else (streak - 1) % 7 + 1
	_row(rows, "Hari ke-%d dari 7. Makin rajin, makin besar. Hari ke-7 dapat bonus 20 essence." % day, Color(1.0, 0.85, 0.4))
	var ready := daily != today()
	_row(rows, "Hadiah: %d koin, %d essence, 1 Ramuan Sehat" % [200 * day, 3 + (20 if day == 7 else 0)], Color.WHITE, "Ambil" if ready else "", claim_daily)
	if not ready:
		_row(rows, "Sudah diambil. Balik lagi besok.", Color(0.65, 0.65, 0.7))

func _tab_race(rows: Node) -> void:
	var race: Array = Items.RACES[main.race]
	_row(rows, "Ras sekarang: %s (%s)" % [race[0], Items.bonus_text(race[3])], Color(0.8, 0.65, 1.0))
	if awake.has(main.race):
		_row(rows, "Sudah bangkit: bonus ras +50% aktif.", Color(1.0, 0.85, 0.4))
		return
	var s := race_step()
	if s.is_empty():
		_row(rows, "Ujian Kebangkitan: 3 langkah. Hadiahnya bonus ras +50% selamanya.", Color.WHITE, "Ambil", take_race)
		return
	_row(rows, "Langkah %d/3: %s  %d/%d" % [s[0] + 1, STAT_NAME[s[3]], mini(s[1], s[2]), s[2]], Color.WHITE, "Selesai" if s[1] >= s[2] else "", finish_race_step)

func _tab_build(rows: Node) -> void:
	_row(rows, "Bangun desa. Tiap bangunan berdiri di utara desa dan kasih bonus selamanya.", Color(1.0, 0.85, 0.4))
	for i in PROJECTS.size():
		var p: Array = PROJECTS[i]
		var text := "%s  (%s)\n%d koin, %d ore dari %s (punya %d)" % [p[0], Items.bonus_text(p[4]), p[1], p[3], Items.BIOMES[p[2]][0], cave_ores(p[2])]
		if built.has(i):
			_row(rows, "%s  (%s)\nSudah berdiri." % [p[0], Items.bonus_text(p[4])], Color(0.55, 0.9, 0.55))
		else:
			var ok: bool = main.money >= p[1] and cave_ores(p[2]) >= p[3]
			_row(rows, text, Color.WHITE if ok else Color(0.65, 0.65, 0.7), "Bangun" if ok else "", build.bind(i))

func _tab_totem(rows: Node) -> void:
	_row(rows, "Satu totem aktif, melayang di samping kamu. Essence didapat dari musuh.", Color(1.0, 0.85, 0.4))
	for i in TOTEMS.size():
		var t: Array = TOTEMS[i]
		var note := "%d essence" % t[1] if not owned.has(i) else ("AKTIF" if totem == i else "dimiliki")
		var button := ("Beli" if essence >= t[1] else "") if not owned.has(i) else ("Lepas" if totem == i else "Pakai")
		_row(rows, "%s  (%s)  %s" % [t[0], Items.bonus_text(t[2]), note], t[3], button, use_totem.bind(i))

func _tab_index(rows: Node) -> void:
	var nav := HBoxContainer.new()
	rows.add_child(nav)
	var turn := func(step: int) -> void:
		page = posmod(page + step, Items.BIOMES.size())
		open()
	main._journal_button(nav, "<", turn.bind(-1))
	var label: Label = main._text(nav, 26, Color(1.0, 0.85, 0.4))
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.text = "%s   (ketemu %d/%d ore)" % [Items.BIOMES[page][0], found.size(), Items.ORE_COUNT]
	main._journal_button(nav, ">", turn.bind(1))
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 10)
	rows.add_child(grid)
	for j in Items.PER_CAVE:
		var k := Items.ore_key(page, j)
		var known := found.has(k)
		var cell := VBoxContainer.new()
		cell.custom_minimum_size = Vector2(170, 0)
		grid.add_child(cell)
		var art := TextureRect.new()
		art.texture = main._ore_icon(k)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		art.custom_minimum_size = Vector2(170, 100)
		art.modulate = Color.WHITE if known else Color(0, 0, 0, 0.8)  # siluet
		cell.add_child(art)
		var name: Label = main._text(cell, 19, Items.ore_color(k) if known else Color(0.6, 0.6, 0.65))
		name.text = Items.ore_name(k) if known else "???"
		name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER

func _tab_slots(rows: Node) -> void:
	_row(rows, "Senjata + armor: %d / %d" % [main.weapons.size() + main.armors.size(), slots], Color(1.0, 0.85, 0.4))
	if slots < SLOT_MAX:
		_row(rows, "Tambah %d slot: %d koin" % [SLOT_STEP, slot_price()], Color.WHITE, "Beli" if main.money >= slot_price() else "", buy_slots)
	_row(rows, "Kalau penuh, tidak bisa menempa sampai ada yang dijual.", Color(0.65, 0.65, 0.7))

func _tab_isle(rows: Node) -> void:
	_row(rows, "Pulau Langit: pulau melayang penuh batu, peluang ore langka jauh lebih tinggi. Kekuatan batunya ikut beliung kamu. Batu muncul lagi setelah 2 menit. Pulang lewat MENU, lalu Pulang ke Desa.", Color(0.6, 0.85, 1.0), "Berangkat", main.go_isle)
