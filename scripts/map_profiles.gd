extends RefCounted


const DEFAULT_ID := "dort_kose"
const KIND_ORMAN := "orman"
const KIND_ZINDAN := "zindan"
const MAP_NODE_NAME := "Harita"
const DungeonDataScript := preload("res://scripts/dungeon/dungeon_data.gd")
const GameModeScript := preload("res://scripts/pvp/game_mode.gd")
const GuardScript := preload("res://scripts/security/security_guard.gd")
const DortKoseMeta := preload("res://scripts/dort_kose_meta.gd")
const DortKoseBocekMeta := preload("res://scripts/dort_kose_bocek_meta.gd")
const KaleMeta := preload("res://scripts/kale_vadisi_meta.gd")
const KaleBocekMeta := preload("res://scripts/kale_vadisi_bocek_meta.gd")
const KALE_ID := "iki_ada"
const COL_EV_RENK := {"bantlar": [[0.98, 0.09, 0.065, 0.95, -1.0, 0.0, 1.0]], "doy": 0.95, "parlak": 1.06,
	"ortam": Vector4(0.85, 0.61, 0.40, 0.12), "golge": Vector4(0.06, 0.02, -0.02, 0.4)}
const ColAdaMeta := preload("res://scripts/col_ada_meta.gd")
const BataklikAdaMeta := preload("res://scripts/bataklik_ada_meta.gd")
const KisAdaMeta := preload("res://scripts/kis_ada_meta.gd")
const WALL_LAYER_PARENT := "Orman parçaları"
const WALL_LAYER_NAME := "Orman parçaları"
const FEATURE_NODES := {"ev_acilisi": "HouseInterior", "seyyar_satici": "TravelingMerchant", "gorevler": "WorldEventManager"}

const FORCED_MAP := ""

static var _data_cache: Dictionary = {}


static func forced_map() -> String:
	return FORCED_MAP if PROFILES.has(FORCED_MAP) else ""


static func apply_forced_map() -> void:
	var f: String = forced_map()
	var gm: Node = _game_manager()
	if gm == null:
		return
	if f != "":
		gm.set("selected_map", f)
		return
	var sel: String = str(gm.get("selected_map"))
	if sel != TEST_ID and not is_selectable(sel) and not is_castle_mode_id(sel):
		gm.set("selected_map", fallback_id())


static func fallback_id() -> String:
	if is_selectable(DEFAULT_ID):
		return DEFAULT_ID
	var ids: Array = selectable_ids()
	return str(ids[0]) if not ids.is_empty() else DEFAULT_ID

## ESKİ ANA HARİTA oyunda YOK (seçilemez, test haritası da artık ada). Profil yalnız testlerin zemini; harita/Harita.tmx +
## scenes/harita_baked.tscn ada üreteçlerinin ev karosu / materyal kaynağı olduğu için duruyor.
const LEGACY_ID := "ana"
const MAIN_FEATURES := {
	"orman_gorselleri": true,
	"ev_acilisi": true,
	"seyyar_satici": true,
	"gorevler": true,
	"hava": true,
	"madenler": true,
	"calilik": true,
	"kenar_bekcileri": true,
	"zindan_etkilesim": false,
	"bataklik_fx": false,
	"col_fx": false,
	"kis_fx": false,
	"ates_bocekleri": true,
	"kelebekler": false,
}

const TEST_ID := "test"
const SHOWCASE_ID := "gosteri"
static var showcase_on: bool = false
const TEST_FEATURES := {
	"ev_acilisi": false,
	"seyyar_satici": false,
	"gorevler": false,
	"kenar_bekcileri": false,
}

