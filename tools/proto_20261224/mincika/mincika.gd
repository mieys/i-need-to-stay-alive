extends Node2D

const PX := 0.86
const CELL := 0.575
const VP := 260
const GRIP := 5.5
const CAP := 7.0
const STICK := 14.3
const CHAIN := 9.5
const COL_EDGE := Color8(150, 96, 48)
const COL_MID := Color8(232, 198, 138)
const COL_CORE := Color8(255, 249, 230)

var style := "a"
var player: Node2D
var enemies: Array = []
var interval := 0.95
var attack_range := 88.0
var speed := 1.0
var sap: Texture2D
var hand_h: Node2D
var icon: Sprite2D

var h := Vector2.INF
var a1 := -PI * 0.5
var th := 0.0
var q := 1.0
var chain := CHAIN
var tilt := 0.0
var lag := 0.0
var spin := 1.0
var t := 0.0
var cd := 0.6
var combo := 0
var keys: Array = []
var kt := 0.0
var from := {}
var stop := 0.0
var move := {}
var hit_ids := {}
var hist: Array = []
var hops: Array = []
var next_catch := 2.2
var catch_t := 0.0
var vel := Vector2.ZERO
var prev_p := Vector2.INF
var energy := 0.0
var frames := 0
var layers: Array = []


func _ready() -> void:
	sap = ImageTexture.create_from_image(Image.load_from_file(ProjectSettings.globalize_path("res://tools/proto_20261224/mincika/sap.png")))
	for i in 2:
		var root2 := Node2D.new()
		add_child(root2)
		root2.z_as_relative = false
		root2.z_index = player.z_index + (1 if i == 1 else 0)
		if i == 0:
			root2.show_behind_parent = true
		var vp := SubViewport.new()
		vp.size = Vector2i(VP, VP)
		vp.transparent_bg = true
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
		add_child(vp)
		var pen := Node2D.new()
		vp.add_child(pen)
		pen.draw.connect(_draw_trail.bind(pen, i))
		var spr := Sprite2D.new()
		spr.texture = vp.get_texture()
		spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		spr.scale = Vector2.ONE * CELL
		root2.add_child(spr)
		var solid := Node2D.new()
		solid.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		root2.add_child(solid)
		solid.draw.connect(_draw_solid.bind(solid, i))
		layers.append({"root": root2, "pen": pen, "spr": spr, "solid": solid})
	icon = Sprite2D.new()
	icon.texture = sap
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.scale = Vector2.ONE * PX
	var host: Node2D = layers[1]["root"]
	host.add_child(icon)
	var SH: GDScript = load("res://scripts/spirit_hand.gd")
	hand_h = SH.call("attach", host, icon, "topuz", player, {"s": 2, "t": -10.0}, 1.0)
	if hand_h:
		hand_h.set("_grip_at", Vector2(9.0, 9.0))
		hand_h.set("_axis", Vector2(-1, -1).normalized())
	h = _slot()


func _slot() -> Vector2:
	return player.global_position + (Vector2(34, -22) if style == "a" else Vector2(0, -50))


func _wrap_to(cur: float, target: float, dir: float) -> float:
	return cur + dir * fposmod((target - cur) * dir, TAU)


func _nearest() -> Node2D:
	var best: Node2D = null
	var bd := attack_range
	for e in enemies:
		if is_instance_valid(e):
			var d: float = (e as Node2D).global_position.distance_to(player.global_position)
			if d < bd:
				bd = d
				best = e
	return best


func _aim(e: Node2D) -> Vector2:
	return e.global_position + Vector2(0, -7)


