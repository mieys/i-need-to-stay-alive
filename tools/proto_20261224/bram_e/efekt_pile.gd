extends "res://scripts/buldozer_pile.gd"

# Bram E (Buldozer) efekt PROTOTIPI, oyuna bagli degil. style: "A" toprak dalgasi / "B" alev burnu / "C" sok dalgasi.

const TOPRAK := [Color("3b2616"), Color("5b3d28"), Color("7a5435"), Color("a67c4e")]
const CIM := Color("3f8a4a")
const IZ_KENAR := Color("7a5435")
const IZ_KOYU := Color("5b3d28")
const SHOCK_CODE := """
shader_type canvas_item;
uniform float t = 0.0;
uniform float grid = 90.0;
void fragment() {
	vec2 c = (floor(UV * grid) + 0.5) / grid * 2.0 - 1.0;
	float r = length(c);
	float a = abs(atan(c.y, c.x));
	float edge = 0.86 - 0.05 * a * a;
	float wob = 0.012 * sin(a * 9.0 - t * 14.0);
	float thick = mix(0.30, 0.0, smoothstep(0.35, 1.25, a));
	float d = (edge + wob) - r;
	float k = 0.0;
	if (d > 0.0 && d < thick) {
		float f = d / max(thick, 0.001);
		k = f < 0.22 ? 0.85 : (f < 0.55 ? 0.42 : 0.2);
	}
	vec3 col = k > 0.6 ? vec3(1.0, 0.97, 0.86) : vec3(0.98, 0.86, 0.62);
	COLOR = vec4(col, k * COLOR.a);
}
"""

var style: String = "A"

var _clump_tex: Array[ImageTexture] = []
var _clumps: Array[Dictionary] = []
var _trail: Array[Dictionary] = []
var _flung: Array[Dictionary] = []
var _ghosts: Array[Dictionary] = []
var _flames: Array[Dictionary] = []
var _last_trail: Vector2 = Vector2.INF
var _ghost_t: float = 0.0
var _fade: float = 0.0
var _shock: ColorRect = null
var _flame_tex: Array[ImageTexture] = []
var _wake_t: float = 0.0


func _ready() -> void:
	super._ready()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 6:
		_clump_tex.append(_bake_clump(rng, 7 + i % 3 * 2))
	for i in 30:
		_clumps.append({"u": -1.0 + 2.0 * float(i / 2) / 14.0 + (0.07 if i % 2 == 1 else 0.0), "d": (6.0 if i % 2 == 1 else -3.0) + rng.randf_range(-2.0, 2.0), "ph": rng.randf() * TAU, "k": rng.randi() % 6})
	for i in 12:
		_flame_tex.append(_bake_flame(i))


func _bake_clump(rng: RandomNumberGenerator, r: int) -> ImageTexture:
	var s: int = r * 2 + 3
	var img := Image.create(s, s, false, Image.FORMAT_RGBA8)
	var lobes: Array[Vector3] = []
	for i in 4:
		lobes.append(Vector3(rng.randf_range(-r * 0.4, r * 0.4), rng.randf_range(-r * 0.25, r * 0.35), r * rng.randf_range(0.5, 0.75)))
	var inside := func(x: int, y: int) -> bool:
		for l: Vector3 in lobes:
			if Vector2(x - s / 2 - l.x, (y - s / 2 - l.y) * 1.15).length() < l.z:
				return true
		return false
	for y in s:
		for x in s:
			if not inside.call(x, y):
				continue
			var rim: bool = not inside.call(x - 1, y) or not inside.call(x + 1, y) or not inside.call(x, y - 1) or not inside.call(x, y + 1)
			var up: bool = not inside.call(x, y - 3)
			var low: bool = not inside.call(x, y + 3)
			var c: Color = TOPRAK[0] if rim else (TOPRAK[3] if up else (TOPRAK[1] if low else TOPRAK[2]))
			if up and not rim and x < s / 2:
				c = CIM
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


