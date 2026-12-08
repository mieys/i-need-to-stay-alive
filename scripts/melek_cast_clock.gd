extends RefCounted


const BondMath := preload("res://scripts/melek_bond_math.gd")

var code: int = 0
var rise_t: float = BondMath.CAST_RISE
var land_t: float = BondMath.CAST_LAND
var _pose_seen: bool = false


func setup(p_code: int) -> void:
	code = p_code if BondMath.is_cast_code(p_code) else 0


func active() -> bool:
	return code > 0


func landed(t: float) -> bool:
	return code <= 0 or t >= land_t


func update(caster: Node2D, t: float) -> void:
	if code <= 0 or t >= rise_t or not _pose_broken(caster):
		return
	rise_t = t
	land_t = t + BondMath.CAST_BREAK_TIME


func root(caster: Node2D, t: float, halo: Vector2) -> Vector2:
	return halo if landed(t) else BondMath.cast_root(caster, code, t, rise_t, land_t, halo)


func _pose_broken(caster: Node2D) -> bool:
	if caster == null or not is_instance_valid(caster) or caster.get("is_dead") == true or caster.get("is_downed") == true:
		return true
	var s: AnimatedSprite2D = caster.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
	if s == null:
		return false
	if BondMath.is_cast_anim(String(s.animation)):
		_pose_seen = true
		return false
	return _pose_seen
