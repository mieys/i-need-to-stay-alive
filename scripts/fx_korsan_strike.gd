extends Node2D


const KorsanFxMath := preload("res://scripts/korsan_fx_math.gd")
const EXPLOSION_SCENE := preload("res://scenes/fx_korsan_explosion.tscn")
const STRIKE_FRAMES := preload("res://assets/fx/korsan/strike_frames.tres")
const TEXEL := 1.212
const SHEET_OFFSET := Vector2(0, -50)

var blast_radius: float = KorsanFxMath.STRIKE_RADIUS
var _t: float = 0.0
var _exploded: bool = false
var _anim: AnimatedSprite2D = null


func setup(radius: float, _color: Color = Color.WHITE) -> void:
	blast_radius = radius
	_apply_scale()


func _ready() -> void:
	z_index = 11
	_anim = AnimatedSprite2D.new()
	_anim.sprite_frames = STRIKE_FRAMES
	_anim.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_anim.offset = SHEET_OFFSET
	add_child(_anim)
	_apply_scale()
	_anim.play("play")


func _apply_scale() -> void:
	if _anim:
		_anim.scale = Vector2.ONE * TEXEL * (blast_radius / KorsanFxMath.STRIKE_RADIUS)


func _process(delta: float) -> void:
	_t += delta
	if not _exploded and _t >= KorsanFxMath.STRIKE_FALL_TIME:
		_exploded = true
		if _anim:
			_anim.queue_free()
			_anim = null
		var boom: Node2D = EXPLOSION_SCENE.instantiate() as Node2D
		add_child(boom)
		boom.position = Vector2.ZERO
		if boom.has_method("setup"):
			boom.setup(blast_radius, Color(1.0, 0.6, 0.2))
	if _exploded and get_child_count() == 0:
		queue_free()