func _bake_flame(i: int) -> ImageTexture:
	var w: int = 15
	var h: int = 23
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var ph: float = TAU * float(i) / 12.0
	var half := func(y: int) -> float:
		var u: float = float(h - 2 - y) / float(h - 5 + 2.5 * sin(ph))
		if u < 0.0 or u > 1.0:
			return -1.0
		return 5.6 * pow(1.0 - u, 0.8) * (0.55 + 0.45 * smoothstep(0.0, 0.28, u))
	for y in h:
		var u: float = clampf(float(h - 2 - y) / float(h - 4), 0.0, 1.0)
		var cx: float = 7.0 + sin(ph + u * 4.2) * 2.4 * u
		var hw: float = half.call(y)
		if hw < 0.0:
			continue
		for x in w:
			var d: float = absf(x - cx)
			if d > hw + 0.9:
				continue
			var c: Color = Color("7a1f1a")
			if d <= hw:
				c = Color("e8501f")
				if d < hw * 0.68 and u < 0.72:
					c = Color("ff9a2e")
				if d < hw * 0.38 and u < 0.46:
					c = Color("ffe08a")
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)


func begin(a: float) -> void:
	super.begin(a)
	_last_trail = Vector2.INF


func _reach() -> float:
	return 24.0 + sqrt(float(_pile.size())) * 8.0


func _slam_hit() -> void:
	var r: float = DemirciMath.bull_slam_radius(weight())
	var head: Vector2 = Vector2.from_angle(angle)
	var at: Vector2 = body.global_position + FEET + Vector2(head.x * 24.0, head.y * 18.0)
	if style == "A":
		for i in _clumps.size():
			var a: float = TAU * i / _clumps.size() + randf_range(-0.2, 0.2)
			_flung.append({"p": at + GROUND - FEET, "v": Vector2(cos(a), sin(a) * 0.7) * r * randf_range(1.0, 1.9), "z": 4.0, "vz": randf_range(90.0, 170.0), "k": i % 6})
	super._slam_hit()
	_rings.clear()
	var g: Vector2 = at + GROUND - FEET
	match style:
		"A":
			_burst("seismic_ring", g, r / 88.0, 0)
			_burst("kb_toz", g - Vector2(0, 6), r / 63.0 * 0.85, 9)
		"B":
			_burst("kb_ates", g - Vector2(0, 6), r / 63.0, 9)
			for i in 12:
				var a: float = TAU * i / 12.0
				_flames.append({"p": g + Vector2(cos(a), sin(a) * 0.7) * r * randf_range(0.45, 0.85), "t": randf() * -0.15, "l": randf_range(0.6, 1.0)})
		"C":
			_burst("kb_hava", g - Vector2(0, 6), r / 63.0, 9)


func _burst(sheet: String, at: Vector2, k: float, z: int) -> void:
	var s := AnimatedSprite2D.new()
	s.sprite_frames = load("res://assets/fx/enchant/%s_frames.tres" % sheet)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.z_index = z
	s.scale = Vector2.ONE * k
	body.get_parent().add_child(s)
	s.global_position = at
	s.play(s.sprite_frames.get_animation_names()[0])
	s.animation_finished.connect(s.queue_free)


func _run_fx() -> void:
	var head: Vector2 = Vector2.from_angle(angle)
	var perp := Vector2(-head.y, head.x)
	var g: Vector2 = _ground()
	if _last_trail.distance_to(g) > 4.0:
		_last_trail = g
		if style == "A":
			_trail.append({"p": g - head * 4.0, "t": 0.0, "k": randi() % 6, "s": 1.0 if randf() < 0.5 else -1.0, "w": randf_range(0.8, 1.15), "c": randf() < 0.45, "n": perp})
		elif style == "B" and randf() < 0.85:
			_flames.append({"p": g - head * 6.0 + perp * randf_range(-9.0, 9.0), "t": 0.0, "l": randf_range(0.45, 0.8)})
	if style == "A":
		if randf() < 0.7:
			var u: float = randf_range(-0.8, 0.8)
			_dirt(g + Vector2.from_angle(_psi + u) * _reach(), 2, vel * 0.7 + perp * u * 90.0)
	elif style == "B":
		if randf() < 0.5:
			_puff(g + Vector2.from_angle(_psi + randf_range(-0.8, 0.8)) * _reach(), 1, vel * 0.2, [Color("ffd27a"), Color("ff8a3c")])
	elif randf() < 0.4:
		_dirt(g + perp * randf_range(-10.0, 10.0), 1, -vel * 0.2)


