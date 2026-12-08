extends Node2D


var radius: float = 126.0
var color: Color = Color(0.35, 0.78, 1.0, 0.95)
var active: bool = true
var variant: String = ""
var muffle_outside_sound: bool = true

const LoopFramesGold := preload("res://assets/fx/paladin_dome/loop_gold_frames.tres")
const FlashFramesGold := preload("res://assets/fx/paladin_dome/flash_gold_frames.tres")
const IsoFloorTex := preload("res://assets/fx/paladin_dome/iso_floor.png")
const IsoBackFrames := preload("res://assets/fx/paladin_dome/iso_back_frames.tres")
const IsoFrontFrames := preload("res://assets/fx/paladin_dome/iso_front_frames.tres")
const IsoFlashFrames := preload("res://assets/fx/paladin_dome/iso_flash_frames.tres")
const PaladinDome := preload("res://scripts/paladin_dome.gd")
const ISO_ORIGIN := Vector2(128, 128)
const ISO_FLOOR_ORIGIN := Vector2(128, 68)
const ISO_CRACK_LIFT := 10.0
const ART_RADIUS := 126.0
const APPEAR_TIME := 0.25

const MAX_CONCURRENT_HIT_FX := 4
const HIT_FX_MIN_INTERVAL := 0.05
const PALADIN_CRACK_SCALE := 1.0

const DomeSoundMuffleScript := preload("res://scripts/dome_sound_muffle.gd")

var _hit_fx_count: int = 0
var _hit_fx_cooldown: float = 0.0
var _loop: AnimatedSprite2D = null
var _flash: AnimatedSprite2D = null
var _grow: Node2D = null
var _iso: Node2D = null
var _t: float = 0.0


func _ready() -> void:
	z_as_relative = false
	z_index = PaladinDome.SHELL_Z
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var p := get_parent()
	if p is Node2D:
		var ps: Vector2 = (p as Node2D).scale
		if ps.x != 0.0 and ps.y != 0.0:
			scale = Vector2(1.0 / ps.x, 1.0 / ps.y)
	var art_scale: float = radius / ART_RADIUS
	if variant == "gold":
		_loop = _make_sprite(LoopFramesGold, art_scale)
		_loop.play("loop")
		_loop.frame = randi() % LoopFramesGold.get_frame_count("loop")
		_flash = _make_sprite(FlashFramesGold, art_scale)
		_grow = _loop
	else:
		_build_iso()
	_flash.visible = false
	_flash.animation_finished.connect(func() -> void: _flash.visible = false)
	if muffle_outside_sound:
		var muffle := Node2D.new()
		muffle.set_script(DomeSoundMuffleScript)
		muffle.set("radius", radius)
		muffle.set("elliptic", variant != "gold")
		add_child(muffle)
	modulate.a = 0.0
	_grow.scale = Vector2.ONE * art_scale * 0.7


func _build_iso() -> void:
	_iso = Node2D.new()
	_iso.name = "IsoDome"
	add_child(_iso)
	_grow = _iso
	var floor_spr := Sprite2D.new()
	floor_spr.texture = IsoFloorTex
	floor_spr.centered = false
	floor_spr.offset = -ISO_FLOOR_ORIGIN
	floor_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	floor_spr.z_as_relative = false
	floor_spr.z_index = 0
	_iso.add_child(floor_spr)
	var back := _make_iso_layer(IsoBackFrames, true)
	_loop = _make_iso_layer(IsoFrontFrames, false)
	var start: int = randi() % IsoFrontFrames.get_frame_count("loop")
	for s: AnimatedSprite2D in [back, _loop]:
		s.play("loop")
		s.frame = start
	_flash = _make_iso_layer(IsoFlashFrames, false)


func _make_iso_layer(frames: SpriteFrames, behind_characters: bool) -> AnimatedSprite2D:
	var s := AnimatedSprite2D.new()
	s.sprite_frames = frames
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.centered = false
	s.offset = -ISO_ORIGIN
	if behind_characters:
		s.z_as_relative = false
		s.z_index = 0
	_iso.add_child(s)
	return s


func _make_sprite(frames: SpriteFrames, art_scale: float) -> AnimatedSprite2D:
	var s := AnimatedSprite2D.new()
	s.sprite_frames = frames
	s.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	s.centered = true
	s.scale = Vector2.ONE * art_scale
	add_child(s)
	return s


func flash_from_angle(angle: float) -> void:
	_play_flash()
	_spawn_pixel_hit(angle)


func flash(attacker: Node2D = null) -> void:
	var parent := get_parent() as Node2D
	var angle: float = randf_range(0.0, TAU)
	if attacker and is_instance_valid(attacker) and parent:
		angle = (attacker.global_position - parent.global_position).angle()
	flash_from_angle(angle)


func _play_flash() -> void:
	if _flash == null:
		return
	_flash.visible = true
	_flash.frame = 0
	_flash.play("flash")


func _spawn_pixel_hit(angle: float) -> void:
	if _hit_fx_cooldown > 0.0 or _hit_fx_count >= MAX_CONCURRENT_HIT_FX:
		return
	_hit_fx_cooldown = HIT_FX_MIN_INTERVAL
	_hit_fx_count += 1
	var fx := Node2D.new()
	fx.set_script(load("res://scripts/fx_shield_hit.gd"))
	add_child(fx)
	fx.tree_exited.connect(func() -> void: _hit_fx_count -= 1)
	if _iso != null:
		fx.call("setup", angle, PaladinDome.radius_along(radius, Vector2.from_angle(angle)), false, PALADIN_CRACK_SCALE)
		fx.position = Vector2(0.0, -ISO_CRACK_LIFT)
	else:
		fx.call("setup", angle, radius, false, PALADIN_CRACK_SCALE)


func _process(delta: float) -> void:
	if not active:
		queue_free()
		return
	if _t < APPEAR_TIME:
		_t += delta
		var k: float = clampf(_t / APPEAR_TIME, 0.0, 1.0)
		modulate.a = k
		_grow.scale = Vector2.ONE * (radius / ART_RADIUS) * lerpf(0.7, 1.0, 1.0 - (1.0 - k) * (1.0 - k))
	if _hit_fx_cooldown > 0.0:
		_hit_fx_cooldown = max(0.0, _hit_fx_cooldown - delta)