const PROFILES := {
	LEGACY_ID: {
		"ad": "Ana Harita",
		"aciklama": "Eski ana harita - oyunda kullanılmıyor.",
		"tur": KIND_ORMAN,
		"sahne": "res://scenes/harita_baked.tscn",
		"veri": "",
		"secilebilir": false,
		"ozellik": MAIN_FEATURES,
	},
	## Test haritası = ada: sahne, doğuş, su, minimap "taban" profilinden gelir (get_profile birleştirir); burada yalnız farklar.
	TEST_ID: {
		"ad": "Test Haritası",
		"aciklama": "Yalnız debug: hiçbir yaratık kendiliğinden doğmaz; DEBUG menüsünden istenen yaratık ya da boss doğar.",
		"secilebilir": false,
		"test_haritasi": true,
		"taban": DEFAULT_ID,
		"onizleme": DEFAULT_ID,
		"ozellik": TEST_FEATURES,
	},
	"dort_kose": {
		"ad": "Dört Köşe",
		"aciklama": "Denizin ortasında küçük bir çayır adası: dört köşede kayalık yükseltiler.",
		"tur": KIND_ORMAN,
		"gunduz_tonu": [Color(0.15, 0.17, 0.25), Color(1.0, 0.9, 0.52)],
		"sahne": "res://scenes/dort_kose_baked.tscn",
		"veri": "",
		"secilebilir": true,
		"oyun_alani": DortKoseMeta.PLAY_CELLS,
		"dogus": DortKoseMeta.SPAWN,
		"minimap": "res://assets/ui/minimap_dort_kose.png",
		"su_doku": {"mesafe": "res://assets/map/dort_kose_su_mesafe.png", "akis": "res://assets/map/dort_kose_su_akis.png",
			"origin": Vector2(-64, -64), "size": Vector2(2544, 1552)},
		"denizden_gelir": true,
		"su_maskesi": "res://assets/map/dort_kose_su_derinlik.png",
		"cimen_stil": 1,
		"toprak_stil": 1,
		"yesil_uyum": 1.0,
		"su_ayar": Vector4(0.515, 1.0, 0.85, 1.0),
		"ozellik": {"orman_gorselleri": true, "hava": true, "calilik": true, "gorevler": true, "su_efekti": true, "ev_acilisi": true, "su_yasami": true,
			"ates_bocekleri": true, "kelebekler": true},
		## gece ateş böceği alanları + gündüz kelebek noktaları (madde 1122; tools/ates_bocegi/gen_ada_bocek.py)
		"ates_bocegi_alanlari": DortKoseBocekMeta.FIREFLY_ZONES,
		"kelebek_noktalari": DortKoseBocekMeta.BUTTERFLY_SPOTS,
		"ev_ici": "d",
		"yaratik_havuzu": {
			1: ["slime1", "slime1", "goblin1"],
			2: ["slime1", "goblin1", "rat1"],
			3: ["slime1", "goblin1", "goblin2", "rat1"],
			4: ["slime1", "goblin1", "goblin2", "mantar2", "rat1", "pelte1"],
			5: ["goblin1", "goblin2", "mantar2", "ork1", "pelte1"],
			6: ["goblin2", "mantar2", "ork1", "bitki1", "pelte1"],
			7: ["goblin2", "goblin3", "ork1", "bitki1", "pelte1"],
			8: ["goblin3", "mantar2", "ork1", "bitki1", "agac2"],
			9: ["mantar2", "ork1", "bitki1", "agac2"],
			10: ["goblin3", "mantar2", "ork1", "bitki1", "agac2"],
		},
		"elitler": {2: "slime5", 4: "mantar1", 6: "bitki3", 8: "ork3", 10: "agac3"},
		"arka_saf": {"tier_from": 4, "ids": ["goblin3"], "share": 0.08},
		"bosslar": {5: ["minotaur1"], 10: ["balkabagi1"]},
	},
	KALE_ID: {
		"ad": "Kale Kuşatması",
		"aciklama": "Yaratıklar kaleden iki koridora 30 saniyede bir dalga halinde çıkar, kulelerine ve evine yürür. Kademeler 3 dakikadır, her 5. kademede boss gelir. Üç Kardeş rakip şampiyon olarak koridorlarda dolaşır. Kaleyi yıkarsan kazanırsın.",
		"tur": KIND_ORMAN,
		"gunduz_tonu": [Color(0.15, 0.17, 0.25), Color(1.0, 0.9, 0.52)],
		"sahne": "res://scenes/kale_vadisi_baked.tscn",
		"veri": "",
		"secilebilir": false,
		"kale_modu": true,
		"onizleme": DEFAULT_ID,
		"oyun_alani": KaleMeta.PLAY_CELLS,
		"dogus": KaleMeta.SPAWN,
		"minimap": "res://assets/ui/minimap_kale_vadisi.png",
		"sinir_karartma": "res://assets/map/kale_vadisi_sinir_karartma.png",
		"yaratik_ussu": KaleMeta.YARATIK_USSU,
		"yaratik_yollari": KaleMeta.YOLLAR,
		"kale": KaleMeta.KALE,
		"kale_ici": KaleMeta.KALE_ICI,
		"kale_tabanlari": KaleMeta.KALE_TABANLARI,
		"gorev_yasak": [KaleMeta.KALE_ICI, Rect2(1888, 352, 496, 360), Rect2(560, 880, 340, 640), Rect2(987, 500, 160, 160), Rect2(954, 1632, 160, 160),
			Rect2(1639, 624, 160, 160), Rect2(1559, 1646, 160, 160), Rect2(2419, 638, 160, 160), Rect2(2432, 1646, 160, 160)],
		"silah_standlari": [],
		"run_kaldirimlari": KaleMeta.RUN_KALDIRIMLARI,
		"kuleler": KaleMeta.KULELER,
		"bizim_kuleler": KaleMeta.BIZIM_KULELER,
		"mesaleler": KaleMeta.MESALELER,
		"kamp": KaleMeta.KAMP,
		"susler": KaleMeta.SUSLER,
		"sus_parcalar": KaleMeta.SUS_PARCALAR,
		"zemin_lekesi": "res://assets/map/kale_vadisi_lanet.png",
		"lanet_alani": "res://assets/map/kale_vadisi_lanet_alan.png",
		"tepe_lekesi": ["res://assets/map/kale_vadisi_lanet_tepe.png", KaleMeta.TEPE_LEKESI],
		"orman_kamplari": KaleMeta.ORMAN_KAMPLARI,
		"orman_kutulari": KaleMeta.ORMAN_KUTULARI,
		"orman_agaclari": KaleMeta.ORMAN_AGACLARI,
		"orman_boss_alanlari": KaleMeta.ORMAN_BOSS_ALANLARI,
		"cimen_stil": 1,
		"toprak_stil": 1,
		"yesil_uyum": 1.0,
		"ozellik": {"orman_gorselleri": true, "hava": true, "calilik": true, "gorevler": true, "ev_acilisi": true,
			"ates_bocekleri": true, "kelebekler": true},
		"ates_bocegi_alanlari": KaleBocekMeta.FIREFLY_ZONES,
		"kelebek_noktalari": KaleBocekMeta.BUTTERFLY_SPOTS,
		"ev_ici": "g",
		"ev_renk": COL_EV_RENK,
	},
	"col_ada": {
		"ad": "Çöl Yarımadası",
		"aciklama": "Kayalık anakaradan denize uzanan kum burnu: palmiyeli vaha, rüzgârın oyduğu kaya sütunları, doğuda kancalı koy.",
		"tur": KIND_ORMAN,
		"gunduz_tonu": [Color(0.28, 0.16, 0.28), Color(1.0, 0.92, 0.79)],
		"sahne": "res://scenes/col_ada_baked.tscn",
		"veri": "",
		"muzik": "res://assets/audio/map_music_ibn_al_noor.mp3",
		"ev_ici": "e",
		"ev_renk": COL_EV_RENK,
		"secilebilir": true,
		"oyun_alani": ColAdaMeta.PLAY_CELLS,
		"dogus": ColAdaMeta.SPAWN,
		"minimap": "res://assets/ui/minimap_col_ada.png",
		"denizden_gelir": true,
		"su_maskesi": "res://assets/map/col_ada_su_derinlik.png",
		"sinir_karartma": "res://assets/map/col_ada_sinir_karartma.png",
		"zafer_kapisi": "Çit/Kapı",
		"cimen_stil": 1,
		"hava_donusum": {2: 1, 3: 1},
		"kum_firtinasi": true,
		"cukur_zemin": "kum",
		"su_doku": {"mesafe": "res://assets/map/col_ada_su_mesafe.png", "akis": "res://assets/map/col_ada_su_akis.png", "origin": Vector2(-64, 848),
			"size": Vector2(2624, 1328), "renk": Color(0.243, 0.557, 0.588), "sirt": Color(0.62, 0.86, 0.87)},
		"canlilik": "col",
		"ozellik": {"orman_gorselleri": true, "hava": true, "gorevler": true, "su_efekti": true, "ev_acilisi": true},
		"bosslar": {5: ["underground1"], 10: ["medusa1"]},
		"yaratik_havuzu": {
			1: ["iskelet1", "iskelet1", "gnoll1"],
			2: ["iskelet1", "gnoll1"],
			3: ["iskelet1", "iskelet2", "gnoll1"],
			4: ["iskelet1", "iskelet2", "gnoll1", "gnoll2"],
			5: ["iskelet2", "gnoll1", "gnoll2", "lich1"],
			6: ["iskelet2", "gnoll2", "lich1", "golem1"],
			7: ["gnoll2", "lich1", "golem1", "slime3", "demon1"],
			8: ["gnoll2", "golem1", "slime3", "pelte2", "iblis1", "demon1"],
			9: ["gnoll2", "golem1", "pelte2", "iblis1", "demon2", "slime7"],
			10: ["gnoll2", "golem1", "pelte2", "iblis2", "demon2", "slime7"],
		},
		"elitler": {2: "iskelet3", 4: "gnoll3", 6: "lich3", 8: "iblis3", 10: "demon3"},
		"arka_saf": {"tier_from": 3, "ids": ["lich1"], "share": 0.08},
	},
	"bataklik_ada": {
		"ad": "Sisli Bataklık",
		"aciklama": "Sisli ormanla çevrili, çitle kapalı bataklık açıklığı: ormandan gelip ormana giden kıvrılan bir dere.",
		"tur": KIND_ORMAN,
		"gunduz_tonu": [Color(0.1, 0.2, 0.26), Color(0.86, 0.9, 0.55)],
		"sahne": "res://scenes/bataklik_ada_baked.tscn",
		"veri": "",
		"ambiyans": "res://assets/audio/bataklik_ambience_loop.ogg",
		"ambiyans_db": -6.0,
		"ev_renk": {"bantlar": [[0.02, 0.08, 0.0, 1.0, 0.085, 0.6, 0.95]],
			"rampa": [Vector4(0.129, 0.149, 0.082, 0.136), Vector4(0.282, 0.325, 0.157, 0.293), Vector4(0.333, 0.361, 0.192, 0.333),
				Vector4(0.443, 0.455, 0.247, 0.428), Vector4(0.58, 0.60, 0.34, 0.56)],
			"rampa_bant": Vector4(0.33, 0.14, 1.0, 0.0), "rampa_l": Vector4(0.333, 0.347, 0.8, 0.02)},
		"secilebilir": true,
		"oyun_alani": BataklikAdaMeta.PLAY_CELLS,
		"dogus": BataklikAdaMeta.SPAWN,
		"minimap": "res://assets/ui/minimap_bataklik_ada.png",
		"ormandan_gelir": true,
		"orman_dogus_geri": BataklikAdaMeta.SIS_DOGUS_GERI,
		"su_yurunur": true,
		"bataklik_tehlike": true,
		"hava_donusum": {2: 1, 3: 1},
		"camur_islanma": "res://assets/map/bataklik_ada_camur_islanma.png",
		"su_maskesi": "res://assets/map/bataklik_ada_su_derinlik.png",
		"sinir_karartma": "res://assets/map/bataklik_ada_sinir_karartma.png",
		"su_doku": {"mesafe": "res://assets/map/bataklik_ada_su_mesafe.png", "akis": "res://assets/map/bataklik_ada_su_akis.png", "origin": Vector2(480, 400),
			"size": Vector2(592, 800), "renk": Color(0.169, 0.337, 0.255), "sirt": Color(0.561, 0.663, 0.522),
			"bulanik": {"bulanik_alfa": 0.55},
			"su_karolari": ["Su/Su ayrıntılar 2", "Su/Su süsleri"]},
		"canlilik": "bataklik",
		"ozellik": {"orman_gorselleri": true, "hava": true, "calilik": true, "gorevler": true, "su_efekti": true, "ev_acilisi": true},
		"bosslar": {5: ["ucansetan1"], 10: ["banshee1"]},
		"yaratik_havuzu": {
			1: ["kertenkele1", "kertenkele1", "bitki2"],
			2: ["kertenkele1", "bitki2", "rat2"],
			3: ["kertenkele1", "bitki2", "zombie1", "rat2"],
			4: ["kertenkele1", "kertenkele2", "bitki2", "zombie1", "rat2"],
			5: ["kertenkele1", "kertenkele2", "zombie1", "mantar3", "rat2"],
			6: ["kertenkele2", "bitki2", "zombie1", "mantar3"],
			7: ["kertenkele2", "bitki2", "mantar3", "agac1"],
			8: ["kertenkele2", "mantar3", "agac1", "hayalet2"],
			9: ["kertenkele2", "bitki2", "zombie1", "agac1", "hayalet2"],
			10: ["kertenkele2", "mantar3", "agac1", "hayalet2", "rontgen1"],
		},
		"elitler": {2: "zombie3", 4: "rontgen2", 6: "vampire1", 8: "rontgen3", 10: "kertenkele3"},
		"arka_saf": {"tier_from": 4, "ids": ["rontgen1"], "share": 0.08},
	},
	"kis_ada": {
		"ad": "Ayaz Zirvesi",
		"aciklama": "Karlı düz bir açıklık: çevresi çitle kapalı, dışı sisli çam ormanı; yaratıklar ormandan gelir.",
		"tur": KIND_ORMAN,
		"gunduz_tonu": [Color(0.13, 0.18, 0.34), Color(0.95, 0.96, 1.0)],
		"sahne": "res://scenes/kis_ada_baked.tscn",
		"veri": "",
		"ev_ici": "f",
		"ev_renk": {"doy": 0.811, "parlak": 0.9825, "ortam": Vector4(0.628, 0.699, 0.7875, 0.17),
			"golge": Vector4(-0.0235, 0.0, 0.057, 0.4025)},
		"secilebilir": true,
		"oyun_alani": KisAdaMeta.PLAY_CELLS,
		"dogus": KisAdaMeta.SPAWN,
		"minimap": "res://assets/ui/minimap_kis_ada.png",
		"meta": KisAdaMeta,
		"ormandan_gelir": true,
		"orman_dogus_geri": KisAdaMeta.SIS_DOGUS_GERI,
		"sinir_karartma": "res://assets/map/kis_ada_sinir_karartma.png",
		"hava_donusum": {3: 2},
		"kar_yagisi": true,
		"kar_firtinasi": true,
		"cukur_zemin": "kar",
		"soguk": true,
		"canlilik": "kis",
		"ozellik": {"orman_gorselleri": true, "hava": true, "gorevler": true, "kis_fx": true, "ev_acilisi": true},
		"bosslar": {5: ["wendigo1"], 10: ["kardes_kilic1", "kardes_ok1", "kardes_buyu1"]},
		"yaratik_havuzu": {
			1: ["slime4", "slime4", "slime2"],
			2: ["slime4", "slime2"],
			3: ["slime4", "slime2", "ork2"],
			4: ["slime4", "slime2", "ork2", "zombie2", "rat3"],
			5: ["slime2", "ork2", "zombie2", "lich2", "rat3"],
			6: ["ork2", "zombie2", "lich2", "hayalet1", "rat3"],
			7: ["ork2", "lich2", "hayalet1", "golem2"],
			8: ["ork2", "lich2", "hayalet1", "golem2", "vampire2"],
			9: ["zombie2", "hayalet1", "golem2", "vampire2"],
			10: ["ork2", "lich2", "hayalet1", "golem2", "vampire2"],
		},
		"elitler": {2: "slime6", 4: "pelte3", 6: "hayalet3", 8: "vampire3", 10: "golem3"},
		"arka_saf": {"tier_from": 3, "ids": ["lich2"], "share": 0.08},
	},
	SHOWCASE_ID: {
		"ad": "Antrenman",
		"aciklama": "Karakter seçimi önizlemesi.",
		"tur": KIND_ORMAN,
		"sahne": "res://scenes/antrenman_baked.tscn",
		"veri": "",
		"secilebilir": false,
		"gosteri": true,
		"oyun_alani": Rect2i(0, 0, 40, 24),
		"dogus": Vector2(288, 218),
		"cimen_stil": 1,
		"toprak_stil": 1,
		"yesil_uyum": 1.0,
		"su_ayar": Vector4(0.515, 1.0, 0.85, 1.0),
		"ozellik": {"orman_gorselleri": true, "hava": false, "calilik": false, "gorevler": false, "su_efekti": false, "ev_acilisi": false,
			"su_yasami": false, "ates_bocekleri": false, "kelebekler": false, "seyyar_satici": false, "kenar_bekcileri": false, "madenler": false},
	},
}


