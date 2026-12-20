extends Node2D

const Ortak := preload("res://scripts/canlilik/canlilik_ortak.gd")
const AKBABA := preload("res://assets/canlilik/akbaba_golge.png")
const AtmosphereMathScript := preload("res://scripts/atmosphere_math.gd")

const REDRAW_INTERVAL := 1.0 / 30.0
const FADE_SPEED := 0.5
const LIZARDS := 10
const LIZARD_GAP := 8.0
const LIZARD_SCARE := 42.0
const LIZARD_CALM := 110.0
const LIZARD_DART := 0.25
const LIZARD_DIST := 16.0
const LIZARD_DOWN := 10.0
const LIZARD_WAIT := Vector2(10.0, 18.0)
const LIZARD_LEG_FPS := 20.0
## yukarıdan bakış, sağa dönük: T kuyruk, t kuyruk ucu, B gövde, H baş, L bacak
const LIZARD_FRAMES := [
	["..L.L...", "tTBBBBH.", "..L.L..."],
	["...L.L..", "tTBBBBH.", ".L...L.."],
]
const LIZARD_COLORS := {"t": Color(0.36, 0.33, 0.19), "T": Color(0.42, 0.4, 0.22), "B": Color(0.46, 0.46, 0.25),
	"H": Color(0.3, 0.28, 0.15), "L": Color(0.3, 0.26, 0.15)}
const VULTURES := 2
const VULTURE_ALPHA := 0.16
const VULTURE_COLOR := Color(0.12, 0.08, 0.05)
const WEED_LANES := 6
const WEED_SPEED := 34.0
const WEED_WINDY := 1.7
const WEED_REST := Vector2(22.0, 42.0)
const WEED_N := 9
const WEED_FRAMES := 4
const WEED_SRC := [
	"..MDMDM..",
	".DL.M.LD.",
	"MD.LDL..M",
	"D.M...M.D",
	"MLD.L..LM",
	"D....M..D",
	"M..LDL.DM",
	".DL...LD.",
	"..MDMDM..",
]
const WEED_COLORS := {"D": Color(0.47, 0.33, 0.19), "M": Color(0.64, 0.48, 0.3), "L": Color(0.78, 0.63, 0.41)}
const TRACKS := 10
const EYES := 12

enum { SIT, DART, AWAY, BACK }

var lizards: Array = []
var vultures: Array = []
var weeds: Array = []
var glows: Array = []
var _weed_px: Array = []
var _atmosphere: Node = null
var _alpha: float = 0.0
var _t: float = 0.0
var _weed_d: Array = []
var _redraw_acc: float = 0.0
var _vis: Array = [[], [], []]


