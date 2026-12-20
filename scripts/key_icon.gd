extends RefCounted


const Loc := preload("res://scripts/localization.gd")
const MAP_PROFILES := "res://scripts/map_profiles.gd"

const DIR := "res://assets/ui/anahtar/"
const ART := 32
const IDS := ["ana", "bataklik", "col", "kis"]
const NAMES := {
	"ana": "Orman Anahtarı",
	"bataklik": "Bataklık Anahtarı",
	"col": "Çöl Anahtarı",
	"kis": "Ayaz Anahtarı",
	"lagim_agi": "Lağım Anahtarı",
}

static var _cache: Dictionary = {}


static func has_id(id: String) -> bool:
	return NAMES.has(id)


static func texture(id: String) -> Texture2D:
	if not NAMES.has(id):
		return null
	if not _cache.has(id):
		var p: String = DIR + id + ".png"
		_cache[id] = load(p) as Texture2D if ResourceLoader.exists(p) else null
	return _cache[id]


static func display_name(id: String) -> String:
	return Loc.t(str(NAMES.get(id, id)))


const KEY_MAP_IDS := {"ana": "dort_kose", "col": "col_ada", "bataklik": "bataklik_ada", "kis": "kis_ada"}


static func map_name(id: String) -> String:
	var profiles: Dictionary = (load(MAP_PROFILES) as GDScript).get_script_constant_map().get("PROFILES", {})
	return Loc.t(str((profiles.get(KEY_MAP_IDS.get(id, id), {}) as Dictionary).get("ad", id)))


static func side_for(px: float) -> float:
	return float(ART * maxi(1, roundi(px / ART)))


static func paint(ci: CanvasItem, o: Vector2, h: float, id: String, dimmed: bool = false) -> void:
	var tex: Texture2D = texture(id)
	if tex == null:
		return
	var side: float = side_for(h)
	var k: float = 0.5 if dimmed else 1.0
	var at := (o + Vector2(h - side, h - side) * 0.5).floor()
	ci.draw_texture_rect(tex, Rect2(at, Vector2(side, side)), false, Color(k, k, k, 1.0))
