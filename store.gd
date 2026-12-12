extends RefCounted
# Penyimpanan: koin, barang terbuka, pilihan kostum, misi harian.

const PATH := "user://save.cfg"

# [id, nama, harga]
const HATS := [["cone", "Kerucut", 0], ["none", "Tanpa topi", 0], ["duck", "Bebek", 20], ["bucket", "Ember", 20], ["tophat", "Topi tinggi", 30]]
const WEAPONS := [["pedang", "Pedang", 0], ["api", "Pedang api", 50], ["pisang", "Pisang", 40], ["sosis", "Sosis raksasa", 40], ["ikan", "Ikan", 40], ["palu", "Palu pip", 60], ["eskrim", "Es krim", 60]]
const MOUNTS := [["kuda", "Kuda", 0], ["zebra", "Zebra", 30], ["llama", "Llama", 30], ["bebek", "Bebek raksasa", 30], ["babi", "Babi", 30], ["sapi", "Sapi", 40], ["motor", "Motor", 50]]
const COLORS := [["coklat", "Coklat", 0, Color(0.36, 0.15, 0.09)], ["hitam", "Hitam", 20, Color(0.1, 0.1, 0.12)], ["merah", "Merah", 20, Color(0.6, 0.08, 0.08)], ["biru", "Biru", 20, Color(0.1, 0.2, 0.5)], ["hijau", "Hijau", 20, Color(0.1, 0.35, 0.15)], ["ungu", "Ungu", 20, Color(0.35, 0.12, 0.45)]]

const STYLES := [["tinju", "Tinju", 0], ["kungfu", "Kungfu", 40], ["sumo", "Sumo", 40], ["ngawur", "Ngawur", 60]]
const HPS := [["h0", "Darah 100", 0], ["h1", "Darah 125", 60], ["h2", "Darah 150", 150]]
const SPDS := [["s0", "Lari normal", 0], ["s1", "Lari +10%", 60], ["s2", "Lari +20%", 150]]
const FREE := ["style:tinju", "hp:h0", "spd:s0"]
# gaya tarung (indeks di player.gd) -> id toko
const STYLE_ID := {1: "tinju", 3: "kungfu", 4: "sumo", 5: "ngawur"}

static var coins := 0
static var best := 0
static var owned: Array = ["hat:cone", "hat:none", "weapon:pedang", "mount:kuda", "color:coklat", "style:tinju", "hp:h0", "spd:s0"]
static var sel := {"hat": "cone", "weapon": "pedang", "mount": "kuda", "color": "coklat", "style": "tinju", "hp": "h0", "spd": "s0"}
static var m_date := ""
static var m_prog := {"kills": 0, "wins": 0, "games": 0}
static var m_done: Array = []
static var gfx := 1
static var vol := 2
static var mus := 2
static var vib := 1
static var sens := 1
static var _loaded := false


static func load_all() -> void:
	if _loaded:
		return
	_loaded = true
	var c := ConfigFile.new()
	if c.load(PATH) != OK:
		return
	best = int(c.get_value("score", "best", 0))
	coins = int(c.get_value("shop", "coins", 0))
	owned = Array(c.get_value("shop", "owned", owned))
	for k in sel.keys():
		sel[k] = String(c.get_value("sel", k, sel[k]))
	for f in FREE:
		if not owned.has(f):
			owned.append(f)
	gfx = int(c.get_value("set", "gfx", 1))
	vol = int(c.get_value("set", "vol", 2))
	mus = int(c.get_value("set", "mus", 2))
	vib = int(c.get_value("set", "vib", 1))
	sens = int(c.get_value("set", "sens", 1))
	m_date = String(c.get_value("mission", "date", ""))
	m_prog = Dictionary(c.get_value("mission", "prog", m_prog))
	m_done = Array(c.get_value("mission", "done", []))


static func save_all() -> void:
	var c := ConfigFile.new()
	c.set_value("score", "best", best)
	c.set_value("shop", "coins", coins)
	c.set_value("shop", "owned", owned)
	for k in sel.keys():
		c.set_value("sel", k, sel[k])
	c.set_value("set", "gfx", gfx)
	c.set_value("set", "vol", vol)
	c.set_value("set", "mus", mus)
	c.set_value("set", "vib", vib)
	c.set_value("set", "sens", sens)
	c.set_value("mission", "date", m_date)
	c.set_value("mission", "prog", m_prog)
	c.set_value("mission", "done", m_done)
	c.save(PATH)


static func has(kind: String, id: String) -> bool:
	return owned.has(kind + ":" + id)


static func buy(kind: String, id: String, cost: int) -> bool:
	if has(kind, id):
		return true
	if coins < cost:
		return false
	coins -= cost
	owned.append(kind + ":" + id)
	save_all()
	return true


# Bonus upgrade dari toko
static func max_hp() -> int:
	return {"h0": 100, "h1": 125, "h2": 150}.get(String(sel["hp"]), 100)


static func speed_mul() -> float:
	return {"s0": 1.0, "s1": 1.1, "s2": 1.2}.get(String(sel["spd"]), 1.0)


static func style_owned(idx: int) -> bool:
	if not STYLE_ID.has(idx):
		return true  # tembak (dan pedang) selalu ada
	return has("style", String(STYLE_ID[idx]))


static func jacket_color() -> Color:
	for c in COLORS:
		if c[0] == sel["color"]:
			return c[3]
	return COLORS[0][3]


# Misi harian: [kunci, target, hadiah, teks]
static func missions() -> Array:
	var day := int(Time.get_unix_time_from_system() / 86400.0)
	return [
		["kills", 15 + (day % 3) * 5, 30, "Kalahkan %d musuh"],
		["wins", 1 + day % 2, 40, "Menang %d kali"],
		["games", 3, 20, "Main %d ronde"],
	]


static func check_day() -> void:
	var today := Time.get_date_string_from_system()
	if m_date != today:
		m_date = today
		m_prog = {"kills": 0, "wins": 0, "games": 0}
		m_done = []


# Catat hasil satu ronde; kembalikan teks hadiah
static func settle(win: bool, kills: int) -> String:
	check_day()
	m_prog["games"] = int(m_prog.get("games", 0)) + 1
	if win:
		m_prog["wins"] = int(m_prog.get("wins", 0)) + 1
	m_prog["kills"] = int(m_prog.get("kills", 0)) + kills
	var earn := 5 + kills / 2 + (25 if win else 0)
	var lines := "+%d koin" % earn
	coins += earn
	for ms in missions():
		var key: String = ms[0]
		if not m_done.has(key) and int(m_prog.get(key, 0)) >= int(ms[1]):
			m_done.append(key)
			coins += int(ms[2])
			lines += "   MISI SELESAI +%d" % int(ms[2])
	save_all()
	return lines


static func apply_settings(vp: Viewport) -> void:
	vp.scaling_3d_scale = [0.6, 0.8, 1.0][gfx]
	var db: float = [-80.0, -12.0, 0.0][vol]
	AudioServer.set_bus_volume_db(0, db)
	var mdb: float = [-80.0, -22.0, -12.0][mus]
	Engine.set_meta("mus_db", mdb)
	Engine.set_meta("vib_on", vib == 1)
	Engine.set_meta("sens_mul", [0.6, 1.0, 1.7][sens])
	var ml := Engine.get_main_loop()
	if ml is SceneTree:
		var mp := (ml as SceneTree).root.get_node_or_null("MusicPlayer")
		if mp != null:
			mp.volume_db = mdb
