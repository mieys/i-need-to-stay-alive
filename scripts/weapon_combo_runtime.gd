extends RefCounted


const Combos := preload("res://scripts/weapon_combos.gd")
const Boom := preload("res://scripts/combo_boom.gd")
const StateScript := preload("res://scripts/weapon_combo_state.gd")
const BalanceLogScript: GDScript = preload("res://scripts/balance_log.gd")
const EnemyAim := preload("res://scripts/enemy_aim.gd")
const YinyangBook := preload("res://scripts/yinyang_book.gd")
const MizrakThrustMath := preload("res://scripts/mizrak_thrust_math.gd")
const PompaliMath := preload("res://scripts/pompali_math.gd")

const STATE_META := "weapon_combo_state"
const SHOT_META := "wcombo_shot"
const FAN_META := "wcombo_fan"
const PIERCE_META := "wcombo_pierced"
const BURN_HALF_AP := 0.07
const BURN_DUR := 3.0
const POISON_HALF_DPS := 0.25
const POISON_DUR := 6.0
const BLEED_HALF_AP := 0.15
const BLEED_DUR := 3.0
const TRANSFER_GAP := 0.25
const RAIL_PIERCE := 99
const DOUBLE_DELAY := 0.12
const FIRING_MSEC := 450
const MELEE_TOUCH := 70.0
const ICE_RADII := [52, 70, 88]
const FREEZE_LOCKOUT := 3.0
const BURN_BOOST_PCT := 0.25
const BURN_BOOST_EXT := 0.5
const BURN_BOOST_CAP := 4
const BURN_BOOST_GAP := 0.5
const ICE_SCALE := Vector2(1.0 / 1.212, 1.0 / 1.212)
const RIFT_SCALE := Vector2(1.0 / 1.212, 1.0 / 1.212)
const BALLISTA_RX := 38.0 * 1.212
const FIRE := Color(1.0, 0.6, 0.2)
const VOLT := Color(0.65, 0.85, 1.0)
const ICE := Color(0.75, 0.9, 1.0)
const ARC := Color(0.88, 0.55, 1.0)
const LIGHT := Color(1.0, 0.95, 0.8)
const VENOM := Color(0.6, 1.0, 0.4)
const STEEL := Color(0.95, 0.95, 1.0)
const RAINBOW := [Color(1.0, 0.45, 0.45), Color(1.0, 0.75, 0.35), Color(1.0, 0.95, 0.45), Color(0.5, 1.0, 0.55),
	Color(0.45, 0.75, 1.0), Color(0.75, 0.5, 1.0)]
const ANY_HIT := ["burn", "poison", "slow", "bleed", "zap", "tag", "mark", "extend", "amp", "push", "shield", "heal", "charge"]
const CHAIN_DECAY := 0.7
const BOMB_CAP_AP := 3.0
const DOMINO_GAP := 0.11
const DROP_HEIGHT := 150.0
const DROP_SPEED := 620.0
const RING_GAP := 0.022
const ARROW_ICON := "res://assets/weapons/mermi/ok_govde.png"
const WeaponTierArt := preload("res://scripts/weapon_tier_art.gd")
const COLORS := {"fire": FIRE, "volt": VOLT, "ice": ICE, "arc": ARC, "light": LIGHT, "venom": VENOM, "steel": STEEL}


static func state(b: Node) -> RefCounted:
	var host: Object = b.owner_player()
	if host == null:
		host = b
	if not host.has_meta(STATE_META):
		host.set_meta(STATE_META, StateScript.new())
	return host.get_meta(STATE_META)


static func src(n: int) -> String:
	return "c:%d" % n


static func note(n: int, metric: String, amount: float = 1.0) -> void:
	BalanceLogScript.on_util(src(n), metric, amount)


static var _dot_until: Dictionary = {}


static func note_dot(n: int, t: Node, dps: float, dur: float) -> void:
	if t == null or not is_instance_valid(t) or dps <= 0.0:
		return
	var now: float = Time.get_ticks_msec() * 0.001
	var key: String = "%d:%d" % [n, t.get_instance_id()]
	var until: float = float(_dot_until.get(key, 0.0))
	if _dot_until.size() > 4096:
		_dot_until.clear()
	_dot_until[key] = now + dur
	var amt: float = dps * (now + dur - maxf(until, now))
	var hp: Variant = t.get("health")
	if hp != null:
		amt = minf(amt, maxf(float(hp), 0.0))
	if amt > 0.0:
		note(n, "dot_hasar", amt)


static func note_dmg(b: Node, n: int, metric: String, amount: float) -> void:
	if amount <= 0.0:
		return
	note(n, metric, amount)
	var w: Node = b.get("weapon") as Node
	if w != null and is_instance_valid(w) and w.has_meta("shop_key"):
		BalanceLogScript.on_util("cw:" + str(w.get_meta("shop_key")), "dmg", amount)


static func ice_sheet(radius: float) -> String:
	for r in ICE_RADII:
		if radius <= float(r) + 0.5:
			return "buz_patlama_%d" % int(r)
	return "buz_patlama_%d" % int(ICE_RADII[ICE_RADII.size() - 1])


static func freeze_sheet(radius: float) -> String:
	for r in ICE_RADII:
		if radius <= float(r) + 0.5:
			return "buz_donma_%d" % int(r)
	return "buz_donma_%d" % int(ICE_RADII[ICE_RADII.size() - 1])


static func _freeze(b: Node, e: Node, dur: float) -> void:
	if dur > 0.0 and b.is_enemy(e) and not _tough(e):
		b.freeze(e, dur, {"lockout": FREEZE_LOCKOUT})


static func _p(n: int, p: Dictionary, key: String, lvl: int, d: float = 0.0) -> float:
	return Combos.param(n, p, key, lvl, d)


static func _tough(t: Node) -> bool:
	return t == null or t.get("is_boss") == true


static func _armed_key(n: int) -> String:
	return "a%d" % n


static func _col(a: Dictionary, d: Color) -> Color:
	var c: Variant = a.get("col", null)
	if c is Color:
		return c
	return COLORS.get(str(c), d) if c != null else d


static func _now() -> int:
	return Time.get_ticks_msec()


static func _owner_pos(b: Node) -> Vector2:
	var pl: Node = b.owner_player()
	if pl is Node2D:
		return (pl as Node2D).global_position
	return b.weapon.global_position if is_instance_valid(b.weapon) else Vector2.ZERO


static func _away(b: Node, at: Vector2) -> Vector2:
	var d: Vector2 = at - _owner_pos(b)
	return d.normalized() if d.length() > 1.0 else Vector2.RIGHT


static func other_weapon(b: Node, key: String) -> Node:
	var pl: Node = b.owner_player()
	if pl == null or not ("owned_weapon_nodes" in pl):
		return null
	for w in pl.owned_weapon_nodes:
		if is_instance_valid(w) and str(w.get_meta("shop_key", "")) == key:
			return w
	return null


static func other_beh(b: Node, key: String) -> Node:
	if key == "" or key == b.weapon_key():
		return b
	var w: Node = other_weapon(b, key)
	if w == null:
		return null
	var e: Variant = w.get("enchant_behavior")
	return e if e is Node and is_instance_valid(e) else null


static func _nearest_list(b: Node, pos: Vector2, radius: float, count: int, exclude: Array) -> Array:
	var out: Array = []
	var ex: Array = exclude.duplicate()
	for i in range(count):
		var nx: Node = b.nearest_enemy(pos, radius, ex)
		if nx == null:
			break
		ex.append(nx)
		out.append(nx)
	return out


static func _random_list(b: Node, pos: Vector2, radius: float, count: int, exclude: Node) -> Array:
	var pool: Array = b.enemies_near(pos, radius, exclude)
	pool.shuffle()
	return pool.slice(0, count)


static func _gap_ok(st: RefCounted, n: int, t: Node, now: int) -> bool:
	var key: String = "g%d:%d" % [n, t.get_instance_id()]
	if not st.cd_ready(key, now):
		return false
	st.start_cd(key, now, TRANSFER_GAP)
	return true


static func half_burn(b: Node, n: int, lvl: int, t: Node) -> void:
	burn_or_boost(b, n, lvl, t)
	note(n, "tetik")


static func burn_or_boost(b: Node, n: int, lvl: int, t: Node) -> void:
	if b.status(t, "burning"):
		b.el(t, "combo_burn_boost", {"pct": BURN_BOOST_PCT * Combos.level_mult(lvl), "ext": BURN_BOOST_EXT, "cap": BURN_BOOST_CAP, "gap": BURN_BOOST_GAP})
		note(n, "yanma_guc")
		return
	var tick: float = b.ap() * BURN_HALF_AP * Combos.level_mult(lvl)
	b.el(t, "burn", b.elem({"tick": tick, "dur": BURN_DUR, "max_stacks": 1}))
	note_dot(n, t, tick, BURN_DUR)


static func half_poison(b: Node, n: int, lvl: int, t: Node) -> void:
	var dps: float = b.ap() * POISON_HALF_DPS * Combos.level_mult(lvl)
	b.el(t, "poison", b.elem({"dps": dps, "cap": 1.0, "dur": POISON_DUR, "stacks": 1}))
	note_dot(n, t, dps, POISON_DUR)
	note(n, "tetik")


static func half_bleed(b: Node, n: int, lvl: int, t: Node) -> void:
	var dps: float = b.ap() * BLEED_HALF_AP * Combos.level_mult(lvl)
	b.dot_add(t, dps, BLEED_DUR, 1)
	note_dot(n, t, dps, BLEED_DUR)
	note(n, "tetik")


static func boom(b: Node, pos: Vector2, r: float, sheet: String, color: Color = FIRE) -> void:
	if sheet != "" and not Boom.handles(sheet):
		b.sprite(sheet, pos, {"z": 9})
		return
	var d: Dictionary = Boom.data(Boom.sheet_for(sheet if sheet != "" else Boom.color_sheet(color), r), r)
	if sheet == "":
		d["sfx"] = Boom.SFX
		d["sfx_db"] = Boom.SFX_DB
	b.fx("sprite", pos, d)


static func link(b: Node, from: Vector2, to: Vector2, color: Color) -> void:
	b.fx("chain" if color == VOLT else "leap", from, {"to": to, "color": color})


static func _ar(n: int, a: Dictionary, lvl: int, d: float = 0.0) -> float:
	return Boom.area_r(_p(n, a, "r", lvl, d))


static func blast(b: Node, n: int, pos: Vector2, radius: float, amount: float, color: Color, knock: float = 0.0, sheet: String = "") -> Array:
	boom(b, pos, radius, sheet, color)
	var victims: Array = b.enemies_near(pos, radius)
	for e in victims:
		b.hit(e, amount)
		if knock > 0.0 and b.is_enemy(e) and not _tough(e):
			var d: Vector2 = (e as Node2D).global_position - pos
			b.el(e, "knock", {"dir": d.normalized() if d.length() > 1.0 else Vector2.RIGHT, "dist": knock, "quiet": true})
	note(n, "tetik")
	note_dmg(b, n, "hasar", amount * float(victims.size()))
	return victims


static func chain(b: Node, n: int, from_t: Node, pos: Vector2, count: int, radius: float, amount: float, color: Color = VOLT) -> Array:
	var out: Array = _nearest_list(b, pos, radius, count, [from_t] if from_t != null else [])
	var i: int = 0
	for nx in out:
		var c: Color = RAINBOW[i % RAINBOW.size()] if color == LIGHT else color
		link(b, pos, (nx as Node2D).global_position, c)
		b.hit(nx, amount)
		i += 1
	if not out.is_empty():
		note(n, "tetik")
		note_dmg(b, n, "hasar", amount * float(out.size()))
	return out


static func give_shield(b: Node, n: int, amount: float, low: bool = true) -> void:
	var pl: Node = b.owner_player()
	if pl == null or amount <= 0.0:
		return
	var rcp: Node = YinyangBook.pick_recipient(pl, 0.0) if low else pl
	if rcp == null:
		return
	if rcp == pl:
		if pl.has_method("heal_shield"):
			pl.heal_shield(amount, true, true, StringName(src(n)))
	elif pl.has_method("_apply_shield_heal_to_ally"):
		pl.call("_apply_shield_heal_to_ally", rcp, amount, StringName(src(n)))
	note(n, "kalkan", amount)


