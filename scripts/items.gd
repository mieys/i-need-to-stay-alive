class_name Items
const Loc := preload("res://scripts/localization.gd") ## dil desteği: Loc.t / Loc.pct (madde 446)

## EŞYA SİSTEMİ (kullanıcının tasarımı, 2026-10-02 - "İtem sistemi yeni.zip": item.txt + iem fiyatlandırmaları.txt).
## Üç kademe: 1 = Parça (temel malzeme), 2 = Epik, 3 = Efsanevi. Epik/efsanevi eşyalar TARİFLE (alt kademe parçalarından)
## üretilir; eşyanın fiyatı tarifindeki parçaların fiyatlarının TOPLAMIDIR ve sahip olunan parçalar (tarifin içindeki
## epiklerin parçaları dahil, özyinelemeli) satın alırken TÜKETİLİP fiyattan düşülür (bkz. plan_purchase).
## Soru-cevapla netleşenler (hafıza: project-new-item-system-2026-10-02):
##  - Slotlar ayrı havuzlar: parça = seviye başına 1 (player.get_max_item_slots), epik en fazla 10, efsanevi en fazla 6 (madde 875, 2026-12-02: 5 -> 6).
##  - Efsaneviler tekil (aynısından ikincisi alınamaz). Sandıklardan sadece parça çıkar, eski Tier1-4 güç çarpanı yok.
##  - 2026-10-14 (kullanıcı: "her epik itemden sadece 1 tane alınabilsin"): EPİKLER de tekil. Parçalar (1. kademe) hâlâ istenildiği kadar. Efsanevi tarifi aynı epikten
##    İKİ ister (ör. 2 Yenilenme Özütü): sahip olunan 1 tane tüketilir, ikincisi tarif fiyatıyla birlikte satın alınır (plan_purchase) - kural SATIN ALINAN eşyaya bakar.
##  - Fiyatlar belgedeki gibi (seyyar satıcının zaman ölçeklemesi kaldırıldı).
##
## "stats" anahtarları player.gd'deki AYNI isimli değişkenlere eklenir (player.gd _apply_item_stats - dodge_chance /
## max_health / shield_pen_percent özel, gerisi genel set/get). Pasif metni "passive"; pasiflerin kodu player.gd
## ITEM PASİFLERİ bloğunda ve weapon.gd'de has_item(<anahtar>) ile.
## Yeni stat: heal_shield_power (İyileştirme ve Kalkan Gücü) - oyuncunun sağladığı tüm can/kalkanı güçlendirir.
## item_shield_regen_flat = saniyede kalkan (Savaş Kalkanı yarısını alır), item_health_regen = 5 saniyede toplam can (her saniye beşte biri, madde 476).

const WeaponCatalogScript := preload("res://scripts/weapon_catalog.gd")
const KADEME_PARCA := 1
const KADEME_EPIK := 2
const KADEME_EFSANEVI := 3
const KADEME_NAMES := ["Parça", "Epik", "Efsanevi"]
const EPIC_SLOT_LIMIT := 10
const LEGENDARY_SLOT_LIMIT := 6 ## madde 875 (kullanıcı 2026-12-02: "item alma sınırı 6 olacak"); HUD efsanevi paneli 2x3 = 6 yuva
const SELL_REFUND_RATIO := 0.5 ## 2026-10-12: %70 -> %50 (kullanıcı: sandıktan çıkan eşyaların satış bedeli; envanter satışı + sandık kartı SAT aynı oran)
const ICON_DIR := "res://assets/items/"

## Arkadaşlarına can/kalkan verebilen karakterler (roster id) - Işığın Muhafızı Parşomeni yalnız bunlara çıkar:
## Oakley (Q/E müttefik iyileştirme + kalkan), Melek (Q iyileştirme + pasif), Shaman (Kalkan Totemi).
const ALLY_SUPPORT_CHARS := [2, 10, 12]

