extends Node2D


const NM := preload("res://scripts/ninja_math.gd")
const EnemyQueryScript := preload("res://scripts/enemy_world/enemy_query.gd")
const SHADER: Shader = preload("res://shaders/ninja_gas.gdshader")
const StatusFx: PackedScene = preload("res://scenes/fx_poison_status.tscn")

const COUNT := 112
const SLOTS := 120
const Z := 3
const BODY_Z := 4
const WIND_SPEED := 29.0
const WIND_ACCEL := 60.0
const HIDE_AT := 0.35
const BODY := Vector2(0.0, -6.0)
const CELL := 14.0
const GRID_W := 48
const GRID_H := 34
const GRID_STEPS := 6
const REACH := 190.0
const STATUS_MAX := 14
const LIFT_HOLD := 120
const PALETTE: Array[Color] = [Color("b9f27c"), Color("62b85e"), Color("3c7a5a"), Color("3a4a63"), Color("2e3350"), Color("232540")]

static var _white: ImageTexture = null
static var _lifted: Dictionary = {}


class Puff:
	var p := Vector2.ZERO
	var v := Vector2.ZERO
	var q := 0.0
	var r := 3.0
	var w := 1.0
	var life := 6.0
	var big := 16.0
	var j := 0.0
	var k := 1.0
	var ph := 0.0
	var order := 0.0


var host: Node2D = null
var life_mult: float = 1.0
var t: float = 0.0

var _puffs: Array[Puff] = []
var _wind := Vector2.ZERO
var _aim := Vector2.ZERO
var _adv := Vector2.ZERO
var _anchor := Vector2.ZERO
var _spr: Sprite2D = null
var _mat: ShaderMaterial = null
var _arr := PackedVector4Array()
var _grid := PackedFloat32Array()
var _back := PackedFloat32Array()
var _grid_o := Vector2.ZERO
var _back_o := Vector2.ZERO
var _build: int = 0
var _live: bool = false
var _tagged: Dictionary = {}
var _tag_scan: float = 0.0


static func spawn(caster: Node2D, at: Vector2, dir: Vector2, sd: int, size: float, gas_time: float) -> Node2D:
	var scene: Node = caster.get_tree().current_scene if caster != null and caster.is_inside_tree() else null
	if scene == null:
		return null
	var g: Node2D = (load("res://scripts/ninja_gas.gd") as GDScript).new()
	g.set("host", caster)
	g.set("life_mult", gas_time / NM.Q_GAS_TIME)
	scene.add_child(g)
	g.call("_burst", at, dir, sd, size)
	return g


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_as_relative = false
	z_index = Z
	if _white == null:
		var im := Image.create(1, 1, false, Image.FORMAT_RGBA8)
		im.fill(Color.WHITE)
		_white = ImageTexture.create_from_image(im)
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	var pal := PackedVector3Array()
	for c: Color in PALETTE:
		pal.append(Vector3(c.r, c.g, c.b))
	_mat.set_shader_parameter("pal", pal)
	_spr = Sprite2D.new()
	_spr.texture = _white
	_spr.centered = false
	_spr.material = _mat
	add_child(_spr)
	_arr.resize(SLOTS)
	_grid.resize(GRID_W * GRID_H)
	_back.resize(GRID_W * GRID_H)


func _exit_tree() -> void:
	_drop_lifts(true)


func _burst(at: Vector2, dir: Vector2, sd: int, size: float) -> void:
	_anchor = at
	_aim = dir.normalized() if dir.length() > 0.1 else Vector2.RIGHT
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	for i in COUNT:
		var x := Puff.new()
		var an: float = i * 2.39996 + rng.randf_range(-0.2, 0.2)
		x.q = sqrt((i + 0.5) / float(COUNT))
		var o: Vector2 = (Vector2(cos(an) * 74.0, sin(an) * 43.0) * x.q + Vector2(0.0, -20.0 * (1.0 - x.q))) * size
		x.p = at
		x.v = o * 9.0
		x.life = (rng.randf_range(5.7, 6.5) - 0.5 * x.q) * life_mult
		x.big = (lerpf(19.0, 14.0, x.q) + rng.randf_range(-4.0, 4.0)) * lerpf(1.0, size, 0.7)
		x.j = rng.randf_range(-0.2, 0.2)
		x.k = rng.randf_range(0.65, 1.4)
		x.ph = rng.randf() * TAU
		x.order = o.y + rng.randf_range(-26.0, 26.0)
		_puffs.append(x)
	_puffs.sort_custom(func(a: Puff, b: Puff) -> bool: return a.order < b.order)
	_paint()


