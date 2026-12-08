extends "res://scripts/enchant_behavior.gd"


const SHEET_SCALE := Vector2(1.0 / 1.212, 1.0 / 1.212)
const SHEET_RADII := [52, 70, 88]

var blasts: int = 0


static func sheet_radius(radius: float) -> int:
	for r in SHEET_RADII:
		if radius <= float(r) + 0.5:
			return r
	return int(SHEET_RADII[SHEET_RADII.size() - 1])


static func sheet_name(radius: float, freezing: bool) -> String:
	return "%s_%d" % ["buz_donma" if freezing else "buz_patlama", sheet_radius(radius)]


func _freezes_now() -> bool:
	return f("blast_freeze_dur") > 0.0


func hit_extra(t: Node, _dmg: float, is_primary: bool, proj: Node2D) -> void:
	if not is_primary or proj == null or not is_enemy(t) or not can_act():
		return
	_blast((t as Node2D).global_position)


func _blast(at: Vector2) -> void:
	blasts += 1
	var radius: float = f("blast_radius", 52.0)
	var freezing: bool = _freezes_now()
	sprite(sheet_name(radius, freezing), at, {"scale": SHEET_SCALE})
	var slow: float = f("blast_slow", 0.3)
	var slow_dur: float = f("blast_slow_dur", 3.0)
	for e in enemies_near(at, radius):
		if not is_enemy(e):
			continue
		el(e, "slow", {"pct": slow, "dur": slow_dur, "chill": true})
		if freezing:
			freeze(e, f("blast_freeze_dur"), {"lockout": f("freeze_lockout"), "vuln": f("frozen_vuln")})
