extends RefCounted


const AREA_CAP := 80.0
const VIS := {
	"kb_ates": 63.0, "kb_ates_s": 34.0, "kb_toz": 63.0, "kb_toz_s": 34.0, "kb_hava": 63.0, "kb_hava_s": 34.0,
	"kb_mor": 63.0, "kb_mor_s": 34.0, "kb_volt": 58.0, "kb_kan": 56.0, "kb_isik": 44.0,
	"spin_slash": 88.0, "seismic_ring": 110.0,
}
const SMALL_MAX := 44.0
const SCALE_MIN := 0.45
const SCALE_MAX := 1.35
const SFX := "res://assets/audio/fire_staff_explosion.mp3"
const SFX_DB := -9.0


static func area_r(r: float) -> float:
	return minf(r, AREA_CAP)


static func handles(sheet: String) -> bool:
	return VIS.has(sheet)


static func sheet_for(sheet: String, r: float) -> String:
	return sheet + "_s" if r < SMALL_MAX and VIS.has(sheet + "_s") else sheet


static func data(sheet: String, r: float) -> Dictionary:
	var s: float = clampf(r / float(VIS.get(sheet, 63.0)), SCALE_MIN, SCALE_MAX)
	var d: Dictionary = {"sheet": sheet, "scale": Vector2.ONE * s, "z": 9}
	if sheet.begins_with("kb_"):
		d["rot"] = PI * 0.5 * float(randi() % 4)
	return d


static func color_sheet(c: Color) -> String:
	if c.r > 0.8 and c.b > 0.8 and c.g < 0.7:
		return "kb_mor"
	if c.b > c.r and c.b >= c.g:
		return "kb_volt"
	if c.r > 0.8 and c.g > 0.85:
		return "kb_isik"
	return "kb_ates"
