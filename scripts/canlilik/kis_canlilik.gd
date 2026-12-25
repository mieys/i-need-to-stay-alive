extends Node2D

const Ortak := preload("res://scripts/canlilik/canlilik_ortak.gd")
const SERCE := preload("res://assets/canlilik/serce.png")
const SERCE_BEYAZ := preload("res://assets/canlilik/serce_beyaz.png")

const REDRAW_INTERVAL := 1.0 / 30.0
const FADE_SPEED := 0.5
const FRAME := 16
const FOOT := Vector2(8, 13)
const ROW_FLY_LEFT := 0
const ROW_FLY_RIGHT := 3
const ROW_SIT_LEFT := 4
const ROW_SIT_RIGHT := 7
const FLY_FPS := 12.0
const SCARE_R := 52.0
const CALM_R := 130.0
const FLY_TIME := 1.3
const FLY_SPEED := 95.0
const AWAY_MIN := 14.0
const AWAY_MAX := 26.0
const GROUPS_MAX := 14
const GROUP_GAP := 9.0
const PERCH_Y := -5.0
const DROP_MAX := 70
const DROP_FALL := 0.5
const DROP_PUFF := 0.45
const SNOW := Color(0.94, 0.97, 1.0)
const SNOW_SHADE := Color(0.78, 0.86, 0.94)

enum { SIT, FLEE, AWAY, BACK }

var birds: Array = []
var drops: Array = []
var _atmosphere: Node = null
var _alpha: float = 0.0
var _t: float = 0.0
var _redraw_acc: float = 0.0
var _vis_birds: Array = []
var _vis_drops: Array = []


func setup(harita: Node2D) -> void:
	birds = build_birds(harita)
	drops = build_drops(harita)


static func build_birds(harita: Node2D) -> Array:
	var cit: TileMapLayer = Ortak.layer(harita, "Çit/Çit")
	if cit == null:
		return []
	var fence: Dictionary = Ortak.cell_set(cit)
	var used: Dictionary = {}
	for c: Vector2i in fence.keys():
		var h: bool = fence.has(c + Vector2i(1, 0)) and fence.has(c + Vector2i(-1, 0))
		var v: bool = fence.has(c + Vector2i(0, 1)) and fence.has(c + Vector2i(0, -1))
		if h != v and not (h and (fence.has(c + Vector2i(0, 1)) or fence.has(c + Vector2i(0, -1)))) and not (v and (fence.has(c + Vector2i(1, 0)) or fence.has(c + Vector2i(-1, 0)))):
			used[c] = true
	var cells: Array = used.keys()
	var heads: Array = Ortak.spread(cells, GROUP_GAP, GROUPS_MAX, 4401)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4402
	var out: Array = []
	for h: Vector2i in heads:
		var horiz: bool = used.has(h + Vector2i(1, 0)) or used.has(h + Vector2i(-1, 0))
		var n: int = rng.randi_range(2, 3)
		var step := Vector2i(1, 0) if horiz else Vector2i(0, 1)
		for k in range(n):
			var c: Vector2i = h + step * k
			if not used.has(c):
				break
			var p: Vector2 = Ortak.cell_pos(harita, cit, c) + Vector2(rng.randf_range(-3.0, 3.0), PERCH_Y)
			out.append({
				"perch": p.floor(), "pos": p.floor(), "state": SIT, "t": 0.0, "dir": Vector2.ZERO,
				"right": rng.randf() < 0.5, "white": rng.randf() < 0.3, "off": rng.randf_range(0.0, 10.0),
				"peck": rng.randf_range(3.0, 7.0), "wait": 0.0,
			})
	return out


static func build_drops(harita: Node2D) -> Array:
	var cit: TileMapLayer = Ortak.layer(harita, "Çit/Çit")
	if cit == null:
		return []
	var trees: Dictionary = {}
	for i in range(32):
		var l: TileMapLayer = Ortak.layer(harita, "Shader Eklenecek/Ağaç %d" % i)
		if l == null:
			break
		for c: Vector2i in l.get_used_cells():
			trees[c] = l
	var fence: Dictionary = Ortak.cell_set(cit)
	var cand: Array = []
	for c: Vector2i in trees.keys():
		var near := false
		for d in range(2, 6):
			for dir: Vector2i in [Vector2i(d, 0), Vector2i(-d, 0), Vector2i(0, d), Vector2i(0, -d)]:
				if fence.has(c + dir):
					near = true
		if near:
			cand.append(c)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4403
	var out: Array = []
	for c: Vector2i in Ortak.spread(cand, 5.0, DROP_MAX, 4404):
		var l: TileMapLayer = trees[c]
		out.append({"pos": (Ortak.cell_pos(harita, l, c) + Vector2(rng.randf_range(-5.0, 5.0), rng.randf_range(-4.0, 4.0))).floor(),
			"per": rng.randf_range(9.0, 18.0), "off": rng.randf_range(0.0, 18.0)})
	return out


static func drop_state(d: Dictionary, t: float) -> Array:
	var per: float = float(d["per"])
	var lt: float = fmod(t + float(d["off"]), per)
	if lt > DROP_FALL + DROP_PUFF:
		return []
	if lt <= DROP_FALL:
		var s: float = lt / DROP_FALL
		return [0, (Vector2(d["pos"]) + Vector2(0, 14.0 * s * s)).floor(), 1.0]
	return [1, Vector2(d["pos"]) + Vector2(0, 14.0), (lt - DROP_FALL) / DROP_PUFF]


