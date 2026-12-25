extends RefCounted


const WORLD_PX := 0.575
const OWNER_ROOT_SCALE := 0.5
const PUPPET_ICON_SCALE := WORLD_PX / OWNER_ROOT_SCALE
const SIZE_MULT := {
	"uzunkilic": 1.06, "katana": 1.45, "mincika": 1.4957, "mizrak": 1.26, "pence": 1.55, "kalkan": 1.2, "yinyang": 0.85,
	"fire_staff": 1.07, "arcane": 1.06, "tuftuf": 1.09, "gokkusagi": 1.15, "buz_asasi": 1.22, "lightning_staff": 1.09,
	"yay": 1.22, "crossbow": 1.2, "tufek": 1.1, "pompali": 0.78, "makineli": 0.78,
	"tabanca": 1.2, "topuz": 1.45, "boomerang": 1.3, "fisek": 1.3, "civi": 1.0,
}


static func size_mult(key: String) -> float:
	return float(SIZE_MULT.get(key, 1.0))

const ART := {
	"uzunkilic": "res://assets/weapons/yeni/uzunkilic.png",
	"dagger": "res://assets/weapons/yeni/bicak.png",
	"arcane": "res://assets/weapons/yeni/arcane.png",
	"fire_staff": "res://assets/weapons/yeni/fire_staff.png",
	"buz_asasi": "res://assets/weapons/yeni/buz_asasi.png",
	"gokkusagi": "res://assets/weapons/yeni/gokkusagi.png",
	"tuftuf": "res://assets/weapons/yeni/zehir_asasi.png",
	"yay": "res://assets/weapons/yeni/yay.png",
	"crossbow": "res://assets/weapons/yeni/arbalet.png",
	"topuz": "res://assets/weapons/yeni/topuz.png",
	"lightning_staff": "res://assets/weapons/yeni/yildirim_asasi.png",
	"tabanca": "res://assets/weapons/yeni/tabanca.png",
	"tufek": "res://assets/weapons/yeni/tufek.png",
	"pence": "res://assets/weapons/yeni/tirpan.png",
	"boomerang": "res://assets/weapons/yeni/chakram.png",
	"mizrak": "res://assets/weapons/zanaat/mizrak_L1.png",
	"kalkan": "res://assets/weapons/zanaat/kalkan_L1.png",
	"mincika": "res://assets/weapons/mincika/sap.png",
	"katana": "res://assets/weapons/katana/kilic.png",
	"yinyang": "res://assets/weapons/yeni/yinyang_kure.png",
	"fisek": "res://assets/weapons/yeni/dinamit.png",
	"pompali": "res://assets/weapons/pompali/icon.png",
	"makineli": "res://assets/weapons/makineli/icon.png",
	"civi": "res://assets/weapons/civi/ikon.png",
}

const FORWARD := {
	"uzunkilic": -45.0, "katana": -45.0, "dagger": -45.0, "mizrak": -45.0, "kalkan": 0.0, "mincika": -135.0,
	"fire_staff": -45.0, "arcane": -45.0, "topuz": -45.0, "lightning_staff": -45.0, "buz_asasi": -45.0, "gokkusagi": -45.0, "tuftuf": -45.0,
	"crossbow": -45.0, "yay": 45.0, "fisek": -45.0,
	"pence": -62.0,
	"boomerang": -90.0,
	"yinyang": 0.0, "pompali": 0.0, "makineli": 0.0, "civi": 0.0, "tabanca": 0.0, "tufek": 0.0,
}
const REST := {"topuz": -45.0, "katana": -45.0, "uzunkilic": -45.0, "mizrak": -45.0, "pence": -28.0}

const BOW_FRAMES := "res://assets/weapons/yeni/yay_d%d.png"
const BOW_FRAME_COUNT := 5

static var _tex_cache: Dictionary = {}
static var _bow_frames: SpriteFrames = null


const SCENE_KEYS := {
	"weapon_dagger": "dagger", "weapon_uzunkilic": "uzunkilic", "weapon_topuz": "topuz", "weapon_pence": "pence",
	"weapon_mizrak": "mizrak", "weapon_kalkan": "kalkan", "weapon_mincika": "mincika", "weapon_katana": "katana",
	"weapon_fire": "fire_staff", "weapon_lightning": "lightning_staff", "weapon_arcane": "arcane", "weapon_buz_asasi": "buz_asasi",
	"weapon_tabanca": "tabanca", "weapon_tufek": "tufek", "weapon_tuftuf": "tuftuf", "weapon_yay": "yay",
	"weapon_crossbow": "crossbow", "weapon_boomerang": "boomerang", "weapon_fisek": "fisek",
	"weapon_gokkusagi": "gokkusagi", "weapon_yinyang": "yinyang", "weapon_pompali": "pompali", "weapon_makineli": "makineli", "weapon_civi": "civi",
}


static func has_art(key: String) -> bool:
	return ART.has(key)


static func key_from_scene(scene_path: String) -> String:
	return str(SCENE_KEYS.get(scene_path.get_file().get_basename(), ""))


static func clamp_tier(tier: int) -> int:
	return clampi(tier, 1, 5)


static func texture(key: String, _tier: int = 1) -> Texture2D:
	var path: String = str(ART.get(key, ""))
	if path == "":
		return null
	if not _tex_cache.has(path):
		_tex_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return _tex_cache[path]


static func bow_frames() -> SpriteFrames:
	if _bow_frames == null:
		var sf := SpriteFrames.new()
		if sf.has_animation(&"default"):
			sf.remove_animation(&"default")
		sf.add_animation(&"draw")
		sf.set_animation_loop(&"draw", false)
		sf.set_animation_speed(&"draw", 8.0)
		for k in range(1, BOW_FRAME_COUNT + 1):
			var path: String = BOW_FRAMES % k
			if ResourceLoader.exists(path):
				sf.add_frame(&"draw", load(path))
		_bow_frames = sf
	return _bow_frames


static func set_art(icon: Node, key: String, _tier: int = 1) -> bool:
	if icon is AnimatedSprite2D:
		if key != "yay":
			return false
		var sf: SpriteFrames = bow_frames()
		if sf.get_frame_count(&"draw") == 0:
			return false
		var a := icon as AnimatedSprite2D
		var playing: bool = a.is_playing()
		var fr: int = a.frame
		a.sprite_frames = sf
		a.animation = &"draw"
		a.frame = mini(fr, sf.get_frame_count(&"draw") - 1)
		if playing:
			a.play(&"draw")
		a.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var arrow: Node = a.get_node_or_null("HeldArrow")
		if arrow is Sprite2D:
			(arrow as Sprite2D).texture = null
		return true
	if not (icon is Sprite2D):
		return false
	var tex: Texture2D = texture(key)
	if tex == null:
		return false
	(icon as Sprite2D).texture = tex
	(icon as Sprite2D).texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return true
