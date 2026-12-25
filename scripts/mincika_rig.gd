extends Node2D


const M := preload("res://scripts/mincika_math.gd")
const Sound := preload("res://scripts/mincika_sound.gd")
const SapTex: Texture2D = preload("res://assets/weapons/mincika/sap.png")
const FullTex: Texture2D = preload("res://assets/weapons/mincika/mincika.png")

const META_BACK_TEX := &"back_tex"
const META_RIG := &"mincika_rig"
const CELL := 0.575
const PX := 0.86
const CAP_DIR := Vector2(-0.70710678, -0.70710678)
const VP_MIN := 128
const VP_MAX := 512
const COL_EDGE := Color8(150, 96, 48)
const COL_MID := Color8(232, 198, 138)
const COL_CORE := Color8(255, 249, 230)
const LAYER_W := [1.0, 0.62, 0.26]
const IDLE_SPIN := 14.0
const IDLE_Q := 0.36
const LIFE_IDLE := 0.075
const LIFE_ATTACK := 0.125
const CHAIN_DARK := Color8(16, 14, 18)
const CHAIN_STEEL := Color8(157, 190, 205)
const CHAIN_LINK := Color8(52, 62, 74)

var icon: Node2D = null
var body: Node2D = null
var rest: Vector2 = Vector2.ZERO
var external: Callable = Callable()
var trail_alpha: float = 1.0
var spin: float = 1.0
var snd: Sound = null

var _front: Node2D = null
var _vp: SubViewport = null
var _pen: Node2D = null
var _spr: Sprite2D = null
var _back: Node2D = null
var _h: Vector2 = Vector2.INF
var _rel: Vector2 = Vector2.ZERO
var _a1: float = -PI * 0.5
var _th: float = 0.0
var _q: float = IDLE_Q
var _chain: float = M.CHAIN
var _tilt: float = 0.0
var _lag: float = 0.0
var _energy: float = 0.0
var _t: float = 0.0
var _keys: Array = []
var _kt: float = 0.0
var _speed: float = 1.0
var _hold: float = 0.0
var _stop: float = 0.0
var _from: Array = []
var _vel: Vector2 = Vector2.ZERO
var _prev_p: Vector2 = Vector2.INF
var _was_ext: bool = false
var _hist: Array = []


static func attach(host: Node2D, weapon_icon: Node2D, owner_node: Node2D, rest_local: Vector2, external_cb: Callable, trail_a: float = 1.0) -> Node2D:
	if host == null or weapon_icon == null or owner_node == null:
		return null
	var r: Node2D = (load("res://scripts/mincika_rig.gd") as GDScript).new()
	r.name = "MincikaRig"
	r.set("icon", weapon_icon)
	r.set("body", owner_node)
	r.set("rest", rest_local)
	r.set("external", external_cb)
	r.set("trail_alpha", trail_a)
	weapon_icon.set_meta(META_RIG, r)
	weapon_icon.set_meta(META_BACK_TEX, FullTex)
	host.add_child(r)
	host.move_child(r, 0)
	return r


static func of(weapon_icon: Node) -> Node2D:
	var v: Variant = weapon_icon.get_meta(META_RIG, null) if weapon_icon != null and is_instance_valid(weapon_icon) else null
	return v as Node2D if v != null and is_instance_valid(v) else null


func _ready() -> void:
	process_priority = 60
	_vp = SubViewport.new()
	_vp.transparent_bg = true
	_vp.disable_3d = true
	_vp.size = Vector2i(VP_MIN, VP_MIN)
	_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_vp)
	_pen = Node2D.new()
	_vp.add_child(_pen)
	_pen.draw.connect(_draw_trail)
	_spr = Sprite2D.new()
	_spr.texture = _vp.get_texture()
	_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_spr.scale = Vector2.ONE * CELL
	add_child(_spr)
	_back = Node2D.new()
	_back.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_back)
	_back.draw.connect(_draw_solid.bind(_back, true))
	_front = Node2D.new()
	_front.name = "MincikaFront"
	_front.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	get_parent().add_child.call_deferred(_front)
	_front.draw.connect(_draw_solid.bind(_front, false))
	_th = randf() * TAU