const DEFS := {
	## ------------------------------------------------------------------ 1. kademe: Parçalar
	"kanli_yakut": {"name": "Kanlı Yakut", "kademe": 1, "cost": 330, "recipe": [],
		"stats": {"max_health": 50.0, "damage_bonus": 5.0}},
	"yasam_kristali": {"name": "Yaşam Kristali", "kademe": 1, "cost": 270, "recipe": [],
		"stats": {"max_health": 80.0, "item_health_regen": 3.0}}, ## 2026-10-11: can yenilenmesi x3 (1 -> 3)
	"ceviklik_yuzugu": {"name": "Ok Tüyü", "kademe": 1, "cost": 300, "recipe": [],
		"stats": {"item_fire_rate_percent": 0.10}},
	"kutsal_tilsim": {"name": "Kutsal Tılsım", "kademe": 1, "cost": 250, "recipe": [],
		"stats": {"heal_shield_power": 0.05}},
	"bile_tasi": {"name": "Bile Taşı", "kademe": 1, "cost": 350, "recipe": [],
		"stats": {"damage_bonus": 10.0}},
	## görünen ad "Işık Parçacığı" -> "Işık Küresi" (madde 432): para birimi "parçacık" ve kademe adı "PARÇA" ile karışıyordu (anahtar aynı)
	"isik_parcacigi": {"name": "Işık Küresi", "kademe": 1, "cost": 250, "recipe": [],
		"stats": {"item_shield_power_flat": 40.0, "item_shield_regen_flat": 0.5}},
	"kan_disi": {"name": "Kan Dişi", "kademe": 1, "cost": 280, "recipe": [],
		"stats": {"damage_bonus": 3.0, "lifesteal_percent": 0.03}},
	"tecrube_kitabi": {"name": "Tecrübe Kitabı", "kademe": 1, "cost": 290, "recipe": [],
		"stats": {"luck": 1.0, "exp_gain_percent": 0.05}},
	"ayakkabi_bagcigi": {"name": "Deri Çizmeler", "kademe": 1, "cost": 260, "recipe": [],
		"stats": {"item_speed_percent": 0.04, "dodge_chance": 0.04}},
	"kol_saati": {"name": "Büyücünün Cübbesi", "kademe": 1, "cost": 280, "recipe": [],
		"stats": {"cooldown_reduction_percent": 0.05}},
	"tornavida": {"name": "Tornavida", "kademe": 1, "cost": 320, "recipe": [],
		"stats": {"damage_bonus": 5.0, "shield_pen_percent": 0.05}},

	## ------------------------------------------------------------------ 2. kademe: Epik eşyalar
	"kemik_kolye": {"name": "Kemik Kolye", "kademe": 2, "cost": 600,
		"recipe": ["kanli_yakut", "yasam_kristali"],
		"stats": {"max_health": 80.0, "damage_bonus": 5.0},
		"passive": "Yetenek kullandıktan sonraki ilk 6 saldırı (bütün silahlar) %5 saldırı gücü + 10 fazladan hasar verir. (10 sn bekleme süresi)"},
	"suikastci_kamasi": {"name": "Suikastçı Kaması", "kademe": 2, "cost": 630,
		"recipe": ["bile_tasi", "kol_saati"],
		"stats": {"damage_bonus": 10.0, "cooldown_reduction_percent": 0.06}},
	"ruh_emici": {"name": "Ruh Emici", "kademe": 2, "cost": 630,
		"recipe": ["bile_tasi", "kan_disi"],
		"stats": {"damage_bonus": 8.0, "lifesteal_percent": 0.06},
		"passive": "Her 10 öldürmede 1 can yenilersin."},
	"keskin_goz_hanceri": {"name": "Keskin Göz Hançeri", "kademe": 2, "cost": 650,
		"recipe": ["ceviklik_yuzugu", "bile_tasi"],
		"stats": {"damage_bonus": 8.0, "crit_chance_bonus": 0.08}},
	"ruzgar_eldiveni": {"name": "Rüzgar Eldiveni", "kademe": 2, "cost": 650,
		"recipe": ["ceviklik_yuzugu", "bile_tasi"],
		"stats": {"item_fire_rate_percent": 0.10, "item_flat_hit_damage": 5.0},
		"passive": "Saldırıların fazladan 5 hasar verir."},
	"zirh_soken_hancer": {"name": "Zırh Söken Hançer", "kademe": 2, "cost": 670,
		"recipe": ["tornavida", "bile_tasi"],
		"stats": {"damage_bonus": 10.0, "shield_pen_percent": 0.08},
		"passive": "%8 Kalkan Delme."},
	"savascinin_kilici": {"name": "Savaşçının Kılıcı", "kademe": 2, "cost": 700,
		"recipe": ["bile_tasi", "bile_tasi"],
		"stats": {"damage_bonus": 15.0, "item_damage_mult_bonus": 0.04},
		"passive": "%4 hasar kazandırır."},
	"sarsilmaz_kabuk": {"name": "Sarsılmaz Kabuk", "kademe": 2, "cost": 750,
		"recipe": ["isik_parcacigi", "isik_parcacigi", "kutsal_tilsim"],
		"stats": {"item_shield_power_flat": 60.0, "item_shield_regen_flat": 1.0, "item_shield_regen_percent": 0.10},
		"passive": "Mana kalkanı yenilenme hızı %10 artar."},
	"kirilmaz_irade": {"name": "Kırılmaz İrade", "kademe": 2, "cost": 770,
		"recipe": ["isik_parcacigi", "isik_parcacigi", "yasam_kristali"],
		"stats": {"item_shield_regen_flat": 1.0, "item_shield_regen_percent": 0.10},
		"passive": "Her hasar aldığında 2 mana kalkanı yenilersin."},
	"aura_kristali": {"name": "Aura Kristali", "kademe": 2, "cost": 780,
		"recipe": ["isik_parcacigi", "kol_saati", "kutsal_tilsim"],
		"stats": {"item_shield_power_flat": 20.0, "item_shield_regen_flat": 1.0, "item_shield_delay_reduction": 0.5},
		"passive": "Mana kalkanı yenilenme bekleme süresi 0.5 saniye azalır."},
	"lutuf_madalyonu": {"name": "Lütuf Madalyonu", "kademe": 2, "cost": 780,
		"recipe": ["kutsal_tilsim", "kutsal_tilsim", "kol_saati"],
		"stats": {"heal_shield_power": 0.08, "cooldown_reduction_percent": 0.05}},
	"yenilenme_ozutu": {"name": "Yenilenme Özütü", "kademe": 2, "cost": 790,
		"recipe": ["yasam_kristali", "yasam_kristali", "kutsal_tilsim"],
		"stats": {"max_health": 110.0, "item_health_regen": 3.0, "item_vitamin_regen_bonus": 6.0}, ## 2026-10-11: x3 (1 -> 3, pasif 2 -> 6)
		"passive": "Hasar almak 6 saniye boyunca 6 can yenilenmesi kazandırır."},
	"olum_esigi": {"name": "Ölüm Eşiği", "kademe": 2, "cost": 830,
		"recipe": ["isik_parcacigi", "isik_parcacigi", "kanli_yakut"],
		"stats": {"item_shield_power_flat": 90.0},
		"passive": "Canın %30'un altına düştüğünde anında maksimum mana kalkanının %20'sini yenilersin. (120 sn bekleme süresi)"},
	"kizil_hasat": {"name": "Kızıl Hasat", "kademe": 2, "cost": 840,
		"recipe": ["kan_disi", "yasam_kristali", "tecrube_kitabi"],
		"stats": {"lifesteal_percent": 0.05},
		"passive": "Bir birimi katlettiğinde %10 şansla eksik canının %1'ini yenilersin."},
	## 2026-10-10 kullanıcının "Yeni eşyalar.txt"i: TARİFSİZ (kullanıcı: "tarifsiz, düz fiyat") - satıcıdan doğrudan alınır, parça tüketmez.
	## Fiyatları kullanıcı vermedi (benim seçimim, güce göre).
	"savasci_bileyi": {"name": "Savaşçı Bileyi", "kademe": 2, "cost": 800, "recipe": [],
		"stats": {"damage_bonus": 15.0, "item_ap_percent": 0.05},
		"passive": "Saldırı gücünü %5 arttırır."},

	## ------------------------------------------------------------------ 2026-11-08 "Yeni_Esyalar.zip": 7 epik + 4 efsanevi (madde 486). Epikler TARİFSİZ düz fiyat (Savaşçı Bileyi gibi; fiyatları kullanıcı vermedi - güce göre benim seçimim),
	## efsaneviler çiftinin epiğini içeren tarifle (fiyat = bileşen toplamı). "weapon_class": eşya yalnız sahip olunan 3 silahın HEPSİ o türdeyken çıkar/alınır (Items.weapon_gate_ok).
	"vampir_disleri": {"name": "Vampir Dişleri", "kademe": 2, "cost": 700, "recipe": [],
		"stats": {"crit_chance_bonus": 0.06, "item_crit_damage_bonus": 0.10},
		"passive": "Kritik vuruşlar %10 ihtimalle 5 can yeniler."},
	"urkek_yurek": {"name": "Ürkek Yürek", "kademe": 2, "cost": 700, "recipe": [],
		"stats": {"max_health": 120.0},
		"passive": "Canın %25 altına düştüğünde 50 hareket hızı kazanırsın, hareket hızı yavaşça kaybolur. (60 sn bekleme süresi)"},
	"kan_damlasi_kolyesi": {"name": "Kan Damlası Kolyesi", "kademe": 2, "cost": 720, "recipe": [],
		"stats": {"lifesteal_percent": 0.06, "damage_bonus": 5.0},
		"passive": "Canın %50 altındayken %0,2 can emme kazanırsın."},
	"kackinin_cizmeleri": {"name": "Kaçkının Çizmeleri", "kademe": 2, "cost": 650, "recipe": [],
		"stats": {"item_speed_percent": 0.05, "dodge_chance": 0.03},
		"passive": "Bir boss yaşarken %5 hareket hızı ve %3 sıvışma daha kazanırsın."},
	"haydut_kesesi": {"name": "Haydut Kesesi", "kademe": 2, "cost": 700, "recipe": [],
		"stats": {"luck": 3.0, "damage_bonus": 10.0},
		"passive": "Öldürdüğün her 10 düşman başına 5 altın kazanırsın."},
	"gladyator_eldivenleri": {"name": "Gladyatör Eldivenleri", "kademe": 2, "cost": 700, "recipe": [], "weapon_class": "melee",
		"stats": {"damage_bonus": 8.0, "item_fire_rate_percent": 0.05, "item_melee_mult_bonus": 0.10},
		"passive": "Yakın dövüş hasarını %10 arttırır. (Sahip olduğun 3 silahın hepsi yakın dövüşse ortaya çıkar.)"},
	"avci_oklugu": {"name": "Avcı Okluğu", "kademe": 2, "cost": 700, "recipe": [], "weapon_class": "ranged",
		"stats": {"damage_bonus": 8.0, "item_fire_rate_percent": 0.05, "item_ranged_mult_bonus": 0.10},
		"passive": "Menzilli silah hasarını %10 arttırır. (Sahip olduğun 3 silahın hepsi menzilliyse ortaya çıkar.)"},

	## ------------------------------------------------------------------ 3. kademe: Efsanevi eşyalar
	## 2026-10-18 (kullanıcı: "toplanan exp başına hız veren iteme: %1 -> %0.5, efsaneviye dönüştür, temel statlarını biraz yükselt"): Ruhların Maskesi eskiden EPİKTİ
	## (Tecrübe Kitabı + Deri Çizmeler + Çeviklik Yüzüğü, +%10 EXP, orb başına %1 hız). Şimdi efsanevi: eski tarif + Rüzgar Eldiveni + 2. Tecrübe Kitabı (fiyat = bileşen toplamı),
	## +%20 EXP ve +%5 hareket hızı, orb başına %1 hız ama her orbun kendi süresiyle (yeni orb eskisini YENİLEMEZ; player.gd ITEM_FLOW_PER_ORB, _item_flow_tick).
	## Bileşen olarak kullanan 3 efsanevinin tarifi (Ninja'nın El Kitabı, Son Şans,
	## Bilgenin Pusulası) açık parçalarına çevrildi - bileşen alt kademe olmak zorunda (test_defs_are_consistent) ve fiyatları DEĞİŞMEDİ.
	"ruhlarin_akisi": {"name": "Ruhların Maskesi", "kademe": 3, "cost": 1790,
		"recipe": ["ruzgar_eldiveni", "tecrube_kitabi", "tecrube_kitabi", "ayakkabi_bagcigi", "ceviklik_yuzugu"],
		"stats": {"exp_gain_percent": 0.20, "item_speed_percent": 0.05},
		"passive": "Topladığın her EXP orbı %1 hareket hızı kazandırır, 4 saniyede azalarak kaybolur. Birikir; her orbun süresi kendi başına işler (yeni orb öncekini yenilemez)."},
	"anka_kusunun_kalbi": {"name": "Anka Kuşunun Kalbi", "kademe": 3, "cost": 1850,
		"recipe": ["yenilenme_ozutu", "yenilenme_ozutu", "yasam_kristali"],
		"stats": {"max_health": 200.0, "item_health_regen": 15.0}, ## 2026-10-11: x3 (5 -> 15)
		"passive": "Canın %40'ın altına düştüğünde can yenilenmen 2 katına çıkar."},
	"ilidaricin_kilici": {"name": "Ilıdaric'in Kılıcı", "kademe": 3, "cost": 1950,
		"recipe": ["ruzgar_eldiveni", "savascinin_kilici", "ceviklik_yuzugu", "ceviklik_yuzugu"],
		"stats": {"item_fire_rate_percent": 0.25, "damage_bonus": 15.0},
		"passive": "Her silahının 8. saldırısı 2 kez tetiklenir (2 kez ateş eder)."},
	"canavarlastirma_ozutu": {"name": "Canavarlaştırma Özütü", "kademe": 3, "cost": 1970,
		"recipe": ["ruzgar_eldiveni", "savascinin_kilici", "ceviklik_yuzugu", "tornavida"],
		"stats": {"damage_bonus": 10.0, "item_fire_rate_percent": 0.15},
		"passive": "Saldırıların hedefin mevcut canının %2'si kadar fazladan hasar verir (elitlere ve bosslara en fazla 40)."},
	"son_felaket_pencesi": {"name": "Son Felaket Pençesi", "kademe": 3, "cost": 2000,
		"recipe": ["keskin_goz_hanceri", "keskin_goz_hanceri", "savascinin_kilici"],
		"stats": {"damage_bonus": 35.0, "crit_chance_bonus": 0.20, "item_crit_damage_bonus": 0.5}}, ## cila A7: "Kritik hasar sınırını aşabilir" pasifi silindi (kodda böyle bir sınır yok, etkisi yalnız stat satırları)
	"kabuk_delen": {"name": "Kabuk Delen", "kademe": 3, "cost": 2010,
		"recipe": ["zirh_soken_hancer", "savascinin_kilici", "tornavida", "tornavida"],
		"stats": {"damage_bonus": 25.0, "shield_pen_percent": 0.20},
		"passive": "%20 Kalkan Delme."},
	"kralin_kadehi": {"name": "Kral'ın Kadehi", "kademe": 3, "cost": 2010,
		"recipe": ["kemik_kolye", "yenilenme_ozutu", "tecrube_kitabi", "kanli_yakut"],
		"stats": {"max_health": 220.0, "damage_bonus": 10.0},
		"passive": "Çevrende ölen her 40 düşman başına kalıcı olarak 1 can kazanırsın."},
	"ninjanin_el_kitabi": {"name": "Ninja'nın El Kitabı", "kademe": 3, "cost": 2020,
		"recipe": ["ruzgar_eldiveni", "tecrube_kitabi", "ayakkabi_bagcigi", "ceviklik_yuzugu", "ayakkabi_bagcigi", "ayakkabi_bagcigi"], ## eski: Rüzgar Eldiveni + Ruhların Maskesi (epikti) + 2 Deri Çizme
		"stats": {"item_fire_rate_percent": 0.30, "item_speed_percent": 0.10, "dodge_chance": 0.05},
		"passive": "Yaratıkların içinden geçebilirsin."},
	"zamanbukenin_eldiveni": {"name": "Zamanbükenin Eldiveni", "kademe": 3, "cost": 2060,
		"recipe": ["ruzgar_eldiveni", "suikastci_kamasi", "lutuf_madalyonu"],
		"stats": {"damage_bonus": 10.0, "item_fire_rate_percent": 0.15, "cooldown_reduction_percent": 0.10},
		"passive": "Saldırıların temel yeteneklerinin (Q, E) kalan bekleme süresini %3 azaltır (saniyede en çok 4 kez)."},
	"isigin_muhafizi": {"name": "Işığın Muhafızı Parşomeni", "kademe": 3, "cost": 2060,
		"recipe": ["lutuf_madalyonu", "savascinin_kilici", "kutsal_tilsim", "kanli_yakut"],
		"stats": {"damage_bonus": 15.0, "heal_shield_power": 0.10},
		"passive": "İyileştirme ve mana kalkanı sağladığın arkadaşın 6 saniyeliğine %15 saldırı hızı ve 5 saldırı gücü kazanır.",
		"support_only": true},
	"zaman_kiran": {"name": "Gündüz ve Gece", "kademe": 3, "cost": 2060,
		"recipe": ["savascinin_kilici", "olum_esigi", "kol_saati", "isik_parcacigi"],
		"stats": {"damage_bonus": 25.0, "item_shield_power_flat": 50.0},
		"passive": "Canın 10'un altına düştüğünde 1 saniyeliğine ölümsüz olursun ve görüş alanındaki tüm yaratıklar (bosslar dahil) 5 saniye donar. (120 sn bekleme süresi)"},
	"astral_zirh_ozu": {"name": "Astral Zırh Özü", "kademe": 3, "cost": 2080,
		"recipe": ["aura_kristali", "kirilmaz_irade", "kol_saati", "kutsal_tilsim"],
		"stats": {"item_shield_power_flat": 120.0, "item_shield_regen_flat": 2.0, "cooldown_reduction_percent": 0.10,
			"item_shield_delay_reduction": 1.0},
		"passive": "Mana kalkanı yenilenme bekleme süresi 1 saniye azalır."},
	"kan_aglayan": {"name": "Kan Ağlayan", "kademe": 3, "cost": 2080,
		"recipe": ["ruh_emici", "savascinin_kilici", "sarsilmaz_kabuk"],
		"stats": {"damage_bonus": 30.0, "lifesteal_percent": 0.08},
		"passive": "Canın doluyken can çalmadan gelen canlar mana kalkanına eklenir."},
	"gunesin_iradesi": {"name": "Güneşin İradesi", "kademe": 3, "cost": 2130,
		"recipe": ["savascinin_kilici", "olum_esigi", "kemik_kolye"],
		"stats": {"max_health": 100.0, "damage_bonus": 20.0},
		"passive": "Canın %20'nin altına düştüğünde anında saldırı gücünün %250'si kadar mana kalkanı ve 6 saniyede yenilenen %25 can kazanırsın. (120 sn bekleme süresi)"},
	"son_sans": {"name": "Son Şans", "kademe": 3, "cost": 2130,
		"recipe": ["tecrube_kitabi", "ayakkabi_bagcigi", "ceviklik_yuzugu", "savascinin_kilici", "tecrube_kitabi", "tecrube_kitabi"], ## eski: Ruhların Maskesi (epikti) + Savaşçının Kılıcı + 2 Tecrübe Kitabı
		"stats": {"damage_bonus": 25.0, "luck": 10.0},
		"passive": "Her 1 şans başına 1 saldırı gücü kazanırsın."},
	"azrailin_gozu": {"name": "Azrail'in Gözü", "kademe": 3, "cost": 2330,
		"recipe": ["keskin_goz_hanceri", "savascinin_kilici", "suikastci_kamasi", "bile_tasi"],
		"stats": {"damage_bonus": 35.0},
		"passive": "Her yaratığa ilk vuruşun garanti kritik vurur ve fazladan saldırı gücünün %20'si kadar hasar verir."},
	## 2026-10-10 "Yeni eşyalar.txt" efsanevileri (başta TARİFSİZ düz fiyattı; 2026-10-17'de kullanıcı isteğiyle özelliklerine uygun alt parça tarifleri verildi, fiyat = bileşen toplamı); pasif kodları player.gd (anka/ahenk/ap yüzdesi/can emme/sıvışma sınırı).
	"sifa_feneri": {"name": "Şifa Feneri", "kademe": 3, "cost": 2320,
		"recipe": ["yenilenme_ozutu", "sarsilmaz_kabuk", "lutuf_madalyonu"], ## can + kalkan + iyileştirme gücü (eski düz fiyat 2300)
		"stats": {"max_health": 250.0, "item_shield_power_flat": 100.0},
		"passive": "%25 İyileştirme ve Mana Kalkanı Gücü kazandırır."},
	"anka_muhru": {"name": "Tanrının Eli", "kademe": 3, "cost": 2450,
		"recipe": ["kemik_kolye", "olum_esigi", "kirilmaz_irade", "isik_parcacigi"], ## can + ölüm eşiği + kalkan (dirilişte tam can ve kalkan)
		"stats": {"damage_bonus": 20.0, "max_health": 100.0},
		"passive": "Katledildiğinde anında tam can ve mana kalkanıyla yeniden dirilirsin. (180 sn bekleme süresi)"},
	"bilgenin_pusulasi": {"name": "Bilgenin Pusulası", "kademe": 3, "cost": 2250,
		"recipe": ["tecrube_kitabi", "ayakkabi_bagcigi", "ceviklik_yuzugu", "yenilenme_ozutu", "kol_saati", "kanli_yakut"], ## EXP + can + bekleme azaltma (eski: Ruhların Maskesi (epikti) + Yenilenme Özütü + Cübbe + Yakut)
		"stats": {"max_health": 150.0, "cooldown_reduction_percent": 0.10, "exp_gain_percent": 0.20, "item_pickup_range_percent": 1.0},
		"passive": "Nesne ve eşya toplama menzilini 2 katına çıkarır."},
	"ruzgar_yuruyen_cizmeleri": {"name": "Rüzgâr Yürüyen Çizmeleri", "kademe": 3, "cost": 2410,
		"recipe": ["ayakkabi_bagcigi", "ruzgar_eldiveni", "savascinin_kilici", "savasci_bileyi"], ## sıvışma/hız + saldırı hızı + saldırı gücü (eski düz fiyat 2400)
		"stats": {"damage_bonus": 15.0, "item_fire_rate_percent": 0.15, "dodge_chance": 0.10, "item_speed_percent": 0.05},
		"passive": "Maksimum sıvışma sınırını %40'tan %50'ye çıkarır."},
	"kanli_bicer": {"name": "Kan Madalyonu", "kademe": 3, "cost": 2400,
		"recipe": ["kanli_yakut", "kemik_kolye", "kizil_hasat", "ruh_emici"], ## can çalma + saldırı gücü
		"stats": {"damage_bonus": 25.0, "lifesteal_percent": 0.10, "item_extra_lifesteal": 0.01},
		"passive": "%1 Can Emme kazandırır."},
	"ahenk_bastiyonu": {"name": "Ahenk Cevheri", "kademe": 3, "cost": 2400,
		"recipe": ["sarsilmaz_kabuk", "aura_kristali", "kemik_kolye", "yasam_kristali"], ## kalkan + can (pasif: azami canın %30'u kalkan)
		"stats": {"item_shield_power_flat": 250.0, "shield_protection_bonus": 0.08},
		"passive": "Azami canının %30'u kadar ilave mana kalkanı kazandırır."},
	"kiyamet_bicagi": {"name": "Kıyamet Bıçağı", "kademe": 3, "cost": 2520,
		"recipe": ["savasci_bileyi", "savascinin_kilici", "zirh_soken_hancer", "bile_tasi"], ## saldırı gücü + AP yüzdesi (eski düz fiyat 2600)
		"stats": {"damage_bonus": 40.0, "item_ap_percent": 0.25},
		"passive": "Saldırı gücünü %25 arttırır."},
	"aegisin_muhafizi": {"name": "Aegis'in Sonsuz Muhafızı", "kademe": 3, "cost": 2360,
		"recipe": ["sarsilmaz_kabuk", "olum_esigi", "aura_kristali"],
		"stats": {"item_shield_power_flat": 250.0, "item_shield_regen_flat": 1.5},
		"passive": "Mana kalkanın %40'ın altına düştüğünde (savaştayken de) her saniye maksimum mana kalkanının %1'ini kazanırsın."},
	"kan_kapani": {"name": "Kan Kapanı", "kademe": 3, "cost": 2050,
		"recipe": ["vampir_disleri", "keskin_goz_hanceri", "savascinin_kilici"], ## kritik oran/hasar + saldırı gücü
		"stats": {"damage_bonus": 15.0, "crit_chance_bonus": 0.10, "item_crit_damage_bonus": 0.20},
		"passive": "Bir düşmana kritik vuruş yaptığında %20 ihtimalle o kritik vuruşla verdiğin hasarın %5'i kadar can yenilersin."},
	"haydut_kralinin_taci": {"name": "Haydut Kralının Tacı", "kademe": 3, "cost": 2080,
		"recipe": ["haydut_kesesi", "tecrube_kitabi", "tecrube_kitabi", "savasci_bileyi"], ## şans + saldırı gücü
		"stats": {"luck": 10.0, "damage_bonus": 20.0},
		"passive": "Öldürdüğün her düşman için 1 altın kazanırsın."},
	"barbar_kralin_migferi": {"name": "Barbar Kralın Miğferi", "kademe": 3, "cost": 2050, "weapon_class": "melee",
		"recipe": ["gladyator_eldivenleri", "savascinin_kilici", "ruzgar_eldiveni"],
		"stats": {"damage_bonus": 20.0, "item_fire_rate_percent": 0.12, "item_melee_mult_bonus": 0.18},
		"passive": "Yakın silah hasarını %18 arttırır. (Sahip olduğun 3 silahın hepsi yakın dövüşse ortaya çıkar.)"},
	"kralice_andrea_kitabi": {"name": "Kraliçe Andrea'nın Kitabı", "kademe": 3, "cost": 1710,
		"recipe": ["savasci_bileyi", "kol_saati", "kol_saati", "bile_tasi"], ## saldırı gücü + bekleme azaltma (fiyat = bileşen toplamı)
		"stats": {"damage_bonus": 40.0, "cooldown_reduction_percent": 0.20},
		"passive": "Yeteneklerin (Q, E, R, F) verdiği hasar %30 artar."}, ## cila A13: enemy.gd yuvaları ["q", "e", "r", "f"]
	"gok_kartalin_kanatlari": {"name": "Gök Kartalın Kanatları", "kademe": 3, "cost": 2050, "weapon_class": "ranged",
		"recipe": ["avci_oklugu", "savascinin_kilici", "ruzgar_eldiveni"],
		"stats": {"damage_bonus": 20.0, "item_fire_rate_percent": 0.12, "item_ranged_mult_bonus": 0.18},
		"passive": "Menzilli silah hasarını %18 arttırır. (Sahip olduğun 3 silahın hepsi menzilliyse ortaya çıkar.)"},
}

