extends Node3D

signal style_changed(index)
signal died
signal hit_landed(kind: String, strong: bool)
signal got_hit
signal perfect_dodge

const Util = preload("res://util.gd")
const Bullet = preload("res://bullet.gd")
const Fx = preload("res://fx.gd")
const Sfx = preload("res://sfx.gd")
const Absurd = preload("res://absurd.gd")
const Store = preload("res://store.gd")
const OutfitLib = preload("res://outfit.gd")

const SPEED := 6.5
const MAX_HP := 100
const LIMIT := 25.0
const GRAVITY := 26.0
const JUMP_SPEED := 9.5
const MAX_JUMPS := 2

const DODGE_TIME := 0.5
const DODGE_SPEED := 11.0
const DODGE_COOLDOWN := 0.45

const COMBO_WINDOW := 0.4

const LAUNCH_ANIM := "Melee_Hook"
const LAUNCH_TIME := 0.5
const LAUNCH_HIT := 0.2
const LAUNCH_RANGE := 2.7
const LAUNCH_DAMAGE := 8

const GUN_COOLDOWN := 0.18
const GUN_DAMAGE := 4
const DMG_MUL := 1.6  # pukulan terasa lebih berisi

# Combo di tanah: tebas, tebas, tusuk (maju jauh), tebasan penutup (kuat)
# Tiap serangan: anim dimainkan dari "from" sampai "to" selama "time" detik.
# hits = [waktu, damage, knockback, kuat?, kemiringan efek tebasan]
# cancel = bagian durasi saat serangan berikutnya boleh langsung dimulai.
const COMBO := [
	{"kind": "slash1", "anim": "Sword_Regular_A", "from": 0.05, "to": 0.43, "time": 0.34, "range": 2.8, "lunge": 1.2, "cancel": 0.62,
		"hits": [[0.19, 12, 0.6, false, 0.0]]},
	{"kind": "slash2", "anim": "Sword_Regular_B", "from": 0.05, "to": 0.53, "time": 0.4, "range": 2.8, "lunge": 1.2, "cancel": 0.62,
		"hits": [[0.22, 12, 0.6, false, 65.0]]},
	{"kind": "slash3", "anim": "Sword_Regular_A", "from": 0.05, "to": 0.43, "time": 0.32, "range": 3.0, "lunge": 2.4, "cancel": 0.62,
		"hits": [[0.18, 14, 0.7, false, -25.0]]},
	{"kind": "finisher", "anim": "Sword_Regular_C", "from": 0.25, "to": 1.5, "time": 0.8, "range": 3.2, "lunge": 1.5, "cancel": 0.95, "size": 1.3,
		"hits": [[0.4, 26, 3.0, true, 90.0]]},
]
# Serangan di udara (yang ketiga menghantam ke bawah)
const AIR_COMBO := [
	{"kind": "air1", "anim": "Sword_Regular_A", "from": 0.05, "to": 0.43, "time": 0.34, "range": 3.0, "lunge": 0.0, "cancel": 0.62,
		"hits": [[0.19, 10, 0.0, false, 0.0]]},
	{"kind": "air2", "anim": "Sword_Regular_B", "from": 0.05, "to": 0.53, "time": 0.4, "range": 3.0, "lunge": 0.0, "cancel": 0.62,
		"hits": [[0.22, 10, 0.0, false, 65.0]]},
	{"kind": "airslam", "anim": "Sword_Regular_C", "from": 0.25, "to": 1.2, "time": 0.6, "range": 3.2, "lunge": 0.0, "cancel": 1.0, "size": 1.3, "slam": true,
		"hits": [[0.3, 22, 2.0, true, 90.0]]},
]
# Maju + SERANG: terjang
const DASH := {"kind": "dash", "anim": "Sword_Dash", "from": 0.25, "to": 1.0, "time": 0.45, "range": 3.8, "lunge": 5.0, "cancel": 0.8, "size": 1.2,
	"hits": [[0.2, 18, 1.5, true, 0.0]]}
# Mundur + SERANG: rangkaian tiga tebasan
const CHAIN := {"kind": "chain", "anim": "Sword_Regular_Combo", "from": 0.2, "to": 2.2, "time": 1.3, "range": 3.0, "lunge": 1.5, "cancel": 1.0,
	"hits": [[0.33, 9, 0.5, false, 30.0], [0.6, 9, 0.5, false, -40.0], [0.87, 13, 2.0, true, 80.0]]}
# Tahan SERANG: tebasan berat empat kali
const HEAVY := {"kind": "heavy", "anim": "Sword_Heavy_Combo", "from": 0.3, "to": 2.4, "time": 1.3, "range": 3.0, "lunge": 1.0, "cancel": 1.0, "size": 1.2,
	"hits": [[0.09, 8, 0.4, false, 0.0], [0.41, 8, 0.4, false, 40.0], [0.72, 8, 0.4, false, -40.0], [1.06, 16, 3.0, true, 90.0]]}
const HOLD_TIME := 0.45
# Lanjutan khusus: SERANG lagi setelah terjang / rangkaian tebasan
const DASH_CUT := {"kind": "dash_cut", "anim": "Sword_Regular_B", "from": 0.05, "to": 0.53, "time": 0.42, "range": 3.2, "lunge": 1.0, "cancel": 0.9, "launch": true, "size": 1.4,
	"hits": [[0.2, 20, 0.3, true, 75.0]]}
const CHAIN_END := {"kind": "chain_end", "anim": "Sword_Regular_C", "from": 0.25, "to": 1.5, "time": 0.8, "range": 3.4, "lunge": 1.8, "cancel": 1.0, "size": 1.5,
	"hits": [[0.4, 30, 3.0, true, 90.0]]}
# Samping + SERANG: tebasan memutar menghantam semua musuh di sekeliling
const SWEEP := {"kind": "sweep", "anim": "Sword_Regular_C", "from": 0.2, "to": 1.2, "time": 0.6, "range": 3.4, "lunge": 0.0, "cancel": 0.95, "circle": true, "size": 1.5,
	"hits": [[0.22, 14, 2.0, true, 0.0], [0.36, 16, 2.5, true, 180.0]]}

