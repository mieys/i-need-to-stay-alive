extends Node2D


const PM := preload("res://scripts/pixie_math.gd")
const U := preload("res://scripts/spirit_fx_util.gd")
const FormFx := preload("res://scripts/pixie_form_fx.gd")
const SWORDS := preload("res://assets/fx/pixie/kilic.png")
const SPIRAL := preload("res://assets/fx/pixie/sarmal.png")
const ORBS := preload("res://assets/fx/pixie/dilek.png")
const DISCS := preload("res://assets/fx/pixie/disk.png")
const HITS := preload("res://assets/fx/pixie/vurus.png")
const FONT := preload("res://assets/fonts/m5x7.ttf")
const HALO := preload("res://scripts/pixie_halo.gdshader")
const SHEEN := preload("res://scripts/pixie_sheen.gdshader")
const NODE_NAME := "PixieFx"
const K := 0.9
const HIT_K := 0.606
const PINK := Color8(255, 196, 240)
const GOLD := Color8(255, 224, 138)
const WHITE := Color8(255, 250, 252)
const BLUE := Color8(111, 196, 255)
const PINK_RAMP: Array[Color] = [Color8(166, 55, 174), Color8(236, 111, 214), Color8(255, 184, 238), Color8(255, 250, 253)]
const RED_RAMP: Array[Color] = [Color8(160, 42, 120), Color8(240, 80, 140), Color8(255, 159, 180), Color8(255, 240, 238)]
const GREEN_RAMP: Array[Color] = [Color8(47, 143, 74), Color8(95, 206, 92), Color8(184, 242, 148), Color8(249, 255, 236)]
const FADE_IN := 0.25
const FADE_OUT := 0.35
const COMET_TIME := 0.4
const COMET_TAIL := 13
const PICK_TIME := 0.55
const FLASH_TIME := 0.35
const MAX_HITS := 5
const WEAPON_SCAN := 0.2
const ORB_X: Array[float] = [-19.0, 0.0, 19.0]

var _host: Node2D = null
var _front: Node2D = null
var _top: Node2D = null
var _left: Array[float] = [-1.0, -1.0, -1.0, -1.0, -1.0]
var _age: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
var _t: float = 0.0
var _scan: float = 0.0
var _spark: float = 0.0
var _glow_on: Dictionary = {}
var _parts: Array = []
var _comets: Array = []
var _hits: Array = []
var _flash: Sprite2D = null
var _flash_left: float = 0.0
var _orbs_t: float = -1.0
var _pick: int = -1
var _pick_t: float = 0.0
var _after_pick: Array = []
var _labels: Array = []


class Glow extends Node2D:
	var src: Node2D
	var pad := 0.0
	var last: Texture2D = null
	var last_flip := false

	func _process(_d: float) -> void:
		if not is_instance_valid(src):
			return
		var tx: Texture2D = _tex()
		if tx != last or bool(src.get("flip_h")) != last_flip:
			queue_redraw()

	func _tex() -> Texture2D:
		if src is AnimatedSprite2D:
			var a: AnimatedSprite2D = src as AnimatedSprite2D
			if a.sprite_frames == null or not a.sprite_frames.has_animation(a.animation):
				return null
			return a.sprite_frames.get_frame_texture(a.animation, a.frame)
		return src.get("texture") as Texture2D

	func _draw() -> void:
		var tx: Texture2D = _tex()
		last = tx
		last_flip = bool(src.get("flip_h"))
		if tx == null:
			return
		var base: Texture2D = tx
		var part := Rect2(Vector2.ZERO, tx.get_size())
		if tx is AtlasTexture and (tx as AtlasTexture).atlas != null:
			base = (tx as AtlasTexture).atlas
			part = (tx as AtlasTexture).region
		elif src is Sprite2D and (src as Sprite2D).region_enabled:
			part = (src as Sprite2D).region_rect
		var full: Vector2 = base.get_size()
		var o: Vector2 = (src.get("offset") as Vector2) - (part.size * 0.5 if bool(src.get("centered")) else Vector2.ZERO)
		var p := Vector2.ONE * pad
		if last_flip:
			draw_set_transform(Vector2.ZERO, 0.0, Vector2(-1.0, 1.0))
		var a: Vector2 = o - p
		var b: Vector2 = o + part.size + p
		var ua: Vector2 = (part.position - p) / full
		var ub: Vector2 = (part.end + p) / full
		var rect := Vector4(part.position.x / full.x, part.position.y / full.y, part.size.x / full.x, part.size.y / full.y)
		(material as ShaderMaterial).set_shader_parameter("rect", rect)
		draw_colored_polygon(PackedVector2Array([a, Vector2(b.x, a.y), b, Vector2(a.x, b.y)]), Color.WHITE,
			PackedVector2Array([ua, Vector2(ub.x, ua.y), ub, Vector2(ua.x, ub.y)]), base)


