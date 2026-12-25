extends Node2D


const MetaScript := preload("res://scripts/kis_meta.gd")
const MapProfilesScript := preload("res://scripts/map_profiles.gd")
const FireLightScript := preload("res://scripts/kis_ates_isik.gd")
const ColdLightScript := preload("res://scripts/kis_kristal_isik.gd")
const FireAmbient := preload("res://scripts/fire_ambient.gd")
const SMOKE_FRAMES := [
	preload("res://assets/fx/yer_tutucu/fx_burn_smoke_a_frames.tres"),
	preload("res://assets/fx/yer_tutucu/fx_burn_smoke_b_frames.tres"),
	preload("res://assets/fx/yer_tutucu/fx_burn_smoke_c_frames.tres"),
]
const HEAT_GROUP := "isi_kaynagi"

const LIGHT_PROFILES := {
	"mesale": {"c": Color(1.0, 0.55, 0.2), "r": 54.0},
	"mangal": {"c": Color(1.0, 0.52, 0.18), "r": 72.0},
	"buyuk_mangal": {"c": Color(1.0, 0.5, 0.16), "r": 104.0},
	"kamp_atesi": {"c": Color(1.0, 0.56, 0.22), "r": 84.0},
	"kaplica": {"c": Color(0.55, 0.95, 0.88), "r": 68.0, "cold": true},
	"kristal": {"c": Color(0.45, 0.85, 1.0), "r": 64.0, "cold": true},
	"buz_agaci": {"c": Color(0.5, 0.86, 1.0), "r": 120.0, "cold": true},
}
const SMOKE_TINT := Color(2.5, 2.0, 1.9, 0.32)
const SMOKE_SCALE := 0.55
const STEAM_TINT := Color(3.6, 2.9, 2.7, 0.2)
const STEAM_SCALE := 0.7


func _ready() -> void:
	z_index = 4
	z_as_relative = false
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var meta: Dictionary = meta_constants()
	for l: Array in meta.get("LIGHTS", []):
		var kind: String = l[0]
		var prof: Dictionary = LIGHT_PROFILES.get(kind, LIGHT_PROFILES["mesale"])
		var n: Node2D = (ColdLightScript if prof.get("cold", false) else FireLightScript).new()
		n.name = "Isik_" + kind
		n.set("glow_color", prof["c"])
		n.set("glow_radius", prof["r"])
		n.position = l[1]
		add_child(n)
		FireAmbient.mark(n, kind)
	for h: Array in meta.get("HEAT_SOURCES", []):
		var hn := Node2D.new()
		hn.name = "Isi_" + str(h[0])
		hn.position = h[1]
		hn.set_meta("tur", h[0])
		hn.set_meta("yaricap", h[2])
		hn.add_to_group(HEAT_GROUP)
		add_child(hn)
	var i := 0
	for p: Vector2 in meta.get("SMOKE", []):
		_add_puff(p, SMOKE_FRAMES[i % SMOKE_FRAMES.size()], SMOKE_TINT, SMOKE_SCALE, 1.0)
		i += 1
	for s: Array in meta.get("STEAM", []):
		var c: Vector2 = s[0]
		var rx: float = s[1]
		var ry: float = s[2]
		for k in range(5):
			var a: float = TAU * float(k) / 5.0 + 0.4
			var p := c + Vector2(cos(a) * rx * 0.45, sin(a) * ry * 0.35)
			_add_puff(p.round(), SMOKE_FRAMES[k % SMOKE_FRAMES.size()], STEAM_TINT, STEAM_SCALE, 0.55)


static func meta_constants() -> Dictionary:
	var m: Variant = MapProfilesScript.current().get("meta", null)
	var s: Script = (m as Script) if m is Script else (load("res://scripts/kis_meta.gd") as Script)
	return s.get_script_constant_map()


func _add_puff(base: Vector2, frames: SpriteFrames, col: Color, sc: float, speed: float) -> void:
	var s := AnimatedSprite2D.new()
	s.sprite_frames = frames
	s.centered = true
	s.modulate = col
	s.scale = Vector2(sc, sc)
	var tex: Texture2D = frames.get_frame_texture("burn", 0)
	var h: float = float(tex.get_height()) if tex != null else 128.0
	s.position = base + Vector2(0.0, -h * sc * 0.5 + 4.0)
	s.speed_scale = speed
	add_child(s)
	s.play("burn")
	s.frame = randi() % maxi(1, frames.get_frame_count("burn"))
