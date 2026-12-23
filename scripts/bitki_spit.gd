extends Node2D


const EnemyTime := preload("res://scripts/enemy_time.gd")
const TEXEL := 1.212
const AbilitiesScript := preload("res://scripts/enemy_abilities.gd")
const COL_SHADOW := Color8(46, 117, 58)
const COL_MID := Color8(78, 177, 52)
const COL_LIGHT := Color8(155, 217, 46)
const COL_HI := Color8(233, 249, 147)
const TINT_COL := Color(0.78, 1.45, 0.62)
const APEX_PUSH := 6.0
const HIT_TIME := 0.1
const HIT_MARGIN := 8.0
const SPREAD_TIME := 0.24
const SHRINK_FROM := 0.42
const SHRINK_TIME := 0.4
const CLOUD_ALPHA := 0.74
const PUFFS := 13
const DROPS := 8
const DROP_LIFE := 0.32
const BLINK_TIME := 0.2
const TINT_BLINK_TIME := 0.18
const AIR_Z := 11

var data: Dictionary = {}
var authoritative: bool = false
var source: Node2D = null
var damage: float = 0.0

var _dir: Vector2 = Vector2.DOWN
var _warn: float = 0.6
var _range: float = 96.0
var _half: float = 0.45
var _mouth: Vector2 = Vector2.ZERO
var _apex: Vector2 = Vector2.ZERO
var _t: float = 0.0
var _burst: float = -1.0
var _hit_done: bool = false
var _puffs: Array = []
var _drops: Array = []
var _air: Node2D = null
var _tinted: CanvasItem = null
var _owner_ref: Node2D = null
var _rows: Array = []
var _row0: int = 0
var _apex_fx: Vector2 = Vector2.ZERO
var _kind: String = "bitki_spit"
var _puff_n: int = PUFFS
var _puff_k: float = 1.0
var _hit_t: float = HIT_TIME
var _glow: bool = true


func _ready() -> void:
	_dir = Vector2(data.get("dir", Vector2.DOWN))
	_dir = _dir.normalized() if _dir.length() > 0.01 else Vector2.DOWN
	_warn = float(data.get("warn", 0.6))
	_range = float(data.get("range", 96.0))
	_half = float(data.get("half", deg_to_rad(26.0)))
	_mouth = Vector2(data.get("mouth", Vector2.ZERO))
	_kind = str(data.get("kind", "bitki_spit"))
	_puff_n = maxi(2, int(data.get("puffs", PUFFS)))
	_puff_k = float(data.get("puff_scale", 1.0))
	_hit_t = float(data.get("hit_t", HIT_TIME))
	_glow = bool(data.get("glow", true))
	_apex = Vector2(0.0, float(data.get("feet", 0.0))) + _dir * APEX_PUSH
	z_index = 0
	_air = Node2D.new()
	_air.z_index = AIR_Z
	add_child(_air)
	_air.draw.connect(_draw_air)
	_build_cone()
	EnemyTime.wait(get_tree(), _warn + SHRINK_FROM + SHRINK_TIME + 0.4).timeout.connect(func() -> void:
		if is_instance_valid(self):
			queue_free())
	if _warn <= 0.0:
		_start_burst()


func _exit_tree() -> void:
	_clear_tint()


static func in_cone(rel: Vector2, dir: Vector2, rng: float, half: float, margin: float) -> bool:
	var d: float = rel.length()
	if d < 1.0:
		return true
	if d > rng + margin:
		return false
	return acos(clampf(rel.dot(dir) / d, -1.0, 1.0)) <= half + atan(margin / d)


func _owner_node() -> Node2D:
	if is_instance_valid(source):
		return source
	if is_instance_valid(_owner_ref):
		return _owner_ref
	var id: int = int(data.get("src", 0))
	if id > 0 and not authoritative:
		_owner_ref = NetworkManager.find_enemy_by_net_id(id) as Node2D
	return _owner_ref if is_instance_valid(_owner_ref) else null


func _owner_gone() -> bool:
	if is_instance_valid(source):
		return source.get("is_dead") == true
	if authoritative:
		return true
	var id: int = int(data.get("src", 0))
	if id > 0:
		var c: Variant = NetworkManager.find_enemy_by_net_id(id)
		return c == null or not is_instance_valid(c) or (c as Node).get("is_dead") == true
	return false


