extends Node


const KarFirtinasi := preload("res://scripts/kar_firtinasi.gd")
const HEAT_GROUP := "isi_kaynagi"

const FREEZE_AT := 120.0
const FREEZE_FULL := 30.0
const MAX_COLD := FREEZE_AT + FREEZE_FULL
const WARM_TIME := 4.0
const WARM_RATE := FREEZE_AT / WARM_TIME
const CHILL_SLOW := 0.10
const FREEZE_SLOW := 0.30
const SLOW_STEP := 0.01
const TINT_FROM := 30.0
const TINT_CHILL := Color(0.80, 0.90, 1.0)
const TINT_FREEZE := Color(0.62, 0.80, 1.0)
const BADGE_FROM := 1.0

var _sources: Array = []


func _ready() -> void:
	name = "KisSoguk"
	process_mode = Node.PROCESS_MODE_PAUSABLE


func _process(delta: float) -> void:
	if _sources.is_empty():
		_sources = collect_sources(get_tree())
		if _sources.is_empty():
			return
	for p in get_tree().get_nodes_in_group("player"):
		if not (p is Node2D) or not p.has_method("set_kis_cold"):
			continue
		var c: float = float(p.get("kis_cold"))
		if bool(p.get("is_dead")) or bool(p.get("is_downed")):
			c = 0.0
		else:
			c = step(c, delta, is_sheltered(p) or is_warm_at((p as Node2D).global_position, _sources), KarFirtinasi.cold_loss_mult(float(p.get("kar_firtinasi") if p.get("kar_firtinasi") != null else 0.0)))
		p.call("set_kis_cold", c)


static func collect_sources(tree: SceneTree) -> Array:
	var out: Array = []
	for n in tree.get_nodes_in_group(HEAT_GROUP):
		if n is Node2D:
			var r: float = float((n as Node).get_meta("yaricap", 0.0))
			if r > 0.0:
				out.append([(n as Node2D).global_position, r * r])
	return out


static func is_warm_at(pos: Vector2, sources: Array) -> bool:
	for s: Array in sources:
		if pos.distance_squared_to(s[0]) <= float(s[1]):
			return true
	return false


static func is_sheltered(p: Node) -> bool:
	return bool(p.get("is_indoors")) or str(p.get("in_dungeon")) != "" or bool(p.get("is_in_merchant_zone"))


static func step(cold: float, delta: float, warm: bool, loss_mult: float = 1.0) -> float:
	if warm:
		return maxf(0.0, minf(cold, MAX_COLD) - WARM_RATE * delta)
	return minf(MAX_COLD, cold + delta * loss_mult)


static func freeze_k(cold: float) -> float:
	return clampf((cold - FREEZE_AT) / FREEZE_FULL, 0.0, 1.0)


static func is_freezing(cold: float) -> bool:
	return cold >= FREEZE_AT


static func warmth_ratio(cold: float) -> float:
	return 1.0 - clampf(cold / FREEZE_AT, 0.0, 1.0)


static func move_mult(cold: float) -> float:
	var slow: float
	if cold < FREEZE_AT:
		slow = CHILL_SLOW * clampf(cold / FREEZE_AT, 0.0, 1.0)
	else:
		slow = lerpf(CHILL_SLOW, FREEZE_SLOW, freeze_k(cold))
	return 1.0 - snappedf(slow, SLOW_STEP)


static func tint(cold: float) -> Color:
	if cold < FREEZE_AT:
		return Color.WHITE.lerp(TINT_CHILL, clampf((cold - TINT_FROM) / (FREEZE_AT - TINT_FROM), 0.0, 1.0))
	return TINT_CHILL.lerp(TINT_FREEZE, freeze_k(cold))


static func apply_tint(host: Node, anim: CanvasItem, cold: float) -> void:
	if anim == null or not is_instance_valid(anim) or host.get_node_or_null("BuyucuLevitate") != null:
		return
	var t: Color = tint(cold)
	var m: Color = anim.self_modulate
	if m.r != t.r or m.g != t.g or m.b != t.b:
		anim.self_modulate = Color(t.r, t.g, t.b, m.a)


static func apply_bar(bar: Node, cold: float) -> void:
	if bar != null and is_instance_valid(bar) and bar.has_method("set_warmth"):
		bar.call("set_warmth", warmth_ratio(cold), is_freezing(cold), cold > 0.0)


static func net_value(cold: float) -> int:
	return int(round(cold))


static func status_entry(cold: float) -> Dictionary:
	if cold < BADGE_FROM:
		return {}
	if cold < FREEZE_AT:
		return {"id": "kis_cold", "kind": "cold", "is_buff": false, "stacks": 0, "remaining": FREEZE_AT - cold, "duration": FREEZE_AT}
	return {"id": "kis_cold", "kind": "freeze", "is_buff": false, "stacks": 0, "remaining": -1.0, "duration": -1.0}
