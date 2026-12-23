class_name PlayerGibs
extends Node2D


enum Mode { HIT, BOOM }
enum { P_HEAD, P_TORSO, P_ARM_L, P_ARM_R, P_LEG_L, P_LEG_R, P_SIDE_L, P_SIDE_R, P_HAT, N_PARTS }

const NECK_UP := 20.0
const HIP_UP := 8.0
const ARM_IN := 4.5
const ARM_OUT := 8.5
const TORSO_Z := 14.0
const GRAV := 360.0
const DT := 1.0 / 120.0

const CUT := Color8(178, 30, 38)
const BLOOD := Color8(150, 18, 28)
const BLOOD_D := Color8(108, 12, 24)
const BLOOD_L := Color8(200, 46, 48)
const OUTLINE := Color8(70, 14, 26)
const CLOT := Color(0.33, 0.04, 0.07)
const FRESH := Color(0.52, 0.06, 0.10)

const NATURAL: Array[Vector2] = [
	Vector2(0.0, -1.0), Vector2(0.0, 0.2), Vector2(-1.0, -0.15), Vector2(1.0, -0.15),
	Vector2(-0.6, 1.0), Vector2(0.6, 1.0), Vector2(-1.0, -0.5), Vector2(1.0, -0.5), Vector2(0.0, -1.0),
]

const ORGANS := {
	"bagirsak": [[".aa..aa", "abbaabb", "bb..bb."], [Color8(238, 152, 160), Color8(204, 100, 118), Color8(150, 58, 78)]],
	"et": [[".ab.", "abbc", "bbcc", ".cc."], [Color8(214, 70, 70), Color8(170, 36, 46), Color8(118, 20, 34)]],
	"kemik": [["aa....aa", ".aaaaab.", "aa....bb"], [Color8(240, 232, 212), Color8(196, 184, 160), Color8(150, 136, 118)]],
	"ciger": [["abb.", "bbcc", ".cc."], [Color8(150, 60, 70), Color8(120, 40, 56), Color8(86, 26, 44)]],
	"parca": [["ab", "bc"], [Color8(214, 70, 70), Color8(170, 36, 46), Color8(118, 20, 34)]],
	## Yaratık malzeme organları (madde 1413): kırmızı üçlü renkli olanlar GibRaster paletiyle yaratığın rengine boyanır.
	"tas": [["abb.", "bbbc", ".bcc"], [Color8(214, 70, 70), Color8(170, 36, 46), Color8(118, 20, 34)]],
	"talas": [["a.....", ".bbbbc"], [Color8(214, 70, 70), Color8(170, 36, 46), Color8(118, 20, 34)]],
	"damla": [[".ab.", "abbc", ".bc."], [Color8(214, 70, 70), Color8(170, 36, 46), Color8(118, 20, 34)]],
	"yaprak": [[".ab.", "abbc", ".bcc", "..c."], [Color8(132, 200, 78), Color8(78, 146, 54), Color8(46, 98, 42)]],
	"kafatasi": [[".aaa.", "abbba", "abbba", ".bcb.", ".b.b."], [Color8(240, 232, 212), Color8(196, 184, 160), Color8(150, 136, 118)]],
	"cekirdek": [["ab", "bc"], [Color8(236, 214, 140), Color8(194, 162, 92), Color8(134, 102, 62)]],
}
const ORGAN_LIST_HIT: Array[String] = ["bagirsak", "et", "kemik", "parca"]
const ORGAN_LIST_BOOM: Array[String] = ["bagirsak", "et", "kemik", "ciger", "bagirsak", "parca", "parca"]
const BONE_OUTLINE := Color8(74, 50, 40)

const CharAnim := preload("res://scripts/char_anim.gd")

const CORPSE_Z := 3
const GroundSlot := preload("res://scripts/ground_slot.gd")
const HEAVY_HIT_RATIO := 0.08

enum { V_KLASIK, V_KAFA, V_BEL, V_DIKEY, V_KIYMA, V_KAFA_PATLAR, N_VARIANTS }
const VARIANT_NAMES: Array[String] = ["Klasik", "Kafa uçar", "Belden ikiye", "Boydan ikiye", "Kıyma", "Kafa patlar"]
const VARIANT_WEIGHTS: Array[float] = [30.0, 20.0, 15.0, 15.0, 10.0, 10.0]
const CHUNK_BASE := 32
const P_LOWER := P_LEG_L
const P_HALF_L := P_LEG_L
const P_HALF_R := P_LEG_R

var _variant := V_KLASIK
var keep_images := false
var _k := 1.0
var _ks := 1.0
## Yaratık malzeme profili ayarları (madde 1410/1413; oyuncuda varsayılan = eski davranış): organ listesi, ip, damla/gölcük çarpanı, kıyma parça boyu.
var _organs_opt: Array = []
var _has_organs_opt := false
var _ropes_on := true
var _drops_mul := 1.0
var _pool_mul := 1.0
var _chunk_g := 5

const SND_BURST: Array[AudioStream] = [
	preload("res://assets/audio/gore/gore_01.wav"),
	preload("res://assets/audio/gore/gore_02.wav"),
	preload("res://assets/audio/gore/gore_03.wav"),
	preload("res://assets/audio/gore/gore_04.wav"),
	preload("res://assets/audio/gore/gore_05.wav"),
	preload("res://assets/audio/gore/gore_07.wav"),
	preload("res://assets/audio/gore/gore_08.wav"),
	preload("res://assets/audio/gore/gore_10.wav"),
	preload("res://assets/audio/gore/gore_14.wav"),
	preload("res://assets/audio/gore/gore_15.wav"),
]
const SND_IMPACT: Array[AudioStream] = [
	preload("res://assets/audio/gore/gore_05.wav"),
	preload("res://assets/audio/gore/gore_08.wav"),
	preload("res://assets/audio/gore/gore_10.wav"),
	preload("res://assets/audio/gore/gore_15.wav"),
]
const SND_MAX_IMPACTS := 2
const SND_DISTANCE := 1200.0

var _snd_rng := RandomNumberGenerator.new()
var _snd_impacts := 0
var _fountains: Array = []

var fade_at := 8.0
var auto_run := false
var fade_len := 0.8

var _rng := RandomNumberGenerator.new()
var _bodies: Array = []
var _drops: Array = []
var _decals: Array = []
var _t := -1.0
var _acc := 0.0
var _mode := 0
var _hit_dir := Vector2.RIGHT
var _tops := PackedInt32Array()
var _n_labels := N_PARTS


