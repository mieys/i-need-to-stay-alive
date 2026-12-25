extends Node2D


const YinYang := preload("res://scripts/yinyang_book.gd")
const YT := preload("res://scripts/yildiz_tozu_fx.gd")
const AllyFxDensity := preload("res://scripts/ally_fx_density.gd")
const BeltShader := preload("res://shaders/yildiz_kusagi.gdshader")
const NODE_NAME := "YildizKusagi"
const VFX := "yildiz_kusagi"
const MAX_STARS := 6
const SLOTS := 8
const RADIUS := 54.0
const SQUASH := 0.52
const SPIN := 3.3
const CENTER := Vector2(0.0, -2.0)
const HALF := Vector2(80.0, 60.0)
const GROW_TIME := 0.25
const FLASH_TIME := 0.2
const TRAIL_EVERY := 0.12
const HEARTBEAT := 2.0
const REMOTE_LEASE := 5.0
const DRIVER_GRACE := 0.6

var stars: int = 0
var remote: bool = false

var _driver: Node = null
var _no_driver: float = 0.0
var _t: float = 0.0
var _beat: float = 0.0
var _lease: float = REMOTE_LEASE
var _trail: float = 0.0
var _fade: float = 1.0
var _grow := PackedFloat32Array()
var _flash := PackedFloat32Array()
var _front: Node2D = null
var _back: Node2D = null


static func on(who: Node) -> Node2D:
	if who == null or not is_instance_valid(who):
		return null
	var b: Node = who.get_node_or_null(NODE_NAME)
	return b as Node2D if b != null and not b.is_queued_for_deletion() else null


static func ensure(who: Node, is_remote: bool = false) -> Node2D:
	var b: Node2D = on(who)
	if b != null or who == null or not is_instance_valid(who):
		return b
	b = (load("res://scripts/yildiz_kusagi_fx.gd") as GDScript).new()
	b.name = NODE_NAME
	b.set("remote", is_remote)
	who.add_child(b)
	return b


static func show_remote(rp: Node, count: int) -> void:
	var b: Node2D = on(rp) if count <= 0 else ensure(rp, true)
	if b != null:
		b.call("receive", count)


func _init() -> void:
	_grow.resize(SLOTS)
	_flash.resize(SLOTS)


func _ready() -> void:
	_front = _panel(1.0, YinYang.Z_FRONT)
	_back = _panel(-1.0, 1)
	if remote:
		_fade = AllyFxDensity.mult_for(self, get_parent())
	_push()


func _panel(side: float, z: int) -> Node2D:
	var n := Node2D.new()
	n.top_level = true
	n.z_as_relative = false
	n.z_index = z
	var m := ShaderMaterial.new()
	m.shader = BeltShader
	m.set_shader_parameter("front", side)
	m.set_shader_parameter("count", MAX_STARS)
	m.set_shader_parameter("R", RADIUS)
	n.material = m
	n.draw.connect(func() -> void: n.draw_rect(Rect2(-HALF, HALF * 2.0), Color.WHITE))
	add_child(n)
	return n


func center() -> Vector2:
	return (get_parent() as Node2D).global_position + CENTER


func star_offset(i: int) -> Vector2:
	var a: float = _t * SPIN + float(i) * TAU / float(MAX_STARS)
	return Vector2(cos(a) * RADIUS, sin(a) * RADIUS * SQUASH)


func star_ready(i: int) -> bool:
	return i < stars and _grow[i] >= 1.0


func set_stars(count: int) -> void:
	var c: int = clampi(count, 0, MAX_STARS)
	if c == stars:
		return
	stars = c
	_beat = 0.0
	if not remote:
		_send()


func receive(count: int) -> void:
	_lease = REMOTE_LEASE
	set_stars(count)


func claim(who: Node) -> bool:
	if _driver == null or not is_instance_valid(_driver) or _driver.is_queued_for_deletion() or not _driver.is_inside_tree():
		_driver = who
	return _driver == who


func flash(i: int, at: Vector2, sparks: int) -> void:
	_flash[i] = 1.0
	var out: Vector2 = (at - center()).normalized()
	for j in sparks:
		YT.emit(get_tree(), {"pos": at + Vector2(0.0, -8.0), "vel": out.rotated(randf_range(-0.9, 0.9)) * randf_range(50.0, 100.0),
			"drag": 4.0, "life": 0.4, "kind": YT.TWINKLE, "big": j == 0})


func _send() -> void:
	if is_inside_tree() and NetworkManager.net_active(self):
		NetworkManager.send_player_vfx(YinYang.my_peer(get_tree()), VFX, (get_parent() as Node2D).global_position, {"n": stars})


func _process(delta: float) -> void:
	_t += delta
	if remote:
		_lease -= delta
		if _lease <= 0.0:
			set_stars(0)
	else:
		_no_driver = 0.0 if is_instance_valid(_driver) and _driver.is_inside_tree() else _no_driver + delta
		if _no_driver > DRIVER_GRACE:
			set_stars(0)
		_beat += delta
		if stars > 0 and _beat >= HEARTBEAT:
			_beat = 0.0
			_send()
	var alive: bool = stars > 0
	for i in MAX_STARS:
		_grow[i] = move_toward(_grow[i], 1.0 if i < stars else 0.0, delta / GROW_TIME)
		_flash[i] = maxf(0.0, _flash[i] - delta / FLASH_TIME)
		alive = alive or _grow[i] > 0.0
	if not alive:
		queue_free()
		return
	_trail += delta
	if _trail >= TRAIL_EVERY:
		_trail = 0.0
		if randf() <= _fade:
			for i in MAX_STARS:
				if star_ready(i):
					YT.emit(get_tree(), {"pos": center() + star_offset(i), "vel": Vector2(randf_range(-10.0, 10.0), randf_range(-14.0, 2.0)),
						"life": 0.45, "kind": YT.TWINKLE})
	_push()


func _push() -> void:
	var at: Vector2 = (center() / YT.PX).floor() * YT.PX
	for n: Node2D in [_front, _back]:
		n.global_position = at
		var m := n.material as ShaderMaterial
		m.set_shader_parameter("t", _t)
		m.set_shader_parameter("spin", fmod(_t * SPIN, TAU))
		m.set_shader_parameter("grow", _grow)
		m.set_shader_parameter("hitf", _flash)
		m.set_shader_parameter("fade", _fade)
