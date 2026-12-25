extends Node

## Toplayıcı ruhanisi (madde 625, scripts/toplayici.gd): yalnız XP kristali, çekilende XP bonusu yok.

const S := preload("res://scripts/spiritual_skills.gd")
const T := preload("res://scripts/toplayici.gd")
const DropMerge := preload("res://scripts/drop_merge.gd")
const MetaProgress := preload("res://scripts/meta_progress.gd")
const XpOrbScene: PackedScene = preload("res://scenes/xp_orb.tscn")

var _orbs: Array[Node] = []


class FakeCollector extends Node2D:
	var exp_gain_percent: float = 0.5


func _orb(pos: Vector2, value: float = 5.0) -> Node2D:
	var o: Node2D = XpOrbScene.instantiate() as Node2D
	o.set("xp_value", value)
	o.global_position = pos
	add_child(o)
	_orbs.append(o)
	return o


func _cleanup() -> void:
	for o in _orbs:
		if is_instance_valid(o):
			o.free()
	_orbs.clear()


func test_definition_is_passive_and_numbers_match() -> void:
	assert(S.is_valid(S.TOPLAYICI) and S.ORDER.has(S.TOPLAYICI), "Toplayıcı tanımlı ve seçim listesinde")
	assert(S.is_active_skill(S.TOPLAYICI), "Toplayıcı F ile aktif (2026-11-15)")
	assert(ResourceLoader.exists(str(S.get_def(S.TOPLAYICI).get("icon", ""))), "ikon dosyası var")
	assert(is_equal_approx(S.TOPLAYICI_XP_RANGE_BONUS, 0.40), "menzil +%40")
	assert(S.TOPLAYICI_PULL_INTERVAL == 60.0, "aralık 60 sn")
	assert(int(MetaProgress.COSTS[MetaProgress.SPIRIT].get("toplayici", 0)) > 0, "Ruh Mağazası fiyatı (kilitli)")


func test_pulled_orb_ignores_collector_xp_bonus() -> void:
	var o: Node2D = _orb(Vector2(50, 0))
	var c := FakeCollector.new()
	add_child(c)
	assert(float(o.call("gain_mult_for", c)) > 1.0, "normal toplamada XP bonusu işler")
	T.apply([o], -1)
	assert(is_equal_approx(float(o.call("gain_mult_for", c)), 1.0), "çekilen kristalde XP bonusu işlemez")
	c.free()
	_cleanup()


func test_pick_takes_every_free_orb() -> void:
	var near: Node2D = _orb(Vector2(120, 0))
	var far: Node2D = _orb(Vector2(90000, 0))
	var claimed: Node2D = _orb(Vector2(60, 30))
	claimed.set_meta("claimed", true)
	var magnet: Node2D = _orb(Vector2(-60, 0))
	magnet.call("attract_to_player", 7)
	var picked: Array = T.pick(get_tree(), Vector2.ZERO)
	assert(picked.size() == 2 and picked.has(near) and picked.has(far), "haritadaki boştaki TÜM kristaller (görüş sınırı yok): %s" % [picked])
	assert(not picked.has(claimed) and not picked.has(magnet))
	T.apply(picked, -1)
	assert(near.get("is_magnetized") == true and near.has_meta(T.PULLED_META), "çekilen kristal yola çıkar")
	assert(magnet.get("magnet_target_peer_id") == 7, "başkasının mıknatısı etkilenmez")
	_cleanup()
