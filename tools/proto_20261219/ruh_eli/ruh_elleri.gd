extends Node2D


const DIR := "res://tools/proto_20261219/ruh_eli/"
enum { STICK, GUN, RING, SHIELD, TRAY }
const GRIP := {
	"uzunkilic": [STICK, 5.0, 26.0, -45.0], "dagger": [STICK, 7.0, 25.0, -45.0], "arcane": [STICK, 8.5, 23.0, -50.0], "fire_staff": [STICK, 9.0, 23.0, -45.0],
	"buz_asasi": [STICK, 10.0, 20.0, -45.0], "gokkusagi": [STICK, 13.0, 21.0, -50.0], "tuftuf": [STICK, 9.0, 23.0, -45.0], "topuz": [STICK, 9.0, 22.0, -45.0],
	"lightning_staff": [STICK, 9.0, 22.0, -55.0], "mizrak": [STICK, 9.5, 22.5, -45.0], "fisek": [STICK, 11.0, 20.0, -50.0], "pence": [STICK, 8.0, 21.0, -66.0],
	"yay": [GUN, 21.0, 21.0, 45.0], "crossbow": [GUN, 9.5, 23.5, -45.0], "tabanca": [GUN, 7.5, 18.5, 0.0], "tufek": [GUN, 18.0, 20.0, 0.0],
	"pompali": [GUN, 18.5, 33.5, 0.0], "makineli": [GUN, 24.5, 32.0, 0.0],
	"boomerang": [RING, 16.0, 16.0, 0.0], "kalkan": [SHIELD, 24.0, 24.0, 0.0], "yinyang": [TRAY, 16.0, 31.0, 0.0],
}
const SHIELD_GRIP_X := [11.0, 10.0, 7.0, 4.0, 0.0]
const CELL := 0.64
const DEEP := Color("3f66b4")
const MID := Color("86b8ee")
const CORE := Color("d4ecff")
const SLOTS := [Vector2(0, -104), Vector2(60, -34), Vector2(-60, -34)]
const OLD_SLOTS := [Vector2(0, -125), Vector2(62, -70), Vector2(-62, -70)]

var shield_log: Array = []
var player: Node2D = null
var mode: int = 0
var _fist: Texture2D = null
var _palm: Texture2D = null
var _open: Texture2D = null
var _hands: Dictionary = {}
var _bend: Dictionary = {}
var _side: Dictionary = {}
var _fade: Dictionary = {}
var _turn: Dictionary = {}
var _wrist: Dictionary = {}
var _t: float = 0.0


func setup(p: Node2D) -> void:
	player = p
	_fist = ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path(DIR + "yumruk.png")))
	_palm = ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path(DIR + "avuc.png")))
	_open = ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path(DIR + "acik.png")))
	RenderingServer.frame_pre_draw.connect(_pre_draw)
	top_level = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	process_priority = 1000
	p.add_child(self)
	p.move_child(self, p.get_node("AnimatedSprite2D").get_index())
	global_transform = Transform2D.IDENTITY


func set_mode(m: int) -> void:
	mode = m
	var ws: Array = player.get("owned_weapon_nodes")
	for i in ws.size():
		ws[i].call("set_icon_offset", (OLD_SLOTS if m == 0 else SLOTS)[mini(i, 2)])
		var sh: Sprite2D = ws[i].get("shadow_sprite")
		if sh != null:
			sh.self_modulate.a = 1.0 if m == 0 else 0.0


func clear_hands() -> void:
	for h in _hands.values():
		if is_instance_valid(h):
			h.queue_free()
	_hands.clear()
	_bend.clear()
	_side.clear()
	_turn.clear()
	_wrist.clear()


func _process(delta: float) -> void:
	_t += delta
	_delta = delta
	for w in _hands:
		if mode == 0 and is_instance_valid(_hands[w]):
			_hands[w].visible = false
	var spr: Node = player.get_node("AnimatedSprite2D")
	var up: bool = str(spr.get("animation")).ends_with("up")
	var want: int = spr.get_index() + (1 if up else 0)
	if (get_index() > spr.get_index()) != up:
		player.move_child(self, want if up else spr.get_index())
	queue_redraw()