func _process(delta: float) -> void:
	delta = EnemyTime.dt(delta)
	_t += delta
	if _burst < 0.0:
		if AbilitiesScript.caster_disabled(source, data) or _owner_gone():
			queue_free()
			return
		_update_tint()
		if _t >= _warn:
			_start_burst()
		queue_redraw()
		_air.queue_redraw()
		return
	_burst += delta
	if authoritative and not _hit_done and _burst >= _hit_t:
		_hit_done = true
		_apply_hit()
	_air.queue_redraw()


func _start_burst() -> void:
	_burst = 0.0
	_clear_tint()
	for i in range(_puff_n):
		var f: float = float(i) / float(_puff_n - 1)
		var a: float = randf_range(-1.0, 1.0) * _half * 0.78
		var d: float = 12.0 + f * (_range - 18.0) + randf() * 6.0
		var end: Vector2 = _apex + _dir.rotated(a) * d + Vector2(0.0, -6.0)
		_puffs.append([end, (5.0 + f * 7.0 + randf() * 2.0) * _puff_k, f * 0.09])
	for i in range(DROPS):
		_drops.append(_dir.rotated(randf_range(-1.0, 1.0) * _half) * randf_range(150.0, 240.0) * _puff_k)
	queue_redraw()


func _apply_hit() -> void:
	var origin: Vector2 = global_position + _dir * APEX_PUSH
	for p in AbilitiesScript.damageable_players(get_tree()):
		if in_cone((p as Node2D).global_position - origin, _dir, _range, _half, HIT_MARGIN):
			AbilitiesScript.deal_special_damage(p, damage, source, _kind)


func _owner_sprite() -> CanvasItem:
	var o: Node2D = _owner_node()
	if o == null:
		return null
	var spr: Variant = o.get("frame_sprite")
	if spr == null or not is_instance_valid(spr):
		spr = o.get("anim_sprite")
	return spr as CanvasItem if spr != null and is_instance_valid(spr) else null


func _update_tint() -> void:
	var prog: float = clampf(_t / maxf(_warn, 0.01), 0.0, 1.0)
	var s: float = 0.2 + 0.5 * prog
	if _warn - _t < TINT_BLINK_TIME:
		s = 1.0 if int(_t * 18.0) % 2 == 1 else 0.3
	var spr: CanvasItem = _owner_sprite()
	if spr == null:
		return
	_tinted = spr
	var c: Color = Color(1.0, 1.0, 1.0).lerp(TINT_COL, s)
	c.a = spr.self_modulate.a
	spr.self_modulate = c


func _clear_tint() -> void:
	if _tinted != null and is_instance_valid(_tinted):
		_tinted.self_modulate = Color(1.0, 1.0, 1.0, _tinted.self_modulate.a)
	_tinted = null


static func _cells(lo: float, hi: float) -> Vector2i:
	return Vector2i(ceili(lo - 0.5), floori(hi - 0.5))


static func _rs_add(out: Array, r: Vector2i) -> void:
	if r.x <= r.y:
		out.append(r)


static func _rs_sub(a: Array, b: Array) -> Array:
	var out: Array = []
	for ra: Vector2i in a:
		var parts: Array = [ra]
		for rb: Vector2i in b:
			var next: Array = []
			for p: Vector2i in parts:
				if rb.y < p.x or rb.x > p.y:
					next.append(p)
					continue
				_rs_add(next, Vector2i(p.x, rb.x - 1))
				_rs_add(next, Vector2i(rb.y + 1, p.y))
			parts = next
		out.append_array(parts)
	return out


static func _rs_inter(a: Array, b: Array) -> Array:
	var out: Array = []
	for ra: Vector2i in a:
		for rb: Vector2i in b:
			_rs_add(out, Vector2i(maxi(ra.x, rb.x), mini(ra.y, rb.y)))
	return out


static func _rs_merge(list: Array) -> Array:
	list.sort_custom(func(p: Vector2i, q: Vector2i) -> bool: return p.x < q.x)
	var out: Array = []
	for r: Vector2i in list:
		if not out.is_empty():
			var last: Vector2i = out[-1]
			if r.x <= last.y + 1:
				out[-1] = Vector2i(last.x, maxi(last.y, r.y))
				continue
		out.append(r)
	return out


