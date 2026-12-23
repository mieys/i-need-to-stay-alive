extends Node2D

const PX := 0.847
const START := 6
const CAP := 24
const REACH := 230.0
const RAMP := [Color8(255, 176, 150), Color8(255, 84, 84), Color8(216, 32, 52), Color8(150, 16, 36), Color8(86, 8, 26)]
const SEQ := [0, 1, 2, 1]

var player: Node2D
var anim: AnimatedSprite2D
var bite: float = 12.0
var final_bite: float = 60.0
var kills_per_bat: int = 4
var speed: float = 152.0
var ult_time: float = 10.0
var phase: String = "acilis"
var born: int = 0
var done: bool = false

var _t := 0.0
var _pt := 0.0
var _bats: Array = []
var _deco: Array = []
var _drops: Array = []
var _bits: Array = []
var _births: Array = []
var _seen: Dictionary = {}
var _killed := 0
var _pulse := 0.0
var _wing := -1.0
var _tex: Array[Texture2D] = []
var _tint: Array[Texture2D] = []
var _wing_tex: Array[Texture2D] = []
var _back: Node2D
var _front: Node2D
var _halo: Array[Sprite2D] = []
var _burst: SpriteFrames
var _final_done := false


func setup(p: Node2D) -> void:
	player = p
	anim = p.get("anim")
	speed = 152.0 * float(p.call("_vampir_attack_speed_mult"))
	bite = float(p.get("damage_bonus")) * 0.5
	final_bite = float(p.get("damage_bonus")) * 1.5
	for i in 3:
		var t: Texture2D = load("res://assets/characters/vampir/mini_bat_%d.png" % (i + 1))
		_tex.append(t)
		_tint.append(_flat(t.get_image(), RAMP[3]))
	var sheet: Image = (load("res://assets/characters/vampir/bat_sheet.png") as Texture2D).get_image()
	if sheet.is_compressed():
		sheet.decompress()
	for i in [3, 2, 1, 0]:
		_wing_tex.append(ImageTexture.create_from_image(_wing_art(sheet.get_region(Rect2i(i * 96, 0, 96, 112)))))
	_burst = load("res://assets/fx/enchant/kb_kan_frames.tres")
	_back = _layer(4)
	_front = _layer(12)
	_back.draw.connect(_draw_back)
	_front.draw.connect(_draw_front)
	var sh := Shader.new()
	sh.code = "shader_type canvas_item; uniform vec4 c : source_color; void fragment(){ float a = texture(TEXTURE, UV).a; COLOR = vec4(c.rgb, step(0.5, a) * c.a); }"
	for d in 8:
		var s := Sprite2D.new()
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		s.show_behind_parent = true
		var m := ShaderMaterial.new()
		m.shader = sh
		s.material = m
		anim.add_child(s)
		_halo.append(s)
	for e in get_tree().get_nodes_in_group("enemies"):
		_seen[e.get_instance_id()] = [e, (e as Node2D).global_position]


func _layer(z: int) -> Node2D:
	var n := Node2D.new()
	n.z_index = z
	n.z_as_relative = false
	n.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(n)
	return n


func _flat(im: Image, c: Color) -> Texture2D:
	if im.is_compressed():
		im.decompress()
	im.convert(Image.FORMAT_RGBA8)
	for y in im.get_height():
		for x in im.get_width():
			var p: Color = im.get_pixel(x, y)
			if p.a > 0.0:
				im.set_pixel(x, y, c.lerp(RAMP[1], clampf(p.get_luminance() * 1.6, 0.0, 1.0)))
	return ImageTexture.create_from_image(im)


