class_name Items
const Loc := preload("res://scripts/localization.gd")


const WeaponCatalogScript := preload("res://scripts/weapon_catalog.gd")
const Tuning := preload("res://scripts/item_tuning.gd")
const KADEME_PARCA := 1
const KADEME_EPIK := 2
const KADEME_EFSANEVI := 3
const KADEME_NAMES := ["Parça", "Epik", "Efsanevi"]
const EPIC_SLOT_LIMIT := 10
const LEGENDARY_SLOT_LIMIT := 6
const SELL_REFUND_RATIO := 0.5
const ICON_DIR := "res://assets/items/"

const ALLY_SUPPORT_CHARS := [2, 10, 12]

const DEFS := {
	"kanli_yakut": {"name": "Kanlı Yakut", "kademe": 1, "cost": 330, "recipe": [],
		"stats": {"max_health": 50.0, "damage_bonus": 5.0}},
	"yasam_kristali": {"name": "Yaşam Kristali", "kademe": 1, "cost": 270, "recipe": [],
		"stats": {"max_health": 80.0, "item_health_regen": 3.0}},
	"ceviklik_yuzugu": {"name": "Ok Tüyü", "kademe": 1, "cost": 300, "recipe": [],
		"stats": {"item_fire_rate_percent": 0.10}},
	"kutsal_tilsim": {"name": "Kutsal Tılsım", "kademe": 1, "cost": 250, "recipe": [],
		"stats": {"heal_shield_power": 0.05}},
	"bile_tasi": {"name": "Bile Taşı", "kademe": 1, "cost": 350, "recipe": [],
		"stats": {"damage_bonus": 10.0}},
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

	"kemik_kolye": {"name": "Kemik Kolye", "kademe": 2, "cost": 600,
		"recipe": ["kanli_yakut", "yasam_kristali"],
		"stats": {"max_health": 80.0, "damage_bonus": 5.0},
		"passive": "Yetenek kullandıktan sonraki ilk 6 saldırı (bütün silahlar) %5 güç + 10 fazladan hasar verir. (10 sn bekleme süresi)"},
	"suikastci_kamasi": {"name": "Suikastçı Kaması", "kademe": 2, "cost": 630,
		"recipe": ["bile_tasi", "kol_saati"],
		"stats": {"damage_bonus": 10.0, "cooldown_reduction_percent": 0.06}},
	"ruh_emici": {"name": "Ruh Emici", "kademe": 2, "cost": 630,
		"recipe": ["bile_tasi", "kan_disi"],
		"stats": {"damage_bonus": 8.0, "lifesteal_percent": 0.06},
		"passive": "Her 10 öldürmede 1 can yenilersin."},
	"keskin_goz_hanceri": {"name": "Keskin Göz Hançeri", "kademe": 2, "cost": 630,
		"recipe": ["kan_disi", "bile_tasi"],
		"stats": {"damage_bonus": 8.0, "crit_chance_bonus": 0.08}},
	"ruzgar_eldiveni": {"name": "Rüzgar Eldiveni", "kademe": 2, "cost": 600,
		"recipe": ["ceviklik_yuzugu", "ceviklik_yuzugu"],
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
		"recipe": ["isik_parcacigi", "isik_parcacigi", "isik_parcacigi"],
		"stats": {"item_shield_power_flat": 60.0, "item_shield_regen_flat": 1.0, "item_shield_regen_percent": 0.10},
		"passive": "Mana kalkanı yenilenme hızı %10 artar."},
	"kirilmaz_irade": {"name": "Kırılmaz İrade", "kademe": 2, "cost": 770,
		"recipe": [],
		"stats": {"item_shield_regen_flat": 1.0, "item_shield_regen_percent": 0.10},
		"passive": "Her hasar aldığında 2 mana kalkanı yenilersin."},
	"aura_kristali": {"name": "Aura Kristali", "kademe": 2, "cost": 780,
		"recipe": [],
		"stats": {"item_shield_power_flat": 20.0, "item_shield_regen_flat": 1.0, "item_shield_delay_reduction": 0.5},
		"passive": "Mana kalkanı yenilenme bekleme süresi 0.5 saniye azalır."},
	"lutuf_madalyonu": {"name": "Lütuf Madalyonu", "kademe": 2, "cost": 780,
		"recipe": ["kutsal_tilsim", "kutsal_tilsim", "kol_saati"],
		"stats": {"heal_shield_power": 0.08, "cooldown_reduction_percent": 0.05}},
	"yenilenme_ozutu": {"name": "Yenilenme Özütü", "kademe": 2, "cost": 810,
		"recipe": ["yasam_kristali", "yasam_kristali", "yasam_kristali"],
		"stats": {"max_health": 110.0, "item_health_regen": 3.0, "item_vitamin_regen_bonus": 6.0},
		"passive": "Hasar almak 6 saniye boyunca 6 can yenilenmesi kazandırır."},
	"olum_esigi": {"name": "Ölüm Eşiği", "kademe": 2, "cost": 830,
		"recipe": [],
		"stats": {"item_shield_power_flat": 90.0},
		"passive": "Canın %30'un altına düştüğünde anında maksimum mana kalkanının %20'sini yenilersin. (120 sn bekleme süresi)"},
	"kizil_hasat": {"name": "Kızıl Hasat", "kademe": 2, "cost": 840,
		"recipe": ["kan_disi", "kan_disi", "kan_disi"],
		"stats": {"lifesteal_percent": 0.05},
		"passive": "Bir birimi katlettiğinde %10 şansla eksik canının %1'ini yenilersin."},
	"savasci_bileyi": {"name": "Savaşçı Bileyi", "kademe": 2, "cost": 800, "recipe": [],
		"stats": {"damage_bonus": 15.0, "item_ap_percent": 0.05},
		"passive": "Gücünü %5 arttırır."},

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

	"ruhlarin_akisi": {"name": "Ruhların Maskesi", "kademe": 3, "cost": 1780,
		"recipe": ["kackinin_cizmeleri", "tecrube_kitabi", "tecrube_kitabi", "tecrube_kitabi", "ayakkabi_bagcigi"],
		"stats": {"exp_gain_percent": 0.20, "item_speed_percent": 0.05},
		"passive": "Topladığın her EXP orbı %{speed} hareket hızı kazandırır, {time} saniyede azalarak kaybolur. Birikir; her orbun süresi kendi başına işler (yeni orb öncekini yenilemez).", "vals": {"speed": 1, "time": 4}},
	"anka_kusunun_kalbi": {"name": "Anka Kuşunun Kalbi", "kademe": 3, "cost": 1890,
		"recipe": ["yenilenme_ozutu", "yenilenme_ozutu", "yasam_kristali"],
		"stats": {"max_health": 200.0, "item_health_regen": 15.0},
		"passive": "Canın %{hp} altına düştüğünde can yenilenmen {mult} katına çıkar.", "vals": {"hp": 40, "mult": 2}},
	"ilidaricin_kilici": {"name": "Ilıdaric'in Kılıcı", "kademe": 3, "cost": 1900,
		"recipe": ["ruzgar_eldiveni", "savascinin_kilici", "ceviklik_yuzugu", "ceviklik_yuzugu"],
		"stats": {"item_fire_rate_percent": 0.25, "damage_bonus": 15.0},
		"passive": "Her silahının {every}. saldırısı 2 kez tetiklenir (2 kez ateş eder).", "vals": {"every": 8}},
	"canavarlastirma_ozutu": {"name": "Canavarlaştırma Özütü", "kademe": 3, "cost": 1920,
		"recipe": ["ruzgar_eldiveni", "savascinin_kilici", "ceviklik_yuzugu", "tornavida"],
		"stats": {"damage_bonus": 10.0, "item_fire_rate_percent": 0.15},
		"passive": "Saldırıların hedefin mevcut canının %{percent} kadarını fazladan hasar olarak verir (elitlere, bosslara ve yapılara en fazla {cap}).", "vals": {"percent": 2, "cap": 40}},
	"son_felaket_pencesi": {"name": "Son Felaket Pençesi", "kademe": 3, "cost": 1960,
		"recipe": ["keskin_goz_hanceri", "keskin_goz_hanceri", "savascinin_kilici"],
		"stats": {"damage_bonus": 35.0, "crit_chance_bonus": 0.20, "item_crit_damage_bonus": 0.5}},
	"kabuk_delen": {"name": "Kabuk Delen", "kademe": 3, "cost": 2010,
		"recipe": ["zirh_soken_hancer", "savascinin_kilici", "tornavida", "tornavida"],
		"stats": {"damage_bonus": 25.0, "shield_pen_percent": 0.20},
		"passive": "%{shield_pen_percent} Kalkan Delme."},
	"kralin_kadehi": {"name": "Kral'ın Kadehi", "kademe": 3, "cost": 2070,
		"recipe": ["kemik_kolye", "yenilenme_ozutu", "kanli_yakut", "kanli_yakut"],
		"stats": {"max_health": 220.0, "damage_bonus": 10.0},
		"passive": "Çevrende ölen her {kills} düşman başına kalıcı olarak {hp} can kazanırsın.", "vals": {"kills": 40, "hp": 1, "radius": 650}},
	"ninjanin_el_kitabi": {"name": "Ninja'nın El Kitabı", "kademe": 3, "cost": 1980,
		"recipe": ["ruzgar_eldiveni", "ceviklik_yuzugu", "ayakkabi_bagcigi", "ceviklik_yuzugu", "ayakkabi_bagcigi", "ayakkabi_bagcigi"],
		"stats": {"item_fire_rate_percent": 0.30, "item_speed_percent": 0.10, "dodge_chance": 0.05},
		"passive": "Yaratıkların içinden geçebilirsin."},
	"zamanbukenin_eldiveni": {"name": "Zamanbükenin Eldiveni", "kademe": 3, "cost": 2010,
		"recipe": ["ruzgar_eldiveni", "suikastci_kamasi", "lutuf_madalyonu"],
		"stats": {"damage_bonus": 10.0, "item_fire_rate_percent": 0.15, "cooldown_reduction_percent": 0.10},
		"passive": "Saldırıların temel yeteneklerinin (Q, E) kalan bekleme süresini %{cdr} azaltır (saniyede en çok {per_sec} kez).", "vals": {"cdr": 3, "per_sec": 4}},
	"isigin_muhafizi": {"name": "Işığın Muhafızı Parşomeni", "kademe": 3, "cost": 2060,
		"recipe": ["lutuf_madalyonu", "savascinin_kilici", "kutsal_tilsim", "kanli_yakut"],
		"stats": {"damage_bonus": 15.0, "heal_shield_power": 0.10},
		"passive": "İyileştirme ve mana kalkanı sağladığın arkadaşın {time} saniyeliğine %{attack_speed} silah hızı ve {power} güç kazanır.", "vals": {"time": 6, "attack_speed": 15, "power": 5},
		"support_only": true},
	"zaman_kiran": {"name": "Gündüz ve Gece", "kademe": 3, "cost": 2030,
		"recipe": ["savascinin_kilici", "olum_esigi", "isik_parcacigi", "isik_parcacigi"],
		"stats": {"damage_bonus": 25.0, "item_shield_power_flat": 50.0},
		"passive": "Canın {hp} altına düştüğünde {invuln} saniyeliğine ölümsüz olursun ve görüş alanındaki tüm yaratıklar (bosslar dahil) {freeze} saniye donar. ({cooldown} sn bekleme süresi)", "vals": {"hp": 10, "invuln": 1, "freeze": 5, "cooldown": 120}},
	"astral_zirh_ozu": {"name": "Astral Zırh Özü", "kademe": 3, "cost": 2080,
		"recipe": ["aura_kristali", "kirilmaz_irade", "kol_saati", "isik_parcacigi"],
		"stats": {"item_shield_power_flat": 120.0, "item_shield_regen_flat": 2.0, "cooldown_reduction_percent": 0.10,
			"item_shield_delay_reduction": 1.0},
		"passive": "Mana kalkanı yenilenme bekleme süresi {item_shield_delay_reduction} saniye azalır."},
	"kan_aglayan": {"name": "Kan Ağlayan", "kademe": 3, "cost": 2050,
		"recipe": ["ruh_emici", "savascinin_kilici", "kan_damlasi_kolyesi"],
		"stats": {"damage_bonus": 30.0, "lifesteal_percent": 0.08},
		"passive": "Canın doluyken can çalmadan gelen canlar mana kalkanına eklenir."},
	"gunesin_iradesi": {"name": "Güneşin İradesi", "kademe": 3, "cost": 2000,
		"recipe": ["savascinin_kilici", "urkek_yurek", "kemik_kolye"],
		"stats": {"max_health": 100.0, "damage_bonus": 20.0},
		"passive": "Canın %{hp} altına düştüğünde anında gücünün %{shield_ap} kadarı mana kalkanı ve {time} saniyede yenilenen %{heal} can kazanırsın. ({cooldown} sn bekleme süresi)", "vals": {"hp": 20, "shield_ap": 250, "heal": 25, "time": 6, "cooldown": 120}},
	"son_sans": {"name": "Son Şans", "kademe": 3, "cost": 1980,
		"recipe": ["haydut_kesesi", "savascinin_kilici", "tecrube_kitabi", "tecrube_kitabi"],
		"stats": {"damage_bonus": 25.0, "luck": 10.0},
		"passive": "Her 1 şans başına {power} güç kazanırsın.", "vals": {"power": 1}},
	"azrailin_gozu": {"name": "Azrail'in Gözü", "kademe": 3, "cost": 2310,
		"recipe": ["keskin_goz_hanceri", "savascinin_kilici", "suikastci_kamasi", "bile_tasi"],
		"stats": {"damage_bonus": 35.0},
		"passive": "Her yaratığa ilk vuruşun garanti kritik vurur ve fazladan gücünün %{ap} kadarı hasar verir.", "vals": {"ap": 20}},
	"sifa_feneri": {"name": "Şifa Feneri", "kademe": 3, "cost": 2260,
		"recipe": ["yenilenme_ozutu", "sarsilmaz_kabuk", "urkek_yurek"],
		"stats": {"max_health": 250.0, "item_shield_power_flat": 100.0},
		"passive": "%{heal_power} İyileştirme ve Mana Kalkanı Gücü kazandırır.", "vals": {"heal_power": 25}},
	"anka_muhru": {"name": "Tanrının Eli", "kademe": 3, "cost": 2330,
		"recipe": ["kemik_kolye", "urkek_yurek", "savascinin_kilici", "kanli_yakut"],
		"stats": {"damage_bonus": 20.0, "max_health": 100.0},
		"passive": "Katledildiğinde anında tam can ve mana kalkanıyla yeniden dirilirsin. ({cooldown} sn bekleme süresi)", "vals": {"cooldown": 180}},
	"bilgenin_pusulasi": {"name": "Bilgenin Pusulası", "kademe": 3, "cost": 2260,
		"recipe": ["tecrube_kitabi", "yasam_kristali", "kol_saati", "yenilenme_ozutu", "kol_saati", "kanli_yakut"],
		"stats": {"max_health": 150.0, "cooldown_reduction_percent": 0.10, "exp_gain_percent": 0.20, "item_pickup_range_percent": 1.0},
		"passive": "Nesne ve eşya toplama menzilini {pickup_mult} katına çıkarır."},
	"ruzgar_yuruyen_cizmeleri": {"name": "Rüzgâr Yürüyen Çizmeleri", "kademe": 3, "cost": 2360,
		"recipe": ["ayakkabi_bagcigi", "ruzgar_eldiveni", "savascinin_kilici", "savasci_bileyi"],
		"stats": {"damage_bonus": 15.0, "item_fire_rate_percent": 0.15, "dodge_chance": 0.10, "item_speed_percent": 0.05},
		"passive": "Maksimum sıvışma sınırını %40 yerine %{cap} yapar.", "vals": {"cap": 50}},
	"kanli_bicer": {"name": "Kan Madalyonu", "kademe": 3, "cost": 2400,
		"recipe": ["kanli_yakut", "kemik_kolye", "kizil_hasat", "ruh_emici"],
		"stats": {"damage_bonus": 25.0, "lifesteal_percent": 0.10, "item_extra_lifesteal": 0.01},
		"passive": "%{item_extra_lifesteal} Can Emme kazandırır."},
	"ahenk_bastiyonu": {"name": "Ahenk Cevheri", "kademe": 3, "cost": 2360,
		"recipe": ["sarsilmaz_kabuk", "aura_kristali", "olum_esigi"],
		"stats": {"item_shield_power_flat": 250.0, "shield_protection_bonus": 0.08},
		"passive": "Azami canının %{ratio} kadarı ilave mana kalkanı kazandırır.", "vals": {"ratio": 30}},
	"kiyamet_bicagi": {"name": "Kıyamet Bıçağı", "kademe": 3, "cost": 2520,
		"recipe": ["savasci_bileyi", "savascinin_kilici", "zirh_soken_hancer", "bile_tasi"],
		"stats": {"damage_bonus": 40.0, "item_ap_percent": 0.25},
		"passive": "Gücünü %{item_ap_percent} arttırır."},
	"aegisin_muhafizi": {"name": "Aegis'in Sonsuz Muhafızı", "kademe": 3, "cost": 2360,
		"recipe": ["sarsilmaz_kabuk", "olum_esigi", "aura_kristali"],
		"stats": {"item_shield_power_flat": 250.0, "item_shield_regen_flat": 1.5},
		"passive": "Mana kalkanın %{threshold} altına düştüğünde (savaştayken de) her saniye maksimum mana kalkanının %{per_sec} kadarını kazanırsın.", "vals": {"threshold": 40, "per_sec": 1}},
	"kan_kapani": {"name": "Kan Kapanı", "kademe": 3, "cost": 2030,
		"recipe": ["vampir_disleri", "keskin_goz_hanceri", "savascinin_kilici"],
		"stats": {"damage_bonus": 15.0, "crit_chance_bonus": 0.10, "item_crit_damage_bonus": 0.20},
		"passive": "Bir düşmana kritik vuruş yaptığında %{chance} ihtimalle o kritik vuruşla verdiğin hasarın %{ratio} kadar can yenilersin.", "vals": {"chance": 20, "ratio": 5}},
	"haydut_kralinin_taci": {"name": "Haydut Kralının Tacı", "kademe": 3, "cost": 2080,
		"recipe": ["haydut_kesesi", "tecrube_kitabi", "tecrube_kitabi", "savasci_bileyi"],
		"stats": {"luck": 10.0, "damage_bonus": 20.0},
		"passive": "Öldürdüğün her düşman için {gold} altın kazanırsın.", "vals": {"gold": 1}},
	"barbar_kralin_migferi": {"name": "Barbar Kralın Miğferi", "kademe": 3, "cost": 2000, "weapon_class": "melee",
		"recipe": ["gladyator_eldivenleri", "savascinin_kilici", "ruzgar_eldiveni"],
		"stats": {"damage_bonus": 20.0, "item_fire_rate_percent": 0.12, "item_melee_mult_bonus": 0.18},
		"passive": "Yakın silah hasarını %{item_melee_mult_bonus} arttırır. (Sahip olduğun 3 silahın hepsi yakın dövüşse ortaya çıkar.)"},
	"kralice_andrea_kitabi": {"name": "Kraliçe Andrea'nın Kitabı", "kademe": 3, "cost": 1710,
		"recipe": ["savasci_bileyi", "kol_saati", "kol_saati", "bile_tasi"],
		"stats": {"damage_bonus": 40.0, "cooldown_reduction_percent": 0.20},
		"passive": "Yeteneklerin (Q, E, R, F) verdiği hasar %{dmg} artar.", "vals": {"dmg": 30}},
	"gok_kartalin_kanatlari": {"name": "Gök Kartalın Kanatları", "kademe": 3, "cost": 2000, "weapon_class": "ranged",
		"recipe": ["avci_oklugu", "savascinin_kilici", "ruzgar_eldiveni"],
		"stats": {"damage_bonus": 20.0, "item_fire_rate_percent": 0.12, "item_ranged_mult_bonus": 0.18},
		"passive": "Menzilli silah hasarını %{item_ranged_mult_bonus} arttırır. (Sahip olduğun 3 silahın hepsi menzilliyse ortaya çıkar.)"},
	"kor_kuresi": {"name": "Kor Küresi", "kademe": 3, "cost": 1780,
		"recipe": ["yenilenme_ozutu", "urkek_yurek", "yasam_kristali"],
		"stats": {"max_health": 350.0, "item_health_regen": 10.0},
		"passive": "Her saniye çevrendeki yaratıklara azami canının %{percent} kadarı hasar verirsin.", "vals": {"percent": 5, "radius": 60}},
	"soguran_hale": {"name": "Soğuran Hale", "kademe": 3, "cost": 2080,
		"recipe": ["sarsilmaz_kabuk", "olum_esigi", "isik_parcacigi", "isik_parcacigi"],
		"stats": {"item_shield_power_flat": 400.0, "shield_protection_bonus": 0.08},
		"passive": "Her {interval} saniyede bir çevrendeki yaratıkların kalkanının %{percent} kadarını emersin (bosslarda ve elitlerde %{elite}); emdiğin kalkan mana kalkanına eklenir.", "vals": {"percent": 3, "elite": 0.5, "interval": 5, "radius": 75}},
	"dev_kani_muskasi": {"name": "Dev Kanı Muskası", "kademe": 3, "cost": 2010,
		"recipe": ["yenilenme_ozutu", "kemik_kolye", "kanli_yakut", "yasam_kristali"],
		"stats": {"damage_bonus": 10.0, "max_health": 500.0},
		"passive": "Azami canının %{percent} kadar güç kazanırsın.", "vals": {"percent": 2}},
	"silahsor_kabzasi": {"name": "Silahşorun Kabzası", "kademe": 3, "cost": 1950,
		"recipe": ["ruzgar_eldiveni", "savascinin_kilici", "ceviklik_yuzugu", "bile_tasi"],
		"stats": {"damage_bonus": 30.0, "item_fire_rate_percent": 0.25, "item_damage_mult_bonus": 0.18},
		"passive": "Silahlarının hasarı %{item_damage_mult_bonus} artar."},
	"esintinin_lutfu": {"name": "Esintinin Lütfu", "kademe": 3, "cost": 1880,
		"recipe": ["lutuf_madalyonu", "sarsilmaz_kabuk", "bile_tasi"],
		"stats": {"damage_bonus": 20.0, "heal_shield_power": 0.10, "item_shield_regen_flat": 3.0},
		"passive": "İyileştirdiğin veya mana kalkanı sağladığın arkadaşın {time} saniyeliğine %{dodge} sıvışma ve %{speed} hareket hızı kazanır.", "vals": {"time": 6, "dodge": 6, "speed": 15},
		"support_only": true},
	"yuva_feneri": {"name": "Yuva Feneri", "kademe": 3, "cost": 1930,
		"recipe": ["kemik_kolye", "sarsilmaz_kabuk", "kanli_yakut", "isik_parcacigi"],
		"stats": {"damage_bonus": 15.0, "max_health": 200.0, "item_shield_power_flat": 200.0},
		"passive": "Dirilme kalbi yenilenme süresi ve ruhani yetenek bekleme süresi %{cdr} azalır. Düştükten {delay} saniye sonra kalbin varsa evde dirilirsin.", "vals": {"cdr": 20, "delay": 10}},
}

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
	"kor_kuresi", "soguran_hale", "dev_kani_muskasi", "silahsor_kabzasi", "esintinin_lutfu", "yuva_feneri",
]