func center() -> Vector2:
	if _puffs.is_empty():
		return _anchor
	var c := Vector2.ZERO
	var w: float = 0.0
	for x: Puff in _puffs:
		c += x.p * (x.w + 0.01)
		w += x.w + 0.01
	return c / w


func _host_velocity() -> Vector2:
	if host == null or not is_instance_valid(host) or host.get("is_dead") == true:
		return Vector2.ZERO
	if host.has_method("predicted_velocity"):
		return host.call("predicted_velocity")
	return (host as CharacterBody2D).velocity if host is CharacterBody2D else Vector2.ZERO


func _process(delta: float) -> void:
	var dt: float = minf(delta, 0.05)
	t += dt
	var vel: Vector2 = _host_velocity()
	if vel.length() > 30.0:
		_aim = vel.normalized()
	_wind = _wind.move_toward(_aim * WIND_SPEED, WIND_ACCEL * dt)
	_adv += _wind * dt
	var pull: Vector2 = vel.limit_length(150.0)
	var at: Vector2 = host.global_position + Vector2(0.0, -8.0) if host != null and is_instance_valid(host) else Vector2.INF
	var ease_v: float = 1.0 - exp(-9.0 * dt)
	var i: int = 0
	while i < _puffs.size():
		var x: Puff = _puffs[i]
		var u: float = t / x.life
		if u >= 1.0:
			_puffs.remove_at(i)
			continue
		x.v = x.v.lerp(_wind * x.k + Vector2(cos(t * 1.3 + x.ph), sin(t * 1.7 + x.ph)) * 5.0, ease_v)
		if pull != Vector2.ZERO and at != Vector2.INF:
			var rel: Vector2 = x.p - at
			var d2: float = rel.length_squared()
			if d2 < 6000.0:
				x.v += (pull * 3.2 + rel.normalized() * pull.length() * 0.5) * exp(-d2 / 1300.0) * dt * 2.0
		x.p += x.v * dt
		x.r = x.big * minf(1.0, 0.3 + t * 5.5) * (1.0 + 0.05 * sin(t * 2.1 + x.ph)) * (1.0 + 0.085 * t / life_mult) * minf(1.0, (1.0 - u) * 5.0)
		if t < 0.6:
			x.r *= 1.0 + 0.16 * exp(-pow((t - 0.2) * 9.0, 2.0))
		x.w = clampf((1.0 - u) * 5.0, 0.0, 1.0)
		i += 1
	if _puffs.is_empty():
		queue_free()
		return
	_paint()
	_build_grid()
	_lift_bodies()
	_tag_creatures(dt)


func _paint() -> void:
	var lo := Vector2.INF
	var hi := -Vector2.INF
	for x: Puff in _puffs:
		var m := Vector2.ONE * (x.r / NM.PX + 9.0)
		var a: Vector2 = (x.p - _anchor) / NM.PX
		lo = lo.min(a - m)
		hi = hi.max(a + m)
	lo = lo.floor()
	var size: Vector2 = (hi - lo).ceil()
	var tn: float = t / life_mult
	var grow: float = 0.25 * smoothstep(0.1, 5.5, tn)
	var young: float = 6.0 * smoothstep(-0.25, 0.4, t)
	for i in _puffs.size():
		var x: Puff = _puffs[i]
		var a: Vector2 = (x.p - _anchor) / NM.PX
		_arr[i] = Vector4(a.x, a.y, x.r / NM.PX, floorf(clampf((x.q * 0.36 + grow + x.j) * young + 0.35, 0.0, 5.0)))
	_spr.global_position = _anchor + lo * NM.PX
	_spr.scale = size * NM.PX
	_mat.set_shader_parameter("b", _arr)
	_mat.set_shader_parameter("cnt", _puffs.size())
	_mat.set_shader_parameter("size", size)
	_mat.set_shader_parameter("org", lo)
	_mat.set_shader_parameter("adv", _adv / NM.PX)
	_mat.set_shader_parameter("t", t)
	_mat.set_shader_parameter("al", lerpf(0.62, 0.4, smoothstep(2.5, 6.2, tn)))


func _build_grid() -> void:
	if t < 0.1:
		return
	if not _live:
		_begin_grid()
		_splat(0, _puffs.size())
		_swap_grid()
		_live = true
		return
	if _build == 0:
		_begin_grid()
	var n: int = _puffs.size()
	_splat(n * _build / GRID_STEPS, n * (_build + 1) / GRID_STEPS)
	_build += 1
	if _build >= GRID_STEPS:
		_build = 0
		_swap_grid()