func _wing_art(im: Image) -> Image:
	im.convert(Image.FORMAT_RGBA8)
	for y in im.get_height():
		for x in im.get_width():
			var p: Color = im.get_pixel(x, y)
			if p.a <= 0.0:
				continue
			if absf(x - 47.5) < 9.0:
				im.set_pixel(x, y, Color(0, 0, 0, 0))
			elif p.r > 0.25 and p.r > p.b * 1.6:
				im.set_pixel(x, y, Color(minf(1.0, p.r * 1.25), p.g * 1.1, p.b * 1.2, 1.0))
			else:
				im.set_pixel(x, y, Color(p.r * 0.9 + 0.12, p.g * 0.75, p.b * 0.9 + 0.05, 1.0))
	return im


func _snap(v: Vector2) -> Vector2:
	return (v / PX).round() * PX


func _chest() -> Vector2:
	return player.global_position + Vector2(0, -3)


func _home(i: int, n: int) -> Vector2:
	var ring: int = i % 3
	var inring: int = int(ceil(float(n - ring) / 3.0))
	var a: float = TAU * float(i / 3) / float(maxi(inring, 1)) + _t * [2.3, -1.9, 1.6][ring] + ring * 0.9
	var r: float = [30.0, 43.0, 56.0][ring] * (0.8 + 0.2 * float(n) / CAP)
	return _chest() + Vector2(cos(a) * r, sin(a) * r * 0.45 - [2.0, 9.0, -5.0][ring] + sin(_t * 5.0 + i * 1.7) * 2.5)


func _new_bat(pos: Vector2, delay: float) -> Dictionary:
	return {"p": pos, "st": "home", "d": delay, "a": pos, "b": pos, "u": 0.0, "len": 1.0, "side": 1.0, "tg": null, "trail": [], "off": randi() % 4, "blood": false, "gone": false, "new": 0.25}


func start() -> void:
	phase = "acilis"
	_pt = 0.0


func _process(delta: float) -> void:
	if player == null or done:
		return
	_t += delta
	_pt += delta
	_pulse = maxf(0.0, _pulse - delta * 3.2)
	_watch_kills()
	match phase:
		"acilis":
			_pose("pickup_down", 1 if _pt < 0.34 else 3)
			if _pt < 0.34 and randf() < 0.7:
				var a: float = randf() * TAU
				_drops.append({"p": _chest() + Vector2(cos(a) * 46.0, sin(a) * 30.0), "k": 0.0, "from": _chest() + Vector2(cos(a) * 46.0, sin(a) * 30.0), "side": 1.0, "s": 1, "life": 0.3})
			if _pt >= 0.34 and _wing < 0.0 and _deco.is_empty():
				_open_wings()
				for i in 14:
					_deco.append({"a": TAU * i / 14.0 + randf() * 0.2, "r": 16.0, "h": randf() * 6.0, "t": 0.0, "life": randf_range(0.75, 1.15), "v": randf_range(60, 105), "s": 1.0 if i % 2 == 0 else -1.0, "trail": [], "off": i})
				for i in START:
					_bats.append(_new_bat(_chest(), 0.45 + 0.1 * i))
					_bats[-1]["new"] = 0.0
			if _pt >= 0.95:
				_unpose()
				phase = "suru"
				_pt = 0.0
		"suru":
			if _pt >= ult_time:
				phase = "toplan"
				_pt = 0.0
		"toplan":
			_pose("pickup_down", 1)
			if _pt >= 0.6:
				phase = "final"
				_pt = 0.0
				_open_wings()
				_launch_all()
		"final":
			_pose("pickup_down", 3)
			if _pt > 0.2 and _bats.is_empty():
				phase = "bitis"
				_pt = 0.0
				_pulse = 1.6
				player.call("_spawn_floating_text", "+%d" % (born * 7 + 42), Color(0.4, 1.0, 0.45), true)
		"bitis":
			_pose("pickup_down", 3 if _pt < 0.25 else 2)
			if _pt > 0.45:
				_unpose()
			if _pt > 0.9:
				phase = "son"
				_pt = 0.0
	if _wing >= 0.0:
		_wing += delta
		if _wing > 0.75:
			_wing = -1.0
	_step_bats(delta)
	_step_fx(delta)
	_step_halo()
	_back.queue_redraw()
	_front.queue_redraw()