# Gaya tarung: 0 = pedang, 1 = tinju, 2 = tembak
const STYLE_NAMES := ["PEDANG", "TINJU", "TEMBAK", "KUNGFU", "SUMO", "NGAWUR"]
const STYLE_IDLE := ["Sword_Idle", "Idle", "Pistol_Idle", "Idle", "Idle", "Dance"]
# Urutan saat tombol GAYA ditekan
const STYLE_CYCLE := [1, 3, 4, 5, 2]
# Gaya tangan kosong (selain pedang/tembak): tinju, kungfu, sumo, ngawur
const FIST_STYLES := [1, 3, 4, 5]
const KF_COLOR := Color(0.4, 1.0, 0.6)
const SM_COLOR := Color(1.0, 0.85, 0.3)
const NG_COLOR := Color(1.0, 0.4, 0.9)
const KF_COMBO := [
	{"kind": "jab", "anim": "Punch_Jab", "from": 0.05, "to": 0.6, "time": 0.24, "range": 2.4, "lunge": 1.0, "cancel": 0.6, "color": KF_COLOR, "size": 0.7,
		"hits": [[0.1, 6, 0.4, false, 0.0]]},
	{"kind": "cross", "anim": "Punch_Cross", "from": 0.1, "to": 0.65, "time": 0.24, "range": 2.4, "lunge": 1.0, "cancel": 0.6, "color": KF_COLOR, "size": 0.7,
		"hits": [[0.1, 6, 0.4, false, 20.0]]},
	{"kind": "kick", "anim": "Kick_Front", "from": 0.05, "to": 0.45, "time": 0.36, "range": 2.8, "lunge": 2.0, "cancel": 0.7, "color": KF_COLOR, "size": 1.0, "flip": 0.0, "tilt": -0.8,
		"hits": [[0.14, 9, 1.2, false, -50.0]]},
	{"kind": "jab", "anim": "Punch_Jab", "from": 0.05, "to": 0.6, "time": 0.22, "range": 2.4, "lunge": 1.2, "cancel": 0.6, "color": KF_COLOR, "size": 0.7,
		"hits": [[0.1, 6, 0.4, false, -20.0]]},
	{"kind": "kick", "anim": "Kick_Front", "from": 0.05, "to": 0.45, "time": 0.36, "range": 2.8, "lunge": 2.0, "cancel": 0.7, "color": KF_COLOR, "size": 1.0, "tilt": -0.8,
		"hits": [[0.14, 9, 1.2, false, 50.0]]},
	{"kind": "hook", "anim": "Melee_Hook", "from": 0.0, "to": 0.47, "time": 0.4, "range": 2.8, "lunge": 1.8, "cancel": 0.9, "color": KF_COLOR, "size": 1.2, "spin": 1.0,
		"hits": [[0.18, 20, 3.0, true, 90.0]]},
]
const KF_AIR := [
	{"kind": "air_jab", "anim": "Punch_Jab", "from": 0.05, "to": 0.6, "time": 0.24, "range": 2.6, "lunge": 0.0, "cancel": 0.6, "color": KF_COLOR, "size": 0.7,
		"hits": [[0.1, 6, 0.0, false, 0.0]]},
	{"kind": "air_kick", "anim": "Kick_Front", "from": 0.05, "to": 0.45, "time": 0.34, "range": 2.8, "lunge": 0.0, "cancel": 0.7, "color": KF_COLOR, "size": 1.0, "tilt": -0.8,
		"hits": [[0.13, 8, 0.0, false, -50.0]]},
	{"kind": "airslam", "anim": "Melee_Hook", "from": 0.0, "to": 0.47, "time": 0.45, "range": 2.8, "lunge": 0.0, "cancel": 1.0, "slam": true, "color": KF_COLOR, "size": 1.2, "tilt": -1.4,
		"hits": [[0.25, 20, 2.0, true, 80.0]]},
]
const KF_DASH := {"kind": "dash", "anim": "Kick_Fly", "from": 0.05, "to": 0.5, "time": 0.5, "range": 3.4, "lunge": 6.0, "cancel": 0.8, "color": KF_COLOR, "size": 1.2, "tilt": -1.3,
	"hits": [[0.15, 16, 2.5, true, 0.0]]}
const KF_UPPER := {"kind": "upper", "anim": "Melee_Hook", "from": 0.0, "to": 0.47, "time": 0.4, "range": 2.6, "lunge": 1.0, "cancel": 1.0, "launch": true, "color": KF_COLOR, "size": 1.1, "flip": 1.0,
	"hits": [[0.18, 18, 0.3, true, 75.0]]}
const KF_SWEEP := {"kind": "fist_sweep", "anim": "Kick_Round", "from": 0.05, "to": 0.5, "time": 0.5, "range": 3.2, "lunge": 0.0, "cancel": 0.95, "circle": true, "color": KF_COLOR, "size": 1.5, "spin": 2.0,
	"hits": [[0.15, 12, 2.0, true, 0.0], [0.3, 12, 2.0, true, 180.0], [0.45, 14, 3.0, true, 90.0]]}
const KF_HEAVY := {"kind": "heavy", "anim": "Melee_Hook", "from": 0.0, "to": 0.47, "time": 0.7, "range": 3.0, "lunge": 3.0, "cancel": 1.0, "color": KF_COLOR, "size": 1.5, "spin": 1.0,
	"hits": [[0.12, 8, 0.4, false, 0.0], [0.3, 8, 0.4, false, 40.0], [0.5, 22, 4.0, true, 90.0]]}
# Sumo: pelan tapi mendorong jauh
const SM_COMBO := [
	{"kind": "shove", "anim": "Shield_Dash", "from": 0.0, "to": 0.8, "time": 0.5, "range": 2.8, "lunge": 1.5, "cancel": 0.8, "color": SM_COLOR, "size": 1.2,
		"hits": [[0.2, 10, 5.0, true, 0.0]]},
	{"kind": "slap", "anim": "Punch_Cross", "from": 0.1, "to": 0.65, "time": 0.4, "range": 2.6, "lunge": 0.8, "cancel": 0.8, "color": SM_COLOR, "size": 1.0,
		"hits": [[0.2, 9, 4.0, true, 20.0]]},
	{"kind": "stomp", "anim": "Interact", "from": 0.0, "to": 0.6, "time": 0.6, "range": 3.4, "lunge": 0.0, "cancel": 0.9, "circle": true, "color": SM_COLOR, "size": 1.6,
		"hits": [[0.3, 14, 6.0, true, 0.0]]},
]
const SM_AIR := [
	{"kind": "air_slap", "anim": "Punch_Cross", "from": 0.1, "to": 0.65, "time": 0.35, "range": 2.8, "lunge": 0.0, "cancel": 0.7, "color": SM_COLOR, "size": 1.0,
		"hits": [[0.15, 8, 2.0, false, 20.0]]},
	{"kind": "air_slap", "anim": "Punch_Jab", "from": 0.05, "to": 0.6, "time": 0.35, "range": 2.8, "lunge": 0.0, "cancel": 0.7, "color": SM_COLOR, "size": 1.0,
		"hits": [[0.15, 8, 2.0, false, -20.0]]},
	{"kind": "airslam", "anim": "Interact", "from": 0.0, "to": 0.6, "time": 0.5, "range": 3.4, "lunge": 0.0, "cancel": 1.0, "slam": true, "circle": true, "color": SM_COLOR, "size": 1.6,
		"hits": [[0.3, 22, 6.0, true, 0.0]]},
]
const SM_DASH := {"kind": "dash", "anim": "Shield_Dash", "from": 0.0, "to": 0.8, "time": 0.6, "range": 3.6, "lunge": 7.0, "cancel": 0.8, "color": SM_COLOR, "size": 1.5,
	"hits": [[0.2, 20, 8.0, true, 0.0]]}
const SM_UPPER := {"kind": "upper", "anim": "Interact", "from": 0.0, "to": 0.6, "time": 0.5, "range": 2.8, "lunge": 0.5, "cancel": 1.0, "launch": true, "color": SM_COLOR, "size": 1.3,
	"hits": [[0.25, 14, 0.3, true, 75.0]]}
const SM_SWEEP := {"kind": "fist_sweep", "anim": "Interact", "from": 0.0, "to": 0.6, "time": 0.6, "range": 4.0, "lunge": 0.0, "cancel": 0.95, "circle": true, "color": SM_COLOR, "size": 2.0,
	"hits": [[0.3, 16, 8.0, true, 0.0]]}
const SM_HEAVY := {"kind": "heavy", "anim": "Shield_Dash", "from": 0.0, "to": 0.8, "time": 0.8, "range": 3.4, "lunge": 4.0, "cancel": 1.0, "color": SM_COLOR, "size": 1.8,
	"hits": [[0.4, 30, 10.0, true, 0.0]]}