static func _lowest_hp_ally(pl: Node) -> Node2D:
	var best: Node2D = null
	var best_r: float = 0.999
	if pl == null or not pl.is_inside_tree():
		return null
	for rp in pl.get_tree().get_nodes_in_group("remote_allies") + pl.get_tree().get_nodes_in_group(&"healable_npc"):
		if not (rp is Node2D) or not is_instance_valid(rp) or rp.get("is_dead") == true or rp.get("is_downed") == true:
			continue
		var mx: float = float(rp.get("max_health")) if rp.get("max_health") != null else 0.0
		if mx <= 0.0:
			continue
		var r: float = float(rp.get("health")) / mx
		if r < best_r:
			best_r = r
			best = rp as Node2D
	return best


static func give_heal(b: Node, n: int, pct: float, ally: bool) -> void:
	var pl: Node = b.owner_player()
	if pl == null or pct <= 0.0:
		return
	var mx: float = float(pl.get("max_health")) if pl.get("max_health") != null else 0.0
	if pl.has_method("heal") and mx > 0.0:
		pl.heal(mx * pct, true, StringName(src(n)))
		note(n, "can", mx * pct)
	if ally:
		var a: Node2D = _lowest_hp_ally(pl)
		if a != null and pl.has_method("_apply_heal_to_ally"):
			var amx: float = float(a.get("max_health"))
			pl.call("_apply_heal_to_ally", a, amx * pct, StringName(src(n)))
			note(n, "can", amx * pct)


static func _dazzle(b: Node, st: RefCounted, n: int, t: Node, dur: float, now: int) -> void:
	if not b.is_enemy(t):
		return
	if _tough(t):
		return
	b.sprite("rainbow_dazzle", EnemyAim.point(t as Node2D), {"scale": Vector2.ONE / 1.212, "z": 26})
	b.el(t, "stun", {"dur": dur})
	st.mark(t, "dz", now + int(dur * 1000.0))


static func _ctx_t(ctx: Dictionary) -> Node:
	var v: Variant = ctx.get("t")
	if not is_instance_valid(v) or not (v is Node):
		return null
	return v as Node


static func _bleeding(b: Node, t: Node) -> bool:
	if t.get("bleed_stacks") != null and int(t.get("bleed_stacks")) > 0:
		return true
	var pl: Node = b.owner_player()
	if pl == null or not ("owned_weapon_nodes" in pl):
		return b.status(t, "bleeding")
	for w in pl.owned_weapon_nodes:
		if not is_instance_valid(w):
			continue
		var eb: Variant = w.get("enchant_behavior")
		if is_instance_valid(eb) and (eb as Node).call("status", t, "bleeding"):
			return true
	return false


static func _need(b: Node, st: RefCounted, need: String, t: Node, now: int) -> bool:
	if need.begins_with("tag:"):
		return t != null and st.marked(t, need.substr(4), now)
	match need:
		"dazzled":
			return t != null and st.marked(t, "dz", now)
		"notboss":
			return not _tough(t)
		"bleeding":
			return t != null and _bleeding(b, t)
	return t != null and b.status(t, need)


static func _gate(b: Node, st: RefCounted, n: int, lvl: int, a: Dictionary, ctx: Dictionary, now: int, slot: String) -> bool:
	var t: Node = _ctx_t(ctx)
	if ctx.has("prim"):
		var hits: String = str(a.get("hits", "any" if ANY_HIT.has(str(a["k"])) else "prim"))
		if hits == "prim" and not bool(ctx["prim"]):
			return false
		if hits == "sec" and bool(ctx["prim"]):
			return false
	if a.has("need") and not _need(b, st, str(a["need"]), t, now):
		return false
	if a.has("near") and (t == null or _owner_pos(b).distance_to((t as Node2D).global_position) > float(a["near"])):
		return false
	if a.has("while") and not _while(b, str(a["while"]), str(a.get("of", "")), now):
		return false
	if bool(a.get("charged", false)) and int(b.combo_mem.get("ch%d" % n, 0)) <= 0:
		return false
	if a.has("need_any"):
		var any_ok: bool = false
		for v in (ctx.get("victims", []) as Array):
			if is_instance_valid(v) and _need(b, st, str(a["need_any"]), v as Node, now):
				any_ok = true
				break
		if not any_ok:
			return false
	if a.has("at_nth") and int(ctx.get("nth", 0)) != int(a["at_nth"]):
		return false
	if a.has("min_victims") and (ctx.get("victims", []) as Array).size() < int(a["min_victims"]):
		return false
	if bool(a.get("armed", false)) and not bool(b.combo_mem.get(_armed_key(n), false)):
		return false
	if a.has("every_n"):
		var ck: String = "e%d%s" % [n, slot]
		var cnt: int = int(b.combo_mem.get(ck, 0)) + 1
		if cnt < int(a["every_n"]):
			b.combo_mem[ck] = cnt
			return false
		b.combo_mem[ck] = 0
	if a.has("chance") and randf() >= _p(n, a, "chance", lvl):
		return false
	if a.has("cd"):
		var key: String = ("c%d%s:%d" % [n, slot, t.get_instance_id()]) if bool(a.get("per", false)) and t != null else ("c%d%s" % [n, slot])
		if not st.cd_ready(key, now):
			return false
		st.start_cd(key, now, float(a["cd"]))
	if a.has("max"):
		var wkey: String = "w%d%s" % [n, slot]
		if not st.win_ok(wkey, now, float(a.get("win", 1.0)), int(a["max"])):
			return false
		st.win_note(wkey, now)
	if bool(a.get("armed", false)):
		b.combo_mem[_armed_key(n)] = false
	if bool(a.get("charged", false)):
		b.combo_mem["ch%d" % n] = int(b.combo_mem.get("ch%d" % n, 0)) - 1
	return true


static func _run(b: Node, st: RefCounted, n: int, lvl: int, a: Dictionary, ctx: Dictionary, now: int, slot: String) -> void:
	if not _gate(b, st, n, lvl, a, ctx, now, slot):
		return
	if bool(a.get("all", false)):
		for v in (ctx.get("victims", []) as Array):
			if b.is_enemy(v) and (not a.has("each_need") or _need(b, st, str(a["each_need"]), v as Node, now)):
				var sub: Dictionary = ctx.duplicate()
				sub["t"] = v
				sub["pos"] = (v as Node2D).global_position
				_act(b, st, n, lvl, a, sub, now)
		return
	_act(b, st, n, lvl, a, ctx, now)


static func _amount(b: Node, n: int, lvl: int, a: Dictionary, ctx: Dictionary) -> float:
	if a.has("ap"):
		return b.ap() * _p(n, a, "ap", lvl)
	return float(ctx.get("dmg", b.wdmg())) * _p(n, a, "pct", lvl)


static func _act(b: Node, st: RefCounted, n: int, lvl: int, a: Dictionary, ctx: Dictionary, now: int) -> void:
	_act_one(b, st, n, lvl, a, ctx, now)
	for sub in a.get("then", []):
		if not sub.has("wait"):
			_act_one(b, st, n, lvl, sub, ctx, now)
			continue
		var late: Dictionary = {"pos": Vector2(ctx.get("pos", _owner_pos(b))), "dir": ctx.get("dir", Vector2.ZERO)}
		_later(b, float(sub["wait"]), func(bb: Node) -> void: _act_one(bb, state(bb), n, lvl, sub, late, _now()))


static func _later(b: Node, sec: float, fn: Callable) -> void:
	if not b.is_inside_tree():
		return
	var wr: WeakRef = weakref(b)
	b.get_tree().create_timer(sec, false).timeout.connect(func() -> void:
		var bb: Node = wr.get_ref() as Node
		if bb != null and bb.is_inside_tree() and bb.can_act():
			fn.call(bb))


static func fire_from(b: Node, w: Node, tg: Node2D, pct: float, angle: float = 0.0) -> void:
	if not is_instance_valid(w) or not is_instance_valid(tg) or not b.can_act():
		return
	if str(w.get_meta("shop_key", "")) != "pompali":
		w.fire_enchant_shot(tg, 0.0, pct, angle)
		return
	w.set("_last_shot_damage", 0.0)
	w.fire_enchant_shot(tg, 0.0, pct, angle)
	var wb: Variant = w.get("enchant_behavior")
	var pellets: int = int(wb.n("pellets", 6)) if is_instance_valid(wb) else 6
	var cone: float = PompaliMath.CONE_DEG * (float(wb.f("cone_mult", 1.0)) if is_instance_valid(wb) else 1.0)
	w.fire_pellets(tg, PompaliMath.extra_angles(pellets, cone, PompaliMath.JITTER_DEG).map(func(x: Variant) -> float: return float(x) + angle))


static func _ring(b: Node, n: int, lvl: int, a: Dictionary) -> void:
	var w: Node = other_weapon(b, str(a.get("to", b.weapon_key())))
	if w == null or not w.has_method("fire_enchant_shot") or not b.can_act():
		return
	var reach: float = maxf(160.0, float(w.get("attack_range")) * 1.2 if w.get("attack_range") != null else 220.0)
	var first: Node2D = b.nearest_enemy(_owner_pos(b), reach) as Node2D
	if first == null:
		return
	var count: int = int(_p(n, a, "count", lvl, 8.0))
	var pct: float = _p(n, a, "pct", lvl, 0.5)
	var start: float = (first.global_position - _owner_pos(b)).angle()
	for i in range(count):
		var want: float = start + TAU * float(i) / float(count)
		_later(b, maxf(0.001, float(a.get("gap", RING_GAP)) * float(i)), func(bb: Node) -> void:
			var tg: Node2D = bb.nearest_enemy(_owner_pos(bb), reach) as Node2D
			if tg != null and is_instance_valid(w):
				fire_from(bb, w, tg, pct, angle_difference((tg.global_position - _owner_pos(bb)).angle(), want)))
	_pulse(b)
	note(n, "tetik")


static func icon_look(b: Node, key: String) -> Dictionary:
	var w: Node = other_weapon(b, key)
	if w == null:
		return {}
	if key == "yay":
		var par: Node = w.get_parent()
		var ps: float = absf((par as Node2D).scale.x) if par is Node2D else 1.0
		return {"icon": ARROW_ICON, "icon_scale": WeaponTierArt.PUPPET_ICON_SCALE * ps * float(w.get("ranged_projectile_scale_mult")), "icon_rot": 0.0}
	var ic: Variant = w.get("icon_sprite")
	if not (ic is Sprite2D) or (ic as Sprite2D).texture == null:
		return {}
	var path: String = (ic as Sprite2D).texture.resource_path
	if path == "" or path.contains("::"):
		return {}
	return {"icon": path, "icon_scale": absf((ic as Sprite2D).global_scale.x), "icon_rot": -deg_to_rad(float(w.get("sprite_forward_angle_deg")))}


static func _track(b: Node, st: RefCounted, n: int, lvl: int, a: Dictionary, area: Node2D, amt: float) -> void:
	if area == null:
		return
	var wr: WeakRef = weakref(b)
	area.set_meta("combo_hit", func(e: Node) -> void:
		var bb: Node = wr.get_ref() as Node
		if bb == null:
			return
		note_dmg(bb, n, "hasar", amt)
		if is_instance_valid(e) and e is Node2D:
			_elem(bb, st, n, lvl, a, e, area.global_position if is_instance_valid(area) else (e as Node2D).global_position, _now()))


