extends Node2D


const CreatureBlood := preload("res://scripts/creature_blood.gd")
const AllyFxDensity := preload("res://scripts/ally_fx_density.gd")
const Anchors := preload("res://scripts/bleed_anchor_table.gd")
const IceFreeze := preload("res://scripts/fx_ice_freeze_status.gd")

const TICK := 0.5
const STEP := 1.0 / 30.0
const GRAVITY := 260.0
const HOT_TIME := 0.5
const SLASH_FRAME := 0.038
const SLASH_FRAMES := 4
const SPLASH_TIME := 0.15
const CLOSE_TIME := 0.2
const MAX_LIVE_DROPS := 120
const CROWD_DROPS := 60
const CROWD_SPRAY := 3
const MAX_SECS := 25.0
const SCREEN_MARGIN := 90.0

const CUT_SMALL: Array[int] = [-2, -1, -1, 0, 0, 1, 2]
const CUT_BIG: Array[int] = [-4, -3, -3, -2, -1, -1, 0, 1, 1, 2, 3, 3, 4]
const SLOTS := [[[0, -1, 1], [0, 3, 1], [0, 1, -1]], [[0, -3, 1], [0, 3, 1], [0, 0, -1]]]
const RUNS := [[[2, 2], [-1, 1]], [[4, 4], [-2, 1]]]
const RUN_GAP: Array[int] = [2, 4]
const SLASH_SPAN := [[-10.0, 1.0], [-9.0, 9.0], [-1.0, 10.0], [5.0, 11.0]]
const SLASH_BIG := 1.7

const CUT_CELL := Vector2i(15, 14)
const CUT_MID := Vector2i(7, 6)
const SLASH_CELL := Vector2i(44, 32)
const SLASH_MID := Vector2i(22, 16)
const SLASH_PER_ROW := 8
const SWATCH_X := 184

const C_RIM := 0
const C_DARK := 1
const C_BODY := 2
const C_LIP := 3
const C_HI := 4
const C_FLASH := 5

static var _by_host: Dictionary = {}
static var _atlas: Dictionary = {}
static var _rows: Dictionary = {}
static var _live_drops: int = 0
static var _ally_count: int = 0

var _host: Node2D = null
var _spr: Sprite2D = null
var _tex: Texture2D = null
var _raw := PackedByteArray()
var _idx: int = -1
var _big: int = 0
var _ink: Texture2D = null
var _sources: Dictionary = {}
var _clock: float = 0.0
var _since: float = 9.0
var _acc: float = randf() * STEP
var _next_auto: float = TICK
var _auto_tick: float = TICK
var _cut: int = 0
var _slash: bool = false
var _drops: Array = []
var _splashes: Array = []
var _level: int = 1
var _closing: float = -1.0
var _ally: bool = false
var _vel := Vector2.ZERO
var _last_pos := Vector2.ZERO
var _vel_t: float = 0.0
var _last_state: int = -1
var _ground_y: float = 0.0
var _fallback := Vector2.ZERO
var _until_max: float = 0.0
var _has_manual: bool = false


static func cuts_for(stacks: int) -> int:
	return 3 if stacks >= 5 else (2 if stacks >= 3 else 1)


static func of(host: Node) -> Node2D:
	if not is_instance_valid(host):
		return null
	var n: Variant = _by_host.get(host.get_instance_id())
	return n as Node2D if n != null and is_instance_valid(n) else null


static func show_on(host: Node, stacks: int, secs: float, source: int = 0, tick: float = TICK, ally: bool = false, manual: bool = false) -> Node2D:
	if not is_instance_valid(host) or not (host is Node2D) or not host.is_inside_tree() or host.get("is_dead") == true:
		return null
	if stacks <= 0 or secs <= 0.0:
		clear_on(host, source)
		return null
	var fx: Node2D = of(host)
	if fx == null:
		if ally:
			var cap: int = AllyFxDensity.burn_flame_cap()
			if cap > 0 and _ally_count >= cap:
				return null
		fx = (load("res://scripts/bleed_wound_fx.gd") as GDScript).new()
		fx.call("_setup", host, ally)
	fx.call("_feed", stacks, minf(secs, MAX_SECS), source, tick, ally, manual)
	return fx


static func pulse_on(host: Node, stacks: int, source: int = 0) -> void:
	var fx: Node2D = of(host)
	if fx != null:
		fx.call("_pulse_from", stacks, source)


static func clear_on(host: Node, source: int = 0) -> void:
	var fx: Node2D = of(host)
	if fx != null:
		(fx.get("_sources") as Dictionary).erase(source)
		fx.call("_refresh_level")