func _exit_tree() -> void:
	if _front != null and is_instance_valid(_front) and is_queued_for_deletion():
		_front.queue_free()


func add_sound(is_remote: bool, idle_cb: Callable, rim_cb: Callable) -> void:
	snd = Sound.new()
	snd.name = "MincikaSound"
	snd.remote = is_remote
	snd.idle_level = idle_cb
	snd.rim = rim_cb
	add_child(snd)


func attacking() -> bool:
	return not _keys.is_empty()


func is_external() -> bool:
	return external.is_valid() and bool(external.call())


func play(plan: Dictionary, speed: float, hold: float) -> void:
	if is_external():
		if snd != null:
			snd.begin_free(plan["hits"], speed)
		return
	if _h == Vector2.INF:
		_h = _anchor()
	_keys = (plan["keys"] as Array).duplicate(true)
	_speed = maxf(0.01, speed)
	_hold = maxf(0.0, hold)
	_kt = 0.0
	_stop = 0.0
	_from = [0.0, _h, _a1, _th, _q, _chain]
	spin = float(plan["s"])
	var first: float = float(_keys[0][3])
	var un: float = _th + spin * fposmod((first - _th) * spin, TAU)
	if absf(un - _th) > PI * 1.6:
		un = _th + angle_difference(_th, first)
	var off: float = un - first
	var a_off: float = _a1 + angle_difference(_a1, float(_keys[0][2])) - float(_keys[0][2])
	for k: Array in _keys:
		k[3] = float(k[3]) + off
		k[2] = float(k[2]) + a_off
	if snd != null:
		snd.begin(_keys, _from, plan["hits"])
	_fit_view(float(plan["reach"]))


func cancel() -> void:
	if _keys.is_empty():
		return
	_keys = []
	_hold = 0.0
	_rel = _h - _anchor() if _h != Vector2.INF else Vector2.ZERO


func impact(big: bool, window: int = 0) -> void:
	if snd != null:
		snd.hit(window, big)
	if attacking():
		_stop = maxf(_stop, 0.055 if big else 0.03)


func hand_position() -> Vector2:
	return _h


func tail_position() -> Vector2:
	return _tail()


func _fit_view(reach: float) -> void:
	var want: int = clampi(int(ceilf((reach + 12.0) / CELL)) * 2, VP_MIN, VP_MAX)
	want += want % 2
	if want > _vp.size.x:
		_vp.size = Vector2i(want, want)


func _anchor() -> Vector2:
	var host: Node2D = get_parent() as Node2D
	return host.global_transform * rest if host != null else global_position


func _process(delta: float) -> void:
	if not is_instance_valid(icon) or not is_instance_valid(body):
		return
	var host: Node2D = get_parent() as Node2D
	if host == null:
		return
	var hx: Transform2D = host.global_transform
	var shown: bool = icon.visible and host.is_visible_in_tree() and (attacking() or host.modulate.a > 0.01) and absf(hx.determinant()) > 0.000001
	visible = shown
	if _front != null:
		_front.visible = shown
	if not shown:
		if snd != null:
			snd.silence()
		if _keys.is_empty():
			_h = Vector2.INF
			_hist.clear()
		else:
			cancel()
		return
	var ext: bool = is_external()
	var bp: Vector2 = body.global_position
	if _prev_p == Vector2.INF or bp.distance_to(_prev_p) > 200.0:
		_vel = Vector2.ZERO
		_h = Vector2.INF if not attacking() else _h
	elif delta > 0.0:
		_vel = _vel.lerp((bp - _prev_p) / delta, 0.2)
	_prev_p = bp
	var inv: Transform2D = hx.affine_inverse()
	if ext:
		if not _was_ext:
			_keys = []
			_hist.clear()
	elif _was_ext:
		_rel = Vector2.ZERO
		_hist.clear()
	_was_ext = ext
	if ext:
		_a1 = icon.global_transform.basis_xform(CAP_DIR).angle()
		_h = icon.global_position
	var anchor: Vector2 = _anchor()
	if _h == Vector2.INF:
		_rel = Vector2.ZERO
		_h = anchor
		_hist.clear()
	var n: int = clampi(ceili(delta * (300.0 if attacking() else 200.0)), 1, 12)
	for i in n:
		_sub(delta / float(n), anchor, ext)
	if snd != null:
		_sync_sound(delta, ext)
	transform = inv
	if _front != null:
		_front.transform = inv
	if not ext:
		icon.position = inv * _h
		icon.rotation = _a1 - CAP_DIR.angle() - hx.get_rotation()
		if icon.get("flip_h") == true:
			icon.set("flip_h", false)
	var z: int = 1 if attacking() and not ext else 0
	for c: Node in host.get_children():
		if c is Node2D and (c as Node2D).z_index != z and (c == self or c == icon or c == _front or c.name == &"SpiritHand"):
			(c as Node2D).z_index = z
	var at: Vector2 = (_h / CELL).round() * CELL
	_spr.position = at
	_spr.modulate.a = lerpf(0.42, 0.92, _energy) * trail_alpha
	_pen.transform = Transform2D(0.0, Vector2.ONE / CELL, 0.0, Vector2(_vp.size) * 0.5 - at / CELL)
	_pen.queue_redraw()
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	_back.queue_redraw()
	if _front != null:
		_front.queue_redraw()


