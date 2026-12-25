class_name WeaponCritAnim
extends RefCounted

const STYLES := {
	"yay": {"kind": "recoil", "kick": 2.0, "rot": 0.22, "back": 0.24},
	"crossbow": {"kind": "recoil", "kick": 1.9, "rot": 0.35, "back": 0.26},
	"tufek": {"kind": "recoil", "kick": 2.3, "rot": 0.4, "back": 0.32},
	"pompali": {"kind": "recoil", "kick": 3.0, "rot": 0.5, "back": 0.36},
	"makineli": {"kind": "recoil", "kick": 1.6, "rot": 0.22, "back": 0.12},
	"fire_staff": {"kind": "recoil", "kick": 2.4, "rot": 0.3, "back": 0.3},
	"tabanca": {"kind": "twirl", "kick": 1.6, "rot": 0.45, "back": 0.2},
	"tuftuf": {"kind": "recoil", "kick": 2.2, "rot": 0.28, "back": 0.28},
	"buz_asasi": {"kind": "freeze", "kick": 1.7, "rot": 0.15, "back": 0.26},
	"arcane": {"kind": "surge", "kick": 1.6, "rot": 0.0, "back": 0.26},
	"civi": {"kind": "toss", "kick": 1.2},
	"yinyang": {"kind": "lunge", "kick": 0.8, "swell": 1.1}, ## madde 1136: Sihirli Küre, WeaponJuice.orb_lunge
	"lightning_staff": {"kind": "jitter"},
	"gokkusagi": {"kind": "jitter"},
	"boomerang": {"kind": "throw"},
	"fisek": {"kind": "throw"},
	"dagger": {"kind": "thrust"},
	"pence": {"kind": "rake"},
	"topuz": {"kind": "smash"},
	"uzunkilic": {"kind": "stab"},
}

const MELEE_KINDS := ["thrust", "rake", "smash"]
const THROW_DURATION := 0.13


static func kind_of(weapon_key: String) -> String:
	return str(STYLES.get(weapon_key, {}).get("kind", ""))


static func is_melee_kind(weapon_key: String) -> bool:
	return MELEE_KINDS.has(kind_of(weapon_key))


