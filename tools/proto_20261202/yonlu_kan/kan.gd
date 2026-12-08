extends Node2D

## YÖNLÜ KAN prototipi (2026-12-02, kullanıcı: "kan efekti vurulan yerin tersine doğru darbe yiyip uzağa kan sıçratıyormuş
## gibi olsun ve yerde daha uzun süre kalsın"). Oyuna bağlı DEĞİL; yakala.gd hücrelerinde elle ilerletilir (advance).
## Birim = karakter sanat pikseli, (0,0) = ayak ortası. Palet ground_blood.gd ile aynı (C_BODY / C_RIM / C_LIP / C_CLOT).
##   NOW  = şimdiki ground_blood.gd (her yöne 4-7 damla, 5-15 px, 8 sn + 2,5 sn sönme) - karşılaştırma için.
##   FAN  = A Geniş Yelpaze: darbenin tersine ±35° koni, 14-18 damla 8-44 px; yakın damla iri, uzak damla ince + kuyruklu.
##   JET  = B Uzun Fışkırma: dar ±12° hat, 10-12 damla 12-58 px, ucunda iri leke + birkaç yan sıçrama; ayaktan uzun sürtme izi.
## Yeni ikisinde yer lekesi 25 sn kalır (koyulaşarak), sonra 3 sn'de söner. Dither yok; leke alt kenarı koyu (C_RIM).

enum V { NOW, FAN, JET }

const C_BODY := Color(0.60, 0.08, 0.13)
const C_RIM := Color(0.26, 0.03, 0.06)
const C_LIP := Color(0.74, 0.15, 0.19)
const C_CLOT := Color(0.72, 0.62, 0.66)
const BODY_Z := 13.0 ## damlanın çıktığı yükseklik (gövde ortası, ayaktan yukarı)
const GROUND_Y := 0.75 ## üstten 3/4 bakış: yerdeki dikey mesafe basık

var variant: int = V.FAN
var air: Node2D = null ## havadaki damlalar karakterin ÜSTÜNDE çizilir (yakala.gd sprite'tan sonra ekler)

var _rng := RandomNumberGenerator.new()
var _t := 0.0
var _drops: Array = [] ## {from, to, z0, h, t0, dur, pix, splash, landed, fly}
var _splashes: Array = [] ## {born, px: Dictionary(Vector2i -> sınıf 0 gövde / 1 parlak / 2 koyu)}


func _init() -> void:
	air = Node2D.new()
	air.draw.connect(_draw_air)


func stay_time() -> float:
	return 8.0 if variant == V.NOW else 25.0


func fade_time() -> float:
	return 2.5 if variant == V.NOW else 3.0


## dir = darbenin yönü (saldırgandan kurbana). Kan bu yönde (vurulan yerin tersine) fışkırır.
func hit(dir: Vector2, seed_value: int) -> void:
	_rng.seed = seed_value
	_splashes.append({"born": _t, "px": {}})
	var si: int = _splashes.size() - 1
	var d: Vector2 = dir.normalized()
	match variant:
		V.NOW:
			_hit_now(si)
		V.FAN:
			_hit_fan(si, d)
		V.JET:
			_hit_jet(si, d)


func advance(dt: float) -> void:
	_t += dt
	for dr: Dictionary in _drops:
		if not dr["landed"] and _t >= float(dr["t0"]) + float(dr["dur"]):
			dr["landed"] = true
			var px: Dictionary = _splashes[int(dr["splash"])]["px"]
			for e: Array in dr["pix"]:
				var cur: int = int(px.get(e[0], 0))
				px[e[0]] = maxi(cur, int(e[1])) if px.has(e[0]) else int(e[1])
	queue_redraw()
	air.queue_redraw()


# ---------------------------------------------------------------- şimdiki (ground_blood.gd kopyası)

func _hit_now(si: int) -> void:
	var pool := Vector2i(_rng.randi_range(2, 4), 2)
	var pix: Array = []
	for x in range(-pool.x, pool.x):
		pix.append([Vector2i(x, -1), 0])
		pix.append([Vector2i(x, 0), 2 if x == -pool.x or x == pool.x - 1 else 0])
	pix.append([Vector2i(-pool.x + 2, 0), 1])
	_add_ground(si, pix, 0.0)
	for i in _rng.randi_range(4, 7):
		var ang: float = _rng.randf() * TAU
		var dist: float = _rng.randf_range(5.0, 15.0)
		var hs: float = _rng.randf()
		var sz := Vector2i(2, 2) if hs > 0.8 else (Vector2i(2, 1) if hs > 0.45 else Vector2i(1, 1))
		if hs > 0.93:
			sz = Vector2i(3, 2)
		var to := Vector2(cos(ang) * dist, sin(ang) * dist * 0.5).round()
		var p: Array = []
		for y in sz.y:
			for x in sz.x:
				var cls: int = 0
				if sz == Vector2i(1, 1) or (sz.y >= 2 and y == sz.y - 1 and sz.x >= 2):
					cls = 2
				p.append([Vector2i(to) + Vector2i(x, y), cls])
		if sz.x >= 2 and sz.y >= 2:
			p.append([Vector2i(to), 1])
		_add_drop(si, Vector2.ZERO, to, 10.0, _rng.randf_range(3.0, 7.0), _rng.randf_range(0.16, 0.30), p)