func _sync_sound(delta: float, ext: bool) -> void:
	snd.position = _h
	if ext:
		snd.free_step(delta)
		return
	if attacking():
		snd.attack_step(_kt, _speed, maxf(0.0, _stop) * 0.88)
		if _kt < float(_keys[-1][0]):
			return
	else:
		snd.silence()
	snd.idle_step(_th, spin, IDLE_SPIN)


func _ease(u: float, e: String) -> float:
	return 1.0 - pow(1.0 - u, 2.4) if e == "out" else u


func _sub(dt: float, anchor: Vector2, ext: bool) -> void:
	_t += dt
	var th0: float = _th
	if attacking() and not ext:
		_energy = move_toward(_energy, 1.0, dt * 14.0)
		var k: float = 1.0
		if _stop > 0.0:
			_stop -= dt
			k = 0.12
		_kt += dt * _speed * k
		_pose_keys(anchor)
	else:
		_energy = move_toward(_energy, 0.0, dt * 5.0)
		if not ext:
			_rel = _rel.lerp(Vector2(cos(_th), sin(_th) * 0.4) * -1.3, 1.0 - exp(-dt * 9.0))
			_h = anchor + _rel
			_a1 += angle_difference(_a1, -PI * 0.5 + clampf(_vel.x / 400.0, -0.3, 0.3)) * (1.0 - exp(-dt * 9.0))
		_chain = lerpf(_chain, M.CHAIN, 1.0 - exp(-dt * 10.0))
		_q = lerpf(_q, 0.8 if ext else IDLE_Q, 1.0 - exp(-dt * 8.0))
		_th += spin * dt * IDLE_SPIN
	_tilt = lerpf(_tilt, clampf(_vel.x / 500.0, -0.25, 0.25) if not attacking() and not ext else 0.0, 1.0 - exp(-dt * 8.0))
	var w: float = (_th - th0) / maxf(dt, 0.0001)
	_lag = lerpf(_lag, clampf(w * 0.018, -0.6, 0.6), 1.0 - exp(-dt * 22.0))
	_hist.append([_t, _p2(), _tail(), absf(w), _h])
	while _hist.size() > 2 and _t - float(_hist[1][0]) > LIFE_ATTACK:
		_hist.pop_front()


func _pose_keys(anchor: Vector2) -> void:
	var i: int = 0
	while i < _keys.size() and _kt >= float(_keys[i][0]):
		i += 1
	if i >= _keys.size():
		var e: Array = _keys[-1]
		_apply(e, e, 1.0)
		if (_kt - float(e[0])) / _speed < _hold:
			_th += spin * (_kt - float(e[0])) * IDLE_SPIN / _speed
			return
		_th += spin * _hold * IDLE_SPIN
		_keys = []
		_rel = _h - anchor
		return
	var b: Array = _keys[i]
	var p: Array = _from if i == 0 else _keys[i - 1]
	_apply(p, b, _ease((_kt - float(p[0])) / maxf(0.0001, float(b[0]) - float(p[0])), str(b[6])))


