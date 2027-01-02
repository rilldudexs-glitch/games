# Model boss buatan Blender (assets/boss/*.glb) dengan tekstur hidup: butiran batu,
# urat energi yang mengalir, mata menyala yang berkedip.
const CODE := """
shader_type spatial;
render_mode cull_back;
uniform sampler2D grain : filter_linear_mipmap, repeat_enable;
uniform vec3 vein;
varying vec3 at;
varying vec3 side;
void vertex() {
	at = VERTEX;
	side = NORMAL;
}
float sample3(float scale) {
	vec3 w = abs(side);
	w /= w.x + w.y + w.z;
	return texture(grain, at.zy * scale).r * w.x + texture(grain, at.xz * scale).r * w.y + texture(grain, at.xy * scale).r * w.z;
}
void fragment() {
	float g = smoothstep(0.76, 0.96, sample3(1.1));
	ALBEDO = COLOR.rgb * mix(0.55, 1.18, g);
	float crack = 1.0 - smoothstep(0.0, 0.009, abs(sample3(0.42) - 0.86));
	float flow = 0.5 + 0.5 * sin(TIME * 2.5 - at.y * 4.0);
	EMISSION = vein * crack * flow;
	ROUGHNESS = mix(0.9, 0.5, g);
	RIM = 0.3;
	RIM_TINT = 0.6;
}
"""
const GLOW := """
shader_type spatial;
render_mode unshaded;
uniform float blink;
void fragment() {
	float pulse = 1.0 + 0.3 * sin(TIME * 4.0);
	float shut = step(0.95, fract(TIME * 0.31)) * blink;
	ALBEDO = COLOR.rgb * pulse * (1.0 - 0.9 * shut);
}
"""
const Tex := preload("res://tex.gd")
const HEIGHT := 2.9  # tinggi sebelum diperbesar oleh boss
static var _shader := {}

static func _material(code: String, params: Dictionary) -> ShaderMaterial:
	if not _shader.has(code):
		var s := Shader.new()
		s.code = code
		_shader[code] = s
	var m := ShaderMaterial.new()
	m.shader = _shader[code]
	for k in params:
		m.set_shader_parameter(k, params[k])
	return m

# kembalian: {head, arms, legs, extras: {nama: node}, bell}; bentuk arms/legs sama dengan rig lama
static func build(b: int, rig: Node3D, vein: Color) -> Dictionary:
	var model: Node3D = load("res://assets/boss/boss%d.glb" % b).instantiate()
	rig.add_child(model)
	var parts := {}
	var box := AABB()
	var first := true
	var skin := _material(CODE, {"grain": Tex.noise_map(), "vein": Vector3(vein.r, vein.g, vein.b) * 0.8})
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var part := String(mi.name)
		parts[part] = mi
		for i in mi.mesh.get_surface_count():
			var glowing: bool = mi.mesh.surface_get_material(i).resource_name == "glow"
			mi.set_surface_override_material(i, _material(GLOW, {"blink": 1.0 if part in ["head", "eye"] else 0.0}) if glowing else skin)
		var a: AABB = mi.get_parent().transform * mi.transform * mi.get_aabb()
		box = a if first else box.merge(a)
		first = false
	model.scale = Vector3.ONE * minf(HEIGHT / box.size.y, 4.2 / maxf(box.size.x, box.size.z))
	var limb := func(names: Array) -> Array:
		for n: String in names:
			if parts.has(n):
				var node: Node3D = parts[n]
				parts.erase(n)
				return [node, _dummy(node)]
		var empty := _dummy(rig)
		return [empty, _dummy(empty)]
	var arms: Array = []
	var legs: Array = []
	if parts.keys().any(func(n: String) -> bool: return n.begins_with("arm") or n.begins_with("claw")):
		arms = [limb.call(["arm_l", "claw_l", "arm0"]), limb.call(["arm_r", "claw_r", "arm1"])]
		legs = [limb.call(["leg_l", "leg_l0"]), limb.call(["leg_r", "leg_r0"])]
	var head: Node3D = parts.get("head")
	if head == null and not arms.is_empty():
		head = _dummy(rig)
	var bell: Node3D = parts.get("bell")
	for fixed in ["body", "torso", "head", "anvil", "bell"]:
		parts.erase(fixed)
	return {"head": head, "arms": arms, "legs": legs, "extras": parts, "bell": bell}

static func _dummy(parent: Node3D) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	return n

# bagian tambahan: roda berputar, tentakel melambai, serpihan melayang, kantong spora berdenyut
static func animate(extras: Dictionary, time: float, walk: float) -> void:
	var i := 0
	for name: String in extras:
		var n: Node3D = extras[name]
		i += 1
		if name.begins_with("wheel"):
			n.rotation.x = walk
		elif name.begins_with("tentacle") or name.begins_with("arm"):
			n.rotation = Vector3(sin(time * 2.0 + i) * 0.22, 0, cos(time * 1.6 + i * 0.7) * 0.22)
		elif name.begins_with("leg"):
			n.rotation.x = sin(walk + i * 2.0) * 0.35
		elif name.begins_with("sac"):
			n.scale = Vector3.ONE * (1.0 + 0.1 * sin(time * 3.0 + i))
		elif name == "eye":
			n.rotation.y = sin(time * 0.9) * 0.35
		else:  # tongkat, prasasti, pecahan kristal
			if not n.has_meta("home"):
				n.set_meta("home", n.position.y)
			n.position.y = n.get_meta("home") + sin(time * 1.8 + i) * 0.08
