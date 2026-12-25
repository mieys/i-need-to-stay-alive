extends RefCounted
const Loc := preload("res://scripts/localization.gd")


const KEYS := [
	"dagger", "uzunkilic", "katana", "pence", "topuz", "mizrak", "kalkan", "mincika",
	"tabanca", "yay", "tufek", "crossbow", "pompali", "makineli",
	"boomerang", "fisek", "civi",
	"fire_staff", "lightning_staff", "arcane", "tuftuf", "buz_asasi", "gokkusagi", "yinyang",
]
const DEFAULT_KEY := "dagger"
const NAMES := {
	"dagger": "Bıçak", "fire_staff": "Ateş Asası", "lightning_staff": "Yıldırım Asası", "tabanca": "Tabanca",
	"tuftuf": "Zehir Asası", "tufek": "Tüfek", "arcane": "Arcane Asası", "yay": "Yay",
	"crossbow": "Arbalet", "boomerang": "Çakram", "buz_asasi": "Buz Asası", "fisek": "Dinamit",
	"pence": "Tırpan", "topuz": "Balyoz", "uzunkilic": "Uzunkılıç", "katana": "Katana", "gokkusagi": "Gökkuşağı Asası", "mizrak": "Mızrak", "kalkan": "Kalkan", "mincika": "Mıncıka", "yinyang": "Sihirli Küre", "pompali": "Pompalı Tüfek", "makineli": "Hafif Makineli Tüfek", "civi": "Ninja Çivisi",
}
const ICONS := {
	"dagger": "res://assets/weapons/yeni/bicak.png",
	"fire_staff": "res://assets/weapons/yeni/fire_staff.png",
	"lightning_staff": "res://assets/weapons/yeni/yildirim_asasi.png",
	"tabanca": "res://assets/weapons/yeni/tabanca.png",
	"tuftuf": "res://assets/weapons/yeni/zehir_asasi.png",
	"tufek": "res://assets/weapons/yeni/tufek.png",
	"arcane": "res://assets/weapons/yeni/arcane.png",
	"yay": "res://assets/weapons/yeni/yay.png",
	"crossbow": "res://assets/weapons/yeni/arbalet.png",
	"boomerang": "res://assets/weapons/yeni/chakram.png",
	"buz_asasi": "res://assets/weapons/yeni/buz_asasi.png",
	"fisek": "res://assets/weapons/yeni/dinamit.png",
	"pence": "res://assets/weapons/yeni/tirpan.png",
	"topuz": "res://assets/weapons/yeni/topuz.png",
	"uzunkilic": "res://assets/weapons/yeni/uzunkilic.png",
	"gokkusagi": "res://assets/weapons/yeni/gokkusagi.png",
	"mizrak": "res://assets/weapons/zanaat/mizrak_L1.png",
	"kalkan": "res://assets/weapons/zanaat/kalkan_L1.png",
	"mincika": "res://assets/weapons/mincika/mincika.png",
	"katana": "res://assets/weapons/katana/ikon.png",
	"yinyang": "res://assets/weapons/yeni/yinyang_kure.png",
	"pompali": "res://assets/weapons/pompali/icon.png",
	"makineli": "res://assets/weapons/makineli/icon.png",
	"civi": "res://assets/weapons/civi/ikon.png",
}
const MENU_ICONS := {
	"tufek": "res://assets/weapons/yeni/tufek_menu.png",
	"pompali": "res://assets/weapons/pompali/menu.png",
	"makineli": "res://assets/weapons/makineli/menu.png",
}
const MELEE_KEYS := ["dagger", "pence", "topuz", "uzunkilic", "katana", "mizrak", "kalkan", "mincika"]
const DESCRIPTIONS := {
	"dagger": "HASAR: %154 güç · Yakın dövüş, hedefin çevresine hafif alan hasarı",
	"fire_staff": "HASAR: saniyede %76 güç (alevin değdiği herkese) · Menzil 160 · Sürekli alev püskürtür, 3 sn yakar (saniyede %14)",
	"lightning_staff": "HASAR: saniyede ~%87 güç (yaklaşık 0,5 sn'de bir %46) · Menzil 151 · Kesintisiz ışın",
	"tabanca": "HASAR: %115 güç · Ateş hızı 1.3sn · Menzil 189 · 6 mermilik şarjör (silah hızı doldurmayı da hızlandırır)",
	"tuftuf": "HASAR: %60 güç + zehir (saniyede %50, yığılmaz) · Ateş hızı 1.3sn · Menzil 180",
	"tufek": "HASAR: %160 güç · Ateş hızı 1.9sn · Menzil 302 · 5 mermilik şarjör (silah hızı doldurmayı da hızlandırır)",
	"arcane": "HASAR: %125 güç · Ateş hızı 1.4sn · Menzil 151",
	"yay": "HASAR: %85 güç · Ateş hızı 1.1sn · Menzil 239 · Ateşten önce ok çeker",
	"crossbow": "HASAR: %99 güç · Ateş hızı 1.3sn · Menzil 220",
	"boomerang": "HASAR: %35 güç + testere (1,2 sn boyunca 0,2 sn'de bir %15, çevresindeki herkese) · Menzil 150 · Çarptığı yerde testere gibi döner, sonra geri gelir; havada aynı anda 2 çakram olabilir; silah hızı arttıkça daha hızlı uçar ve daha sık keser",
	"buz_asasi": "HASAR: %60 güç · Ateş hızı 1.0sn · Menzil 151 · Her isabet patlayıp alandakileri %30 yavaşlatır ve 1 sn dondurur",
	"fisek": "HASAR: %208 güç (sadece alan hasarı) · Ateş hızı 3.8sn · Menzil 227",
	"pence": "HASAR: %154 güç · Yakın dövüş (menzil 110) · Çift tırpan darbesi, çevresine alan hasarı (80, alandakilere %35)",
	"topuz": "HASAR: %132 güç · Yakın dövüş (menzil 120) · Geniş alan hasarı (alandaki diğerlerine %35)",
	"uzunkilic": "HASAR: %120 güç · Yakın dövüş (menzil 115) · Geniş savuruş (çevredekilere %70)",
	"katana": "HASAR: %140 güç · Yakın dövüş (menzil 115) · Kritik şansı %20, kritik hasarı %200 · Savuruş çevredekilere %35 vurur",
	"mizrak": "HASAR: %120 güç · Yakın dövüş (menzil 150) · Düz hatta delip geçer: hedefin arkasındakiler de tam hasar alır",
	"kalkan": "HASAR: %150 güç · Yakın dövüş (menzil 110) · Geniş darbe: önündeki herkes tam hasar alır ve 45 birim geri itilir (bosslar itilmez)",
	"mincika": "HASAR: %95 güç · Yakın dövüş (menzil 95) · Vurduğu herkesi hafifçe havalandırıp geri iter; her 3. vuruşta zincir uzayıp çevrendeki herkese çarpar (bosslar havalanmaz)",
	"yinyang": "HASAR: %100 güç · Ateş hızı 1.7sn · Menzil 153 · Tek hedef; her isabette kalkanı en boş oyuncuya (sen dahil, kürenin menzili içinde) gücünün %8'i kadar mana kalkanı · Saldıracak düşman yokken de aynı aralıkla kalkan taşır",
	"pompali": "HASAR: 6 saçma x %42 güç (yakında hepsi isabet eder: %252) · Ateş hızı 1.9sn · Menzil 297 · Ortaya yoğun dar koni, uzakta daha az saçma isabet eder · 7 fişeklik pompa (silah hızı doldurmayı da hızlandırır)",
	"makineli": "HASAR: %40 güç · Ateş hızı şarjör içinde hızlanır (saniyede ~2 → ~12 mermi) · Menzil 180 · 30 mermilik şarjör, ~3,4 sn doldurma (silah hızı doldurmayı da hızlandırır)",
	"civi": "HASAR: %55 güç (basılan her çivi) · 2.4 saniyede bir 9 çivi · Menzil 175 · Yaklaşan kalabalığın yoluna saçılır; çiviler yerde bekler, basanı yaralayıp yavaşlatır",
	"gokkusagi": "HASAR: saniyede %140 güç (0,5 sn'de bir %70) · Menzil 167 · Kesintisiz ışın, ilk düşmanda durur · Işık saçılması: vurduğu düşmanın yakınındaki en çok 3 düşmana yarım hasar",
}