func _open_wings() -> void:
	_wing = 0.0
	_pulse = 1.4


func _pose(clip: String, fr: int) -> void:
	player.set_physics_process(false)
	player.set_process(false)
	if anim.sprite_frames.has_animation(clip):
		anim.animation = clip
		anim.pause()
		anim.frame = fr


func _unpose() -> void:
	player.set_physics_process(true)
	player.set_process(true)
	anim.play("idle_down")


func _watch_kills() -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		var id: int = e.get_instance_id()
		if not _seen.has(id):
			if e.get("is_dead") == true:
				continue
			_seen[id] = [e, (e as Node2D).global_position]
		elif e.get("is_dead") != true:
			_seen[id][1] = (e as Node2D).global_position
	for id in _seen.keys():
		var e: Variant = _seen[id][0]
		if not is_instance_valid(e) or e.get("is_dead") == true:
			var pos: Vector2 = _seen[id][1]
			_seen.erase(id)
			if phase != "suru" or pos.distance_to(player.global_position) > 300.0:
				continue
			_killed += 1
			if _killed % kills_per_bat == 0 and _bats.size() + _births.size() < CAP:
				_births.append({"p": pos + Vector2(0, -4), "t": 0.0, "seed": randf() * 6.0})
				born += 1


func kill_count() -> int:
	return _killed


func bat_count() -> int:
	return _bats.size()


func _targets() -> Array:
	var out: Array = []
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.get("is_dead") != true and (e as Node2D).global_position.distance_to(player.global_position) < REACH:
			out.append(e)
	out.sort_custom(func(a: Node2D, b: Node2D) -> bool: return a.global_position.distance_squared_to(player.global_position) < b.global_position.distance_squared_to(player.global_position))
	return out


func _send(b: Dictionary, tg: Node2D, speed: float) -> void:
	b["st"] = "out"
	b["tg"] = tg
	b["a"] = b["p"]
	b["b"] = tg.global_position
	b["u"] = 0.0
	b["side"] = 1.0 if randf() < 0.5 else -1.0
	b["len"] = maxf(0.18, (b["p"] as Vector2).distance_to(tg.global_position) * 1.15 / speed)


func _launch_all() -> void:
	var ts: Array = _targets()
	for i in _bats.size():
		if ts.is_empty():
			_bats[i]["st"] = "back"
			_bats[i]["a"] = _bats[i]["p"]
			_bats[i]["u"] = 0.0
			_bats[i]["len"] = 0.4
			continue
		var step: int = maxi(1, ts.size() / _bats.size())
		_send(_bats[i], ts[(i * step) % ts.size()], 330.0)
		_bats[i]["side"] = 1.0


func _curve(a: Vector2, b: Vector2, side: float, u: float) -> Vector2:
	var d: Vector2 = b - a
	var c: Vector2 = a + d * 0.4 + d.orthogonal() * 0.55 * side + Vector2(0, -minf(20.0, d.length() * 0.15))
	return a.lerp(c, u).lerp(c.lerp(b, u), u)