static func of(host: Node) -> Node2D:
	var old: Node = host.get_node_or_null(NODE_NAME)
	if old != null and not old.is_queued_for_deletion():
		return old as Node2D
	var fx: Node2D = (load("res://scripts/pixie_fx.gd") as GDScript).new()
	fx.name = NODE_NAME
	host.add_child(fx)
	return fx


static func show_buff(caster: Node, target: Node, kind: int, duration: float) -> void:
	if not is_instance_valid(target):
		return
	if kind == PM.E or not is_instance_valid(caster):
		_land(target, kind, duration)
		return
	of(caster).call("deliver", target, kind, duration)


static func _land(target: Variant, kind: int, duration: float) -> void:
	if is_instance_valid(target) and duration > 0.0 and (target as Node).get("is_dead") != true and (target as Node).get("is_downed") != true:
		of(target).call("begin", kind, duration)


func _ready() -> void:
	_host = get_parent() as Node2D
	show_behind_parent = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	process_priority = 900
	_front = U.front_layer(self, _draw_front, 3)
	_top = U.front_layer(self, _draw_top, 60)
	_top.top_level = true
	_fit()


func _fit() -> void:
	var s: Vector2 = _host.global_scale if is_instance_valid(_host) else Vector2.ONE
	scale = Vector2(1.0 / maxf(0.05, absf(s.x)), 1.0 / maxf(0.05, absf(s.y)))


func begin(kind: int, duration: float) -> void:
	if _left[kind] <= 0.0:
		_age[kind] = 0.0
	_left[kind] = maxf(_left[kind], duration)
	_scan = 0.0
	match kind:
		PM.E:
			_start_flash(BLUE)
			for i in 9:
				_puff(_host.global_position + Vector2(-13.0 + i * 3.2, randf_range(2.0, 11.0)), Vector2(0.0, randf_range(-60.0, -36.0)), randf_range(0.4, 0.6), BLUE, 3)
		PM.WISH_POWER:
			_start_flash(RED_RAMP[1])
		PM.WISH_HEAL:
			_start_flash(GREEN_RAMP[1])
		PM.WISH_FORM:
			_start_form(duration)


func _start_form(duration: float) -> void:
	var fx: Node2D = _host.get_node_or_null(FormFx.NODE_NAME) as Node2D
	if fx == null or fx.is_queued_for_deletion():
		fx = FormFx.new()
		fx.name = FormFx.NODE_NAME
		fx.set("glow_class", Glow)
		_host.add_child(fx)
	fx.call("begin", duration)


func deliver(target: Node2D, kind: int, duration: float) -> void:
	if kind >= PM.WISH_POWER:
		if _pick < 0:
			if _orbs_t < 0.0:
				_orbs_t = 0.3
			_pick = kind - PM.WISH_POWER
			_pick_t = 0.0
		if kind == PM.WISH_FORM:
			begin(kind, duration)
			return
		_after_pick.append([target, kind, duration])
		return
	var from: Vector2 = _host.global_position + Vector2(0.0, -22.0)
	if target != _host:
		_comet(from, target, 0.0, PINK_RAMP, 3.2, 30.0, _land.bind(target, kind, duration - COMET_TIME))
		return
	var icons: Array = weapon_sprites(_host)
	if icons.is_empty():
		begin(kind, duration)
		return
	for i in icons.size():
		_comet(from, icons[i], i * 0.04, PINK_RAMP, 3.2, 30.0, begin.bind(kind, duration - COMET_TIME) if i == 0 else Callable())