## Dükkanda/envanterde sabit sıra: kademe, sonra fiyat.
const KEYS: Array = [
	"kutsal_tilsim", "isik_parcacigi", "ayakkabi_bagcigi", "yasam_kristali", "kol_saati", "kan_disi", "tecrube_kitabi",
	"ceviklik_yuzugu", "tornavida", "kanli_yakut", "bile_tasi",
	"kemik_kolye", "suikastci_kamasi", "ruh_emici", "keskin_goz_hanceri", "ruzgar_eldiveni", "zirh_soken_hancer",
	"savascinin_kilici", "sarsilmaz_kabuk", "kirilmaz_irade", "aura_kristali", "lutuf_madalyonu", "yenilenme_ozutu",
	"olum_esigi", "savasci_bileyi", "kizil_hasat",
	"vampir_disleri", "urkek_yurek", "kan_damlasi_kolyesi", "kackinin_cizmeleri", "haydut_kesesi", "gladyator_eldivenleri", "avci_oklugu",
	"ruhlarin_akisi", "anka_kusunun_kalbi", "ilidaricin_kilici", "canavarlastirma_ozutu", "son_felaket_pencesi", "kabuk_delen",
	"kralin_kadehi", "ninjanin_el_kitabi", "zamanbukenin_eldiveni", "isigin_muhafizi", "zaman_kiran", "astral_zirh_ozu",
	"kan_aglayan", "gunesin_iradesi", "son_sans", "bilgenin_pusulasi", "sifa_feneri", "azrailin_gozu", "aegisin_muhafizi",
	"ruzgar_yuruyen_cizmeleri", "kanli_bicer", "ahenk_bastiyonu", "anka_muhru", "kiyamet_bicagi",
	"kan_kapani", "haydut_kralinin_taci", "barbar_kralin_migferi", "gok_kartalin_kanatlari",
	"kralice_andrea_kitabi",
]

