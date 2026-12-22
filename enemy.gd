extends Node3D

signal killed(enemy)
signal decoy_hit

const Util = preload("res://util.gd")
const Fx = preload("res://fx.gd")
const Sfx = preload("res://sfx.gd")
const Bolt = preload("res://enemy_bolt.gd")
const Absurd = preload("res://absurd.gd")

const GRAVITY := 18.0
const LAUNCH_SPEED := 12.0
const HIT_RATIO := 0.5

# Jenis musuh: tubuh berbeda (male/female), warna kulit, senjata, cara menyerang
const KINDS := {
	"minion": {
		"genders": ["male", "female"], "tints": [Color(0.62, 0.68, 0.6), Color(0.72, 0.62, 0.58), Color(0.55, 0.6, 0.66)],
		"hp": 30, "speed": 2.8, "damage": 8, "scale": 1.0, "armor": false,
		"attack": "Zombie_Scratch", "attack_time": 0.9, "idle": "Zombie_Idle", "walk": "Zombie_Walk_Fwd",
		"walk_speed": 1.0, "sword": false, "range": 1.7, "cooldown": 1.6, "ranged": false,
	},
	"runner": {
		"genders": ["female", "male"], "tints": [Color(0.75, 0.5, 0.5)],
		"hp": 20, "speed": 5.4, "damage": 6, "scale": 0.95, "armor": false,
		"attack": "Zombie_Scratch", "attack_time": 0.6, "idle": "Zombie_Idle", "walk": "Zombie_Walk_Fwd",
		"walk_speed": 2.2, "sword": false, "range": 1.6, "cooldown": 1.0, "ranged": false,
	},
	"warrior": {
		"genders": ["male"], "tints": [Color(0.45, 0.4, 0.42)],
		"hp": 70, "speed": 2.4, "damage": 15, "scale": 1.12, "armor": true,
		"attack": "Sword_Regular_C", "attack_time": 1.0, "idle": "Sword_Idle", "walk": "Jog_Fwd",
		"walk_speed": 0.8, "sword": true, "range": 2.0, "cooldown": 1.6, "ranged": false,
	},
	"thrower": {
		"genders": ["female"], "tints": [Color(0.55, 0.5, 0.7)],
		"hp": 25, "speed": 2.6, "damage": 10, "scale": 1.0, "armor": false,
		"attack": "OverhandThrow", "attack_time": 0.9, "idle": "Idle", "walk": "Walk",
		"walk_speed": 1.2, "sword": false, "range": 11.0, "cooldown": 2.6, "ranged": true,
	},
	"shield": {
		"genders": ["male"], "tints": [Color(0.5, 0.6, 0.75)],
		"hp": 95, "speed": 3.0, "damage": 14, "scale": 1.1, "armor": true,
		"attack": "Shield_Dash", "attack_time": 0.9, "idle": "Idle_Shield", "walk": "Walk",
		"walk_speed": 1.1, "sword": false, "range": 2.4, "cooldown": 1.7, "ranged": false,
	},
	"chicken": {
		"genders": ["male", "female"], "tints": [Color(0.85, 0.75, 0.5)], "prop": "chicken",
		"hp": 15, "speed": 6.0, "damage": 5, "scale": 0.85, "armor": false,
		"attack": "Zombie_Scratch", "attack_time": 0.5, "idle": "Zombie_Idle", "walk": "Zombie_Walk_Fwd",
		"walk_speed": 2.4, "sword": false, "range": 1.5, "cooldown": 0.9, "ranged": false,
	},
	"box": {
		"genders": ["male"], "tints": [Color(0.6, 0.55, 0.5)], "prop": "box",
		"hp": 60, "speed": 2.2, "damage": 12, "scale": 1.2, "armor": true,
		"attack": "Zombie_Scratch", "attack_time": 1.0, "idle": "Zombie_Idle", "walk": "Zombie_Walk_Fwd",
		"walk_speed": 0.8, "sword": false, "range": 1.9, "cooldown": 1.7, "ranged": false,
	},
	"bot": {
		"genders": ["male", "female"], "tints": [Color(0.7, 0.7, 0.7)],
		"hp": 80, "speed": 4.6, "damage": 9, "scale": 1.0, "armor": false,
		"attack": "Sword_Regular_C", "attack_time": 0.8, "idle": "Sword_Idle", "walk": "Jog_Fwd",
		"walk_speed": 1.0, "sword": true, "range": 2.0, "cooldown": 1.0, "ranged": false,
	},
	"boss": {
		"genders": ["male"], "tints": [Color(0.5, 0.3, 0.3)],
		"hp": 400, "speed": 2.6, "damage": 28, "scale": 3.0, "armor": true,
		"attack": "Pecking1", "attack_time": 1.0, "idle": "Idle1", "walk": "Walk",
		"walk_speed": 1.0, "sword": false, "range": 2.6, "cooldown": 1.8, "ranged": false,
	},
}