func open_wish(labels: Array = []) -> void:
	_orbs_t = 0.0
	_pick = -1
	_pick_t = 0.0
	_labels = labels
	_after_pick.clear()


func close_wish() -> void:
	if _pick < 0:
		_orbs_t = -1.0


func note_hit(at: Vector2) -> void:
	if _hits.size() < MAX_HITS and _left[PM.Q] > 0.0:
		_hits.append([at + Vector2(randf_range(-4.0, 4.0), randf_range(-8.0, 2.0)), 0.0])


func is_showing(kind: int) -> bool:
	return _left[kind] > 0.0


func stop() -> void:
	for k in PM.KINDS:
		_left[k] = minf(_left[k], 0.0)
	_comets.clear()
	_after_pick.clear()
	_orbs_t = -1.0
	_pick = -1


static func weapon_sprites(host: Node) -> Array:
	var out: Array = []
	var own: Variant = host.get("owned_weapon_nodes")
	if own is Array:
		for w: Variant in own:
			if is_instance_valid(w):
				_add_sprite(out, w.get("icon_sprite"))
	var icons: Variant = host.get("_weapon_icons")
	if icons is Array:
		for ic: Variant in icons:
			_add_sprite(out, ic)
	return out


static func _add_sprite(out: Array, n: Variant) -> void:
	if not is_instance_valid(n) or not (n is Node2D):
		return
	if n is Sprite2D or n is AnimatedSprite2D:
		out.append(n)
		return
	for c: Node in (n as Node).get_children():
		if c is Sprite2D or c is AnimatedSprite2D:
			out.append(c)
			return


func _comet(from: Vector2, to: Node2D, delay: float, ramp: Array[Color], width: float, lift: float, done: Callable) -> void:
	_comets.append({"from": from, "to": to, "aim": from, "t": -delay, "ramp": ramp, "w": width, "lift": lift, "done": done, "pts": []})


func _puff(at: Vector2, vel: Vector2, life: float, col: Color, size: int, gravity: float = 0.0) -> void:
	_parts.append({"p": at, "v": vel, "life": life, "age": 0.0, "col": col, "size": size, "g": gravity})


func _start_flash(col: Color) -> void:
	if is_instance_valid(_flash):
		_flash.queue_free()
	_flash = U.make_ghost(U.host_sprite(_host), U.with_a(col.lerp(Color.WHITE, 0.5), 0.5))
	if _flash == null:
		return
	_flash.z_index = 2
	add_child(_flash)
	_flash_left = FLASH_TIME


func _process(delta: float) -> void:
	if not is_instance_valid(_host):
		return
	if _host.get("is_dead") == true or _host.get("is_downed") == true:
		stop()
	_fit()
	_t += delta
	var busy: bool = false
	for k in PM.KINDS:
		if _left[k] > -FADE_OUT:
			_left[k] -= delta
			_age[k] += delta
			busy = true
	_tick_weapons(delta)
	_tick_flash(delta)
	_tick_sparks(delta)
	_tick_parts(delta)
	_tick_comets(delta)
	_tick_orbs(delta)
	for h: Array in _hits:
		h[1] = float(h[1]) + delta
	_hits = _hits.filter(func(h: Array) -> bool: return float(h[1]) < 0.25)
	queue_redraw()
	_front.queue_redraw()
	_top.queue_redraw()
	if not busy and _parts.is_empty() and _comets.is_empty() and _hits.is_empty() and _after_pick.is_empty() and _orbs_t < 0.0 and not is_instance_valid(_flash) and _glow_on.is_empty():
		queue_free()