## Stat etiketleri (açıklama metni + ipuçları). percent=true: değer kesir, "%X" yazılır.
const STAT_LABELS := {
	"max_health": ["Can", false], "damage_bonus": ["Saldırı Gücü", false],
	"item_fire_rate_percent": ["Saldırı Hızı", true], "heal_shield_power": ["İyileştirme ve Mana Kalkanı Gücü", true],
	"item_shield_power_flat": ["Mana Kalkanı", false], "item_shield_regen_flat": ["Mana Kalkanı Yenilenmesi", false],
	"item_shield_regen_percent": ["Mana Kalkanı Yenilenme Hızı", true], "item_health_regen": ["Can Yenilenmesi", false],
	"lifesteal_percent": ["Can Çalma", true], "luck": ["Şans", false], "exp_gain_percent": ["EXP Kazanımı", true],
	"item_speed_percent": ["Hareket Hızı", true], "dodge_chance": ["Sıvışma", true],
	"cooldown_reduction_percent": ["Bekleme Süresinde Azalma", true], "shield_pen_percent": ["Kalkan Delme", true],
	"crit_chance_bonus": ["Kritik Şansı", true], "item_crit_damage_bonus": ["Kritik Hasarı", true], "shield_protection_bonus": ["Mana Kalkanı Soğurma", true],
}
## Pasifin kendisi olan (açıklamada stat satırı olarak tekrar yazılmayan) statlar.
const PASSIVE_ONLY_STATS := ["item_flat_hit_damage", "item_damage_mult_bonus", "item_melee_mult_bonus", "item_ranged_mult_bonus",
	"item_vitamin_regen_bonus", "item_shield_delay_reduction", "item_ap_percent", "item_extra_lifesteal", "item_pickup_range_percent"]