# Ngawur: tamparan, tendangan salto, joget
const NG_COMBO := [
	{"kind": "slap", "anim": "Punch_Cross", "from": 0.1, "to": 0.65, "time": 0.25, "range": 2.4, "lunge": 0.8, "cancel": 0.6, "color": NG_COLOR, "size": 0.9, "tilt": 0.5,
		"hits": [[0.1, 5, 1.5, false, 0.0]]},
	{"kind": "slap", "anim": "Punch_Jab", "from": 0.05, "to": 0.6, "time": 0.25, "range": 2.4, "lunge": 0.8, "cancel": 0.6, "color": NG_COLOR, "size": 0.9,
		"hits": [[0.1, 5, 1.5, false, 0.0]]},
	{"kind": "flipkick", "anim": "Kick_Round", "from": 0.05, "to": 0.5, "time": 0.45, "range": 3.0, "lunge": 2.4, "cancel": 0.85, "color": NG_COLOR, "size": 1.3, "flip": 1.0,
		"hits": [[0.22, 16, 2.5, true, 70.0]]},
]
const NG_AIR := [
	{"kind": "air_slap", "anim": "Punch_Cross", "from": 0.1, "to": 0.65, "time": 0.28, "range": 2.6, "lunge": 0.0, "cancel": 0.6, "color": NG_COLOR, "size": 0.9,
		"hits": [[0.12, 6, 0.0, false, 0.0]]},
	{"kind": "air_flip", "anim": "Roll", "from": 0.0, "to": 0.5, "time": 0.4, "range": 3.0, "lunge": 0.0, "cancel": 0.8, "color": NG_COLOR, "size": 1.3, "flip": 1.0,
		"hits": [[0.2, 10, 0.0, false, 70.0]]},
	{"kind": "airslam", "anim": "Roll", "from": 0.0, "to": 0.5, "time": 0.45, "range": 3.2, "lunge": 0.0, "cancel": 1.0, "slam": true, "color": NG_COLOR, "size": 1.5, "flip": 1.0,
		"hits": [[0.25, 22, 2.5, true, 80.0]]},
]
const NG_DASH := {"kind": "dash", "anim": "Kick_Fly", "from": 0.05, "to": 0.5, "time": 0.5, "range": 3.4, "lunge": 6.0, "cancel": 0.8, "color": NG_COLOR, "size": 1.3, "flip": 1.0,
	"hits": [[0.2, 16, 3.0, true, 0.0]]}
const NG_UPPER := {"kind": "upper", "anim": "Roll", "from": 0.0, "to": 0.5, "time": 0.45, "range": 2.8, "lunge": 1.0, "cancel": 1.0, "launch": true, "color": NG_COLOR, "size": 1.3, "flip": 1.0,
	"hits": [[0.2, 16, 0.3, true, 75.0]]}
const NG_SWEEP := {"kind": "fist_sweep", "anim": "Dance", "from": 0.0, "to": 1.0, "time": 0.7, "range": 3.4, "lunge": 0.0, "cancel": 0.95, "circle": true, "color": NG_COLOR, "size": 1.6, "spin": 2.0,
	"hits": [[0.2, 10, 3.0, true, 0.0], [0.4, 10, 3.0, true, 120.0], [0.6, 14, 4.0, true, 240.0]]}
const NG_HEAVY := {"kind": "heavy", "anim": "Roll", "from": 0.0, "to": 0.5, "time": 0.7, "range": 3.2, "lunge": 3.5, "cancel": 1.0, "color": NG_COLOR, "size": 1.8, "flip": 2.0,
	"hits": [[0.35, 32, 5.0, true, 90.0]]}
const FIST_COLOR := Color(1.0, 0.65, 0.3)
const FIST_COMBO := [
	{"kind": "jab", "anim": "Punch_Jab", "from": 0.05, "to": 0.6, "time": 0.3, "range": 2.3, "lunge": 0.9, "cancel": 0.62, "color": FIST_COLOR, "size": 0.7,
		"hits": [[0.14, 7, 0.4, false, 0.0]]},
	{"kind": "cross", "anim": "Punch_Cross", "from": 0.1, "to": 0.65, "time": 0.3, "range": 2.3, "lunge": 0.9, "cancel": 0.62, "color": FIST_COLOR, "size": 0.7,
		"hits": [[0.15, 8, 0.5, false, 15.0]]},
	{"kind": "jab", "anim": "Punch_Jab", "from": 0.05, "to": 0.6, "time": 0.28, "range": 2.3, "lunge": 1.4, "cancel": 0.62, "color": FIST_COLOR, "size": 0.7,
		"hits": [[0.13, 8, 0.5, false, -15.0]]},
	{"kind": "hook", "anim": "Melee_Hook", "from": 0.0, "to": 0.47, "time": 0.5, "range": 2.6, "lunge": 1.2, "cancel": 0.9, "color": FIST_COLOR, "size": 1.0,
		"hits": [[0.22, 22, 3.0, true, 55.0]]},
]
const FIST_AIR := [
	{"kind": "air_jab", "anim": "Punch_Jab", "from": 0.05, "to": 0.6, "time": 0.3, "range": 2.6, "lunge": 0.0, "cancel": 0.62, "color": FIST_COLOR, "size": 0.7,
		"hits": [[0.14, 6, 0.0, false, 0.0]]},
	{"kind": "air_cross", "anim": "Punch_Cross", "from": 0.1, "to": 0.65, "time": 0.3, "range": 2.6, "lunge": 0.0, "cancel": 0.62, "color": FIST_COLOR, "size": 0.7,
		"hits": [[0.15, 6, 0.0, false, 15.0]]},
	{"kind": "airslam", "anim": "Melee_Hook", "from": 0.0, "to": 0.47, "time": 0.45, "range": 2.8, "lunge": 0.0, "cancel": 1.0, "slam": true, "color": FIST_COLOR, "size": 1.0,
		"hits": [[0.25, 20, 2.0, true, 80.0]]},
]
# Maju + SERANG: tabrakan bahu. Mundur + SERANG: pukulan naik yang melempar musuh. Tahan: pukulan penuh.
const FIST_DASH := {"kind": "dash", "anim": "Shield_Dash", "from": 0.0, "to": 0.8, "time": 0.5, "range": 3.4, "lunge": 5.0, "cancel": 0.8, "color": FIST_COLOR, "size": 1.1,
	"hits": [[0.2, 16, 2.5, true, 0.0]]}
const FIST_UPPER := {"kind": "upper", "anim": "Melee_Hook", "from": 0.0, "to": 0.47, "time": 0.45, "range": 2.6, "lunge": 1.0, "cancel": 1.0, "launch": true, "color": FIST_COLOR, "size": 1.0,
	"hits": [[0.2, 18, 0.3, true, 75.0]]}
const FIST_SWEEP := {"kind": "fist_sweep", "anim": "Melee_Hook", "from": 0.0, "to": 0.47, "time": 0.45, "range": 3.0, "lunge": 0.0, "cancel": 0.95, "circle": true, "color": FIST_COLOR, "size": 1.3,
	"hits": [[0.22, 18, 3.0, true, 0.0]]}
const FIST_HEAVY := {"kind": "heavy", "anim": "Punch_Cross", "from": 0.1, "to": 0.7, "time": 0.55, "range": 2.8, "lunge": 2.0, "cancel": 1.0, "color": FIST_COLOR, "size": 1.3,
	"hits": [[0.28, 34, 4.0, true, 20.0]]}

# Diisi oleh main.gd
var joystick = null
# Multiplayer: puppet = avatar di HP tamu (hanya tampilan), jacket_override = warna jaket pemain kedua
var puppet := false
var jacket_override := Color(0, 0, 0, 0)
var body_r := 0.5
var cam_yaw := 0.0

var max_hp := MAX_HP
var hp := MAX_HP
var facing := Vector3(0, 0, 1)
var _slide := Vector3.ZERO
var _kv := Vector3.ZERO
var _wr_t := 0.0
var _anim_lock := 0.0
var _dodge_tap := 0.0
var _sliding := false
var _slide_hit: Array = []
var _tuck := 0.0
var carrying := false
var _fall_v := 0.0
var _t_idle := 0.0
var _wallrunning := false
var _side_t := 0.0
var _climb_t := -1.0
var held_by: Node3D = null
var _held_t := 0.0
var _climb_dur := 1.0
var _climb_from := Vector3.ZERO
var _climb_to := Vector3.ZERO
var _climb_half := false
var _last_ok := Vector3.ZERO
var riding := false
var grabbed: Node3D = null
var _grab_t := 0.0