func _cone_span(yc: float, r: float) -> Array:
	var dy: float = yc - _apex_fx.y
	if absf(dy) > r:
		return []
	var w: float = sqrt(r * r - dy * dy)
	var lo: float = -w
	var hi: float = w
	var e1: Vector2 = _dir.rotated(_half)
	var e2: Vector2 = _dir.rotated(-_half)
	if e2.y > 0.0001:
		hi = minf(hi, e2.x * dy / e2.y)
	elif e2.y < -0.0001:
		lo = maxf(lo, e2.x * dy / e2.y)
	elif e2.x * dy < 0.0:
		return []
	if e1.y > 0.0001:
		lo = maxf(lo, dy * e1.x / e1.y)
	elif e1.y < -0.0001:
		hi = minf(hi, dy * e1.x / e1.y)
	elif dy * e1.x > 0.0:
		return []
	var out: Array = []
	_rs_add(out, _cells(_apex_fx.x + lo, _apex_fx.x + hi))
	return out


func _disc_span(yc: float, center: Vector2, r: float) -> Array:
	var dy: float = yc - center.y
	if r <= 0.0 or absf(dy) > r:
		return []
	var w: float = sqrt(r * r - dy * dy)
	var out: Array = []
	_rs_add(out, _cells(center.x - w, center.x + w))
	return out


func _build_cone() -> void:
	_apex_fx = _apex / TEXEL
	var r: float = _range / TEXEL
	_row0 = floori(_apex_fx.y - r) - 1
	var n: int = ceili(_apex_fx.y + r) + 2 - _row0
	var spans: Array = []
	for k in range(-1, n + 1):
		spans.append(_cone_span(float(_row0 + k) + 0.5, r))
	_rows.clear()
	for k in range(n):
		var s: Array = spans[k + 1]
		if s.is_empty():
			_rows.append([[], []])
			continue
		var full: Vector2i = s[0]
		var edge: Array = _rs_sub(s, spans[k])
		edge.append_array(_rs_sub(s, spans[k + 2]))
		edge.append(Vector2i(full.x, full.x))
		edge.append(Vector2i(full.y, full.y))
		edge = _rs_merge(edge)
		_rows.append([edge, _rs_sub(s, edge)])


func _fill_rows(ci: CanvasItem, j: int, list: Array, col: Color) -> void:
	for r: Vector2i in list:
		ci.draw_rect(Rect2(float(r.x) * TEXEL, float(j) * TEXEL, float(r.y - r.x + 1) * TEXEL, TEXEL), col)


func _draw() -> void:
	if _burst >= 0.0:
		return
	var prog: float = clampf(_t / maxf(_warn, 0.01), 0.0, 1.0)
	var blink: float = 0.55 + 0.15 * sin(_t * 14.0)
	if _warn - _t < BLINK_TIME:
		blink = 1.0 if int(_t * 18.0) % 2 == 1 else 0.35
	var edge_col := Color(COL_HI, 0.55 * blink + 0.2)
	var front_col := Color(COL_HI, 0.6)
	var fill_col := Color(COL_LIGHT, 0.2)
	var f: float = _range / TEXEL * prog
	for k in range(_rows.size()):
		var j: int = _row0 + k
		var row: Array = _rows[k]
		_fill_rows(self, j, row[0], edge_col)
		var inner: Array = row[1]
		if inner.is_empty() or f <= 0.0:
			continue
		var yc: float = float(j) + 0.5
		var near: Array = _disc_span(yc, _apex_fx, f - 0.9)
		var far: Array = _disc_span(yc, _apex_fx, f + 0.9)
		_fill_rows(self, j, _rs_inter(inner, near), fill_col)
		_fill_rows(self, j, _rs_sub(_rs_inter(inner, far), near), front_col)