func start(img: Image, ref: Vector2, seed_v: int, mode: int, hit_dir := Vector2.RIGHT, opts := {}) -> void:
	_rng.seed = seed_v
	_mode = mode
	_hit_dir = hit_dir.normalized()
	if _hit_dir == Vector2.ZERO:
		_hit_dir = Vector2.from_angle(_rng.randf() * TAU)
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var cx: float = _feet_center(img, int(ref.y))
	_k = float(opts.get("k", 1.0))
	_ks = float(opts.get("ks", _k))
	_has_organs_opt = opts.has("organs")
	_organs_opt = opts.get("organs", [])
	_ropes_on = bool(opts.get("ropes", true))
	_drops_mul = float(opts.get("drops", 1.0))
	_pool_mul = float(opts.get("pool", 1.0))
	_chunk_g = int(opts.get("g", 5))
	_variant = int(opts.get("variant", -1))
	if _variant < 0 or _variant >= N_VARIANTS:
		_variant = pick_variant(_rng)
	var lab: PackedInt32Array = _label(img, cx, ref.y, int(opts.get("hat_rows", 0)), bool(opts.get("horns", false)))
	_apply_variant_labels(lab, img.get_width(), img.get_height(), cx)
	_build_parts(img, lab, ref)
	_apply_variant_motion()
	_spawn_organs()
	_spawn_drops()
	_spawn_ropes()
	var pool: float = 8.0 if _variant == V_KIYMA else (6.0 if mode == Mode.HIT else 7.0)
	_decals.append({"p": Vector2(0, 0), "r": 0.0, "max": pool * _pool_mul, "grow": 4.0, "discs": []})
	_snd_rng.seed = seed_v * 31 + 7
	_play_snd(SND_BURST, 0.0)
	if _variant == V_KIYMA:
		_play_snd(SND_BURST, -4.0)
	_t = 0.0
	queue_redraw()


var _holder: WeakRef = null


func hold_for(owner_body: Node) -> void:
	_holder = weakref(owner_body)


func is_held() -> bool:
	return _holder != null


func release() -> void:
	if _holder == null:
		return
	_holder = null
	if _t >= 0.0:
		fade_at = minf(fade_at, _t)


func _process(delta: float) -> void:
	if not auto_run:
		return
	if _holder != null:
		if not is_instance_valid(_holder.get_ref()):
			release()
		elif _t >= fade_at:
			return
	advance(delta)
	if is_done():
		queue_free()


static func world_parent(body: Node) -> Node:
	var cs: Node = body.get_tree().current_scene if body.is_inside_tree() else null
	return cs if cs != null else body.get_parent()


const LIGHT_GIB_CHANCE := 0.25


static func should_gib(killing_hit: float, max_hp: float, by_boss := false, roll := 1.0) -> bool:
	if by_boss:
		return true
	if max_hp <= 0.0:
		return false
	return killing_hit >= max_hp * HEAVY_HIT_RATIO or roll < LIGHT_GIB_CHANCE


static func hat_rows_of(char_id: int) -> int:
	return int(Characters.get_def_raw(char_id).get("gib_hat_rows", 0))


static func opts_of(char_id: int) -> Dictionary:
	var d: Dictionary = Characters.get_def_raw(char_id)
	return {"hat_rows": int(d.get("gib_hat_rows", 0)), "horns": bool(d.get("gib_horns", false))}


static func pick_frame(spr: AnimatedSprite2D, facing: String) -> Array:
	var sf: SpriteFrames = spr.sprite_frames
	var a: String = CharAnim.pick(sf, ["hurt_" + facing, "hurt"]) if sf else ""
	if a != "":
		return [StringName(a), mini(1, sf.get_frame_count(a) - 1)]
	return [spr.animation, spr.frame]


static func spawn(spr: AnimatedSprite2D, anim_name: StringName, frame: int, seed_v: int, hit_dir: Vector2, opts: Dictionary,
		parent: Node) -> PlayerGibs:
	if spr == null or parent == null:
		return null
	var sf: SpriteFrames = spr.sprite_frames
	if sf == null or not sf.has_animation(anim_name) or frame < 0 or frame >= sf.get_frame_count(anim_name):
		return null
	var tex: Texture2D = sf.get_frame_texture(anim_name, frame)
	if tex == null:
		return null
	var img: Image = tex.get_image()
	if img == null or img.is_empty():
		return null
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var used: Rect2i = img.get_used_rect()
	if used.size.x <= 0 or used.size.y <= 0:
		return null
	var size := Vector2(img.get_size())
	var ref := Vector2(floorf(size.x * 0.5), float(used.end.y))
	if spr.flip_h:
		img.flip_x()
	var local: Vector2 = spr.offset + ref - (size * 0.5 if spr.centered else Vector2.ZERO)
	var g := PlayerGibs.new()
	g.auto_run = true
	parent.add_child(g)
	## Yere inmiş parça / kan karakterlerin ALTINDA (madde 1413): zemin katmanı = haritanın hemen üstü, canlıların altı. CORPSE_Z yalnız ölü OYUNCU düğümü içindir (creature_depth).
	GroundSlot.place(g)
	g.global_position = spr.global_transform * local
	var sc: Vector2 = spr.global_transform.get_scale()
	g.global_scale = Vector2(absf(sc.x), absf(sc.y))
	g.start(img, ref, seed_v, Mode.HIT, hit_dir, opts)
	return g


static func hide_body(body: Node2D, spr: AnimatedSprite2D) -> void:
	if is_instance_valid(spr):
		spr.visible = false
	var shadow: Node2D = body.get_node_or_null("Shadow") as Node2D
	if shadow:
		shadow.visible = false


static func restore_body(body: Node2D, spr: AnimatedSprite2D) -> void:
	if is_instance_valid(spr):
		spr.visible = true
	var shadow: Node2D = body.get_node_or_null("Shadow") as Node2D
	if shadow:
		shadow.visible = true


func is_done() -> bool:
	return _holder == null and _t >= fade_at + fade_len


func advance(dt: float) -> void:
	if _t < 0.0:
		return
	_acc += dt
	while _acc >= DT:
		_acc -= DT
		_step(DT)
	queue_redraw()


func _feet_center(img: Image, fy: int) -> float:
	var s := 0.0
	var n := 0
	for y in range(maxi(fy - 4, 0), fy):
		for x in img.get_width():
			if img.get_pixel(x, y).a > 0.1:
				s += float(x) + 0.5
				n += 1
	return s / float(n) if n > 0 else img.get_width() * 0.5