var _model: Node3D
var _anim: AnimationPlayer
var _sword: Node3D
var _pistol: Node3D
var _gauntlets: Array = []

var _vy := 0.0
var _grounded := true
var _jumps_left := MAX_JUMPS

var _attack_left := 0.0
var _attack_len := 0.1
var _attack_step: Dictionary = {}
var _hit_idx := 99
var _queued := false
var _queued_step: Dictionary = {}
var _slam_started := false
var _btn_down := false
var _btn_hold := 0.0
var _heavy_done := false
var _combo := 0
var _air_combo := 0
var _combo_timer := 0.0
var _follow: Dictionary = {}
var _step_timer := 0.0

var _launch_left := 0.0
var _launch_hit_pending := false

var _dodge_left := 0.0
var _dodge_cd := 0.0
var _dodge_dir := Vector3.ZERO
var _dodge_noted := false

var _gun_left := 0.0
var style_idx := 1
var _gun_cd := 0.0

var _invuln := 0.0
var _stun := 0.0
var _dead := false


func _ready() -> void:
	Store.load_all()
	max_hp = Store.max_hp()
	hp = max_hp
	OutfitLib.jacket_col = jacket_override if jacket_override.a > 0.0 else Store.jacket_color()
	_model = Util.make_character("male", Color.WHITE, true)
	add_child(_model)
	_sword = Util.attach_hand(_model, Absurd.make_weapon(String(Store.sel["weapon"]), Util))
	if Store.sel["hat"] != "none":
		Absurd.add_head(_model, String(Store.sel["hat"]))
	_pistol = Util.attach_hand(_model, Util.make_pistol())
	_pistol.visible = false
	_gauntlets = [Util.attach_hand(_model, Util.make_gauntlet(), "hand_r"), Util.attach_hand(_model, Util.make_gauntlet(), "hand_l")]
	_anim = Util.find_anim_player(_model)
	Util.play(_anim, STYLE_IDLE[style_idx])


func emote() -> void:
	if _dead or _stun > 0.0 or _attack_left > 0.0 or _dodge_left > 0.0 or not _grounded:
		return
	_stun = 1.6
	Util.restart(_anim, "Dance")
	Sfx.play(self, ["honk", "quack", "boing"].pick_random(), -4.0)


func is_airborne() -> bool:
	return not _grounded


func heal(amount: int) -> void:
	if _dead:
		return
	hp = mini(hp + amount, max_hp)


func notify_hit(kind: String) -> void:
	hit_landed.emit(kind, false)


# ---------------------------------------------------------------- loop

# Diangkat komputer (Raja Bukit): terbawa beberapa detik lalu dilempar menjauh dari puncak
func get_grabbed(by: Node3D, dur: float) -> void:
	if _dead or held_by != null or _invuln > 0.0 or grabbed != null:
		return
	_cancel_actions()
	held_by = by
	_held_t = dur
	_climb_t = -1.0
	_vy = 0.0
	Util.restart(_anim, "Hit_Chest")
	Sfx.play(self, "boing", -3.0)


func _release_held() -> void:
	var by := held_by
	held_by = null
	var out := global_position
	out.y = 0.0
	if out.length() < 1.0:
		out = Vector3(randf() - 0.5, 0.0, randf() - 0.5)
	var dir := out.normalized()
	if by != null and is_instance_valid(by):
		var fwd: Vector3 = Vector3(sin(by._model.rotation.y), 0.0, cos(by._model.rotation.y))
		dir = (dir + fwd).normalized()
	_kv = dir * 15.0
	_vy = 8.0
	_grounded = false
	_stun = 0.7
	_invuln = 0.4
	Fx.ring(get_parent(), global_position, Color(1.0, 0.6, 0.2), 2.5)
	Sfx.play(self, ["honk", "boing", "quack"].pick_random(), -3.0)


func _process(delta: float) -> void:
	if held_by != null:
		if not is_instance_valid(held_by) or held_by.get("_dead") == true:
			held_by = null
		else:
			_held_t -= delta
			global_position = held_by.global_position + Vector3(0.0, 2.2, 0.0)
			Util.play(_anim, "Hit_Chest")
			if _held_t <= 0.0:
				_release_held()
			return
	var gs := 1.0 + float(mini(_combo, 8)) * 0.3 if _combo_timer > 0.0 else 1.0
	_sword.scale = _sword.scale.lerp(Vector3(gs, gs, gs), minf(delta * 10.0, 1.0))
	_sword.visible = style_idx in FIST_STYLES and _gun_left <= 0.0 and String(Store.sel["weapon"]) != "pedang"
	_pistol.visible = style_idx == 2 or _gun_left > 0.0
	for g in _gauntlets:
		g.visible = style_idx in FIST_STYLES
	if puppet:
		return
	if _btn_down and style_idx == 2:
		shoot()  # tahan SERANG = tembak terus
	_apply_gravity(delta)
	if _dead:
		return
	if _climb_t >= 0.0:
		return

	_invuln = maxf(_invuln - delta, 0.0)
	_dodge_cd = maxf(_dodge_cd - delta, 0.0)
	_gun_cd = maxf(_gun_cd - delta, 0.0)
	if _attack_left <= 0.0 and _launch_left <= 0.0:
		_combo_timer -= delta
		if _combo_timer <= 0.0:
			_combo = 0
			_follow = {}

	if _btn_down:
		_btn_hold += delta
		if style_idx != 2 and _btn_hold >= HOLD_TIME and not _heavy_done and _grounded and _stun <= 0.0 and _dodge_left <= 0.0 and _launch_left <= 0.0:
			_heavy_done = true
			_begin_attack(_sty("heavy"))

	if _stun > 0.0:
		_stun -= delta
		return
	if _dodge_left > 0.0:
		_process_dodge(delta)
		return
	if _launch_left > 0.0:
		_process_launch(delta)
		return
	if _attack_left > 0.0:
		_process_attack(delta)
		return
	if _gun_left > 0.0:
		_gun_left -= delta
		return
	_process_move(delta)


# Terdorong (mode tanpa darah): lompat kecil menjauh dari sumber
func knock(src: Vector3, force: float) -> void:
	if _dead or _dodge_left > 0.0 or _invuln > 0.0:
		return
	var d := global_position - src
	d.y = 0.0
	if d.length() < 0.01:
		d = -facing
	_kv = d.normalized() * force
	_vy = maxf(_vy, 4.5)
	_grounded = false
	_invuln = 0.5
	_cancel_actions()
	_stun = 0.35
	got_hit.emit()
	Util.restart(_anim, "Hit_Chest")
	if force >= 9.0:
		Absurd.ragdoll(_model, 0.4, 1, 1.4)
		_stun = 1.5
	Sfx.play(self, "hurt", -4.0)


# Angkat musuh terdekat; tekan lagi untuk melempar searah hadap
func grab() -> void:
	if _dead or _stun > 0.0 or _dodge_left > 0.0:
		return
	if grabbed != null:
		_throw()
		return
	var best: Node3D = null
	var bd := 2.6
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and not e._dead and e.held_by == null:
			var dd: float = e.global_position.distance_to(global_position)
			if dd < bd:
				bd = dd
				best = e
	if best == null:
		return
	grabbed = best
	_grab_t = 4.0
	best.held_by = self
	best._attack_left = 0.0
	Sfx.play(self, ["boing", "squeak"].pick_random(), -3.0)
	Fx.spark(get_parent(), best.global_position + Vector3(0, 1, 0), Color(1, 0.7, 0.2), 10, 4.0)