const STAT_LABELS := {
	"max_health": ["Can", false], "damage_bonus": ["Güç", false],
	"item_fire_rate_percent": ["Silah Hızı", true], "heal_shield_power": ["İyileştirme ve Mana Kalkanı Gücü", true],
	"item_shield_power_flat": ["Mana Kalkanı", false], "item_shield_regen_flat": ["Mana Kalkanı Yenilenmesi", false],
	"item_shield_regen_percent": ["Mana Kalkanı Yenilenme Hızı", true], "item_health_regen": ["Can Yenilenmesi", false],
	"lifesteal_percent": ["Can Çalma", true], "luck": ["Şans", false], "exp_gain_percent": ["EXP Kazanımı", true],
	"item_speed_percent": ["Hareket Hızı", true], "dodge_chance": ["Sıvışma", true],
	"cooldown_reduction_percent": ["Bekleme Süresinde Azalma", true], "shield_pen_percent": ["Kalkan Delme", true],
	"crit_chance_bonus": ["Kritik Şansı", true], "item_crit_damage_bonus": ["Kritik Hasarı", true], "shield_protection_bonus": ["Mana Kalkanı Soğurma", true],
}
const PASSIVE_ONLY_STATS := ["item_flat_hit_damage", "item_damage_mult_bonus", "item_melee_mult_bonus", "item_ranged_mult_bonus",
	"item_vitamin_regen_bonus", "item_shield_delay_reduction", "item_ap_percent", "item_extra_lifesteal", "item_pickup_range_percent"]


