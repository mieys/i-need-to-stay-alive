extends AnimatedSprite2D


const FRAME_COUNT := 29
const OverheadBarScript := preload("res://scripts/overhead_bar.gd")
const CLOCK_CONTENT_PX := 60.0
const STATUS_SCALE := OverheadBarScript.WIDTH / CLOCK_CONTENT_PX
const STATUS_GAP := 2.0
const FRAME_PX := 64.0

func _ready() -> void:
	scale = Vector2.ONE * STATUS_SCALE
	position = Vector2(0.0, OverheadBarScript.CHARACTER_Y_OFFSET - STATUS_GAP - FRAME_PX * STATUS_SCALE * 0.5)
	animation = "all"
	frame = FRAME_COUNT - 1


func set_progress(ratio: float) -> void:
	var idx: int = int(round((1.0 - clampf(ratio, 0.0, 1.0)) * float(FRAME_COUNT - 1)))
	frame = clampi(idx, 0, FRAME_COUNT - 1)
