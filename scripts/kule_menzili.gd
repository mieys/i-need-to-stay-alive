extends Node2D


const HT := preload("res://scripts/hud_theme.gd")

const DOTS := 120
const DOT := Vector2(3.0, 3.0)
const IDLE_ALPHA := 0.45
const HOT_ALPHA := 0.9
const FILL_ALPHA := 0.05
const HOT_FILL_ALPHA := 0.11
const CHECK := 0.15

var radius: float = 240.0
var hot: bool = false
var _acc: float = 0.0


func _ready() -> void:
	name = "KuleMenzili"
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _process(delta: float) -> void:
	_acc -= delta
	if _acc > 0.0:
		return
	_acc = CHECK
	var p: Node = get_tree().get_first_node_in_group("player")
	var now_hot: bool = p is Node2D and p.get("is_dead") != true and (p as Node2D).global_position.distance_to(global_position) <= radius
	if now_hot != hot:
		hot = now_hot
		queue_redraw()


func _draw() -> void:
	draw_circle(Vector2.ZERO, radius, Color(HT.BAD, HOT_FILL_ALPHA if hot else FILL_ALPHA))
	var col := Color(HT.BAD, HOT_ALPHA if hot else IDLE_ALPHA)
	for i in DOTS:
		var at: Vector2 = Vector2.from_angle(TAU * float(i) / float(DOTS)) * radius
		draw_rect(Rect2((at - DOT * 0.5).round(), DOT), col)