# ---------------------------------------------------------------- A Geniş Yelpaze

func _hit_fan(si: int, d: Vector2) -> void:
	_add_ground(si, _pool(d, _rng.randi_range(2, 3)), 0.0)
	_add_ground(si, _streak(d, _rng.randf_range(9.0, 13.0), 0.35), 0.06)
	var n: int = _rng.randi_range(14, 18)
	for i in n:
		var a: float = deg_to_rad(_rng.randf_range(-35.0, 35.0))
		var dd: Vector2 = d.rotated(a)
		## Merkeze yakın damlalar daha uzağa gider (darbenin itişi).
		var reach: float = 1.0 - absf(a) / deg_to_rad(35.0) * 0.45
		var dist: float = (8.0 + pow(_rng.randf(), 0.8) * 36.0) * reach
		var s: int = 0
		if dist < 16.0:
			s = 3 if _rng.randf() < 0.35 else 2
		elif dist < 28.0:
			s = 2 if _rng.randf() < 0.4 else 1
		else:
			s = 1 if _rng.randf() < 0.5 else 0
		var to: Vector2 = _ground(dd * dist)
		_add_drop(si, _ground(d * 3.0), to, BODY_Z, _rng.randf_range(1.0, 4.0), 0.08 + dist / 220.0, _splat(to, dd, s))


# ---------------------------------------------------------------- B Uzun Fışkırma

func _hit_jet(si: int, d: Vector2) -> void:
	_add_ground(si, _pool(d, _rng.randi_range(2, 3)), 0.0)
	_add_ground(si, _streak(d, _rng.randf_range(16.0, 22.0), 0.5), 0.07)
	var n: int = _rng.randi_range(10, 12)
	var far: float = _rng.randf_range(50.0, 58.0)
	for i in n:
		var k: float = (float(i) + _rng.randf_range(0.0, 0.8)) / float(n)
		var dist: float = lerpf(14.0, far, k)
		var dd: Vector2 = d.rotated(deg_to_rad(_rng.randf_range(-12.0, 12.0) * (1.0 - k * 0.5)))
		var s: int = 3 if i == n - 1 else (1 if _rng.randf() < 0.55 else (2 if k < 0.6 else 0))
		var to: Vector2 = _ground(dd * dist)
		_add_drop(si, _ground(d * 3.0), to, BODY_Z, _rng.randf_range(0.5, 2.5), 0.06 + dist / 260.0, _splat(to, dd, s))
	## Yan sıçramalar: ana hattın iki yanına birkaç ince damla.
	for i in _rng.randi_range(3, 5):
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var dd2: Vector2 = d.rotated(deg_to_rad(side * _rng.randf_range(18.0, 32.0)))
		var dist2: float = _rng.randf_range(10.0, 30.0)
		var to2: Vector2 = _ground(dd2 * dist2)
		_add_drop(si, _ground(d * 3.0), to2, BODY_Z, _rng.randf_range(1.0, 3.0), 0.08 + dist2 / 220.0, _splat(to2, dd2, _rng.randi_range(0, 1)))


# ---------------------------------------------------------------- şekiller

func _ground(v: Vector2) -> Vector2:
	return Vector2(v.x, v.y * GROUND_Y)


func _step(d: Vector2) -> Vector2i:
	return Vector2i(roundi(d.x), roundi(d.y))


## Ayak dibi birikinti, fışkırma yönüne 2 px kaymış.
func _pool(d: Vector2, pw: int) -> Array:
	var c: Vector2i = Vector2i(_ground(d * 2.0).round())
	var out: Array = []
	for x in range(-pw, pw):
		out.append([c + Vector2i(x, -1), 0])
		out.append([c + Vector2i(x, 0), 0])
	out.append([c + Vector2i(-pw + 1, -1), 1])
	return out


## Ayaktan fışkırma yönüne uzanan, incelerek kesik kesik biten sürtme izi.
func _streak(d: Vector2, length: float, wide_frac: float) -> Array:
	var out: Array = []
	var gd: Vector2 = _ground(d).normalized()
	var nrm: Vector2 = Vector2(-gd.y, gd.x)
	if nrm.y < 0.0:
		nrm = -nrm
	var x := 2.0
	while x <= length:
		var k: float = x / length
		var q: Vector2 = gd * x
		if not (k > 0.7 and _rng.randf() < 0.4):
			out.append([Vector2i(q.round()), 0])
			if k < wide_frac:
				out.append([Vector2i((q + nrm).round()), 0])
		x += 0.5
	return out