func _apply(p: Array, b: Array, u: float) -> void:
	_h = (p[1] as Vector2).lerp(b[1], u)
	_a1 = lerpf(float(p[2]), float(b[2]), u)
	_th = lerpf(float(p[3]), float(b[3]), u)
	_q = lerpf(float(p[4]), float(b[4]), u)
	_chain = lerpf(float(p[5]), float(b[5]), u)


func _proj(a: float, r: float) -> Vector2:
	return Vector2(cos(a) * r, sin(a) * r * _q).rotated(_tilt)


func _p1() -> Vector2:
	return _h + Vector2.from_angle(_a1) * M.CAP


func _p2() -> Vector2:
	return _p1() + _proj(_th, _chain)


func _tail() -> Vector2:
	return _p2() + _proj(_th - _lag, M.STICK)


func _draw_trail() -> void:
	var n: int = _hist.size()
	if n < 2:
		return
	var life: float = lerpf(LIFE_IDLE, LIFE_ATTACK, _energy)
	var outer := PackedVector2Array()
	var inner := PackedVector2Array()
	var fade := PackedFloat32Array()
	for i in n:
		var a: Array = _hist[i]
		var f: float = 1.0 - (_t - float(a[0])) / life
		if f <= 0.0 or float(a[3]) < 5.0:
			continue
		var m: Vector2 = (_h - (a[4] as Vector2)) * (1.0 - _energy)
		outer.append((a[2] as Vector2) + m)
		inner.append((a[1] as Vector2) + m)
		fade.append(pow(f, 0.8))
	var c: int = outer.size()
	if c < 2:
		return
	var idx := PackedInt32Array()
	for i in c - 1:
		idx.append_array(PackedInt32Array([i * 2, i * 2 + 1, i * 2 + 2, i * 2 + 1, i * 2 + 3, i * 2 + 2]))
	for l in 3:
		var pts := PackedVector2Array()
		for i in c:
			pts.append(outer[i])
			pts.append(outer[i].lerp(inner[i], fade[i] * float(LAYER_W[l]) * 0.8))
		RenderingServer.canvas_item_add_triangle_array(_pen.get_canvas_item(), idx, pts, PackedColorArray([[COL_EDGE, COL_MID, COL_CORE][l]]))


func _draw_solid(n: Node2D, back: bool) -> void:
	if (sin(_th) < 0.0 and _q < 0.9) != back or _h == Vector2.INF:
		return
	var a: Vector2 = _p1()
	var b: Vector2 = _p2()
	var ctl: Vector2 = (a + b) * 0.5 + (b - a).orthogonal() * _lag * 0.45
	var cnt: int = clampi(int(a.distance_to(b) / 1.75), 3, 80)
	for i in cnt + 1:
		var u: float = float(i) / float(cnt)
		var g: Vector2 = (ctl - a).lerp(b - ctl, u)
		n.draw_set_transform(a.lerp(ctl, u).lerp(ctl.lerp(b, u), u), g.angle(), Vector2.ONE)
		if i % 2 == 0:
			n.draw_rect(Rect2(-1.25, -1.05, 2.5, 2.1), CHAIN_DARK)
			n.draw_rect(Rect2(-0.6, -0.4, 1.2, 0.8), CHAIN_STEEL)
		else:
			n.draw_rect(Rect2(-1.1, -0.55, 2.2, 1.1), CHAIN_LINK)
	var v: Vector2 = _tail() - b
	n.draw_set_transform_matrix(Transform2D(v.angle(), b) * Transform2D(Vector2(maxf(0.3, v.length() / M.STICK), 0.0), Vector2.DOWN, Vector2.ZERO)
		* Transform2D(-PI * 0.25, Vector2.ZERO) * Transform2D(Vector2(PX, 0.0), Vector2(0.0, PX), Vector2(-1.5, -2.5) * PX))
	n.draw_texture(SapTex, Vector2.ZERO)
	n.draw_set_transform_matrix(Transform2D.IDENTITY)