func _start(e: Node2D) -> void:
	var tp: Vector2 = _aim(e)
	var c: Vector2 = player.global_position + Vector2(0, -8)
	var d: Vector2 = (tp - c).normalized()
	var m: float = d.angle()
	var k: int = combo % 3
	print("KY vurus %d kare %d" % [k + 1, frames])
	combo += 1
	from = {"h": h, "a1": a1, "th": th, "q": q, "chain": chain}
	kt = 0.0
	hit_ids.clear()
	catch_t = 0.0
	var pv: Vector2 = tp - d * 24.0
	var pp: Vector2 = d.orthogonal()
	if style == "a":
		if k == 0:
			var s: float = spin
			_plan(m, s, [
				[0.12, pv - d * 8.0 + pp * s * 9.0, m - s * 2.1, -s * 2.7, 1.0, CHAIN, "out", 0],
				[0.215, pv + d * 4.0, m + s * 0.1, -s * 0.05, 1.0, CHAIN, "in", 1],
				[0.30, pv + d * 2.0 - pp * s * 7.0, m + s * 0.9, s * 1.9, 1.0, CHAIN, "out", 1],
				[0.40, pv - pp * s * 8.0, m + s * 1.1, s * 2.7, 1.0, CHAIN, "out", 0]])
			move = {"push": 13.0, "hop": 5.0, "air": 0.26, "end": -s}
		elif k == 1:
			var s: float = spin
			_plan(m, s, [
				[0.09, pv - d * 5.0 + pp * s * 9.0, m - s * 1.7, -s * 2.6, 1.0, CHAIN, "out", 0],
				[0.18, pv + d * 3.0, m, 0.0, 1.0, CHAIN, "in", 1],
				[0.26, pv - d * 1.0 - pp * s * 8.0, m + s * 0.8, s * 3.3, 1.0, CHAIN, "lin", 1],
				[0.35, pv + d * 7.0, m + s * 0.1, s * TAU, 1.0, CHAIN, "lin", 2],
				[0.43, pv + d * 5.0 - pp * s * 5.0, m + s * 0.9, s * (TAU + 1.8), 1.0, CHAIN, "out", 2],
				[0.52, pv - pp * s * 5.0, m + s * 1.0, s * (TAU + 2.5), 1.0, CHAIN, "out", 0]])
			move = {"push": 9.0, "hop": 4.0, "air": 0.22, "end": -s}
		else:
			var hx: float = 1.0 if d.x >= 0.0 else -1.0
			var A := func(x: float) -> float: return x if hx > 0.0 else PI - x
			var p3: Vector2 = tp + Vector2(-hx * 21.0, 9.0)
			_plan(0.0, -hx, [
				[0.15, p3 + Vector2(-hx * 5.0, 7.0), A.call(PI * 0.5 + 0.5), A.call(PI * 0.5 + 1.0), 1.0, CHAIN, "out", 0],
				[0.26, p3 + Vector2(hx * 3.0, -3.0), A.call(-0.35), A.call(-0.1), 1.0, CHAIN + 3.0, "in", 1],
				[0.36, p3 + Vector2(hx * 3.0, -22.0), A.call(-PI * 0.5), A.call(-PI * 0.5 - 0.9), 1.0, CHAIN + 3.0, "out", 1],
				[0.50, p3 + Vector2(hx * 1.0, -25.0), A.call(-PI * 0.5 - 0.15), A.call(-PI * 1.5 - 0.15), 1.0, CHAIN, "lin", 0],
				[0.66, p3 + Vector2(0.0, -24.0), A.call(-PI * 0.5 - 0.15), A.call(-PI * 1.5 - 0.15), 1.0, CHAIN, "lin", 0]])
			move = {"push": 20.0, "hop": 13.0, "air": 0.42, "end": hx, "big": true}
	else:
		var s: float = spin
		if k == 0:
			var o: Vector2 = tp + Vector2(0, 1)
			_plan(0.0, s, [
				[0.13, o - d * 16.0 + Vector2(0, -12), -PI * 0.5 + d.x * 0.5, m - s * 1.5, 0.5, CHAIN, "out", 0],
				[0.27, o - d * 7.0, -PI * 0.5 + d.x * 0.35, m - s * 1.5 + s * 4.5, 0.62, CHAIN + 3.0, "lin", 1],
				[0.42, o, -PI * 0.5 - d.x * 0.15, m - s * 1.5 + s * 10.8, 0.62, CHAIN + 4.0, "lin", 2],
				[0.54, o + Vector2(0, -6), -PI * 0.5, m - s * 1.5 + s * 14.0, 0.5, CHAIN, "out", 0]], true)
			move = {"push": 10.0, "hop": 6.0, "air": 0.26, "end": s}
		elif k == 1:
			var r: float = maxf(24.0, c.distance_to(tp) - 8.0)
			var arr: Array = []
			var n := 7
			for i in n:
				var u: float = float(i) / float(n - 1)
				var an: float = m + s * lerpf(-1.35, 1.35, u)
				arr.append([0.12 + u * 0.34, c + Vector2.from_angle(an) * Vector2(r, r * 0.9), -PI * 0.5 + cos(an) * 0.45, an - s * 1.2 + s * u * 9.4, 0.62, CHAIN + 2.0, "out" if i == 0 else "lin", 0 if i == 0 else 1])
			arr.append([0.56, c + Vector2.from_angle(m + s * 1.5) * r * 0.8 + Vector2(0, -8), -PI * 0.5, m + s * 1.35 - s * 1.2 + s * 11.6, 0.45, CHAIN, "out", 0])
			_plan(0.0, s, arr, true)
			move = {"push": 14.0, "hop": 6.0, "air": 0.28, "end": s}
		else:
			var o: Vector2 = player.global_position + Vector2(0, -17)
			_plan(0.0, s, [
				[0.15, o + Vector2(0, -8), -PI * 0.5, m - s * 2.0, 0.42, CHAIN * 0.6, "out", 0],
				[0.33, o, -PI * 0.5 + 0.12, m - s * 2.0 + s * 4.6, 0.62, 44.0, "lin", 1],
				[0.55, o, -PI * 0.5 - 0.12, m - s * 2.0 + s * 4.6 + s * TAU, 0.62, 47.0, "lin", 2],
				[0.74, o + Vector2(0, -20), -PI * 0.5, m - s * 2.0 + s * 4.6 + s * (TAU + 4.4), 0.38, CHAIN, "out", 0]], true)
			move = {"push": 22.0, "hop": 10.0, "air": 0.38, "end": s, "big": true}