static func ids() -> Array:
	return PROFILES.keys()


static func has_profile(id: String) -> bool:
	return PROFILES.has(id)


static func creatures_from_sea() -> bool:
	return bool(current().get("denizden_gelir", false))


static func castle_mode() -> bool:
	return bool(current().get("kale_modu", false))


const CASTLE_RESPAWN_SECONDS := 15.0


static func castle_respawn_seconds() -> float:
	return CASTLE_RESPAWN_SECONDS if castle_mode() else 0.0


static func mission_forbidden(pos: Vector2, margin: float = 0.0) -> bool:
	for r: Rect2 in current().get("gorev_yasak", []):
		if r.grow(margin).has_point(pos):
			return true
	return false


static func is_castle_mode_id(id: String) -> bool:
	return PROFILES.has(id) and bool((PROFILES[id] as Dictionary).get("kale_modu", false))


static func castle_rect() -> Rect2:
	return current().get("kale", Rect2())


static func creatures_from_base() -> bool:
	return current().has("yaratik_ussu")


static func creature_base_rect() -> Rect2:
	return current().get("yaratik_ussu", Rect2())


static func castle_yard_rect() -> Rect2:
	return current().get("kale_ici", Rect2())


static func creature_lanes() -> Array:
	return current().get("yaratik_yollari", [])