func _setup(host: Node2D, ally: bool) -> void:
	_host = host
	_ally = ally
	_by_host[host.get_instance_id()] = self
	if ally:
		_ally_count += 1
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ink = _atlas_for(CreatureBlood.color_for(host))
	_spr = host.get_node_or_null("Sprite2D") as Sprite2D
	_last_pos = host.global_position
	_track()
	if _raw.is_empty():
		var r: Rect2 = IceFreeze.body_rect(host)
		_fallback = r.position + r.size * Vector2(0.5, 0.6) if r.size.x > 1.0 else Vector2(0.0, -10.0)
		if _spr != null:
			_fallback = (_fallback - _spr.position) / _spr.scale
		_fallback = _fallback.round()
	(_spr if _spr != null else host).add_child(self)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_release()


func _release() -> void:
	_live_drops = maxi(0, _live_drops - _drops.size())
	_drops.clear()
	if _ally:
		_ally = false
		_ally_count = maxi(0, _ally_count - 1)
	for k in _by_host.keys():
		var n: Variant = _by_host[k]
		if not is_instance_valid(n) or n == self:
			_by_host.erase(k)


func _feed(stacks: int, secs: float, source: int, tick: float, ally: bool, manual: bool) -> void:
	var until: float = _clock + secs
	if _sources.is_empty():
		_next_auto = _clock + tick
		_since = minf(_since, 0.16)
	if _closing >= 0.0:
		_closing = -1.0
		modulate.a = 1.0
	if not ally and _ally:
		_ally = false
		_ally_count = maxi(0, _ally_count - 1)
	_sources[source] = [stacks, until, manual]
	_until_max = maxf(_until_max, until)
	_has_manual = _manual()
	_auto_tick = maxf(0.2, tick)
	_refresh_level()
	queue_redraw()


func _refresh_level() -> void:
	var best: int = 1
	for s: int in _sources.keys():
		var e: Array = _sources[s]
		if float(e[1]) <= _clock:
			_sources.erase(s)
			continue
		best = maxi(best, int(e[0]))
	_has_manual = _manual()
	_level = cuts_for(best)
	_cut = mini(_cut, _level - 1)


func _pulse_from(stacks: int, source: int) -> void:
	if not _sources.has(source):
		return
	var e: Array = _sources[source]
	e[0] = stacks
	_refresh_level()
	_pulse()


func _manual() -> bool:
	for s: int in _sources:
		if bool((_sources[s] as Array)[2]):
			return true
	return false


func _pulse() -> void:
	_since = 0.0
	_cut = (_cut + 1) % _level
	_slash = _on_screen()
	if _slash:
		_spray()
	queue_redraw()


func _on_screen() -> bool:
	if not is_visible_in_tree():
		return false
	var p: Vector2 = get_global_transform_with_canvas().origin
	return get_viewport_rect().grow(SCREEN_MARGIN).has_point(p)


func _spray() -> void:
	var n: int = 6 if _level >= 3 else (5 if _level == 2 else 3)
	if _live_drops >= CROWD_DROPS:
		n = mini(n, CROWD_SPRAY)
	if _live_drops + n > MAX_LIVE_DROPS:
		return
	var slot: Array = SLOTS[_big][_cut]
	var at: Vector2 = _anchor() + Vector2(float(slot[0]), float(slot[1]))
	var s: float = float(slot[2])
	var wide: float = SLASH_BIG if _big == 1 else 1.0
	for i in n:
		var a: float = randf_range(-0.35, 0.35)
		var v: float = randf_range(34.0, 74.0) * (1.25 if _big == 1 else 1.0)
		var x: float = at.x + s * float(randi_range(1, 3)) * wide
		var y: float = at.y + float(randi_range(0, 2))
		var g: float = _ground_y + float(randi_range(-1, 1))
		_drops.append([x, g, maxf(0.0, g - y), s * v * cos(a) - _vel.x * 0.5, v * 0.25 * sin(a) - _vel.y * 0.5, randf_range(12.0, 62.0), i == 0])
	_live_drops += n


