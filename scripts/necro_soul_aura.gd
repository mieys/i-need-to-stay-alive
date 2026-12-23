extends Node2D


const SHADER: Shader = preload("res://shaders/necro_ruh_sarma.gdshader")
const RISE := 0.16
const FADE := 0.26
const SURGE := 0.28
const LIFT := 4.0
const LIFT_SPEED := 26.0
const DROP_SPEED := 70.0
const RING_FADE := 0.2
const PAD := Vector2(14.0, 20.0)
const EMERGE_RING := Vector2(8.0, 4.0)

var sprite: AnimatedSprite2D = null
var power: float = 0.0
var surge: float = 0.0
var lift: float = 0.0
var ring_a: float = 0.0
var sink: float = 0.0
var hole: Vector2 = Vector2.ZERO
var wide_ring: Vector2 = Vector2.ZERO
var _on: bool = false
var _held: bool = false
var _t: float = 0.0
var _base_y: float = 0.0
var _rect := Rect2()


func setup(p_sprite: AnimatedSprite2D) -> void:
	sprite = p_sprite
	_base_y = sprite.position.y
	_t = float(get_instance_id() % 97) * 0.13
	var m := ShaderMaterial.new()
	m.shader = SHADER
	material = m
	visible = false
	set_process(false)


func is_lit() -> bool:
	return power > 0.0


func ignite() -> void:
	_on = true
	_held = true
	wide_ring = Vector2.ZERO
	visible = true
	set_process(true)


func emerge(p_sink: float, p_hole: Vector2) -> void:
	sink = p_sink
	hole = p_hole
	wide_ring = p_hole + EMERGE_RING


func surface() -> void:
	sink = 0.0
	hole = Vector2.ZERO


func let_go() -> void:
	_held = false
	surge = 1.0


func fade() -> void:
	_on = false
	_held = false


func _process(delta: float) -> void:
	_t += delta
	power = move_toward(power, 1.0 if _on else 0.0, delta / (RISE if _on else FADE))
	surge = move_toward(surge, 0.0, delta / SURGE)
	ring_a = move_toward(ring_a, 1.0 if _held else 0.0, delta / (RISE if _held else RING_FADE))
	lift = move_toward(lift, LIFT if _held else 0.0, delta * (LIFT_SPEED if _held else DROP_SPEED))
	sprite.position.y = _base_y - roundf(lift)
	if power <= 0.0 and lift <= 0.0:
		visible = false
		set_process(false)
		return
	_sync_frame()


func _sync_frame() -> void:
	if sprite.sprite_frames == null:
		return
	var tex: Texture2D = sprite.sprite_frames.get_frame_texture(sprite.animation, sprite.frame)
	if tex == null:
		return
	var full: Vector2 = tex.get_size()
	var region := Rect2(Vector2.ZERO, full)
	var inset := Vector2.ZERO
	var sheet: Texture2D = tex
	var atlas: AtlasTexture = tex as AtlasTexture
	if atlas != null:
		sheet = atlas.atlas
		region = atlas.region
		inset = atlas.margin.position
	scale = sprite.scale
	position = sprite.position + (sprite.offset - full * 0.5) * sprite.scale
	var body := Rect2(inset, region.size)
	if sprite.flip_h:
		body.position.x = full.x - inset.x - region.size.x
	_rect = body.grow_individual(PAD.x, PAD.y, PAD.x, PAD.x)
	var foot: Vector2 = -position / sprite.scale
	var rx: float = clampf(region.size.x * 0.5, 10.0, 17.0)
	var ring: Vector2 = Vector2(rx, rx * 0.38)
	if wide_ring != Vector2.ZERO:
		ring = wide_ring
		_rect = _rect.merge(Rect2(foot - ring * 1.6, ring * 3.2))
	var m: ShaderMaterial = material as ShaderMaterial
	m.set_shader_parameter("tex", sheet)
	m.set_shader_parameter("region", Vector4(region.position.x, region.position.y, region.size.x, region.size.y))
	m.set_shader_parameter("inset", inset)
	m.set_shader_parameter("full_w", full.x)
	m.set_shader_parameter("flip", sprite.flip_h)
	m.set_shader_parameter("power", power)
	m.set_shader_parameter("surge", surge)
	m.set_shader_parameter("ring_a", ring_a)
	m.set_shader_parameter("t", _t)
	m.set_shader_parameter("feet", foot)
	m.set_shader_parameter("ring", ring)
	m.set_shader_parameter("sink", sink / sprite.scale.y)
	m.set_shader_parameter("hole", hole / sprite.scale)
	queue_redraw()


func _draw() -> void:
	if _rect.size.x > 0.0:
		draw_rect(_rect, Color.WHITE)