func _fade(kind: int) -> float:
	if _left[kind] <= -FADE_OUT:
		return 0.0
	return clampf(_age[kind] / FADE_IN, 0.0, 1.0) * clampf((_left[kind] + FADE_OUT) / FADE_OUT, 0.0, 1.0)


func _tick_weapons(delta: float) -> void:
	var power: float = _fade(PM.Q)
	if power <= 0.0:
		for key: int in _glow_on:
			_drop_glow(key)
		_glow_on.clear()
		return
	_scan -= delta
	if _scan <= 0.0:
		_scan = WEAPON_SCAN
		var seen: Dictionary = {}
		for w: Node2D in weapon_sprites(_host):
			seen[w.get_instance_id()] = true
			if not _glow_on.has(w.get_instance_id()):
				_glow_on[w.get_instance_id()] = _wrap_weapon(w, _glow_on.size())
		for key: int in _glow_on.keys():
			if not seen.has(key):
				_drop_glow(key)
				_glow_on.erase(key)
	for key: int in _glow_on:
		for g: Variant in _glow_on[key]:
			if is_instance_valid(g):
				((g as Node2D).material as ShaderMaterial).set_shader_parameter("power", power)


func _drop_glow(key: int) -> void:
	for g: Variant in _glow_on[key]:
		if is_instance_valid(g):
			(g as Node).queue_free()


func _wrap_weapon(w: Node2D, index: int) -> Array:
	var out: Array = []
	for front: bool in [false, true]:
		var g := Glow.new()
		g.src = w
		g.show_behind_parent = not front
		g.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var m := ShaderMaterial.new()
		m.shader = SHEEN if front else HALO
		if front:
			m.set_shader_parameter("phase", index * 0.37)
		else:
			var reach: float = clampf(5.0 / maxf(0.05, absf(w.global_scale.y)), 4.0, 14.0)
			g.pad = reach + 1.0
			m.set_shader_parameter("reach", reach)
		g.material = m
		w.add_child(g)
		out.append(g)
	return out


func _exit_tree() -> void:
	for key: int in _glow_on:
		_drop_glow(key)
	_glow_on.clear()


func _tick_flash(delta: float) -> void:
	if not is_instance_valid(_flash):
		return
	_flash_left -= delta
	var spr: AnimatedSprite2D = U.host_sprite(_host)
	if _flash_left <= 0.0 or spr == null or spr.sprite_frames == null:
		_flash.queue_free()
		_flash = null
		return
	_flash.texture = spr.sprite_frames.get_frame_texture(spr.animation, spr.frame)
	_flash.offset = spr.offset
	_flash.flip_h = spr.flip_h
	_flash.global_position = spr.global_position
	_flash.global_scale = spr.global_scale
	_flash.self_modulate.a = 0.5 * _flash_left / FLASH_TIME


func _flying() -> bool:
	var spr: AnimatedSprite2D = U.host_sprite(_host)
	return spr != null and String(spr.animation).begins_with(PM.FLY_PREFIX)


func _tick_sparks(delta: float) -> void:
	if _left[PM.E] <= 0.0:
		return
	_spark -= delta
	if _spark > 0.0:
		return
	var at: Vector2 = _host.global_position
	if _flying():
		_spark = 0.05
		at.y += PM.hover_lift(_host) * _host.scale.y
		_puff(at + Vector2(randf_range(-13.0, 13.0), randf_range(-18.0, -6.0)), Vector2(randf_range(-4.0, 4.0), 14.0), randf_range(0.5, 0.8), [PINK, GOLD, WHITE][randi() % 3], 2, 16.0)
	else:
		_spark = 0.1
		_puff(at + Vector2(randf_range(-6.0, 6.0), randf_range(4.0, 9.0)), Vector2(0.0, -6.0), 0.4, PINK, 2)


func _tick_parts(delta: float) -> void:
	for p: Dictionary in _parts:
		p.age += delta
		p.v.y += p.g * delta
		p.v *= 1.0 - 1.6 * delta
		p.p += p.v * delta
	_parts = _parts.filter(func(p: Dictionary) -> bool: return p.age < p.life)


