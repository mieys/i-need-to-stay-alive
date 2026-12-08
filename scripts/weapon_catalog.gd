extends RefCounted
const Loc := preload("res://scripts/localization.gd")


const KEYS := ["dagger", "fire_staff", "lightning_staff", "tabanca", "tuftuf", "tufek", "arcane", "yay", "crossbow", "boomerang", "buz_asasi", "fisek", "pence", "topuz", "uzunkilic", "gokkusagi", "mizrak", "kalkan", "yinyang", "pompali", "makineli"]
const DEFAULT_KEY := "dagger"
const NAMES := {
	"dagger": "Bıçak", "fire_staff": "Ateş Asası", "lightning_staff": "Yıldırım Asası", "tabanca": "Tabanca",
	"tuftuf": "Zehir Asası", "tufek": "Tüfek", "arcane": "Arcane Asası", "yay": "Yay",
	"crossbow": "Arbalet", "boomerang": "Çakram", "buz_asasi": "Buz Asası", "fisek": "Dinamit",
	"pence": "Tırpan", "topuz": "Balyoz", "uzunkilic": "Uzunkılıç", "gokkusagi": "Gökkuşağı Asası", "mizrak": "Mızrak", "kalkan": "Kalkan", "yinyang": "Yin Yang Kitabı", "pompali": "Pompalı Tüfek", "makineli": "Hafif Makineli Tüfek",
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
	"yinyang": "res://assets/weapons/zanaat/yinyang_L1.png",
	"pompali": "res://assets/weapons/pompali/icon.png",
	"makineli": "res://assets/weapons/makineli/icon.png",
}
const MENU_ICONS := {
	"tufek": "res://assets/weapons/yeni/tufek_menu.png",
	"pompali": "res://assets/weapons/pompali/menu.png",
	"makineli": "res://assets/weapons/makineli/menu.png",
}
const MELEE_KEYS := ["dagger", "pence", "topuz", "uzunkilic", "mizrak", "kalkan"]
const DESCRIPTIONS := {
	"dagger": "HASAR: %154 saldırı gücü · Yakın dövüş, hedefin çevresine hafif alan hasarı",
	"fire_staff": "HASAR: saniyede %76 saldırı gücü (alevin değdiği herkese) · Menzil 160 · Sürekli alev püskürtür, 3 sn yakar (saniyede %14)",
	"lightning_staff": "HASAR: saniyede ~%87 saldırı gücü (yaklaşık 0,5 sn'de bir %46) · Menzil 151 · Kesintisiz ışın",
	"tabanca": "HASAR: %115 saldırı gücü · Ateş hızı 1.3sn · Menzil 189 · 6 mermilik şarjör (saldırı hızı doldurmayı da hızlandırır)",
	"tuftuf": "HASAR: %60 saldırı gücü + zehir (saniyede %50, yığılmaz) · Ateş hızı 1.3sn · Menzil 180",
	"tufek": "HASAR: %160 saldırı gücü · Ateş hızı 1.9sn · Menzil 302 · 5 mermilik şarjör (saldırı hızı doldurmayı da hızlandırır)",
	"arcane": "HASAR: %125 saldırı gücü · Ateş hızı 1.4sn · Menzil 151",
	"yay": "HASAR: %85 saldırı gücü · Ateş hızı 1.1sn · Menzil 239 · Ateşten önce ok çeker",
	"crossbow": "HASAR: %99 saldırı gücü · Ateş hızı 1.3sn · Menzil 220",
	"boomerang": "HASAR: %135 saldırı gücü · Ateş hızı 0.5sn · Menzil 150 · Çarptığı ilk düşmandan geri döner; saldırı hızı arttıkça daha hızlı gidip döner",
	"buz_asasi": "HASAR: %60 saldırı gücü · Ateş hızı 1.0sn · Menzil 151 · Her isabet patlayıp alandakileri %30 yavaşlatır, geliştirdikçe hemen dondurur",
	"fisek": "HASAR: %208 saldırı gücü (sadece alan hasarı) · Ateş hızı 3.8sn · Menzil 227",
	"pence": "HASAR: %154 saldırı gücü · Yakın dövüş (menzil 110) · Çift tırpan darbesi, çevresine alan hasarı (80, alandakilere %35)",
	"topuz": "HASAR: %132 saldırı gücü · Yakın dövüş (menzil 120) · Geniş alan hasarı (alandaki diğerlerine %35)",
	"uzunkilic": "HASAR: %120 saldırı gücü · Yakın dövüş (menzil 115) · Geniş savuruş (çevredekilere %70)",
	"mizrak": "HASAR: %120 saldırı gücü · Yakın dövüş (menzil 150) · Düz hatta delip geçer: hedefin arkasındakiler de tam hasar alır",
	"kalkan": "HASAR: %150 saldırı gücü · Yakın dövüş (menzil 110) · Geniş darbe: önündeki herkes tam hasar alır ve 45 birim geri itilir (bosslar itilmez)",
	"yinyang": "HASAR: %125 saldırı gücü · Ateş hızı 1.7sn · Menzil 153 · Tek hedef; her isabette kalkanı en boş oyuncuya (sen dahil, kitabın menzili içinde) saldırı gücünün %15'i kadar mana kalkanı · Saldıracak düşman yokken de aynı aralıkla kalkan taşır",
	"pompali": "HASAR: 6 saçma x %42 saldırı gücü (yakında hepsi isabet eder: %252) · Ateş hızı 1.9sn · Menzil 297 · Ortaya yoğun dar koni, uzakta daha az saçma isabet eder · 7 fişeklik pompa (saldırı hızı doldurmayı da hızlandırır)",
	"makineli": "HASAR: %40 saldırı gücü · Ateş hızı şarjör içinde hızlanır (saniyede ~2 → ~12 mermi) · Menzil 180 · 30 mermilik şarjör, ~3,4 sn doldurma (saldırı hızı doldurmayı da hızlandırır)",
	"gokkusagi": "HASAR: saniyede %140 saldırı gücü (0,5 sn'de bir %70) · Menzil 167 · Kesintisiz ışın, ilk düşmanda durur · Işık saçılması: vurduğu düşmanın yakınındaki en çok 3 düşmana yarım hasar",
}


const STAT_BARS := {
	"dagger": [6, 7, 2, 2],
	"fire_staff": [5, 9, 4, 3],
	"lightning_staff": [6, 8, 3, 3],
	"tabanca": [5, 6, 3, 1],
	"tuftuf": [7, 5, 3, 3],
	"tufek": [8, 3, 5, 1],
	"arcane": [6, 5, 3, 2],
	"yay": [4, 6, 5, 2],
	"crossbow": [5, 6, 4, 2],
	"boomerang": [3, 9, 3, 2],
	"buz_asasi": [3, 7, 6, 9],
	"fisek": [9, 2, 4, 3],
	"pence": [8, 5, 5, 1],
	"topuz": [6, 4, 5, 3],
	"uzunkilic": [6, 5, 5, 2],
	"mizrak": [6, 5, 4, 1],
	"kalkan": [4, 4, 10, 3],
	"yinyang": [4, 4, 6, 10],
	"pompali": [9, 5, 3, 1],
	"makineli": [3, 10, 2, 1],
	"gokkusagi": [7, 7, 4, 6],
}
const STAT_BAR_MAX := 10


static func stat_bars(key: String) -> Array:
	return (STAT_BARS.get(key, [5, 5, 5, 5]) as Array).duplicate()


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
