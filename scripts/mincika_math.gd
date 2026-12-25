extends RefCounted


const EnemyAim := preload("res://scripts/enemy_aim.gd")
const HitFxScene: PackedScene = preload("res://scenes/fx_sword_hit.tscn")

const CAP := 7.0
const STICK := 14.3
const CHAIN := 9.5
const RANGE := 95.0
const RETURN := 0.3
const BUSY := [0.54, 0.56, 0.74]
const DRAGON_BUSY := 0.93
const PUSH := [10.0, 14.0, 22.0]
const HOP := [6.0, 6.0, 10.0]
const FINISHER := 2
const DRAGON_CHAIN := 1.35
const BODY_R := 10.0
const SPIN_R := 26.0
const HIT_FX_MAX := 6
const LAP := 0.22


static func busy_of(k: int, dragon: bool) -> float:
	return DRAGON_BUSY if dragon and k == FINISHER else float(BUSY[clampi(k, 0, 2)])


static func busy_duration(speed: float, k: int = FINISHER, dragon: bool = false) -> float:
	return busy_of(k, dragon) / maxf(0.01, speed)


static func air_time(hop: float) -> float:
	return 0.1 + hop * 0.028


static func _len(chain: float, size: float) -> float:
	return maxf(4.0, (chain + STICK) * size - STICK)


static func make_plan(k: int, s: float, owner_pos: Vector2, aim: Vector2, dir: Vector2, size: float = 1.0, dragon: bool = false) -> Dictionary:
	var c: Vector2 = owner_pos + Vector2(0.0, -8.0)
	var d: Vector2 = (aim - c).normalized() if aim.distance_to(c) > 4.0 else dir.normalized()
	if d.is_zero_approx():
		d = Vector2.RIGHT
	size = clampf(size, 0.3, 4.0)
	var m: float = d.angle()
	var up: float = -PI * 0.5
	var keys: Array = []
	var hits: Array = []
	k = clampi(k, 0, 2)
	var reach: float = 0.0
	if k == 0:
		var o: Vector2 = aim + Vector2(0.0, 1.0)
		var b: float = m - s * 1.5
		keys = [
			[0.13, o - d * 16.0 + Vector2(0.0, -12.0), up + d.x * 0.5, b, 0.5, _len(CHAIN, size), "out"],
			[0.27, o - d * 7.0, up + d.x * 0.35, b + s * 4.5, 0.62, _len(CHAIN + 3.0, size), "lin"],
			[0.42, o, up - d.x * 0.15, b + s * 10.8, 0.62, _len(CHAIN + 4.0, size), "lin"],
			[0.54, o + Vector2(0.0, -6.0), up, b + s * 14.0, 0.5, _len(CHAIN, size), "out"]]
		reach = SPIN_R * size
		hits = [
			{"t": 0.19, "span": 0.0, "kind": "circle", "center": o - d * 7.0, "r": reach, "share": 0.5},
			{"t": 0.345, "span": 0.0, "kind": "circle", "center": o, "r": reach, "share": 0.5}]
	elif k == 1:
		var r: float = maxf(24.0, c.distance_to(aim) - 8.0)
		for i in 7:
			var u: float = float(i) / 6.0
			var an: float = m + s * lerpf(-1.35, 1.35, u)
			keys.append([0.12 + u * 0.34, c + Vector2.from_angle(an) * Vector2(r, r * 0.9), up + cos(an) * 0.45, an - s * 1.2 + s * u * 9.4, 0.62,
				_len(CHAIN + 2.0, size), "out" if i == 0 else "lin"])
		keys.append([0.56, c + Vector2.from_angle(m + s * 1.5) * r * 0.8 + Vector2(0.0, -8.0), up, m + s * 11.75, 0.45, _len(CHAIN, size), "out"])
		reach = r + SPIN_R * size
		hits = [{"t": 0.12, "span": 0.34, "kind": "arc", "center": c, "r": reach, "share": 1.0, "mid": m, "side": s, "half": 1.35}]
	else:
		var o: Vector2 = owner_pos + Vector2(0.0, -17.0)
		var b: float = m - s * 2.0
		var to: Vector2 = aim - o
		var q: float = lerpf(0.62, 0.9, absf(d.y))
		var need: float = Vector2(to.x, to.y / q).length() - STICK + 2.0
		var ch: float = maxf(_len(47.0, size) * (DRAGON_CHAIN if dragon else 1.0), need)
		keys = [
			[0.15, o + Vector2(0.0, -8.0), up, b, 0.42, CHAIN * 0.6, "out"],
			[0.33, o, up + s * 0.12, b + s * 4.6, q, ch * 0.94, "lin"],
			[0.33 + LAP, o, up - s * 0.12, b + s * (4.6 + TAU), q, ch, "lin"]]
		var laps: int = 1
		if dragon:
			laps = 2
			keys.append([0.33 + LAP * 2.0 - 0.03, o, up + s * 0.12, b + s * (4.6 + TAU * 2.0), q, ch, "lin"])
		keys.append([busy_of(k, dragon), o + Vector2(0.0, -20.0), up, b + s * (4.4 + 4.6 + TAU * float(laps)), 0.38, _len(CHAIN, size), "out"])
		reach = ch + STICK
		for i in laps:
			hits.append({"t": 0.33 + LAP * float(i), "span": LAP, "kind": "ring", "center": o, "r": reach, "share": 1.0, "from": b + s * 4.6, "side": s, "q": q})
	return {"k": k, "s": s, "keys": keys, "hits": hits, "dir": d, "push": float(PUSH[k]), "hop": float(HOP[k]), "big": k == FINISHER,
		"dragon": dragon and k == FINISHER, "reach": reach, "owner": owner_pos, "busy": busy_of(k, dragon)}