func _tick_comets(delta: float) -> void:
	for c: Dictionary in _comets:
		c.t += delta
		if c.t < 0.0:
			continue
		if not is_instance_valid(c.to):
			c.pts.clear()
			c.t = 9.0
			continue
		var q: float = clampf(c.t / COMET_TIME, 0.0, 1.0)
		if q < 1.0:
			var goal: Vector2 = (c.to as Node2D).global_position
			c.aim = goal if c.pts.is_empty() else (c.aim as Vector2).lerp(goal, 1.0 - exp(-7.0 * delta))
			var at: Vector2 = (c.aim as Vector2).lerp(goal, smoothstep(0.55, 1.0, q))
			c.pts.push_front((c.from as Vector2).lerp(at, U.ease_io(q)) - Vector2(0.0, sin(PI * q) * float(c.lift)))
			if c.pts.size() > COMET_TAIL:
				c.pts.pop_back()
			continue
		if (c.done as Callable).is_valid():
			(c.done as Callable).call()
		c.done = Callable()
		c.pts.pop_back()
		c.pts.pop_back()
	_comets = _comets.filter(func(c: Dictionary) -> bool: return c.t < COMET_TIME or c.pts.size() > 1)


func _tick_orbs(delta: float) -> void:
	if _orbs_t < 0.0:
		return
	_orbs_t += delta
	if _pick < 0:
		return
	_pick_t += delta
	if _pick_t < PICK_TIME:
		return
	var from: Vector2 = _host.global_position + Vector2(0.0, -66.0)
	for row: Array in _after_pick:
		if is_instance_valid(row[0]):
			_comet(from, row[0], 0.0, RED_RAMP if _pick == 0 else GREEN_RAMP, 4.6, 8.0, _land.bind(row[0], int(row[1]), float(row[2]) - PICK_TIME - COMET_TIME))
	_after_pick.clear()
	_orbs_t = -1.0
	_pick = -1


func _draw() -> void:
	_draw_wishes(self, 0)


func _draw_front() -> void:
	_draw_wishes(_front, 1)


func _draw_wishes(ci: CanvasItem, row: int) -> void:
	var a: float = _fade(PM.WISH_POWER)
	if a > 0.0:
		_cel(ci, SWORDS, Vector2(72.0, 46.0), int(_age[PM.WISH_POWER] * 30.0) % 15, row, Vector2(36.0, 26.0), a)
	a = _fade(PM.WISH_HEAL)
	if a > 0.0:
		_cel(ci, SPIRAL, Vector2(64.0, 62.0), int(_age[PM.WISH_HEAL] * 28.8) % 32, row, Vector2(32.0, 34.0), a)


func _cel(ci: CanvasItem, tex: Texture2D, cell: Vector2, frame: int, row: int, origin: Vector2, a: float) -> void:
	ci.draw_texture_rect_region(tex, Rect2(-origin * K, cell * K), Rect2(Vector2(frame, row) * cell, cell), Color(1.0, 1.0, 1.0, a))


func _orb_pos(i: int) -> Vector2:
	var e: float = clampf(_orbs_t / 0.3, 0.0, 1.0)
	e = 1.0 - (1.0 - e) * (1.0 - e)
	return _host.global_position + Vector2(ORB_X[i] * e, -20.0 - (41.0 if i == 1 else 36.0) * e + sin(_orbs_t * 3.0 + i) * 1.2)


func _draw_orb(at: Vector2, i: int, grow: float, a: float) -> void:
	var s: float = 13.0 * K * grow
	_top.draw_texture_rect_region(ORBS, Rect2((at / K).round() * K - Vector2.ONE * s * 0.5, Vector2.ONE * s), Rect2(i * 13.0, 0.0, 13.0, 13.0), Color(1.0, 1.0, 1.0, a))