func _jag(n: int) -> PackedFloat32Array:
	var a := PackedFloat32Array()
	a.resize(n)
	var v := 0
	for i in n:
		if _rng.randf() < 0.35:
			v = clampi(v + (1 if _rng.randf() < 0.5 else -1), -1, 1)
		a[i] = float(v)
	return a


func _label(img: Image, cx: float, fy: float, hat_rows: int, horns := false) -> PackedInt32Array:
	var w := img.get_width()
	var h := img.get_height()
	var lab := PackedInt32Array()
	lab.resize(w * h)
	lab.fill(-1)
	var jn := _jag(w)
	var jh := _jag(w)
	var jm := _jag(h)
	var js := _jag(h)
	var count := PackedInt32Array()
	count.resize(N_PARTS)
	for y in h:
		for x in w:
			if img.get_pixel(x, y).a < 0.1:
				continue
			var dx: float = float(x) + 0.5 - cx
			var id := P_TORSO
			if float(y) < fy - NECK_UP * _k + jn[x]:
				id = P_HEAD
			elif float(y) >= fy - HIP_UP * _k + jh[x]:
				id = P_LEG_L if dx + jm[y] * 0.5 < 0.0 else P_LEG_R
			elif absf(dx) > ARM_OUT * _k + js[y]:
				id = P_SIDE_L if dx < 0.0 else P_SIDE_R
			elif absf(dx) > ARM_IN * _k + js[y]:
				id = P_ARM_L if dx < 0.0 else P_ARM_R
			lab[y * w + x] = id
			count[id] += 1
	if hat_rows > 0 and horns:
		_split_horns(img, lab, w, h, img.get_used_rect().position.y, hat_rows)
		for i in lab.size():
			if lab[i] == P_HAT:
				count[P_HEAD] -= 1
				count[P_HAT] += 1
	elif hat_rows > 0:
		var top: int = img.get_used_rect().position.y
		for y in range(top, mini(top + hat_rows, h)):
			for x in w:
				if lab[y * w + x] == P_HEAD:
					lab[y * w + x] = P_HAT
					count[P_HEAD] -= 1
					count[P_HAT] += 1
	for i in lab.size():
		if lab[i] >= 0 and count[lab[i]] < 5:
			lab[i] = P_TORSO
	_n_labels = N_PARTS
	_split_head_components(lab, w, h, P_HEAD)
	_split_head_components(lab, w, h, P_HAT)
	_tops.resize(_n_labels)
	_tops.fill(9999)
	for i in lab.size():
		if lab[i] >= 0:
			_tops[lab[i]] = mini(_tops[lab[i]], floori(float(i) / float(w)))
	return lab


func _split_head_components(lab: PackedInt32Array, w: int, h: int, label: int) -> void:
	var seen := PackedByteArray()
	seen.resize(w * h)
	var comps: Array = []
	for i in lab.size():
		if lab[i] != label or seen[i] == 1:
			continue
		var comp := PackedInt32Array()
		var stack: Array[int] = [i]
		seen[i] = 1
		while not stack.is_empty():
			var k: int = stack.pop_back()
			comp.append(k)
			var kx: int = k % w
			var ky: int = floori(float(k) / float(w))
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var nx: int = kx + dx
					var ny: int = ky + dy
					if nx < 0 or ny < 0 or nx >= w or ny >= h:
						continue
					var nk: int = ny * w + nx
					if seen[nk] == 0 and lab[nk] == label:
						seen[nk] = 1
						stack.append(nk)
		comps.append(comp)
	comps.sort_custom(func(a: PackedInt32Array, b: PackedInt32Array) -> bool: return a.size() > b.size())
	for ci in range(1, comps.size()):
		var comp: PackedInt32Array = comps[ci]
		var side := -1
		for k in comp:
			var kx: int = k % w
			var ky: int = floori(float(k) / float(w))
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var nx: int = kx + dx
					var ny: int = ky + dy
					if nx >= 0 and ny >= 0 and nx < w and ny < h:
						var o: int = lab[ny * w + nx]
						if o == P_SIDE_L or o == P_SIDE_R:
							side = o
		var new_id: int
		if side >= 0:
			new_id = side
		elif comp.size() >= 5:
			new_id = _n_labels
			_n_labels += 1
		else:
			continue
		for k in comp:
			lab[k] = new_id


func _split_horns(img: Image, lab: PackedInt32Array, w: int, h: int, top: int, rows: int) -> void:
	var head := PackedByteArray()
	head.resize(w * h)
	for i in lab.size():
		if lab[i] == P_HEAD:
			head[i] = 1
	var m: PackedByteArray = head.duplicate()
	for k in 2:
		m = _morph(m, w, h, true, head)
	for k in 2:
		m = _morph(m, w, h, false, head)
	var lim: int = mini(top + rows, h)
	var horn := PackedByteArray()
	horn.resize(w * h)
	var pal := {}
	var deep := -1
	for y in range(top, lim):
		for x in w:
			var i: int = y * w + x
			if head[i] == 1 and m[i] == 0:
				horn[i] = 1
				deep = maxi(deep, y)
				var c: Color = img.get_pixel(x, y)
				if c.h >= 0.04 and c.h <= 0.13 and c.s >= 0.3 and c.v >= 0.3:
					pal[c.to_rgba32()] = true
	if deep < 0:
		return
	var front: Array[int] = []
	for i in horn.size():
		if horn[i] == 1 and pal.has(img.get_pixel(i % w, floori(float(i) / float(w))).to_rgba32()):
			front.append(i)
	for step in 3:
		var nxt: Array[int] = []
		for k in front:
			var kx: int = k % w
			var ky: int = floori(float(k) / float(w))
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var nx: int = kx + dx
					var ny: int = ky + dy
					if nx < 0 or ny < 0 or nx >= w or ny > deep:
						continue
					var n: int = ny * w + nx
					if head[n] == 1 and horn[n] == 0 and pal.has(img.get_pixel(nx, ny).to_rgba32()):
						horn[n] = 1
						nxt.append(n)
		front = nxt
	for it in 3:
		var add: Array[int] = []
		for y in range(top, mini(deep + 1, lim)):
			for x in w:
				var i: int = y * w + x
				if head[i] == 0 or horn[i] == 1:
					continue
				var keep := 0
				var touch := false
				for dy in range(-1, 2):
					for dx in range(-1, 2):
						var nx: int = x + dx
						var ny: int = y + dy
						if (dx == 0 and dy == 0) or nx < 0 or ny < 0 or nx >= w or ny >= h:
							continue
						var n: int = ny * w + nx
						if head[n] == 1:
							if horn[n] == 1:
								touch = true
							else:
								keep += 1
				if touch and keep <= 2:
					add.append(i)
		if add.is_empty():
			break
		for i in add:
			horn[i] = 1
	for i in lab.size():
		if horn[i] == 1:
			lab[i] = P_HAT