## Yere çarpan damla: uçuş yönünde uzamış leke + kuyruk (hız ne kadar büyükse o kadar uzun).
func _splat(to: Vector2, dd: Vector2, s: int) -> Array:
	var p: Vector2i = Vector2i(to.round())
	var gd: Vector2 = _ground(dd).normalized()
	var out: Array = []
	match s:
		0:
			out.append([p, 0])
		1:
			out.append([p, 0])
			out.append([p + _step(gd), 0])
		_:
			var wide: bool = absf(gd.x) >= absf(gd.y)
			var w: int = (3 if wide else 2) if s == 3 else 2
			var h: int = (2 if wide else 3) if s == 3 else 2
			var o: Vector2i = p - Vector2i(w / 2, h / 2)
			for y in h:
				for x in w:
					out.append([o + Vector2i(x, y), 0])
			out.append([o, 1])
			var c: Vector2 = Vector2(o) + Vector2(w - 1, h - 1) * 0.5
			var r: float = maxf(w, h) * 0.5 + 0.5
			for i in (3 if s == 3 else 2):
				out.append([Vector2i((c + gd * (r + float(i))).round()), 0])
			if s == 3:
				out.append([Vector2i((c + gd * (r + 5.0 + _rng.randf_range(0.0, 2.0)) + Vector2(-gd.y, gd.x) * _rng.randf_range(-1.5, 1.5)).round()), 0])
	return out


func _add_drop(si: int, from: Vector2, to: Vector2, z0: float, h: float, dur: float, pix: Array) -> void:
	_drops.append({"from": from, "to": to, "z0": z0, "h": h, "t0": _t, "dur": dur, "pix": pix, "splash": si,
		"landed": false, "fly": true})


func _add_ground(si: int, pix: Array, delay: float) -> void:
	_drops.append({"from": Vector2.ZERO, "to": Vector2.ZERO, "z0": 0.0, "h": 0.0, "t0": _t, "dur": delay, "pix": pix,
		"splash": si, "landed": false, "fly": false})


# ---------------------------------------------------------------- çizim

func _splash_mod(sp: Dictionary) -> Color:
	var age: float = _t - float(sp["born"])
	var m: Color = Color.WHITE.lerp(C_CLOT, clampf(age / stay_time(), 0.0, 1.0))
	m.a = 1.0 - clampf((age - stay_time()) / fade_time(), 0.0, 1.0)
	return m


func _draw() -> void:
	for sp: Dictionary in _splashes:
		var m: Color = _splash_mod(sp)
		if m.a <= 0.0:
			continue
		var px: Dictionary = sp["px"]
		for v: Vector2i in px:
			var cls: int = int(px[v])
			var col: Color = C_BODY
			if cls == 1:
				col = C_LIP
			elif cls == 2 or (not px.has(v + Vector2i(0, 1)) and px.has(v - Vector2i(0, 1))):
				col = C_RIM
			draw_rect(Rect2(Vector2(v), Vector2.ONE), col * m)


func _air_pos(dr: Dictionary, k: float) -> Vector2:
	var p: Vector2 = (dr["from"] as Vector2).lerp(dr["to"], k)
	p.y -= float(dr["z0"]) * (1.0 - k) + float(dr["h"]) * sin(k * PI)
	return p


func _draw_air() -> void:
	for dr: Dictionary in _drops:
		if not dr["fly"] or dr["landed"]:
			continue
		var k: float = clampf((_t - float(dr["t0"])) / float(dr["dur"]), 0.0, 1.0)
		## Hızlı damla: başı parlak, arkasında 1 px iz (piksel ızgarasında, boşluksuz).
		var k0: float = maxf(0.0, k - 0.22)
		var a: Vector2 = _air_pos(dr, k0)
		var b: Vector2 = _air_pos(dr, k)
		if a.distance_to(b) > 3.0: ## en fazla 3 px iz: uzun iz "pençe izi" gibi okunuyordu
			a = b + (a - b).normalized() * 3.0
		var steps: int = maxi(1, ceili(a.distance_to(b) * 2.0))
		var seen := {}
		for i in steps + 1:
			var q: Vector2i = Vector2i(a.lerp(b, float(i) / float(steps)).floor())
			if seen.has(q):
				continue
			seen[q] = true
			air.draw_rect(Rect2(Vector2(q), Vector2.ONE), C_BODY)
		air.draw_rect(Rect2(b.floor(), Vector2.ONE), C_LIP)
