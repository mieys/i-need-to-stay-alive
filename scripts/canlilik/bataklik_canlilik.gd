extends Node2D

const Ortak := preload("res://scripts/canlilik/canlilik_ortak.gd")
const KURBAGA := preload("res://assets/canlilik/kurbaga.png")

const REDRAW_INTERVAL := 1.0 / 30.0
const FADE_SPEED := 0.5
const FLY_SPOTS := 9
const FLY_GAP := 7.0
const FLY_SEG := 1.7
const FLY_DART := 0.18
const FLY_RX := 34.0
const FLY_RY := 18.0
const FLY_BODY := Color(0.27, 0.76, 0.86)
const FLY_HEAD := Color(0.1, 0.33, 0.44)
const FLY_WING := Color(0.88, 0.96, 1.0, 0.75)
const BUBBLE_SPOTS := 26
const BUBBLE_GAP := 3.0
const BUBBLE_LIFE := 0.9
const BUBBLE_COLOR := Color(0.8, 0.93, 0.86, 0.85)
const FROG_SPOTS := 5
const FROG_GAP := 11.0
const FROG_FRAME := 20
const FROG_FOOT := [Vector2(10, 19), Vector2(10, 18), Vector2(10, 18), Vector2(10, 19)]
const FROG_SCALE := 0.75
const FROG_IDLE := [0, 0, 1, 1, 1, 1, 0, 0]
const FROG_HOP_POSE := [0, 1, 2, 2, 2, 1, 0]
const FROG_SCARE := 44.0
const FROG_CALM := 110.0
const FROG_HOP := 0.55
const FROG_HOP_DIST := 14.0
const FROG_WAIT := Vector2(12.0, 22.0)
const SPLASH := 0.5
const WISPS := 16
const WISP_BAND := Vector2i(3, 6)

enum { SIT, HOP, AWAY, RISE }

var flies: Array = []
var bubbles: Array = []
var frogs: Array = []
var wisps: Array = []
var _atmosphere: Node = null
var _alpha: float = 0.0
var _t: float = 0.0
var _redraw_acc: float = 0.0
var _vis: Array = [[], [], []]


func setup(harita: Node2D) -> void:
	var su: TileMapLayer = Ortak.layer(harita, "Su/Su")
	var sis: TileMapLayer = Ortak.layer(harita, "Orman parçaları/Sis ormanı")
	var orman: TileMapLayer = Ortak.layer(harita, "Orman parçaları/Orman parçaları")
	var cit: TileMapLayer = Ortak.layer(harita, "Çit/Çit")
	if su == null or sis == null:
		return
	var sis_set: Dictionary = Ortak.cell_set(sis)
	var orman_set: Dictionary = Ortak.cell_set(orman)
	var bank_set: Dictionary = Ortak.cell_set(Ortak.layer(harita, "Su/Su ayrıntılar 2"))
	var water: Array = []
	var water_set: Dictionary = {}
	var banks: Array = []
	for c: Vector2i in su.get_used_cells():
		if sis_set.has(c) or orman_set.has(c):
			continue
		water_set[c] = true
		if bank_set.has(c):
			banks.append(c)
		else:
			water.append(c)
	var shore: Array = []
	var shore_dir: Dictionary = {}
	for c: Vector2i in banks:
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if water_set.has(n) and not bank_set.has(n):
				shore.append(c)
				shore_dir[c] = d
				break
	var rng := RandomNumberGenerator.new()
	rng.seed = 5501
	for c: Vector2i in Ortak.spread(water, FLY_GAP, FLY_SPOTS, 5502):
		for k in range(rng.randi_range(1, 2)):
			flies.append({"home": Ortak.cell_pos(harita, su, c), "seed": rng.randi_range(1, 99999), "off": rng.randf_range(0.0, 9.0),
				"seg": FLY_SEG + rng.randf_range(-0.4, 0.6)})
	for c: Vector2i in Ortak.spread(water, BUBBLE_GAP, BUBBLE_SPOTS, 5503):
		bubbles.append({"pos": (Ortak.cell_pos(harita, su, c) + Vector2(rng.randf_range(-5, 5), rng.randf_range(-5, 5))).floor(),
			"per": rng.randf_range(3.0, 7.5), "off": rng.randf_range(0.0, 7.5)})
	for c: Vector2i in Ortak.spread(shore, FROG_GAP, FROG_SPOTS, 5504):
		var d: Vector2i = shore_dir[c]
		var p: Vector2 = Ortak.cell_pos(harita, su, c).floor()
		frogs.append({"perch": p, "pos": p, "dir": Vector2(d),
			"state": SIT, "t": 0.0, "wait": 0.0, "off": rng.randf_range(0.0, 6.0), "idle": rng.randf_range(4.0, 7.0)})
	if cit != null:
		var dist: Dictionary = {}
		var front: Array = cit.get_used_cells()
		for c: Vector2i in front:
			dist[c] = 0
		var depth := 0
		while not front.is_empty() and depth < WISP_BAND.y:
			depth += 1
			var nxt: Array = []
			for c: Vector2i in front:
				for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var n: Vector2i = c + d
					if sis_set.has(n) and not dist.has(n) and not water_set.has(n):
						dist[n] = depth
						nxt.append(n)
			front = nxt
		var band: Array = []
		for c: Vector2i in dist.keys():
			if int(dist[c]) >= WISP_BAND.x:
				band.append(c)
		for c: Vector2i in Ortak.spread(band, 9.0, WISPS, 5505):
			wisps.append({"kind": "isik", "pos": harita.to_global(Ortak.cell_pos(harita, sis, c)), "r": rng.randf_range(5.0, 10.0),
				"ph": rng.randf_range(0.0, TAU), "per": rng.randf_range(9.0, 15.0), "off": rng.randf_range(0.0, 15.0)})