static func _morph(src: PackedByteArray, w: int, h: int, erode: bool, mask: PackedByteArray) -> PackedByteArray:
	var out := PackedByteArray()
	out.resize(w * h)
	for y in h:
		for x in w:
			var i: int = y * w + x
			if (erode and src[i] == 0) or (not erode and mask[i] == 0):
				continue
			var hit := erode
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var nx: int = x + dx
					var ny: int = y + dy
					var on: bool = nx >= 0 and ny >= 0 and nx < w and ny < h and src[ny * w + nx] == 1
					if erode and not on:
						hit = false
					elif not erode and on:
						hit = true
			if hit:
				out[i] = 1
	return out


func _interior(img: Image, x: int, y: int) -> bool:
	for d: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var nx: int = x + d.x
		var ny: int = y + d.y
		if nx < 0 or ny < 0 or nx >= img.get_width() or ny >= img.get_height() or img.get_pixel(nx, ny).a < 0.5:
			return false
	return true


func _deaden(img: Image, with_stains: bool) -> void:
	var skin: Array[Vector2i] = []
	for y in img.get_height():
		for x in img.get_width():
			var c: Color = img.get_pixel(x, y)
			if c.a < 0.5 or c.h > 0.12 or c.s < 0.15 or c.s > 0.7 or c.v < 0.42:
				continue
			var l: float = c.get_luminance()
			img.set_pixel(x, y, c.lerp(Color(l * 0.94, l * 1.03, l * 0.97, c.a), 0.6))
			skin.append(Vector2i(x, y))
	if not with_stains:
		return
	var inner: Array[Vector2i] = []
	for p in skin:
		if _interior(img, p.x, p.y):
			inner.append(p)
	if inner.is_empty():
		return
	var p0: Vector2i = inner[_rng.randi() % inner.size()]
	img.set_pixel(p0.x, p0.y, CLOT)
	var p1: Vector2i = p0 + Vector2i(1 if _rng.randf() < 0.5 else -1, 0)
	if _interior(img, p1.x, p1.y):
		img.set_pixel(p1.x, p1.y, CLOT)
	for d in _rng.randi_range(1, 2):
		if _interior(img, p0.x, p0.y + d + 1):
			img.set_pixel(p0.x, p0.y + d, FRESH)
	var p2: Vector2i = inner[_rng.randi() % inner.size()]
	if Vector2(p2).distance_to(Vector2(p0)) > 2.5:
		img.set_pixel(p2.x, p2.y, CLOT)


func _is_cut(lab: PackedInt32Array, x: int, y: int, id: int, w: int, h: int) -> bool:
	for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var nx: int = x + d.x
		var ny: int = y + d.y
		if nx < 0 or ny < 0 or nx >= w or ny >= h:
			continue
		var o: int = lab[ny * w + nx]
		if o < 0 or o == id:
			continue
		if _variant == V_DIKEY:
			if (id == P_HALF_L and o == P_HALF_R) or (id == P_HALF_R and o == P_HALF_L):
				return true
			continue
		if _variant == V_KIYMA:
			if id >= CHUNK_BASE and o >= CHUNK_BASE and (d == Vector2i(-1, 0) or d == Vector2i(0, -1)):
				return true
			continue
		if _variant == V_BEL and id == P_TORSO and o == P_LOWER:
			return true
		if _variant == V_KAFA_PATLAR and id == P_TORSO and o >= CHUNK_BASE:
			return true
		if (id == P_HEAD and o == P_TORSO) or (id == P_TORSO and o == P_HEAD):
			return true
		if (id == P_LEG_L or id == P_LEG_R) and o == P_TORSO:
			return true
		if (id == P_ARM_L or id == P_ARM_R) and o == P_TORSO and y <= _tops[id] + 1:
			return true
	return false


func _build_parts(img: Image, lab: PackedInt32Array, ref: Vector2) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var boxes := {}
	for y in h:
		for x in w:
			var lid: int = lab[y * w + x]
			if lid < 0:
				continue
			if boxes.has(lid):
				boxes[lid] = (boxes[lid] as Rect2i).expand(Vector2i(x, y)).expand(Vector2i(x + 1, y + 1))
			else:
				boxes[lid] = Rect2i(x, y, 1, 1)
	var ids: Array = boxes.keys()
	ids.sort()
	for id: int in ids:
		var r: Rect2i = boxes[id]
		var pi := Image.create(r.size.x, r.size.y, false, Image.FORMAT_RGBA8)
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				if lab[y * w + x] != id:
					continue
				var c: Color = img.get_pixel(x, y)
				if _is_cut(lab, x, y, id, w, h):
					c = CUT
				pi.set_pixel(x - r.position.x, y - r.position.y, c)
		if id == P_HEAD:
			_deaden(pi, true)
		elif id in [P_ARM_L, P_ARM_R, P_LEG_L, P_LEG_R]:
			_deaden(pi, false)
		var center := Vector2(r.position) + Vector2(r.size) * 0.5
		var b := _new_body(pi, Vector2(center.x - ref.x, 0.0), ref.y - center.y)
		b["part"] = id
		var nat: Vector2 = NATURAL[id] if id < NATURAL.size() else Vector2.UP
		var dir: Vector2
		var speed: float
		var vz: float
		if _mode == Mode.HIT:
			dir = _hit_dir.rotated(_rng.randf_range(-1.1, 1.1))
			speed = _rng.randf_range(18.0, 68.0) * _ks
			vz = _rng.randf_range(45.0, 90.0)
		else:
			dir = nat.normalized().rotated(_rng.randf_range(-0.4, 0.4))
			speed = _rng.randf_range(30.0, 52.0)
			vz = _rng.randf_range(70.0, 100.0)
		match id:
			P_HEAD:
				vz += 10.0
			P_TORSO:
				speed *= 0.35
				vz *= 0.55
			P_LEG_L, P_LEG_R:
				vz *= 0.65
		if id == P_HAT or id >= N_PARTS:
			speed = _rng.randf_range(20.0, 50.0)
			vz = _rng.randf_range(85.0, 115.0)
		b["v"] = dir * speed
		b["vz"] = vz
		b["leak"] = (3.0 if id == P_TORSO else 2.0) * _pool_mul
		_bodies.append(b)