static func _union_rows(circles: Array, j0: int, n: int, off: float) -> Array:
	var rows: Array = []
	rows.resize(n)
	for k in range(n):
		rows[k] = []
	for c: Vector3 in circles:
		for j in range(maxi(j0, floori(c.y - c.z - off)), mini(j0 + n - 1, ceili(c.y + c.z - off)) + 1):
			var dy: float = float(j) + off - c.y
			if absf(dy) > c.z:
				continue
			var w: float = sqrt(c.z * c.z - dy * dy)
			_rs_add(rows[j - j0], _cells(c.x - w, c.x + w))
	for k in range(n):
		if (rows[k] as Array).size() > 1:
			rows[k] = _rs_merge(rows[k])
	return rows


func _draw_disc_pair(center: Vector2, r: float, outer: Color, inner: Color) -> void:
	for j in range(floori(center.y - r) - 1, ceili(center.y + r) + 2):
		var yc: float = float(j) + 0.5
		var o: Array = _disc_span(yc, center, r)
		if o.is_empty():
			continue
		var i: Array = _disc_span(yc, center, r * 0.5)
		_fill_rows(_air, j, _rs_sub(o, i), outer)
		_fill_rows(_air, j, i, inner)


func _draw_air() -> void:
	if _burst < 0.0:
		if not _glow or AbilitiesScript.bitki_row(_dir) == 1:
			return
		var prog: float = clampf(_t / maxf(_warn, 0.01), 0.0, 1.0)
		var r: float = 1.0 + 2.6 * prog + 0.5 * sin(_t * 30.0)
		_draw_disc_pair(_mouth / TEXEL, r, Color(COL_LIGHT, 0.75), Color(COL_HI, 0.95))
		return
	var circles: Array = []
	for q: Array in _puffs:
		var dl: float = float(q[2])
		if _burst < dl:
			continue
		var s: float = clampf((_burst - dl) / SPREAD_TIME, 0.0, 1.0)
		s = 1.0 - pow(1.0 - s, 3.0)
		var rr: float = float(q[1]) * (0.3 + 0.7 * s) * clampf(1.0 - (_burst - SHRINK_FROM - dl) / SHRINK_TIME, 0.0, 1.0)
		if rr < 0.7:
			continue
		var end_p: Vector2 = q[0]
		var c: Vector2 = _mouth.lerp(end_p, s) / TEXEL
		circles.append(Vector3(c.x, c.y, rr))
	if not circles.is_empty():
		var y0: float = INF
		var y1: float = -INF
		for c: Vector3 in circles:
			y0 = minf(y0, c.y - c.z)
			y1 = maxf(y1, c.y + c.z)
		var j0: int = floori(y0) - 3
		var n: int = ceili(y1) + 3 - j0 + 1
		var mid: Array = _union_rows(circles, j0, n, 0.5)
		var edge: Array = _union_rows(circles, j0, n, 0.0)
		for j in range(floori(y0) - 1, ceili(y1) + 1):
			var k: int = j - j0
			var u0: Array = mid[k]
			if u0.is_empty():
				continue
			var hi: Array = _rs_sub(u0, mid[k - 1])
			var rest: Array = _rs_sub(u0, hi)
			var light: Array = _rs_sub(rest, edge[k - 2])
			rest = _rs_sub(rest, light)
			var shadow: Array = _rs_sub(rest, edge[k + 3])
			rest = _rs_sub(rest, shadow)
			_fill_rows(_air, j, hi, Color(COL_HI, CLOUD_ALPHA))
			_fill_rows(_air, j, light, Color(COL_LIGHT, CLOUD_ALPHA))
			_fill_rows(_air, j, shadow, Color(COL_SHADOW, CLOUD_ALPHA))
			_fill_rows(_air, j, rest, Color(COL_MID, CLOUD_ALPHA))
	if _burst < DROP_LIFE:
		var a: float = 1.0 - _burst / DROP_LIFE
		var travel: float = _burst - _burst * _burst / (2.0 * 0.4)
		for v: Vector2 in _drops:
			var p: Vector2 = ((_mouth + v * travel) / TEXEL).floor()
			_air.draw_rect(Rect2(p * TEXEL, Vector2(TEXEL, TEXEL)), Color(COL_HI, a))
			_air.draw_rect(Rect2((p + Vector2(1, 0)) * TEXEL, Vector2(TEXEL, TEXEL)), Color(COL_LIGHT, a))
			_air.draw_rect(Rect2((p + Vector2(0, 1)) * TEXEL, Vector2(TEXEL, TEXEL)), Color(COL_LIGHT, a))