const HIDDEN_PERCENT_STATS := ["item_damage_mult_bonus", "item_melee_mult_bonus", "item_ranged_mult_bonus",
	"item_ap_percent", "item_extra_lifesteal", "item_pickup_range_percent"]

static var _resolved: Dictionary = {}
static var _passive_cache: Dictionary = {}


static func get_def(key: String) -> Dictionary:
	var cached: Array = _resolved.get(key, [])
	var lang: String = Loc.current()
	if cached.size() == 2 and cached[0] == lang:
		return cached[1]
	var def: Dictionary = _resolve(key)
	_resolved[key] = [lang, def]
	return def


static func _resolve(key: String) -> Dictionary:
	var base: Dictionary = Loc.localized("it:" + key, DEFS.get(key, {}))
	if base.is_empty():
		return base
	var def: Dictionary = base.duplicate(true)
	var stats: Dictionary = _source_stats(key).duplicate()
	for s in PASSIVE_ONLY_STATS:
		stats.erase(s)
	var lines: PackedStringArray = []
	for id: String in passives(key):
		var source: Dictionary = Loc.localized("it:" + id, DEFS.get(id, {}))
		if not source.has("passive"):
			continue
		var source_stats: Dictionary = _source_stats(id)
		for s in PASSIVE_ONLY_STATS:
			if source_stats.has(s):
				stats[s] = float(stats.get(s, 0.0)) + float(source_stats[s])
		var map: Dictionary = format_map({"stats": source_stats, "vals": _source_vals(id)})
		var line: String = Loc.pct(str(source["passive"]).format(map))
		if not line.contains("{"):
			lines.append(line)
	def["stats"] = stats
	def["vals"] = _source_vals(key)
	if lines.is_empty():
		def.erase("passive")
	else:
		def["passive"] = "\n".join(lines)
	return def


