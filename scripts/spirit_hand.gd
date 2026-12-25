extends Node2D


const WeaponFollowMath := preload("res://scripts/weapon_follow_math.gd")
const CiviToss := preload("res://scripts/ninja_civi_toss.gd")
const TrailShader: Shader = preload("res://shaders/spirit_hand_trail.gdshader")
const FistTex: Texture2D = preload("res://assets/fx/ruh_eli/yumruk.png")
const PalmTex: Texture2D = preload("res://assets/fx/ruh_eli/avuc.png")
const OpenTex: Texture2D = preload("res://assets/fx/ruh_eli/acik.png")
const HUE := {1: 30.0, 2: 115.0, 3: 195.0, 4: 255.0, 5: 285.0, 7: 45.0, 8: 165.0, 9: 18.0, 10: 55.0, 11: 275.0, 12: 85.0, 13: 352.0, 14: 310.0, 15: 140.0, 16: 330.0, 17: 28.0, 18: 178.0, 20: 4.0}
const SAT_MUL := 0.95
const SAT_BY_CID := {1: 1.05}
const FORM_CID := -2
const FORM_RAMP: Array[Color] = [Color(0.34, 0.11, 0.17), Color(0.62, 0.27, 0.32), Color(0.90, 0.66, 0.66)]
const FORM_RAMP_AT := [0.39, 0.69, 0.91]
const TRAIL_BASE := {&"deep": Color(0.247, 0.4, 0.706), &"mid": Color(0.525, 0.722, 0.933), &"core": Color(0.831, 0.925, 1.0)}

enum { STICK, GUN, RING, SHIELD, TRAY }
const GRIP := {
	"uzunkilic": [STICK, Vector2(5.0, 26.0), -45.0], "dagger": [STICK, Vector2(7.0, 25.0), -45.0], "arcane": [STICK, Vector2(8.5, 23.0), -50.0],
	"fire_staff": [STICK, Vector2(9.0, 23.0), -45.0], "buz_asasi": [STICK, Vector2(10.0, 20.0), -45.0], "gokkusagi": [STICK, Vector2(13.0, 21.0), -50.0],
	"tuftuf": [STICK, Vector2(9.0, 23.0), -45.0], "topuz": [STICK, Vector2(9.0, 22.0), -45.0], "lightning_staff": [STICK, Vector2(9.0, 22.0), -55.0],
	"mizrak": [STICK, Vector2(9.5, 22.5), -45.0], "fisek": [STICK, Vector2(11.0, 20.0), -50.0], "pence": [STICK, Vector2(8.0, 21.0), -66.0],
	"yay": [GUN, Vector2(21.0, 21.0), 45.0], "crossbow": [GUN, Vector2(9.5, 23.5), -45.0], "tabanca": [GUN, Vector2(7.5, 18.5), 0.0],
	"tufek": [GUN, Vector2(18.0, 20.0), 0.0], "pompali": [GUN, Vector2(18.5, 33.5), 0.0], "makineli": [GUN, Vector2(24.5, 32.0), 0.0],
	"mincika": [STICK, Vector2(9.0, 9.0), -135.0], "katana": [STICK, Vector2(8.0, 38.0), -45.0],
	"boomerang": [RING, Vector2(16.0, 16.0), 0.0], "kalkan": [SHIELD, Vector2(24.0, 24.0), 0.0], "yinyang": [TRAY, Vector2(16.0, 31.0), 0.0],
	"civi": [TRAY, Vector2(16.0, 30.0), 0.0],
}
const THROWN := ["boomerang", "fisek"]
const SHIELD_GRIP_X := [11.0, 10.0, 7.0, 4.0, 0.0]
const META_SECTOR := &"kalkan_sector"
const META_THROWN := &"ruh_eli_thrown"
const HAND_ALPHA := 0.94
const CELL := 0.64
const TRAIL_REACH := 11.0
const TRAIL_MARGIN := 4.0
const WRIST := Vector2(-0.9, 0.5)
const SPIN_TRAIL_T := 0.22
const SPIN_WIDTH := 0.9
const SPIN_ALPHA := 0.45
const SPIN_SWEEP := 1.45
const SPIN_JUMP_SQ := 90000.0

static var _enabled: int = -1
static var _white: ImageTexture = null
static var _tex_cache: Dictionary = {}