static func get_def(key: String) -> Dictionary:
	return Loc.localized("it:" + key, DEFS.get(key, {})) ## ad + pasif seçili dilde (madde 446)


static func kademe(key: String) -> int:
	return int(get_def(key).get("kademe", 1))


static func cost(key: String) -> int:
	return int(get_def(key).get("cost", 0))


## Aynı 1. kademe PARÇANIN sahip olunan her kopyası bir sonrakinin fiyatını +%10 artırır, en çok x2 (2026-10-19 maç analizi: tek oyuncu
## altını toplayıp 14 Tornavida + 9 Bile Taşı gibi aynı ucuz parçayı sabit fiyattan sınırsız yığıp doğrusal güce çeviriyordu).
## Epik/efsanevi eşyalar zaten tekil, tarifli alımlarda sahip olunan parça tüketildiği için bu çarpan yalnızca doğrudan parça alımında geçerli.
const PART_REPEAT_STEP := 0.10
const PART_REPEAT_MAX := 1.0
## 2026-10-20 denge turu (BALANCE_REV 95): aynı parçadan en fazla bu kadar kopya (fiyat tavanı x2 tek başına yetmedi: 49 dk'lık koşuda tek oyuncu 44 bin altın toplayıp
## 12 Tornavida + 8 Çeviklik + 8 Bile Taşı + 8 Çizme yığdı; slot sayısı = seviye, yani 64 parça). Sandık ödülü de bu kapıdan geçer (chest_menu has_slots).
const PART_MAX_COPIES := 6


