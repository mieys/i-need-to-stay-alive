extends Node2D
## Mavi Küre kalkan taşıyıcısı (madde 1136, "Yıldız Tozu"): küçük yıldız + iki ardıl ışıltı kavisle alıcıya uçar,
## ayaklarında döner, gövdesi boyunca sarmal çizip başında ışıltılara dağılır. Alıcı yoksa düşmanda küçük yıldız patlaması.
## Evreler (testler bakar): 0 yükseliş, 1 uçuş, 2 alıcıda sarmal, 3 bitti. Her istemcide yerel üretilir.


const YinYang := preload("res://scripts/yinyang_book.gd")
const YT := preload("res://scripts/yildiz_tozu_fx.gd")
const HitScene := preload("res://scenes/fx_yinyang_hit.tscn")
const KureFx := preload("res://scripts/yinyang_kure_fx.gd")
const SPIRAL_TIME := 0.95
const SPIRAL_BURST := 0.78
const SPARKS := 6
const FEET := 11.0
const CLIMB := 24.0
const TRAIL_LAG: Array[int] = [3, 6]
const HIST := 8
const DUST_EVERY := 0.022

var start: Vector2 = Vector2.ZERO
var drift: Vector2 = Vector2.RIGHT
var rcp: Node2D = null
var enemy: Node2D = null
var owner_node: Node2D = null
var crit: bool = false

var _t: float = 0.0
var _phase: int = 0
var _t0: float = 0.0
var _from: Vector2 = Vector2.ZERO
var _ctrl: Vector2 = Vector2.ZERO
var _dur: float = 0.3
var _last_dest: Vector2 = Vector2.ZERO
var _hist: Array[Vector2] = []
var _dust_acc: float = 0.0
var _burst_done: bool = false
var _back: Node2D = null
var _glow: Sprite2D = null


func _ready() -> void:
	z_index = YinYang.Z_FRONT
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	global_position = start
	_last_dest = start
	_back = Node2D.new()
	_back.z_as_relative = false
	_back.z_index = -1
	_back.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_back.draw.connect(_draw_back)
	add_child(_back)
	_glow = YT.make_glow(self)
	KureFx.notify_shot(get_tree(), start)
	get_tree().create_timer(3.0, false).timeout.connect(func() -> void:
		if is_instance_valid(self):
			queue_free())


func _dest() -> Vector2:
	if is_instance_valid(rcp):
		_last_dest = rcp.global_position + YinYang.WAIST
	elif is_instance_valid(enemy) and enemy.get("is_dead") != true:
		_last_dest = preload("res://scripts/enemy_aim.gd").point(enemy)
	return _last_dest


func _begin_flight() -> void:
	_phase = 1
	_from = global_position
	var dest: Vector2 = _dest()
	var d: Vector2 = dest - _from
	if is_instance_valid(rcp) and rcp == owner_node:
		_ctrl = _from + Vector2(-6.0, -12.0)
	elif not is_instance_valid(rcp):
		_ctrl = _from + d * 0.4 + Vector2(0.0, -8.0)
	else:
		var mid: Vector2 = (_from + dest) * 0.5
		var nv: Vector2 = Vector2(-d.y, d.x).normalized()
		var bow: float = maxf(12.0, d.length() * 0.25)
		var ca: Vector2 = mid + nv * bow
		var cb: Vector2 = mid - nv * bow
		if is_instance_valid(owner_node):
			var own: Vector2 = owner_node.global_position
			_ctrl = ca if ca.distance_to(own) > cb.distance_to(own) else cb
		else:
			_ctrl = ca if ca.y < cb.y else cb
	_dur = clampf(d.length() / YinYang.LIGHT_SPEED, YinYang.LIGHT_MIN, YinYang.LIGHT_MAX)


func _process(delta: float) -> void:
	_t += delta
	match _phase:
		0:
			var o: Array = YinYang.rise_offsets(_t, drift)
			global_position = start + (o[1] as Vector2)
			z_index = YinYang.Z_FRONT + (0 if float(o[2]) > 0.0 else 1)
			_fly_fx(delta)
			if _t >= YinYang.RISE:
				_begin_flight()
		1:
			var u: float = clampf((_t - YinYang.RISE) / _dur, 0.0, 1.0)
			var e: float = u * u * (3.0 - 2.0 * u)
			var dest: Vector2 = _dest()
			var a: Vector2 = _from.lerp(_ctrl, e)
			var b: Vector2 = _ctrl.lerp(dest, e)
			global_position = a.lerp(b, e)
			z_index = YinYang.Z_FRONT
			_fly_fx(delta)
			if u >= 1.0:
				if is_instance_valid(rcp):
					_phase = 2
					_t0 = _t
					_hist.clear()
				else:
					_enemy_burst(dest)
		2:
			global_position = _dest()
			var k: float = clampf((_t - _t0) / SPIRAL_TIME, 0.0, 1.0)
			YT.set_glow(_glow, global_position, 14.0, YT.C2, 0.28 * (1.0 - k))
			if k >= SPIRAL_BURST and not _burst_done:
				_burst_done = true
				_spiral_burst(k)
			queue_redraw()
			_back.queue_redraw()
			if k >= 1.0:
				_phase = 3
				queue_free()