# Diisi oleh main.gd
var target = null
var puppet := false  # multiplayer: hanya tampilan di HP tamu
var kind := "minion"
var hp_mult := 1.0

var max_hp := 30
var hp := 30

var _speed := 2.8
var _damage := 8
var _armor := false
var _atk_range := 1.7
var _cooldown_time := 1.6
var _ranged := false
var _walk_speed := 1.0
var _bar_w := 1.2
var _attack_anim := "Zombie_Scratch"
var _attack_time := 0.9
var _idle_anim := "Zombie_Idle"
var _walk_anim := "Zombie_Walk_Fwd"
var _model: Node3D
var _is_chicken := false
var body_r := 0.0
var held_by: Node3D = null
var _hit_anim := "Hit_Chest"
var _ko_anim := "Hit_Knockback"
var _death_anim := "Death01"
var _anim: AnimationPlayer
var _bar_bg: MeshInstance3D
var _bar_fill: MeshInstance3D
var _bar_y := 2.1
var _vy := 0.0
var _air := false
var _cooldown := 0.0
var _attack_left := 0.0
var _hit_pending := false
var _stun := 0.0
var _dead := false
var _lie := 0.0
var _clim_t := -1.0
var _clim_from := Vector3.ZERO
var _clim_to := Vector3.ZERO
var _last_ok := Vector3.ZERO
var _hats: Array = []
var balloon := false
var decoy := false
var wander := false
var disguise: Node3D
var _w_dir := Vector3.ZERO
var _w_t := 0.0
var tint_override := Color(0, 0, 0, 0)
var no_attack := false
var still := false  # diam di tempat (pin bowling)
var flee_from: Node3D
var _fly := Vector3.ZERO
var _bowl_cd := 0.0
var _base_scale := 1.0
static var ev := ""
const WORDS := ["BONK!", "WKWK", "DUAR!", "AWOK", "BOING!", "CIAKK", "YAHAHA", "PLAK!", "HONK!", "ANJAY"]