func _begin_grid() -> void:
	_back.fill(0.0)
	_back_o = center() - Vector2(GRID_W, GRID_H) * CELL * 0.5


func _swap_grid() -> void:
	var g: PackedFloat32Array = _grid
	_grid = _back
	_back = g
	_grid_o = _back_o


func _splat(from: int, to: int) -> void:
	for i in range(from, mini(to, _puffs.size())):
		var x: Puff = _puffs[i]
		var rr: float = maxf(1.0, x.r * x.r)
		var reach: float = x.r * 2.0
		var x0: int = maxi(0, int((x.p.x - reach - _back_o.x) / CELL))
		var x1: int = mini(GRID_W - 1, int((x.p.x + reach - _back_o.x) / CELL) + 1)
		var y0: int = maxi(0, int((x.p.y - reach / 1.35 - _back_o.y) / CELL))
		var y1: int = mini(GRID_H - 1, int((x.p.y + reach / 1.35 - _back_o.y) / CELL) + 1)
		for gy in range(y0, y1 + 1):
			var dy: float = (_back_o.y + gy * CELL - x.p.y) * 1.35
			for gx in range(x0, x1 + 1):
				var dx: float = _back_o.x + gx * CELL - x.p.x
				var d2: float = (dx * dx + dy * dy) / rr
				if d2 < 4.0:
					_back[gy * GRID_W + gx] += x.w * exp(-d2)


func density(p: Vector2) -> float:
	if not _live:
		return 0.0
	var g: Vector2 = (p - _grid_o) / CELL
	var ix: int = floori(g.x)
	var iy: int = floori(g.y)
	if ix < 0 or iy < 0 or ix >= GRID_W - 1 or iy >= GRID_H - 1:
		return 0.0
	var fx: float = g.x - ix
	var fy: float = g.y - iy
	var i: int = iy * GRID_W + ix
	var d: float = lerpf(lerpf(_grid[i], _grid[i + 1], fx), lerpf(_grid[i + GRID_W], _grid[i + GRID_W + 1], fx), fy)
	return 1.0 - exp(-1.15 * d)


func covers(body_pos: Vector2) -> bool:
	return density(body_pos + BODY) > HIDE_AT


func creatures_inside() -> Array:
	var out: Array = []
	if not _live or _puffs.is_empty():
		return out
	for e in EnemyQueryScript.candidates(get_tree(), center(), REACH * maxf(1.0, life_mult)):
		if is_instance_valid(e) and e is Node2D and e.get("is_dead") != true and covers((e as Node2D).global_position):
			out.append(e)
	return out


func _tag_creatures(dt: float) -> void:
	_tag_scan -= dt
	if _tag_scan > 0.0:
		return
	_tag_scan = 0.2
	if _tagged.size() >= STATUS_MAX:
		return
	for e in creatures_inside():
		var id: int = (e as Node).get_instance_id()
		if _tagged.has(id) or (e.has_method("is_poisoned") and e.call("is_poisoned")):
			continue
		_tagged[id] = true
		var fx: Node2D = StatusFx.instantiate() as Node2D
		if fx == null:
			continue
		var top: float = float(e.call("get_overhead_bar_offset")) if e.has_method("get_overhead_bar_offset") else -30.0
		fx.position = Vector2(0.0, top * 0.5)
		(e as Node).add_child(fx)
		fx.create_tween().tween_callback(fx.queue_free).set_delay(NM.Q_POISON_TIME)
		if _tagged.size() >= STATUS_MAX:
			return


func _lift_bodies() -> void:
	var now: int = Time.get_ticks_msec()
	for group: StringName in [&"player", &"remote_players"]:
		for p: Node in get_tree().get_nodes_in_group(group):
			var body: Node2D = p.get("anim") as Node2D if is_instance_valid(p) and p is Node2D else null
			if body != null and covers((p as Node2D).global_position):
				body.z_index = BODY_Z
				_lifted[body] = now + LIFT_HOLD
	_drop_lifts(false)


static func _drop_lifts(all: bool) -> void:
	var now: int = Time.get_ticks_msec()
	for body: Variant in _lifted.keys():
		if not is_instance_valid(body):
			_lifted.erase(body)
		elif all or now > int(_lifted[body]):
			(body as Node2D).z_index = 0
			_lifted.erase(body)