static func creatures_from_forest() -> bool:
	return bool(current().get("ormandan_gelir", false))


static func creatures_from_outside() -> bool:
	return creatures_from_sea() or creatures_from_forest() or creatures_from_base()


static func grass_style() -> int:
	return int(current().get("cimen_stil", 0))


static func dirt_style() -> int:
	return int(current().get("toprak_stil", 0))


static func green_harmony() -> float:
	return float(current().get("yesil_uyum", 0.0))


static func water_tint() -> Vector4:
	return current().get("su_ayar", Vector4(0.575, 1.0, 1.0, 0.0))


static func map_shadow_texture() -> String:
	return String(current().get("harita_golgesi", ""))


static func day_tone() -> Array:
	return current().get("gunduz_tonu", [])


static func water_walkable() -> bool:
	return bool(current().get("su_yurunur", false))


static func map_weather(w: int) -> int:
	var conv: Dictionary = current().get("hava_donusum", {})
	return int(conv.get(w, w))


static func snowfall() -> bool:
	return bool(current().get("kar_yagisi", false))


static func sandstorm() -> bool:
	return bool(current().get("kum_firtinasi", false))


static func blizzard() -> bool:
	return bool(current().get("kar_firtinasi", false))


static func cold_climate() -> bool:
	return bool(current().get("soguk", false))