func _step_bats(delta: float) -> void:
	var claimed: Array = []
	for b in _bats:
		if b["st"] == "out":
			claimed.append(b["tg"])
	var ts: Array = []
	for b in _bats:
		if b["st"] == "home" and float(b["d"]) <= delta:
			ts = _targets()
			break
	for i in _bats.size():
		var b: Dictionary = _bats[i]
		b["new"] = maxf(0.0, float(b["new"]) - delta)
		if b["st"] == "home":
			var goal: Vector2 = _home(i, _bats.size())
			if phase == "toplan":
				var q: float = clampf(_pt / 0.6, 0.0, 1.0)
				var a: float = TAU * i / _bats.size() + _t * (6.0 + 9.0 * q)
				goal = _chest() + Vector2(cos(a), sin(a) * 0.5) * lerpf(46.0, 13.0, q * q) + Vector2(0, -20.0 * q)
			b["p"] = (b["p"] as Vector2).lerp(goal, 1.0 - exp(-11.0 * delta))
			b["d"] = float(b["d"]) - delta
			if float(b["d"]) <= 0.0 and phase == "suru":
				var pick: Node2D = null
				for e in ts:
					if not claimed.has(e):
						pick = e
						break
				if pick == null and not ts.is_empty():
					pick = ts[randi() % ts.size()]
				if pick != null:
					claimed.append(pick)
					_send(b, pick, speed)
				else:
					b["d"] = 0.2
		elif b["st"] == "out":
			var tg: Variant = b["tg"]
			if is_instance_valid(tg) and tg.get("is_dead") != true:
				b["b"] = (tg as Node2D).global_position + Vector2(0, -5)
			b["u"] = float(b["u"]) + delta / float(b["len"])
			var u: float = clampf(float(b["u"]), 0.0, 1.0)
			b["p"] = _curve(b["a"], b["b"], b["side"], pow(u, 1.35))
			if u >= 1.0:
				_do_bite(b, tg)
				b["st"] = "back"
				b["a"] = b["p"]
				b["u"] = 0.0
				b["blood"] = true
				b["side"] = 1.0 if phase == "final" else -float(b["side"])
				b["len"] = maxf(0.2, (b["p"] as Vector2).distance_to(_chest()) * 1.15 / (330.0 if phase == "final" else speed))
		elif b["st"] == "back":
			b["u"] = float(b["u"]) + delta / float(b["len"])
			var u2: float = clampf(float(b["u"]), 0.0, 1.0)
			var goal2: Vector2 = _chest() if phase != "suru" else _home(i, _bats.size())
			b["p"] = _curve(b["a"], goal2, b["side"], u2 if phase == "suru" else pow(u2, 1.5))
			if u2 >= 1.0:
				b["st"] = "home"
				b["d"] = 0.35 + randf() * 0.15
				if phase == "final":
					b["gone"] = true
					_pulse = minf(1.4, _pulse + 0.35)
				elif b["blood"]:
					_drops.append({"p": b["p"], "k": 0.0, "from": b["p"], "side": 1.0, "s": 2, "life": 0.2})
				b["blood"] = false
		(b["trail"] as Array).push_front(b["p"])
		_cut(b["trail"], 30.0)
	_bats = _bats.filter(func(b: Dictionary) -> bool: return not b["gone"])


func _do_bite(b: Dictionary, tg: Variant) -> void:
	var big: bool = phase == "final"
	if is_instance_valid(tg) and tg.get("is_dead") != true:
		tg.call("take_damage", final_bite if big else bite, false)
	var s := AnimatedSprite2D.new()
	s.sprite_frames = _burst
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.scale = Vector2(PX, PX)
	s.rotation = PI * 0.5 * (randi() % 4)
	s.z_as_relative = false
	s.z_index = 11
	add_child(s)
	s.global_position = b["p"]
	var nm: StringName = _burst.get_animation_names()[0]
	s.play(nm)
	get_tree().create_timer(0.1 if big else 0.075, true, false).timeout.connect(s.queue_free)
	for i in (9 if big else 6):
		var a: float = randf() * TAU
		_bits.append({"p": b["p"], "v": Vector2(cos(a), sin(a) * 0.7) * randf_range(30, 85) + Vector2(0, -35), "t": 0.0, "life": randf_range(0.28, 0.45), "c": 1 + randi() % 3, "s": 1 + randi() % 2})