## Bu parçadan `owned` içinde kaç kopya var (1. kademe, tarifsiz değilse 0).
static func part_copies(key: String, owned: Array) -> int:
	if kademe(key) != 1 or not recipe(key).is_empty():
		return 0
	var n: int = 0
	for e in owned:
		if str((e as Dictionary).get("key", "")) == key:
			n += 1
	return n


## Fiyat çarpanı (1.0 = artış yok).
static func repeat_mult(key: String, owned: Array) -> float:
	return 1.0 + minf(PART_REPEAT_MAX, PART_REPEAT_STEP * float(part_copies(key, owned)))


## Parçanın şu anki (artışlı) fiyatı; indirim (apply_shop_discount) bunun ÜSTÜNE uygulanır.
static func part_cost(key: String, owned: Array) -> int:
	return int(round(float(cost(key)) * repeat_mult(key, owned)))


static func recipe(key: String) -> Array:
	return get_def(key).get("recipe", [])


static func item_name(key: String) -> String:
	return str(get_def(key).get("name", key.capitalize()))


static func icon_path(key: String) -> String:
	return ICON_DIR + key + ".png"


static func icon(key: String) -> Texture2D:
	var p: String = icon_path(key)
	return load(p) as Texture2D if ResourceLoader.exists(p) else null