## Karakter stat çubuklarının dilim sayısı (weapon_stat_bars.gd). Silah stat çubukları 2026-12-16'da kaldırıldı.
const STAT_BAR_MAX := 10


static func base_ap_pct(key: String) -> int:
	var m: RegExMatch = RegEx.create_from_string("%(\\d+) güç").search(str(DESCRIPTIONS.get(key, "")))
	return int(m.get_string(1)) if m else 0


static func trait_text(key: String) -> String:
	var id: String = EnchantDefs.trait_of(key)
	var d: Dictionary = EnchantDefs.get_def(id) if id != "" else {}
	if d.is_empty():
		return Loc.pct(Loc.t(str(DESCRIPTIONS.get(key, ""))))
	return "%s: %s" % [str(d.get("name", id)), str(d.get("desc", ""))]


static func is_valid(key: String) -> bool:
	return KEYS.has(key)


static func selected() -> String:
	var k: String = str(GameManager.selected_start_weapon)
	return k if is_valid(k) else DEFAULT_KEY


static func display_name(key: String) -> String:
	return str(NAMES.get(key, key.capitalize()))


static func icon(key: String) -> Texture2D:
	var p: String = str(ICONS.get(key, ""))
	return load(p) as Texture2D if p != "" and ResourceLoader.exists(p) else null


static func menu_icon(key: String) -> Texture2D:
	var p: String = str(MENU_ICONS.get(key, ""))
	if p != "" and ResourceLoader.exists(p):
		return load(p) as Texture2D
	return icon(key)


static func category_label(key: String) -> String:
	return "Yakın Dövüş" if key in MELEE_KEYS else "Menzilli"


static func category_color(key: String) -> Color:
	return UIKit.C_CAT_ATTACK if key in MELEE_KEYS else UIKit.C_CAT_UTILITY
