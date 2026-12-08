extends Node2D
class_name FxArcaneBlast


const BuyucuFxScript := preload("res://scripts/buyucu_fx.gd")
const GroundSlotScript := preload("res://scripts/ground_slot.gd")
const FxPixelGlowScript := preload("res://scripts/fx_pixel_glow.gd")
const FPS := 20.0
const FRAMES := 12
const DRAWN_RADIUS := 52.5
const FRONT_Z := 50
const _HELD_SHEETS: Array[Texture2D] = [
	preload("res://assets/fx/buyucu/patlama_front.png"),
	preload("res://assets/fx/buyucu/patlama_ground.png"),
]

var _life: float = 0.0


func _ready() -> void:
	call_deferred("_spawn_sheets")


func _spawn_sheets() -> void:
	if not is_inside_tree():
		return
	var tree: SceneTree = get_tree()
	var size: float = absf(scale.x)
	for sheet in ["patlama_ground", "patlama_front"]:
		var s: Sprite2D = BuyucuFxScript.spawn_world(tree, sheet, global_position, FRONT_Z, FPS, size)
		if s == null:
			continue
		var cell := Vector2(float(s.texture.get_width()) / float(maxi(s.hframes, 1)), float(s.texture.get_height()))
		var glow_mat: ShaderMaterial = FxPixelGlowScript.material(cell, true)
		s.material = glow_mat if glow_mat != null else BuyucuFxScript.add_material()
		s.modulate = modulate
		if sheet == "patlama_ground":
			GroundSlotScript.place(s)


func _process(delta: float) -> void:
	_life += delta
	if _life >= float(FRAMES) / FPS:
		queue_free()
