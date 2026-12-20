extends Node2D


const PhysicsInterpScript := preload("res://scripts/physics_interp.gd")
const EnemyQueryScript := preload("res://scripts/enemy_world/enemy_query.gd")
const BurnFxScene := preload("res://scenes/fx_burn_status.tscn")

const LAYER_GROUP := "ember_aura_layer"
const FADE_TIME := 0.25
const C_BASE := Color(0.6, 0.14, 0.03, 0.14)
const C_RIM := Color(1.0, 0.55, 0.15)
const C_BAND := Color(1.0, 0.42, 0.1)
const C_EMBER_HOT := Color(1.0, 0.85, 0.45)
const C_EMBER_COLD := Color(0.9, 0.3, 0.05)
const EMBERS_PER_RADIUS := 0.2
const BURN_SCAN := 0.2
const BURN_KEEP := 0.45

var on: bool = false
var radius: float = 60.0
var cell: float = 0.903
var feet: Vector2 = Vector2(0.0, 11.0)

var _t: float = 0.0
var _fade: float = 0.0
var _burn_acc: float = 0.0
var _burning: Dictionary = {}
var _base: Node2D = null
var _glow: Node2D = null


func is_faded_out() -> bool:
	return not on and _fade <= 0.0


func layers() -> Array[Node2D]:
	var out: Array[Node2D] = []
	for n: Node2D in [_base, _glow]:
		if n != null and is_instance_valid(n):
			out.append(n)
	return out


func _process(delta: float) -> void:
	var host: Node2D = get_parent() as Node2D
	if host == null:
		return
	_t += delta
	_fade = move_toward(_fade, 1.0 if on else 0.0, delta / FADE_TIME)
	var center: Vector2 = PhysicsInterpScript.visual_position(host) + feet
	_tick_burn(delta, center)
	var shown: bool = _fade > 0.0 and host.is_visible_in_tree()
	if shown and layers().size() < 2:
		_make_layers(host)
	for n: Node2D in layers():
		n.visible = shown
		if shown:
			n.global_position = center
			n.queue_redraw()


func _make_layers(host: Node2D) -> void:
	_free_layers()
	var parent: Node = host.get_parent()
	if parent == null:
		return
	_base = _make_layer(_draw_base)
	_glow = _make_layer(_draw_glow)
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = m
	var map_node: Node = parent.get_node_or_null("Harita")
	var at: int = map_node.get_index() + 1 if map_node != null else host.get_index()
	parent.add_child(_base)
	parent.move_child(_base, at)
	parent.add_child(_glow)
	parent.move_child(_glow, at + 1)


func _make_layer(drawer: Callable) -> Node2D:
	var n := Node2D.new()
	n.add_to_group(LAYER_GROUP)
	n.draw.connect(drawer)
	return n


func _free_layers() -> void:
	for n: Node2D in layers():
		n.queue_free()
	_base = null
	_glow = null


func _exit_tree() -> void:
	_clear_burn()
	_free_layers()


func _tick_burn(delta: float, center: Vector2) -> void:
	if not on or _fade < 1.0:
		if not _burning.is_empty():
			_clear_burn()
		return
	_burn_acc += delta
	if _burn_acc < BURN_SCAN:
		return
	_burn_acc = 0.0
	for e in EnemyQueryScript.candidates(get_tree(), center, radius):
		if not is_instance_valid(e) or e.get("is_dead") == true or not (e is Node2D):
			continue
		if (e as Node2D).global_position.distance_to(center) > radius:
			continue
		var id: int = e.get_instance_id()
		var own: Variant = e.get("_burn_status_fx")
		var own_on: bool = own is Node and is_instance_valid(own)
		if _burning.has(id):
			_burning[id][2] = -INF if own_on else _t
			continue
		if own_on:
			continue
		var fx: Node2D = BurnFxScene.instantiate()
		e.add_child(fx)
		_burning[id] = [e, fx, _t]
	for id: int in _burning.keys():
		var rec: Array = _burning[id]
		if not is_instance_valid(rec[0]) or not is_instance_valid(rec[1]) or rec[0].get("is_dead") == true or _t - float(rec[2]) > BURN_KEEP:
			if is_instance_valid(rec[1]):
				(rec[1] as Node).queue_free()
			_burning.erase(id)


func _clear_burn() -> void:
	for id: int in _burning.keys():
		var fx: Variant = _burning[id][1]
		if is_instance_valid(fx):
			(fx as Node).queue_free()
	_burning.clear()


func _h(i: float) -> float:
	var v: float = sin(i * 12.9898 + 78.233) * 43758.5453
	return v - floor(v)


func _cells() -> float:
	return round(radius / cell * (1.0 - pow(1.0 - _fade, 3.0)))


func _draw_base() -> void:
	var r: float = _cells()
	if r < 2.0:
		return
	var br: float = 0.5 + 0.5 * sin(_t * 2.0)
	_disc(_base, r, Color(C_BASE, C_BASE.a * _fade))
	_ring(_base, r, 1.0, Color(C_RIM, (0.75 + 0.1 * br) * _fade))
	for i in int(radius * EMBERS_PER_RADIUS):
		var cyc: float = _t * 0.5 + _h(i + 400.0)
		var n: float = floor(cyc)
		var life: float = cyc - n
		var ang: float = _h(i * 7.3 + n * 13.1 + 200.0) * TAU
		var d: float = sqrt(_h(i * 5.1 + n * 9.7 + 300.0)) * (r - 3.0)
		var c: Color = C_EMBER_HOT.lerp(C_EMBER_COLD, life)
		c.a = sin(life * PI) * _fade
		var at := Vector2(roundi(cos(ang) * d + sin(_t * 1.5 + i)), roundi(sin(ang) * d - life * 8.0))
		_base.draw_rect(Rect2(at * cell, Vector2(cell, cell)), c)


func _draw_glow() -> void:
	var r: float = _cells()
	if r < 2.0:
		return
	var br: float = 0.5 + 0.5 * sin(_t * 2.0)
	_disc(_glow, r - 1.0, Color(C_BAND, 0.05 * _fade))
	_ring(_glow, r - 1.0, 12.0, Color(C_BAND, (0.05 + 0.02 * br) * _fade))
	_ring(_glow, r - 1.0, 6.0, Color(C_BAND, (0.07 + 0.02 * br) * _fade))
	_ring(_glow, r - 1.0, 2.0, Color(C_RIM, 0.1 * _fade))


func _span(ci: Node2D, x0: int, x1: int, y: int, c: Color) -> void:
	if x1 >= x0:
		ci.draw_rect(Rect2(Vector2(x0, y) * cell, Vector2((x1 - x0 + 1) * cell, cell)), c)


func _disc(ci: Node2D, r: float, c: Color) -> void:
	var ry: int = int(ceil(r))
	for dy in range(-ry, ry + 1):
		if absf(dy) > r:
			continue
		var xo: int = int(floor(sqrt(r * r - dy * dy)))
		_span(ci, -xo, xo, dy, c)


func _ring(ci: Node2D, r: float, th: float, c: Color) -> void:
	var ri: float = maxf(0.0, r - th)
	var ry: int = int(ceil(r))
	for dy in range(-ry, ry + 1):
		if absf(dy) > r:
			continue
		var xo: int = int(floor(sqrt(r * r - dy * dy)))
		if absf(dy) < ri:
			var xi: int = int(floor(sqrt(ri * ri - dy * dy)))
			_span(ci, -xo, -xi - 1, dy, c)
			_span(ci, xi + 1, xo, dy, c)
		else:
			_span(ci, -xo, xo, dy, c)