func _plan(m: float, s: float, ks: Array, absolute := false) -> void:
	keys = ks
	var first: float = m + float(ks[0][3])
	var un: float = _wrap_to(th, first, s)
	var gap: float = absf(un - th)
	if gap > PI * 1.6:
		un = th + angle_difference(th, first)
	var off: float = un - first
	for k in keys:
		k[3] = float(k[3]) + m + off
	var ao: float = a1 + angle_difference(a1, float(ks[0][2])) - float(ks[0][2])
	for k in keys:
		k[2] = float(k[2]) + ao


func _ease(u: float, e: String) -> float:
	match e:
		"in": return pow(u, 2.2)
		"out": return 1.0 - pow(1.0 - u, 2.4)
	return u


func attacking() -> bool:
	return not keys.is_empty()


func step(dt: float) -> void:
	t += dt
	frames += 1
	var pp: Vector2 = player.global_position
	if prev_p != Vector2.INF:
		vel = vel.lerp((pp - prev_p) / dt, 0.2)
	if not attacking() and prev_p != Vector2.INF:
		h += (pp - prev_p) * 0.75
	prev_p = pp
	cd -= dt
	var n := 5
	for i in n:
		_sub(dt / n)
	_step_hops(dt)
	for l in layers:
		(l["root"] as Node2D).global_position = Vector2.ZERO
		var c: Vector2 = (h / CELL).round() * CELL
		(l["spr"] as Sprite2D).position = c
		(l["pen"] as Node2D).position = Vector2(VP, VP) * 0.5 - c / CELL
		(l["pen"] as Node2D).scale = Vector2.ONE / CELL
		(l["pen"] as Node2D).queue_redraw()
		(l["solid"] as Node2D).queue_redraw()
		(l["spr"] as Sprite2D).modulate.a = lerpf(0.42, 0.92, energy)
	icon.position = h
	icon.rotation = a1 - Vector2(-1, -1).angle()