func _throw() -> void:
	var e := grabbed
	grabbed = null
	if e == null or not is_instance_valid(e):
		return
	Util.restart(_anim, "OverhandThrow", 1.8)
	e.held_by = null
	e.global_position = global_position + facing * 1.0 + Vector3(0.0, 2.0, 0.0)
	e._air = true
	e._vy = 8.0
	e._fly = facing * 17.0
	e._stun = 0.6
	Fx.ring(get_parent(), global_position, Color(1.0, 0.6, 0.2), 2.5)
	Sfx.play(self, ["honk", "boing", "quack"].pick_random(), -3.0)


func _apply_gravity(delta: float) -> void:
	if _climb_t >= 0.0:
		_tick_climb(delta)
		return
	if _kv.length() > 0.3:
		position += _kv * delta
		_kv *= maxf(1.0 - 3.5 * delta, 0.0)
		_clamp_arena()
	if grabbed != null:
		_grab_t -= delta
		if _grab_t <= 0.0 or not is_instance_valid(grabbed):
			_throw()
	_side_t = maxf(_side_t - delta, 0.0)
	_wallrunning = false
	if _grounded:
		_wr_t = 0.0
	elif _attack_left <= 0.0 and _stun <= 0.0 and _wr_t < 1.1 and _side_t <= 0.0:
		var wn := _wall_normal()
		var d := _input_dir()
		if wn != Vector3.ZERO and d.length() > 0.3:
			var tang := d - wn * d.dot(wn)
			if tang.length() > 0.6 and d.dot(wn) < 0.35:
				tang = tang.normalized()
				_wallrunning = true
				_wr_t += delta
				if _vy < 0.3:
					_vy = lerpf(maxf(_vy, -1.0), 0.3, minf(1.0, 10.0 * delta))
				position += tang * SPEED * Store.speed_mul() * delta
				_clamp_arena()
				facing = tang
				_model.rotation.y = lerp_angle(_model.rotation.y, atan2(tang.x, tang.z), minf(1.0, 14.0 * delta))
				var lean := signf(tang.cross(-wn).y) * 0.5
				_model.rotation.z = lerpf(_model.rotation.z, lean, minf(1.0, 10.0 * delta))
				if int(_wr_t * 8.0) != int((_wr_t - delta) * 8.0):
					Fx.spark(get_parent(), global_position - wn * 0.4, Color(1.0, 0.9, 0.5), 4, 2.5)
	if not _wallrunning and absf(_model.rotation.z) > 0.01 and _side_t <= 0.0:
		_model.rotation.z = lerpf(_model.rotation.z, 0.0, minf(1.0, 12.0 * delta))
	var g := GRAVITY * Absurd.grav
	var floating := _attack_left > 0.0 and not _grounded and not bool(_attack_step.get("slam", false))
	if floating:
		g *= 0.12
	_vy -= g * delta
	if not _grounded and _vy < -2.5 and _attack_left <= 0.0 and _wall_normal() != Vector3.ZERO and position.y > Absurd.ground(position.x, position.z) + 0.8:
		_vy = -2.5
	if floating:
		_vy = maxf(_vy, -1.2)
	position.y += _vy * delta
	var gy := Absurd.ground(position.x, position.z)
	if gy - position.y > 0.45 and gy - position.y < 3.4 and _vy <= 0.5 and not riding and grabbed == null and _dodge_left <= 0.0:
		_start_climb(gy)
		return
	if position.y <= gy + (0.2 if _vy <= 0.0 else 0.0):
		if not _grounded and _fall_v < -5.0:
			_land_fx(_fall_v)
		position.y = gy
		_vy = 0.0
		_grounded = true
		_jumps_left = MAX_JUMPS
		_last_ok = position
	else:
		_grounded = false
		_fall_v = _vy


