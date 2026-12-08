extends Node2D


const BakedFx := preload("res://scripts/baked_fx.gd")
const FRAMES := {
	"attack": preload("res://assets/fx/baked/shaman_cast_attack_frames.tres"),
	"shield": preload("res://assets/fx/baked/shaman_cast_shield_frames.tres"),
}
const TEXEL := 1.212

@export var kind: String = "shield"

const DURATION := 1.0

var _t: float = 0.0


func _ready() -> void:
	z_index = 1
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	BakedFx.attach(self, FRAMES.get(kind, FRAMES["shield"]), TEXEL, false)


func _process(delta: float) -> void:
	_t += delta
	if _t >= DURATION:
		queue_free()