static func swamp_hazards() -> bool:
	return bool(current().get("bataklik_tehlike", false))


static func selectable_ids() -> Array:
	var out: Array = []
	for id: String in PROFILES:
		if bool((PROFILES[id] as Dictionary).get("secilebilir", false)):
			out.append(id)
	return out


static func is_selectable(id: String) -> bool:
	return PROFILES.has(id) and bool((PROFILES[id] as Dictionary).get("secilebilir", false))


const UNLOCK_ORDER := ["dort_kose", "col_ada", "bataklik_ada", "kis_ada"]
const META_PATH := "res://scripts/meta_progress.gd"


static func _meta() -> GDScript:
	return load(META_PATH) as GDScript


static func is_open(id: String) -> bool:
	if not is_selectable(id):
		return false
	var i: int = UNLOCK_ORDER.find(id)
	if i <= 0:
		return true
	var mp: GDScript = _meta()
	return bool(mp.call("map_open_all")) or bool(mp.call("map_cleared", UNLOCK_ORDER[i - 1]))


static func open_ids() -> Array:
	var out: Array = []
	for id: String in selectable_ids():
		if is_open(id):
			out.append(id)
	return out


static func next_open_id(open: Array) -> String:
	var mp: GDScript = _meta()
	var last: String = ""
	for id: String in UNLOCK_ORDER:
		if not open.has(id):
			continue
		last = id
		if not bool(mp.call("map_cleared", id)):
			return id
	if last != "":
		return last
	return str(open[0]) if not open.is_empty() else fallback_id()