func _process(delta: float) -> void:
	super._process(delta)
	_fade = move_toward(_fade, 1.0 if running else 0.0, delta / 0.15)
	_age(_trail, delta, 1.8)
	for i in range(_flames.size() - 1, -1, -1):
		_flames[i]["t"] = float(_flames[i]["t"]) + delta
		if float(_flames[i]["t"]) >= float(_flames[i]["l"]):
			_flames.remove_at(i)
	for i in range(_flung.size() - 1, -1, -1):
		var c: Dictionary = _flung[i]
		c["p"] = (c["p"] as Vector2) + (c["v"] as Vector2) * delta
		c["vz"] = float(c["vz"]) - 430.0 * delta
		c["z"] = float(c["z"]) + float(c["vz"]) * delta
		if float(c["z"]) <= 0.0:
			_dirt(c["p"], 3, Vector2.ZERO)
			_flung.remove_at(i)
	_age(_ghosts, delta, 0.28)
	if style == "C":
		_tick_shock(delta)
	if _floor == null:
		_make_floor()
	if _floor != null:
		_floor.visible = true
		_floor.queue_redraw()


func _tick_shock(delta: float) -> void:
	if _shock == null:
		_shock = ColorRect.new()
		var m := ShaderMaterial.new()
		m.shader = Shader.new()
		m.shader.code = SHOCK_CODE
		_shock.material = m
		_shock.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_shock)
	var r: float = (_reach() + 14.0) / 0.86
	_shock.size = Vector2.ONE * r * 2.0
	_shock.pivot_offset = _shock.size * 0.5
	_shock.position = _ground() - Vector2(0, 18) - _shock.size * 0.5
	_shock.rotation = _psi
	_shock.color.a = _fade
	_shock.visible = _fade > 0.0
	(_shock.material as ShaderMaterial).set_shader_parameter("t", _t)
	(_shock.material as ShaderMaterial).set_shader_parameter("grid", r * 2.0 / CELL)
	_wake_t -= delta
	if running and _wake_t <= 0.0:
		_wake_t = 0.13
		_burst("kb_hava_s", _ground() - Vector2.from_angle(angle) * 14.0 + Vector2(randf_range(-5, 5), randf_range(-4, 2)), 0.5, 1)
	_ghost_t -= delta
	if false:
		var a: AnimatedSprite2D = body.get("anim") as AnimatedSprite2D
		if a != null and a.sprite_frames != null and a.sprite_frames.has_animation(a.animation):
			var tex: Texture2D = a.sprite_frames.get_frame_texture(a.animation, a.frame)
			_ghosts.append({"t": 0.0, "tex": tex, "xf": a.global_transform, "o": a.offset - tex.get_size() * 0.5})


func _berm(ci: CanvasItem, front: bool) -> void:
	var g: Vector2 = _ground() - Vector2(0, 11)
	var r: float = _reach()
	var spread: float = 0.72 + 0.02 * _pile.size()
	for c: Dictionary in _clumps:
		var a: float = _psi + float(c["u"]) * spread
		var off := Vector2(cos(a), sin(a) * 0.85) * (r + float(c["d"]) - absf(float(c["u"])) * 5.0)
		if (off.y >= 0.0) != front:
			continue
		var tex: ImageTexture = _clump_tex[int(c["k"])]
		var bob: float = absf(sin(_t * 13.0 + float(c["ph"]))) * 5.0
		var sz: Vector2 = tex.get_size() * CELL * (0.6 + 0.4 * _fade)
		ci.draw_texture_rect(tex, Rect2(((g + off - sz * 0.5 - Vector2(0, bob)) / CELL).round() * CELL, sz), false)


