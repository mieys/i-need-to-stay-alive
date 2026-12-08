extends Node2D


const BuyucuFxScript := preload("res://scripts/buyucu_fx.gd")
const CharAnimScript := preload("res://scripts/char_anim.gd")
const HAND_FPS := 15.0
const BOLT_FPS := 20.0
const HAND_FADE := 0.12
const FLAME_OFFSET := Vector2(0.0, -8.5)
const DRAW_OFFSET := Vector2(0.0, -6.5)
const BOLT_OFFSET := Vector2(0.0, -33.0)

var duration: float = 3.0
var interval: float = 0.4

var _hands: Node2D = null
var _sides: Array[Node2D] = []
var _t: float = 0.0
var _bolt_t: float = 0.0
var _bolt_side: int = 0
var _ended: bool = false


func _ready() -> void:
	var p: Node = get_parent()
	_hands = Node2D.new()
	_hands.name = "Hands"
	_hands.z_index = 2
	_hands.modulate.a = 0.0
	var anim: Node2D = p.get("anim") as Node2D if p != null else null
	if anim != null:
		_hands.position = anim.position
		_hands.scale = BuyucuFxScript._base_scale(p, anim)
	add_child(_hands)
	for i in 2:
		var side := Node2D.new()
		_hands.add_child(side)
		_sides.append(side)
		_hand_sheet(side, "r_hand_draw", DRAW_OFFSET, i == 1, i * 7)
		_hand_sheet(side, "r_hand_flame", FLAME_OFFSET, i == 1, i * 5)


func _hand_sheet(side: Node2D, sheet: String, off: Vector2, flip: bool, start: int) -> void:
	var s := BuyucuFxScript.Sheet.new()
	s.centered = true
	s.offset = off
	s.flip_h = flip
	side.add_child(s)
	s.setup([[sheet, true]], HAND_FPS, start)


func _bolt(side: Node2D) -> void:
	var s := BuyucuFxScript.Sheet.new()
	s.centered = true
	s.offset = BOLT_OFFSET
	side.add_child(s)
	s.setup([["r_hand_bolt", false]], BOLT_FPS)


func _process(delta: float) -> void:
	_t += delta
	var p: Node = get_parent()
	var dead: bool = p != null and (p.get("is_dead") == true or p.get("is_downed") == true)
	var raised: bool = _update_hands(p) and not _ended and not dead
	_hands.modulate.a = move_toward(_hands.modulate.a, 1.0 if raised else 0.0, delta / HAND_FADE)
	_hands.visible = _hands.modulate.a > 0.0
	_bolt_t += delta
	if _bolt_t >= interval:
		_bolt_t -= interval
		if raised:
			_bolt(_sides[_bolt_side])
			_bolt_side = 1 - _bolt_side
	if _t >= duration or dead:
		_ended = true
	if _ended and not _hands.visible:
		queue_free()


func _update_hands(p: Node) -> bool:
	var anim: AnimatedSprite2D = p.get("anim") as AnimatedSprite2D if p != null else null
	if anim == null:
		return false
	var pts: PackedVector2Array = CharAnimScript.meteor_hands(String(anim.animation), anim.frame)
	if pts.size() != 2:
		return false
	for i in 2:
		_sides[i].position = anim.offset + pts[i] - Vector2(24.0, 24.0)
	return true
