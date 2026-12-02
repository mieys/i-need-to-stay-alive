extends Node

## Mana kalkanı koruma konturu (madde 869, prototip "A - İnce Mavi Kontur"): koruma açıkken can çerçevesinin 1 birim dışında mavi hat.
## Kontur çerçevelere binmemeli, çerçeveye bitişik olmalı, kapalıyken hiç çizilmemeli; açılış/kapanış süreli, darbe parlaması yalnız açıkken.

const OverheadBar: GDScript = preload("res://scripts/overhead_bar.gd")

const X0 := -22
const Y0 := -68
const W := 44
const H := 7


## overhead_bar.gd _draw_carved_bar'ın çerçeve şekli (köşesiz 2 birim): can + altındaki mana çubuğu (y + HEIGHT + GAP, yükseklik 5).
func _frame_mask() -> Dictionary:
	var m: Dictionary = {}
	for r: Array in [[Y0, H], [Y0 + 9, 5]]:
		var y0: int = r[0]
		var h: int = r[1]
		for y in range(y0 - 2, y0 + h + 2):
			for x in range(X0 - 2, X0 + W + 2):
				var corner_row: bool = y == y0 - 2 or y == y0 + h + 1
				if corner_row and (x == X0 - 2 or x == X0 + W + 1):
					continue
				m[Vector2i(x, y)] = true
	return m


func test_guard_hugs_frame_without_overlap() -> void:
	var mask: Dictionary = _frame_mask()
	var px: Array[Vector3i] = OverheadBar.mana_guard_pixels(X0, Y0, W, H)
	var seen: Dictionary = {}
	var top: int = 0
	for p: Vector3i in px:
		var v := Vector2i(p.x, p.y)
		assert(not mask.has(v), "kontur cerceveye biniyor: %s" % v)
		assert(not seen.has(v), "kontur pikseli tekrar: %s" % v)
		seen[v] = true
		var touches: bool = false
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if mask.has(v + d):
				touches = true
		assert(touches, "kontur cerceveye bitisik degil: %s" % v)
		if p.z == 0:
			top += 1
			assert(p.y == Y0 - 3)
		assert(p.y <= Y0 + H + 1, "yan kollar mana cubugunun ust hizasinda biter")
	assert(top == W + 2, "ust hat cerceve boyunca")
	for o: Vector2i in OverheadBar.mana_guard_outline_pixels(X0, Y0, W, H):
		assert(not mask.has(o) and not seen.has(o), "dis kontur cerceve/mavi hatta biniyor: %s" % o)


func test_reveal_runs_from_bottom_tips_to_top_center() -> void:
	var tip: float = OverheadBar._guard_reveal(X0 - 3, Y0 + H + 1, X0, Y0, W, H)
	var center: float = OverheadBar._guard_reveal(X0 + W / 2, Y0 - 3, X0, Y0, W, H)
	for p: Vector3i in OverheadBar.mana_guard_pixels(X0, Y0, W, H):
		var r: float = OverheadBar._guard_reveal(p.x, p.y, X0, Y0, W, H)
		assert(r >= tip - 0.001, "acilis alttaki uctan baslar")
		assert(r <= center + 0.001, "ust orta en son")


func test_toggle_animates_and_stops_processing() -> void:
	var bar: Node2D = Node2D.new()
	bar.set_script(OverheadBar)
	add_child(bar)
	assert(not bar.is_processing(), "kapaliyken islemez")
	bar.guard_hit()
	assert(not bar.is_processing() and is_zero_approx(bar._guard_flash), "kapaliyken darbe parlamaz")
	var base_top: float = bar._icon_bar_top()
	bar.set_mana_guard(true)
	assert(bar.is_processing())
	assert(bar._icon_bar_top() == base_top - OverheadBar.GUARD_LIFT, "simgeler kontur kadar yukari")
	bar._process(OverheadBar.GUARD_OPEN_TIME * 0.5)
	assert(bar._guard_p > 0.0 and bar._guard_p < 1.0, "acilis sureli")
	bar._process(OverheadBar.GUARD_OPEN_TIME)
	assert(is_equal_approx(bar._guard_p, 1.0))
	bar.guard_hit()
	assert(bar._guard_flash > 0.0, "acikken darbe parlar")
	bar.set_mana_guard(false)
	assert(bar._icon_bar_top() == base_top)
	bar._process(OverheadBar.GUARD_OPEN_TIME * 2.0)
	assert(is_zero_approx(bar._guard_p) and not bar.is_processing(), "kapaninca geri cekilir ve durur")
	bar.queue_free()
