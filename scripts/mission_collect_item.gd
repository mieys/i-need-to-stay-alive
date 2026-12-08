extends Area2D


const RADIUS := 14.0
const PICKUP_RADIUS := 30.0
const EventSfx := preload("res://scripts/event_sfx.gd")
const SoftGlowScript := preload("res://scripts/soft_glow_blend.gd")
const CrystalFrames := preload("res://assets/fx/mission_collect/crystal_frames.tres")
const PickupFrames := preload("res://assets/fx/mission_collect/pickup_frames.tres")
const TEXEL := 1.212
var _sprite: AnimatedSprite2D = null
const DAY_GLOW_COLOR := Color(0.45, 1.0, 0.9)
const DAY_GLOW_RADIUS := 38.0
const DAY_GLOW_ALPHA := 0.55
var _day_glow: Sprite2D = null
var _atmosphere: Node = null

var mission_id: int = 0
var item_index: int = 0
var _collected: bool = false
var _bob_time: float = 0.0
var _base_y: float = 0.0


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	var shape := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = RADIUS
	shape.shape = circle
	add_child(shape)
	body_entered.connect(_on_body_entered)
	_sprite = AnimatedSprite2D.new()
	_sprite.sprite_frames = CrystalFrames
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.scale = Vector2.ONE * TEXEL
	_sprite.offset = Vector2(0, -8)
	add_child(_sprite)
	_sprite.play("idle")
	_sprite.frame = randi() % 6
	_day_glow = _make_day_glow()
	add_child(_day_glow)
	move_child(_day_glow, 0)
	_base_y = position.y
	set_process(true)


func _process(delta: float) -> void:
	_bob_time += delta
	if _sprite:
		_sprite.position.y = round(sin(_bob_time * 2.2) * 1.0) * TEXEL
	if _day_glow:
		if _atmosphere == null or not is_instance_valid(_atmosphere):
			_atmosphere = get_tree().get_first_node_in_group("atmosphere")
		var dark: float = float(_atmosphere.call("get_darkness")) if _atmosphere != null and _atmosphere.has_method("get_darkness") else 0.0
		var pulse: float = 0.85 + 0.15 * sin(_bob_time * 2.2)
		_day_glow.modulate.a = DAY_GLOW_ALPHA * pulse * clampf(1.0 - dark * 1.6, 0.0, 1.0)
	if not _collected:
		for p: Node in get_tree().get_nodes_in_group("player"):
			if is_instance_valid(p) and p.get("is_dead") != true and (p as Node2D).global_position.distance_to(global_position) <= PICKUP_RADIUS:
				_on_body_entered(p)
				break


const DAY_GLOW_STEP := 0.2
static var _day_glow_tex: ImageTexture = null


static func _make_day_glow_texture() -> ImageTexture:
	if _day_glow_tex != null:
		return _day_glow_tex
	var r_tex: int = int(round(DAY_GLOW_RADIUS / TEXEL))
	var size: int = r_tex * 2
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	for y in range(size):
		for x in range(size):
			var d: float = Vector2(float(x) + 0.5 - r_tex, float(y) + 0.5 - r_tex).length() / float(r_tex)
			var a: float = lerpf(1.0, 0.45, d / 0.35) if d < 0.35 else lerpf(0.45, 0.0, clampf((d - 0.35) / 0.65, 0.0, 1.0))
			var q: float = roundf(a / DAY_GLOW_STEP) * DAY_GLOW_STEP
			img.set_pixel(x, y, Color(DAY_GLOW_COLOR, clampf(q, 0.0, 1.0)))
	_day_glow_tex = ImageTexture.create_from_image(img)
	return _day_glow_tex


func _make_day_glow() -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = _make_day_glow_texture()
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sp.material = SoftGlowScript.material()
	sp.scale = Vector2.ONE * TEXEL
	sp.position = Vector2(0.0, -10.0)
	return sp


func _on_body_entered(body: Node) -> void:
	if _collected or not body.is_in_group("player"):
		return
	_collected = true
	EventSfx.play(get_tree(), &"crystal_collect")
	NetworkManager.broadcast_world_event_item_collected.rpc(mission_id, item_index)
	_fade_out()


func mark_collected() -> void:
	_collected = true
	_fade_out()


var _fading: bool = false

func _fade_out() -> void:
	if _fading:
		return
	_fading = true
	set_process(false)
	if _sprite:
		_sprite.visible = false
	if _day_glow:
		_day_glow.visible = false
	var burst := AnimatedSprite2D.new()
	burst.sprite_frames = PickupFrames
	burst.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	burst.scale = Vector2.ONE * TEXEL
	burst.offset = Vector2(0, -10)
	burst.z_index = 5
	add_child(burst)
	burst.play("pickup")
	burst.animation_finished.connect(queue_free)
	get_tree().create_timer(1.5).timeout.connect(func() -> void:
		if is_instance_valid(self):
			queue_free())
