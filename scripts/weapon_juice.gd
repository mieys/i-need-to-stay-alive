class_name WeaponJuice
extends RefCounted


const PUNCH_SQUASH := Vector2(0.8, 1.2)
const PUNCH_STRETCH := Vector2(1.1, 0.93)
const PUNCH_IN := 0.035
const PUNCH_MID := 0.07
const PUNCH_OUT := 0.14


static func fire_punch(tween_owner: Node, target: Node2D, base_scale: Vector2) -> Tween:
	var tw: Tween = tween_owner.create_tween()
	tw.tween_property(target, "scale", base_scale * PUNCH_SQUASH, PUNCH_IN)
	tw.tween_property(target, "scale", base_scale * PUNCH_STRETCH, PUNCH_MID).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(target, "scale", base_scale, PUNCH_OUT).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	return tw


const RANGED_RECOIL := {
	"yay": {"kick": 1.4, "rot": 0.10},
	"crossbow": {"kick": 1.4, "rot": 0.14},
	"tabanca": {"kick": 1.4, "rot": 0.26},
	"fire_staff": {"kick": 1.5, "rot": 0.12},
	"buz_asasi": {"kick": 1.4, "rot": 0.10},
	"tufek": {"kick": 1.7, "rot": 0.18},
	"pompali": {"kick": 2.6, "rot": 0.26},
	"makineli": {"kick": 1.1, "rot": 0.12},
	"tuftuf": {"kick": 1.5, "rot": 0.12},
}
const RECOIL_OUT := 0.045
const RECOIL_BACK := 0.22
const RECOIL_STRETCH_TIME := 0.1
const RECOIL_SETTLE := 0.1


const RIGID_GUNS := ["tabanca", "tufek", "pompali", "makineli"]


static func is_rigid(weapon_key: String) -> bool:
	return RIGID_GUNS.has(weapon_key)


static func has_ranged_recoil(weapon_key: String) -> bool:
	return RANGED_RECOIL.has(weapon_key)


static func ranged_recoil(tween_owner: Node, icon: Node2D, weapon_key: String, dir: Vector2, base_pos: Vector2, base_scale: Vector2,
		recoil_dist: float) -> Tween:
	var st: Dictionary = RANGED_RECOIL.get(weapon_key, {})
	var d: Vector2 = dir.normalized() if dir.length() > 0.001 else Vector2.RIGHT
	var kick: Vector2 = -d * recoil_dist * float(st.get("kick", 1.0))
	var tw: Tween = tween_owner.create_tween()
	if is_rigid(weapon_key):
		icon.scale = base_scale
		tw.tween_property(icon, "position", base_pos + kick, RECOIL_OUT).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(icon, "position", base_pos, RECOIL_BACK).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	else:
		tw.tween_property(icon, "position", base_pos + kick, RECOIL_OUT).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(icon, "scale", base_scale * PUNCH_SQUASH, RECOIL_OUT)
		tw.tween_property(icon, "position", base_pos, RECOIL_BACK).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(icon, "scale", base_scale * PUNCH_STRETCH, RECOIL_STRETCH_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.tween_property(icon, "scale", base_scale, RECOIL_SETTLE).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var rot: float = float(st.get("rot", 0.0))
	if rot != 0.0:
		var up_sign: float = -1.0 if d.x >= 0.0 else 1.0
		WeaponCritAnim.rotation_kick(tween_owner, icon, rot * up_sign, RECOIL_BACK, true)
	return tw


const TREMOR_AMP := 1.6
const TREMOR_HZ := 30.0


static func tremor_offset(time_sec: float) -> Vector2:
	var n: float = floorf(time_sec * TREMOR_HZ)
	return Vector2(sin(n * 12.9898), cos(n * 78.233)) * TREMOR_AMP
