extends Control
const Loc := preload("res://scripts/localization.gd")


const SkullIcon := preload("res://scripts/skull_icon.gd")

const FINAL_TIER := 10
const SKULLS := 6
const HALF_STEPS := SKULLS * 2
const SKULL_W := 22
const SKULL_H := 30
const SKULL_GAP := 5
const ROW_W := SKULLS * SKULL_W + (SKULLS - 1) * SKULL_GAP

var _tier: int = 1
var _k: int = 1


static func to_roman(n: int) -> String:
	if n <= 0:
		return "-"
	if n > 3999:
		return str(n)
	var vals: Array[int] = [1000, 900, 500, 400, 100, 90, 50, 40, 10, 9, 5, 4, 1]
	var syms: Array[String] = ["M", "CM", "D", "CD", "C", "XC", "L", "XL", "X", "IX", "V", "IV", "I"]
	var out: String = ""
	var left: int = n
	for i in range(vals.size()):
		while left >= vals[i]:
			out += syms[i]
			left -= vals[i]
	return out


static func title(tier: int) -> String:
	if tier >= FINAL_TIER:
		return "FİNAL KADEMESİ"
	return Loc.t("KADEME %s") % to_roman(tier)


static func ordinal(tier: int) -> String:
	return Loc.t("%s. Kademe") % to_roman(tier)


static func skull_steps(tier: int) -> int:
	if tier <= 0:
		return 0
	return clampi(roundi(float(tier) * float(HALF_STEPS) / float(FINAL_TIER)), 1, HALF_STEPS)


static func skull_fills(tier: int) -> Array[int]:
	var steps: int = skull_steps(tier)
	var out: Array[int] = []
	for i in range(SKULLS):
		out.append(clampi(steps - 2 * i, 0, 2))
	return out


static func scale_for(px: int) -> int:
	return maxi(1, roundi(float(px) / 3.0))


static func row_size(px: int) -> Vector2:
	return Vector2(ROW_W, SKULL_H) * float(scale_for(px))


func set_tier(tier: int, px: int = 3) -> void:
	_tier = tier
	_k = scale_for(px)
	custom_minimum_size = row_size(px)
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	queue_redraw()


func get_tier() -> int:
	return _tier


func _draw() -> void:
	var fills: Array[int] = skull_fills(_tier)
	var k: float = float(_k)
	for i in range(SKULLS):
		SkullIcon.draw(self, Vector2(float(i * (SKULL_W + SKULL_GAP)) * k, 0.0), k, fills[i], _tier >= FINAL_TIER)