static func is_support_only(key: String) -> bool:
	return bool(get_def(key).get("support_only", false))


## Silah türü koşulu (madde 486): "weapon_class" "melee" / "ranged" olan eşya yalnız sahip olunan WEAPON_GATE_COUNT (3 = oyuncunun silah sınırı) silahın
## HEPSİ o türdeyken çıkar/alınır. Yakın dövüş = WeaponCatalogScript.MELEE_KEYS, gerisi menzilli. Eşya alındıktan sonra silah değişse de elde kalır.
const WEAPON_GATE_COUNT := 3
static func weapon_gate_ok(key: String) -> bool:
	var cls: String = str(DEFS.get(key, {}).get("weapon_class", ""))
	if cls == "":
		return true
	var ws: Array = GameManager.owned_weapons
	if ws.size() < WEAPON_GATE_COUNT:
		return false
	for w in ws:
		var is_melee: bool = WeaponCatalogScript.MELEE_KEYS.has(str((w as Dictionary).get("key", "")))
		if is_melee != (cls == "melee"):
			return false
	return true


## Bu karakterin/silah dizilimiyle bu eşya havuza girebilir mi (destekçi eşyası + silah türü koşulu).
static func is_available(key: String, char_id: int) -> bool:
	if is_support_only(key) and not is_ally_support_char(char_id):
		return false
	return weapon_gate_ok(key)


static func is_ally_support_char(char_id: int) -> bool:
	return ALLY_SUPPORT_CHARS.has(char_id)