var icon: Node2D = null
var body: Node2D = null
var key: String = ""
var vis: Dictionary = {}
var kind: int = 0
var trail_alpha: float = 1.0
var hand: Sprite2D = null
var trail: Sprite2D = null
var _mat: ShaderMaterial = null
var spin: Sprite2D = null
var _spin_mat: ShaderMaterial = null
var _grip: int = STICK
var _grip_at: Vector2 = Vector2.ZERO
var _axis: Vector2 = Vector2.RIGHT
var _side: float = 1.0
var _turn: float = 1.0
var _lag: Vector2 = Vector2.INF
var _cid: int = -1
var _tex: Array = [FistTex, PalmTex, OpenTex]
var _hist_t: PackedFloat64Array = PackedFloat64Array()
var _hist_p: PackedVector2Array = PackedVector2Array()
var _hist_tip: PackedVector2Array = PackedVector2Array()
var _arm_ctl: Vector2 = Vector2.ZERO
var _arm_tip: Vector2 = Vector2.ZERO


static func enabled() -> bool:
	if _enabled < 0:
		_enabled = 0 if OS.get_environment("RUH_ELI") == "0" else 1
	return _enabled == 1


static func supports(weapon_key: String) -> bool:
	return GRIP.has(weapon_key)


static func attach(host: Node2D, weapon_icon: Node2D, weapon_key: String, owner_node: Node2D, vis_state: Dictionary, trail_a: float = 1.0) -> Node2D:
	if not enabled() or host == null or weapon_icon == null or owner_node == null or not supports(weapon_key):
		return null
	var h: Node2D = (load("res://scripts/spirit_hand.gd") as GDScript).new()
	h.name = "SpiritHand"
	h.set("icon", weapon_icon)
	h.set("body", owner_node)
	h.set("key", weapon_key)
	h.set("vis", vis_state)
	h.set("trail_alpha", trail_a)
	host.add_child(h)
	host.move_child(h, 0)
	return h


static func char_of(owner_node: Node) -> int:
	var v: Variant = owner_node.get("char_id")
	return int(v) if v != null else int(GameManager.selected_char_id)


static func look_of(owner_node: Node) -> int:
	if owner_node.get("_talon_mirror_form_active") == true or owner_node.get("_talon_form_active") == true:
		return FORM_CID
	return char_of(owner_node)


static func tint(c: Color, cid: int) -> Color:
	if cid == FORM_CID:
		return form_ramp(_luma(c), c.a)
	if not HUE.has(cid):
		return c
	var n := Color.from_hsv(float(HUE[cid]) / 360.0, clampf(c.s * float(SAT_BY_CID.get(cid, SAT_MUL)), 0.0, 1.0), c.v)
	var k: float = _luma(c) / maxf(_luma(n), 0.001)
	return Color(clampf(n.r * k, 0.0, 1.0), clampf(n.g * k, 0.0, 1.0), clampf(n.b * k, 0.0, 1.0), c.a)


static func form_ramp(l: float, a: float) -> Color:
	var c: Color
	if l < FORM_RAMP_AT[0]:
		c = FORM_RAMP[0].darkened(0.55).lerp(FORM_RAMP[0], l / FORM_RAMP_AT[0])
	elif l < FORM_RAMP_AT[1]:
		c = FORM_RAMP[0].lerp(FORM_RAMP[1], (l - FORM_RAMP_AT[0]) / (FORM_RAMP_AT[1] - FORM_RAMP_AT[0]))
	else:
		c = FORM_RAMP[1].lerp(FORM_RAMP[2], minf(1.0, (l - FORM_RAMP_AT[1]) / (FORM_RAMP_AT[2] - FORM_RAMP_AT[1])))
	return Color(c.r, c.g, c.b, a)


static func _luma(c: Color) -> float:
	return c.r * 0.299 + c.g * 0.587 + c.b * 0.114


static func textures_for(cid: int) -> Array:
	if cid != FORM_CID and not HUE.has(cid):
		return [FistTex, PalmTex, OpenTex]
	if not _tex_cache.has(cid):
		var out: Array = []
		for t: Texture2D in [FistTex, PalmTex, OpenTex]:
			var img: Image = t.get_image().duplicate()
			if img.is_compressed():
				img.decompress()
			img.convert(Image.FORMAT_RGBA8)
			for y in img.get_height():
				for x in img.get_width():
					var c: Color = img.get_pixel(x, y)
					if c.a > 0.0:
						img.set_pixel(x, y, tint(c, cid))
			out.append(ImageTexture.create_from_image(img))
		_tex_cache[cid] = out
	return _tex_cache[cid]