static func _blades(b: Node, st: RefCounted, n: int, lvl: int, a: Dictionary, ctx: Dictionary, pos: Vector2) -> void:
	if not b.can_act():
		return
	var from: Vector2 = pos if str(a.get("at", "self")) == "t" else _owner_pos(b)
	var dir: Vector2 = Vector2(ctx.get("dir", Vector2.ZERO))
	if dir == Vector2.ZERO:
		dir = _away(b, pos)
	var count: int = int(_p(n, a, "count", lvl, 3.0))
	var spread: float = deg_to_rad(float(a.get("spread_deg", 360.0)))
	var full: bool = spread > TAU - 0.01
	var amt: float = _amount(b, n, lvl, a, ctx)
	var once: Dictionary = {}
	var look: Dictionary = icon_look(b, str(a["icon"])) if a.has("icon") else {}
	for i in range(count):
		var off: float = TAU * float(i) / float(count) if full else (0.0 if count == 1 else lerpf(-0.5, 0.5, float(i) / float(count - 1)) * spread)
		var d: Vector2 = dir.rotated(off)
		var prm: Dictionary = {"dir": d, "speed": float(a.get("speed", 420.0)), "range": _p(n, a, "r", lvl, 150.0), "width": float(a.get("width", 16.0)),
			"damage": amt, "push": 0.0, "color": _col(a, STEEL)}
		if not look.is_empty():
			prm.merge(look)
			prm["icon_rot"] = float(look["icon_rot"]) + d.angle()
		elif a.has("sheet"):
			prm["sheet"] = str(a["sheet"])
			prm["sheet_rot"] = d.angle()
		var ar: Node2D = b.area("blade", from + d * 8.0, prm)
		if ar != null:
			ar.set("_hit_once", once)
			_track(b, st, n, lvl, a, ar, amt)
	note(n, "tetik")


static func _orbit(b: Node, st: RefCounted, n: int, lvl: int, a: Dictionary) -> void:
	if not b.can_act():
		return
	var count: int = int(_p(n, a, "count", lvl, 2.0))
	var amt: float = _amount(b, n, lvl, a, {})
	var look: Dictionary = icon_look(b, str(a.get("icon", "")))
	for i in range(count):
		var prm: Dictionary = {"follow": true, "orbit_radius": float(a.get("orbit_r", 62.0)), "orbit_speed": float(a.get("speed", 5.0)),
			"angle": TAU * float(i) / float(count), "touch": 24.0, "damage": amt, "duration": float(a.get("time", 3.0)), "color": _col(a, STEEL), "icon_spin": 14.0}
		prm.merge(look)
		_track(b, st, n, lvl, a, b.area("orbit_blade", _owner_pos(b), prm), amt)
	note(n, "tetik")


static func _drop(b: Node, n: int, lvl: int, a: Dictionary) -> void:
	if not b.can_act():
		return
	var r: float = _p(n, a, "r", lvl, 50.0)
	var amt: float = _amount(b, n, lvl, a, {})
	var look: Dictionary = icon_look(b, str(a.get("icon", "")))
	var i: int = 0
	for e in _random_list(b, _owner_pos(b), float(a.get("seek", 220.0)), int(_p(n, a, "count", lvl, 2.0)), null):
		var at: Vector2 = (e as Node2D).global_position
		_later(b, 0.001 + 0.1 * float(i), func(bb: Node) -> void:
			var prm: Dictionary = {"dir": Vector2.DOWN, "speed": DROP_SPEED, "range": DROP_HEIGHT, "stop": true, "width": 0.0, "damage": 0.0, "color": LIGHT}
			if not look.is_empty():
				prm.merge(look)
				prm["icon_rot"] = float(look["icon_rot"]) + PI * 0.5
			bb.area("blade", at - Vector2(0.0, DROP_HEIGHT + 12.0), prm)
			_later(bb, DROP_HEIGHT / DROP_SPEED, func(b2: Node) -> void:
				var v: Array = blast(b2, n, at, r, amt, LIGHT, 0.0, str(a.get("sheet", "kb_isik")))
				_elem_all(b2, state(b2), n, lvl, a, v, at, _now())))
		i += 1


static func _bomb(b: Node, st: RefCounted, n: int, lvl: int, a: Dictionary, t: Node, pos: Vector2) -> void:
	if not b.is_enemy(t):
		return
	var key: String = "%d:%d" % [n, t.get_instance_id()]
	if st.bombs.has(key):
		return
	st.bombs[key] = {"id": t.get_instance_id(), "sum": 0.0, "pos": pos}
	b.sprite("execute_mark", EnemyAim.point(t as Node2D), {"z": 9})
	note(n, "tetik")
	var wt: WeakRef = weakref(t)
	var wr: WeakRef = weakref(b)
	b.get_tree().create_timer(float(a.get("time", 1.0)), false).timeout.connect(func() -> void:
		var rec: Dictionary = st.bombs.get(key, {})
		st.bombs.erase(key)
		var bb: Node = wr.get_ref() as Node
		if rec.is_empty() or bb == null or not bb.is_inside_tree() or not bb.can_act():
			return
		var at: Vector2 = Vector2(rec["pos"])
		var tt: Variant = wt.get_ref()
		if is_instance_valid(tt) and tt is Node2D and tt.get("is_dead") != true:
			at = (tt as Node2D).global_position
		var cap: float = bb.ap() * BOMB_CAP_AP * Combos.level_mult(lvl)
		var amt: float = bb.ap() * _p(n, a, "ap", lvl) + minf(cap, float(rec["sum"]) * _p(n, a, "pct", lvl))
		blast(bb, n, at, _ar(n, a, lvl), amt, FIRE, 0.0, str(a.get("sheet", "kb_ates"))))


static func _domino(b: Node, st: RefCounted, n: int, lvl: int, a: Dictionary, t: Node, pos: Vector2) -> void:
	if not b.is_enemy(t):
		return
	note(n, "tetik")
	_domino_hop(b, st, n, lvl, a, t, pos, int(_p(n, a, "count", lvl, 4.0)), {})


static func _domino_hop(b: Node, st: RefCounted, n: int, lvl: int, a: Dictionary, t: Node, pos: Vector2, left: int, seen: Dictionary) -> void:
	if is_instance_valid(t):
		seen[t.get_instance_id()] = true
	var amt: float = _amount(b, n, lvl, a, {})
	var pool: Array = []
	for e in b.enemies_near(pos, _p(n, a, "r", lvl, 120.0)):
		if not seen.has(e.get_instance_id()):
			pool.append(e)
	pool.sort_custom(func(x: Node2D, y: Node2D) -> bool: return x.global_position.distance_squared_to(pos) < y.global_position.distance_squared_to(pos))
	var nx: Node2D = null
	for e in pool:
		if nx == null or pos.distance_to(e.global_position) >= 24.0:
			nx = e
			if pos.distance_to(e.global_position) >= 24.0:
				break
	var dir: Vector2 = _away(b, pos)
	var gap: float = 60.0
	if nx != null and pos.distance_to(nx.global_position) > 1.0:
		dir = (nx.global_position - pos).normalized()
		gap = pos.distance_to(nx.global_position)
	boom(b, pos, 26.0, "kb_toz")
	if b.is_enemy(t):
		if not _tough(t):
			b.el(t, "knock", {"dir": dir, "dist": gap, "quiet": true})
		b.hit(t, amt)
		note_dmg(b, n, "hasar", amt)
		_elem(b, st, n, lvl, a, t, pos, _now())
	if nx == null or left <= 1:
		return
	var wn: WeakRef = weakref(nx)
	var at: Vector2 = nx.global_position
	_later(b, DOMINO_GAP, func(bb: Node) -> void:
		var tt: Variant = wn.get_ref()
		var node: Node = tt as Node if is_instance_valid(tt) and tt.get("is_dead") != true else null
		_domino_hop(bb, st, n, lvl, a, node, (node as Node2D).global_position if node != null else at, left - 1, seen))


static func _pulse(b: Node, palette: String = "spark") -> void:
	b.fx("burst", _owner_pos(b) + Vector2(0.0, -12.0), {"palette": palette, "count": 8, "speed": 55.0, "life": 0.35})


static func _fx_at(b: Node, a: Dictionary, at: Vector2, r: float, default_col: Color) -> void:
	var sheet: String = str(a.get("sheet", ""))
	if sheet == "ice":
		b.sprite(ice_sheet(r), at, {"scale": ICE_SCALE})
	elif sheet == "freeze":
		b.sprite(freeze_sheet(r), at, {"scale": ICE_SCALE})
	else:
		boom(b, at, r, sheet, _col(a, default_col))


static func _elem(b: Node, st: RefCounted, n: int, lvl: int, a: Dictionary, e: Node, center: Vector2, now: int) -> void:
	if not b.is_enemy(e):
		return
	if a.has("burn"):
		burn_or_boost(b, n, lvl, e)
	if a.has("poison") and not b.status(e, "poisoned"):
		var dps: float = b.ap() * POISON_HALF_DPS * Combos.level_mult(lvl)
		b.el(e, "poison", b.elem({"dps": dps, "cap": 1.0, "dur": POISON_DUR, "stacks": 1}))
		note_dot(n, e, dps, POISON_DUR)
	if a.has("bleed"):
		var bd: float = b.ap() * BLEED_HALF_AP * Combos.level_mult(lvl)
		b.dot_add(e, bd, BLEED_DUR, 1)
		note_dot(n, e, bd, BLEED_DUR)
	if a.has("slow"):
		b.el(e, "slow", {"pct": float(a["slow"]), "dur": float(a.get("slow_dur", 1.5)), "chill": true})
	if _tough(e):
		return
	if a.has("stun"):
		b.el(e, "stun", {"dur": float(a["stun"])})
	if a.has("freeze"):
		_freeze(b, e, float(a["freeze"]))
	if a.has("dazzle"):
		_dazzle(b, st, n, e, float(a["dazzle"]), now)
	if a.has("knock") or a.has("pull"):
		var d: Vector2 = (e as Node2D).global_position - center
		var dir: Vector2 = d.normalized() if d.length() > 1.0 else Vector2.from_angle(randf() * TAU)
		if a.has("pull"):
			b.el(e, "knock", {"dir": -dir, "dist": minf(float(a["pull"]), d.length()), "quiet": true})
		else:
			b.el(e, "knock", {"dir": dir, "dist": float(a["knock"]), "quiet": true})


static func _elem_all(b: Node, st: RefCounted, n: int, lvl: int, a: Dictionary, list: Array, center: Vector2, now: int) -> void:
	for e in list:
		_elem(b, st, n, lvl, a, e, center, now)


static func _nova(b: Node, st: RefCounted, n: int, lvl: int, a: Dictionary, ctx: Dictionary, pos: Vector2, now: int) -> void:
	var at: Vector2 = _owner_pos(b) if str(a.get("at", "t")) == "self" else pos
	var r: float = _p(n, a, "r", lvl, 80.0)
	if not ["ice", "freeze"].has(str(a.get("sheet", ""))):
		r = Boom.area_r(r)
	_fx_at(b, a, at, r, FIRE)
	var amt: float = _amount(b, n, lvl, a, ctx) if (a.has("ap") or a.has("pct")) else 0.0
	var vs: Array = b.enemies_near(at, r)
	for e in vs:
		if amt > 0.0:
			b.hit(e, amt)
		_elem(b, st, n, lvl, a, e, at, now)
	note(n, "tetik")
	note_dmg(b, n, "hasar", amt * float(vs.size()))


static func _chain_elem(b: Node, lvl: int, a: Dictionary) -> Dictionary:
	if a.has("burn"):
		return {"kind": "burn", "p": b.elem({"tick": b.ap() * BURN_HALF_AP * Combos.level_mult(lvl), "dur": BURN_DUR, "max_stacks": 1})}
	if a.has("poison"):
		return {"kind": "poison", "p": b.elem({"dps": b.ap() * POISON_HALF_DPS * Combos.level_mult(lvl), "cap": 1.0, "dur": POISON_DUR, "stacks": 1})}
	if a.has("slow"):
		return {"kind": "slow", "p": {"pct": float(a["slow"]), "dur": float(a.get("slow_dur", 1.5)), "chill": true}}
	if a.has("stun"):
		return {"kind": "stun", "p": {"dur": float(a["stun"])}}
	return {}


