extends Node2D


const U := preload("res://scripts/spirit_fx_util.gd")
const SpiritualSkillsScript: GDScript = preload("res://scripts/spiritual_skills.gd")
const SCENE_PATH := "res://scenes/fx_spirit_zaman.tscn"
const CLOCK_SHADER := preload("res://scenes/zaman_saat.gdshader")
const WORLD_SHADER := preload("res://scenes/zaman_dunya.gdshader")
const GROUP := &"fx_spirit_zaman"
const CLOCK_SIZE := Vector2i(128, 96)
const CLOCK_FEET := Vector2(0.0, 14.0)
const HIT := 0.24
const CLOSE := 0.55
const OUTRO := 0.45
const FULL := 4000.0
const MAX_HEROES := 4
const GRADE := 0.55
const OWN_TICK := 0.5
const OWN_WAVE := 0.7
const TEAM_GRADE := 0.2
const TEAM_WAVE := 0.35

static var _white: ImageTexture = null

var _t: float = 0.0
var _continued: bool = false
var _mine: bool = true
var _duration: float = SpiritualSkillsScript.ZAMAN_DURATION
var _host: Node2D = null
var _center: Vector2 = Vector2.ZERO
var _layer: CanvasLayer = null
var _world: ShaderMaterial = null
var _clock: Sprite2D = null
var _dial: ShaderMaterial = null


static func apply_to(host: Node, mine: bool = true) -> void:
	var running: bool = false
	var full: bool = mine
	for old: Node in host.get_tree().get_nodes_in_group(GROUP):
		if not old.is_queued_for_deletion() and old.get_viewport() == host.get_viewport():
			var live: bool = float(old.get("_t")) < float(old.get("_duration")) - CLOSE
			running = running or live
			full = full or (live and bool(old.get("_mine")))
			old.queue_free()
	var fx: Node = (load(SCENE_PATH) as PackedScene).instantiate()
	fx.set("_continued", running)
	fx.set("_mine", full)
	host.add_child(fx)


func _ready() -> void:
	add_to_group(GROUP)
	show_behind_parent = true
	_host = get_parent() as Node2D
	_center = _host.global_position
	if _white == null:
		var img := Image.create(1, 1, false, Image.FORMAT_RGBA8)
		img.fill(Color.WHITE)
		_white = ImageTexture.create_from_image(img)
	_dial = ShaderMaterial.new()
	_dial.shader = CLOCK_SHADER
	_dial.set_shader_parameter("size", Vector2(CLOCK_SIZE))
	_clock = Sprite2D.new()
	_clock.texture = _white
	_clock.scale = Vector2(CLOCK_SIZE)
	_clock.material = _dial
	add_child(_clock)
	_world = ShaderMaterial.new()
	_world.shader = WORLD_SHADER
	_layer = CanvasLayer.new()
	_layer.layer = 1
	var rect := ColorRect.new()
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.material = _world
	_layer.add_child(rect)
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_place_layer()
	_tick(0.0)


func _place_layer() -> void:
	var scene: Node = get_tree().current_scene
	var hud: Node = scene.get_node_or_null("HUD") if scene != null else null
	if hud == null or get_viewport() != scene.get_viewport():
		add_child(_layer)
		return
	scene.add_child(_layer)
	scene.move_child(_layer, hud.get_index())


func _exit_tree() -> void:
	if is_instance_valid(_layer):
		_layer.queue_free()


func _process(delta: float) -> void:
	_tick(delta)


func _tick(delta: float) -> void:
	_t += delta
	if _t >= _duration + OUTRO:
		queue_free()
		return
	global_transform = Transform2D(0.0, (_host.global_position + CLOCK_FEET).round())
	_tick_clock()
	_tick_world()


func _tick_clock() -> void:
	var a: float = _t - HIT
	var left: float = _duration - _t
	var open: float = U.ease_out(_t / 0.18)
	var out: float = 1.0 - U.ease_io(-left / OUTRO) if left < 0.0 else 1.0
	var broken: float = 0.0
	if a > 0.0 and left > 0.0:
		broken = (1.0 + 0.5 * exp(-a * 7.0)) * U.ease_out(a / 0.1) * U.ease_io(left / CLOSE)
	var hand: float = 0.0
	if a < 0.0:
		hand = -TAU * 2.0 * pow(1.0 - _t / HIT, 2.0)
	elif left > 0.0:
		var n: float = floorf(_t)
		hand = TAU / _duration * (n - 1.0 + U.ease_out((_t - n) / 0.14)) if n >= 1.0 else 0.0
	else:
		hand = TAU * 2.0 * U.ease_out(-left / OUTRO)
	var values := {"grow": (0.55 + 0.45 * open) * (1.0 + 0.12 * (1.0 - out)), "broken": broken, "clock_t": _t, "min_a": hand, "hour_a": hand / 12.0 - TAU / 6.0}
	for k: String in values:
		_dial.set_shader_parameter(k, values[k])
		_world.set_shader_parameter(k, values[k])
	_dial.set_shader_parameter("alpha", open * out)
	_world.set_shader_parameter("clock_alpha", open * out)
	_world.set_shader_parameter("clock_pos", global_position)