func _apply_char(cid: int) -> void:
	_cid = cid
	_tex = textures_for(cid)
	for m: ShaderMaterial in [_mat, _spin_mat]:
		if m == null:
			continue
		for k: StringName in TRAIL_BASE:
			m.set_shader_parameter(k, tint(TRAIL_BASE[k], cid))


static func hand_alpha(st: Dictionary, now: float, slot_kind: int) -> float:
	var el: float = now - float(st.get("t", now))
	match int(st.get("s", WeaponFollowMath.HIDDEN)):
		WeaponFollowMath.HIDDEN:
			return 0.0
		WeaponFollowMath.REVEAL:
			return smoothstep(0.08, 0.4, clampf((el - WeaponFollowMath.reveal_stagger(slot_kind)) / WeaponFollowMath.REVEAL_T, 0.0, 1.0))
		WeaponFollowMath.RETRACT:
			return 1.0 - smoothstep(0.35, 0.85, clampf((el - WeaponFollowMath.retract_stagger(slot_kind)) / WeaponFollowMath.RETRACT_T, 0.0, 1.0))
	return 1.0


static func shield_view(sector: int) -> int:
	var s: int = posmod(sector, 8)
	return s if s <= 4 else 8 - s


func _ready() -> void:
	visible = false
	var g: Array = GRIP[key]
	_grip = int(g[0])
	_grip_at = g[1]
	_axis = Vector2.from_angle(deg_to_rad(float(g[2])))
	if trail_alpha > 0.0:
		if _white == null:
			var img := Image.create(1, 1, false, Image.FORMAT_RGBA8)
			img.fill(Color.WHITE)
			_white = ImageTexture.create_from_image(img)
		_spin_mat = _trail_mat()
		spin = _trail_sprite(_spin_mat)
		spin.visible = false
		_mat = _trail_mat()
		trail = _trail_sprite(_mat)
	hand = Sprite2D.new()
	hand.texture = FistTex
	hand.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(hand)


func _trail_mat() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = TrailShader
	m.set_shader_parameter("phase", randf() * TAU)
	return m


func _trail_sprite(m: ShaderMaterial) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = _white
	sp.centered = false
	sp.material = m
	add_child(sp)
	return sp


func _enter_tree() -> void:
	if not RenderingServer.frame_pre_draw.is_connected(refresh):
		RenderingServer.frame_pre_draw.connect(refresh)


func _exit_tree() -> void:
	if RenderingServer.frame_pre_draw.is_connected(refresh):
		RenderingServer.frame_pre_draw.disconnect(refresh)


func _set_front(on: bool) -> void:
	var host: Node = get_parent()
	if icon.get_parent() != host:
		return
	if on != (get_index() > icon.get_index()):
		host.move_child(self, host.get_child_count() - 1 if on else 0)


