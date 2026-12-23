extends Node2D


const EnemyTime := preload("res://scripts/enemy_time.gd")
const D := preload("res://scripts/creature_fx_draw.gd")
const AbilitiesScript := preload("res://scripts/enemy_abilities.gd")
const TEXEL := D.TEXEL
const GY := D.GROUND_Y
const ARC_MIN := 52.0
const SPIN := 7.0
const TRAIL_EVERY := 0.03
const WARN_RED := Color8(232, 70, 48)
const OUTLINE := Color8(12, 14, 28)
const ROCK := [Color8(36, 44, 74), Color8(62, 76, 116), Color8(104, 124, 170)]
const GEM := [Color8(42, 112, 222), Color8(150, 210, 255)]
const CORE := [Color8(255, 132, 40), Color8(255, 226, 140)]
const SIZE := Vector2i(13, 12)

static var _tex: Texture2D = null

var data: Dictionary = {}
var authoritative: bool = false
var source: Node2D = null
var damage: float = 0.0
var _had_source: bool = false

var _warn: float = 0.95
var _radius: float = 44.0
var _lvl: int = 3
var _from: Vector2 = Vector2(0.0, -60.0)
var _t: float = 0.0
var _landed: bool = false
var _sprite: Sprite2D = null
var _air: Node2D = null
var _trail: Array = []
var _trail_acc: float = 0.0


static func build_image() -> Image:
	var img := Image.create(SIZE.x, SIZE.y, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var c := Vector2(SIZE.x * 0.5 - 0.5, SIZE.y * 0.5 - 0.5)
	var inside := func(x: int, y: int) -> bool:
		var d := Vector2(x, y) - c
		var a: float = atan2(d.y, d.x)
		var r: float = 5.4 + 0.7 * sin(a * 3.0 + 0.8) + 0.4 * sin(a * 5.0)
		return Vector2(d.x, d.y * 1.08).length() <= r
	for y in range(SIZE.y):
		for x in range(SIZE.x):
			if not inside.call(x, y):
				continue
			var edge: bool = not (inside.call(x + 1, y) and inside.call(x - 1, y) and inside.call(x, y + 1) and inside.call(x, y - 1))
			if edge:
				img.set_pixel(x, y, OUTLINE)
				continue
			var d := Vector2(x, y) - c
			var lit: float = -d.x * 0.45 - d.y * 0.7
			img.set_pixel(x, y, ROCK[2] if lit > 2.4 else (ROCK[1] if lit > -1.6 else ROCK[0]))
	for p: Vector2i in [Vector2i(4, 3), Vector2i(5, 3), Vector2i(4, 4), Vector2i(8, 7), Vector2i(9, 6), Vector2i(9, 7)]:
		img.set_pixel(p.x, p.y, GEM[0])
	for p: Vector2i in [Vector2i(4, 3), Vector2i(9, 6)]:
		img.set_pixel(p.x, p.y, GEM[1])
	for p: Vector2i in [Vector2i(3, 7), Vector2i(4, 7), Vector2i(5, 6), Vector2i(6, 6), Vector2i(7, 5), Vector2i(6, 8)]:
		img.set_pixel(p.x, p.y, CORE[0])
	img.set_pixel(5, 6, CORE[1])
	img.set_pixel(6, 6, CORE[1])
	return img


static func texture() -> Texture2D:
	if _tex == null:
		_tex = ImageTexture.create_from_image(build_image())
	return _tex


func _ready() -> void:
	_had_source = source != null
	_warn = maxf(float(data.get("warn", 0.95)), 0.1)
	_radius = float(data.get("radius", 44.0))
	_lvl = clampi(int(data.get("lvl", 3)), 1, 3)
	_from = Vector2(data.get("from", Vector2(0.0, -60.0)))
	_air = Node2D.new()
	_air.z_index = 11
	add_child(_air)
	_air.draw.connect(_draw_air)
	_sprite = Sprite2D.new()
	_sprite.texture = texture()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.scale = Vector2.ONE * TEXEL
	_sprite.position = _from
	_air.add_child(_sprite)
	EnemyTime.wait(get_tree(), _warn + 1.2).timeout.connect(func() -> void:
		if is_instance_valid(self):
			queue_free())


func _pos(k: float) -> Vector2:
	var h: float = ARC_MIN + _from.length() * 0.24
	return _from * (1.0 - k) + Vector2(0.0, -h * 4.0 * k * (1.0 - k))


func _process(delta: float) -> void:
	delta = EnemyTime.dt(delta)
	_t += delta
	if not _landed:
		var k: float = clampf(_t / _warn, 0.0, 1.0)
		var p: Vector2 = _pos(k)
		_sprite.position = p
		_sprite.rotation += SPIN * delta
		_trail_acc += delta
		while _trail_acc >= TRAIL_EVERY:
			_trail_acc -= TRAIL_EVERY
			_trail.append({"p": p + Vector2(randf_range(-2.0, 2.0), randf_range(-2.0, 2.0)), "t": 0.0, "life": randf_range(0.22, 0.34),
				"ember": randf() < 0.55})
		if _t >= _warn:
			_land()
	for i in range(_trail.size() - 1, -1, -1):
		var q: Dictionary = _trail[i]
		q["t"] = float(q["t"]) + delta
		q["p"] = Vector2(q["p"]) + Vector2(0.0, -10.0 * delta if bool(q["ember"]) else 6.0 * delta)
		if float(q["t"]) >= float(q["life"]):
			_trail.remove_at(i)
	queue_redraw()
	_air.queue_redraw()


func _land() -> void:
	_landed = true
	_sprite.visible = false
	if _had_source and not is_instance_valid(source):
		return
	var d: Dictionary = {"warn": 0.0, "radius": _radius, "lvl": _lvl, "kind": "boulder", "sparks": true, "fixed": true}
	AbilitiesScript.spawn_world_fx(get_tree(), "creature_slam", global_position, d, authoritative, source, damage)


func _draw() -> void:
	if _landed:
		return
	var k: float = clampf(_t / _warn, 0.0, 1.0)
	var pulse: float = 0.5 + 0.5 * sin(_t * lerpf(8.0, 24.0, k))
	D.ground_disc(self, Vector2.ZERO, _radius, Color(WARN_RED, 0.06 + 0.06 * k))
	D.ground_ring(self, Vector2.ZERO, _radius, 1.0, Color(WARN_RED, 0.4 + 0.35 * pulse), 16, 0.55, _t * 1.5)
	D.ground_ring(self, Vector2.ZERO, _radius * (1.0 - k) + 5.0, 1.0, Color(WARN_RED, 0.75))
	var sr: float = (2.0 + 6.0 * k) * TEXEL
	D.ground_disc(self, Vector2.ZERO, sr, Color(0.05, 0.03, 0.06, 0.2 + 0.3 * k))


func _draw_air() -> void:
	for q: Dictionary in _trail:
		var u: float = float(q["t"]) / float(q["life"])
		var p: Vector2 = Vector2(q["p"])
		if bool(q["ember"]):
			D.px(_air, p, Color(CORE[0], 1.0 - u), 1)
			if u < 0.4:
				D.px(_air, p, Color(CORE[1], 1.0 - u * 2.0), 1)
		else:
			D.disc(_air, p, 1.4 * (1.0 - u * 0.5), Color(ROCK[1], 0.6 * (1.0 - u)))
	if not _landed and _sprite:
		var p: Vector2 = _sprite.position
		var glow: float = 0.35 + 0.2 * sin(_t * 30.0)
		D.disc(_air, p, 7.5, Color(CORE[0], glow * 0.25))
