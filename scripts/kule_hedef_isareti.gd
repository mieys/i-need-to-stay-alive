extends Node2D


const HT := preload("res://scripts/hud_theme.gd")
const ProjectileScript := preload("res://scripts/enemy_projectile.gd")
const WarnSound := preload("res://assets/audio/boss/medusa_uyari.mp3")

const DASH := 7.0
const GAP := 5.0
const MARCH := 45.0
const LINE_WIDTH := 2.0
const ALLY_ALPHA := 0.3
const FEET_DROP := 7.0
const BRACKET := Vector2(13.0, 7.0)
const ARM := 5.0
const CHEVRON_LIFT := 52.0
const SOUND_DB := -9.0
const SOUND_EVERY_MSEC := 4000
const RANGE_SLACK := 40.0

static var _sound_msec: int = -SOUND_EVERY_MSEC

var tower: Node2D = null
var target: Node2D = null
var _left: float = 0.0
var _clock: float = 0.0


func _ready() -> void:
	name = "KuleHedefi"
	z_index = 5
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func aim(foe: Node2D, seconds: float) -> void:
	var fresh: bool = target != foe or _left <= 0.0
	target = foe
	_left = seconds
	visible = true
	set_process(true)
	if fresh and is_mine():
		_warn()
	queue_redraw()


func clear() -> void:
	target = null
	_left = 0.0
	visible = false
	set_process(false)


func is_mine() -> bool:
	return is_instance_valid(target) and target.is_in_group("player")


func is_live() -> bool:
	if _left <= 0.0 or not is_instance_valid(target) or not is_instance_valid(tower) or tower.get("is_dead") == true:
		return false
	if target.get("is_dead") == true or target.get("is_downed") == true or target.get("is_indoors") == true:
		return false
	return target.global_position.distance_to(tower.global_position) <= float(tower.get("RANGE")) + RANGE_SLACK


func _warn() -> void:
	var now: int = Time.get_ticks_msec()
	if now - _sound_msec < SOUND_EVERY_MSEC or DisplayServer.get_name() == "headless":
		return
	_sound_msec = now
	var sfx := AudioStreamPlayer.new()
	sfx.stream = WarnSound
	sfx.volume_db = SOUND_DB
	add_child(sfx)
	sfx.finished.connect(sfx.queue_free)
	sfx.play()


func _process(delta: float) -> void:
	_left -= delta
	_clock += delta
	if not is_live():
		clear()
		return
	queue_redraw()


func _draw() -> void:
	if not is_live():
		return
	var mine: bool = is_mine()
	var alpha: float = 1.0 if mine else ALLY_ALPHA
	var red := Color(HT.HP_RED, alpha)
	var edge := Color(HT.OUTLINE, alpha * 0.8)
	var chest: Vector2 = to_local(ProjectileScript.aim_point(target))
	var from: Vector2 = to_local(tower.call("muzzle_point", (target.global_position - tower.global_position).normalized()))
	var length: float = from.distance_to(chest) - BRACKET.x
	if length > 0.0:
		var dir: Vector2 = from.direction_to(chest)
		var at: float = fposmod(_clock * MARCH, DASH + GAP) - DASH - GAP
		while at < length:
			var a: float = maxf(at, 0.0)
			var b: float = minf(at + DASH, length)
			if b > a:
				draw_line(from + dir * a, from + dir * b, edge, LINE_WIDTH + 2.0)
				draw_line(from + dir * a, from + dir * b, red, LINE_WIDTH)
			at += DASH + GAP
	var feet: Vector2 = (chest + Vector2(0.0, FEET_DROP)).round()
	var grow: float = 1.0 + 0.12 * absf(sin(_clock * 6.0))
	for sx: float in [-1.0, 1.0]:
		for sy: float in [-1.0, 1.0]:
			var corner: Vector2 = feet + Vector2(sx * BRACKET.x, sy * BRACKET.y) * grow
			var pts := PackedVector2Array([corner - Vector2(sx * ARM, 0.0), corner, corner - Vector2(0.0, sy * ARM * 0.6)])
			draw_polyline(pts, edge, 4.0)
			draw_polyline(pts, red, 2.0)
	if not mine:
		return
	var tip: Vector2 = (chest + Vector2(0.0, -CHEVRON_LIFT + 2.0 * sin(_clock * 8.0))).round()
	var mark := PackedVector2Array([tip + Vector2(-8.0, -9.0), tip, tip + Vector2(8.0, -9.0)])
	draw_polyline(mark, edge, 6.0)
	draw_polyline(mark, red, 3.0)