func _new_body(img: Image, p: Vector2, z: float) -> Dictionary:
	var texs: Array = []
	var sizes: Array = []
	var imgs: Array = []
	var cur := img.duplicate() as Image
	for q in 4:
		texs.append(ImageTexture.create_from_image(cur))
		if keep_images:
			imgs.append(cur)
		sizes.append(Vector2(cur.get_size()))
		cur = cur.duplicate() as Image
		cur.rotate_90(CLOCKWISE)
	return {"texs": texs, "imgs": imgs, "sizes": sizes, "p": p, "z": z, "v": Vector2.ZERO, "vz": 0.0,
		"rot": 0.0, "spin": _rng.randf_range(9.0, 16.0) * (1.0 if _rng.randf() < 0.5 else -1.0),
		"air": true, "rest": false, "leak": 0.0}


static func organ_image(kind: String) -> Image:
	var spec: Array = ORGANS[kind]
	var rows: Array = spec[0]
	var cols: Array = spec[1]
	var fw: int = String(rows[0]).length()
	var fh: int = rows.size()
	var img := Image.create(fw + 2, fh + 2, false, Image.FORMAT_RGBA8)
	for y in fh:
		var row: String = rows[y]
		for x in fw:
			var ch: String = row[x]
			if ch == ".":
				continue
			img.set_pixel(x + 1, y + 1, cols["abc".find(ch)])
	var out := img.duplicate() as Image
	for y in img.get_height():
		for x in img.get_width():
			if img.get_pixel(x, y).a > 0.0:
				continue
			var near := false
			for dy in range(-1, 2):
				for dx in range(-1, 2):
					var nx := x + dx
					var ny := y + dy
					if nx >= 0 and ny >= 0 and nx < img.get_width() and ny < img.get_height() and img.get_pixel(nx, ny).a > 0.0:
						near = true
			if near:
				out.set_pixel(x, y, BONE_OUTLINE if kind == "kemik" or kind == "kafatasi" else OUTLINE)
	return out


func _spawn_organs() -> void:
	var list: Array[String] = ORGAN_LIST_HIT if _mode == Mode.HIT else ORGAN_LIST_BOOM
	match _variant:
		V_KAFA, V_KAFA_PATLAR:
			list = []
		V_BEL:
			list = ["bagirsak", "et", "parca"]
		V_DIKEY:
			list = ["bagirsak", "et", "kemik", "ciger"]
		V_KIYMA:
			list = ["bagirsak", "et", "parca", "parca", "kemik"]
	if _has_organs_opt:
		var swapped: Array[String] = []
		for j in list.size():
			if not _organs_opt.is_empty():
				swapped.append(String(_organs_opt[j % _organs_opt.size()]))
		list = swapped
	var slow: float = 0.4 if _variant == V_DIKEY else 1.0
	for i in list.size():
		var b := _new_body(organ_image(list[i]), Vector2(_rng.randf_range(-2.0, 2.0), 0.0), TORSO_Z - 1.0)
		var dir: Vector2
		if _mode == Mode.HIT:
			dir = _hit_dir.rotated(_rng.randf_range(-1.0, 1.0))
		else:
			dir = Vector2.from_angle(TAU * (float(i) + _rng.randf_range(-0.3, 0.3)) / float(list.size()))
		b["v"] = dir * _rng.randf_range(18.0, 46.0) * slow * _ks
		b["vz"] = _rng.randf_range(40.0, 80.0) * (0.5 if slow < 1.0 else 1.0)
		b["leak"] = (1.0 if list[i] != "kemik" else 0.0) * _pool_mul
		b["organ"] = list[i]
		_bodies.append(b)


func _spawn_drops() -> void:
	var n: int = 8 if _mode == Mode.HIT else 12
	if _variant == V_KIYMA:
		n = 18
	elif _variant == V_KAFA or _variant == V_KAFA_PATLAR:
		n = 3
	n = roundi(float(n) * _drops_mul)
	for i in n:
		var dir: Vector2
		if _mode == Mode.HIT:
			dir = _hit_dir.rotated(_rng.randf_range(-0.8, 0.8))
		else:
			dir = Vector2.from_angle(_rng.randf() * TAU)
		_drops.append({"p": Vector2(_rng.randf_range(-3.0, 3.0), 0.0), "z": TORSO_Z + _rng.randf_range(-3.0, 3.0),
			"v": dir * (_rng.randf_range(35.0, 85.0) if _mode == Mode.HIT else _rng.randf_range(25.0, 65.0)) * _ks,
			"vz": _rng.randf_range(20.0, 75.0)})


const ROPE_SEG := 2.0
const ROPE_DARK := Color8(150, 58, 78)
const ROPE_MID := Color8(204, 100, 118)
const ROPE_LIGHT := Color8(238, 152, 160)

var _ropes: Array = []


func _find_body(key: String, value: Variant) -> Dictionary:
	for b: Dictionary in _bodies:
		if b.has(key) and b[key] == value:
			return b
	return {}


func _spawn_ropes() -> void:
	if not _ropes_on:
		return
	var torso := _find_body("part", P_TORSO)
	var pairs: Array = []
	match _variant:
		V_KLASIK:
			pairs.append([torso, _find_body("organ", "bagirsak"), _rng.randf_range(24.0, 34.0)])
			if _rng.randf() < 0.5:
				pairs.append([torso, _find_body("part", P_HEAD), _rng.randf_range(18.0, 26.0)])
			else:
				pairs.append([torso, _find_body("organ", "et"), _rng.randf_range(20.0, 30.0)])
		V_KAFA:
			if _rng.randf() < 0.5:
				pairs.append([torso, _find_body("part", P_HEAD), _rng.randf_range(14.0, 20.0)])
		V_BEL:
			pairs.append([torso, _find_body("part", P_LOWER), _rng.randf_range(20.0, 28.0)])
			pairs.append([torso, _find_body("organ", "bagirsak"), _rng.randf_range(16.0, 24.0)])
		V_DIKEY:
			var hl := _find_body("part", P_HALF_L)
			var half_h: float = (hl["sizes"][0] as Vector2).y if not hl.is_empty() else 30.0
			pairs.append([hl, _find_body("part", P_HALF_R), half_h + _rng.randf_range(4.0, 8.0)])
			pairs.append([_find_body("part", P_HALF_R), _find_body("organ", "bagirsak"), _rng.randf_range(10.0, 16.0)])
	for pr: Array in pairs:
		torso = pr[0]
		var other: Dictionary = pr[1]
		if torso.is_empty() or other.is_empty():
			continue
		if other.has("organ"):
			other["v"] = (other["v"] as Vector2) * 1.5
		var length: float = float(pr[2]) * _ks
		var n: int = maxi(int(length / ROPE_SEG), 4)
		var pos := PackedVector3Array()
		var prev := PackedVector3Array()
		var a3 := _body3(torso)
		var b3 := _body3(other)
		for i in n + 1:
			var q: Vector3 = a3.lerp(b3, float(i) / float(n))
			pos.append(q)
			var v := Vector3(_rng.randf_range(-25.0, 25.0), _rng.randf_range(-25.0, 25.0), _rng.randf_range(15.0, 55.0))
			prev.append(q - v * DT)
		_ropes.append({"a": torso, "b": other, "len": length, "seg": length / float(n), "pos": pos, "prev": prev})