var _delta: float = 0.0


static func hand_alpha(st: Dictionary, now: float, slot: int) -> float:
	var el: float = now - float(st.get("t", now))
	match int(st.get("s", WeaponFollowMath.HIDDEN)):
		WeaponFollowMath.HIDDEN:
			return 0.0
		WeaponFollowMath.REVEAL:
			return smoothstep(0.08, 0.4, clampf((el - WeaponFollowMath.reveal_stagger(slot)) / WeaponFollowMath.REVEAL_T, 0.0, 1.0))
		WeaponFollowMath.RETRACT:
			return 1.0 - smoothstep(0.35, 0.85, clampf((el - WeaponFollowMath.retract_stagger(slot)) / WeaponFollowMath.RETRACT_T, 0.0, 1.0))
	return 1.0


func _pre_draw() -> void:
	if mode == 0 or not is_instance_valid(player):
		return
	for w in player.get("owned_weapon_nodes"):
		if is_instance_valid(w):
			_place(w, _delta)


func _place(w: Node2D, delta: float) -> void:
	var key: String = str(w.get_meta("shop_key", ""))
	var icon: Node2D = w.get("icon_sprite")
	if icon == null or not GRIP.has(key):
		return
	if not _hands.has(w):
		var s := Sprite2D.new()
		s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		w.add_child(s)
		_hands[w] = s
	var g: Array = GRIP[key]
	var hand: Sprite2D = _hands[w]
	var a: float = hand_alpha(w.get("_wf_vis"), Time.get_ticks_msec() / 1000.0, WeaponFollowMath.slot_kind(w.get("_target_local_offset")))
	_fade[w] = a
	var sz := Vector2(32, 32)
	if icon is Sprite2D and (icon as Sprite2D).texture != null:
		sz = (icon as Sprite2D).texture.get_size()
	var at := Vector2(g[1], g[2]) - sz * 0.5
	var axis := Vector2.from_angle(deg_to_rad(float(g[3])))
	if bool(icon.get("flip_h")):
		at.x = -at.x
		axis.x = -axis.x
	var xf: Transform2D = icon.get_global_transform()
	var sc: float = absf(xf.get_scale().y)
	var body: Vector2 = player.global_position + Vector2(0.0, -4.0)
	var pos: Vector2 = xf * at
	var kind: int = int(g[0])
	var out: Vector2 = pos - body
	var side: float = _side.get(w, 1.0)
	if absf(out.x) > 6.0:
		side = signf(out.x)
	var x := Vector2(side, 0.0)
	var y := Vector2.DOWN
	var wrist := Vector2(-0.9, 0.5)
	var back: bool = false
	hand.texture = _fist
	if not icon.visible:
		hand.texture = _open
		pos = xf.origin
		wrist = Vector2(0.0, 1.0)
	elif kind == STICK:
		var u: Vector2 = xf.basis_xform(axis).normalized()
		y = -u
		var n: Vector2 = u.orthogonal()
		var d: float = n.dot(out.normalized())
		var keep: float = _turn.get(w, 1.0)
		if absf(d) > 0.18:
			keep = signf(d)
		_turn[w] = keep
		x = n * keep
	elif kind == GUN:
		x = xf.basis_xform(axis).normalized()
		var up: Vector2 = x.orthogonal()
		var keep2: float = _turn.get(w, 1.0)
		if absf(up.y) > 0.12:
			keep2 = -signf(up.y)
		_turn[w] = keep2
		y = -up * keep2
	elif kind == RING:
		pos = xf.origin + Vector2(-side * 7.0 * sc, 0.0)
	elif kind == SHIELD:
		var sector: int = int(icon.get_meta(&"kalkan_sector", 0))
		var v: int = sector if sector <= 4 else 8 - sector
		if v != 0 and v != 4:
			side = 1.0 if sector < 4 else -1.0
		x = Vector2(side, 0.0)
		back = v >= 3
		pos = xf * Vector2(-side * float(SHIELD_GRIP_X[v]), 3.0)
	elif kind == TRAY:
		hand.texture = _palm
		pos = xf.origin + at * sc
		wrist = Vector2(0.0, 1.0)
	_side[w] = side
	if kind == SHIELD or kind == TRAY:
		w.move_child(hand, w.get_child_count() - 1 if back else 0)
		if kind == SHIELD:
			shield_log.append([int(icon.get_meta(&"kalkan_sector", 0)), pos - xf.origin, hand.get_index() > icon.get_index(), bool(w.call("_kalkan_bash_running"))])
	hand.visible = a > 0.01
	hand.global_transform = Transform2D(x * sc, y * sc, pos)
	_wrist[w] = (x * wrist.x + y * wrist.y).normalized()
	hand.modulate = Color(1, 1, 1, 0.94 * a)
	var b: Array = _bend.get(w, [pos, Vector2.ZERO])
	b[0] = (b[0] as Vector2).lerp(pos, 1.0 - exp(-delta * 9.0))
	_bend[w] = b


