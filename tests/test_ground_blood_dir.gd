extends Node

## Yönlü kan (madde 905, scripts/ground_blood.gd): darbenin yönü biliniyorsa kan darbenin TERSİNE (aynı yönde) uzağa
## fışkırır, her isabette rastgele A Geniş Yelpaze ya da B Uzun Fışkırma; yönsüzde eski her yöne saçılma; leke 25 sn kalır.
## fx_blood_splatter hit_dir'i (props, MP'de de gider) gövde kanını çıkış tarafına koyar ve yere geçirir.

const GroundBlood := preload("res://scripts/ground_blood.gd")
const SplatterScene: PackedScene = preload("res://scenes/fx_blood_splatter.tscn")

var _spawned: Array[Node] = []


func _cleanup() -> void:
	for n in GroundBlood._alive.duplicate():
		if is_instance_valid(n):
			n.free()
	GroundBlood._alive.clear()
	for n: Node in _spawned:
		if is_instance_valid(n):
			n.free()
	_spawned.clear()


func _make(dir: Vector2, pwr: float = 1.0) -> Node2D:
	var node: Node2D = GroundBlood.new()
	add_child(node)
	_spawned.append(node)
	node.call("_setup", Vector2(0, -13), dir, pwr)
	return node


## Madde 906: kan miktarı ve boyu hasarın büyüklüğüne göre.
func test_power_from_damage() -> void:
	assert(is_equal_approx(GroundBlood.power_of(25.0, 100.0), 1.0))
	assert(is_equal_approx(GroundBlood.power_of(80.0, 100.0), 1.0))
	assert(is_equal_approx(GroundBlood.power_of(5.0, 100.0), 0.2))
	assert(GroundBlood.power_of(0.0, 100.0) == 0.0)
	assert(GroundBlood.power_of(5.0, 0.0) <= 1.0) ## azami can 0: bölme hatası yok


func _stats(dir: Vector2, pwr: float, runs: int) -> Vector3:
	## x = ortalama damla sayısı, y = en uzak damla, z = toplam leke pikseli ortalaması
	var drops := 0.0
	var far := 0.0
	var px := 0.0
	for i in runs:
		var node := _make(dir, pwr)
		var t := _fly_targets(node)
		drops += t.size()
		for to: Vector2 in t:
			far = maxf(far, to.length())
		for dr: Dictionary in node.get("_drops"):
			px += (dr["pix"] as Array).size()
	return Vector3(drops / runs, far, px / runs)


func test_small_hit_little_blood_big_hit_more() -> void:
	for dir: Vector2 in [Vector2(1, 0), Vector2.ZERO]:
		var lo := _stats(dir, 0.05, 30)
		var mid := _stats(dir, 0.5, 30)
		var hi := _stats(dir, 1.0, 30)
		assert(lo.x < mid.x and mid.x < hi.x, "damla sayısı hasarla artmalı %s %s %s" % [lo, mid, hi])
		assert(lo.y < mid.y and mid.y < hi.y, "uzaklık hasarla artmalı %s %s %s" % [lo, mid, hi])
		assert(lo.z * 2.5 < hi.z, "leke boyu hasarla büyümeli %s %s" % [lo, hi])
		if dir != Vector2.ZERO:
			assert(lo.x <= 6.0 and lo.y < 22.0, "ufak isabette az ve yakın kan: %s" % lo)
	_cleanup()


func test_splatter_sprite_scales_with_power() -> void:
	var host := Node2D.new()
	add_child(host)
	_spawned.append(host)
	var small := SplatterScene.instantiate()
	small.set("hit_power", 0.0)
	host.add_child(small)
	var big := SplatterScene.instantiate()
	big.set("hit_power", 1.0)
	host.add_child(big)
	assert((small as Node2D).scale.x * 2.0 < (big as Node2D).scale.x)
	_cleanup()


func _fly_targets(node: Node2D) -> Array:
	var out: Array = []
	for dr: Dictionary in node.get("_drops"):
		if dr["fly"]:
			out.append(dr["to"])
	return out


func test_dir_from_source() -> void:
	var src := Node2D.new()
	add_child(src)
	src.global_position = Vector2(10, 50)
	assert(GroundBlood.dir_from(Vector2(110, 50), src).is_equal_approx(Vector2(1, 0)))
	assert(GroundBlood.dir_from(Vector2(110, 50), src, true) == Vector2.ZERO) ## sürekli hasar: yönsüz
	assert(GroundBlood.dir_from(Vector2(10, 50), src) == Vector2.ZERO) ## kaynak tam üstünde
	assert(GroundBlood.dir_from(Vector2(110, 50), null) == Vector2.ZERO)
	src.free()
	assert(GroundBlood.dir_from(Vector2(110, 50), src) == Vector2.ZERO) ## silinmiş kaynak


func test_directional_sprays_away_from_hit_both_shapes() -> void:
	var shapes := {}
	var far := 0.0
	for i in 24:
		var node := _make(Vector2(1, 0))
		shapes[int(node.get("shape"))] = true
		for to: Vector2 in _fly_targets(node):
			assert(to.x > 0.0, "kan darbenin tersine (+x) gitmeli: %s" % to)
			far = maxf(far, to.length())
	assert(shapes.has(GroundBlood.Shape.FAN) and shapes.has(GroundBlood.Shape.JET), "iki şekil de rastgele çıkmalı")
	assert(not shapes.has(GroundBlood.Shape.ROUND))
	assert(far > 40.0, "uzağa sıçramalı (eskisi en çok 15): %f" % far)
	_cleanup()


func test_vertical_hit_goes_down() -> void:
	for i in 8:
		var node := _make(Vector2(0, 1))
		for to: Vector2 in _fly_targets(node):
			assert(to.y > 0.0)
	_cleanup()


func test_no_dir_keeps_round_scatter() -> void:
	for i in 10:
		var node := _make(Vector2.ZERO)
		assert(int(node.get("shape")) == GroundBlood.Shape.ROUND)
		for to: Vector2 in _fly_targets(node):
			assert(to.length() <= 15.6)
	_cleanup()


func test_stays_longer_and_lands() -> void:
	assert(is_equal_approx(GroundBlood.STAY_TIME + GroundBlood.FADE_TIME, 6.0)) ## kullanıcı 2026-12-03: yerde ~6 sn
	assert(GroundBlood.MAX_ALIVE >= 48)
	var host := Node2D.new()
	add_child(host)
	_spawned.append(host)
	var node := _make(Vector2(-1, 0))
	node.call("_attach_air", host)
	var air: Node2D = node.get("_air")
	assert(air != null and air.top_level and air.get_parent() == host)
	node.call("_process", 1.0)
	assert(not (node.get("_px") as Dictionary).is_empty())
	assert(node.get("_air") == null) ## uçuş bitti: hava düğümü silinir
	assert(not node.is_processing())
	_cleanup()


func test_splatter_hit_dir_exit_side_and_ground() -> void:
	var host := Node2D.new()
	add_child(host)
	_spawned.append(host)
	var fx := SplatterScene.instantiate()
	fx.set("hit_dir", Vector2(1, 0))
	host.add_child(fx)
	assert((fx as Node2D).position.x > 2.0, "gövde kanı çıkış tarafında olmalı")
	var found := false
	for n in GroundBlood._alive:
		if is_instance_valid(n) and int(n.get("shape")) != GroundBlood.Shape.ROUND:
			found = true
	assert(found, "yerdeki kan yönlü doğmalı")
	_cleanup()