static func is_big_target(target: Node) -> bool:
	return target.get("is_boss") == true or target.get("is_elite") == true or target.get("percent_hit_capped") == true


static func passives(key: String) -> Array:
	if not _passive_cache.has(key):
		var over: Dictionary = Tuning.DATA.get(key, {})
		var own: Array = [key] if (DEFS.get(key, {}) as Dictionary).has("passive") else []
		_passive_cache[key] = over.get("passives", own)
	return _passive_cache[key]


static func _source_stats(key: String) -> Dictionary:
	var over: Dictionary = Tuning.DATA.get(key, {})
	return over.get("stats", (DEFS.get(key, {}) as Dictionary).get("stats", {}))


static func _source_vals(key: String) -> Dictionary:
	var vals: Dictionary = ((DEFS.get(key, {}) as Dictionary).get("vals", {}) as Dictionary).duplicate()
	vals.merge((Tuning.DATA.get(key, {}) as Dictionary).get("vals", {}), true)
	return vals


static func format_map(def: Dictionary) -> Dictionary:
	var stats: Dictionary = def.get("stats", {})
	var map: Dictionary = {}
	for s in PASSIVE_ONLY_STATS:
		map[s] = "0"
	for s in stats:
		var percent: bool = HIDDEN_PERCENT_STATS.has(s) or (STAT_LABELS.has(s) and bool(STAT_LABELS[s][1]))
		map[s] = _num(float(stats[s]) * (100.0 if percent else 1.0))
	map["pickup_mult"] = _num(1.0 + float(stats.get("item_pickup_range_percent", 0.0)))
	var vals: Dictionary = def.get("vals", {})
	for v in vals:
		map[v] = _num(float(vals[v]))
	return map


