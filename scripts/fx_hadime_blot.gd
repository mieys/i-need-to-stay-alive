extends Node2D


const GroundSlot := preload("res://scripts/ground_slot.gd")
const BLOT: Texture2D = preload("res://assets/fx/hadime/rituel/leke.png")
const BLOT_BIG: Texture2D = preload("res://assets/fx/hadime/rituel/leke_buyuk.png")
const SPLASH: Texture2D = preload("res://assets/fx/hadime/rituel/sicrama.png")
const GROUP := "hadime_ritual_blots"
const ART_PX := 0.903
const BIG_MULT := 1.5
const BLOT_FRAMES := 14
const SPLASH_FRAMES := 6
const FPS := 24.0
const SPREAD_TIME := 0.14
const SPLASH_FOOT := 10.0
const SPLASH_Z := 20

var from: Vector2 = Vector2.ZERO
var to: Vector2 = Vector2.ZERO
var size_mult: float = 1.0
var behind: bool = false

var _t: float = 0.0
var _blot: Sprite2D = null
var _splash: Sprite2D = null


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_to_group(GROUP)
	var big: bool = size_mult > 1.25
	_blot = Sprite2D.new()
	_blot.texture = BLOT_BIG if big else BLOT
	_blot.hframes = BLOT_FRAMES
	_blot.scale = Vector2.ONE * ART_PX * size_mult / (BIG_MULT if big else 1.0)
	add_child(_blot)
	_splash = Sprite2D.new()
	_splash.texture = SPLASH
	_splash.hframes = SPLASH_FRAMES
	_splash.scale = Vector2.ONE * ART_PX
	_splash.z_as_relative = false
	_splash.z_index = 0 if behind else SPLASH_Z
	_splash.top_level = true
	add_child(_splash)
	_splash.global_position = from - Vector2(0.0, SPLASH_FOOT * ART_PX)
	global_position = from
	sink_below_pit.call_deferred()


func sink_below_pit() -> void:
	GroundSlot.move_after_map(self)


func _process(delta: float) -> void:
	_t += delta
	var f: int = int(_t * FPS)
	if f >= BLOT_FRAMES:
		queue_free()
		return
	var u: float = clampf(_t / SPREAD_TIME, 0.0, 1.0)
	global_position = from.lerp(to, 1.0 - (1.0 - u) * (1.0 - u))
	_blot.frame = f
	_splash.visible = f < SPLASH_FRAMES
	_splash.frame = mini(f, SPLASH_FRAMES - 1)