func _sub(dt: float) -> void:
	var th0: float = th
	if attacking():
		energy = move_toward(energy, 1.0, dt * 14.0)
		var k := 1.0
		if stop > 0.0:
			stop -= dt
			k = 0.12
		kt += dt * speed * k
		var i := 0
		while i < keys.size() and kt >= float(keys[i][0]):
			i += 1
		if i >= keys.size():
			var e: Array = keys[-1]
			h = e[1]; a1 = e[2]; th = e[3]; q = e[4]; chain = e[5]
			spin = float(move["end"])
			keys = []
			next_catch = t + 2.4
			if style == "a" and move.has("big"):
				catch_t = 0.12
		else:
			var b: Array = keys[i]
			var p: Dictionary = from if i == 0 else {"h": keys[i - 1][1], "a1": keys[i - 1][2], "th": keys[i - 1][3], "q": keys[i - 1][4], "chain": keys[i - 1][5]}
			var t0: float = 0.0 if i == 0 else float(keys[i - 1][0])
			var u: float = _ease((kt - t0) / (float(b[0]) - t0), b[6])
			h = (p["h"] as Vector2).lerp(b[1], u)
			a1 = lerpf(p["a1"], b[2], u)
			th = lerpf(p["th"], b[3], u)
			q = lerpf(p["q"], b[4], u)
			chain = lerpf(p["chain"], b[5], u)
			if int(b[7]) > 0:
				_collide(int(b[7]))
	else:
		energy = move_toward(energy, 0.0, dt * 5.0)
		var e: Node2D = _nearest()
		if e != null and cd <= 0.0:
			cd = interval
			_start(e)
			return
		var home: Vector2 = _slot() + Vector2(0, sin(t * 2.2) * 1.7)
		if style == "a":
			home += Vector2(sin(t * 3.1) * 2.4, cos(t * 3.1) * 1.4)
		else:
			home += Vector2(cos(th), sin(th) * 0.4) * -1.3
		h = h.lerp(home, 1.0 - exp(-dt * 9.0))
		chain = lerpf(chain, CHAIN, 1.0 - exp(-dt * 10.0))
		q = lerpf(q, 1.0 if style == "a" else 0.36, 1.0 - exp(-dt * 8.0))
		var want: float = (-PI * 0.5 + 0.5 + sin(t * 3.1) * 0.35) if style == "a" else (-PI * 0.5 + clampf(vel.x / 400.0, -0.3, 0.3))
		a1 += angle_difference(a1, want) * (1.0 - exp(-dt * 9.0))
		if catch_t > 0.0:
			catch_t -= dt
			var fold: float = a1 + PI
			th += angle_difference(th, fold) * (1.0 - exp(-dt * 40.0))
			if catch_t <= 0.0:
				spin = -spin if t >= next_catch else spin
				next_catch = t + 2.4
		else:
			th += spin * dt * (10.5 + 2.0 * sin(t * 3.1) if style == "a" else 14.0)
			if style == "a" and t >= next_catch and absf(angle_difference(th, a1 + PI)) < 0.15:
				catch_t = 0.2
	tilt = lerpf(tilt, clampf(vel.x / 500.0, -0.25, 0.25) if style == "b" and not attacking() else 0.0, 1.0 - exp(-dt * 8.0))
	var w: float = (th - th0) / maxf(dt, 0.0001)
	lag = lerpf(lag, clampf(w * 0.018, -0.6, 0.6), 1.0 - exp(-dt * 22.0))
	hist.append([t, _p2(), _tail(), sin(th) < 0.0 and q < 0.9, absf(w), h])
	t += 0.0
	while hist.size() > 2 and hist.size() > 60:
		hist.pop_front()


func _proj(a: float, r: float) -> Vector2:
	return Vector2(cos(a) * r, sin(a) * r * q).rotated(tilt)


func _p1() -> Vector2:
	return h + Vector2.from_angle(a1) * CAP


func _p2() -> Vector2:
	return _p1() + _proj(th, chain)


func _tail() -> Vector2:
	return _p2() + _proj(th - lag, STICK)


func _collide(id: int) -> void:
	var a: Vector2 = _p2()
	var b: Vector2 = _tail()
	for e in enemies:
		if not is_instance_valid(e):
			continue
		var key: String = "%d_%d" % [e.get_instance_id(), id]
		if hit_ids.has(key):
			continue
		var c: Vector2 = _aim(e)
		var p: Vector2 = Geometry2D.get_closest_point_to_segment(c, a, b)
		if p.distance_to(c) > 13.0:
			continue
		hit_ids[key] = true
		var big: bool = move.has("big")
		stop = maxf(stop, 0.055 if big else 0.03)
		var fx: Node2D = (load("res://scenes/fx_sword_hit.tscn") as PackedScene).instantiate()
		get_parent().add_child(fx)
		fx.global_position = p.lerp(c, 0.5)
		fx.rotation = (c - player.global_position).angle()
		fx.scale *= 0.9 if big else 0.65
		e.call("take_damage", randf_range(26, 34) if big else randf_range(13, 18), big and randf() < 0.4)
		_hop(e, move["push"], move["hop"], move["air"])


func _hop(e: Node2D, push: float, hop: float, air: float) -> void:
	var dir: Vector2 = (e.global_position - player.global_position).normalized()
	for x in hops:
		if x["e"] == e:
			x["dir"] = dir
			x["left"] = float(x["left"]) + push * 0.6
			x["t"] = 0.0
			x["hop"] = maxf(hop, float(x["y"]))
			x["y0"] = x["y"]
			x["air"] = air
			return
	var s: Node2D = e.get_node("Sprite2D")
	if OS.get_environment("MK_LOG") == "1":
		_log(e, s, push, hop)
	hops.append({"pos": e.global_position, "e": e, "s": s, "base": s.position, "dir": dir, "left": push, "t": 0.0, "hop": hop, "air": air, "y": 0.0, "y0": 0.0})


func _log(e: Node2D, s: Node2D, push: float, hop: float) -> void:
	var d0: float = e.global_position.distance_to(player.global_position)
	var y0: float = s.position.y
	var up := 0.0
	for i in 18:
		await get_tree().process_frame
		if not is_instance_valid(e):
			return
		up = maxf(up, (y0 - s.position.y) * e.global_scale.y)
	print("KY itme=%.0f zip=%.0f -> uzaklik %.1f -> %.1f, yukselme %.1f" % [push, hop, d0, e.global_position.distance_to(player.global_position), up])


