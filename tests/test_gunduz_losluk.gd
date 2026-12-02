extends Node

## GÜNDÜZ LOŞLUĞU prototipi (2026-11-19, AtmosphereMath.apply_day_dim; kullanıcı onayı bekliyor):
##  - kapalıyken (strength 0) renk ayarı birebir aynı (tam gündüz hâlâ birim -> ekran geçişi çizilmez, karakter ışığı aynı),
##  - açıkken tam gündüz hafif loş (ortam en az DAY_DIM_AMBIENT kadar, %10'dan az kararma) + efekt ışıkları görünür (light_gain, day_glow > 0),
##    karakterin kendi ışığı gündüz söner, gece neredeyse değişmez.

const AtmosphereMath := preload("res://scripts/atmosphere_math.gd")


func test_off_is_identical() -> void:
	for t: float in [150.0, 340.0, 450.0]:
		var g: Dictionary = AtmosphereMath.grade(t, 0.0, 0.0)
		var ref: Dictionary = g.duplicate()
		var d: Dictionary = AtmosphereMath.apply_day_dim(g, 0.0)
		assert(d["ambient"] == ref["ambient"] and is_equal_approx(float(d["light_gain"]), float(ref["light_gain"])))
		assert(is_equal_approx(float(d["player_light_k"]), 1.0) and float(d["day_glow"]) == 0.0)
	assert(AtmosphereMath.is_identity(AtmosphereMath.apply_day_dim(AtmosphereMath.grade(150.0, 0.0, 0.0), 0.0)))


func test_on_dims_day_slightly_and_lights_fx() -> void:
	for s: float in [0.5, 1.0]:
		var d: Dictionary = AtmosphereMath.apply_day_dim(AtmosphereMath.grade(150.0, 0.0, 0.0), s)
		var a: Color = d["ambient"]
		assert(not AtmosphereMath.is_identity(d))
		assert(a.r < 0.99 and a.r > 0.9 and a.b >= a.r)
		assert(float(d["light_gain"]) > 0.3 and float(d["day_glow"]) > 0.2)
		assert(float(d["player_light_k"]) < 0.01)


func test_night_mostly_unchanged() -> void:
	var g: Dictionary = AtmosphereMath.grade(450.0, 0.0, 0.0)
	var ref: Color = g["ambient"]
	var d: Dictionary = AtmosphereMath.apply_day_dim(g.duplicate(), 1.0)
	var a: Color = d["ambient"]
	assert(absf(a.r - ref.r) < 0.02 and absf(a.b - ref.b) < 0.02)
	assert(float(d["day_glow"]) < 0.1)
