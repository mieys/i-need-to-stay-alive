extends Node2D


const U := preload("res://scripts/spirit_fx_util.gd")
const SpiritualSkillsScript: GDScript = preload("res://scripts/spiritual_skills.gd")
const SCENE_PATH := "res://scenes/fx_spirit_hucum.tscn"
const GROUP := &"fx_spirit_hucum"
const ORBIT_TEX := preload("res://assets/fx/ruhani/hucum_orbit.png")
const ORBIT_S_TEX := preload("res://assets/fx/ruhani/hucum_orbit_s.png")
const RING_TEX := preload("res://assets/fx/ruhani/ring_ground.png")

const FADE := 0.45
const OPEN := 0.25
const ORBIT_FRAMES := 24
const ORBIT_FPS := 40.0
const BODY_Y := -15.0
const FLASH_TIME := 0.3
const WAVE_TIME := 0.5
const WAVE_RX := 92.0
const WAVE_FLAT := 0.42
const GHOST_EVERY := 0.13
const GHOST_LIFE := 0.28
const GHOST_ALPHA := 0.34

@export var caller: bool = false

var _t: float = 0.0
var _age: float = 0.0
var _duration: float = SpiritualSkillsScript.HUCUM_DURATION
var _host: Node2D = null
var _front: Node2D = null
var _flash: Sprite2D = null
var _ghosts: Array = []
var _acc: float = GHOST_EVERY


static func apply_to(host: Node, is_caller: bool) -> void:
	for c: Node in host.get_children():
		if c.is_in_group(GROUP) and not c.is_queued_for_deletion():
			c.call("refresh", is_caller)
			return
	var fx: Node = (load(SCENE_PATH) as PackedScene).instantiate()
	fx.set("caller", is_caller)
	host.add_child(fx)


func _ready() -> void:
	add_to_group(GROUP)
	U.setup_root(self)
	show_behind_parent = true
	_host = get_parent() as Node2D
	_front = U.front_layer(self, _draw_front)
	_start_flash()


func refresh(is_caller: bool) -> void:
	_t = 0.0
	caller = is_caller
	_start_flash()


func stop() -> void:
	_t = maxf(_t, _duration)


func _start_flash() -> void:
	if is_instance_valid(_flash):
		_flash.queue_free()
	_flash = U.make_ghost(U.host_sprite(_host), U.with_a(U.GOLD3, 0.7))
	if _flash == null:
		return
	_flash.z_index = 2
	add_child(_flash)


func _host_down() -> bool:
	return is_instance_valid(_host) and (_host.get("is_dead") == true or _host.get("is_downed") == true)


func _moving() -> bool:
	if not is_instance_valid(_host):
		return false
	var v: Vector2 = Vector2.ZERO
	if "velocity" in _host:
		v = _host.velocity
	elif "_network_velocity" in _host:
		v = _host._network_velocity
	return v.length() > 20.0


func _process(delta: float) -> void:
	_t += delta
	_age += delta
	if _t < _duration and _host_down():
		stop()
	_tick_flash()
	_tick_ghosts(delta)
	if _t >= _duration + FADE:
		queue_free()
		return
	modulate.a = U.band(clampf((_duration + FADE - _t) / FADE, 0.0, 1.0), 4)
	queue_redraw()
	_front.queue_redraw()


func _tick_flash() -> void:
	if not is_instance_valid(_flash):
		return
	var spr: AnimatedSprite2D = U.host_sprite(_host)
	if _t >= FLASH_TIME or spr == null or spr.sprite_frames == null:
		_flash.queue_free()
		_flash = null
		return
	_flash.texture = spr.sprite_frames.get_frame_texture(spr.animation, spr.frame)
	_flash.offset = spr.offset
	_flash.flip_h = spr.flip_h
	_flash.global_position = spr.global_position
	_flash.global_scale = spr.global_scale
	_flash.self_modulate.a = 0.7 * (1.0 - _t / FLASH_TIME)