func glow_items(_meta: GDScript) -> Array:
	return wisps


func _ready() -> void:
	z_index = 4
	z_as_relative = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


static func fly_point(f: Dictionary, n: int) -> Vector2:
	var s: int = int(f["seed"])
	return Vector2(f["home"]) + Vector2((Ortak.hash01(s, n) - 0.5) * 2.0 * FLY_RX, (Ortak.hash01(s + 7, n) - 0.5) * 2.0 * FLY_RY)


static func fly_state(f: Dictionary, t: float) -> Array:
	var seg: float = float(f["seg"])
	var tt: float = t + float(f["off"])
	var n: int = int(floor(tt / seg))
	var lt: float = tt - float(n) * seg
	var a: Vector2 = fly_point(f, n - 1)
	var b: Vector2 = fly_point(f, n)
	var p: Vector2
	if lt < FLY_DART:
		var s: float = lt / FLY_DART
		p = a.lerp(b, 1.0 - (1.0 - s) * (1.0 - s))
	else:
		p = b + Vector2(sin(tt * 9.0) * 0.6, sin(tt * 7.0 + 1.0) * 0.6)
	var d: Vector2 = b - a
	var horiz: bool = absf(d.x) >= absf(d.y)
	var fwd: bool = d.x >= 0.0 if horiz else d.y >= 0.0
	return [p.floor(), horiz, fwd, int(tt * 24.0) % 2]


static func bubble_state(b: Dictionary, t: float) -> Array:
	var lt: float = fmod(t + float(b["off"]), float(b["per"]))
	if lt > BUBBLE_LIFE:
		return []
	return [lt / BUBBLE_LIFE]


static func step_frog(f: Dictionary, delta: float, players: PackedVector2Array) -> void:
	f["t"] = float(f["t"]) + delta
	var perch: Vector2 = f["perch"]
	match int(f["state"]):
		SIT:
			if Ortak.nearest_player(players, perch) < FROG_SCARE:
				f["state"] = HOP
				f["t"] = 0.0
		HOP:
			var s: float = clampf(float(f["t"]) / FROG_HOP, 0.0, 1.0)
			f["pos"] = perch + Vector2(f["dir"]) * FROG_HOP_DIST * s + Vector2(0, -4.0 * sin(s * PI))
			if s >= 1.0:
				f["state"] = AWAY
				f["t"] = 0.0
				f["wait"] = lerpf(FROG_WAIT.x, FROG_WAIT.y, Ortak.hash01(int(perch.x), int(perch.y)))
		AWAY:
			if float(f["t"]) >= float(f["wait"]) and Ortak.nearest_player(players, perch) > FROG_CALM:
				f["state"] = RISE
				f["t"] = 0.0
				f["pos"] = perch
		RISE:
			if float(f["t"]) >= 0.6:
				f["state"] = SIT
				f["t"] = 0.0


static func frog_cell(f: Dictionary, pose: int) -> Vector2i:
	var row: int = Ortak.dir_row(f["dir"])
	return Vector2i(2 - pose if row == Ortak.ROW_RIGHT else pose, row)


static func frog_frame(f: Dictionary, t: float) -> Array:
	match int(f["state"]):
		SIT:
			var k: float = fmod(t + float(f["off"]), float(f["idle"]))
			var pose: int = FROG_IDLE[int(k * 8.0)] if k < float(FROG_IDLE.size()) / 8.0 else 0
			return [frog_cell(f, pose), 1.0]
		HOP:
			var n: int = FROG_HOP_POSE.size()
			return [frog_cell(f, FROG_HOP_POSE[mini(int(float(f["t"]) / FROG_HOP * n), n - 1)]), 1.0]
		RISE:
			return [frog_cell(f, 0), clampf(float(f["t"]) / 0.6, 0.0, 1.0)]
	return []