func _process(frame_delta: float) -> void:
	_acc += frame_delta
	if _acc < STEP:
		return
	var delta: float = _acc
	_acc = 0.0
	_clock += delta
	_since += delta
	var dead: bool = not is_instance_valid(_host) or _host.get("is_dead") == true
	if dead:
		_sources.clear()
	_vel_t += delta
	if _vel_t >= 0.12 and not dead:
		var sc: float = maxf(absf(global_scale.x), 0.01)
		_vel = (_host.global_position - _last_pos) / _vel_t / sc
		if _vel.length() > 400.0:
			_vel = Vector2.ZERO
		_last_pos = _host.global_position
		_vel_t = 0.0
	if not _sources.is_empty() and not _has_manual and _clock >= _next_auto:
		_next_auto += _auto_tick
		if _next_auto < _clock:
			_next_auto = _clock + _auto_tick
		_refresh_level()
		if not _sources.is_empty():
			_pulse()
	elif _clock >= _until_max:
		_sources.clear()
	if _sources.is_empty():
		if _closing < 0.0:
			_closing = CLOSE_TIME
		_closing -= delta
		if _closing <= 0.0 and _drops.is_empty() and _splashes.is_empty():
			queue_free()
			return
	var moving: bool = not (_drops.is_empty() and _splashes.is_empty())
	if moving:
		_advance(minf(delta, 0.1))
	var moved: bool = _track()
	var st: int = _visual_state()
	if moved or moving or st != _last_state:
		_last_state = st
		queue_redraw()


func _visual_state() -> int:
	var slash: int = mini(int(_since / SLASH_FRAME), SLASH_FRAMES) if _slash else SLASH_FRAMES
	return slash + 8 * _heat_state() + 32 * mini(int(_since * 16.0), 8) + 512 * _level + (4096 * int(maxf(_closing, 0.0) * 30.0) if _closing >= 0.0 else 0)


func _heat_state() -> int:
	var hot: float = 1.0 - _since / HOT_TIME
	return 0 if hot > 0.5 else (1 if hot > 0.15 else 2)


func _advance(dt: float) -> void:
	for i in range(_splashes.size() - 1, -1, -1):
		_splashes[i][2] += dt
		if float(_splashes[i][2]) >= SPLASH_TIME:
			_splashes.remove_at(i)
	for i in range(_drops.size() - 1, -1, -1):
		var d: Array = _drops[i]
		d[0] += d[3] * dt
		d[1] += d[4] * dt
		d[5] -= GRAVITY * dt
		d[2] += d[5] * dt
		if float(d[2]) <= 0.0:
			if bool(d[6]):
				_splashes.append([roundf(d[0]), roundf(d[1]), 0.0])
			_drops.remove_at(i)
			_live_drops = maxi(0, _live_drops - 1)


func _track() -> bool:
	if _spr == null or not is_instance_valid(_spr):
		return false
	var changed: bool = false
	if _spr.texture != _tex:
		_tex = _spr.texture
		var cols: int = maxi(_spr.hframes, 1)
		var raw: PackedByteArray = _rows_for(_tex, int(_tex.get_width() / float(cols)) if _tex != null else 0)
		if not raw.is_empty():
			_raw = raw
			_big = raw[0]
		changed = true
	if _raw.is_empty():
		return changed
	var i: int = clampi(_spr.frame, 0, (_raw.size() - 1) / Anchors.STRIDE - 1)
	if i != _idx:
		_idx = i
		changed = true
	_ground_y = -_spr.position.y / maxf(absf(_spr.scale.y), 0.01)
	return changed


func _anchor() -> Vector2:
	if _raw.is_empty() or _idx < 0 or _spr == null or not is_instance_valid(_spr):
		return _fallback
	var o: int = 1 + _idx * Anchors.STRIDE
	var cell := Vector2(_tex.get_width() / float(maxi(_spr.hframes, 1)), _tex.get_height() / float(maxi(_spr.vframes, 1))) if _tex != null else Vector2.ZERO
	var x: float = float(_raw[o])
	if _spr.flip_h:
		x = cell.x - 1.0 - x
	var p := Vector2(x, float(_raw[o + 1])) + _spr.offset
	return (p - cell * 0.5 if _spr.centered else p).round()


func _span(i: int) -> int:
	if _raw.is_empty() or _idx < 0:
		return 0x33
	var v: int = _raw[1 + _idx * Anchors.STRIDE + 2 + i]
	if v != 0xFF and _spr.flip_h:
		return ((v & 15) << 4) | (v >> 4)
	return v


func _run_len(i: int) -> int:
	if _raw.is_empty() or _idx < 0:
		return 3
	var v: int = _raw[1 + _idx * Anchors.STRIDE + 5]
	return v >> 4 if i == 0 else v & 15


func _px(x: float, y: float, c: int) -> void:
	draw_texture_rect_region(_ink, Rect2(x, y, 1.0, 1.0), Rect2(SWATCH_X + c * 3 + 1, 1, 1, 1))