static func get_profile(id: String) -> Dictionary:
	var p: Dictionary = PROFILES.get(id, PROFILES[DEFAULT_ID])
	var base: String = str(p.get("taban", ""))
	if base == "" or not PROFILES.has(base):
		return p
	var out: Dictionary = (PROFILES[base] as Dictionary).duplicate()
	out.merge(p, true)
	return out


static func current_id() -> String:
	if showcase_on:
		return SHOWCASE_ID
	var env: String = GuardScript.dev_env("HARITA")
	if env != "" and PROFILES.has(env):
		return env
	var gm: Node = _game_manager()
	if gm != null:
		var sel: String = str(gm.get("selected_map"))
		if PROFILES.has(sel):
			return sel
	return DEFAULT_ID


static func current() -> Dictionary:
	return get_profile(current_id())


static func is_test_map() -> bool:
	return bool(current().get("test_haritasi", false))


static func is_showcase() -> bool:
	return bool(current().get("gosteri", false))


static func is_test_map_id(id: String) -> bool:
	return bool(get_profile(id).get("test_haritasi", false)) if PROFILES.has(id) else false


static func test_map_allowed() -> bool:
	return GuardScript.dev_allowed()


static func preview_id(id: String) -> String:
	return str(get_profile(id).get("onizleme", id))