func _step_fx(delta: float) -> void:
	for d in _drops:
		d["k"] = float(d["k"]) + delta / float(d["life"])
		var k: float = clampf(float(d["k"]), 0.0, 1.0)
		d["p"] = _curve(d["from"], _chest(), d["side"], k * k)
		if k >= 1.0 and int(d["s"]) == 2:
			_pulse = minf(1.0, _pulse + 0.55)
	_drops = _drops.filter(func(d: Dictionary) -> bool: return float(d["k"]) < 1.0)
	for b in _bits:
		b["t"] = float(b["t"]) + delta
		b["v"] = (b["v"] as Vector2) + Vector2(0, 230.0) * delta
		b["p"] = (b["p"] as Vector2) + (b["v"] as Vector2) * delta
	_bits = _bits.filter(func(b: Dictionary) -> bool: return float(b["t"]) < float(b["life"]))
	for d in _deco:
		d["t"] = float(d["t"]) + delta
		d["r"] = float(d["r"]) + float(d["v"]) * delta
		d["a"] = float(d["a"]) + float(d["s"]) * 4.6 * delta
		d["h"] = float(d["h"]) + 34.0 * delta
		(d["trail"] as Array).push_front(_deco_pos(d))
		if (d["trail"] as Array).size() > 9:
			(d["trail"] as Array).pop_back()
	_deco = _deco.filter(func(d: Dictionary) -> bool: return float(d["t"]) < float(d["life"]))
	for b in _births:
		b["t"] = float(b["t"]) + delta
		if float(b["t"]) >= 0.42:
			_bats.append(_new_bat((b["p"] as Vector2) + Vector2(0, -13), 0.55))
	_births = _births.filter(func(b: Dictionary) -> bool: return float(b["t"]) < 0.42)


func _cut(tr: Array, limit: float) -> void:
	var sum := 0.0
	for i in range(1, tr.size()):
		sum += (tr[i] as Vector2).distance_to(tr[i - 1])
		if sum > limit or i > 11:
			tr.resize(i)
			return


func _deco_pos(d: Dictionary) -> Vector2:
	return _chest() + Vector2(cos(d["a"]) * float(d["r"]), sin(d["a"]) * float(d["r"]) * 0.55 - float(d["h"]))


func _step_halo() -> void:
	var on: float = 0.0
	match phase:
		"acilis": on = clampf(_pt / 0.34, 0.0, 1.0)
		"suru": on = 1.0
		"toplan", "final": on = 1.0
		"bitis": on = 1.0 - clampf(_pt / 0.8, 0.0, 1.0)
	if phase == "suru" and _pt > ult_time - 2.0:
		on = 0.45 + 0.55 * absf(sin(_pt * 9.0))
	var tex: Texture2D = anim.sprite_frames.get_frame_texture(anim.animation, anim.frame)
	var dirs := [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(2, 0), Vector2(-2, 0), Vector2(0, 2), Vector2(0, -2)]
	for i in 8:
		var s: Sprite2D = _halo[i]
		s.texture = tex
		s.offset = anim.offset
		s.centered = anim.centered
		s.flip_h = anim.flip_h
		s.position = dirs[i]
		var c: Color = (RAMP[2] as Color).lerp(RAMP[0], clampf(_pulse, 0.0, 1.0) * 0.8)
		if i < 4:
			c.a = on * (0.75 + 0.2 * sin(_t * 4.0))
		else:
			c.a = clampf(on * (0.16 + 0.1 * sin(_t * 4.0)) + clampf(_pulse, 0.0, 1.0) * 0.3, 0.0, 1.0)
		(s.material as ShaderMaterial).set_shader_parameter("c", c)


func _px_rect(l: Node2D, p: Vector2, s: int, c: Color) -> void:
	var o: Vector2 = _snap(p) - Vector2(floorf(s * 0.5), floorf(s * 0.5)) * PX
	l.draw_rect(Rect2(o, Vector2(s, s) * PX), c)