func _draw() -> void:
	if _ink == null:
		return
	var a: Vector2 = _anchor()
	var alpha: float = 1.0 if _closing < 0.0 else clampf(_closing / CLOSE_TIME, 0.0, 1.0)
	var gone: bool = not is_instance_valid(_host) or _host.get("is_dead") == true
	if not gone and alpha > 0.0:
		_draw_cuts(a, Color(1.0, 1.0, 1.0, alpha))
	for d: Array in _drops:
		var x: float = roundf(d[0])
		var y: float = roundf(float(d[1]) - float(d[2]))
		var v := Vector2(float(d[3]), -float(d[5]))
		var sp: float = v.length()
		var tx: float = -signf(roundf(v.x / sp * 1.2)) if sp > 30.0 else 0.0
		var ty: float = -signf(roundf(v.y / sp * 1.2)) if sp > 20.0 else 0.0
		if bool(d[6]):
			_px(x, y - 1.0, C_LIP)
			_px(x + 1.0, y - 1.0, C_BODY)
			_px(x, y, C_BODY)
			_px(x + 1.0, y, C_DARK)
			if tx != 0.0 or ty != 0.0:
				_px(x + tx, y + ty - (0.0 if ty > 0.0 else 1.0), C_BODY)
		else:
			_px(x, y, C_LIP)
			if tx != 0.0 or ty != 0.0:
				_px(x + tx, y + ty, C_BODY)
	for s: Array in _splashes:
		if float(s[2]) < 0.07:
			_px(s[0] - 1.0, s[1] - 1.0, C_LIP)
			_px(s[0] + 2.0, s[1] - 1.0, C_LIP)
		else:
			_px(s[0] - 2.0, s[1] - 2.0, C_BODY)
			_px(s[0] + 3.0, s[1] - 2.0, C_BODY)
			_px(s[0], s[1] - 2.0, C_LIP)
	if _slash and not gone:
		var f: int = int(_since / SLASH_FRAME)
		if f < SLASH_FRAMES:
			var slot: Array = SLOTS[_big][_cut]
			var i: int = _big * 8 + f * 2 + (0 if int(slot[2]) > 0 else 1)
			var src := Rect2(Vector2((i % SLASH_PER_ROW) * SLASH_CELL.x, CUT_CELL.y + int(i / SLASH_PER_ROW) * SLASH_CELL.y), SLASH_CELL)
			draw_texture_rect_region(_ink, Rect2(a + Vector2(slot[0], slot[1]) - Vector2(SLASH_MID), SLASH_CELL), src)


func _draw_cuts(a: Vector2, tint: Color) -> void:
	for i in _level:
		var sp: int = _span(i)
		if sp == 0xFF:
			continue
		var slot: Array = SLOTS[_big][i]
		var active: bool = i == _cut
		var state: int = _heat_state() if active else 2
		var left: int = sp >> 4
		var w: int = left + (sp & 15) + 1
		var cell: int = _big * 6 + state * 2 + (0 if int(slot[2]) > 0 else 1)
		var src := Rect2(cell * CUT_CELL.x + CUT_MID.x - left, 0, w, CUT_CELL.y)
		var at: Vector2 = a + Vector2(slot[0], slot[1])
		draw_texture_rect_region(_ink, Rect2(at.x - left, at.y - CUT_MID.y, w, CUT_CELL.y), src, tint)
		if i < 2:
			var full: int = _run_len(i)
			if i == 0 and _level > 1:
				full = mini(full, RUN_GAP[_big])
			var n: int = mini(full, 1 + int(_since * 16.0)) if active else mini(full, 4 if _big == 0 else 6)
			if n > 0:
				var off: Array = RUNS[_big][i]
				var p: Vector2 = at + Vector2(off[0], off[1])
				if n > 1:
					draw_texture_rect_region(_ink, Rect2(p.x, p.y, 1.0, n - 1), Rect2(SWATCH_X + C_BODY * 3 + 1, 1, 1, 1), tint)
				draw_texture_rect_region(_ink, Rect2(p.x, p.y + n - 1, 1.0, 1.0), Rect2(SWATCH_X + C_LIP * 3 + 1, 1, 1, 1), tint)


static func _rows_for(tex: Texture2D, cell: int) -> PackedByteArray:
	if tex == null or tex.resource_path == "":
		return PackedByteArray()
	var key: String = "%s|%d" % [tex.resource_path, cell]
	if not _rows.has(key):
		var s: String = str(Anchors.ROWS.get(key, ""))
		_rows[key] = Marshalls.base64_to_raw(s) if s != "" else PackedByteArray()
	return _rows[key]