static func feature(name: String) -> bool:
	var mode_override: Variant = GameModeScript.feature_override(name)
	if mode_override != null:
		return bool(mode_override)
	return profile_feature(current_id(), name)


static func profile_feature(id: String, name: String, depth: int = 0) -> bool:
	if not PROFILES.has(id):
		id = DEFAULT_ID
	var p: Dictionary = PROFILES[id]
	var f: Dictionary = p.get("ozellik", {})
	if f.has(name):
		return bool(f[name])
	var base: String = str(p.get("taban", ""))
	if base != "" and base != id and PROFILES.has(base) and depth < 4:
		return profile_feature(base, name, depth + 1)
	return id == LEGACY_ID


static func preload_paths() -> Array[String]:
	var out: Array[String] = []
	var p: Dictionary = current()
	for k: String in ["sahne", "veri"]:
		var path: String = str(p.get(k, ""))
		if path != "" and ResourceLoader.exists(path):
			out.append(path)
	return out


static func install(main: Node) -> bool:
	var p: Dictionary = current()
	var path: String = str(p.get("sahne", ""))
	if path == "":
		_remove_disabled_feature_nodes(main)
		return false
	var old: Node = main.get_node_or_null(MAP_NODE_NAME)
	var packed: PackedScene = load(path) as PackedScene
	if packed == null:
		push_error("Harita sahnesi yüklenemedi: " + path)
		return false
	var map_node: Node = packed.instantiate()
	if str(p.get("tur", "")) == KIND_ZINDAN:
		_add_wall_layer(map_node)
	var idx: int = -1
	if old != null:
		idx = old.get_index()
		main.remove_child(old)
		old.free()
	map_node.name = MAP_NODE_NAME
	main.add_child(map_node)
	if idx >= 0:
		main.move_child(map_node, idx)
	_remove_disabled_feature_nodes(main)
	return true