func _ready() -> void:
	if not puppet:
		add_to_group("enemies")
	var cfg: Dictionary = KINDS[kind]
	max_hp = int(float(cfg["hp"]) * hp_mult)
	hp = max_hp
	_speed = float(cfg["speed"])
	_damage = int(cfg["damage"])
	_armor = bool(cfg["armor"])
	var s := float(cfg["scale"])
	if ev == "giant" and kind != "boss":
		s *= 1.5
		max_hp = int(max_hp * 1.5)
		hp = max_hp
	elif ev == "mini" and kind != "boss":
		s *= 0.6
	_base_scale = s
	_bar_y = 1.95 * s + (0.3 if kind == "boss" else 0.0)
	if kind == "boss":
		_bar_y = 1.35 * s
		body_r = 1.2

	_attack_anim = String(cfg["attack"])
	_walk_anim = String(cfg["walk"])
	_attack_time = float(cfg["attack_time"])
	_atk_range = float(cfg["range"])
	_cooldown_time = float(cfg["cooldown"])
	_ranged = bool(cfg["ranged"])
	_walk_speed = float(cfg["walk_speed"])
	_bar_w = 0.85 * s
	_idle_anim = String(cfg["idle"])
	var _fs := -1
	if kind == "bot":
		# Tiap komputer punya gaya tarung sendiri: tinju, kungfu, sumo, ngawur
		_fs = randi() % 4
		_idle_anim = "Idle"
		match _fs:
			0:
				_attack_anim = "Punch_Cross"; _attack_time = 0.45; _cooldown_time = 0.7
			1:
				_attack_anim = "Kick_Front"; _attack_time = 0.55; _atk_range = 2.3; _damage += 2
			2:
				_attack_anim = "Shield_Dash"; _attack_time = 0.75; _atk_range = 2.2; _speed *= 0.85
				max_hp += 20; hp = max_hp; _damage += 3
			3:
				_attack_anim = "Kick_Round"; _attack_time = 0.6; _atk_range = 2.4; _speed *= 1.1
	var genders: Array = cfg["genders"]
	var tints: Array = cfg["tints"]
	_is_chicken = kind == "chicken"
	if _is_chicken or kind == "boss":
		_model = Node3D.new()
		var cm: Node3D = (load("res://assets/chicken/chicken.glb") as PackedScene).instantiate()
		cm.scale = Vector3.ONE * 0.1
		_model.add_child(cm)
		_idle_anim = "Idle1"
		_walk_anim = "Walk"
		_attack_anim = "Pecking1"
		_hit_anim = ""
		_ko_anim = ""
		_death_anim = "Dying"
		if kind == "boss":
			_walk_speed = 1.0
		Util.loop_anims(Util.find_anim_player(_model), ["Idle1", "Walk", "Idle2"])
	else:
		_model = Util.make_character(genders.pick_random(), tint_override if tint_override.a > 0.0 else tints.pick_random())
	_model.scale = Vector3(s, s, s)
	if not puppet and is_inside_tree():
		_model.scale = Vector3(s, s, s) * 0.05
		var spt := create_tween()
		spt.tween_property(_model, "scale", Vector3(s, s, s), 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		Fx.ring(get_parent(), global_position + Vector3(0, 0.05, 0), Color(0.8, 0.75, 0.65), 1.8)
	add_child(_model)
	if kind == "bot":
		Util.attach_hand(_model, Util.make_gauntlet(), "hand_r")
		Util.attach_hand(_model, Util.make_gauntlet(), "hand_l")
	elif bool(cfg["sword"]):
		Util.attach_hand(_model, Util.make_sword(1.2 if kind == "boss" else 0.9))
	if kind == "boss":
		add_to_group("boss")
	var prop := String(cfg.get("prop", ""))
	if kind == "boss":
		prop = "chicken"
	if _is_chicken or kind == "boss":
		prop = ""
	elif puppet:
		prop = ""
	elif prop == "" and randf() < 0.6:
		prop = Absurd.HATS.pick_random()
	if prop != "":
		var big := 1.5 if kind == "boss" else 1.0
		var n := 1
		if ev == "hats":
			n = 3
		elif randf() < 0.3:
			n = 2
		var lift := 0.0
		for i in n:
			var kk: String = prop if i == 0 else String(Absurd.HATS.pick_random())
			var h := Absurd.add_head(_model, kk, lift, big)
			if h != null:
				_hats.append(h)
			lift += 0.55 * big
	_anim = Util.find_anim_player(_model)
	Util.play(_anim, _idle_anim)
	_bar_bg = _make_quad(Color(0.15, 0.15, 0.15), 0)
	_bar_fill = _make_quad(Color(0.9, 0.25, 0.25), 1)


# Musuh saling menjauh supaya tidak menumpuk jadi satu gumpalan
func _separate(delta: float) -> void:
	if _air or _stun > 0.0 or held_by != null:
		return
	for o in get_tree().get_nodes_in_group("enemies"):
		if o == self or not is_instance_valid(o) or o._dead:
			continue
		var d: Vector3 = position - o.position
		d.y = 0.0
		var l := d.length()
		var min_d := 0.95 * maxf(scale.x, 1.0)
		if l < min_d and l > 0.01:
			position += d / l * (min_d - l) * 4.0 * delta


func _make_quad(color: Color, prio: int) -> MeshInstance3D:
	var mesh := QuadMesh.new()
	mesh.size = Vector2(_bar_w + (0.04 if prio == 0 else 0.0), 0.11 if prio == 0 else 0.07)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.billboard_keep_scale = true
	mat.no_depth_test = true
	mat.render_priority = prio
	mesh.material = mat
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = Vector3(0.0, _bar_y, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


func _update_bar() -> void:
	var ratio := clampf(float(hp) / float(max_hp), 0.001, 1.0)
	_bar_fill.scale.x = ratio
	_bar_fill.position.x = -(1.0 - ratio) * _bar_w * 0.5


func _popup(amount: int) -> void:
	var parent := get_parent()
	if parent == null:
		return
	if Absurd.fx_tx.is_valid():
		Absurd.fx_tx.call("pop", [global_position + Vector3(0.0, _bar_y - 0.2, 0.0), amount])
	var label := Label3D.new()
	label.text = str(amount)
	label.font_size = 72
	label.pixel_size = 0.01
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.modulate = Color(1.0, 0.9, 0.3)
	label.outline_size = 12
	parent.add_child(label)
	label.global_position = global_position + Vector3(randf_range(-0.3, 0.3), _bar_y - 0.2, 0.0)
	var tw := label.create_tween()
	tw.tween_property(label, "position:y", label.position.y + 1.0, 0.5)
	tw.parallel().tween_property(label, "modulate:a", 0.0, 0.5)
	tw.tween_callback(label.queue_free)


func _apply_air(delta: float) -> void:
	_bowl_cd = maxf(_bowl_cd - delta, 0.0)
	if _fly.length() > 1.0:
		position += _fly * delta
		position.x = clampf(position.x, -28.0, 28.0)
		position.z = clampf(position.z, -28.0, 28.0)
		_fly *= maxf(1.0 - 2.2 * delta, 0.0)
		# bowling: menabrak musuh lain
		if _bowl_cd <= 0.0:
			for o in get_tree().get_nodes_in_group("enemies"):
				if o != self and is_instance_valid(o) and o.global_position.distance_to(global_position) < 1.4:
					_bowl_cd = 0.5
					Absurd.stat_bowl += 1
					o.take_damage(12, global_position, 2.8, true)
					_fly *= 0.6
					break
	if _clim_t >= 0.0:
		_clim_t += delta
		var kk := clampf(_clim_t / 0.9, 0.0, 1.0)
		position = Vector3(lerpf(_clim_from.x, _clim_to.x, clampf((kk - 0.6) / 0.4, 0.0, 1.0)), lerpf(_clim_from.y, _clim_to.y, ease(clampf(kk / 0.7, 0.0, 1.0), -1.6)), lerpf(_clim_from.z, _clim_to.z, clampf((kk - 0.6) / 0.4, 0.0, 1.0)))
		if kk >= 1.0:
			_clim_t = -1.0
			position = _clim_to
		return
	if not _air:
		var gyc := Absurd.ground(position.x, position.z)
		if gyc - position.y > 0.45 and gyc - position.y < 3.4 and not _is_chicken:
			var fwd := Vector3(sin(_model.rotation.y), 0.0, cos(_model.rotation.y))
			_clim_from = Vector3(_last_ok.x, position.y, _last_ok.z)
			_clim_to = Vector3(position.x + fwd.x * 0.8, gyc, position.z + fwd.z * 0.8)
			_clim_t = 0.0
			_stun = maxf(_stun, 0.95)
			position = _clim_from
			Util.restart(_anim, "ClimbUp_1m", Util.length(_anim, "ClimbUp_1m") / 0.9)
			return
		position.y = gyc
		_last_ok = position
		return
	_vy -= GRAVITY * Absurd.grav * (0.3 if ev == "gravity" else 1.0) * delta
	position.y += _vy * delta
	var gy := Absurd.ground(position.x, position.z)
	if position.y <= gy:
		position.y = gy
		_vy = 0.0
		_air = false
		if not _dead:
			_stun = maxf(0.5, _lie - 0.4)
			Util.restart(_anim, _ko_anim)


func _process(delta: float) -> void:
	if puppet:
		return
	if held_by != null:
		if not is_instance_valid(held_by):
			held_by = null
		else:
			global_position = held_by.global_position + Vector3(0.0, 2.2, 0.0) + held_by.facing * 0.3
			_air = false
			_fly = Vector3.ZERO
			Util.play(_anim, _idle_anim)
			return
	_apply_air(delta)
	if _dead:
		return
	_cooldown = maxf(_cooldown - delta, 0.0)
	if disguise != null:
		_disguise_tick(delta)
		return

	_separate(delta)

	# Di udara: melayang tak berdaya
	if _air:
		return

	if _stun > 0.0:
		_stun -= delta
		return

	if still:
		Util.play(_anim, _idle_anim)
		return

	if flee_from != null and is_instance_valid(flee_from):
		var fl: Vector3 = global_position - flee_from.global_position
		fl.y = 0.0
		if fl.length() < 10.0 and fl.length() > 0.01:
			position += fl.normalized() * _speed * 1.25 * delta
			position.x = clampf(position.x, -27.0, 27.0)
			position.z = clampf(position.z, -27.0, 27.0)
			_model.rotation.y = lerp_angle(_model.rotation.y, atan2(fl.x, fl.z), minf(1.0, 10.0 * delta))
			_anim.speed_scale = _walk_speed
			Util.play(_anim, _walk_anim)
			return

	if target == null or not is_instance_valid(target):
		Util.play(_anim, _idle_anim)
		return

	var to: Vector3 = target.global_position - global_position
	to.y = 0.0
	var dist := to.length()
	if dist > 0.01:
		_model.rotation.y = lerp_angle(_model.rotation.y, atan2(to.x, to.z), minf(1.0, 10.0 * delta))

	# Sedang menyerang
	if _attack_left > 0.0:
		_attack_left -= delta
		if _hit_pending and _attack_left <= _attack_time * (1.0 - HIT_RATIO):
			_hit_pending = false
			if _ranged:
				_throw_bolt()
			elif dist <= _atk_range + 0.7 and target.position.y - Absurd.ground(target.position.x, target.position.z) < 1.5:
				if Absurd.nodmg and target.has_method("get_grabbed") and randf() < 0.4 and target.held_by == null:
					target.get_grabbed(self, 1.6)
					_stun = 1.8
					Util.restart(_anim, "Interact")
				elif Absurd.nodmg and target.has_method("knock"):
					target.knock(global_position, 11.0)
				else:
					target.take_damage(_damage)
				if Absurd.ice and is_instance_valid(target):
					_shove(target)
		return

	_anim.speed_scale = 1.0
	if _ranged:
		# Jaga jarak: dekati kalau jauh, mundur kalau terlalu dekat, lempar kalau pas
		if dist > _atk_range:
			_walk(to, 1.0, delta)
		elif dist < 5.0:
			_walk(to, -0.8, delta)
		elif _cooldown <= 0.0:
			_start_attack()
		else:
			Util.play(_anim, _idle_anim)
		return

	if dist > _atk_range:
		_walk(to, 1.0, delta)
	elif _cooldown <= 0.0 and not no_attack:
		_start_attack()
	else:
		Util.play(_anim, _idle_anim)


func _walk(to: Vector3, dir_sign: float, delta: float) -> void:
	position += to.normalized() * _speed * dir_sign * delta
	position.x = clampf(position.x, -28.0, 28.0)
	position.z = clampf(position.z, -28.0, 28.0)
	_anim.speed_scale = _walk_speed
	Util.play(_anim, _walk_anim)


func _start_attack() -> void:
	_attack_left = _attack_time
	_hit_pending = true
	_cooldown = _cooldown_time
	Util.restart(_anim, _attack_anim, Util.length(_anim, _attack_anim) / _attack_time)


func _throw_bolt() -> void:
	var b := Bolt.new()
	b.target = target
	b.damage = _damage
	get_parent().add_child(b)
	var fwd := Vector3(sin(_model.rotation.y), 0.0, cos(_model.rotation.y))
	b.global_position = global_position + Vector3(0.0, 1.4, 0.0) + fwd * 0.5


func take_damage(amount: int, source: Vector3 = Vector3.ZERO, kb: float = 0.6, launch: bool = false) -> void:
	if _dead:
		return
	if balloon:
		balloon = false
		Fx.confetti(get_parent(), global_position + Vector3(0, 1.4, 0))
		Sfx.play(self, "squeak", -4.0, randf_range(1.2, 1.8))
		killed.emit(self)
		queue_free()
		return
	if decoy:
		Fx.spark(get_parent(), global_position + Vector3(0.0, 0.8, 0.0), Color(0.8, 0.8, 0.8), 6, 3.0)
		_squash(false)
		_word(false, "BUKAN!")
		decoy_hit.emit()
		return
	if disguise != null:
		_reveal()
	if not Absurd.nodmg:
		hp -= amount
		_popup(amount)
	_update_bar()
	var strong := launch or kb >= 2.5
	Fx.spark(get_parent(), global_position + Vector3(0.0, 1.1, 0.0), Color(1.0, 0.7, 0.3), 16 if strong else 9, 6.0 if strong else 4.0)
	Sfx.play(self, "hit_heavy" if strong else "hit", -3.0)
	if strong:
		Sfx.play(self, ["boing", "boing", "honk", "quack", "squeak"].pick_random(), -5.0)
		kb *= 1.7
		var dir := global_position - source
		dir.y = 0.0
		if dir.length() > 0.01:
			_fly = dir.normalized() * 13.0
	elif randf() < 0.18:
		Sfx.play(self, "squeak", -8.0, randf_range(0.8, 1.4))
	_squash(strong)
	_word(strong)
	if not _air:
		_lie = 0.0
	if launch:
		Absurd.ragdoll(_model, 0.6, 1, 2.0)
		_lie = 2.0
	elif strong and hp > 0:
		Absurd.ragdoll(_model, 0.3, 0, 1.6)
		_lie = 1.6
	if (Absurd.ice or Absurd.nodmg) and not strong:
		var d2 := global_position - source
		d2.y = 0.0
		if d2.length() > 0.01:
			_fly = d2.normalized() * 9.0
	_anim.speed_scale = 1.0

	var away := global_position - source
	away.y = 0.0
	if away.length() > 0.01:
		position += away.normalized() * kb

	if launch:
		_air = true
		_vy = LAUNCH_SPEED
	elif _air:
		_vy = maxf(_vy, 4.0)  # juggle: tiap pukulan menahan musuh di udara

	if hp <= 0:
		_dead = true
		remove_from_group("enemies")
		Fx.spark(get_parent(), global_position + Vector3(0.0, 1.0, 0.0), Color(1.0, 0.4, 0.2), 28, 7.0)
		Fx.ring(get_parent(), global_position, Color(1.0, 0.35, 0.15), 3.5 if kind == "boss" else 2.4)
		Sfx.play(self, "death", -4.0)
		Sfx.play(self, ["honk", "quack", "boing"].pick_random(), -4.0)
		for h in _hats:
			Absurd.pop_hat(h, get_parent())
		if kind == "chicken" or kind == "box" or kind == "boss" or randf() < 0.3:
			Fx.confetti(get_parent(), global_position + Vector3(0, 1.0, 0))
		_bar_bg.visible = false
		_bar_fill.visible = false
		Absurd.ragdoll(_model, 0.5, 1, 0.0, true)
		var dd := global_position - source
		dd.y = 0.0
		_fly += (dd.normalized() if dd.length() > 0.01 else Vector3.ZERO) * 7.0 + Vector3(randf_range(-1.0, 1.0), 0.0, randf_range(-1.0, 1.0)) * 3.5
		killed.emit(self)
		await get_tree().create_timer(1.1).timeout
		if not is_inside_tree():
			return
		var dtw := create_tween()
		dtw.tween_property(_model, "scale", Vector3.ONE * 0.02, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		await dtw.finished
		if is_inside_tree():
			Fx.spark(get_parent(), global_position + Vector3(0, 0.5, 0), Color(0.9, 0.9, 0.95), 8, 3.0)
		queue_free()
		return

	# Musuh berarmor tidak terganggu pukulan ringan saat menyerang
	var interrupt := launch or _air or kb >= 2.5 or not _armor or _attack_left <= 0.0
	if interrupt:
		_attack_left = 0.0
		_hit_pending = false
		if _air:
			Util.restart(_anim, _ko_anim)
		else:
			_stun = maxf(0.35, _lie - 0.3)
			Util.restart(_anim, ([_hit_anim, "Hit_Head"].pick_random() if _hit_anim == "Hit_Chest" else _hit_anim))


# Gepeng-lalu-membal saat kena pukul
func _squash(strong: bool) -> void:
	if _model == null:
		return
	var s := _base_scale
	var k := 0.65 if strong else 0.85
	var tw := create_tween()
	tw.tween_property(_model, "scale", Vector3(s * (2.0 - k), s * k, s * (2.0 - k)), 0.06)
	tw.tween_property(_model, "scale", Vector3(s, s, s), 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


# Tulisan konyol saat kena pukul
func _word(strong: bool, txt: String = "") -> void:
	var parent := get_parent()
	if parent == null or (txt == "" and not strong and randf() > 0.4):
		return
	var label := Label3D.new()
	label.text = txt if txt != "" else String(WORDS.pick_random())
	label.font_size = 88 if strong else 60
	label.pixel_size = 0.0075
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.modulate = Color.from_hsv(randf(), 0.85, 1.0)
	label.outline_size = 16
	label.outline_modulate = Color(0, 0, 0)
	label.modulate.a = 0.95
	parent.add_child(label)
	label.global_position = global_position + Vector3(randf_range(-0.6, 0.6), _bar_y + 0.4, 0.0)
	label.rotation.z = randf_range(-0.4, 0.4)
	var tw := label.create_tween()
	tw.tween_property(label, "position:y", label.position.y + 1.4, 0.7)
	tw.parallel().tween_property(label, "modulate:a", 0.0, 0.7)
	tw.tween_callback(label.queue_free)


# Dorong lawan (lantai licin)
func _shove(t: Node3D) -> void:
	var d := t.global_position - global_position
	d.y = 0.0
	if d.length() < 0.01:
		return
	d = d.normalized()
	if "_fly" in t:
		t._fly += d * 11.0
	elif "_slide" in t:
		t._slide += d * 12.0


# Menyamar jadi kardus (mode Kardus Kabur)
func disguise_as_box(is_decoy: bool, wanders: bool) -> void:
	decoy = is_decoy
	wander = wanders
	_model.visible = false
	_bar_bg.visible = false
	_bar_fill.visible = false
	var bx := Absurd.make_prop("box")
	bx.scale = Vector3(1.7, 1.7, 1.7)
	bx.position.y = 0.45
	bx.rotation.y = randf() * TAU
	add_child(bx)
	disguise = bx


func _reveal() -> void:
	if disguise == null:
		return
	disguise.queue_free()
	disguise = null
	_model.visible = true
	_bar_bg.visible = true
	_bar_fill.visible = true
	_word(true, "KETAHUAN!")
	Fx.confetti(get_parent(), global_position + Vector3(0, 1, 0))
	no_attack = true
	flee_from = target


func _disguise_tick(delta: float) -> void:
	if not wander:
		return
	var near := false
	if target != null and is_instance_valid(target):
		near = target.global_position.distance_to(global_position) < 6.0
	if near and not balloon:
		return
	_w_t -= delta
	if _w_t <= 0.0:
		_w_t = randf_range(1.5, 3.5)
		var a := randf() * TAU
		_w_dir = Vector3(cos(a), 0.0, sin(a))
	position += _w_dir * 1.6 * delta
	position.x = clampf(position.x, -26.0, 26.0)
	position.z = clampf(position.z, -26.0, 26.0)
	disguise.rotation.y += delta * 1.5
	if balloon:
		disguise.position.y = 1.5 + sin(Time.get_ticks_msec() * 0.003 + position.x) * 0.25


func disguise_as_balloon(col: Color) -> void:
	balloon = true
	wander = true
	_model.visible = false
	_bar_bg.visible = false
	_bar_fill.visible = false
	var n := Node3D.new()
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.2
	mi.mesh = sm
	var mt := StandardMaterial3D.new()
	mt.albedo_color = col
	mt.roughness = 0.2
	mi.material_override = mt
	n.add_child(mi)
	var st := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.01
	cm.bottom_radius = 0.01
	cm.height = 1.2
	st.mesh = cm
	st.position.y = -0.9
	n.add_child(st)
	n.position.y = 1.5
	add_child(n)
	disguise = n
