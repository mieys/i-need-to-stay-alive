extends Node2D


const BODY_TEX: Texture2D = preload("res://assets/ui/ana_menu/mesale_govde.png")
const FLAME_TEX: Texture2D = preload("res://assets/ui/ana_menu/mesale_alev.png")
const FireLightScript := preload("res://scripts/kale_mesale_isik.gd")
const FireAmbient := preload("res://scripts/fire_ambient.gd")
const FRAME := Vector2(10, 56)
const FRAMES := 6
const FPS := 6.67
const FOOT := Vector2(5, 54)
const LIGHT_AT := Vector2(0, -42)

static var _flames: SpriteFrames = null


static func flames() -> SpriteFrames:
	if _flames == null:
		_flames = SpriteFrames.new()
		_flames.set_animation_loop(&"default", true)
		_flames.set_animation_speed(&"default", FPS)
		for i in FRAMES:
			var t := AtlasTexture.new()
			t.atlas = FLAME_TEX
			t.region = Rect2(FRAME.x * i, 0, FRAME.x, FRAME.y)
			_flames.add_frame(&"default", t)
	return _flames


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var body := Sprite2D.new()
	body.texture = BODY_TEX
	body.centered = false
	body.offset = -FOOT
	add_child(body)
	var flame := AnimatedSprite2D.new()
	flame.sprite_frames = flames()
	flame.centered = false
	flame.offset = -FOOT
	add_child(flame)
	flame.play(&"default")
	flame.frame = int(absf(global_position.x + global_position.y) / 8.0) % FRAMES
	var light: Node2D = FireLightScript.new()
	light.position = LIGHT_AT
	add_child(light)
	FireAmbient.mark(light, "mesale")