func _ready() -> void:
	z_index = 4
	z_as_relative = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(delta: float) -> void:
	_t += delta
	if _atmosphere == null or not is_instance_valid(_atmosphere):
		_atmosphere = Ortak.atmosphere(get_tree())
	_alpha = move_toward(_alpha, Ortak.day_alpha(_atmosphere), delta * FADE_SPEED)
	var view: Rect2 = Ortak.view_rect(self, 48.0)
	var players: PackedVector2Array = Ortak.player_points(self)
	var vb: Array = []
	for b: Dictionary in birds:
		step_bird(b, delta, players, _alpha > 0.05)
		if view.has_point(b["pos"]) or view.has_point(b["perch"]):
			vb.append(b)
	_redraw_acc += delta
	if _redraw_acc < REDRAW_INTERVAL:
		return
	_redraw_acc = 0.0
	var vd: Array = []
	for d: Dictionary in drops:
		if view.has_point(d["pos"]):
			vd.append(d)
	if vb.is_empty() and vd.is_empty() and _vis_birds.is_empty() and _vis_drops.is_empty():
		return
	_vis_birds = vb
	_vis_drops = vd
	queue_redraw()


static func step_bird(b: Dictionary, delta: float, players: PackedVector2Array, awake: bool) -> void:
	b["t"] = float(b["t"]) + delta
	var perch: Vector2 = b["perch"]
	match int(b["state"]):
		SIT:
			var d: float = Ortak.nearest_player(players, perch)
			if awake and d < SCARE_R:
				var away: Vector2 = Vector2.UP
				var best: float = INF
				for q: Vector2 in players:
					if q.distance_to(perch) < best:
						best = q.distance_to(perch)
						away = (perch - q)
				away = (away.normalized() if away.length() > 0.1 else Vector2.RIGHT) + Vector2(0, -0.9)
				b["dir"] = away.normalized()
				b["right"] = away.x >= 0.0
				b["state"] = FLEE
				b["t"] = 0.0
		FLEE:
			b["pos"] = perch + Vector2(b["dir"]) * FLY_SPEED * float(b["t"])
			if float(b["t"]) >= FLY_TIME:
				b["state"] = AWAY
				b["t"] = 0.0
				b["wait"] = lerpf(AWAY_MIN, AWAY_MAX, Ortak.hash01(int(perch.x), int(perch.y)))
		AWAY:
			if float(b["t"]) >= float(b["wait"]) and Ortak.nearest_player(players, perch) > CALM_R:
				b["state"] = BACK
				b["t"] = 0.0
				b["right"] = Vector2(b["dir"]).x < 0.0
		BACK:
			var s: float = clampf(float(b["t"]) / FLY_TIME, 0.0, 1.0)
			b["pos"] = perch + Vector2(b["dir"]) * FLY_SPEED * FLY_TIME * (1.0 - s) * (1.0 - s * 0.3)
			if s >= 1.0:
				b["pos"] = perch
				b["state"] = SIT
				b["t"] = 0.0


static func bird_frame(b: Dictionary, t: float) -> Array:
	var st: int = int(b["state"])
	var right: bool = bool(b["right"])
	if st == SIT:
		var k: float = fmod(t + float(b["off"]), float(b["peck"]))
		var f: int = 0
		if k > float(b["peck"]) - 0.5:
			f = 1 if k < float(b["peck"]) - 0.25 else 2
		var turn: bool = int(floor((t + float(b["off"])) / (float(b["peck"]) * 2.0))) % 2 == 1
		return [ROW_SIT_RIGHT if (right != turn) else ROW_SIT_LEFT, f, 1.0]
	if st == AWAY:
		return []
	var a: float = 1.0
	if st == FLEE:
		a = 1.0 - smoothstep(FLY_TIME * 0.55, FLY_TIME, float(b["t"]))
	else:
		a = smoothstep(0.0, FLY_TIME * 0.4, float(b["t"]))
	return [ROW_FLY_RIGHT if right else ROW_FLY_LEFT, int(t * FLY_FPS + float(b["off"])) % 3, a]


func _draw() -> void:
	if _alpha > 0.01:
		for b: Dictionary in _vis_birds:
			var fr: Array = bird_frame(b, _t)
			if fr.is_empty():
				continue
			var tex: Texture2D = SERCE_BEYAZ if bool(b["white"]) else SERCE
			var src := Rect2(int(fr[1]) * FRAME, int(fr[0]) * FRAME, FRAME, FRAME)
			draw_texture_rect_region(tex, Rect2(Vector2(b["pos"]) - FOOT, Vector2(FRAME, FRAME)), src, Color(1, 1, 1, float(fr[2]) * _alpha))
	for d: Dictionary in _vis_drops:
		var st: Array = drop_state(d, _t)
		if st.is_empty():
			continue
		var p: Vector2 = st[1]
		if int(st[0]) == 0:
			draw_rect(Rect2(p, Vector2(2, 1)), SNOW)
			draw_rect(Rect2(p + Vector2(0, 1), Vector2(2, 1)), SNOW_SHADE)
		else:
			var s: float = float(st[2])
			var a: float = 1.0 - s
			var r: float = 1.0 + s * 4.0
			for off: Vector2 in [Vector2(-r, 0), Vector2(r, 0), Vector2(-r * 0.6, -1.0 - s * 2.0), Vector2(r * 0.6, -1.0 - s * 2.0)]:
				draw_rect(Rect2((p + off).floor(), Vector2.ONE), Color(SNOW, a))


func glow_items(meta: GDScript) -> Array:
	var out: Array = []
	if meta == null:
		return out
	var i := 0
	for h: Array in meta.get_script_constant_map().get("HEAT_SOURCES", []):
		if str(h[0]) == "kamp_atesi":
			out.append({"kind": "kivilcim", "pos": to_global(Vector2(h[1]) + Vector2(0, -14)).floor(), "off": float(i) * 0.37})
			i += 1
	return out