# Pendaratan: badan gepeng sebentar lalu membal, debu keluar
func _land_fx(v: float) -> void:
	var k := clampf(-v / 18.0, 0.0, 1.0)
	_anim_lock = 0.25
	var sq := 1.0 - 0.22 * k
	var tw := _model.create_tween()
	tw.tween_property(_model, "scale", Vector3(2.0 - sq, sq, 2.0 - sq), 0.07)
	tw.tween_property(_model, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	Fx.spark(get_parent(), global_position + Vector3(0, 0.1, 0), Color(0.85, 0.8, 0.7), int(4 + 8 * k), 2.0 + 2.0 * k)
	if k > 0.45:
		Fx.ring(get_parent(), global_position + Vector3(0, 0.05, 0), Color(0.9, 0.85, 0.7), 1.2 + k)
	Sfx.play(self, "roll", -12.0 + 4.0 * k, 0.6)


# Miring ke depan saat lari, napas halus saat diam
func _body_life(delta: float, moving: bool) -> void:
	_anim_lock = maxf(_anim_lock - delta, 0.0)
	_dodge_tap = maxf(_dodge_tap - delta, 0.0)
	_tuck = maxf(_tuck - delta, 0.0)
	if _anim_lock > 0.0 or _side_t > 0.0 or not _grounded or _attack_left > 0.0 or _climb_t >= 0.0 or _dodge_left > 0.0:
		return
	var lean := 0.14 if moving else 0.0
	if Absurd.ice and moving:
		lean = 0.22
	_model.rotation.x = lerpf(_model.rotation.x, lean, minf(1.0, 9.0 * delta))
	if moving:
		_t_idle = 0.0
		_model.scale = _model.scale.lerp(Vector3.ONE, minf(1.0, 10.0 * delta))
	else:
		_t_idle += delta
		var b := sin(_t_idle * 2.4) * 0.012
		_model.scale = Vector3(1.0 - b * 0.5, 1.0 + b, 1.0 - b * 0.5)


# Memanjat tepi tinggi: tangan memegang tepi dulu (naik), baru kaki menyusul (maju ke atas)
func _start_climb(gy: float) -> void:
	var h := gy - position.y
	var fwd := facing
	fwd.y = 0.0
	if fwd.length() < 0.1:
		fwd = Vector3(0, 0, 1)
	fwd = fwd.normalized()
	var base := _last_ok if _last_ok != Vector3.ZERO else position
	_climb_from = Vector3(base.x, position.y, base.z)
	_climb_to = Vector3(position.x + fwd.x * 0.8, gy, position.z + fwd.z * 0.8)
	position = _climb_from
	_climb_dur = 0.6 + 0.3 * h
	_climb_t = 0.0
	_climb_half = false
	_vy = 0.0
	_kv = Vector3.ZERO
	_grounded = false
	_cancel_actions()
	_model.rotation.y = atan2(fwd.x, fwd.z)
	var per := _climb_dur * (0.5 if h > 1.4 else 1.0)
	Util.restart(_anim, "ClimbUp_1m", Util.length(_anim, "ClimbUp_1m") / per)
	Sfx.play(self, "swing", -10.0, 0.7)


func _tick_climb(delta: float) -> void:
	_climb_t += delta
	var k := clampf(_climb_t / _climb_dur, 0.0, 1.0)
	if not _climb_half and _climb_to.y - _climb_from.y > 1.4 and k >= 0.5:
		_climb_half = true
		Util.restart(_anim, "ClimbUp_1m", Util.length(_anim, "ClimbUp_1m") / (_climb_dur * 0.5))
	var up := ease(clampf(k / 0.7, 0.0, 1.0), -1.6)
	var fw := clampf((k - 0.6) / 0.4, 0.0, 1.0)
	position = Vector3(lerpf(_climb_from.x, _climb_to.x, fw), lerpf(_climb_from.y, _climb_to.y, up), lerpf(_climb_from.z, _climb_to.z, fw))
	if k >= 1.0:
		_climb_t = -1.0
		position = _climb_to
		_vy = 0.0
		_grounded = true
		_jumps_left = MAX_JUMPS
		_last_ok = position
		Util.restart(_anim, STYLE_IDLE[style_idx])


func _input_dir() -> Vector3:
	var input := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if joystick != null and joystick.output != Vector2.ZERO:
		input = joystick.output
	# Arah gerak relatif terhadap arah kamera
	var fwd := Vector3(-sin(cam_yaw), 0.0, -cos(cam_yaw))
	var right := Vector3(cos(cam_yaw), 0.0, -sin(cam_yaw))
	return right * input.x + fwd * -input.y


func _clamp_arena() -> void:
	position.x = clampf(position.x, Absurd.lim_x0, Absurd.lim_x1)
	position.z = clampf(position.z, Absurd.lim_z0, Absurd.lim_z1)


func _face(dir: Vector3) -> void:
	facing = dir.normalized()
	_model.rotation.y = atan2(facing.x, facing.z)


func _process_move(delta: float) -> void:
	var dir := _input_dir()
	if Absurd.ice:
		_slide = _slide.lerp(dir * SPEED, minf(1.0, 0.9 * delta))
		position += _slide * delta
		_clamp_arena()
	if dir.length() > 0.05:
		if _side_t <= 0.0:
			facing = dir.normalized()
		if not Absurd.ice:
			position += dir * SPEED * Store.speed_mul() * Absurd.spd * delta
		_clamp_arena()
		if _side_t <= 0.0:
			_model.rotation.y = lerp_angle(_model.rotation.y, atan2(facing.x, facing.z), minf(1.0, 14.0 * delta))
		if _grounded:
			Util.play(_anim, "Crouch_Idle" if riding else ("Walk_Carry" if carrying else "Jog_Fwd"))
		else:
			_air_pose()
	else:
		if _grounded:
			Util.play(_anim, "Crouch_Idle" if riding else STYLE_IDLE[style_idx])
		else:
			_air_pose()
	_body_life(delta, dir.length() > 0.05)


# Pose melayang: pakai bagian akhir Jump_Start (kaki lurus), ditahan saat turun
func _air_pose() -> void:
	if _wallrunning:
		Util.play(_anim, "Jog_Fwd")
		return
	if _tuck > 0.0 or _jumps_left <= 0:
		Util.play(_anim, "NinjaJump_Idle", 0.08)
		return
	if _anim.current_animation != "Jump_Start":
		_anim.play("Jump_Start", 0.08, 1.4)
		_anim.seek(0.45, true)
	elif _anim.is_playing() and _anim.current_animation_position >= 1.12:
		_anim.pause()


# Musuh + (mode VS) pemain lawan
func _targets() -> Array:
	var out: Array = get_tree().get_nodes_in_group("enemies")
	for r in get_tree().get_nodes_in_group("rivals"):
		if r != self and not r._dead:
			out.append(r)
	return out


func _aim_at_nearest(max_dist: float) -> void:
	var best = null
	var best_d := max_dist
	for node in _targets():
		var e = node
		var to: Vector3 = e.global_position - global_position
		to.y = 0.0
		var d := to.length()
		if d < best_d:
			best_d = d
			best = e
	if best != null:
		var dir: Vector3 = best.global_position - global_position
		dir.y = 0.0
		if dir.length() > 0.01:
			_face(dir)


func _in_cone(e, rng: float) -> bool:
	var to: Vector3 = e.global_position - global_position
	if absf(to.y) > 2.6:
		return false
	to.y = 0.0
	var d := to.length() - float(e.body_r)
	return d <= rng and (d < 0.9 or to.normalized().dot(facing) > 0.1)


# Serangan memutar mengenai semua musuh di sekeliling, serangan lain hanya yang di depan
func _in_step(e, step: Dictionary, rng: float) -> bool:
	if not bool(step.get("circle", false)):
		return _in_cone(e, rng)
	var to: Vector3 = e.global_position - global_position
	if absf(to.y) > 2.6:
		return false
	to.y = 0.0
	return to.length() - float(e.body_r) <= rng


func _cancel_actions() -> void:
	_attack_left = 0.0
	_hit_idx = 99
	_queued = false
	_queued_step = {}
	_launch_left = 0.0
	_launch_hit_pending = false
	_gun_left = 0.0
	_follow = {}


# ---------------------------------------------------------------- serangan

func cycle_style() -> void:
	if _dead:
		return
	for _n in STYLE_CYCLE.size():
		style_idx = STYLE_CYCLE[(STYLE_CYCLE.find(style_idx) + 1) % STYLE_CYCLE.size()]
		if Store.style_owned(style_idx):
			break
	_cancel_actions()
	_combo = 0
	_air_combo = 0
	_btn_down = false
	Util.play(_anim, STYLE_IDLE[style_idx])
	Fx.spark(get_parent(), global_position + Vector3(0.0, 1.0, 0.0), Color(0.5, 0.8, 1.0), 18, 5.0)
	Sfx.play(self, "swing", -6.0, 1.4)
	style_changed.emit(style_idx)


func attack() -> void:
	if _climb_t >= 0.0:
		return
	if grabbed != null:
		_throw()
		return
	_btn_down = true
	_btn_hold = 0.0
	_heavy_done = false
	if _dead or _stun > 0.0 or _dodge_left > 0.0 or _launch_left > 0.0:
		return
	if style_idx == 2:
		shoot()
		return
	var special := _special_step()
	if _attack_left > 0.0:
		_queued = true  # disimpan, dijalankan setelah serangan sekarang boleh dibatalkan
		_queued_step = special
		return
	if not special.is_empty():
		_begin_attack(special)
	else:
		_begin_next_attack()


func attack_released() -> void:
	_btn_down = false


# Joystick lurus ke depan = terjang, ke belakang = rangkaian tebasan,
# ke samping = tebasan memutar. Di udara, ke bawah = hantaman.
func _special_step() -> Dictionary:
	var v := Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	if joystick != null and joystick.output != Vector2.ZERO:
		v = joystick.output
	if not _grounded:
		if v.y > 0.7 and absf(v.x) < 0.5:
			return _sty("air")[2]
		return {}
	if v.length() < 0.7:
		return {}
	if absf(v.x) > 0.55:
		if v.length() >= 0.9 and absf(v.y) < 0.6:
			return _sty("sweep")
		return {}
	if style_idx != 0:
		return _sty("dash") if v.y < 0.0 else _sty("upper")
	return DASH if v.y < 0.0 else CHAIN


# Serangan lanjutan khusus setelah gerakan tertentu
func _follow_for(step: Dictionary) -> Dictionary:
	match String(step["kind"]):
		"dash":
			return DASH_CUT if style_idx == 0 else _sty("upper")
		"chain":
			return CHAIN_END
	return {}


# Data serangan menurut gaya sekarang
func _sty(what: String) -> Variant:
	var t := {
		0: {"combo": COMBO, "air": AIR_COMBO, "dash": DASH, "upper": DASH_CUT, "sweep": SWEEP, "heavy": HEAVY},
		1: {"combo": FIST_COMBO, "air": FIST_AIR, "dash": FIST_DASH, "upper": FIST_UPPER, "sweep": FIST_SWEEP, "heavy": FIST_HEAVY},
		3: {"combo": KF_COMBO, "air": KF_AIR, "dash": KF_DASH, "upper": KF_UPPER, "sweep": KF_SWEEP, "heavy": KF_HEAVY},
		4: {"combo": SM_COMBO, "air": SM_AIR, "dash": SM_DASH, "upper": SM_UPPER, "sweep": SM_SWEEP, "heavy": SM_HEAVY},
		5: {"combo": NG_COMBO, "air": NG_AIR, "dash": NG_DASH, "upper": NG_UPPER, "sweep": NG_SWEEP, "heavy": NG_HEAVY},
	}
	var d: Dictionary = t.get(style_idx, t[1])
	return d[what]


# Putaran / salto / miring badan saat menyerang (hanya tampilan)
func _body_fx(step: Dictionary) -> void:
	if not (step.has("flip") or step.has("spin") or step.has("tilt")):
		return
	var dur := float(step["time"])
	var tw := _model.create_tween()
	if step.has("flip"):
		tw.tween_property(_model, "rotation:x", -TAU * float(step["flip"]), dur * 0.9)
		tw.tween_callback(func() -> void: _model.rotation.x = 0.0)
	elif step.has("spin"):
		tw.tween_property(_model, "rotation:y", _model.rotation.y + TAU * float(step["spin"]), dur * 0.9)
	elif step.has("tilt"):
		tw.tween_property(_model, "rotation:x", float(step["tilt"]) * 0.5, dur * 0.3)
		tw.tween_property(_model, "rotation:x", 0.0, dur * 0.5)


func _begin_next_attack() -> void:
	var step: Dictionary
	if not _queued_step.is_empty():
		step = _queued_step
		_queued_step = {}
	elif _grounded and not _follow.is_empty():
		step = _follow
		_follow = {}
	elif _grounded:
		var combo: Array = _sty("combo")
		step = combo[_combo % combo.size()]
		_combo = (_combo + 1) % combo.size()
	else:
		var air: Array = _sty("air")
		step = air[_air_combo % air.size()]
		_air_combo = (_air_combo + 1) % air.size()
	_begin_attack(step)


func _begin_attack(step: Dictionary) -> void:
	_aim_at_nearest(5.0)
	_model.rotation.y = atan2(facing.x, facing.z)
	_attack_step = step
	_follow = _follow_for(step)
	_attack_len = float(step["time"])
	_attack_left = _attack_len
	_hit_idx = 0
	_queued = false
	_slam_started = false
	_gun_left = 0.0
	var from := float(step["from"])
	var speed := (float(step["to"]) - from) / _attack_len
	Util.restart(_anim, String(step["anim"]), speed, from)
	_body_fx(step)
	var heavy := String(step["kind"]) in ["finisher", "airslam", "heavy", "chain", "dash", "dash_cut", "chain_end", "sweep", "fist_sweep", "upper"]
	Sfx.play(self, "swing_heavy" if heavy else "swing", -5.0)


func _process_attack(delta: float) -> void:
	_attack_left -= delta
	var elapsed := _attack_len - _attack_left
	# Maju sedikit saat menebas
	var lunge := float(_attack_step["lunge"])
	if lunge > 0.0 and _grounded:
		position += facing * (lunge / _attack_len) * delta
		_clamp_arena()
	var hits: Array = _attack_step["hits"]
	# Serangan hantam: meluncur ke bawah sebelum kena
	if bool(_attack_step.get("slam", false)) and not _slam_started and elapsed >= float(hits[0][0]) - 0.12:
		_slam_started = true
		_vy = -18.0
	while _hit_idx < hits.size() and elapsed >= float(hits[_hit_idx][0]):
		_do_hit(_attack_step, hits[_hit_idx])
		_hit_idx += 1
	# Boleh langsung lanjut ke serangan berikutnya sebelum ayunan habis
	if _queued and _hit_idx >= hits.size() and elapsed >= float(_attack_step["cancel"]) * _attack_len:
		_begin_next_attack()
		return
	if _attack_left <= 0.0:
		_attack_left = 0.0
		_combo_timer = COMBO_WINDOW
		if _queued:
			_begin_next_attack()


func _do_hit(step: Dictionary, h: Array) -> void:
	var rng := float(step["range"])
	var landed := false
	for node in _targets():
		var e = node
		if _in_step(e, step, rng):
			e.take_damage(int(float(h[1]) * DMG_MUL), global_position, float(h[2]), bool(step.get("launch", false)))
			landed = true
	Fx.slash(get_parent(), global_position, facing, float(h[4]), float(step.get("size", 1.0)), step.get("color", Color(0.85, 0.9, 1.0)))
	if landed:
		hit_landed.emit(String(step["kind"]), bool(h[3]))


# ---------------------------------------------------------------- launcher

func launcher() -> void:
	if _dead or _stun > 0.0 or _dodge_left > 0.0 or _launch_left > 0.0 or not _grounded:
		return
	_cancel_actions()
	_aim_at_nearest(5.0)
	_launch_left = LAUNCH_TIME
	_launch_hit_pending = true
	if style_idx == 0:
		# Pedang: tebasan naik dari bawah
		Util.restart(_anim, "Sword_Regular_B", 0.48 / LAUNCH_TIME, 0.05)
	else:
		Util.restart(_anim, LAUNCH_ANIM, (Util.length(_anim, LAUNCH_ANIM) - 0.05) / LAUNCH_TIME, 0.05)
	Sfx.play(self, "swing_heavy", -5.0)


func _process_launch(delta: float) -> void:
	_launch_left -= delta
	var elapsed := LAUNCH_TIME - _launch_left
	if _launch_hit_pending and elapsed >= LAUNCH_HIT:
		_launch_hit_pending = false
		var landed := false
		for node in _targets():
			var e = node
			if _in_cone(e, LAUNCH_RANGE):
				e.take_damage(LAUNCH_DAMAGE, global_position, 0.3, true)
				landed = true
		if landed:
			# Ikut melompat supaya bisa lanjut serang di udara
			_vy = (JUMP_SPEED + 2.5) * Absurd.jump
			_grounded = false
			_jumps_left = MAX_JUMPS - 1
			_air_combo = 0
			hit_landed.emit("launcher", true)
		var up_color := Color(0.85, 0.9, 1.0) if style_idx == 0 else FIST_COLOR
		Fx.slash(get_parent(), global_position, facing, 80.0, 1.5, up_color)
		Fx.flame(get_parent(), global_position + facing * 1.0, up_color)
	if _launch_left <= 0.0:
		_launch_left = 0.0


# ---------------------------------------------------------------- dodge

func dodge() -> void:
	if _dead or _stun > 0.0:
		return
	# Ketuk DODGE dua kali cepat = SLIDE (menyapu lantai, menjatuhkan musuh)
	if _dodge_tap > 0.0 and not _sliding and _grounded and _climb_t < 0.0 and _input_dir().length() > 0.2:
		_start_slide()
		return
	if _dodge_cd > 0.0 or _dodge_left > 0.0:
		return
	_dodge_tap = 0.55
	_cancel_actions()
	var d := _input_dir()
	if d.length() < 0.2:
		d = facing
	_face(d)
	_dodge_dir = facing
	_dodge_left = DODGE_TIME
	_dodge_cd = DODGE_COOLDOWN
	_dodge_noted = false
	Util.restart(_anim, "Roll", Util.length(_anim, "Roll") / DODGE_TIME)
	Sfx.play(self, "roll", -4.0)


func _start_slide() -> void:
	_cancel_actions()
	var d := _input_dir()
	_face(d)
	_dodge_dir = facing
	_sliding = true
	_slide_hit.clear()
	_dodge_left = 0.85
	_dodge_cd = 1.0
	_dodge_tap = 0.0
	Util.restart(_anim, "Slide_Start", 1.6)
	Fx.ring(get_parent(), global_position + Vector3(0, 0.1, 0), Color(0.9, 0.85, 0.7), 1.6)
	Sfx.play(self, "roll", -2.0, 0.7)


func _process_slide(delta: float) -> void:
	var k := 1.0 - _dodge_left / 0.85
	var spd := lerpf(15.0, 5.0, k)
	position += _dodge_dir * spd * delta
	_clamp_arena()
	_model.rotation.x = lerpf(_model.rotation.x, 0.0, minf(1.0, 12.0 * delta))
	if k > 0.35 and _anim.current_animation == "Slide_Start":
		Util.play(_anim, "Slide", 0.1)
	if k > 0.8 and _anim.current_animation != "Slide_Exit":
		Util.restart(_anim, "Slide_Exit", 1.3)
	if int(k * 30.0) % 4 == 0:
		Fx.spark(get_parent(), global_position + Vector3(0, 0.1, 0), Color(0.85, 0.8, 0.7), 2, 1.5)
	for e in _targets():
		if not is_instance_valid(e) or e in _slide_hit or e._dead:
			continue
		if e.global_position.distance_to(global_position) < 1.5:
			_slide_hit.append(e)
			e.take_damage(int(16 * DMG_MUL), global_position, 5.0, false)
			Sfx.play(self, "bonk", -4.0, 1.2)
			Fx.spark(get_parent(), e.global_position + Vector3(0, 0.4, 0), Color(1.0, 0.8, 0.4), 8, 4.0)
	if _dodge_left <= 0.0:
		_sliding = false
		_dodge_left = 0.0


func _process_dodge(delta: float) -> void:
	_dodge_left -= delta
	if _sliding:
		_process_slide(delta)
		return
	position += _dodge_dir * DODGE_SPEED * delta
	_clamp_arena()
	if _dodge_left <= 0.0:
		_dodge_left = 0.0


# ---------------------------------------------------------------- lompat

func jump() -> void:
	if _dead or _stun > 0.0 or _dodge_left > 0.0 or _launch_left > 0.0 or _attack_left > 0.0:
		return
	if _jumps_left <= 0:
		return
	var air := not _grounded
	var wn := _wall_normal() if air else Vector3.ZERO
	_vy = JUMP_SPEED * Absurd.jump
	_grounded = false
	_jumps_left -= 1
	_gun_left = 0.0
	if wn != Vector3.ZERO:
		_wall_jump(wn)
	elif air:
		_salto()
	else:
		_air_pose()
	Sfx.play(self, "jump", -6.0)


# Dinding terdekat (batas arena atau tebing/petak lebih tinggi): arah normal menjauhi dinding
func _wall_normal() -> Vector3:
	var p := position
	if p.x <= Absurd.lim_x0 + 1.0:
		return Vector3(1, 0, 0)
	if p.x >= Absurd.lim_x1 - 1.0:
		return Vector3(-1, 0, 0)
	if p.z <= Absurd.lim_z0 + 1.0:
		return Vector3(0, 0, 1)
	if p.z >= Absurd.lim_z1 - 1.0:
		return Vector3(0, 0, -1)
	for d in [Vector3(1, 0, 0), Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 0, -1)]:
		if Absurd.ground(p.x + d.x * 1.0, p.z + d.z * 1.0) - p.y > 0.6:
			return -d
	return Vector3.ZERO