static func _remove_disabled_feature_nodes(main: Node) -> void:
	for f: String in FEATURE_NODES:
		if not feature(f):
			var n: Node = main.get_node_or_null(str(FEATURE_NODES[f]))
			if n != null:
				main.remove_child(n)
				n.free()


static func data() -> Resource:
	var path: String = str(current().get("veri", ""))
	if path == "":
		return null
	if not _data_cache.has(path):
		_data_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return _data_cache[path]


static func spawn_position() -> Vector2:
	var p: Dictionary = current()
	if p.has("dogus"):
		return p["dogus"]
	var d: Resource = data()
	if d == null:
		return Vector2.INF
	for o: Dictionary in d.objects:
		if str(o.get("type", "")) == "dogus":
			return (o["rect"] as Rect2).get_center()
	return Vector2.INF


const MM_DEEP := Color(0.07, 0.065, 0.085)
const MM_FLOOR := Color(0.62, 0.55, 0.43)
const MM_WALL := Color(0.22, 0.18, 0.16)
const MM_SOLID := Color(0.42, 0.35, 0.29)
const MM_HIDE := Color(0.38, 0.5, 0.34)
const MM_WATER := Color(0.45, 0.1, 0.1)
static var _mm_cache: Dictionary = {}


static func minimap_texture() -> Texture2D:
	var mm_path: String = str(current().get("minimap", ""))
	if mm_path != "":
		return load(mm_path) as Texture2D if ResourceLoader.exists(mm_path) else null
	var d: Resource = data()
	if d == null:
		return null
	var key: String = str(current().get("veri", ""))
	if _mm_cache.has(key):
		return _mm_cache[key]
	var w: int = d.size.x
	var h: int = d.size.y
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		for x in range(w):
			var code: int = d.cells[y * w + x]
			var col: Color = MM_FLOOR
			match code:
				DungeonDataScript.CELL_WALL:
					col = MM_DEEP
					for o: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
						if d.cell_at(Vector2i(x, y) + o) != DungeonDataScript.CELL_WALL:
							col = MM_WALL
							break
				DungeonDataScript.CELL_SOLID:
					col = MM_SOLID
				DungeonDataScript.CELL_WATER:
					col = MM_WATER
				DungeonDataScript.CELL_HIDE:
					col = MM_HIDE
			img.set_pixel(x, y, col)
	var tex := ImageTexture.create_from_image(img)
	_mm_cache[key] = tex
	return tex


static func _add_wall_layer(map_node: Node) -> void:
	var d: Resource = data()
	if d == null or map_node.get_node_or_null(WALL_LAYER_PARENT + "/" + WALL_LAYER_NAME) != null:
		return
	var ts := TileSet.new()
	ts.tile_size = Vector2i(16, 16)
	var src := TileSetAtlasSource.new()
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	src.texture = ImageTexture.create_from_image(img)
	src.texture_region_size = Vector2i(16, 16)
	src.create_tile(Vector2i.ZERO)
	ts.add_source(src, 0)
	var layer := TileMapLayer.new()
	layer.name = WALL_LAYER_NAME
	layer.tile_set = ts
	layer.visible = false
	var w: int = d.size.x
	var cells: PackedByteArray = d.cells
	for i in range(cells.size()):
		if cells[i] == DungeonDataScript.CELL_WALL:
			layer.set_cell(Vector2i(i % w, i / w), 0, Vector2i.ZERO)
	var holder := Node2D.new()
	holder.name = WALL_LAYER_PARENT
	holder.add_child(layer)
	map_node.add_child(holder)


static func _game_manager() -> Node:
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return null
	return tree.root.get_node_or_null("GameManager")
