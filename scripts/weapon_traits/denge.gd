extends "res://scripts/enchant_behavior.gd"


const YinYang := preload("res://scripts/yinyang_book.gd")
const Belt := preload("res://scripts/yildiz_kusagi_fx.gd")
const HIT_TICK := 0.05
const TOUCH := 17.0
const SPARK_HITS := 6

var _hits: int = 0
var _clock: float = 0.0
var _tick: float = 0.0
var _fade: float = 0.0
var _touched: Dictionary = {}


func projectile_extra(proj: Node2D, target: Node2D, _is_extra: bool) -> void:
	if proj == null or not proj.has_method("yy_setup"):
		return
	proj.call("yy_setup", target, YinYang.pick_recipient(owner_player(), YinYang.recipient_range(weapon)))
	if is_instance_valid(target):
		proj.set_meta("home_net_id", int(target.get_meta("network_enemy_id", 0)))


func look_extra(proj: Node2D, d: Dictionary) -> Dictionary:
	d.erase("tint")
	if proj != null and "yy_rcp_peer" in proj:
		var props: Dictionary = (d.get("props", {}) as Dictionary).duplicate()
		props["yy_rcp_peer"] = int(proj.get("yy_rcp_peer"))
		d["props"] = props
	return d


func on_yinyang_hit(body: Node) -> void:
	if f("km_pct") > 0.0:
		el(body, "weaken", {"pct": f("km_pct"), "dur": f("km_dur", 2.0)})
	_hits += 1


func on_overflow() -> void:
	if not flag("belt"):
		return
	var pl: Node = owner_player()
	if pl == null or pl.get("is_dead") == true or pl.get("is_downed") == true:
		return
	var belt: Node2D = Belt.ensure(pl)
	belt.claim(self)
	belt.set_stars(belt.stars + 1)


func _shield_full(pl: Node) -> bool:
	return not YinYang.can_receive(pl) or YinYang.shield_ratio(pl) >= YinYang.FULL_RATIO


func process_extra(delta: float) -> void:
	_clock += delta
	if not flag("belt"):
		return
	var pl: Node = owner_player()
	var belt: Node2D = Belt.on(pl)
	if belt == null or not belt.claim(self):
		return
	if pl.get("is_dead") == true or pl.get("is_downed") == true:
		belt.set_stars(0)
		return
	if _shield_full(pl):
		_fade = 0.0
	else:
		_fade += delta
		if _fade >= f("belt_fade", 3.0):
			_fade = 0.0
			belt.set_stars(belt.stars - 1)
	_tick += delta
	if _tick < HIT_TICK:
		return
	_tick = 0.0
	if belt.stars > 0 and can_act():
		_belt_hits(belt)


func _belt_hits(belt: Node2D) -> void:
	var at: Vector2 = belt.center()
	var stars: Array[Vector2] = []
	var slots: Array[int] = []
	for i in Belt.MAX_STARS:
		if belt.star_ready(i):
			stars.append(at + belt.star_offset(i))
			slots.append(i)
	if stars.is_empty():
		return
	if _touched.size() > 200:
		for id in _touched.keys():
			if _clock >= float(_touched[id]):
				_touched.erase(id)
	var shown: int = 0
	for e in enemies_near(at, Belt.RADIUS + TOUCH):
		var id: int = e.get_instance_id()
		if _clock < float(_touched.get(id, 0.0)):
			continue
		var pos: Vector2 = (e as Node2D).global_position
		for k in stars.size():
			if pos.distance_squared_to(stars[k]) > TOUCH * TOUCH:
				continue
			_touched[id] = _clock + f("belt_gap", 0.6)
			belt.flash(slots[k], pos, 4 if shown < SPARK_HITS else 0)
			shown += 1
			hit(e, ap() * f("belt_ap", 0.45))
			break