func setup(harita: Node2D) -> void:
	var zemin: TileMapLayer = Ortak.layer(harita, "Yer/Zemin Toprak")
	if zemin == null:
		return
	var su_set: Dictionary = Ortak.cell_set(Ortak.layer(harita, "Su/Su"))
	var orman: TileMapLayer = Ortak.layer(harita, "Orman parçaları/Orman parçaları")
	var orman_set: Dictionary = Ortak.cell_set(orman)
	var cit_set: Dictionary = Ortak.cell_set(Ortak.layer(harita, "Çit/Çit"))
	var rock: Dictionary = {}
	for i in range(1, 4):
		for c: Vector2i in Ortak.cell_set(Ortak.layer(harita, "Shader Eklenecek/Kayalar %d" % i)).keys():
			rock[c] = true
	var walk: Dictionary = {}
	for c: Vector2i in zemin.get_used_cells():
		if not su_set.has(c) and not orman_set.has(c) and not rock.has(c) and not cit_set.has(c):
			walk[c] = true
	var rng := RandomNumberGenerator.new()
	rng.seed = 6601
	var by_rock: Array = []
	for c: Vector2i in walk.keys():
		var up: Vector2i = c + Vector2i(0, -1)
		if rock.has(up) or orman_set.has(up) or cit_set.has(up):
			by_rock.append(c)
	for c: Vector2i in Ortak.spread(by_rock, LIZARD_GAP, LIZARDS, 6602):
		var p: Vector2 = (Ortak.cell_pos(harita, zemin, c) + Vector2(rng.randf_range(-4, 4), LIZARD_DOWN)).floor()
		lizards.append({"spot": p, "pos": p, "state": SIT, "t": 0.0, "wait": 0.0, "right": rng.randf() < 0.5,
			"off": rng.randf_range(0.0, 5.0), "bob": rng.randf_range(3.0, 5.5)})
	var keys: Array = walk.keys()
	if keys.is_empty():
		return
	var sum := Vector2.ZERO
	var lo := Vector2i(1 << 30, 1 << 30)
	var hi := Vector2i(-(1 << 30), -(1 << 30))
	for c: Vector2i in keys:
		sum += Vector2(c)
		lo = Vector2i(mini(lo.x, c.x), mini(lo.y, c.y))
		hi = Vector2i(maxi(hi.x, c.x), maxi(hi.y, c.y))
	var mid: Vector2i = Vector2i((sum / float(keys.size())).round())
	var center: Vector2 = Ortak.cell_pos(harita, zemin, mid)
	var ext: float = float(mini(hi.x - lo.x, hi.y - lo.y)) * 16.0
	for k in range(VULTURES):
		vultures.append({"c": center + Vector2(rng.randf_range(-60, 60), rng.randf_range(-40, 40)), "r": ext * rng.randf_range(0.22, 0.34),
			"w": (TAU / rng.randf_range(34.0, 46.0)) * (1.0 if k % 2 == 0 else -1.0), "ph": rng.randf_range(0.0, TAU), "flap": rng.randf_range(5.0, 8.0)})
	var rows: Array = []
	for y in range(lo.y + 3, hi.y - 2):
		var best_len := 0
		var best: Vector2i = Vector2i.ZERO
		var run_start := -1
		for x in range(lo.x - 1, hi.x + 2):
			if walk.has(Vector2i(x, y)):
				if run_start < 0:
					run_start = x
			elif run_start >= 0:
				if x - run_start > best_len:
					best_len = x - run_start
					best = Vector2i(run_start, x - 1)
				run_start = -1
		if best_len >= 14:
			rows.append(Vector3i(best.x, best.y, y))
	for r: Vector3i in Ortak.spread(rows.map(func(v: Vector3i) -> Vector2i: return Vector2i(0, v.z)), 6.0, WEED_LANES, 6603).map(
			func(v: Vector2i) -> Vector3i:
				for rr: Vector3i in rows:
					if rr.z == v.y:
						return rr
				return Vector3i.ZERO):
		var a: Vector2 = Ortak.cell_pos(harita, zemin, Vector2i(r.x, r.z))
		var b: Vector2 = Ortak.cell_pos(harita, zemin, Vector2i(r.y, r.z))
		weeds.append({"a": a, "b": b, "rest": rng.randf_range(WEED_REST.x, WEED_REST.y), "off": rng.randf_range(0.0, 60.0),
			"ltr": rng.randf() < 0.75})
	for c: Vector2i in Ortak.spread(keys, 10.0, TRACKS, 6604):
		glows.append({"kind": "iz", "pos": harita.to_global(Ortak.cell_pos(harita, zemin, c)), "ang": rng.randf_range(0.0, TAU),
			"ph": rng.randf_range(0.0, TAU), "per": rng.randf_range(10.0, 16.0), "off": rng.randf_range(0.0, 16.0)})
	var edge: Array = []
	for c: Vector2i in rock.keys():
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1)]:
			if walk.has(c + d):
				edge.append(c)
				break
	if orman != null:
		for c: Vector2i in orman_set.keys():
			if walk.has(c + Vector2i(0, 1)) or walk.has(c + Vector2i(1, 0)) or walk.has(c + Vector2i(-1, 0)):
				edge.append(c)
	for c: Vector2i in Ortak.spread(edge, 9.0, EYES, 6605):
		glows.append({"kind": "goz", "pos": harita.to_global(Ortak.cell_pos(harita, zemin, c) + Vector2(-1, -2)).floor(),
			"per": rng.randf_range(12.0, 24.0), "off": rng.randf_range(0.0, 24.0)})


