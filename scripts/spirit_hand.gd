extends Node2D


const WeaponFollowMath := preload("res://scripts/weapon_follow_math.gd")
const TrailShader: Shader = preload("res://shaders/spirit_hand_trail.gdshader")
const FistTex: Texture2D = preload("res://assets/fx/ruh_eli/yumruk.png")
const PalmTex: Texture2D = preload("res://assets/fx/ruh_eli/avuc.png")
const OpenTex: Texture2D = preload("res://assets/fx/ruh_eli/acik.png")

enum { STICK, GUN, RING, SHIELD, TRAY }
const GRIP := {
	"uzunkilic": [STICK, Vector2(5.0, 26.0), -45.0], "dagger": [STICK, Vector2(7.0, 25.0), -45.0], "arcane": [STICK, Vector2(8.5, 23.0), -50.0],
	"fire_staff": [STICK, Vector2(9.0, 23.0), -45.0], "buz_asasi": [STICK, Vector2(10.0, 20.0), -45.0], "gokkusagi": [STICK, Vector2(13.0, 21.0), -50.0],
	"tuftuf": [STICK, Vector2(9.0, 23.0), -45.0], "topuz": [STICK, Vector2(9.0, 22.0), -45.0], "lightning_staff": [STICK, Vector2(9.0, 22.0), -55.0],
	"mizrak": [STICK, Vector2(9.5, 22.5), -45.0], "fisek": [STICK, Vector2(11.0, 20.0), -50.0], "pence": [STICK, Vector2(8.0, 21.0), -66.0],
	"yay": [GUN, Vector2(21.0, 21.0), 45.0], "crossbow": [GUN, Vector2(9.5, 23.5), -45.0], "tabanca": [GUN, Vector2(7.5, 18.5), 0.0],
	"tufek": [GUN, Vector2(18.0, 20.0), 0.0], "pompali": [GUN, Vector2(18.5, 33.5), 0.0], "makineli": [GUN, Vector2(24.5, 32.0), 0.0],
	"boomerang": [RING, Vector2(16.0, 16.0), 0.0], "kalkan": [SHIELD, Vector2(24.0, 24.0), 0.0], "yinyang": [TRAY, Vector2(16.0, 31.0), 0.0],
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

static var _enabled: int = -1
static var _white: ImageTexture = null

var icon: Node2D = null
var body: Node2D = null
var key: String = ""
var vis: Dictionary = {}
var kind: int = 0
var trail_alpha: float = 1.0
var hand: Sprite2D = null
var trail: Sprite2D = null
var _mat: ShaderMaterial = null
var _grip: int = STICK
var _grip_at: Vector2 = Vector2.ZERO
var _axis: Vector2 = Vector2.RIGHT
var _side: float = 1.0
var _turn: float = 1.0
var _lag: Vector2 = Vector2.INF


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
		_mat = ShaderMaterial.new()
		_mat.shader = TrailShader
		_mat.set_shader_parameter("phase", randf() * TAU)
		trail = Sprite2D.new()
		trail.texture = _white
		trail.centered = false
		trail.material = _mat
		add_child(trail)
	hand = Sprite2D.new()
	hand.texture = FistTex
	hand.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(hand)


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
	var a: float = hand_alpha(vis, Time.get_ticks_msec() / 1000.0, kind)
	var thrown: bool = not icon.visible
	if a <= 0.01 or (thrown and not _is_thrown()) or _held_by_chains():
		visible = false
		_lag = Vector2.INF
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
	var tex: Texture2D = FistTex
	if thrown:
		tex = OpenTex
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
				tex = PalmTex
				front = false
				pos = xf.origin + at * sc
				wrist = Vector2(0.0, 1.0)
	_set_front(front)
	if hand.texture != tex:
		hand.texture = tex
	var inv: Transform2D = host_xf.affine_inverse()
	transform = Transform2D.IDENTITY
	hand.transform = inv * Transform2D(x * sc, y * sc, pos)
	hand.self_modulate.a = HAND_ALPHA
	_update_trail(inv, pos, (x * wrist.x + y * wrist.y).normalized(), chest)


func _held_by_chains() -> bool:
	return body.get("_talon_weapon_salvo_active") == true or body.get("_talon_formation") == "salvo"


func _is_thrown() -> bool:
	return THROWN.has(key) and bool(icon.get_meta(META_THROWN, false)) and body.get("in_limbo") != true


func _icon_size() -> Vector2:
	if icon is Sprite2D and (icon as Sprite2D).texture != null:
		return (icon as Sprite2D).texture.get_size()
	return Vector2(32.0, 32.0)


func _update_trail(inv: Transform2D, pos: Vector2, wrist: Vector2, chest: Vector2) -> void:
	if trail == null:
		return
	if _lag == Vector2.INF or _lag.distance_squared_to(pos) > 40000.0:
		_lag = pos
	_lag = _lag.lerp(pos, 1.0 - exp(-get_process_delta_time() * 9.0))
	var from: Vector2 = pos + wrist * 2.4
	var ctl: Vector2 = from + wrist * TRAIL_REACH + (_lag - pos) * 0.35
	var to: Vector2 = chest + Vector2(_side * 3.5, 0.0)
	var end: Vector2 = ctl + (to - ctl).limit_length(TRAIL_REACH)
	var lo: Vector2 = from.min(ctl).min(end) - Vector2(TRAIL_MARGIN, TRAIL_MARGIN)
	var hi: Vector2 = from.max(ctl).max(end) + Vector2(TRAIL_MARGIN, TRAIL_MARGIN)
	var org: Vector2 = (lo / CELL).floor() * CELL
	var cells: Vector2 = ((hi - org) / CELL).ceil()
	var size: Vector2 = cells * CELL
	trail.self_modulate.a = trail_alpha
	trail.transform = inv * Transform2D(Vector2(size.x, 0.0), Vector2(0.0, size.y), org)
	var f: Vector2 = from - org
	var c: Vector2 = ctl - org
	var e: Vector2 = end - org
	_mat.set_shader_parameter("start_ctl", Vector4(f.x, f.y, c.x, c.y))
	_mat.set_shader_parameter("end_grid", Vector4(e.x, e.y, cells.x, cells.y))
