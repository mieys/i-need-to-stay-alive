class_name KorsanGhostShip
extends Node2D


signal arrived(pos: Vector2)

const EnemyQueryScript := preload("res://scripts/enemy_world/enemy_query.gd")
const SHEET := preload("res://assets/fx/korsan/gemi_sheet.png")
const SHEET_VERTICAL := preload("res://assets/fx/korsan/gemi_dikey_sheet.png")
const WAKE := preload("res://assets/fx/korsan/gemi_iz.png")

const SPEED := 160.0
const RANGE := 560.0
const MIN_TRAVEL := 110.0
const START_OFFSET := 30.0
const BLAST_RADIUS := 240.0
const DAMAGE_RATIO := 15.0
const CHECK_INTERVAL := 0.1
const SAMPLE_STEP := 35.0
const FLEET_ANGLE := deg_to_rad(24.0)
const FLEET_DAMAGE_MULT := 0.5
const WAVE_SPEED := 850.0
const WAVE_STEP := 0.05

const TEXEL := 0.903
const FRAMES := 12
const FPS := 11.0
const SPRITE_POS := Vector2(-5.0, -26.0)
const VERTICAL_POS := Vector2(0.0, -12.0)
const VERTICAL_BIAS := 1.2
const RISE_TIME := 0.25
const RISE_DEPTH := 12.0
const REMOTE_GRACE := 0.6
const WAKE_INTERVAL := 0.18
const WAKE_LIFE := 1.3
const WAKE_REGIONS: Array[Rect2] = [Rect2(0, 0, 69, 15), Rect2(0, 17, 102, 17)]

var dir: Vector2 = Vector2.RIGHT
var blast_radius: float = BLAST_RADIUS
var network_visual: bool = false

var _start: Vector2 = Vector2.ZERO
var _travel: float = 0.0
var _t: float = 0.0
var _check: float = 0.0
var _wake_t: float = 0.0
var _side: float = 1.0
var _done: bool = false
var _sprite: Sprite2D = null
var _wakes: Array = []


static func crowd_score(points: PackedVector2Array, at: float, radius: float) -> float:
	var total: float = 0.0
	for p in points:
		var d: float = p.distance_to(Vector2(at, 0.0))
		if d <= radius:
			total += 1.0 - 0.5 * d / radius
	return total


static func should_blow(points: PackedVector2Array, travel: float, radius: float) -> bool:
	if travel < MIN_TRAVEL:
		return false
	var here: float = crowd_score(points, travel, radius)
	if here <= 0.0:
		return false
	var s: float = travel + SAMPLE_STEP
	while s <= RANGE:
		if crowd_score(points, s, radius) > here:
			return false
		s += SAMPLE_STEP
	return true


func launch(from: Vector2, direction: Vector2, radius: float, facing_side: float = 1.0) -> void:
	dir = direction.normalized() if direction.length() > 0.01 else Vector2.RIGHT
	blast_radius = radius
	_start = from + dir * START_OFFSET
	global_position = _start
	_side = signf(dir.x) if absf(dir.x) > 0.1 else (signf(facing_side) if facing_side != 0.0 else 1.0)
	if is_instance_valid(_sprite):
		_apply_sprite()


func _ready() -> void:
	z_index = 5
	_sprite = Sprite2D.new()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(_sprite)
	_apply_sprite()


func is_vertical() -> bool:
	return absf(dir.y) > absf(dir.x) * VERTICAL_BIAS


func _apply_sprite() -> void:
	var vertical: bool = is_vertical()
	var sheet: Texture2D = SHEET_VERTICAL if vertical else SHEET
	if _sprite.texture != sheet:
		_sprite.frame = 0
		_sprite.texture = sheet
		_sprite.hframes = FRAMES
		_sprite.vframes = 2 if vertical else 1
	var rise: float = clampf(_t / RISE_TIME, 0.0, 1.0)
	var flip: float = 1.0 if vertical else _side
	var at: Vector2 = VERTICAL_POS if vertical else SPRITE_POS
	_sprite.frame = int(_t * FPS) % FRAMES + (FRAMES if vertical and dir.y > 0.0 else 0)
	_sprite.scale = Vector2(TEXEL * flip, TEXEL)
	_sprite.position = Vector2(at.x * flip, at.y + RISE_DEPTH * (1.0 - rise)) * TEXEL
	_sprite.modulate.a = snappedf(rise, 0.25)


func _process(delta: float) -> void:
	_t += delta
	_update_wakes(delta)
	if _done:
		if _wakes.is_empty():
			queue_free()
		return
	_travel = minf(_travel + SPEED * delta, RANGE)
	global_position = _start + dir * _travel
	_apply_sprite()
	if network_visual:
		if _t > RANGE / SPEED + REMOTE_GRACE:
			finish()
		return
	_check -= delta
	if _travel >= RANGE:
		_arrive()
	elif _check <= 0.0:
		_check = CHECK_INTERVAL
		if should_blow(_enemy_points(), _travel, blast_radius):
			_arrive()


func _enemy_points() -> PackedVector2Array:
	var out := PackedVector2Array()
	var half: float = (RANGE - _travel) * 0.5
	var mid: Vector2 = global_position + dir * half
	for e in EnemyQueryScript.candidates(get_tree(), mid, half + blast_radius):
		if not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		var off: Vector2 = (e as Node2D).global_position - _start
		var local := Vector2(off.dot(dir), off.cross(dir))
		if absf(local.y) <= blast_radius:
			out.append(local)
	return out


func _arrive() -> void:
	var pos: Vector2 = global_position
	finish()
	arrived.emit(pos)


func finish() -> void:
	_done = true
	if is_instance_valid(_sprite):
		_sprite.visible = false


func _update_wakes(delta: float) -> void:
	for i in range(_wakes.size() - 1, -1, -1):
		_wakes[i]["t"] += delta
		if _wakes[i]["t"] >= WAKE_LIFE:
			_wakes.remove_at(i)
	if not _done:
		_wake_t -= delta
		if _wake_t <= 0.0:
			_wake_t = WAKE_INTERVAL
			var back: Vector2 = Vector2(0.0, -signf(dir.y) * 40.0) if is_vertical() else Vector2(-_side * 46.0, 0.0)
			_wakes.append({"p": global_position + back + Vector2(randf_range(-5.0, 5.0), randf_range(-7.0, 7.0)), "r": randi() % WAKE_REGIONS.size(), "t": 0.0})
	queue_redraw()


func _draw() -> void:
	for w: Dictionary in _wakes:
		var r: Rect2 = WAKE_REGIONS[int(w["r"])]
		var size: Vector2 = r.size * TEXEL
		var a: float = snappedf(1.0 - float(w["t"]) / WAKE_LIFE, 0.2)
		draw_texture_rect_region(WAKE, Rect2(to_local(w["p"]) - size * 0.5, size), r, Color(1.0, 1.0, 1.0, a))
