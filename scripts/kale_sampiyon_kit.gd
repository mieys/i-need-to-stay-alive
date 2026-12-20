extends "res://scripts/kardes_boss.gd"


const CD_MULT := 1.6
const GAP := 4.0
const FIRST_GAP := 2.5
const ESCAPE_KEYS := ["leap", "blink"]

var gap: float = FIRST_GAP


func process(delta: float, player: Node2D, dist: float) -> void:
	gap = maxf(0.0, gap - delta)
	super(delta, player, dist)


func busy() -> bool:
	return not _move.is_empty() or _busy > 0.0


func dashing() -> bool:
	return not _move.is_empty()


func _ready_cd(key: String) -> bool:
	if not bool(e.get("engaged")) or (gap > 0.0 and not ESCAPE_KEYS.has(key)):
		return false
	return super(key)


func _set_cd(key: String, range_: Vector2) -> void:
	super(key, range_ * CD_MULT)
	if not ESCAPE_KEYS.has(key):
		gap = GAP


func _targets_in(radius: float) -> Array:
	return super(radius).filter(func(p: Node2D) -> bool: return bool(e.call("may_attack", p)))