static func _body3(b: Dictionary) -> Vector3:
	var p: Vector2 = b["p"]
	return Vector3(p.x, p.y, b["z"])


func _step_ropes(dt: float) -> void:
	for r: Dictionary in _ropes:
		var a: Dictionary = r["a"]
		var b: Dictionary = r["b"]
		var a3 := _body3(a)
		var b3 := _body3(b)
		var d: Vector3 = b3 - a3
		var dist: float = d.length()
		var length: float = r["len"]
		if dist > length and dist > 0.001 and not b.has("heavy"):
			var nrm: Vector3 = d / dist
			b3 = a3 + nrm * length
			b["p"] = Vector2(b3.x, b3.y)
			b["z"] = maxf(b3.z, 0.0)
			var vel := Vector3((b["v"] as Vector2).x, (b["v"] as Vector2).y, b["vz"])
			var out: float = vel.dot(nrm)
			if out > 0.0:
				vel -= nrm * out
				b["v"] = Vector2(vel.x, vel.y)
				b["vz"] = vel.z
		var pos: PackedVector3Array = r["pos"]
		var prev: PackedVector3Array = r["prev"]
		var n: int = pos.size() - 1
		for i in range(1, n):
			var q: Vector3 = pos[i]
			var v: Vector3 = q - prev[i]
			if q.z <= 0.01:
				v.x *= 0.7
				v.y *= 0.7
			prev[i] = q
			q += v + Vector3(0.0, 0.0, -GRAV * dt * dt)
			if q.z < 0.0:
				q.z = 0.0
			pos[i] = q
		pos[0] = _body3(a)
		pos[n] = _body3(b)
		var seg: float = r["seg"]
		for it in 6:
			for i in n:
				var dd: Vector3 = pos[i + 1] - pos[i]
				var l: float = dd.length()
				if l <= seg or l < 0.0001:
					continue
				var corr: Vector3 = dd * ((l - seg) / l)
				if i == 0:
					pos[i + 1] -= corr
				elif i + 1 == n:
					pos[i] += corr
				else:
					pos[i] += corr * 0.5
					pos[i + 1] -= corr * 0.5
		r["pos"] = pos
		r["prev"] = prev


func _draw_rope(r: Dictionary, a: float) -> void:
	var pos: PackedVector3Array = r["pos"]
	var px := {}
	var order: Array[Vector2] = []
	for i in pos.size() - 1:
		var p0 := Vector2(pos[i].x, pos[i].y - pos[i].z).round()
		var p1 := Vector2(pos[i + 1].x, pos[i + 1].y - pos[i + 1].z).round()
		var steps: int = maxi(int(maxf(absf(p1.x - p0.x), absf(p1.y - p0.y))), 1)
		for s in steps + 1:
			var q: Vector2 = p0.lerp(p1, float(s) / float(steps)).round()
			if not px.has(q):
				px[q] = true
				order.append(q)
	var fill := {}
	for q in order:
		for o in [Vector2(0, 0), Vector2(1, 0), Vector2(0, 1), Vector2(1, 1)]:
			fill[q + o] = true
	var edge := Color(OUTLINE, a)
	var drawn := {}
	for q: Vector2 in fill:
		for o in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			var e: Vector2 = q + o
			if not fill.has(e) and not drawn.has(e):
				drawn[e] = true
				draw_rect(Rect2(e, Vector2.ONE), edge)
	var dark := Color(ROPE_DARK, a)
	for q: Vector2 in fill:
		draw_rect(Rect2(q, Vector2.ONE), dark if not fill.has(q + Vector2(0, 1)) else Color(ROPE_MID, a))
	for k in range(0, order.size(), 3):
		draw_rect(Rect2(order[k], Vector2.ONE), Color(ROPE_LIGHT, a))


func _impact_snd(db: float) -> void:
	if _snd_impacts >= SND_MAX_IMPACTS:
		return
	_snd_impacts += 1
	_play_snd(SND_IMPACT, db)


func _play_snd(pool: Array[AudioStream], db: float) -> void:
	if pool.is_empty():
		return
	var stream: AudioStream = pool[_snd_rng.randi() % pool.size()]
	var pitch: float = _snd_rng.randf_range(0.92, 1.08)
	if not auto_run or not is_inside_tree() or DisplayServer.get_name() == "headless":
		return
	var asp := AudioStreamPlayer2D.new()
	asp.stream = stream
	asp.volume_db = db
	asp.pitch_scale = pitch
	asp.max_distance = SND_DISTANCE
	add_child(asp)
	asp.finished.connect(asp.queue_free)
	asp.play()


static func pick_variant(rng: RandomNumberGenerator) -> int:
	var total := 0.0
	for wgt in VARIANT_WEIGHTS:
		total += wgt
	var r: float = rng.randf() * total
	for i in VARIANT_WEIGHTS.size():
		r -= VARIANT_WEIGHTS[i]
		if r < 0.0:
			return i
	return V_KLASIK


func _is_body_label(v: int) -> bool:
	return v >= 0 and v != P_HAT and not (v >= N_PARTS and v < CHUNK_BASE)