static func _cascade(b: Node, st: RefCounted, n: int, lvl: int, a: Dictionary, ctx: Dictionary, t: Node, pos: Vector2, now: int) -> void:
	var amt: float = _amount(b, n, lvl, a, ctx)
	var r: float = _p(n, a, "r", lvl, 70.0)
	if str(a.get("fx", "fire")) != "ice":
		r = Boom.area_r(r)
	var cp: Dictionary = {"n": n, "ap": amt, "r": r, "depth": int(a.get("depth", 2)), "decay": float(a.get("decay", CHAIN_DECAY)),
		"fx": str(a.get("fx", "fire")), "dur": _p(n, a, "dur", lvl, 1.5)}
	var ek: Dictionary = _chain_elem(b, lvl, a)
	if not ek.is_empty():
		cp["elem"] = ek
	var marked: Array = []
	if bool(a.get("now", false)):
		var cfx: String = str(cp["fx"])
		if cfx == "ice":
			b.sprite(ice_sheet(r), pos, {"scale": ICE_SCALE})
		else:
			boom(b, pos, r, str({"fire": "kb_ates", "venom": "zehir_sivi", "arc": "kb_mor", "blood": "kb_kan", "volt": "kb_volt"}.get(cfx, "kb_ates")))
		marked = b.enemies_near(pos, r)
		for e in marked:
			b.hit(e, amt)
			_elem(b, st, n, lvl, a, e, pos, now)
		note_dmg(b, n, "hasar", amt * float(marked.size()))
	if b.is_enemy(t) and not marked.has(t):
		marked.append(t)
	for e in marked:
		if b.is_enemy(e):
			b.el(e, "combo_chain", cp)
	note(n, "tetik")


static func _salvo(b: Node, n: int, lvl: int, a: Dictionary, skip: Node = null) -> void:
	var w: Node = other_weapon(b, str(a.get("to", b.weapon_key())))
	if w == null or not w.has_method("fire_enchant_shot") or not b.can_act():
		return
	var reach: float = float(w.get("attack_range")) if w.get("attack_range") != null else 220.0
	var count: int = int(_p(n, a, "count", lvl, 1.0))
	var tgs: Array = _nearest_list(b, _owner_pos(b), maxf(160.0, reach * 1.2), count, [skip] if skip != null else [])
	if tgs.is_empty():
		return
	if str(a.get("to", b.weapon_key())) == "pompali":
		fire_from(b, w, tgs[0] as Node2D, _p(n, a, "pct", lvl, 1.0))
	else:
		for i in range(count):
			w.fire_enchant_shot(tgs[i % tgs.size()] as Node2D, float(a.get("gap", 0.06)) * float(i), _p(n, a, "pct", lvl, 1.0))
	note(n, "tetik")