static func play_ranged(host: Node, icon: Node2D, weapon_key: String, dir: Vector2, base_pos: Vector2,
		base_scale: Vector2, recoil_dist: float) -> Tween:
	var st: Dictionary = STYLES.get(weapon_key, {})
	var kind: String = str(st.get("kind", "recoil"))
	if kind == "toss":
		return WeaponJuice.CiviToss.play(host, icon, dir, base_pos, base_scale, float(st.get("kick", 1.0)))
	if kind == "lunge":
		return WeaponJuice.orb_lunge(host, icon, dir, base_pos, base_scale, recoil_dist * float(st.get("kick", 0.8)),
				float(st.get("swell", 1.0)))
	if dir.is_zero_approx():
		dir = Vector2.RIGHT
	dir = dir.normalized()
	var up_sign: float = -1.0 if dir.x >= 0.0 else 1.0
	var kick: Vector2 = -dir * recoil_dist * float(st.get("kick", 1.5))
	var back: float = float(st.get("back", 0.24))
	var rot: float = float(st.get("rot", 0.0)) * up_sign
	var tw: Tween = host.create_tween().bind_node(icon)
	match kind:
		"jitter":
			var perp := Vector2(-dir.y, dir.x)
			var amps := [3.5, -3.0, 2.5, -2.0, 1.2, 0.0]
			for a in amps:
				tw.tween_property(icon, "position", base_pos + perp * float(a) + dir * absf(float(a)) * 0.3, 0.025)
			_add_rotation_wobble(host, icon, 0.12, 0.15)
		"throw":
			var side: float = up_sign
			tw.tween_property(icon, "position", base_pos - dir * 12.0, THROW_DURATION * 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(icon, "scale", base_scale * 1.15, THROW_DURATION * 0.45)
			tw.tween_property(icon, "position", base_pos + dir * 18.0, THROW_DURATION * 0.55).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
			tw.parallel().tween_property(icon, "scale", base_scale, THROW_DURATION * 0.55)
			var swing: float = 1.4 * -side
			_add_rotation_kick(host, icon, swing, THROW_DURATION, false)
			tw.tween_property(icon, "position", base_pos, 0.01)
			tw.tween_callback(func() -> void:
				if is_instance_valid(icon):
					icon.rotation -= swing)
		"puff":
			tw.tween_property(icon, "position", base_pos + dir * 7.0, 0.05).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(icon, "scale", base_scale * Vector2(1.25, 0.8), 0.05)
			tw.tween_property(icon, "position", base_pos + kick, 0.04)
			tw.parallel().tween_property(icon, "scale", base_scale * Vector2(0.85, 1.15), 0.04)
			tw.tween_property(icon, "position", base_pos, back).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(icon, "scale", base_scale, back).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		"freeze":
			tw.tween_property(icon, "scale", base_scale * 1.25, 0.04).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_interval(0.07)
			tw.tween_property(icon, "position", base_pos + kick, 0.04)
			tw.parallel().tween_property(icon, "scale", base_scale * Vector2(0.8, 1.2), 0.04)
			tw.tween_property(icon, "position", base_pos, back).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(icon, "scale", base_scale, back).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			_after(icon, 0.11, func() -> void: _add_rotation_kick(host, icon, rot, back, true))
		"surge":
			tw.tween_property(icon, "position", base_pos + Vector2(0.0, -9.0), 0.08).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(icon, "scale", base_scale * 1.3, 0.08).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			tw.tween_property(icon, "position", base_pos + kick, 0.04)
			tw.parallel().tween_property(icon, "scale", base_scale * Vector2(0.8, 1.2), 0.04)
			tw.tween_property(icon, "position", base_pos, back).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(icon, "scale", base_scale, back).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_:
			if WeaponJuice.is_rigid(weapon_key):
				icon.scale = base_scale
				tw.tween_property(icon, "position", base_pos + kick, 0.035)
				tw.tween_property(icon, "position", base_pos, back).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			else:
				tw.tween_property(icon, "position", base_pos + kick, 0.035)
				tw.parallel().tween_property(icon, "scale", base_scale * Vector2(0.72, 1.28), 0.035)
				tw.tween_property(icon, "position", base_pos, back).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
				tw.parallel().tween_property(icon, "scale", base_scale * Vector2(1.12, 0.92), back * 0.45).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
				tw.tween_property(icon, "scale", base_scale, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			if rot != 0.0:
				_add_rotation_kick(host, icon, rot, back, true)
			if kind == "twirl":
				_after(icon, back * 0.6, func() -> void: _add_rotation_kick(host, icon, TAU * -up_sign, 0.32, false))
	return tw


static func play_melee(host: Node, icon: Node2D, weapon_key: String, dir: Vector2, base_pos: Vector2, strike_center: Vector2,
		forward: float, rest_rot: float, base_scale: Vector2, hold: float) -> Tween:
	if dir.is_zero_approx():
		dir = Vector2.RIGHT
	dir = dir.normalized()
	var perp := Vector2(-dir.y, dir.x)
	var aim_rot: float = dir.angle() - forward
	var tw: Tween = host.create_tween()
	match kind_of(weapon_key):
		"thrust":
			tw.tween_property(icon, "position", strike_center - dir * 38.0, 0.08).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(icon, "rotation", aim_rot, 0.08).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			tw.tween_property(icon, "position", strike_center + dir * 10.0, 0.05).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
			tw.parallel().tween_property(icon, "scale", base_scale * Vector2(1.25, 0.85), 0.05)
			tw.tween_property(icon, "rotation", aim_rot + 0.55, 0.07).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(icon, "scale", base_scale, 0.07)
		"rake":
			var pts := [
				[strike_center - dir * 16.0 + perp * 30.0, 0.06],
				[strike_center + dir * 16.0 - perp * 30.0, 0.05],
				[strike_center - dir * 16.0 - perp * 30.0, 0.04],
				[strike_center + dir * 16.0 + perp * 30.0, 0.05],
			]
			var prev: Vector2 = base_pos
			for e in pts:
				var p: Vector2 = e[0]
				var d: float = e[1]
				var seg: Vector2 = p - prev
				var r: float = (seg.angle() - forward) if seg.length() > 1.0 else aim_rot
				tw.tween_property(icon, "position", p, d).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
				tw.parallel().tween_property(icon, "rotation", r, d * 0.6)
				prev = p
		"smash":
			var side: float = 1.0 if dir.x >= 0.0 else -1.0
			tw.tween_property(icon, "position", strike_center + Vector2(-side * 10.0, -46.0), 0.11).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.parallel().tween_property(icon, "rotation", rest_rot - side * 0.9, 0.11).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
			tw.tween_property(icon, "position", strike_center + Vector2(0.0, 6.0), 0.06).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
			tw.parallel().tween_property(icon, "rotation", rest_rot + side * 1.4, 0.06).set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_IN)
			tw.tween_property(icon, "scale", base_scale * Vector2(1.35, 0.7), 0.04)
			tw.tween_property(icon, "scale", base_scale, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	if hold > 0.0:
		tw.tween_interval(hold)
	tw.tween_property(icon, "position", base_pos, 0.26).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(icon, "rotation", rest_rot, 0.26).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(icon, "scale", base_scale, 0.26)
	return tw


static func _after(icon: Node2D, delay: float, then: Callable) -> void:
	var tw: Tween = icon.create_tween()
	tw.tween_interval(maxf(0.01, delay))
	tw.tween_callback(then)


static func rotation_kick(host: Node, icon: Node2D, amount: float, dur: float, decay: bool) -> void:
	_add_rotation_kick(host, icon, amount, dur, decay)


static func _add_rotation_kick(host: Node, icon: Node2D, amount: float, dur: float, decay: bool) -> void:
	var applied: Array = [0.0]
	var step := func(t: float) -> void:
		if not is_instance_valid(icon):
			return
		var want: float = amount * ((1.0 - t) * (1.0 - t) if decay else (1.0 - (1.0 - t) * (1.0 - t)))
		if decay and t <= 0.0:
			want = amount
		icon.rotation += want - float(applied[0])
		applied[0] = want
	var tw: Tween = host.create_tween().bind_node(icon)
	if decay:
		step.call(0.0)
	tw.tween_method(step, 0.0, 1.0, maxf(0.01, dur))


static func _add_rotation_wobble(host: Node, icon: Node2D, amount: float, dur: float) -> void:
	var applied: Array = [0.0]
	var step := func(t: float) -> void:
		if not is_instance_valid(icon):
			return
		var want: float = amount * sin(t * TAU * 3.0) * (1.0 - t)
		icon.rotation += want - float(applied[0])
		applied[0] = want
	host.create_tween().bind_node(icon).tween_method(step, 0.0, 1.0, maxf(0.01, dur))