func _draw() -> void:
	if mode == 0 or player == null:
		return
	var root: Vector2 = player.get_global_transform().origin
	var i: int = 0
	for w in _hands:
		i += 1
		if not is_instance_valid(w) or not is_instance_valid(_hands[w]):
			continue
		var a: float = _fade.get(w, 0.0)
		if a < 0.02:
			continue
		var from: Vector2 = _hands[w].global_position
		var side: float = signf(from.x - root.x) if absf(from.x - root.x) > 10.0 else 0.0
		var to: Vector2 = root + Vector2(side * 3.5, -4.0)
		_arm(from, to, (_bend[w] as Array)[0], float(i) * 2.1, a, side, _wrist.get(w, Vector2.DOWN))


func _arm(from: Vector2, to: Vector2, lag: Vector2, ph: float, a: float, side: float, wrist: Vector2) -> void:
	var dist: float = from.distance_to(to)
	if dist < 2.0:
		return
	var sag := Vector2(side * 2.0, 6.0) if side != 0.0 else Vector2(7.0, 0.0)
	var ctl: Vector2 = (from + to) * 0.5 + sag + (lag - from) * 0.7
	if mode == 1:
		from += wrist * 2.4
		ctl = from + wrist * 11.0 + (lag - from) * 0.35
		to = ctl + (to - ctl).limit_length(11.0)
		dist = from.distance_to(ctl) + ctl.distance_to(to)
	var nrm: Vector2 = (to - from).orthogonal().normalized()
	var reach: float = clampf(58.0 / dist, 0.2, 1.0) if mode == 2 else 1.0
	var cells: Dictionary = {}
	var steps: int = int(ceil(dist * 2.4))
	for k in steps + 1:
		var u: float = float(k) / float(steps)
		var t: float = u * reach
		var p: Vector2 = from.lerp(ctl, t).lerp(ctl.lerp(to, t), t)
		p += nrm * sin(u * 5.0 - _t * 3.2 + ph) * 1.1 * sin(u * PI)
		var r: float = lerpf(2.5, 0.75, pow(u, 0.8)) if mode == 1 else lerpf(2.3, 1.5, u)
		var f: float = 1.0 - smoothstep(0.35, 1.0, u) if mode == 1 else 1.0 - (0.45 if reach >= 1.0 else 1.0) * smoothstep(0.5, 1.0, u)
		var c0 := Vector2i((p / CELL).round())
		var n: int = int(ceil(r / CELL))
		for y in range(-n, n + 1):
			for x in range(-n, n + 1):
				var q := c0 + Vector2i(x, y)
				var d: float = (Vector2(q) * CELL).distance_to(p) / r
				if d > 1.0:
					continue
				if not cells.has(q) or d < float(cells[q][0]):
					cells[q] = [d, f]
	for q in cells:
		var d: float = cells[q][0]
		var col: Color = CORE if d < 0.34 else (MID if d < 0.72 else DEEP)
		col.a = a * float(cells[q][1]) * (0.9 if d < 0.72 else 0.75)
		draw_rect(Rect2(Vector2(q) * CELL - Vector2(CELL, CELL) * 0.5, Vector2(CELL, CELL)), col)
