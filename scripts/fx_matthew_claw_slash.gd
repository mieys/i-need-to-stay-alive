extends Node2D

## Matthew pençe darbesi: pişirilmiş sprite sayfası (spritesheet dönüşümü 2026-12-21, madde 1409).
## Özgün çizim kodu tools/fx_bake_src/fx_matthew_claw_slash.gd; renk her zaman turuncu (eski setup(color) çağıranı yoktu).

const BakedFx := preload("res://scripts/baked_fx.gd")
const FRAMES: Array[SpriteFrames] = [
	preload("res://assets/fx/baked/matthew_claw_slash_a_frames.tres"),
	preload("res://assets/fx/baked/matthew_claw_slash_b_frames.tres"),
]
const LIFETIME := 0.2
const TEXEL := 1.212

var _t: float = 0.0


func setup(_color: Color = Color(1.0, 0.55, 0.15, 1.0)) -> void:
	pass


func _ready() -> void:
	z_index = 60
	BakedFx.attach(self, FRAMES[randi() % FRAMES.size()], TEXEL, false)


func _process(delta: float) -> void:
	_t += delta
	if _t >= LIFETIME:
		queue_free()