func _draw_label(at: Vector2, text: String, a: float) -> void:
	var w: float = FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
	_top.draw_set_transform(at + Vector2(-w * 0.375, -8.0), 0.0, Vector2.ONE * 0.75)
	for d: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
		_top.draw_string(FONT, d, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0.12, 0.06, 0.14, a))
	_top.draw_string(FONT, Vector2.ZERO, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1.0, 1.0, 1.0, a))
	_top.draw_set_transform(Vector2.ZERO)


func _star(at: Vector2, size: int, col: Color) -> void:
	at = (at / K).round() * K
	var r: float = size - 1.0
	if r > 0.0:
		_top.draw_rect(Rect2(at + Vector2(-r, 0.0) * K, Vector2(r * 2.0 + 1.0, 1.0) * K), col)
		_top.draw_rect(Rect2(at + Vector2(0.0, -r) * K, Vector2(1.0, r * 2.0 + 1.0) * K), col)
	_top.draw_rect(Rect2(at, Vector2.ONE * K), WHITE if r > 0.0 else col)


func _draw_comet(c: Dictionary) -> void:
	var n: int = c.pts.size()
	for level in 4:
		var shrink: float = [1.0, 0.84, 0.60, 0.38][level]
		for i in n:
			var q: float = i / maxf(1.0, n - 1.0)
			var r: int = roundi(float(c.w) / K * pow(1.0 - q, 0.75) * (0.75 if i == 0 else 1.0) * shrink)
			if r < 1 and level > 0:
				break
			r = clampi(r, 1, 5)
			var steps: int = 1 if i == n - 1 else clampi(ceili((c.pts[i] as Vector2).distance_to(c.pts[i + 1]) / maxf(1.8, r * K)), 1, 64)
			for s in steps:
				var p: Vector2 = (c.pts[i] as Vector2).lerp(c.pts[mini(i + 1, n - 1)], s / float(steps))
				_top.draw_texture_rect_region(DISCS, Rect2((p / K).round() * K - Vector2.ONE * 5.5 * K, Vector2.ONE * 11.0 * K), Rect2((r - 1) * 11.0, 0.0, 11.0, 11.0), c.ramp[level])


func _draw_top() -> void:
	for p: Dictionary in _parts:
		var q: float = p.age / p.life
		_star(p.p, p.size if q < 0.45 else (maxi(1, p.size - 1) if q < 0.75 else 1), p.col)
	for c: Dictionary in _comets:
		if c.t >= 0.0 and not c.pts.is_empty():
			_draw_comet(c)
	for h: Array in _hits:
		_top.draw_texture_rect_region(HITS, Rect2((h[0] as Vector2) - Vector2.ONE * 12.5 * HIT_K, Vector2.ONE * 25.0 * HIT_K), Rect2(mini(5, int(float(h[1]) * 24.0)) * 25.0, 0.0, 25.0, 25.0))
	if _orbs_t < 0.0:
		return
	for i in ORB_X.size():
		if _pick < 0:
			_draw_orb(_orb_pos(i), i, 1.0, clampf(_orbs_t / 0.15, 0.0, 1.0))
			if _orbs_t > 0.3 and i < _labels.size():
				_draw_label(_orb_pos(i), str(_labels[i]), 1.0)
		elif _pick == i:
			var e: float = clampf(_pick_t / 0.45, 0.0, 1.0)
			if i == PM.WISH_FORM - PM.WISH_POWER:
				_draw_orb(_orb_pos(i).lerp(_host.global_position + Vector2(0.0, -14.0), e * e), i, 1.0, 1.0 - smoothstep(0.8, 1.0, e))
				continue
			_draw_orb(_orb_pos(i).lerp(_host.global_position + Vector2(0.0, -66.0), e), i, 1.0 + (0.5 if e > 0.35 else 0.0) + (0.5 if e > 0.75 else 0.0), 1.0)
		else:
			_draw_orb(_orb_pos(i), i, 1.0, clampf(1.0 - _pick_t / 0.2, 0.0, 1.0))