func glow_items(_meta: GDScript) -> Array:
	return glows


func _ready() -> void:
	z_index = 4
	z_as_relative = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_weed_px = build_weed_frames()
	_weed_d.resize(WEED_LANES)


static func build_weed_frames() -> Array:
	var out: Array = []
	var c := Vector2(4, 4)
	for k in range(WEED_FRAMES):
		var ang: float = float(k) * PI / 2.0 / float(WEED_FRAMES)
		var px: Array = []
		for y in range(WEED_N):
			for x in range(WEED_N):
				var q: Vector2 = (Vector2(x, y) - c).rotated(-ang) + c
				var sx: int = int(round(q.x))
				var sy: int = int(round(q.y))
				if sx < 0 or sy < 0 or sx >= WEED_N or sy >= WEED_N:
					continue
				var ch: String = WEED_SRC[sy][sx]
				if ch != ".":
					px.append([Vector2(x - 4, y - 8), ch])
		out.append(px)
	return out


static func weed_state(w: Dictionary, t: float, speed: float) -> Array:
	var a: Vector2 = w["a"]
	var b: Vector2 = w["b"]
	var len: float = a.distance_to(b) + 40.0
	var travel: float = len / speed
	var per: float = travel + float(w["rest"])
	var lt: float = fmod(t + float(w["off"]), per)
	if lt > travel:
		return []
	var d: float = lt * speed - 20.0
	var from: Vector2 = a if bool(w["ltr"]) else b
	var dir: Vector2 = (b - a).normalized() * (1.0 if bool(w["ltr"]) else -1.0)
	var bounce: float = absf(sin(d * 0.085)) * 5.0
	var fade: float = smoothstep(-20.0, 4.0, d) * (1.0 - smoothstep(len - 44.0, len - 20.0, d))
	var frame: int = posmod(int(floor(d / 5.0)) * (1 if dir.x >= 0.0 else -1), WEED_FRAMES)
	return [(from + dir * d).floor(), floor(bounce), frame, fade]


static func vulture_state(v: Dictionary, t: float) -> Array:
	var ang: float = float(v["ph"]) + t * float(v["w"])
	var p: Vector2 = Vector2(v["c"]) + Vector2(cos(ang), sin(ang) * 0.75) * float(v["r"])
	var vel: Vector2 = Vector2(-sin(ang), cos(ang) * 0.75) * signf(float(v["w"]))
	var k: float = fmod(t, float(v["flap"]))
	var frame: int = 1
	if k < 0.6:
		frame = [0, 1, 2, 1][int(k / 0.15) % 4]
	return [p, vel.angle() - PI / 2.0, frame]


static func step_lizard(l: Dictionary, delta: float, players: PackedVector2Array) -> void:
	l["t"] = float(l["t"]) + delta
	var spot: Vector2 = l["spot"]
	match int(l["state"]):
		SIT:
			if Ortak.nearest_player(players, spot) < LIZARD_SCARE:
				l["state"] = DART
				l["t"] = 0.0
		DART:
			var s: float = clampf(float(l["t"]) / LIZARD_DART, 0.0, 1.0)
			l["pos"] = spot + Vector2(0, -LIZARD_DIST * s)
			if s >= 1.0:
				l["state"] = AWAY
				l["t"] = 0.0
				l["wait"] = lerpf(LIZARD_WAIT.x, LIZARD_WAIT.y, Ortak.hash01(int(spot.x), int(spot.y)))
		AWAY:
			if float(l["t"]) >= float(l["wait"]) and Ortak.nearest_player(players, spot) > LIZARD_CALM:
				l["state"] = BACK
				l["t"] = 0.0
		BACK:
			var s: float = clampf(float(l["t"]) / LIZARD_DART, 0.0, 1.0)
			l["pos"] = spot + Vector2(0, -LIZARD_DIST * (1.0 - s))
			if s >= 1.0:
				l["state"] = SIT
				l["t"] = 0.0
				l["pos"] = spot