func _flame(ci: CanvasItem, at: Vector2, k: float, ph: float) -> void:
	var tex: Texture2D = _flame_tex[int(_t * 14.0 + absf(ph)) % 12]
	var sz: Vector2 = tex.get_size() * CELL * k
	ci.draw_texture_rect(tex, Rect2(((at - Vector2(sz.x * 0.5, sz.y * 0.92)) / CELL).round() * CELL, sz), false)


func _alev_burnu(ci: CanvasItem, front: bool) -> void:
	var g: Vector2 = _ground() - Vector2(0, 11)
	var r: float = _reach()
	for c: Dictionary in _clumps:
		var u: float = float(c["u"])
		var a: float = _psi + u * 0.95
		var off := Vector2(cos(a), sin(a) * 0.85) * (r + 2.0 - absf(u) * 4.0)
		if (off.y >= 0.0) == front:
			_flame(ci, g + off, (1.15 - 0.35 * absf(u)) * _fade, float(c["ph"]) * 3.0)


func _draw_floor() -> void:
	for m: Dictionary in _trail:
		_iz(m, 8.0, IZ_KENAR)
	for m: Dictionary in _trail:
		_iz(m, 5.5, IZ_KOYU)
	for m: Dictionary in _trail:
		if m["c"]:
			var tex: ImageTexture = _clump_tex[int(m["k"]) % 2]
			var k: float = clampf((1.8 - float(m["t"])) / 0.4, 0.0, 1.0)
			var sz: Vector2 = tex.get_size() * CELL * 0.7 * k
			_floor.draw_texture_rect(tex, Rect2((((m["p"] as Vector2) + (m["n"] as Vector2) * 9.0 * float(m["s"]) - sz * 0.5) / CELL).round() * CELL, sz), false)
	for h: Dictionary in _ghosts:
		var k: float = 1.0 - float(h["t"]) / 0.28
		_floor.draw_set_transform_matrix(_floor.global_transform.affine_inverse() * (h["xf"] as Transform2D))
		_floor.draw_texture(h["tex"], h["o"], Color(1.0, 0.85, 0.55, 0.45 * k))
	_floor.draw_set_transform_matrix(Transform2D.IDENTITY)
	if style == "B":
		for f: Dictionary in _flames:
			if float(f["t"]) > 0.0:
				_flame(_floor, f["p"], minf(1.0, (float(f["l"]) - float(f["t"])) / 0.25) * 0.8, (f["p"] as Vector2).x)
	if _fade > 0.0:
		if style == "A":
			_berm(_floor, false)
		elif style == "B":
			_alev_burnu(_floor, false)


func _iz(m: Dictionary, w: float, c: Color) -> void:
	var k: float = clampf((1.8 - float(m["t"])) / 0.7, 0.0, 1.0)
	w *= float(m["w"])
	var rx: int = roundi(w * k)
	var ry: int = roundi(w * 0.62 * k)
	var at: Vector2 = ((m["p"] as Vector2) / CELL).round() * CELL
	for y in range(-ry, ry + 1):
		var hw: int = roundi(rx * sqrt(maxf(0.0, 1.0 - pow(float(y) / maxf(1.0, ry), 2.0))))
		_floor.draw_rect(Rect2(at + Vector2(-hw, y) * CELL, Vector2(hw * 2 + 1, 1) * CELL), c)


func _draw() -> void:
	if body == null or not is_instance_valid(body) or not body.is_visible_in_tree():
		return
	if _fade > 0.0:
		if style == "A":
			_berm(self, true)
		elif style == "B":
			_alev_burnu(self, true)
	for c: Dictionary in _flung:
		var tex: ImageTexture = _clump_tex[int(c["k"])]
		var sz: Vector2 = tex.get_size() * CELL
		draw_texture_rect(tex, Rect2((((c["p"] as Vector2) - Vector2(0, float(c["z"])) - sz * 0.5) / CELL).round() * CELL, sz), false)
	for c: Dictionary in _clods:
		_px(self, (c["p"] as Vector2) - Vector2(0.0, float(c["z"])), int(c["s"]) + 1, Color(c["c"] as Color, 1.0 - float(c["t"]) / float(c["l"]) * 0.6))
