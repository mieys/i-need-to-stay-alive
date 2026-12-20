extends Node2D


const TEXEL := 1.212
const BURN_FRAMES := preload("res://assets/fx/enemy_abilities/burn_frames.tres")
const DURATION := 3.0
const SIZE_MULT := 0.9
const FADE_TIME := 0.3
const LOCAL_OFFSET := Vector2(0.0, 22.0 - (36.0 - 21.0) * TEXEL * SIZE_MULT)

var _anim: AnimatedSprite2D = null
var _t: float = 0.0


func _ready() -> void:
	add_to_group(&"enemy_burn_fx")
	z_index = 1
	position = LOCAL_OFFSET
	_anim = AnimatedSprite2D.new()
	_anim.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_anim.scale = Vector2.ONE * TEXEL * SIZE_MULT
	_anim.modulate = Color(1.2, 1.2, 1.1, 1.0)
	_anim.sprite_frames = BURN_FRAMES
	add_child(_anim)
	_anim.play(&"loop")


func refresh() -> void:
	_t = 0.0
	modulate.a = 1.0


func _process(delta: float) -> void:
	_t += delta
	if _t >= DURATION:
		queue_free()
		return
	modulate.a = clampf((DURATION - _t) / FADE_TIME, 0.0, 1.0)
