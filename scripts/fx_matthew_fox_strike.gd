extends Node2D

## Tilki pençe vuruşu: pişirilmiş sprite sayfası (spritesheet dönüşümü 2026-12-21, madde 1409).
## Özgün çizim kodu tools/fx_bake_src/fx_matthew_fox_strike.gd; yeniden pişirme: tools/bake_draw_fx/bake.ps1.

const BakedFx := preload("res://scripts/baked_fx.gd")
const FRAMES: Array[SpriteFrames] = [
	preload("res://assets/fx/baked/matthew_fox_strike_a_frames.tres"),
	preload("res://assets/fx/baked/matthew_fox_strike_b_frames.tres"),
]
const LIFE := 0.4
const TEXEL := 1.212

var _t: float = 0.0

@onready var sound: AudioStreamPlayer2D = get_node_or_null("Sound")


func _ready() -> void:
	z_index = 20
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if sound:
		sound.pitch_scale = randf_range(0.95, 1.1)
		sound.play()
	BakedFx.attach(self, FRAMES[randi() % FRAMES.size()], TEXEL, false)


func _process(delta: float) -> void:
	_t += delta
	if _t >= LIFE:
		queue_free()