func refresh() -> void:
	if hand == null or not is_inside_tree() or not is_instance_valid(icon) or not is_instance_valid(body):
		return
	var cid: int = look_of(body)
	if cid != _cid:
		_apply_char(cid)
	var a: float = hand_alpha(vis, Time.get_ticks_msec() / 1000.0, kind)
	var thrown: bool = not icon.visible
	if a <= 0.01 or (thrown and not _is_thrown()):
		visible = false
		_lag = Vector2.INF
		_clear_hist()
		return
	var host: Node2D = get_parent() as Node2D
	var host_xf: Transform2D = host.global_transform
	if not host.is_visible_in_tree() or absf(host_xf.determinant()) < 0.000001:
		visible = false
		return
	visible = true
	modulate.a = a * icon.modulate.a
	var xf: Transform2D = icon.global_transform
	var sc: float = absf(xf.get_scale().y)
	var at: Vector2 = _grip_at - _icon_size() * 0.5
	var axis: Vector2 = _axis
	if bool(icon.get("flip_h")):
		at.x = -at.x
		axis.x = -axis.x
	var chest: Vector2 = body.global_position + Vector2(0.0, -4.0)
	var pos: Vector2 = xf * at
	var out: Vector2 = pos - chest
	if absf(out.x) > 6.0:
		_side = signf(out.x)
	var x := Vector2(_side, 0.0)
	var y := Vector2.DOWN
	var wrist: Vector2 = WRIST
	var front: bool = true
	var tex: Texture2D = _tex[0]
	if thrown:
		tex = _tex[2]
		pos = xf.origin
		wrist = Vector2(0.0, 1.0)
	else:
		match _grip:
			STICK:
				y = -xf.basis_xform(axis).normalized()
				var n: Vector2 = (-y).orthogonal()
				var d: float = n.dot(out.normalized())
				if absf(d) > 0.18:
					_turn = signf(d)
				x = n * _turn
			GUN:
				x = xf.basis_xform(axis).normalized()
				var up: Vector2 = x.orthogonal()
				if absf(up.y) > 0.12:
					_turn = -signf(up.y)
				y = -up * _turn
			RING:
				pos = xf.origin + Vector2(-_side * 7.0 * sc, 0.0)
			SHIELD:
				var sector: int = posmod(int(icon.get_meta(META_SECTOR, 0)), 8)
				var view: int = shield_view(sector)
				if view != 0 and view != 4:
					_side = 1.0 if sector < 4 else -1.0
				x = Vector2(_side, 0.0)
				front = view >= 3
				pos = xf * Vector2(-_side * float(SHIELD_GRIP_X[view]), 3.0)
			TRAY:
				tex = _tex[1]
				front = false
				pos = xf.origin + at * sc
				wrist = Vector2(0.0, 1.0)
				if icon.has_meta(CiviToss.META):
					var t: float = CiviToss.age(icon)
					icon.self_modulate.a = 0.0 if t >= CiviToss.RELEASE and t < CiviToss.TOTAL else 1.0
					if t >= CiviToss.TOTAL:
						icon.remove_meta(CiviToss.META)
					elif t < CiviToss.HOLD:
						front = true
						tex = _tex[0] if t < CiviToss.RELEASE else _tex[2]
						y = -CiviToss.fingers(t, (icon.get_meta(CiviToss.META) as Array)[1])
						x = Vector2(y.y, -y.x)
						if x.x * _side < 0.0:
							x = -x
						pos = xf.origin
	_set_front(front)
	if hand.texture != tex:
		hand.texture = tex
	var inv: Transform2D = host_xf.affine_inverse()
	transform = Transform2D.IDENTITY
	hand.transform = inv * Transform2D(x * sc, y * sc, pos)
	hand.self_modulate.a = HAND_ALPHA
	var spinning: bool = _spinning()
	_update_trail(inv, pos, (x * wrist.x + y * wrist.y).normalized(), chest, 0.0 if spinning else 0.35)
	if spinning:
		_update_spin_trail(inv, pos)
	elif spin != null and (spin.visible or not _hist_p.is_empty()):
		_clear_hist()
		spin.visible = false


func _clear_hist() -> void:
	_hist_t.clear()
	_hist_p.clear()
	_hist_tip.clear()


func _spinning() -> bool:
	return body.get("_talon_weapon_salvo_active") == true or body.get("_talon_formation") == "salvo"


func _spin_anchor() -> Vector2:
	if body.get("talon_dome_spin") == true:
		return Vector2.ZERO
	if body.has_method("_dome_rim_owns_icons") and bool(body.call("_dome_rim_owns_icons")):
		return Vector2.ZERO
	return body.global_position


func _is_thrown() -> bool:
	return THROWN.has(key) and bool(icon.get_meta(META_THROWN, false)) and body.get("in_limbo") != true


func _icon_size() -> Vector2:
	if icon is Sprite2D and (icon as Sprite2D).texture != null:
		return (icon as Sprite2D).texture.get_size()
	return Vector2(32.0, 32.0)


func _update_trail(inv: Transform2D, pos: Vector2, wrist: Vector2, chest: Vector2, bend: float) -> void:
	if trail == null:
		return
	if _lag == Vector2.INF or _lag.distance_squared_to(pos) > 40000.0:
		_lag = pos
	_lag = _lag.lerp(pos, 1.0 - exp(-get_process_delta_time() * 9.0))
	var from: Vector2 = pos + wrist * 1.9
	var ctl: Vector2 = from + wrist * TRAIL_REACH + (_lag - pos) * bend
	var to: Vector2 = chest + Vector2(_side * 3.5, 0.0)
	var end: Vector2 = ctl + (to - ctl).limit_length(TRAIL_REACH)
	_arm_ctl = ctl
	_arm_tip = end
	_draw_trail(trail, _mat, inv, from, ctl, end, 1.0, trail_alpha)