static func _act_one(b: Node, st: RefCounted, n: int, lvl: int, a: Dictionary, ctx: Dictionary, now: int) -> void:
	var t: Node = _ctx_t(ctx)
	var pos: Vector2 = Vector2(ctx.get("pos", (t as Node2D).global_position if t is Node2D else _owner_pos(b)))
	match str(a["k"]):
		"burn":
			if b.is_enemy(t) and _gap_ok(st, n, t, now):
				half_burn(b, n, lvl, t)
		"poison":
			if b.is_enemy(t) and not b.status(t, "poisoned") and _gap_ok(st, n, t, now):
				half_poison(b, n, lvl, t)
		"bleed":
			if b.is_enemy(t) and _gap_ok(st, n, t, now):
				half_bleed(b, n, lvl, t)
		"slow":
			if b.is_enemy(t) and _gap_ok(st, n, t, now):
				b.el(t, "slow", {"pct": _p(n, a, "pct", lvl), "dur": _p(n, a, "dur", lvl)})
				note(n, "tetik")
		"stun":
			if b.is_enemy(t) and not _tough(t):
				b.el(t, "stun", {"dur": _p(n, a, "dur", lvl)})
				if a.has("sheet"):
					b.sprite(str(a["sheet"]), EnemyAim.point(t as Node2D), {"z": 9})
				note(n, "tetik")
		"zap":
			if b.is_enemy(t):
				var amt: float = _amount(b, n, lvl, a, ctx)
				b.hit(t, amt)
				if str(a.get("fx", "")) == "bolt":
					b.fx("bolt", (t as Node2D).global_position, {"warn": 0.0})
				else:
					b.fx("burst", EnemyAim.point(t as Node2D), {"palette": "spark", "count": 5, "speed": 60.0, "life": 0.25})
				_elem(b, st, n, lvl, a, t, pos, now)
				note(n, "tetik")
				note_dmg(b, n, "hasar", amt)
		"blast":
			var bv: Array = blast(b, n, pos, _ar(n, a, lvl), _amount(b, n, lvl, a, ctx), _col(a, FIRE), _p(n, a, "knock", lvl), str(a.get("sheet", "")))
			_elem_all(b, st, n, lvl, a, bv, pos, now)
		"chain":
			var cv: Array = chain(b, n, t, pos, int(_p(n, a, "count", lvl)), _p(n, a, "r", lvl), _amount(b, n, lvl, a, ctx), _col(a, VOLT))
			_elem_all(b, st, n, lvl, a, cv, pos, now)
		"nova":
			_nova(b, st, n, lvl, a, ctx, pos, now)
		"cascade":
			_cascade(b, st, n, lvl, a, ctx, t, pos, now)
		"salvo":
			_salvo(b, n, lvl, a)
		"ring":
			_ring(b, n, lvl, a)
		"blades":
			_blades(b, st, n, lvl, a, ctx, pos)
		"orbit":
			_orbit(b, st, n, lvl, a)
		"drop":
			_drop(b, n, lvl, a)
		"bomb":
			_bomb(b, st, n, lvl, a, t, pos)
		"domino":
			_domino(b, st, n, lvl, a, t, pos)
		"fireworks":
			_fireworks(b, st, n, lvl, a)
		"charge":
			var chb: Node = other_beh(b, str(a.get("to", b.weapon_key())))
			if chb != null:
				chb.combo_mem["ch%d" % n] = int(_p(n, a, "count", lvl, 3.0))
				_pulse(b, "fire")
				note(n, "tetik")
		"at_end":
			var ec: Dictionary = ctx.duplicate()
			ec["pos"] = Vector2(ctx.get("end", pos))
			ec.erase("t")
			_act_one(b, st, n, lvl, a["do"], ec, now)
		"shards":
			var amt2: float = _amount(b, n, lvl, a, ctx)
			var got: Array = _random_list(b, pos, _p(n, a, "r", lvl), int(_p(n, a, "count", lvl)), t)
			for e in got:
				link(b, pos, (e as Node2D).global_position, _col(a, ICE))
				b.sprite(str(a.get("sheet", "crystal_ice_shard")), (e as Node2D).global_position, {"scale": Vector2.ONE * 0.6, "z": 9})
				b.hit(e, amt2)
				_elem(b, st, n, lvl, a, e, pos, now)
			if not got.is_empty():
				note(n, "tetik")
				note_dmg(b, n, "hasar", amt2 * float(got.size()))
		"behind":
			_behind(b, n, lvl, a, ctx, t, pos)
		"bolt":
			var amt3: float = _amount(b, n, lvl, a, ctx)
			var tg: Array = _random_list(b, pos, _p(n, a, "r", lvl), int(_p(n, a, "count", lvl)), t if bool(a.get("skip_t", true)) else null)
			for e in tg:
				b.fx("bolt", (e as Node2D).global_position, {"warn": 0.0})
				b.hit(e, amt3)
				_elem(b, st, n, lvl, a, e, pos, now)
			if not tg.is_empty():
				note(n, "tetik")
				note_dmg(b, n, "hasar", amt3 * float(tg.size()))
		"slow_area":
			var r: float = _p(n, a, "r", lvl)
			b.sprite(ice_sheet(r), pos, {"scale": ICE_SCALE * clampf(r / 52.0, 0.4, 1.0)})
			for e in b.enemies_near(pos, r):
				b.el(e, "slow", {"pct": _p(n, a, "pct", lvl), "dur": _p(n, a, "dur", lvl), "chill": true})
			note(n, "tetik")
		"push":
			if b.is_enemy(t) and not _tough(t) and _gap_ok(st, n, t, now):
				b.el(t, "knock", {"dir": _away(b, pos), "dist": _p(n, a, "dist", lvl), "quiet": true})
				note(n, "tetik")
		"knock_group":
			var grp: Array = [t] if b.is_enemy(t) else []
			grp.append_array(_nearest_list(b, pos, _p(n, a, "r", lvl), int(_p(n, a, "count", lvl)), grp))
			for e in grp:
				if not _tough(e):
					b.el(e, "knock", {"dir": _away(b, (e as Node2D).global_position), "dist": _p(n, a, "dist", lvl), "quiet": true})
			boom(b, pos, 30.0, "kb_hava")
			note(n, "tetik")
		"fling":
			_fling(b, n, lvl, a, t, pos)
		"pull", "outward":
			var inward: bool = str(a["k"]) == "pull"
			for e in b.enemies_near(pos, _p(n, a, "r", lvl), t):
				if _tough(e):
					continue
				var d: Vector2 = pos - (e as Node2D).global_position
				var dir: Vector2 = d.normalized() if d.length() > 1.0 else Vector2.RIGHT
				b.el(e, "knock", {"dir": dir if inward else -dir, "dist": _p(n, a, "dist", lvl), "quiet": true})
			if inward:
				b.fx("ring", pos, {"radius": _p(n, a, "r", lvl), "color": _col(a, VOLT), "duration": 0.35})
			else:
				boom(b, pos, 46.0, "kb_hava")
			note(n, "tetik")
		"root":
			if b.is_enemy(t) and not _tough(t):
				b.el(t, "root", {"dur": _p(n, a, "dur", lvl)})
				b.sprite("crack_x", EnemyAim.point(t as Node2D), {"z": 9})
				if a.has("ap"):
					var amt4: float = _amount(b, n, lvl, a, ctx)
					b.hit(t, amt4)
					note_dmg(b, n, "hasar", amt4)
				if a.has("amp"):
					b.el(t, "combo_amp", {"what": "poison", "pct": _p(n, a, "amp", lvl), "dur": _p(n, a, "dur", lvl)})
				note(n, "tetik")
		"cross":
			var cut: Array = [t] if b.is_enemy(t) else []
			cut.append_array(_nearest_list(b, pos, _p(n, a, "r", lvl), int(_p(n, a, "count", lvl)), cut))
			var amt5: float = _amount(b, n, lvl, a, ctx)
			for e in cut:
				b.sprite(str(a.get("sheet", "shade_slash")), (e as Node2D).global_position, {"z": 9})
				b.hit(e, amt5)
				_elem(b, st, n, lvl, a, e, pos, now)
			note(n, "tetik")
			note_dmg(b, n, "hasar", amt5 * float(cut.size()))
		"thunder":
			var rr: float = _ar(n, a, lvl)
			b.fx("bolt", pos, {"warn": 0.0})
			boom(b, pos, rr, "kb_volt")
			var amt6: float = _amount(b, n, lvl, a, ctx)
			var hitn: int = 0
			for e in b.enemies_near(pos, rr):
				b.hit(e, amt6)
				hitn += 1
				if not _tough(e):
					b.el(e, "stun", {"dur": _p(n, a, "dur", lvl)})
			note(n, "tetik")
			note_dmg(b, n, "hasar", amt6 * float(hitn))
		"embers":
			var amt7: float = _amount(b, n, lvl, a, ctx)
			var em: Array = _random_list(b, pos, _p(n, a, "r", lvl), int(_p(n, a, "count", lvl)), t)
			b.fx("burst", pos, {"palette": "fire", "count": 10, "speed": 90.0, "life": 0.35})
			for e in em:
				link(b, pos, (e as Node2D).global_position, FIRE)
				boom(b, (e as Node2D).global_position, 24.0, "kb_ates")
				b.hit(e, amt7)
				_elem(b, st, n, lvl, a, e, pos, now)
			note(n, "tetik")
			note_dmg(b, n, "hasar", amt7 * float(em.size()))
		"dazzle":
			var dz: Array = [t] if b.is_enemy(t) else []
			if a.has("count"):
				dz.append_array(_nearest_list(b, pos, _p(n, a, "r", lvl), int(_p(n, a, "count", lvl)), dz))
			for e in dz:
				_dazzle(b, st, n, e, _p(n, a, "dur", lvl), now)
			if not dz.is_empty():
				note(n, "tetik")
		"rune":
			_rune(b, n, lvl, a, t, pos)
		"light":
			var lv: Array = chain(b, n, t, pos, int(_p(n, a, "count", lvl)), _p(n, a, "r", lvl), _amount(b, n, lvl, a, ctx), LIGHT)
			_elem_all(b, st, n, lvl, a, lv, pos, now)
		"fragile":
			if b.is_enemy(t):
				st.mark(t, n, now + int(_p(n, a, "dur", lvl) * 1000.0))
				b.sprite(str(a.get("sheet", "execute_mark")), EnemyAim.point(t as Node2D), {"z": 9})
				note(n, "tetik")
		"vuln":
			if b.is_enemy(t):
				b.el(t, "vuln", {"pct": _p(n, a, "pct", lvl), "dur": _p(n, a, "dur", lvl)})
				b.sprite(str(a.get("sheet", "crack_x")), EnemyAim.point(t as Node2D), {"z": 9})
				note(n, "tetik")
		"shatter":
			_shatter(b, n, lvl, a, t, pos)
		"discord":
			_discord(b, n, lvl, a, ctx, pos)
		"freeze":
			if b.is_enemy(t) and not _tough(t):
				_freeze(b, t, _p(n, a, "dur", lvl))
				if a.has("sheet"):
					b.sprite(str(a["sheet"]), EnemyAim.point(t as Node2D), {"z": 9})
				note(n, "tetik")
		"freeze_area":
			var fr: float = _p(n, a, "r", lvl)
			b.sprite(freeze_sheet(fr), pos, {"scale": ICE_SCALE})
			var fa: Dictionary = a.duplicate()
			fa["freeze"] = _p(n, a, "dur", lvl)
			var fa_amt: float = _amount(b, n, lvl, a, ctx) if a.has("ap") else 0.0
			var fav: Array = b.enemies_near(pos, fr)
			for e in fav:
				if fa_amt > 0.0:
					b.hit(e, fa_amt)
				_elem(b, st, n, lvl, fa, e, pos, now)
			note(n, "tetik")
			note_dmg(b, n, "hasar", fa_amt * float(fav.size()))
		"stun_area":
			var r2: float = _ar(n, a, lvl) if a.has("sheet") else _p(n, a, "r", lvl)
			if a.has("sheet"):
				_fx_at(b, a, pos, r2, ICE)
			else:
				b.sprite(ice_sheet(r2), pos, {"scale": ICE_SCALE})
			var sa_amt: float = _amount(b, n, lvl, a, ctx) if a.has("ap") else 0.0
			var sav: Array = b.enemies_near(pos, r2)
			for e in sav:
				if sa_amt > 0.0:
					b.hit(e, sa_amt)
				if not _tough(e):
					b.el(e, "stun", {"dur": _p(n, a, "dur", lvl)})
			note(n, "tetik")
			note_dmg(b, n, "hasar", sa_amt * float(sav.size()))
		"doom", "mark":
			if b.is_enemy(t):
				b.el(t, "combo_mark", {"n": n, "dur": _p(n, a, "dur", lvl)})
		"tag":
			if b.is_enemy(t):
				st.mark(t, str(a["tag"]), now + int(_p(n, a, "dur", lvl) * 1000.0))
				if a.has("sheet"):
					b.sprite(str(a["sheet"]), EnemyAim.point(t as Node2D), {"z": 9})
		"pop":
			if b.is_enemy(t):
				var what: String = str(a.get("what", "burn"))
				b.el(t, "combo_pop", {"what": what, "pct": _p(n, a, "pct", lvl, 1.0), "splash": int(_p(n, a, "count", lvl)),
					"r": _p(n, a, "r", lvl, 80.0), "splash_pct": float(a.get("splash_pct", 0.5))})
				if what == "burn":
					boom(b, EnemyAim.point(t as Node2D), 30.0, "kb_ates")
				else:
					b.sprite("zehir_sivi", (t as Node2D).global_position)
				note(n, "tetik")
		"amp":
			if b.is_enemy(t):
				b.el(t, "combo_amp", {"what": str(a.get("what", "poison")), "pct": _p(n, a, "pct", lvl), "dur": _p(n, a, "dur", lvl, -1.0),
					"ext": _p(n, a, "ext", lvl)})
				note(n, "tetik")
		"extend":
			if b.is_enemy(t) and b.status(t, "poisoned"):
				b.el(t, "combo_extend", {"sec": _p(n, a, "sec", lvl), "cap": _p(n, a, "cap", lvl, 2.0)})
				note(n, "tetik")
		"spread":
			if b.is_enemy(t):
				b.el(t, "combo_spread", {"count": int(_p(n, a, "count", lvl)), "r": _p(n, a, "r", lvl), "dur_pct": float(a.get("dur_pct", 0.5))})
				note(n, "tetik")
		"spread_from":
			var sp_to: Array = _nearest_list(b, pos, _p(n, a, "r", lvl), int(_p(n, a, "count", lvl)), [])
			for e in sp_to:
				b.fx("poison_leap", pos, {"to": (e as Node2D).global_position, "time": 0.24})
				b.apply_poison_to(e)
			if not sp_to.is_empty():
				note(n, "tetik")
		"execute":
			b.sprite("crystal_ice_shard", pos, {"scale": Vector2.ONE * 0.8, "z": 9})
			for e in b.enemies_near(pos, _p(n, a, "r", lvl)):
				b.el(e, "combo_execute", {"pct": _p(n, a, "pct", lvl)})
			note(n, "tetik")
		"ammo":
			_ammo(b, n, lvl, a)
		"reload_bank":
			var ob: Node = other_beh(b, str(a.get("to", "")))
			if ob != null:
				ob.combo_mem["rbank"] = minf(2.0, float(ob.combo_mem.get("rbank", 0.0)) + _p(n, a, "sec", lvl))
				_apply_reload_bank(ob)
				_pulse(b)
				note(n, "tetik")
		"haste":
			var hb: Node = other_beh(b, str(a.get("to", "")))
			if hb != null:
				var hs: Dictionary = hb.combo_mem.get("hs", {})
				hs[n] = [_p(n, a, "pct", lvl), now + int(_p(n, a, "dur", lvl) * 1000.0)]
				hb.combo_mem["hs"] = hs
				_pulse(b, "fire")
				note(n, "tetik")
		"next":
			var nb: Node = other_beh(b, str(a.get("to", "")))
			if nb != null:
				var key: String = str(a.get("key", "dmg"))
				var nx: Dictionary = nb.combo_mem.get("nx", {})
				var cur: Dictionary = nx.get(key, {})
				var add: float = _p(n, a, "pct", lvl) * (float((ctx.get("victims", []) as Array).size()) if bool(a.get("per_victim", false)) else 1.0)
				var cap: float = _p(n, a, "cap", lvl, 99.0)
				cur[n] = minf(cap, (float(cur.get(n, 0.0)) if bool(a.get("stack", false)) else 0.0) + add)
				nx[key] = cur
				nb.combo_mem["nx"] = nx
				if bool(a.get("show", true)) and not bool(a.get("stack", false)):
					_pulse(b, "fire")
		"counter":
			_counter(b, n, lvl, a, t)
		"shield":
			var sh: float = b.ap() * _p(n, a, "ap", lvl) if a.has("ap") else float(ctx.get("dmg", 0.0)) * _p(n, a, "of", lvl)
			if bool(a.get("per_victim", false)):
				sh = minf(b.ap() * _p(n, a, "cap", lvl, 1.0), sh * float((ctx.get("victims", []) as Array).size()))
			if a.has("bank"):
				var bk: String = "sb%d" % n
				b.combo_mem[bk] = float(b.combo_mem.get(bk, 0.0)) + sh
				var fk: String = "sf%d" % n
				if not st.cd_ready(fk, now):
					return
				st.start_cd(fk, now, float(a["bank"]))
				sh = float(b.combo_mem[bk])
				b.combo_mem[bk] = 0.0
			if sh <= 0.0:
				return
			give_shield(b, n, sh, bool(a.get("low", true)))
			if bool(a.get("show", false)):
				b.fx("burst", _owner_pos(b), {"palette": "spark", "count": 8, "speed": 60.0, "life": 0.4})
			note(n, "tetik")
		"heal":
			give_heal(b, n, _p(n, a, "pct", lvl), bool(a.get("ally", false)))
			b.sprite("heal_orb", _owner_pos(b) + Vector2(0.0, -20.0), {"scale": Vector2.ONE * 0.6, "z": 9})
			note(n, "tetik")
		"invuln":
			var pl: Node = b.owner_player()
			if pl != null and pl.has_method("enchant_invuln") and b.can_act():
				pl.enchant_invuln(_p(n, a, "dur", lvl))
				b.fx("holy", _owner_pos(b), {"radius": 26.0, "color": LIGHT, "duration": _p(n, a, "dur", lvl)})
				note(n, "tetik")
		"shot":
			if int(a.get("count", 1)) > 1:
				_salvo(b, n, lvl, a, t if bool(a.get("second", false)) else null)
			else:
				_shot(b, n, lvl, a, pos, t if bool(a.get("second", false)) else null)
		"ghost":
			var gts: Array = _nearest_list(b, _owner_pos(b), _p(n, a, "seek", lvl, 240.0), int(_p(n, a, "count", lvl, 1.0)), [])
			for g in gts:
				_blade(b, n, lvl, a, ctx, pos, g as Node2D)
		"crescent", "flame_wave":
			_blade(b, n, lvl, a, ctx, pos)
		"rain":
			_rain(b, n, lvl, a, pos)
		"repeat":
			var amt8: float = _amount(b, n, lvl, a, ctx)
			var rv: Array = (ctx.get("victims", []) as Array).filter(func(v: Variant) -> bool: return b.is_enemy(v))
			for e in rv:
				b.sprite("shade_slash", (e as Node2D).global_position, {"z": 9})
				b.hit(e, amt8)
				_elem(b, st, n, lvl, a, e, pos, now)
			if not rv.is_empty():
				note(n, "tetik")
				note_dmg(b, n, "hasar", amt8 * float(rv.size()))
		"line_end", "ghost_end":
			var end: Vector2 = Vector2(ctx.get("end", pos))
			if str(a["k"]) == "line_end":
				blast(b, n, end, _ar(n, a, lvl), _amount(b, n, lvl, a, ctx), FIRE)
			else:
				b.sprite("crystal_arcane", end, {"scale": Vector2.ONE * 0.7, "z": 9})
				var amt9: float = _amount(b, n, lvl, a, ctx)
				var gv: Array = b.enemies_near(end, _p(n, a, "r", lvl))
				for e in gv:
					b.hit(e, amt9)
				note(n, "tetik")
				note_dmg(b, n, "hasar", amt9 * float(gv.size()))
		"blasts":
			var amt10: float = _amount(b, n, lvl, a, ctx)
			for i in range(int(_p(n, a, "count", lvl, 2.0))):
				var off: Vector2 = Vector2.from_angle(randf() * TAU) * float(a.get("spread", 45.0)) * (0.6 + 0.4 * randf())
				var bl: Array = blast(b, n, pos + off, _ar(n, a, lvl), amt10, FIRE, 0.0, str(a.get("sheet", "kb_ates")))
				_elem_all(b, st, n, lvl, a, bl, pos + off, now)
		"cone_blast":
			var dir2: Vector2 = Vector2(ctx.get("dir", _away(b, pos)))
			var at: Vector2 = _owner_pos(b) + dir2 * _ar(n, a, lvl) * 0.8
			var cbv: Array = blast(b, n, at, _ar(n, a, lvl), _amount(b, n, lvl, a, ctx), FIRE, _p(n, a, "knock", lvl), str(a.get("sheet", "")))
			_elem_all(b, st, n, lvl, a, cbv, at, now)
		"thaw":
			if b.is_enemy(t):
				b.el(t, "combo_thaw", {})
		"yin_share":
			_yin_share(b, n, lvl, a, ctx)
		"wave_sure":
			var wb: Node = other_beh(b, str(a.get("to", "")))
			if wb != null:
				wb.combo_mem["wave_sure"] = true