func _apply_variant_labels(lab: PackedInt32Array, w: int, h: int, cx: float) -> void:
	match _variant:
		V_KAFA, V_KAFA_PATLAR:
			for i in lab.size():
				if _is_body_label(lab[i]) and lab[i] != P_HEAD:
					lab[i] = P_TORSO
			if _variant == V_KAFA_PATLAR:
				_chunk(lab, w, h, 3, func(v: int) -> bool: return v == P_HEAD)
		V_BEL:
			for i in lab.size():
				if lab[i] == P_LEG_R:
					lab[i] = P_LOWER
				elif _is_body_label(lab[i]) and lab[i] != P_LOWER:
					lab[i] = P_TORSO
		V_DIKEY:
			var jag := _jag(h)
			for y in h:
				for x in w:
					var i: int = y * w + x
					if _is_body_label(lab[i]):
						lab[i] = P_HALF_L if float(x) + 0.5 + jag[y] * 0.5 < cx else P_HALF_R
		V_KIYMA:
			_chunk(lab, w, h, _chunk_g, func(v: int) -> bool: return _is_body_label(v))


func _chunk(lab: PackedInt32Array, w: int, h: int, g: int, sel: Callable) -> void:
	var ox := _jag(h)
	var oy := _jag(w)
	var ids := {}
	var count := {}
	var next_id := CHUNK_BASE
	for y in h:
		for x in w:
			var i: int = y * w + x
			if not sel.call(lab[i]):
				continue
			var key := Vector2i(floori((float(x) + ox[y]) / float(g)), floori((float(y) + oy[x]) / float(g)))
			if not ids.has(key):
				ids[key] = next_id
				next_id += 1
			lab[i] = ids[key]
			count[lab[i]] = int(count.get(lab[i], 0)) + 1
	for i in lab.size():
		if lab[i] >= CHUNK_BASE and int(count[lab[i]]) < 3:
			lab[i] = -1
	_n_labels = maxi(_n_labels, next_id)


func _set_topple(b: Dictionary, delay: float, sgn: float) -> void:
	var sz: Vector2 = b["sizes"][0]
	b["topple"] = {"delay": delay, "dur": _rng.randf_range(0.4, 0.55), "sign": sgn, "ang": 0.0,
		"pivot": Vector2((b["p"] as Vector2).x, (b["p"] as Vector2).y), "h": sz.y}
	b["z"] = sz.y * 0.5
	b["v"] = Vector2.ZERO
	b["vz"] = 0.0
	b["air"] = false
	b["heavy"] = true


func _step_topple(b: Dictionary) -> void:
	var tp: Dictionary = b["topple"]
	var tt: float = _t - float(tp["delay"])
	if tt < 0.0:
		return
	var k: float = clampf(tt / float(tp["dur"]), 0.0, 1.0)
	var sgn: float = tp["sign"]
	var ang: float = k * k * PI * 0.5 * sgn
	tp["ang"] = ang
	var pv: Vector2 = tp["pivot"]
	var hh: float = tp["h"]
	var scr: Vector2 = pv + Vector2(0.0, -hh * 0.5).rotated(ang)
	b["p"] = Vector2(scr.x, pv.y)
	b["z"] = maxf(pv.y - scr.y, 0.0)
	if k >= 1.0:
		b.erase("topple")
		b["p"] = pv + Vector2(sgn * hh * 0.5, 0.0)
		b["z"] = 0.0
		b["rot"] = sgn * PI * 0.5
		b["rest"] = true
		b["air"] = false
		_splat(b["p"], true)
		_decals.append({"p": (b["p"] as Vector2).round(), "r": 0.0, "max": 3.0, "grow": 2.5, "discs": []})
		_impact_snd(-10.0)


func _step_fountains() -> void:
	for f: Dictionary in _fountains:
		if _t >= float(f["until"]) or _t < float(f["next"]):
			continue
		f["next"] = float(f["next"]) + 0.05
		var body: Dictionary = f["body"]
		var sz: Vector2 = body["sizes"][0]
		var top_z: float = float(body["z"]) + sz.y * 0.5
		var fade: float = 1.0 - clampf(_t / float(f["until"]), 0.0, 1.0) * 0.6
		for k in 2:
			var dir := Vector2.from_angle(_rng.randf() * TAU)
			_drops.append({"p": (body["p"] as Vector2) + Vector2(_rng.randf_range(-1.0, 1.0), 0.0), "z": top_z,
				"v": dir * _rng.randf_range(6.0, 22.0) + _hit_dir * 6.0, "vz": _rng.randf_range(70.0, 115.0) * fade})


func _apply_variant_motion() -> void:
	var side: float = signf(_hit_dir.x) if absf(_hit_dir.x) > 0.2 else (1.0 if _rng.randf() < 0.5 else -1.0)
	match _variant:
		V_KAFA, V_KAFA_PATLAR:
			var body := _find_body("part", P_TORSO)
			var head := _find_body("part", P_HEAD)
			if not head.is_empty():
				head["v"] = _hit_dir.rotated(_rng.randf_range(-0.5, 0.5)) * _rng.randf_range(25.0, 45.0) * _ks
				head["vz"] = _rng.randf_range(120.0, 150.0)
				head["spin"] = _rng.randf_range(14.0, 20.0) * (1.0 if _rng.randf() < 0.5 else -1.0)
			for b: Dictionary in _bodies:
				if int(b.get("part", -1)) >= CHUNK_BASE:
					b["v"] = Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(15.0, 55.0)
					b["vz"] = _rng.randf_range(60.0, 120.0)
			if not body.is_empty():
				var stand: float = _rng.randf_range(0.6, 0.9)
				_set_topple(body, stand, side)
				_fountains.append({"body": body, "until": stand + 0.1, "next": 0.0})
		V_BEL:
			var upper := _find_body("part", P_TORSO)
			var lower := _find_body("part", P_LOWER)
			if not upper.is_empty():
				upper["v"] = _hit_dir.rotated(_rng.randf_range(-0.4, 0.4)) * _rng.randf_range(25.0, 45.0) * _ks
				upper["vz"] = _rng.randf_range(60.0, 85.0)
				upper["spin"] = _rng.randf_range(8.0, 12.0) * side
			if not lower.is_empty():
				_set_topple(lower, _rng.randf_range(0.35, 0.6), -side if _rng.randf() < 0.5 else side)
		V_DIKEY:
			var l := _find_body("part", P_HALF_L)
			var r := _find_body("part", P_HALF_R)
			var delay: float = _rng.randf_range(0.15, 0.3)
			if not l.is_empty():
				_set_topple(l, delay, -1.0)
			if not r.is_empty():
				_set_topple(r, delay + _rng.randf_range(0.0, 0.12), 1.0)
		V_KIYMA:
			for b: Dictionary in _bodies:
				if int(b.get("part", -1)) >= CHUNK_BASE:
					b["v"] = _hit_dir.rotated(_rng.randf_range(-1.3, 1.3)) * _rng.randf_range(20.0, 80.0) * _ks
					b["vz"] = _rng.randf_range(40.0, 110.0)