static func val(key: String, field: String) -> float:
	return float((get_def(key).get("vals", {}) as Dictionary).get(field, 0.0))


static func frac(key: String, field: String) -> float:
	return val(key, field) * 0.01


static func kademe(key: String) -> int:
	return int(get_def(key).get("kademe", 1))


static func cost(key: String) -> int:
	return int(get_def(key).get("cost", 0))


const PART_REPEAT_STEP := 0.10
const PART_REPEAT_MAX := 1.0
const PART_MAX_COPIES := 6


static func part_copies(key: String, owned: Array) -> int:
	if kademe(key) != 1 or not recipe(key).is_empty():
		return 0
	var n: int = 0
	for e in owned:
		if str((e as Dictionary).get("key", "")) == key:
			n += 1
	return n


static func repeat_mult(key: String, owned: Array) -> float:
	return 1.0 + minf(PART_REPEAT_MAX, PART_REPEAT_STEP * float(part_copies(key, owned)))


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


static func is_removed(key: String) -> bool:
	return bool((Tuning.DATA.get(key, {}) as Dictionary).get("removed", false))


static func is_available(key: String, char_id: int) -> bool:
	if is_removed(key):
		return false
	if is_support_only(key) and not is_ally_support_char(char_id):
		return false
	return weapon_gate_ok(key)


static func is_ally_support_char(char_id: int) -> bool:
	return ALLY_SUPPORT_CHARS.has(char_id)


static func builds_into(key: String) -> Array:
	var out: Array = []
	for k in KEYS:
		if (recipe(k) as Array).has(key) and not out.has(k) and not is_removed(k):
			out.append(k)
	return out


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
		text += ("\n\n" if text != "" else "") + Loc.t("Pasif:") + " " + str(def["passive"])
	return text


static func _num(v: float) -> String:
	return str(int(round(v))) if is_equal_approx(v, round(v)) else ("%.1f" % v)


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
		return "slots_%d" % k
	return ""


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