func _tick_world() -> void:
	var a: float = _t - HIT
	var left: float = _duration - _t
	var tl: Vector2 = get_viewport().get_canvas_transform().affine_inverse() * Vector2.ZERO
	var br: Vector2 = get_viewport().get_canvas_transform().affine_inverse() * get_viewport().get_visible_rect().size
	_world.set_shader_parameter("view_tl", tl)
	_world.set_shader_parameter("view_size", br - tl)
	var front: float = 0.0
	var glow: float = 0.0
	if left <= CLOSE:
		_center = _host.global_position
		front = 700.0 * pow(maxf(left, 0.0) / CLOSE, 1.2)
		glow = U.ease_io((CLOSE - left) / 0.2) * 0.8 if left > 0.0 else 0.0
	elif _continued:
		front = FULL
	elif a > 0.0:
		front = 14.0 + 760.0 * pow(a / 0.85, 1.35) if a < 0.85 else FULL
		glow = 1.0 - U.ease_io((a - 0.35) / 0.5)
	_world.set_shader_parameter("center", _center + Vector2(0.0, 8.0))
	_world.set_shader_parameter("front", front)
	_world.set_shader_parameter("front_k", glow * (OWN_WAVE if _mine else TEAM_WAVE))
	_world.set_shader_parameter("grade", (GRADE if _mine else TEAM_GRADE) if front > 0.0 else 0.0)
	_world.set_shader_parameter("tick", exp(-fposmod(_t, 1.0) * 5.0) * OWN_TICK if _mine and _t >= 1.0 else 0.0)
	_push_heroes()


func _push_heroes() -> void:
	var axes := PackedVector4Array()
	var boxes := PackedVector4Array()
	var regions := PackedVector4Array()
	var hosts: Array = get_tree().get_nodes_in_group("player") + get_tree().get_nodes_in_group("remote_players")
	if not hosts.has(_host):
		hosts.push_front(_host)
	for h: Node in hosts:
		if axes.size() >= MAX_HEROES:
			break
		var spr: AnimatedSprite2D = U.host_sprite(h)
		if spr == null or not spr.is_visible_in_tree() or spr.sprite_frames == null or h.get_viewport() != get_viewport():
			continue
		var tex: Texture2D = spr.sprite_frames.get_frame_texture(spr.animation, spr.frame)
		if tex == null:
			continue
		var region := Rect2(Vector2.ZERO, tex.get_size())
		var sheet: Texture2D = tex
		if tex is AtlasTexture:
			region = (tex as AtlasTexture).region
			sheet = (tex as AtlasTexture).atlas
		var corner: Vector2 = spr.offset - (region.size * 0.5 if spr.centered else Vector2.ZERO)
		var inv: Transform2D = spr.global_transform.affine_inverse()
		var origin: Vector2 = spr.global_transform * corner
		var px := Vector2.ONE / sheet.get_size()
		var start: Vector2 = region.position * px
		if spr.flip_h:
			start.x += region.size.x * px.x
			px.x = -px.x
		if spr.flip_v:
			start.y += region.size.y * px.y
			px.y = -px.y
		_world.set_shader_parameter("hero_tex%d" % axes.size(), sheet)
		axes.append(Vector4(inv.x.x, inv.x.y, inv.y.x, inv.y.y))
		boxes.append(Vector4(origin.x, origin.y, region.size.x, region.size.y))
		regions.append(Vector4(start.x, start.y, px.x, px.y))
	_world.set_shader_parameter("hero_n", axes.size())
	while axes.size() < MAX_HEROES:
		axes.append(Vector4.ZERO)
		boxes.append(Vector4.ZERO)
		regions.append(Vector4.ZERO)
	_world.set_shader_parameter("hero_axes", axes)
	_world.set_shader_parameter("hero_box", boxes)
	_world.set_shader_parameter("hero_region", regions)