func _tick_ghosts(delta: float) -> void:
	if _t < _duration and _moving():
		_acc += delta
		if _acc >= GHOST_EVERY:
			_acc = 0.0
			_drop_ghost()
	else:
		_acc = GHOST_EVERY
	for gh: Array in _ghosts:
		gh[2] = float(gh[2]) + delta
		var g: Sprite2D = gh[0]
		g.global_position = gh[1]
		g.self_modulate.a = U.band(GHOST_ALPHA * (1.0 - float(gh[2]) / GHOST_LIFE), 8)
		if float(gh[2]) >= GHOST_LIFE:
			g.queue_free()
	_ghosts = _ghosts.filter(func(gh: Array) -> bool: return float(gh[2]) < GHOST_LIFE)


func _drop_ghost() -> void:
	var spr: AnimatedSprite2D = U.host_sprite(_host)
	var g: Sprite2D = U.make_ghost(spr, U.with_a(U.GOLD3, GHOST_ALPHA))
	if g == null:
		return
	add_child(g)
	g.global_position = spr.global_position
	g.global_scale = spr.global_scale
	_ghosts.append([g, spr.global_position, 0.0])


func _orbit(ci: CanvasItem, row: int) -> void:
	var open: float = U.band(_t / OPEN if _age < OPEN else 1.0, 4)
	var f: int = int(_age * ORBIT_FPS)
	_orbit_frame(ci, ORBIT_TEX, f % ORBIT_FRAMES, row, 0.0, open)
	_orbit_frame(ci, ORBIT_S_TEX, (f + ORBIT_FRAMES / 2) % ORBIT_FRAMES, row, BODY_Y, open * 0.8)


func _orbit_frame(ci: CanvasItem, tex: Texture2D, f: int, row: int, cy: float, a: float) -> void:
	var fw: float = float(tex.get_width()) / float(ORBIT_FRAMES)
	var fh: float = float(tex.get_height()) * 0.5
	ci.draw_texture_rect_region(tex, Rect2(-fw * 0.5, cy - fh * 0.5, fw, fh), Rect2(fw * f, fh * row, fw, fh), Color(1.0, 1.0, 1.0, a))


func _wave(rx: float, thick: float, col: Color) -> void:
	var ry: float = rx * WAVE_FLAT
	var irx: float = maxf(rx - thick, 0.0)
	var iry: float = maxf(ry - thick * WAVE_FLAT * 1.4, 0.0)
	for yi in range(int(floorf(-ry)), int(ceilf(ry))):
		var y: float = float(yi) + 0.5
		if absf(y) >= ry:
			continue
		var xo: float = roundf(rx * sqrt(1.0 - (y / ry) * (y / ry)))
		var xi: float = roundf(irx * sqrt(1.0 - (y / iry) * (y / iry))) if absf(y) < iry else 0.0
		if xi <= 0.0:
			draw_rect(Rect2(-xo, yi, 2.0 * xo, 1.0), col)
		elif xo > xi:
			draw_rect(Rect2(-xo, yi, xo - xi, 1.0), col)
			draw_rect(Rect2(xi, yi, xo - xi, 1.0), col)


func _draw() -> void:
	if caller and _t < WAVE_TIME:
		var k: float = _t / WAVE_TIME
		var rx: float = 10.0 + (WAVE_RX - 10.0) * U.ease_out(k)
		var al: float = 1.0 - k * k
		_wave(rx, 16.0, U.with_a(U.GOLD2, 0.16 * al))
		_wave(rx, 7.0, U.with_a(U.GOLD3, 0.3 * al))
		_wave(rx, 2.0, U.with_a(U.CREAM, 0.85 * al))
	elif _t < 0.32:
		var kk: float = _t / 0.32
		U.frame(self, RING_TEX, 23, int(roundf(8.0 + 16.0 * U.ease_out(kk))) - 4, 0.0, 0.0, U.with_a(U.GOLD3, U.band(1.0 - kk, 4)))
	_orbit(self, 0)


func _draw_front() -> void:
	_orbit(_front, 1)
