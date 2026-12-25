extends "res://scripts/enchant_behavior.gd"


const ECHO_GAP := 0.12
const STORM_DELAY := 0.24
const STORM_GAP := 0.1
const ARROW_GAP := 8.0
const ARROW_BACK := 5.0

var volleys: int = 0
var storms: int = 0
var _next_storm_msec: int = 0


static func bundle_offsets(extra: int) -> Array:
	var out: Array = []
	for k in range(extra):
		var side: float = 1.0 if k % 2 == 0 else -1.0
		var step: float = float(k / 2 + 1)
		out.append(Vector2(-ARROW_BACK * step, ARROW_GAP * step * side))
	return out


func fire_extra(target: Node2D, is_extra: bool) -> void:
	if is_extra or not is_instance_valid(target) or not can_act():
		return
	var shot: Dictionary = {"dir": weapon.get("_last_shot_dir"), "damage": weapon.get("_last_shot_damage"),
		"crit": weapon.get("_last_shot_crit"), "configure": true}
	volleys += 1
	_side_arrows(1.0, shot)
	if f("fan_echo") > 0.0:
		get_tree().create_timer(ECHO_GAP, false).timeout.connect(_bundle.bind(f("fan_echo"), shot))
	if n("storm_volleys") > 0 and Time.get_ticks_msec() >= _next_storm_msec:
		_next_storm_msec = Time.get_ticks_msec() + int(f("storm_cd", 6.0) * 1000.0)
		storms += 1
		for i in range(n("storm_volleys")):
			get_tree().create_timer(STORM_DELAY + STORM_GAP * float(i), false).timeout.connect(_bundle.bind(f("storm_dmg", 0.5), shot))


func _side_arrows(mult: float, shot: Dictionary) -> void:
	var d: Dictionary = shot.duplicate()
	d["offsets"] = bundle_offsets(n("fan_extra", 2))
	var straight: Array = []
	straight.resize((d["offsets"] as Array).size())
	straight.fill(0.0)
	weapon.fire_pellets(null, straight, mult * f("fan_dmg", 0.4), d)


func _bundle(mult: float, shot: Dictionary) -> void:
	if not is_instance_valid(weapon) or not weapon.is_inside_tree() or not can_act():
		return
	weapon.fire_pellets(null, [0.0], mult, shot)
	_side_arrows(mult, shot)
	weapon.call("_do_recoil", shot["dir"])
	weapon.call("_play_attack_sound")