func _process(delta: float) -> void:
	_t += delta
	if _atmosphere == null or not is_instance_valid(_atmosphere):
		_atmosphere = Ortak.atmosphere(get_tree())
	_alpha = move_toward(_alpha, Ortak.day_alpha(_atmosphere), delta * FADE_SPEED)
	var view: Rect2 = Ortak.view_rect(self, 48.0)
	var players: PackedVector2Array = Ortak.player_points(self)
	var vfrog: Array = []
	for f: Dictionary in frogs:
		if view.has_point(f["perch"]):
			step_frog(f, delta, players)
			vfrog.append(f)
	_redraw_acc += delta
	if _redraw_acc < REDRAW_INTERVAL:
		return
	_redraw_acc = 0.0
	var vfly: Array = []
	if _alpha > 0.01:
		for f: Dictionary in flies:
			if view.has_point(f["home"]):
				vfly.append(f)
	var vbub: Array = []
	for b: Dictionary in bubbles:
		if view.has_point(b["pos"]):
			vbub.append(b)
	if vfly.is_empty() and vbub.is_empty() and vfrog.is_empty() and _vis[0].is_empty() and _vis[1].is_empty() and _vis[2].is_empty():
		return
	_vis = [vfly, vbub, vfrog]
	queue_redraw()


func _draw() -> void:
	for b: Dictionary in _vis[1]:
		var st: Array = bubble_state(b, _t)
		if st.is_empty():
			continue
		var s: float = float(st[0])
		var p: Vector2 = b["pos"]
		if s < 0.5:
			draw_rect(Rect2(p, Vector2.ONE), BUBBLE_COLOR)
		elif s < 0.75:
			for o: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
				draw_rect(Rect2(p + o, Vector2.ONE), BUBBLE_COLOR)
		else:
			var a: float = 1.0 - (s - 0.75) / 0.25
			for o: Vector2 in [Vector2(-2, 0), Vector2(2, 0), Vector2(0, -2), Vector2(0, 2)]:
				draw_rect(Rect2(p + o, Vector2.ONE), Color(BUBBLE_COLOR, BUBBLE_COLOR.a * a))
	for f: Dictionary in _vis[2]:
		var fr: Array = frog_frame(f, _t)
		if fr.is_empty():
			if float(f["t"]) < SPLASH:
				_splash(Vector2(f["perch"]) + Vector2(f["dir"]) * (FROG_HOP_DIST + 2.0), float(f["t"]) / SPLASH)
			continue
		var cell: Vector2i = fr[0]
		var foot: Vector2 = FROG_FOOT[cell.y]
		var dst := Rect2((Vector2(f["pos"]) - foot * FROG_SCALE).floor(), Vector2.ONE * FROG_FRAME * FROG_SCALE)
		draw_texture_rect_region(KURBAGA, dst, Rect2(cell * FROG_FRAME, Vector2.ONE * FROG_FRAME), Color(1, 1, 1, float(fr[1])))
	if _alpha <= 0.01:
		return
	for f: Dictionary in _vis[0]:
		var st: Array = fly_state(f, _t)
		_draw_fly(st[0], bool(st[1]), bool(st[2]), int(st[3]))


func _splash(p: Vector2, s: float) -> void:
	var r: float = 1.0 + s * 4.0
	var a: float = 1.0 - s
	for o: Vector2 in [Vector2(-r, 0), Vector2(r, 0), Vector2(0, -r * 0.6), Vector2(0, r * 0.6), Vector2(-r * 0.7, -r * 0.4), Vector2(r * 0.7, r * 0.4)]:
		draw_rect(Rect2((p + o).floor(), Vector2.ONE), Color(BUBBLE_COLOR, a))


func _draw_fly(p: Vector2, horiz: bool, fwd: bool, flap: int) -> void:
	var wing := Color(FLY_WING, FLY_WING.a * (1.0 if flap == 0 else 0.45) * _alpha)
	var body := Color(FLY_BODY, _alpha)
	var head := Color(FLY_HEAD, _alpha)
	for i in range(5):
		var k: int = i - 2
		var q: Vector2 = p + (Vector2(k, 0) if horiz else Vector2(0, k))
		var is_head: bool = (k == 2) if fwd else (k == -2)
		draw_rect(Rect2(q, Vector2.ONE), head if is_head else body)
	for k: int in [-1, 1]:
		for side: int in [-1, 1]:
			var w: Vector2 = p + (Vector2(k, side) if horiz else Vector2(side, k))
			draw_rect(Rect2(w, Vector2.ONE), wing)