static func _fireworks(b: Node, st: RefCounted, n: int, lvl: int, a: Dictionary) -> void:
	var amt: float = _amount(b, n, lvl, a, {})
	var r: float = _p(n, a, "r", lvl, 45.0)
	var i: int = 0
	for e in _random_list(b, _owner_pos(b), float(a.get("seek", 190.0)), int(_p(n, a, "count", lvl, 4.0)), null):
		var at: Vector2 = (e as Node2D).global_position
		var c: Color = RAINBOW[i % RAINBOW.size()]
		_later(b, 0.001 + 0.09 * float(i), func(bb: Node) -> void:
			bb.fx("leap", _owner_pos(bb), {"to": at, "color": c})
			var v: Array = blast(bb, n, at, r, amt, FIRE, 0.0, "kb_isik" if i % 2 == 0 else "kb_ates")
			_elem_all(bb, state(bb), n, lvl, a, v, at, _now()))
		i += 1


static func _behind(b: Node, n: int, lvl: int, a: Dictionary, ctx: Dictionary, t: Node, pos: Vector2) -> void:
	if not b.is_enemy(t):
		return
	var dir: Vector2 = Vector2(ctx.get("dir", Vector2.ZERO))
	if dir == Vector2.ZERO:
		dir = _away(b, pos)
	var length: float = _p(n, a, "len", lvl, 100.0)
	var got: Array = []
	for e in b.enemies_near(pos + dir * length * 0.5, length * 0.5 + 12.0, t):
		var rel: Vector2 = (e as Node2D).global_position - pos
		var along: float = rel.dot(dir)
		if along <= 4.0 or along > length or absf(rel.cross(dir)) > float(a.get("w", 20.0)):
			continue
		got.append([along, e])
	got.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) < float(y[0]))
	var amt: float = _amount(b, n, lvl, a, ctx)
	var c: Color = _col(a, STEEL)
	var cnt: int = 0
	for rec in got:
		if cnt >= int(_p(n, a, "count", lvl)):
			break
		var e: Node = rec[1]
		cnt += 1
		link(b, pos, (e as Node2D).global_position, RAINBOW[cnt % RAINBOW.size()] if c == LIGHT else c)
		if amt > 0.0:
			b.hit(e, amt)
		_elem(b, state(b), n, lvl, a, e, pos, _now())
		match str(a.get("elem", "")):
			"burn":
				half_burn(b, n, lvl, e)
			"poison":
				if not b.status(e, "poisoned"):
					half_poison(b, n, lvl, e)
	if cnt > 0:
		note(n, "tetik")
		note_dmg(b, n, "hasar", amt * float(cnt))


static func _yin_share(b: Node, n: int, lvl: int, a: Dictionary, ctx: Dictionary) -> void:
	var pl: Node = b.owner_player()
	var rcp: Variant = ctx.get("rcp")
	var amount: float = float(ctx.get("amount", 0.0))
	if pl == null or not pl.is_inside_tree() or amount <= 0.0:
		return
	var pool: Array = [pl]
	pool.append_array(pl.get_tree().get_nodes_in_group("remote_allies"))
	var best: Node = null
	var best_r: float = INF
	for x in pool:
		if not is_instance_valid(x) or x == rcp or not YinyangBook.can_receive(x):
			continue
		var r: float = YinyangBook.shield_ratio(x)
		if r < best_r:
			best_r = r
			best = x
	var give: float = 0.0
	if best != null:
		give = amount * _p(n, a, "pct", lvl)
		YinyangBook.give_shield(pl, best, give)
	elif is_instance_valid(rcp):
		give = amount * _p(n, a, "solo", lvl)
		YinyangBook.give_shield(pl, rcp, give)
	if give > 0.0:
		note(n, "kalkan", give)
		note(n, "tetik")


static func _fling(b: Node, n: int, lvl: int, a: Dictionary, t: Node, pos: Vector2) -> void:
	if not b.is_enemy(t) or _tough(t):
		return
	var dir: Vector2 = _away(b, pos)
	var dist: float = _p(n, a, "dist", lvl)
	b.el(t, "knock", {"dir": dir, "dist": dist, "quiet": true})
	var land: Vector2 = pos + dir * dist
	b.fx("burst", pos, {"palette": "spark", "count": 8, "speed": 80.0, "life": 0.3})
	boom(b, land, float(a.get("land_r", 30.0)), "kb_toz")
	var amt: float = _amount(b, n, lvl, {"ap": a.get("ap", 0.0)}, {}) if a.has("ap") else 0.0
	var struck: int = 0
	for e in b.enemies_near(land, float(a.get("land_r", 30.0)), t):
		b.hit(e, amt)
		_elem(b, state(b), n, lvl, a, e, land, _now())
		struck += 1
		if not _tough(e) and float(a.get("push", 0.0)) > 0.0:
			b.el(e, "knock", {"dir": dir, "dist": _p(n, a, "push", lvl), "quiet": true})
	note(n, "tetik")
	note_dmg(b, n, "hasar", amt * float(struck))


static func _iced(e: Node) -> int:
	if not is_instance_valid(e):
		return 0
	if e.has_method("is_frozen_now") and e.is_frozen_now():
		return 2
	if e.has_method("_frost_chill_active") and e._frost_chill_active():
		return 1
	return 0


static func _discord(b: Node, n: int, lvl: int, a: Dictionary, ctx: Dictionary, pos: Vector2) -> void:
	var base_amt: float = b.ap() * _p(n, a, "ap", lvl)
	var struck: int = 0
	var total: float = 0.0
	var r: float = _p(n, a, "r", lvl, 100.0)
	for e in b.enemies_near(pos, r):
		if not b.is_enemy(e):
			continue
		var iced: int = _iced(e)
		if iced == 0:
			continue
		var amt: float = base_amt * (float(a.get("frozen_mult", 1.6)) if iced == 2 else 1.0)
		b.el(e, "combo_thaw", {})
		b.sprite("crystal_burst", EnemyAim.point(e as Node2D), {"z": 9})
		b.hit(e, amt)
		struck += 1
		total += amt
	if struck > 0:
		boom(b, pos, 50.0, "kb_mor")
		note(n, "tetik")
		note_dmg(b, n, "hasar", total)


static func _shatter(b: Node, n: int, lvl: int, a: Dictionary, t: Node, pos: Vector2) -> void:
	if not b.is_enemy(t):
		return
	b.sprite(ice_sheet(52.0), pos, {"scale": ICE_SCALE})
	var main_amt: float = b.ap() * _p(n, a, "ap", lvl)
	b.hit(t, main_amt)
	if bool(a.get("thaw", false)) and is_instance_valid(t):
		b.el(t, "combo_thaw", {})
	var side_amt: float = b.ap() * _p(n, a, "side_ap", lvl)
	var side: int = 0
	for nx in _nearest_list(b, pos, _p(n, a, "r", lvl), int(_p(n, a, "count", lvl)), [t]):
		link(b, pos, (nx as Node2D).global_position, ICE)
		b.hit(nx, side_amt)
		side += 1
	note(n, "tetik")
	note_dmg(b, n, "hasar", main_amt + side_amt * float(side))


static func _rune(b: Node, n: int, lvl: int, a: Dictionary, t: Node, pos: Vector2) -> void:
	b.sprite("void_rift_open", pos + Vector2(0.0, -7.0), {"scale": RIFT_SCALE})
	note(n, "tetik")
	var tree: SceneTree = b.get_tree()
	if tree == null:
		return
	var wr: WeakRef = weakref(b)
	var wt: WeakRef = weakref(t) if t != null else null
	var r: float = _p(n, a, "r", lvl)
	var amt: float = b.ap() * _p(n, a, "ap", lvl)
	tree.create_timer(_p(n, a, "delay", lvl, 1.5), false).timeout.connect(func() -> void:
		var bb: Node = wr.get_ref() as Node
		if bb == null or not is_instance_valid(bb) or not bb.can_act():
			return
		var at: Vector2 = pos
		var tt: Variant = wt.get_ref() if wt != null else null
		if is_instance_valid(tt) and tt is Node2D and tt.get("is_dead") != true:
			at = (tt as Node2D).global_position
		bb.sprite("void_rift_pop_60" if r >= 52.0 else "void_rift_pop_45", at + Vector2(0.0, -7.0), {"scale": RIFT_SCALE})
		var vs: Array = bb.enemies_near(at, r)
		for e in vs:
			bb.hit(e, amt)
		note_dmg(bb, n, "hasar", amt * float(vs.size())))


static func _ammo(b: Node, n: int, lvl: int, a: Dictionary) -> void:
	var w: Node = other_weapon(b, str(a.get("to", b.weapon_key())))
	if w == null or int(w.get("max_ammo")) <= 0:
		return
	if bool(a.get("full", false)):
		w.call("refill_magazine")
		_pulse(b)
		note(n, "tetik")
		return
	var add: int = int(_p(n, a, "count", lvl))
	var mx: int = int(w.get("max_ammo"))
	if bool(w.get("is_reloading")):
		w.set("_reload_progress", minf(0.999, float(w.get("_reload_progress")) + float(add) / float(mx)))
	else:
		w.set("current_ammo", mini(mx, int(w.get("current_ammo")) + add))
	if add >= 2:
		_pulse(b)
	note(n, "tetik")


static func _apply_reload_bank(ob: Node) -> void:
	var w: Node = ob.get("weapon") as Node
	if w == null or not is_instance_valid(w) or not bool(w.get("is_reloading")):
		return
	var bank: float = float(ob.combo_mem.get("rbank", 0.0))
	if bank <= 0.0:
		return
	var avg: float = maxf(0.05, float(w.call("_effective_fire_wait")))
	var dur: float = maxf(0.05, float(preload("res://scripts/gun_mag_math.gd").reload_time(str(w.get("_mag_key")), avg)) * float(w.get("_reload_scale")) * float(w.call("_reload_cut_mult")))
	w.set("_reload_progress", minf(0.999, float(w.get("_reload_progress")) + bank / dur))
	ob.combo_mem["rbank"] = 0.0


static func _counter(b: Node, n: int, lvl: int, a: Dictionary, t: Node) -> void:
	var ob: Node = other_beh(b, str(a.get("to", "")))
	if ob == null:
		return
	match str(a.get("trait", "")):
		"attacks":
			var every_n: int = maxi(1, int(ob.call("n", str(a.get("every_key", "")), int(a.get("every_def", 4)))))
			var at: int = int(ob.get("attacks"))
			if (at + 1) % every_n != 0:
				ob.set("attacks", at + 1)
		"echo":
			if ob.has_method("roll_pity"):
				var pm: Dictionary = ob.get("_pity_miss")
				pm["echo"] = int(pm.get("echo", 0)) + int(_p(n, a, "count", lvl, 1.0))
		"dazzle":
			if t != null and ob.has_method("advance_dazzle"):
				ob.call("advance_dazzle", t, _p(n, a, "sec", lvl, 0.5))
	note(n, "tetik")


static func _target_for(b: Node, w: Node, skip: Node) -> Node2D:
	var r: float = float(w.get("attack_range")) if w.get("attack_range") != null else 220.0
	return b.nearest_enemy(_owner_pos(b), maxf(120.0, r), [skip] if skip != null else []) as Node2D


static func _shot(b: Node, n: int, lvl: int, a: Dictionary, pos: Vector2, skip: Node = null) -> void:
	var w: Node = other_weapon(b, str(a.get("to", b.weapon_key())))
	if w == null or not w.has_method("fire_enchant_shot") or not b.can_act():
		return
	var tg: Node2D = _target_for(b, w, skip)
	if tg == null:
		return
	w.fire_enchant_shot(tg, float(a.get("delay", 0.0)), _p(n, a, "pct", lvl, 1.0))
	note(n, "tetik")


