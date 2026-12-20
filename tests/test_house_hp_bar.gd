extends Node

const Bar := preload("res://scripts/house_hp_bar.gd")


func test_shield_bar_measures_against_last_loaded_amount() -> void:
	var bar: Control = Bar.new()
	assert(is_equal_approx(bar.track_shield(400.0), 1.0), "ilk miktar: dolu")
	assert(is_equal_approx(bar.track_shield(200.0), 0.5), "azalınca son miktara göre")
	assert(is_equal_approx(bar.track_shield(201.0), 201.0 / 400.0), "kendiliğinden dolma barı baştan doldurmaz")
	assert(is_equal_approx(bar.track_shield(320.0), 1.0), "kalkan yüklenince dolu")
	assert(is_equal_approx(bar.track_shield(160.0), 0.5), "yüklenen miktara göre azalır")
	assert(is_equal_approx(bar.track_shield(0.0), 0.0), "kalkan bitti")
	bar.free()
