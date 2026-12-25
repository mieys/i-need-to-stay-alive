extends Node2D


const FieldScript: GDScript = preload("res://scripts/ninja_civi_field.gd")
const CiviToss := preload("res://scripts/ninja_civi_toss.gd")
const CiviMath := preload("res://scripts/ninja_civi_math.gd")

var damage: float = 0.0
var is_crit: bool = false
var shield_pen_percent: float = 0.0
var direction: Vector2 = Vector2.RIGHT
var target_position: Vector2 = Vector2.ZERO
var source_weapon: Node = null
var player_node: Node2D = null

var nail_seed: int = 0
var nail_count: int = CiviMath.COUNT
var nail_life: float = CiviMath.LIFE
var nail_uses: int = 1
var nail_slow: float = 0.35
var nail_slow_dur: float = 2.0
var nail_wait_bonus: float = 0.0
var nail_ring: bool = false
var nail_from: Vector2 = Vector2.ZERO


func _process(_delta: float) -> void:
	set_process(false)
	var center: Vector2 = target_position if target_position != Vector2.ZERO else global_position + direction * 60.0
	var spots: PackedVector2Array = CiviMath.ring(global_position, nail_count, nail_seed) if nail_ring \
		else CiviMath.band(global_position, center, nail_count, nail_seed)
	var hand: Vector2 = nail_from if nail_from != Vector2.ZERO else CiviToss.release_point(global_position, direction.normalized())
	var puppet: bool = get_meta("network_spawned", false)
	var field: Node2D = FieldScript.field_for(get_tree(), player_node, puppet)
	if field != null:
		field.call("throw_nails", hand, spots, {
			"delay": CiviToss.RELEASE - 0.015,
			"damage": damage, "crit": is_crit, "pen": shield_pen_percent, "weapon": source_weapon,
			"life": nail_life, "uses": nail_uses, "slow": nail_slow, "slow_dur": nail_slow_dur, "wait_bonus": nail_wait_bonus,
			"tint": modulate, "seed": nail_seed,
		})
	queue_free()