func _process(delta: float) -> void:
	_t += delta
	if _atmosphere == null or not is_instance_valid(_atmosphere):
		_atmosphere = Ortak.atmosphere(get_tree())
	_alpha = move_toward(_alpha, Ortak.day_alpha(_atmosphere), delta * FADE_SPEED)
	var view: Rect2 = Ortak.view_rect(self, 48.0)
	var players: PackedVector2Array = Ortak.player_points(self)
	var vl: Array = []
	for l: Dictionary in lizards:
		if view.has_point(l["spot"]):
			step_lizard(l, delta, players)
			vl.append(l)
	var speed: float = WEED_SPEED * (WEED_WINDY if Ortak.weather(_atmosphere) == AtmosphereMathScript.Weather.WINDY else 1.0)
	_redraw_acc += delta
	if _redraw_acc < REDRAW_INTERVAL:
		return
	_redraw_acc = 0.0
	var vw: Array = []
	for w: Dictionary in weeds:
		var st: Array = weed_state(w, _t, speed)
		if not st.is_empty() and view.has_point(st[0]):
			vw.append(st)
	var vv: Array = []
	if _alpha > 0.01:
		for v: Dictionary in vultures:
			var st: Array = vulture_state(v, _t)
			if view.grow(32.0).has_point(st[0]):
				vv.append(st)
	if vl.is_empty() and vw.is_empty() and vv.is_empty() and _vis[0].is_empty() and _vis[1].is_empty() and _vis[2].is_empty():
		return
	_vis = [vl, vw, vv]
	queue_redraw()


func _draw() -> void:
	for st: Array in _vis[2]:
		draw_set_transform(st[0], float(st[1]), Vector2.ONE)
		draw_texture_rect_region(AKBABA, Rect2(-16, -16, 32, 32), Rect2(int(st[2]) * 32, 0, 32, 32), Color(VULTURE_COLOR, VULTURE_ALPHA * _alpha))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for st: Array in _vis[1]:
		var p: Vector2 = st[0]
		var a: float = float(st[3])
		draw_rect(Rect2(p + Vector2(-3, 0), Vector2(7, 1)), Color(0.2, 0.14, 0.08, 0.22 * a))
		for px: Array in _weed_px[int(st[2])]:
			draw_rect(Rect2(p + Vector2(px[0]) - Vector2(0, float(st[1])), Vector2.ONE), Color(WEED_COLORS[px[1]], a))
	if _alpha <= 0.01:
		return
	for l: Dictionary in _vis[0]:
		var st: int = int(l["state"])
		if st == AWAY:
			continue
		var moving: bool = st == DART or st == BACK
		var frame: int = int(_t * LIZARD_LEG_FPS) % 2 if moving else 0
		var bob: float = 0.0
		if st == SIT:
			var k: float = fmod(_t + float(l["off"]), float(l["bob"]))
			bob = -1.0 if (k < 0.12 or (k > 0.24 and k < 0.36)) else 0.0
		var a: float = _alpha
		if moving:
			var s: float = clampf(float(l["t"]) / LIZARD_DART, 0.0, 1.0)
			a *= (1.0 - smoothstep(0.6, 1.0, s)) if st == DART else smoothstep(0.0, 0.4, s)
		_draw_lizard(Vector2(l["pos"]) + Vector2(0, bob), frame, moving, bool(l["right"]), st == DART, a)


func _draw_lizard(p: Vector2, frame: int, moving: bool, right: bool, up: bool, a: float) -> void:
	var rows: Array = LIZARD_FRAMES[frame]
	for y in range(rows.size()):
		var row: String = rows[y]
		for x in range(row.length()):
			var ch: String = row[x]
			if ch == ".":
				continue
			var lx: int = x - 4
			var ly: int = y - 1
			var o: Vector2
			if moving:
				o = Vector2(ly, -lx) if up else Vector2(-ly, lx)
			else:
				o = Vector2(lx if right else -lx, ly)
			draw_rect(Rect2(p + o, Vector2.ONE), Color(LIZARD_COLORS[ch], a))