# Lompat kedua di udara: salto ke depan (sambil bergerak) atau backflip (diam)
func _salto() -> void:
	var d := _input_dir()
	var moving := d.length() > 0.2
	if moving:
		var tgt: Node3D = null
		var bd := 14.0
		for e in _targets():
			if is_instance_valid(e):
				var dd: float = e.global_position.distance_to(global_position)
				if dd < bd:
					bd = dd
					tgt = e
		if tgt != null:
			var to: Vector3 = tgt.global_position - global_position
			to.y = 0.0
			to = to.normalized()
			if absf(d.normalized().dot(to)) < 0.6:
				# salto samping (side flip): badan menghadap musuh, berputar ke samping
				var sgn := signf(d.dot(to.cross(Vector3.UP)))
				facing = to
				_model.rotation.y = atan2(to.x, to.z)
				_side_t = 0.55
				_kv = d.normalized() * 5.0
				_air_pose()
				var tw2 := _model.create_tween()
				tw2.tween_property(_model, "rotation:z", TAU * sgn, 0.5).from(0.0)
				tw2.tween_callback(func() -> void: _model.rotation.z = 0.0)
				Fx.ring(get_parent(), global_position + Vector3(0, 0.6, 0), Color(1.0, 0.8, 0.5), 1.6)
				Sfx.play(self, "swing", -8.0, 1.8)
				return
	var dir := -1.0 if moving else 1.0
	if not moving:
		_vy *= 1.12
		_kv = -facing * 3.0
	_tuck = 0.6
	_air_pose()
	_anim_lock = 0.6
	var tw := _model.create_tween()
	tw.tween_property(_model, "rotation:x", TAU * dir, 0.5).from(0.0)
	tw.tween_callback(func() -> void: _model.rotation.x = 0.0)
	Fx.ring(get_parent(), global_position + Vector3(0, 0.6, 0), Color(0.7, 0.9, 1.0), 1.6)
	Sfx.play(self, "swing", -8.0, 1.5)


