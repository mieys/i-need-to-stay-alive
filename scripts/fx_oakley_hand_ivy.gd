extends Sprite2D


const HandMagic := preload("res://scripts/fx_oakley_hand_magic.gd")
const HOLD_PREFIX := "kokhold_"
const GROW_TIME := 0.5
const RELEASE_TIME := 0.35
const START_DELAY := 0.14
const WAIT_FOR_POSE := 0.8
const FEET := Vector2(24.0, 41.0)
const HANDS := {
	"down": [Vector2(-5.0, -1.0), Vector2(4.0, -1.0)],
	"left": [Vector2(-6.0, -1.0), Vector2(-3.0, 1.0)],
	"right": [Vector2(6.0, -1.0), Vector2(3.0, 1.0)],
	"up": [Vector2(-5.0, -5.0), Vector2(5.0, -5.0)],
}

var _grown: float = 0.0
var _age: float = 0.0
var _seen_pose: bool = false
var _magic: Node2D = null


static func hand_local(body: AnimatedSprite2D, facing: String, index: int) -> Vector2:
	var h: Array = HANDS.get(facing, HANDS["down"])
	return body.offset + FEET + (h[index % h.size()] as Vector2) - Vector2(24.0, 24.0)


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false
	z_index = -1
	_magic = HandMagic.new()
	add_child(_magic)


func _body() -> AnimatedSprite2D:
	var p: Node = get_parent()
	return p.get("anim") as AnimatedSprite2D if p != null and p.get("anim") is AnimatedSprite2D else null


func _process(delta: float) -> void:
	var body: AnimatedSprite2D = _body()
	if body == null:
		queue_free()
		return
	_age += delta
	var clip: String = String(body.animation)
	var posing: bool = clip.begins_with(HOLD_PREFIX)
	if posing:
		if not _seen_pose:
			_seen_pose = true
			_age = 0.0
		_place(body, clip.trim_prefix(HOLD_PREFIX))
		if _age >= START_DELAY:
			_grown = minf(1.0, _grown + delta / GROW_TIME)
	elif not _seen_pose:
		if _age > WAIT_FOR_POSE:
			queue_free()
		return
	else:
		_grown -= delta / RELEASE_TIME
		if _grown <= 0.0:
			queue_free()
			return
	var k: int = ceili(_grown * float(hframes))
	visible = k > 0
	if visible:
		frame_coords.x = clampi(k - 1, 0, hframes - 1)
		_magic.call("step", delta, _grown, not posing)


func _place(body: AnimatedSprite2D, facing: String) -> void:
	scale = body.scale.abs()
	var a: Vector2 = hand_local(body, facing, 0)
	var b: Vector2 = hand_local(body, facing, 1)
	var mid: Vector2 = (a + b) * 0.5
	position = body.position + mid * scale
	_magic.call("aim", facing, [a - mid, b - mid], mid - body.offset - FEET + Vector2(24.0, 24.0))
	frame_coords.y = 1 if facing == "up" else 0