## Bu eşyanın içine girdiği (bir üst kademe) eşyalar - "Yükseltmeleri" satırı için.
static func builds_into(key: String) -> Array:
	var out: Array = []
	for k in KEYS:
		if (recipe(k) as Array).has(key) and not out.has(k):
			out.append(k)
	return out


## Stat satırları + pasif: "+50 Can\n+5 Saldırı Gücü\n\nPasif: ..."
static func describe(key: String) -> String:
	var def: Dictionary = get_def(key)
	var lines: Array = []
	var stats: Dictionary = def.get("stats", {})
	for s in stats:
		if not STAT_LABELS.has(s):
			continue
		var label: String = Loc.t(STAT_LABELS[s][0])
		var v: float = float(stats[s])
		if bool(STAT_LABELS[s][1]):
			lines.append(Loc.t("+%%%s %s") % [_num(v * 100.0), label])
		else:
			lines.append(Loc.t("+%s %s") % [_num(v), label])
	var text: String = "\n".join(lines)
	if def.has("passive"):
		text += ("\n\n" if text != "" else "") + Loc.t("Pasif:") + " " + str(def["passive"]) ## def zaten seçili dilde (get_def)
	return text


static func _num(v: float) -> String:
	return str(int(round(v))) if is_equal_approx(v, round(v)) else ("%.1f" % v)


## ------------------------------------------------------------------ satın alma planı (tarif + indirim + slot)
## owned: GameManager.owned_items ([{key, ...}]). Döner: {"cost": ödenecek altın, "consume": [owned indeksleri],
## "full": tam fiyat}. Sahip olunan bir alt parça (ya da alt parçanın da alt parçası) tüketilir ve fiyatı düşülür.
static func plan_purchase(key: String, owned: Array) -> Dictionary:
	var avail: Array = []
	for i in range(owned.size()):
		avail.append(i)
	var consume: Array = []
	var paid: int = 0
	var rec: Array = recipe(key)
	if rec.is_empty():
		paid = part_cost(key, owned)
	else:
		for comp in rec:
			paid += _obtain(str(comp), owned, avail, consume)
	return {"cost": paid, "consume": consume, "full": cost(key)}


static func _obtain(comp: String, owned: Array, avail: Array, consume: Array) -> int:
	for i in avail:
		if str((owned[i] as Dictionary).get("key", "")) == comp:
			avail.erase(i)
			consume.append(i)
			return 0
	var rec: Array = recipe(comp)
	if rec.is_empty():
		return cost(comp)
	var sum: int = 0
	for sub in rec:
		sum += _obtain(str(sub), owned, avail, consume)
	return sum


## Kademe başına sahip olunan sayı (consume: bu satın almada tüketilecek indeksler hariç tutulur).
static func count_kademe(owned: Array, k: int, exclude: Array = []) -> int:
	var n: int = 0
	for i in range(owned.size()):
		if exclude.has(i):
			continue
		if kademe(str((owned[i] as Dictionary).get("key", ""))) == k:
			n += 1
	return n


static func slot_limit(k: int, part_slots: int) -> int:
	match k:
		KADEME_EPIK:
			return EPIC_SLOT_LIMIT
		KADEME_EFSANEVI:
			return LEGENDARY_SLOT_LIMIT
	return part_slots


static func owns(owned: Array, key: String) -> bool:
	for e in owned:
		if str((e as Dictionary).get("key", "")) == key:
			return true
	return false


## Satın alma engelinin DİLDEN BAĞIMSIZ kodu (altın hariç): "" = alınabilir; "unknown" | "weapon" | "owned" | "copies" | "slots_<kademe>".
## Ekran kararları (sandık düğmesi "ZATEN SENDE" / "PARÇA DOLU" ...) bu koda bakar: eskiden çevrilmiş sebep metninin Türkçe başına
## bakılıyordu, İngilizce oyunda her engel genel "SLOTS FULL" görünüyordu (2026-11-15).
static func purchase_block_code(key: String, owned: Array, part_slots: int, plan: Dictionary = {}) -> String:
	if not DEFS.has(key):
		return "unknown"
	if plan.is_empty():
		plan = plan_purchase(key, owned)
	var k: int = kademe(key)
	if not weapon_gate_ok(key):
		return "weapon"
	if (k == KADEME_EFSANEVI or k == KADEME_EPIK) and owns(owned, key):
		return "owned"
	if k == KADEME_PARCA and part_copies(key, owned) >= PART_MAX_COPIES:
		return "copies"
	var have: int = count_kademe(owned, k, plan.get("consume", []))
	if have >= slot_limit(k, part_slots):
		return "slots_%d" % k ## dil:yok (kod, ekrana çıkmaz)
	return ""


## Satın alınabilir mi (altın hariç): "" = evet, değilse kullanıcıya gösterilecek (çevrilmiş) sebep. Karar için purchase_block_code.
static func purchase_block_reason(key: String, owned: Array, part_slots: int, plan: Dictionary = {}) -> String:
	return block_reason_text(purchase_block_code(key, owned, part_slots, plan))


static func block_reason_text(code: String) -> String:
	match code:
		"":
			return ""
		"unknown":
			return Loc.t("Bilinmeyen eşya")
		"weapon":
			return Loc.t("Silah türü uymuyor")
		"owned":
			return Loc.t("Zaten sende var")
		"copies":
			return Loc.t("Bu parçadan en fazla %d tane") % PART_MAX_COPIES
	var k: int = clampi(int(code.trim_prefix("slots_")), 1, KADEME_NAMES.size())
	return Loc.t("%s slotları dolu") % Loc.t(KADEME_NAMES[k - 1])


static func sell_refund(key: String) -> int:
	return int(round(float(cost(key)) * SELL_REFUND_RATIO))