# Tendang dinding: mental menjauh, memutar badan, dan boleh lanjut ke dinding berikutnya
func _wall_jump(n: Vector3) -> void:
	_kv = n * 11.0
	_vy = JUMP_SPEED * 1.1 * Absurd.jump
	_jumps_left = 1
	facing = n
	_tuck = 0.5
	var tw := _model.create_tween()
	tw.tween_property(_model, "rotation:y", atan2(n.x, n.z) + TAU, 0.45).from(atan2(-n.x, -n.z))
	_air_pose()
	Fx.spark(get_parent(), global_position + Vector3(0, 0.8, 0) - n * 0.4, Color(1.0, 0.9, 0.4), 14)
	Fx.ring(get_parent(), global_position + Vector3(0, 0.8, 0) - n * 0.4, Color(1.0, 0.9, 0.4), 1.4)
	Sfx.play(self, "bonk", -6.0, 1.6)


# ---------------------------------------------------------------- tembak

func shoot() -> void:
	if _dead or _stun > 0.0 or _gun_cd > 0.0:
		return
	if _attack_left > 0.0 or _launch_left > 0.0 or _dodge_left > 0.0:
		return
	_gun_cd = GUN_COOLDOWN if style_idx != 2 else 0.16
	_gun_left = 0.4
	_aim_at_nearest(25.0)
	Util.restart(_anim, "Pistol_Shoot", 1.5)
	Sfx.play(self, "shoot", -8.0)
	var b := Bullet.new()
	b.shooter = self
	b.direction = facing
	b.damage = GUN_DAMAGE if style_idx != 2 else 6
	get_parent().add_child(b)
	b.global_position = global_position + Vector3(0.0, 1.2, 0.0) + facing * 0.8
	if Absurd.fx_tx.is_valid():
		Absurd.fx_tx.call("bullet", [b.global_position, facing])


# ---------------------------------------------------------------- kena serang

func take_damage(amount: int, source: Vector3 = Vector3.ZERO, kb: float = 0.0, launch: bool = false) -> void:
	if _dead or Absurd.nodmg:
		return
	if source != Vector3.ZERO and _dodge_left <= 0.0 and _invuln <= 0.0:
		# Dipukul pemain lain: terdorong
		var d := global_position - source
		d.y = 0.0
		if d.length() > 0.01:
			_kv = d.normalized() * (3.0 + kb * 2.5)
		if launch:
			_vy = 8.0
			_grounded = false
	if _dodge_left > 0.0:
		# Berhasil menghindar tepat waktu
		if not _dodge_noted:
			_dodge_noted = true
			perfect_dodge.emit()
		return
	if _invuln > 0.0:
		return
	hp -= amount
	_invuln = 0.7
	got_hit.emit()
	_cancel_actions()
	if hp <= 0:
		hp = 0
		_dead = true
		Absurd.ragdoll(_model, 0.5, 1, 0.0, true)
		Absurd.vibe(400)
		Sfx.play(self, "death")
		await get_tree().create_timer(2.0).timeout
		died.emit()
	else:
		_stun = 0.28
		Util.restart(_anim, "Hit_Chest")
		Sfx.play(self, "hurt", -2.0)