static func ramp(c: Color) -> Array[Color]:
	if c.r > 0.995 and c.g > 0.995 and c.b > 0.995:
		return [Color8(66, 8, 15), Color8(108, 12, 24), Color8(158, 20, 33), Color8(206, 48, 54), Color8(246, 138, 118), Color8(255, 232, 218)]
	var out: Array[Color] = []
	for k: float in [0.34, 0.58, 0.8]:
		out.append(Color(c.r * k, c.g * k, c.b * k))
	for k: float in [0.2, 0.6, 0.88]:
		out.append(Color(c.r, c.g, c.b).lerp(Color.WHITE, k))
	return out


static func _atlas_for(c: Color) -> Texture2D:
	var key: int = c.to_rgba32()
	if _atlas.has(key):
		return _atlas[key]
	var pal: Array[Color] = ramp(c)
	var img := Image.create_empty(SLASH_CELL.x * SLASH_PER_ROW, CUT_CELL.y + SLASH_CELL.y * 2, false, Image.FORMAT_RGBA8)
	for i in pal.size():
		img.fill_rect(Rect2i(SWATCH_X + i * 3, 0, 3, 3), pal[i])
	for big in 2:
		for s in 2:
			var sgn: int = 1 if s == 0 else -1
			for state in 3:
				_paint_cut(img, Vector2i((big * 6 + state * 2 + s) * CUT_CELL.x, 0) + CUT_MID, big, state, sgn, pal)
			for f in SLASH_FRAMES:
				var i: int = big * 8 + f * 2 + s
				_paint_slash(img, Vector2i((i % SLASH_PER_ROW) * SLASH_CELL.x, CUT_CELL.y + int(i / SLASH_PER_ROW) * SLASH_CELL.y) + SLASH_MID, big, f, sgn, pal)
	_atlas[key] = ImageTexture.create_from_image(img)
	return _atlas[key]


static func _paint_cut(img: Image, o: Vector2i, big: int, state: int, sgn: int, pal: Array[Color]) -> void:
	var dy: Array[int] = CUT_BIG if big == 1 else CUT_SMALL
	var half: int = int(dy.size() / 2)
	var core: int = 3 if big == 1 else 1
	for k in dy.size():
		var dx: int = k - half
		var ad: int = absi(dx)
		var p := o + Vector2i(sgn * dx, dy[k])
		var tip: bool = ad == half
		if state == 0 and not tip:
			img.set_pixelv(p + Vector2i(0, -1), pal[C_DARK])
		if not tip or state < 2:
			var c: int = (C_HI if ad <= core else C_LIP) if state == 0 else (C_LIP if ad <= core else C_BODY)
			img.set_pixelv(p, pal[c])
		if not tip:
			img.set_pixelv(p + Vector2i(0, 1), pal[C_BODY if state == 0 or (big == 1 and ad <= core) else C_RIM])
			if big == 1 and ad <= core:
				img.set_pixelv(p + Vector2i(0, 2), pal[C_RIM])


static func _paint_slash(img: Image, o: Vector2i, big: int, f: int, sgn: int, pal: Array[Color]) -> void:
	var size: float = SLASH_BIG if big == 1 else 1.0
	var q: float = SLASH_SPAN[f][0]
	while q <= float(SLASH_SPAN[f][1]):
		var k: float = -(q * q) / 34.0 + 1.0
		var p := o + Vector2i(roundi(float(sgn) * (q * 0.84 - k * 0.54) * size), roundi((q * 0.54 + k * 0.84) * size))
		var aq: float = absf(q)
		if f == 1 and aq < 7.0:
			_soft(img, p + Vector2i(0, -1), pal[C_LIP])
		img.set_pixelv(p, pal[C_FLASH if f < 2 else (C_HI if f == 2 else C_LIP)])
		if (f == 1 and aq < 5.0) or (f == 0 and q > -5.0 and q < 1.0):
			_soft(img, p + Vector2i(0, 1), pal[C_HI if f == 1 else C_FLASH])
			if big == 1 and f == 1 and aq < 3.5:
				_soft(img, p + Vector2i(0, 2), pal[C_LIP])
		q += 0.25


static func _soft(img: Image, p: Vector2i, c: Color) -> void:
	if img.get_pixelv(p).a < 0.5:
		img.set_pixelv(p, c)
