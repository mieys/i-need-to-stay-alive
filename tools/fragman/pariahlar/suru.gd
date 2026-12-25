extends Node2D

const BASLANGIC := [Vector2(70, -16), Vector2(78, 24), Vector2(98, 2), Vector2(106, -38), Vector2(104, 42), Vector2(84, -58), Vector2(74, 58), Vector2(118, 18)]
const YENI := [Vector2(60, -128), Vector2(84, 106), Vector2(104, -128), Vector2(40, 106), Vector2(-136, 24), Vector2(112, 106), Vector2(24, -128)]
const YENI_SN := 0.7
const HIZ := 0.6
const HALKA := 46.0

var merkez: Vector2 = Vector2.ZERO
var turler: Array = []
var can: float = 3.0
var hedef_sayi: int = 7
var oyuncu: Node2D = null
var acik: bool = true

var _canli: Array = []
var _t: float = 0.0
var _yeni_i: int = 0
var _tur_i: int = 0


func basla() -> void:
	for i in hedef_sayi:
		_dogur(merkez + BASLANGIC[i % BASLANGIC.size()])


func _physics_process(delta: float) -> void:
	for k in range(_canli.size() - 1, -1, -1):
		var e: Variant = _canli[k]
		if not is_instance_valid(e) or bool((e as Node).get("is_dead")):
			_canli.remove_at(k)
			continue
		if is_instance_valid(oyuncu):
			var yakin: bool = (e as Node2D).global_position.distance_to(oyuncu.global_position) < HALKA
			(e as Node).set("speed", 0.0 if yakin else float((e as Node).get_meta(&"hiz")))
	if not acik or _canli.is_empty() and _tur_i == 0:
		return
	_t += delta
	if _t >= YENI_SN and _canli.size() < hedef_sayi:
		_t = 0.0
		_dogur(merkez + YENI[_yeni_i % YENI.size()])
		_yeni_i += 1


func _dogur(at: Vector2) -> void:
	var spawner: Node = get_tree().get_first_node_in_group("enemy_spawner")
	if spawner == null or bool(GameManager.is_position_blocked_by_walls(at)):
		return
	var e: Node2D = spawner.call("spawn_one", str(turler[_tur_i % turler.size()]), at, 1) as Node2D
	_tur_i += 1
	if e == null:
		return
	var mh: float = float(e.get("max_health")) * can
	e.set("max_health", mh)
	e.set("health", mh)
	e.set_meta(&"hiz", float(e.get("speed")) * HIZ)
	e.set("speed", float(e.get_meta(&"hiz")))
	e.set("_abilities", null)
	e.set("_abilities_checked", true)
	e.set_meta(&"pariah", true)
	_canli.append(e)


func live() -> Array:
	return _canli.filter(func(e: Variant) -> bool: return is_instance_valid(e) and not bool((e as Node).get("is_dead")))


func nearest(pos: Vector2) -> Node2D:
	var best: Node2D = null
	var bd: float = INF
	for e: Node2D in live():
		var d: float = e.global_position.distance_to(pos)
		if d < bd:
			bd = d
			best = e
	return best


func nearest_dist(pos: Vector2) -> float:
	var e: Node2D = nearest(pos)
	return e.global_position.distance_to(pos) if e != null else INF


func set_scene(_w: Dictionary, _hp: float) -> void:
	pass