func _trail(l: Node2D, tr: Array, blood: bool, wide: int) -> void:
	if tr.size() < 3:
		return
	var cells: Dictionary = {}
	var order: Array = []
	for i in range(tr.size() - 1):
		var a: Vector2 = tr[i]
		var b: Vector2 = tr[i + 1]
		var n: int = maxi(1, int(ceil(a.distance_to(b) / PX)))
		for k in n:
			var u: float = (i + float(k) / n) / float(tr.size() - 1)
			if u < 0.12:
				continue
			var w: int = maxi(1, int(round(lerpf(wide, 0.6, u))))
			var base: Vector2i = Vector2i((a.lerp(b, float(k) / n) / PX).round())
			for yy in w:
				for xx in w:
					var c: Vector2i = base + Vector2i(xx - w / 2, yy - w / 2)
					if not cells.has(c):
						cells[c] = u
						order.append(c)
	for c: Vector2i in order:
		var u: float = cells[c]
		var ci: int = clampi(int(u * 3.6) + (1 if blood else 2), 1, 4)
		var col: Color = RAMP[ci]
		col.a = 0.9 if u < 0.45 else (0.65 if u < 0.75 else 0.38)
		l.draw_rect(Rect2(Vector2(c) * PX, Vector2(PX, PX)), col)


func _bat(l: Node2D, p: Vector2, off: int, scale_px: float, flash: bool, alpha: float = 1.0) -> void:
	var t: Texture2D = (_tint if flash else _tex)[SEQ[(int(_t * 14.0) + off) % 4]]
	var s: Vector2 = t.get_size() * scale_px
	l.draw_texture_rect(t, Rect2(_snap(p) - s * 0.5, s), false, Color(1, 1, 1, alpha))


func _draw_set(l: Node2D, back: bool) -> void:
	for d in _deco:
		if (sin(d["a"]) < 0.0) == back:
			_trail(l, d["trail"], false, 2)
			_bat(l, _deco_pos(d), d["off"], PX, false, clampf((float(d["life"]) - float(d["t"])) / 0.2, 0.0, 1.0))
	for b in _bats:
		var p: Vector2 = b["p"]
		var is_back: bool = b["st"] == "home" and p.y < _chest().y - 2.0
		if is_back != back:
			continue
		if b["st"] != "home" or phase == "toplan":
			_trail(l, b["trail"], b["blood"], 3 if phase == "final" else 2)
		_bat(l, p, b["off"], PX, float(b["new"]) > 0.0 and float(b["new"]) < 0.25)
		if b["blood"]:
			_px_rect(l, p + Vector2(0, 7.5), 4, RAMP[3])
			_px_rect(l, p + Vector2(0, 7.5), 3, RAMP[1])
			_px_rect(l, p + Vector2(-0.6, 6.6), 1, RAMP[0])


func _draw_back() -> void:
	if _wing >= 0.0:
		var i: int = mini(int(_wing / 0.06), 3)
		var a: float = 1.0 if _wing < 0.45 else (0.66 if _wing < 0.6 else 0.33)
		var t: Texture2D = _wing_tex[i]
		var s: Vector2 = t.get_size() * PX
		_back.draw_texture_rect(t, Rect2(_snap(_chest() + Vector2(0, -6)) - Vector2(s.x * 0.5, s.y * 0.5), s), false, Color(1, 1, 1, a))
	_draw_set(_back, true)


func _draw_front() -> void:
	for b in _births:
		var k: float = float(b["t"]) / 0.42
		var c: Vector2 = (b["p"] as Vector2) + Vector2(0, -13.0 * k)
		for j in 9:
			var a: float = float(b["seed"]) + TAU * j / 9.0 + k * 3.0
			_px_rect(_front, c + Vector2(cos(a), sin(a) * 0.6) * 15.0 * (1.0 - k), 2, RAMP[1 + j % 3])
		var r: int = int(round(lerpf(2.0, 7.0, k)))
		_px_rect(_front, c, r + 1, RAMP[4])
		_px_rect(_front, c, r, RAMP[2])
		_px_rect(_front, c - Vector2(1, 1), maxi(1, r / 3), RAMP[0])
	_draw_set(_front, false)
	for d in _drops:
		var s: int = int(d["s"])
		_px_rect(_front, d["p"], s + 1, RAMP[2])
		_px_rect(_front, d["p"], s, RAMP[1])
	for b in _bits:
		_px_rect(_front, b["p"], int(b["s"]), RAMP[int(b["c"])])