func _step_hops(dt: float) -> void:
	for x in hops.duplicate():
		if not is_instance_valid(x["e"]):
			hops.erase(x)
			continue
		x["t"] = float(x["t"]) + dt
		var u: float = clampf(float(x["t"]) / float(x["air"]), 0.0, 1.0)
		var mv: float = float(x["left"]) * (1.0 - exp(-dt * 11.0))
		x["left"] = float(x["left"]) - mv
		var e: Node2D = x["e"]
		x["pos"] = (x["pos"] as Vector2) + (x["dir"] as Vector2) * mv
		e.global_position = x["pos"]
		x["y"] = 4.0 * float(x["hop"]) * u * (1.0 - u) + float(x["y0"]) * (1.0 - u)
		var s: Node2D = x["s"]
		s.position = (x["base"] as Vector2) + Vector2(0, -float(x["y"]) / maxf(0.01, e.global_scale.y))
		if u >= 1.0:
			s.position = x["base"]
			hops.erase(x)


func _draw_trail(pen: Node2D, layer: int) -> void:
	var life: float = lerpf(0.075, 0.125, energy)
	for l in 3:
		var col: Color = [COL_EDGE, COL_MID, COL_CORE][l]
		var w: float = [1.0, 0.62, 0.26][l]
		for i in range(1, hist.size()):
			var a: Array = hist[i - 1]
			var b: Array = hist[i]
			var fa: float = 1.0 - (t - _ht(i - 1)) / life
			var fb: float = 1.0 - (t - _ht(i)) / life
			if fa <= 0.0 or (1 if not bool(b[3]) else 0) != layer or float(b[4]) < 5.0:
				continue
			fa = pow(fa, 0.8) * w
			fb = pow(maxf(fb, 0.0), 0.8) * w
			var ma: Vector2 = (h - (a[5] as Vector2)) * (1.0 - energy)
			var mb: Vector2 = (h - (b[5] as Vector2)) * (1.0 - energy)
			var ta: Vector2 = (a[2] as Vector2) + ma
			var tb: Vector2 = (b[2] as Vector2) + mb
			var ia: Vector2 = ta.lerp((a[1] as Vector2) + ma, fa * 0.8)
			var ib: Vector2 = tb.lerp((b[1] as Vector2) + mb, fb * 0.8)
			pen.draw_primitive(PackedVector2Array([ta, tb, ib, ia]), PackedColorArray([col, col, col, col]), PackedVector2Array())


func _ht(i: int) -> float:
	return t - float(hist.size() - 1 - i) / 300.0


func _stick(n: Node2D, cap: Vector2, v: Vector2) -> void:
	var f: float = maxf(0.3, v.length() / STICK)
	n.draw_set_transform_matrix(Transform2D(v.angle(), Vector2.ZERO).translated(cap) * Transform2D(Vector2(f, 0), Vector2(0, 1), Vector2.ZERO) * Transform2D(-PI * 0.25, Vector2.ZERO) * Transform2D(Vector2(PX, 0), Vector2(0, PX), Vector2(-1.5, -2.5) * PX))
	n.draw_texture(sap, Vector2.ZERO)
	n.draw_set_transform_matrix(Transform2D.IDENTITY)


func _draw_solid(n: Node2D, layer: int) -> void:
	var back: bool = sin(th) < 0.0 and q < 0.9
	if (0 if back else 1) != layer:
		return
	var a: Vector2 = _p1()
	var b: Vector2 = _p2()
	var tail: Vector2 = _tail()
	var ctl: Vector2 = (a + b) * 0.5 - (b - a).orthogonal() * -lag * 0.45
	var L: float = a.distance_to(b)
	var cnt: int = maxi(3, int(L / 1.75))
	for i in cnt + 1:
		var u: float = float(i) / float(cnt)
		var p: Vector2 = a.lerp(ctl, u).lerp(ctl.lerp(b, u), u)
		var g: Vector2 = (ctl - a).lerp(b - ctl, u)
		n.draw_set_transform(p, g.angle(), Vector2.ONE)
		if i % 2 == 0:
			n.draw_rect(Rect2(-1.25, -1.05, 2.5, 2.1), Color8(16, 14, 18))
			n.draw_rect(Rect2(-0.6, -0.4, 1.2, 0.8), Color8(157, 190, 205))
		else:
			n.draw_rect(Rect2(-1.1, -0.55, 2.2, 1.1), Color8(52, 62, 74))
	n.draw_set_transform_matrix(Transform2D.IDENTITY)
	_stick(n, b, tail - b)