static func _blade(b: Node, n: int, lvl: int, a: Dictionary, ctx: Dictionary, pos: Vector2, tg: Node2D = null) -> void:
	if not b.can_act():
		return
	var origin: Vector2 = _owner_pos(b)
	var dir: Vector2 = Vector2(ctx.get("dir", Vector2.ZERO))
	var reach: float = _p(n, a, "r", lvl, 80.0)
	var kind: String = str(a["k"])
	if kind == "ghost":
		if tg == null or not is_instance_valid(tg):
			return
		var d: Vector2 = (tg as Node2D).global_position - origin
		dir = d.normalized() if d.length() > 1.0 else Vector2.RIGHT
		reach = d.length() + 16.0
	if dir == Vector2.ZERO:
		dir = _away(b, pos)
	var sheet: String = "spin_slash"
	var col: Color = LIGHT
	match kind:
		"ghost":
			sheet = "shade_slash"
			col = ARC
		"flame_wave":
			sheet = "trail_pop_fire"
			col = FIRE
	var width: float = float(a.get("width", 24.0))
	b.area("blade", origin, {"dir": dir, "speed": float(a.get("speed", 520.0)), "range": reach, "width": width * 0.5 + 6.0,
		"damage": _amount(b, n, lvl, a, ctx), "push": 0.0, "color": col,
		"sheet": sheet, "sheet_rot": dir.angle(), "sheet_scale": Vector2.ONE * float(a.get("sheet_scale", 0.6))})
	note(n, "tetik")


static func _rain(b: Node, n: int, lvl: int, a: Dictionary, pos: Vector2) -> void:
	var amt: float = _amount(b, n, lvl, a, {})
	var spread: float = _p(n, a, "spread", lvl, 40.0)
	var r: float = _p(n, a, "r", lvl, 22.0)
	var total: int = 0
	for i in range(int(_p(n, a, "count", lvl, 3.0))):
		var at: Vector2 = pos + Vector2.from_angle(randf() * TAU) * spread * sqrt(randf())
		b.sprite("ballista", at, {"scale": r / BALLISTA_RX, "offset": Vector2(0.0, -40.0 * r / 70.0), "z": 9})
		var vs: Array = b.enemies_near(at, r)
		for e in vs:
			b.hit(e, amt)
		total += vs.size()
	note(n, "tetik")
	note_dmg(b, n, "hasar", amt * float(total))


static func on_hit(b: Node, t: Node, dmg: float, is_primary: bool, proj: Node2D) -> void:
	if b.combos.is_empty() or not b.is_enemy(t):
		return
	var st: RefCounted = state(b)
	var now: int = _now()
	var wk: String = b.weapon_key()
	var valid_proj: bool = proj != null and is_instance_valid(proj)
	var shot: int = int(proj.get_meta(SHOT_META, 0)) if valid_proj else 0
	var ctx: Dictionary = {"t": t, "pos": (t as Node2D).global_position, "dmg": dmg, "prim": is_primary, "proj": proj}
	if valid_proj and "direction" in proj:
		var pd: Vector2 = Vector2(proj.get("direction"))
		if pd.length() > 0.1:
			ctx["dir"] = pd.normalized()
	if valid_proj:
		proj.set_meta(PIERCE_META, int(proj.get_meta(PIERCE_META, 0)) + 1)
		ctx["nth"] = int(proj.get_meta(PIERCE_META))
		ctx["fan"] = bool(proj.get_meta(FAN_META, false))
	if wk == "lightning_staff":
		if is_primary:
			b.combo_mem["lp"] = weakref(t)
		elif proj == null:
			chain_jump_bonus(b, t, dmg)
	if not st.bombs.is_empty():
		st.bomb_add(t, dmg)
	for c in b.combos:
		var n: int = int(c["n"])
		var lvl: int = int(c["lvl"])
		var sp: Dictionary = Combos.spec(n)
		var i: int = 0
		for h in sp.get("hit", []):
			if str(h["on"]) == wk and is_instance_valid(t) and (not h.has("nth") or int(ctx.get("nth", 1)) <= int(h["nth"])) \
					and (not bool(h.get("fan", false)) or bool(ctx.get("fan", false))):
				_run(b, st, n, lvl, h, ctx, now, "h%d" % i)
			i += 1
		if shot == n and is_primary and valid_proj and is_instance_valid(t):
			proj.remove_meta(SHOT_META)
			_shot_hit(b, st, n, lvl, sp.get("every", {}), t, ctx, now)
		var pair: Dictionary = sp.get("pair", {})
		if not pair.is_empty() and is_instance_valid(t) and b.is_enemy(t):
			_try_pair(b, st, n, lvl, pair, t, str(c["other"]), now, ctx)
	if is_instance_valid(t):
		st.note_hit(t, wk, now)


static func chain_jump_bonus(b: Node, t: Node, dmg: float) -> void:
	if b.combos.is_empty() or not b.is_enemy(t):
		return
	var lp_ref: Variant = b.combo_mem.get("lp")
	var lp: Variant = (lp_ref as WeakRef).get_ref() if lp_ref is WeakRef else null
	var st: RefCounted = state(b)
	var now: int = _now()
	for c in b.combos:
		var n: int = int(c["n"])
		for j in Combos.spec(n).get("jump", []):
			var who: Variant = lp if str(j.get("from", "src")) == "src" else t
			if not is_instance_valid(who) or not _need(b, st, str(j["need"]), who as Node, now):
				continue
			var add: float = dmg * _p(n, j, "pct", int(c["lvl"]))
			b.hit(t, add)
			note_dmg(b, n, "ek_hasar", add)


static func _shot_hit(b: Node, st: RefCounted, n: int, lvl: int, ev: Dictionary, t: Node, ctx: Dictionary, now: int) -> void:
	var pos: Vector2 = (t as Node2D).global_position
	match str(ev.get("k", "")):
		"fireball":
			var victims: Array = blast(b, n, pos, _ar(n, ev, lvl), b.ap() * _p(n, ev, "ap", lvl), FIRE)
			for e in victims:
				if b.is_enemy(e):
					burn_or_boost(b, n, lvl, e)
		"boom":
			blast(b, n, pos, _ar(n, ev, lvl), b.ap() * _p(n, ev, "ap", lvl), FIRE)
		"prism":
			b.sprite("rainbow_dazzle", EnemyAim.point(t as Node2D), {"scale": Vector2.ONE * 0.6, "z": 9})
			chain(b, n, t, pos, int(_p(n, ev, "count", lvl, 3.0)), _p(n, ev, "r", lvl, 140.0), b.ap() * _p(n, ev, "ap", lvl), LIGHT)


static func _try_pair(b: Node, st: RefCounted, n: int, lvl: int, pair: Dictionary, t: Node, other: String, now: int, ctx: Dictionary) -> void:
	var last: int = st.last_hit(t, other)
	if last < 0 or now - last > int(Combos.PAIR_WINDOW * 1000.0):
		return
	if pair.has("need") and not _need(b, st, str(pair["need"]), t, now):
		return
	var key: String = ("p%d:%d" % [n, t.get_instance_id()]) if bool(pair.get("per", true)) else ("p%d" % n)
	if not st.cd_ready(key, now):
		return
	var aoe: bool = bool(pair.get("aoe", false))
	if aoe and not st.crowd_ok(now, Combos.CROWD_PER_SEC):
		return
	st.start_cd(key, now, float(pair.get("cd", 0.0)))
	if aoe:
		st.crowd_note(now)
	var pctx: Dictionary = ctx.duplicate()
	pctx.erase("prim")
	pctx["t"] = t
	pctx["pos"] = (t as Node2D).global_position
	_act(b, st, n, lvl, pair, pctx, now)


static func _take_next(b: Node, key: String) -> Dictionary:
	var nx: Dictionary = b.combo_mem.get("nx", {})
	var cur: Dictionary = nx.get(key, {})
	if cur.is_empty():
		return {}
	nx.erase(key)
	b.combo_mem["nx"] = nx
	return cur


static func peek_next(b: Node, key: String) -> float:
	var s: float = 0.0
	var cur: Dictionary = (b.combo_mem.get("nx", {}) as Dictionary).get(key, {})
	for k in cur:
		s += float(cur[k])
	return s


static func take_next(b: Node, key: String, base: float = 0.0) -> float:
	var cur: Dictionary = _take_next(b, key)
	var s: float = 0.0
	for k in cur:
		s += float(cur[k])
		if base > 0.0:
			note_dmg(b, int(k), "ek_hasar", base * float(cur[k]))
		else:
			note(int(k), "tetik")
	return s


static func modify(b: Node, dmg: float, t: Node2D) -> float:
	if b.combos.is_empty() or not is_instance_valid(t):
		return dmg
	var st: RefCounted = state(b)
	var now: int = _now()
	var wk: String = b.weapon_key()
	var out: float = dmg
	for c in b.combos:
		var n: int = int(c["n"])
		var lvl: int = int(c["lvl"])
		var sp: Dictionary = Combos.spec(n)
		var m: float = 1.0
		for d in sp.get("dmg", []):
			if str(d["on"]) != wk:
				continue
			var ok: bool = false
			match str(d["k"]):
				"near":
					ok = _owner_pos(b).distance_to(t.global_position) <= float(d.get("within", 60.0))
				"far":
					ok = _owner_pos(b).distance_to(t.global_position) >= float(d.get("within", 120.0))
				"still":
					ok = not b.is_moving()
				"flat":
					ok = true
				"need":
					ok = _need(b, st, str(d["need"]), t, now)
			if ok:
				m *= 1.0 + _p(n, d, "pct", lvl)
		var pair: Dictionary = sp.get("pair", {})
		if str(pair.get("k", "")) == "fragile" and st.marked(t, n, now):
			var by: Dictionary = pair.get("by", {})
			if by.is_empty() or by.has(wk):
				m *= 1.0 + (float(by[wk]) * Combos.level_mult(lvl) if by.has(wk) else _p(n, pair, "pct", lvl))
		if m > 1.0:
			note_dmg(b, n, "ek_hasar", out * (m - 1.0))
			out *= m
	var nx: float = take_next(b, "dmg", out)
	if nx > 0.0:
		out *= 1.0 + nx
	return out


static func trait_dmg(b: Node, kind: String, t: Node, amount: float) -> float:
	if b.combos.is_empty() or t == null or not is_instance_valid(t) or amount <= 0.0:
		return amount
	var st: RefCounted = state(b)
	var now: int = _now()
	var wk: String = b.weapon_key()
	var out: float = amount
	for c in b.combos:
		var n: int = int(c["n"])
		for m in Combos.spec(n).get("tm", []):
			if str(m["w"]) == wk and str(m["kind"]) == kind and _need(b, st, str(m["need"]), t, now):
				var add: float = out * _p(n, m, "pct", int(c["lvl"]))
				note_dmg(b, n, "ek_hasar", add)
				out += add
	return out


static func trait_add(b: Node, key: String, t: Node = null) -> float:
	if b.combos.is_empty():
		return 0.0
	var st: RefCounted = state(b)
	var now: int = _now()
	var wk: String = b.weapon_key()
	var s: float = 0.0
	for c in b.combos:
		var n: int = int(c["n"])
		for m in Combos.spec(n).get("add", []):
			if str(m["w"]) != wk or str(m["key"]) != key:
				continue
			if m.has("need") and not _need(b, st, str(m["need"]), t, now):
				continue
			if m.has("while") and not _while(b, str(m["while"]), str(m.get("of", "")), now):
				continue
			s += _p(n, m, "v", int(c["lvl"])) if m.has("v") else _p(n, m, "chance", int(c["lvl"]))
	return s


static func _while(b: Node, cond: String, of: String, now: int) -> bool:
	var w: Node = other_weapon(b, of) if of != "" else b.weapon
	if w == null or not is_instance_valid(w):
		return false
	match cond:
		"reloading":
			return bool(w.get("is_reloading"))
		"firing":
			var ob: Node = other_beh(b, of)
			return ob != null and now - int(ob.combo_mem.get("lf", -100000)) < FIRING_MSEC
		"hot":
			return w.has_method("ramp_at_top") and bool(w.call("ramp_at_top"))
	return false


static func speed(b: Node) -> float:
	var s: float = maxf(0.0, b.f("combo_speed"))
	if b.combos.is_empty():
		return s
	var now: int = _now()
	var hs: Dictionary = b.combo_mem.get("hs", {})
	for k in hs.keys():
		if now < int(hs[k][1]):
			s += float(hs[k][0])
		else:
			hs.erase(k)
	return s + trait_add(b, "speed")