func _splat(p: Vector2, big: bool) -> void:
	var discs: Array = [[Vector2.ZERO, _rng.randi_range(1, 2) if big else 1]]
	if big and _rng.randf() < 0.5:
		discs.append([Vector2(_rng.randi_range(-3, 3), _rng.randi_range(-2, 2)), 1])
	_decals.append({"p": p.round(), "r": 0.0, "max": 0.0, "grow": 0.0, "discs": discs})


func _step(dt: float) -> void:
	_t += dt
	_step_fountains()
	for b: Dictionary in _bodies:
		if b.has("topple"):
			_step_topple(b)
			continue
		if b["rest"]:
			continue
		b["vz"] -= GRAV * dt
		b["z"] += b["vz"] * dt
		b["p"] += b["v"] * dt
		if b["air"]:
			b["rot"] += b["spin"] * dt
		if b["z"] <= 0.0:
			b["z"] = 0.0
			if b["vz"] < -45.0:
				b["vz"] = -b["vz"] * 0.32
				b["v"] *= 0.5
				b["spin"] *= 0.5
				_splat(b["p"], true)
				if b.has("part") and int(b["part"]) < CHUNK_BASE and not b.has("thud"):
					b["thud"] = true
					_impact_snd(-14.0)
			else:
				b["vz"] = 0.0
				b["air"] = false
				var sp: float = maxf((b["v"] as Vector2).length() - 240.0 * dt, 0.0)
				if sp <= 0.5:
					b["rest"] = true
					if b["leak"] > 0.0:
						_decals.append({"p": (b["p"] as Vector2).round(), "r": 0.0, "max": b["leak"], "grow": 2.5, "discs": []})
				else:
					b["v"] = (b["v"] as Vector2).normalized() * sp
	_step_ropes(dt)
	for i in range(_drops.size() - 1, -1, -1):
		var d: Dictionary = _drops[i]
		d["vz"] -= GRAV * dt
		d["z"] += d["vz"] * dt
		d["p"] += d["v"] * dt
		if d["z"] <= 0.0:
			_splat(d["p"], false)
			_drops.remove_at(i)
	for dc: Dictionary in _decals:
		if dc["max"] > 0.0 and dc["r"] < dc["max"]:
			dc["r"] = minf(dc["r"] + dc["grow"] * dt, dc["max"])


func _alpha() -> float:
	if _t < fade_at or _holder != null:
		return 1.0
	var k: float = clampf((_t - fade_at) / fade_len, 0.0, 1.0)
	return 1.0 - ceilf(k * 4.0) / 4.0


func _ellipse(c: Vector2, rx: int, ry: int, col: Color) -> void:
	var cc := c.round()
	if rx <= 0:
		draw_rect(Rect2(cc, Vector2.ONE), col)
		return
	for dy in range(-ry, ry + 1):
		var k: float = 1.0 - pow(float(dy) / (float(ry) + 0.5), 2.0)
		var hw: int = int(floorf(float(rx) * sqrt(maxf(k, 0.0)) + 0.5))
		draw_rect(Rect2(cc.x - hw, cc.y + dy, 2 * hw + 1, 1), col)


func _draw() -> void:
	if _t < 0.0:
		return
	var a := _alpha()
	if a <= 0.0:
		return
	var blood_d := Color(BLOOD_D, 0.9 * a)
	for dc: Dictionary in _decals:
		if dc["max"] > 0.0:
			var r: int = int(dc["r"])
			if r >= 1:
				_ellipse(dc["p"], r, maxi(int(r * 0.6), 1), blood_d)
		for dsc: Array in dc["discs"]:
			var rr: int = dsc[1]
			_ellipse((dc["p"] as Vector2) + (dsc[0] as Vector2), rr, rr, blood_d)
	for b: Dictionary in _bodies:
		if b["z"] > 0.5:
			var sz: Vector2 = b["sizes"][0]
			var rx: int = maxi(int(maxf(sz.x, sz.y) * 0.3), 1)
			_ellipse(b["p"], rx, maxi(int(rx * 0.5), 1), Color(0, 0, 0, 0.2 * a * clampf(1.0 - b["z"] / 60.0, 0.4, 1.0)))
	for r: Dictionary in _ropes:
		_draw_rope(r, a)
	var order: Array = _bodies.duplicate()
	order.sort_custom(func(p: Dictionary, q: Dictionary) -> bool: return p["p"].y < q["p"].y)
	var mod := Color(1, 1, 1, a)
	for b: Dictionary in order:
		if b.has("topple") and _t >= float(b["topple"]["delay"]):
			var tp: Dictionary = b["topple"]
			var sz0: Vector2 = b["sizes"][0]
			draw_set_transform((tp["pivot"] as Vector2).round(), float(tp["ang"]), Vector2.ONE)
			draw_texture(b["texs"][0], Vector2(-sz0.x * 0.5, -sz0.y).round(), mod)
			draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			continue
		var q: int = posmod(int(roundf(b["rot"] / (PI * 0.5))), 4)
		var sz: Vector2 = b["sizes"][q]
		var c: Vector2 = (b["p"] as Vector2) + Vector2(0.0, -b["z"])
		draw_texture(b["texs"][q], (c - sz * 0.5).round(), mod)
	for d: Dictionary in _drops:
		var hp: Vector2 = ((d["p"] as Vector2) + Vector2(0.0, -d["z"])).round()
		var vel := Vector2((d["v"] as Vector2).x, (d["v"] as Vector2).y - d["vz"])
		var tail: Vector2 = (hp - vel.normalized()).round()
		draw_rect(Rect2(tail, Vector2.ONE), Color(BLOOD, a))
		draw_rect(Rect2(hp, Vector2.ONE), Color(BLOOD_L, a))
	if _t < 0.16:
		var k: float = _t / 0.16
		var al: float = 0.85 if k < 0.4 else (0.5 if k < 0.7 else 0.25)
		var off: Vector2 = _hit_dir * 3.0 if _mode == Mode.HIT else Vector2.ZERO
		var r: int = int(lerpf(3.0, 9.0, k))
		_ellipse(Vector2(0.0, -TORSO_Z) + off, r, r, Color(BLOOD_L, al))