static func hit_delay(hit: Dictionary, at: Vector2) -> float:
	var span: float = float(hit["span"])
	if span <= 0.0:
		return 0.0
	var an: float = (at - (hit["center"] as Vector2)).angle()
	var s: float = float(hit["side"])
	if str(hit["kind"]) == "arc":
		var half: float = float(hit["half"])
		return clampf((angle_difference(float(hit["mid"]), an) * s + half) / (half * 2.0), 0.0, 1.0) * span
	return fposmod((an - float(hit["from"])) * s, TAU) / TAU * span


static func touches(hit: Dictionary, at: Vector2) -> bool:
	var rel: Vector2 = at - (hit["center"] as Vector2)
	var r: float = float(hit["r"])
	match str(hit["kind"]):
		"arc":
			if rel.length() > r:
				return false
			return rel.length() < 14.0 or absf(angle_difference(float(hit["mid"]), rel.angle())) <= float(hit["half"]) + 0.25
		"ring":
			return Vector2(rel.x, rel.y / float(hit["q"])).length() <= r + BODY_R
	return rel.length() <= r


static func victims(tree: SceneTree, hit: Dictionary, primary: Node2D = null) -> Array:
	var out: Array = []
	if primary != null and is_instance_valid(primary) and primary.get("is_dead") != true:
		out.append([primary, hit_delay(hit, EnemyAim.point(primary))])
	if tree == null:
		return out
	for e: Variant in Enemy.get_enemies_near(tree, hit["center"], float(hit["r"]) + 45.0):
		if not is_instance_valid(e) or e == primary or not (e is Node2D) or (e as Node).get("is_dead") == true:
			continue
		var at: Vector2 = EnemyAim.point(e as Node2D)
		if touches(hit, at) or touches(hit, (e as Node2D).global_position):
			out.append([e, hit_delay(hit, at)])
	return out


static func schedule(host: Node, plan: Dictionary, speed: float, primary: Variant, on_hit: Callable) -> void:
	var sp: float = maxf(0.01, speed)
	var hits: Array = plan["hits"]
	for i in hits.size():
		var hit: Dictionary = hits[i]
		host.get_tree().create_timer(float(hit["t"]) / sp, false).timeout.connect(func() -> void:
			if not is_instance_valid(host) or not host.is_inside_tree():
				return
			var main: Node2D = primary as Node2D if is_instance_valid(primary) else null
			var list: Array = victims(host.get_tree(), hit, main)
			for n in list.size():
				var v: Variant = list[n][0]
				var delay: float = float(list[n][1]) / sp
				if delay <= 0.004:
					on_hit.call(v, i, n)
				else:
					host.get_tree().create_timer(delay, false).timeout.connect(func() -> void:
						if is_instance_valid(host) and host.is_inside_tree() and is_instance_valid(v):
							on_hit.call(v, i, n)))


static func push_dir(plan: Dictionary, at: Vector2) -> Vector2:
	var away: Vector2 = at - (plan["owner"] as Vector2)
	return away.normalized() if away.length() > 1.0 else plan["dir"] as Vector2


static func spawn_hit_fx(parent: Node, e: Node2D, plan: Dictionary) -> void:
	if parent == null or not is_instance_valid(parent) or not parent.is_inside_tree():
		return
	var fx: Node2D = HitFxScene.instantiate() as Node2D
	parent.add_child(fx)
	fx.global_position = EnemyAim.point(e)
	fx.rotation = push_dir(plan, e.global_position).angle()
	fx.scale *= 0.9 if bool(plan["big"]) else 0.65
