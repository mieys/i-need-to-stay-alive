extends Node2D
class_name StoryShip


const BACK: Texture2D = preload("res://assets/story/gemi_arka.png")
const FRONT: Texture2D = preload("res://assets/story/gemi_on_sheet.png")
const ROPES: Texture2D = preload("res://assets/story/gemi_halat.png")
const MAIN_MAST: Texture2D = preload("res://assets/story/gemi_direk_ana.png")
const FORE_MAST: Texture2D = preload("res://assets/story/gemi_direk_on.png")
const CARGO: Texture2D = preload("res://assets/story/gemi_yuk.png")
const BARREL: Texture2D = preload("res://assets/story/gemi_varil.png")
const FLAG: Texture2D = preload("res://assets/story/gemi_bayrak_sheet.png")
const WAKE: Texture2D = preload("res://assets/fx/korsan/gemi_iz.png")
const WAKE_REGIONS: Array[Rect2] = [Rect2(0, 0, 69, 15), Rect2(0, 17, 102, 17)]
const FRAMES := 12
const FPS := 7.0
const FLAG_FPS := 9.0
static var HULL_DY: PackedInt32Array = PackedInt32Array([0, 0, 0, 1, 2, 3, 3, 3, 3, 2, 1, 0])
const SHEET_HALF := Vector2(132.0, 48.0)
const ROPES_TOP := -144.0
const MAIN_AT := Vector2(18.0, 2.0)
const MAIN_ANCHOR := 83.0
const FORE_AT := Vector2(-74.0, 0.0)
const FORE_ANCHOR := 19.0
const FLAG_AT := Vector2(78.0, -8.0)
const CARGO_AT := Vector2(52.0, -10.0)
const BARREL_AT := Vector2(-56.0, -11.0)
const HELM := Vector2(88.0, -4.0)
const BOW := Vector2(-94.0, -5.0)
const SOLO_SPOT := Vector2(-26.0, 3.0)
static var SPOTS: PackedVector2Array = PackedVector2Array([Vector2(-50, 4), Vector2(-24, 5), Vector2(1, 5), Vector2(38, 5),
		Vector2(-36, -7), Vector2(-12, -8), Vector2(10, -8), Vector2(62, 3)])
const WAKE_LIFE := 3.0
const WAKE_EVERY := 0.16
const WAKE_MIN_SPEED := 5.0
const SWAY_PX := 1.6

var crew: Node2D = null
var speed: float = 0.0
var _hull: Node2D = null
var _front: Sprite2D = null
var _flag: Sprite2D = null
var _wake: Node2D = null
var _wakes: Array[Dictionary] = []
var _wake_left: float = 0.0
var _t: float = 0.0
var _last: Vector2 = Vector2.INF


func _ready() -> void:
	if _hull != null:
		return
	name = "StoryShip"
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_wake = Node2D.new()
	_wake.name = "Wake"
	_wake.top_level = true
	_wake.z_index = 0
	_wake.draw.connect(_draw_wake)
	add_child(_wake)
	_hull = Node2D.new()
	_hull.name = "Hull"
	add_child(_hull)
	_plain(BACK, -SHEET_HALF)
	_plain(ROPES, Vector2(-SHEET_HALF.x, ROPES_TOP))
	crew = Node2D.new()
	crew.name = "Crew"
	crew.y_sort_enabled = true
	_hull.add_child(crew)
	var mast: Sprite2D = _standing(MAIN_MAST, MAIN_AT, MAIN_ANCHOR)
	_standing(FORE_MAST, FORE_AT, FORE_ANCHOR)
	_standing(CARGO, CARGO_AT, 18.0)
	_standing(BARREL, BARREL_AT, 8.0)
	_flag = Sprite2D.new()
	_flag.texture = FLAG
	_flag.hframes = FRAMES
	_flag.centered = false
	_flag.position = mast.offset + FLAG_AT
	mast.add_child(_flag)
	_front = Sprite2D.new()
	_front.texture = FRONT
	_front.hframes = FRAMES
	_front.z_index = 1
	add_child(_front)


func _plain(tex: Texture2D, at: Vector2) -> void:
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.position = at
	_hull.add_child(s)


func _standing(tex: Texture2D, foot: Vector2, anchor_x: float) -> Sprite2D:
	var s := Sprite2D.new()
	s.texture = tex
	s.centered = false
	s.z_index = 1
	s.position = foot - Vector2(0.0, NpcActor.FEET_OFFSET)
	s.offset = Vector2(-anchor_x, NpcActor.FEET_OFFSET - tex.get_height())
	crew.add_child(s)
	return s


static func spot(i: int, n: int) -> Vector2:
	return SOLO_SPOT if n <= 1 else SPOTS[mini(i, SPOTS.size() - 1)]


func board(a: StoryActor, at: Vector2) -> void:
	if a.get_parent() != null:
		a.get_parent().remove_child(a)
	crew.add_child(a)
	a.set_feet(at)


func leave(a: StoryActor, stage: Node2D) -> void:
	var at: Vector2 = a.global_position
	crew.remove_child(a)
	stage.add_child(a)
	a.global_position = at


func _process(delta: float) -> void:
	_t += delta
	if _last == Vector2.INF:
		_last = global_position
	speed = lerpf(speed, global_position.distance_to(_last) / maxf(delta, 0.0001), minf(1.0, delta * 6.0))
	_last = global_position
	var f: int = int(_t * FPS) % FRAMES
	_front.frame = f
	_flag.frame = int(_t * FLAG_FPS) % FRAMES
	_front.position.y = roundf(sin(_t * 0.9) * SWAY_PX)
	_hull.position.y = _front.position.y + float(HULL_DY[f])
	_tick_wake(delta)


func _tick_wake(delta: float) -> void:
	for i in range(_wakes.size() - 1, -1, -1):
		_wakes[i]["t"] = float(_wakes[i]["t"]) + delta
		if float(_wakes[i]["t"]) >= WAKE_LIFE:
			_wakes.remove_at(i)
	_wake_left -= delta
	if speed > WAKE_MIN_SPEED and _wake_left <= 0.0:
		_wake_left = WAKE_EVERY * clampf(40.0 / speed, 0.7, 2.5)
		_wakes.append({"p": global_position + Vector2(randf_range(74.0, 112.0), randf_range(14.0, 34.0)), "r": randi() % WAKE_REGIONS.size(), "t": 0.0})
	_wake.queue_redraw()


func _draw_wake() -> void:
	for w: Dictionary in _wakes:
		var r: Rect2 = WAKE_REGIONS[int(w["r"])]
		var k: float = float(w["t"]) / WAKE_LIFE
		var a: float = snappedf((1.0 - k) * 0.5, 0.1)
		var size := Vector2(r.size.x * (0.55 + 0.45 * k), r.size.y).floor()
		_wake.draw_texture_rect_region(WAKE, Rect2(((w["p"] as Vector2) - size * 0.5).floor(), size), r, Color(0.86, 0.97, 1.0, a))