static func flag(b: Node, key: String) -> bool:
	if b.combos.is_empty() or not bool(b.combo_mem.get(key, false)):
		return false
	b.combo_mem[key] = false
	return true


static func configure_projectile(b: Node, proj: Node2D, is_extra: bool) -> void:
	if b.combos.is_empty() or proj == null:
		return
	var wk: String = b.weapon_key()
	if is_extra and wk == "yay":
		proj.set_meta(FAN_META, true)
	for c in b.combos:
		var n: int = int(c["n"])
		var lvl: int = int(c["lvl"])
		var sp: Dictionary = Combos.spec(n)
		for pp in sp.get("pierce", []):
			if str(pp["w"]) == wk and "pierce_count" in proj and randf() < _p(n, pp, "chance", lvl):
				proj.set("pierce_count", int(proj.get("pierce_count")) + int(pp.get("count", 1)))
				if "pierce_damage_percent" in proj:
					proj.set("pierce_damage_percent", maxf(float(proj.get("pierce_damage_percent")), float(pp.get("pct", 1.0))))
				note(n, "tetik")
		if is_extra:
			continue
		var ev: Dictionary = sp.get("every", {})
		if ev.is_empty() or str(ev["on"]) != wk or not bool(b.combo_mem.get(_armed_key(n), false)):
			continue
		match str(ev["k"]):
			"fireball", "boom", "prism":
				b.combo_mem[_armed_key(n)] = false
				proj.set_meta(SHOT_META, n)
				note(n, "tetik")
				return
			"rail":
				b.combo_mem[_armed_key(n)] = false
				proj.set_meta(SHOT_META, n)
				if "pierce_count" in proj:
					proj.set("pierce_count", int(proj.get("pierce_count")) + RAIL_PIERCE)
				if "pierce_damage_percent" in proj:
					proj.set("pierce_damage_percent", _p(n, ev, "pct", lvl))
				note(n, "tetik")
				return
			"split3":
				b.combo_mem[_armed_key(n)] = false
				b.combo_mem["split%d" % n] = true
				if "damage" in proj:
					proj.set("damage", float(proj.get("damage")) * _p(n, ev, "pct", lvl))
				note(n, "tetik")
				return


static func look(b: Node, proj: Node2D, d: Dictionary) -> Dictionary:
	if b.combos.is_empty():
		return d
	var wk: String = b.weapon_key()
	var shot: int = int(proj.get_meta(SHOT_META, 0)) if proj != null and is_instance_valid(proj) else 0
	var out: Dictionary = d
	for c in b.combos:
		var n: int = int(c["n"])
		var sp: Dictionary = Combos.spec(n)
		var lk: Dictionary = sp.get("look", {})
		if lk.has(wk):
			var v: Variant = lk[wk]
			if v is Color:
				out = out.duplicate()
				out["tint"] = (v as Color).lerp(Color.WHITE, 0.35)
			elif not out.has("trail"):
				out = out.duplicate()
				out["trail"] = str(v)
		if shot == n:
			out = out.duplicate()
			match str((sp.get("every", {}) as Dictionary).get("k", "")):
				"fireball":
					out["trail"] = "fire"
					out["tint"] = FIRE.lerp(Color.WHITE, 0.4)
				"boom":
					out["trail"] = "missile"
					out["tint"] = FIRE.lerp(Color.WHITE, 0.5)
				"prism":
					out["tint"] = LIGHT
				"rail":
					out["pierce"] = int(out.get("pierce", 0)) + RAIL_PIERCE
					out["tint"] = VOLT.lerp(Color.WHITE, 0.3)
	return out


static func after_fire(b: Node, target: Node2D, is_extra: bool) -> void:
	if b.combos.is_empty() or is_extra or not is_instance_valid(target):
		return
	var wk: String = b.weapon_key()
	var now: int = _now()
	b.combo_mem["lf"] = now
	for c in b.combos:
		var n: int = int(c["n"])
		var lvl: int = int(c["lvl"])
		var ev: Dictionary = Combos.spec(n).get("every", {})
		if ev.is_empty() or str(ev["on"]) != wk:
			continue
		match str(ev["k"]):
			"double":
				if not bool(b.combo_mem.get(_armed_key(n), false)):
					continue
				b.combo_mem[_armed_key(n)] = false
				if is_instance_valid(b.weapon) and b.weapon.has_method("fire_enchant_shot"):
					b.weapon.fire_enchant_shot(target, DOUBLE_DELAY, _p(n, ev, "pct", lvl))
					note(n, "tetik")
			"split3":
				if not bool(b.combo_mem.get("split%d" % n, false)):
					continue
				b.combo_mem["split%d" % n] = false
				if is_instance_valid(b.weapon) and b.weapon.has_method("fire_enchant_shot"):
					for k in range(1, int(ev.get("side", 1)) + 1):
						for side in [-1.0, 1.0]:
							b.weapon.fire_enchant_shot(target, 0.0, _p(n, ev, "pct", lvl), deg_to_rad(12.0 * side * float(k)))
	emit(b, "fire", {"t": target, "pos": target.global_position})


static func process(b: Node, delta: float) -> void:
	if b.combos.is_empty():
		return
	var wk: String = b.weapon_key()
	var mem: Dictionary = b.combo_mem
	for c in b.combos:
		var n: int = int(c["n"])
		var lvl: int = int(c["lvl"])
		var sp: Dictionary = Combos.spec(n)
		if (sp.has("stats") or sp.has("add") or sp.has("pierce") or sp.has("hurt")) and wk < str(c["other"]):
			var sk: String = "s%d" % n
			mem[sk] = float(mem.get(sk, 0.0)) + delta
			if float(mem[sk]) >= 1.0:
				mem[sk] = float(mem[sk]) - 1.0
				note(n, "sure", 1.0)
		var ev: Dictionary = sp.get("every", {})
		if ev.is_empty() or str(ev["on"]) != wk or bool(mem.get(_armed_key(n), false)) or not ev.has("sec"):
			continue
		var tk: String = "t%d" % n
		var tv: float = minf(float(ev["sec"]), float(mem.get(tk, 0.0)) + delta)
		mem[tk] = tv
		if tv < float(ev["sec"]):
			continue
		match str(ev["k"]):
			"act":
				if not b.can_act() or b.nearest_enemy(_owner_pos(b), float(ev.get("seek", 260.0))) == null:
					continue
				mem[tk] = 0.0
				_act(b, state(b), n, lvl, ev["do"], {"pos": _owner_pos(b), "t": b.nearest_enemy(_owner_pos(b), float(ev.get("seek", 260.0)))}, _now())
			"shield", "heal", "invuln":
				if not b.can_act():
					continue
				mem[tk] = 0.0
				match str(ev["k"]):
					"shield":
						_shield(b, n, lvl, ev)
					"heal":
						give_heal(b, n, _p(n, ev, "pct", lvl), true)
						b.sprite("heal_orb", _owner_pos(b) + Vector2(0.0, -20.0), {"scale": Vector2.ONE * 0.6, "z": 9})
						note(n, "tetik")
					"invuln":
						_act(b, state(b), n, lvl, {"k": "invuln", "dur": ev.get("dur", 1.0)}, {}, _now())
				if ev.has("nova"):
					_act(b, state(b), n, lvl, ev["nova"], {"pos": _owner_pos(b)}, _now())
			_:
				mem[tk] = 0.0
				mem[_armed_key(n)] = true


static func _shield(b: Node, n: int, lvl: int, ev: Dictionary) -> void:
	var pl: Node = b.owner_player()
	if pl == null or not pl.has_method("heal_shield"):
		return
	pl.heal_shield(b.ap() * _p(n, ev, "ap", lvl), true, true, StringName(src(n)))
	if pl is Node2D:
		b.fx("burst", (pl as Node2D).global_position, {"palette": "spark", "count": 10, "speed": 70.0, "life": 0.45})
	note(n, "tetik")


static func emit(b: Node, event: String, ctx: Dictionary) -> void:
	if b.combos.is_empty():
		return
	var wk: String = b.weapon_key()
	var st: RefCounted = state(b)
	var now: int = _now()
	if event == "dazzle" and _ctx_t(ctx) != null:
		st.mark(_ctx_t(ctx), "dz", now + int(float(ctx.get("dur", 1.5)) * 1000.0))
	if event == "reload" and bool(ctx.get("on", false)):
		_apply_reload_bank(b)
	for c in b.combos:
		var n: int = int(c["n"])
		var lvl: int = int(c["lvl"])
		var i: int = 0
		for a in Combos.spec(n).get("ev", []):
			if str(a["w"]) == wk and str(a["e"]) == event:
				if not a.has("on_state") or bool(ctx.get("on", false)) == bool(a["on_state"]):
					_run(b, st, n, lvl, a, ctx, now, "v%d" % i)
			i += 1
	if event == "swing" or event == "bash" or event == "thrust":
		take_next(b, "aoe")


static func owner_damaged(b: Node, amount: float, source: Node) -> float:
	if b.combos.is_empty() or amount <= 0.0:
		return amount
	var wk: String = b.weapon_key()
	var st: RefCounted = state(b)
	var now: int = _now()
	var out: float = amount
	var src_ok: bool = is_instance_valid(source) and source is Node2D and b.is_enemy(source)
	var dist: float = _owner_pos(b).distance_to((source as Node2D).global_position) if src_ok else INF
	for c in b.combos:
		var n: int = int(c["n"])
		var lvl: int = int(c["lvl"])
		var i: int = 0
		for h in Combos.spec(n).get("hurt", []):
			i += 1
			if str(h["w"]) != wk:
				continue
			match str(h["k"]):
				"guard":
					if h.has("while") and not _while(b, str(h["while"]), str(h.get("of", "")), now):
						continue
					var cut: float = out * _p(n, h, "pct", lvl)
					out -= cut
					note(n, "engel", cut)
				"touch":
					if src_ok and dist <= MELEE_TOUCH:
						_run(b, st, n, lvl, h["do"], {"t": source, "pos": (source as Node2D).global_position}, now, "u%d" % i)
				"reflect":
					if src_ok and dist > MELEE_TOUCH and randf() < _p(n, h, "chance", lvl):
						b.fx("chain", _owner_pos(b), {"to": (source as Node2D).global_position, "color": LIGHT})
						b.hit(source, out)
						note(n, "engel", out)
						note_dmg(b, n, "hasar", out)
						out = 0.0
	return out


static func on_event(b: Node, event: String, data: Dictionary) -> void:
	if b.combos.is_empty():
		return
	if event != "combo_death":
		emit(b, event, data)
		return
	var ns: Array = data.get("ns", [])
	var pos: Vector2 = Vector2(data.get("pos", Vector2.ZERO))
	var wk: String = b.weapon_key()
	var st: RefCounted = state(b)
	var now: int = _now()
	for c in b.combos:
		var n: int = int(c["n"])
		if not ns.has(n):
			continue
		var lvl: int = int(c["lvl"])
		var dv: Variant = Combos.spec(n).get("death", [])
		var list: Array = [dv] if dv is Dictionary else dv
		var i: int = 0
		for dth: Dictionary in list:
			i += 1
			if dth.is_empty() or str(dth["on"]) != wk:
				continue
			if not _gate(b, st, n, lvl, dth, {"pos": pos}, now, "d%d" % i):
				continue
			match str(dth["k"]):
				"chain":
					chain(b, n, null, pos, int(_p(n, dth, "count", lvl)), _p(n, dth, "r", lvl), b.ap() * _p(n, dth, "ap", lvl))
				"arrow":
					var ats: Array = _nearest_list(b, pos, _p(n, dth, "r", lvl), int(_p(n, dth, "count", lvl, 1.0)), [])
					if not ats.is_empty() and b.can_act() and is_instance_valid(b.weapon) and b.weapon.has_method("fire_enchant_shot"):
						var ai: int = 0
						for tg in ats:
							b.weapon.fire_enchant_shot(tg as Node2D, 0.05 * float(ai), _p(n, dth, "pct", lvl))
							ai += 1
						note(n, "tetik")
				_:
					_act(b, st, n, lvl, dth, {"pos": pos}, now)