func _update_spin_trail(inv: Transform2D, pos: Vector2) -> void:
	if spin == null:
		return
	var now: float = Time.get_ticks_msec() / 1000.0
	var anchor: Vector2 = _spin_anchor()
	var rel: Vector2 = pos - anchor
	var n: int = _hist_p.size()
	if n > 0 and (_hist_p[n - 1].distance_squared_to(rel) > SPIN_JUMP_SQ or now < _hist_t[n - 1]):
		_clear_hist()
	_hist_t.append(now)
	_hist_p.append(rel)
	_hist_tip.append(_arm_tip - anchor)
	while _hist_t.size() > 2 and now - _hist_t[1] >= SPIN_TRAIL_T:
		_hist_t.remove_at(0)
		_hist_p.remove_at(0)
		_hist_tip.remove_at(0)
	var end: Vector2 = anchor + spin_hist_at(_hist_t, _hist_p, now - SPIN_TRAIL_T)
	if end.distance_squared_to(pos) < 4.0:
		spin.visible = false
		return
	var mid: Vector2 = anchor + spin_hist_at(_hist_t, _hist_p, now - SPIN_TRAIL_T * 0.5)
	var tip_end: Vector2 = anchor + spin_hist_at(_hist_t, _hist_tip, now - SPIN_TRAIL_T)
	var tip_mid: Vector2 = anchor + spin_hist_at(_hist_t, _hist_tip, now - SPIN_TRAIL_T * 0.5)
	var tip_ctl: Vector2 = tip_mid * 2.0 - (_arm_tip + tip_end) * 0.5
	var org: Vector2 = _draw_trail(spin, _spin_mat, inv, pos, mid * 2.0 - (pos + end) * 0.5, end, SPIN_WIDTH, trail_alpha * SPIN_ALPHA, PackedVector2Array([_arm_tip, tip_ctl, tip_end]))
	var limb: Vector2 = (_arm_tip - pos).normalized()
	_spin_mat.set_shader_parameter("tip_start_ctl", Vector4(_arm_tip.x - org.x, _arm_tip.y - org.y, tip_ctl.x - org.x, tip_ctl.y - org.y))
	_spin_mat.set_shader_parameter("tip_end", tip_end - org)
	_spin_mat.set_shader_parameter("bow", (_arm_ctl - (pos + _arm_tip) * 0.5).dot(Vector2(-limb.y, limb.x)))
	_spin_mat.set_shader_parameter("sweep", SPIN_SWEEP)


static func spin_hist_at(ts: PackedFloat64Array, ps: PackedVector2Array, t: float) -> Vector2:
	if t <= ts[0]:
		return ps[0]
	for i in range(1, ts.size()):
		if ts[i] >= t:
			var span: float = ts[i] - ts[i - 1]
			return ps[i - 1].lerp(ps[i], (t - ts[i - 1]) / span if span > 0.0 else 1.0)
	return ps[ps.size() - 1]


func _draw_trail(spr: Sprite2D, mat: ShaderMaterial, inv: Transform2D, from: Vector2, ctl: Vector2, end: Vector2, width: float, alpha: float, more: PackedVector2Array = PackedVector2Array()) -> Vector2:
	spr.visible = true
	var lo: Vector2 = from.min(ctl).min(end)
	var hi: Vector2 = from.max(ctl).max(end)
	for q: Vector2 in more:
		lo = lo.min(q)
		hi = hi.max(q)
	lo -= Vector2(TRAIL_MARGIN, TRAIL_MARGIN)
	hi += Vector2(TRAIL_MARGIN, TRAIL_MARGIN)
	var org: Vector2 = (lo / CELL).floor() * CELL
	var cells: Vector2 = ((hi - org) / CELL).ceil()
	var size: Vector2 = cells * CELL
	spr.self_modulate.a = alpha
	mat.set_shader_parameter("width", width)
	spr.transform = inv * Transform2D(Vector2(size.x, 0.0), Vector2(0.0, size.y), org)
	var f: Vector2 = from - org
	var c: Vector2 = ctl - org
	var e: Vector2 = end - org
	mat.set_shader_parameter("start_ctl", Vector4(f.x, f.y, c.x, c.y))
	mat.set_shader_parameter("end_grid", Vector4(e.x, e.y, cells.x, cells.y))
	return org
