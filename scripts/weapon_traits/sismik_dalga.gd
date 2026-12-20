extends "res://scripts/enchant_behavior.gd"


const PULSE_GAP := 0.25
const COLLIDE_DIST := 26.0
const FULL_TARGETS := 4
const EXTRA_DAMAGE_MULT := 0.35


func hit_extra(t: Node, _dmg: float, is_primary: bool, proj: Node2D) -> void:
	if not is_primary or proj != null or not is_enemy(t) or not can_act():
		return
	if not roll_pity("seis", maxf(f("seis_chance"), f("seis_chance_final")) + combo_add("seis_chance", t), n("seis_pity")):
		return
	var at: Vector2 = (t as Node2D).global_position
	var pulses: int = maxi(1, n("seis_pulses", 1))
	for i in range(pulses):
		if i == 0:
			_pulse(at)
		else:
			get_tree().create_timer(PULSE_GAP * float(i), false).timeout.connect(_pulse.bind(at))


func _pulse(at: Vector2) -> void:
	if owner_player() == null or not can_act():
		return
	var r: float = f("seis_radius", 110.0)
	var push: float = f("seis_push", 20.0)
	sprite("seismic_ring", at, {"scale": r / (91.0 * 1.212), "z": 3})
	var victims: Array = enemies_near(at, r)
	victims.sort_custom(func(a: Node2D, b: Node2D) -> bool:
		return a.global_position.distance_squared_to(at) < b.global_position.distance_squared_to(at))
	var landing: Dictionary = {}
	var rank: int = 0
	for e in victims:
		var full: bool = rank < n("seis_targets", FULL_TARGETS)
		rank += 1
		hit(e, combo_dmg("pulse", e, ap() * f("seis_ap") * (1.0 if full else EXTRA_DAMAGE_MULT)))
		var away: Vector2 = e.global_position - at
		var d: Vector2 = away.normalized() if away.length() > 1.0 else Vector2.RIGHT.rotated(randf() * TAU)
		if not status(e, "boss"):
			el(e, "knock", {"dir": d, "dist": push, "quiet": true})
			if full:
				landing[e.get_instance_id()] = [e, e.global_position + d * push]
		if f("seis_knockdown") > 0.0:
			el(e, "stun", {"dur": f("seis_knockdown")})
	combo_emit("pulse", {"pos": at, "victims": victims})
	if f("seis_collide") <= 0.0:
		return
	var struck: Dictionary = {}
	for id in landing:
		var rec: Array = landing[id]
		var others: Array = enemies_near(Vector2(rec[1]), COLLIDE_DIST, rec[0])
		if others.is_empty():
			continue
		for victim in [rec[0], others[0]]:
			var vid: int = victim.get_instance_id()
			if not struck.has(vid):
				struck[vid] = true
				hit(victim, ap() * f("seis_collide"))