func _fly_fx(delta: float) -> void:
	_hist.push_front(global_position)
	if _hist.size() > HIST:
		_hist.pop_back()
	YT.set_glow(_glow, global_position, 7.0 if crit else 6.0, YT.C2, 0.45)
	queue_redraw()
	_dust_acc += delta
	if _dust_acc >= DUST_EVERY:
		_dust_acc = 0.0
		YT.emit(get_tree(), {"pos": global_position + Vector2(randf_range(-1.2, 1.2), randf_range(-1.2, 1.2)),
			"vel": Vector2(randf_range(-5.0, 5.0), randf_range(-5.0, 5.0)), "life": 0.32, "kind": YT.DOT})


func _enemy_burst(at: Vector2) -> void:
	_phase = 3
	var fx: Node2D = HitScene.instantiate()
	fx.set("small", true)
	get_tree().current_scene.add_child(fx)
	fx.global_position = at
	queue_free()


## Sarmal: 0-0,3 ayaklarda daralan halka, 0,3-0,78 gövde boyunca tırmanış; önde parlak artı, arkada sönük nokta.
func _spark_pos(i: int, k: float) -> Vector2:
	var a: float = float(i) / float(SPARKS) * TAU + k * 14.0
	var ru: float
	var hy: float = 0.0
	if k < 0.3:
		ru = lerpf(15.0, 10.0, 1.0 - pow(1.0 - k / 0.3, 3.0))
	else:
		var s: float = (k - 0.3) / (SPIRAL_BURST - 0.3)
		ru = lerpf(10.0, 8.0, s)
		hy = -CLIMB * s * s * (3.0 - 2.0 * s)
	var c: Vector2 = global_position - YinYang.WAIST
	return Vector2(c.x + cos(a) * ru, c.y + FEET + hy + sin(a) * ru * 0.38)


func _spiral_burst(k: float) -> void:
	var c: Vector2 = global_position - YinYang.WAIST
	for i in range(SPARKS):
		var a: float = float(i) / float(SPARKS) * TAU + k * 14.0
		YT.emit(get_tree(), {"pos": Vector2(c.x + cos(a) * 9.0, c.y + FEET - CLIMB + sin(a) * 3.0), "vel": Vector2(0.0, -8.0),
			"life": 0.45, "kind": YT.TWINKLE, "big": i % 2 == 1})


func _draw() -> void:
	draw_set_transform_matrix(get_global_transform().affine_inverse())
	if _phase <= 1:
		var n: int = 3 if crit else 2
		for j in TRAIL_LAG:
			if _hist.size() > j:
				var g: Vector2i = YT.grid(_hist[j])
				YT.cell(self, g.x, g.y, YT.C0, 0.9)
				YT.cell(self, g.x + 1, g.y, YT.C2, 0.5)
				YT.cell(self, g.x - 1, g.y, YT.C2, 0.5)
		YT.star(self, global_position, _t, n)
	elif _phase == 2:
		var k: float = clampf((_t - _t0) / SPIRAL_TIME, 0.0, 1.0)
		if k >= SPIRAL_BURST:
			return
		for i in range(SPARKS):
			var a: float = float(i) / float(SPARKS) * TAU + k * 14.0
			if sin(a) <= 0.0:
				continue
			var g: Vector2i = YT.grid(_spark_pos(i, k))
			YT.cell(self, g.x, g.y, YT.W)
			YT.plus(self, g.x, g.y, 1, YT.C2, 0.7)


func _draw_back() -> void:
	if _phase != 2:
		return
	_back.draw_set_transform_matrix(_back.get_global_transform().affine_inverse())
	var k: float = clampf((_t - _t0) / SPIRAL_TIME, 0.0, 1.0)
	if k >= SPIRAL_BURST:
		return
	for i in range(SPARKS):
		var a: float = float(i) / float(SPARKS) * TAU + k * 14.0
		if sin(a) > 0.0:
			continue
		var g: Vector2i = YT.grid(_spark_pos(i, k))
		YT.cell(_back, g.x, g.y, YT.C1, 0.6)
