extends Node2D
class_name GroundShadow

const KorsanLeap := preload("res://scripts/korsan_leap.gd")


const PixelDraw := preload("res://scripts/pixel_draw.gd")
const ShamanGolemMath := preload("res://scripts/shaman_golem_math.gd")
const MapShadows := preload("res://scripts/map_shadows.gd")

@export var radius: Vector2 = Vector2(19.0, 7.0)
@export var edge_color: Color = Color(0.0, 0.0, 0.0, 0.28)
@export var core_color: Color = Color(0.0, 0.0, 0.0, 0.2)

const LYING_TIME := 0.35
const LYING_HALF_ART := 16.0
const LYING_SHIFT_ART := {"down": -4.0, "left": -4.0, "right": 3.5, "up": 3.5}
const LYING_DROP_ART := 1.0
const LYING_RY_MULT := 1.35
var _lying: float = 0.0
var _lie_dx: float = 0.0
var _form_scale: Vector2 = Vector2.ONE
var _fly: float = 0.0
var _fly_scale: Vector2 = Vector2.ONE
var _fly_drop_art: float = 0.0


static func apply_to(node: Node2D, def: Dictionary) -> bool:
	if node == null or not is_instance_valid(node) or not def.has("ground_shadow"):
		return false
	node.set_script(load("res://scripts/ground_shadow.gd"))
	node.scale = Vector2.ONE
	node.position = Vector2(0.0, float(def.get("ground_shadow_y", 33.4)) * EntityScale.BODY_REL)
	node.visible = true
	node.set("radius", Vector2(def["ground_shadow"]) * EntityScale.BODY_REL)
	node.set_process(true)
	node.queue_redraw()
	return true


func _process(delta: float) -> void:
	var host: Node = get_parent()
	var lying: bool = host != null and (host.get("is_dead") == true or host.get("is_downed") == true)
	if lying:
		var spr: AnimatedSprite2D = host.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
		if spr != null:
			var anim_name: String = String(spr.animation)
			var dir: String = anim_name.get_slice("_", anim_name.get_slice_count("_") - 1)
			_lie_dx = float(LYING_SHIFT_ART.get(dir, 0.0))
	var form_spr: AnimatedSprite2D = host.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D if host != null else null
	if form_spr != null:
		var fs: Vector2 = ShamanGolemMath.shadow_scale_for(String(form_spr.animation), form_spr.frame)
		if fs != Vector2.ONE and host.has_method("has_evo") and host.call("has_evo", "shaman_rf"):
			fs *= ShamanGolemMath.EVO_BIG_SCALE_MULT
		if KorsanLeap.is_leap_anim(String(form_spr.animation)):
			fs = Vector2.ONE * snappedf(KorsanLeap.shadow_scale(form_spr), 0.05)
		if fs != _form_scale:
			_form_scale = fs
			queue_redraw()
	var target: float = 1.0 if lying else 0.0
	if _lying != target:
		_lying = move_toward(_lying, target, delta / LYING_TIME)
		queue_redraw()


func set_fly(k: float, fly_scale: Vector2, drop_art: float) -> void:
	if is_equal_approx(k, _fly):
		return
	_fly = k
	_fly_scale = fly_scale
	_fly_drop_art = drop_art
	queue_redraw()


func _art_px() -> float:
	var host: Node = get_parent()
	var spr: Node2D = host.get_node_or_null("AnimatedSprite2D") as Node2D if host != null else null
	return absf(spr.scale.x) if spr != null else 2.125


func _draw() -> void:
	var r: Vector2 = radius * _form_scale
	var center := Vector2(roundf(MapShadows.SUN_SHIFT_X * 0.5 / PixelDraw.TEXEL) * PixelDraw.TEXEL, 0.0)
	r.x += absf(MapShadows.SUN_SHIFT_X) * 0.5
	if _fly > 0.0:
		r *= Vector2.ONE.lerp(_fly_scale, _fly)
		center.y += _fly_drop_art * _art_px() * _fly
	if _lying > 0.0:
		var e: float = _lying * _lying * (3.0 - 2.0 * _lying)
		var s: float = _art_px()
		var lying_r := Vector2(maxf(radius.x, LYING_HALF_ART * s * 0.95), radius.y * LYING_RY_MULT)
		r = radius.lerp(lying_r, e)
		center += Vector2(_lie_dx * s, LYING_DROP_ART * s) * e
	PixelDraw.ground_shadow(self, center, r, edge_color, core_color)
