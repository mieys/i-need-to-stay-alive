extends RefCounted


const TRAITS := {
	"dagger": "kanayan_kesikler", "pence": "kanli_pence", "topuz": "sismik_dalga", "uzunkilic": "wind_sword",
	"fire_staff": "ates_nefesi", "lightning_staff": "zincir_yildirim", "tabanca": "seri_parmak", "tuftuf": "sicrayan_zehir",
	"tufek": "delici_mermi", "arcane": "yankilanan_buyu", "yay": "uclu_ok", "crossbow": "balista",
	"boomerang": "seken_celik", "buz_asasi": "kirik_buz", "fisek": "kivilcim_yagmuru", "gokkusagi": "goz_kamastiran",
	"mizrak": "cirit", "kalkan": "siper", "yinyang": "denge", "pompali": "dip_atis", "makineli": "kizisan_namlu",
}

const SCRIPT_DIR := "res://scripts/weapon_traits/%s.gd"


static func trait_of(weapon_key: String) -> String:
	return str(TRAITS.get(weapon_key, ""))


static func is_trait(id: String) -> bool:
	return DEFS.has(id)


static func script_path(id: String) -> String:
	return SCRIPT_DIR % id


const DEFS := {
	"ates_nefesi": {
		"weapons": ["fire_staff"], "name": "Ateş Nefesi", "element": "yanma",
		"desc": "Mermi atmaz; en yakın düşmana sürekli alev püskürtür. Alevin değdiği herkes hasar alır ve bir süre yanar.",
		"base": {"text": "160 birim uzunluğunda bir alev püskürtürsün: ağızda ince bir hat, ucunda kabaran bir ateş bulutu. Alevin değdiği herkes 0,36 saniyede bir gücünün %27'si kadar hasar alır (saniyede %76) ve 3 saniye yanar (saniyede gücünün %14'ü). Püskürtme silah hızınla hızlanır.",
			"set": {"spray_range": 160.0, "spray_tick": 0.25, "spray_ap": 0.27, "spray_rate": 0.0,
				"elem_ap": 0.14, "elem_dur": 3.0, "elem_dur_mult": 1.0, "spray_push": 0.0, "tip_bonus": 0.0}},
	},
	"wind_sword": {
		"weapons": ["uzunkilic"], "name": "Wind Sword", "element": "fiziksel",
		"desc": "Bazı savuruşlar ileri doğru bir rüzgâr dalgası çıkarır; dalga değdiği düşmanlara vurur ve onları geri savurur.",
		"base": {"text": "Her savuruş %50 ihtimalle ileri doğru 180 birim giden bir rüzgar dalgası yaratır: değdiği düşmanlara gücünün %75'i kadar hasar verir ve onları 60 birim savurur.",
			"set": {"wave_chance": 0.5, "wave_ap": 0.75, "wave_range": 180.0, "wave_width": 40.0, "wave_push": 60.0, "wave_slow": 0.0}},
	},
	"sismik_dalga": {
		"weapons": ["topuz"], "name": "Sismik Dalga", "element": "fiziksel",
		"desc": "Bazı vuruşlar yerden bir şok dalgası yayar; dalga çevredeki düşmanlara hasar verir ve onları sarsar.",
		"base": {"text": "Her vuruş %40 ihtimalle vuruş noktasından yayılan bir dalga çıkarır (4 vuruş üst üste çıkmazsa sonraki kesin çıkar): 110 birim içindeki en yakın 4 düşmana gücünün %50'si kadar hasar verir (kalabalıkta fazlası %35'ini alır) ve hepsini 20 birim sarsar (balyozun menzilinden atmaz).",
			"set": {"seis_chance": 0.40, "seis_pity": 4, "seis_radius": 110.0, "seis_ap": 0.5, "seis_push": 20.0, "seis_pulses": 1, "seis_targets": 4}},
	},
	"kanayan_kesikler": {
		"weapons": ["dagger"], "name": "Kanayan Kesikler", "element": "kanama",
		"desc": "Her vuruş kanama bırakır ve kanamalar üst üste biner. Kombonun 3. vuruşu hedefteki tüm kanamayı tek seferde patlatır.",
		"base": {"text": "Her vuruş 4 saniyelik bir kanama yığını bırakır (yığın başına saniyede gücünün %6'sı). Yığınlar 5'e kadar üst üste biner. Kombonun 3. vuruşu hedefteki kanamaları anında patlatır: kalan hasarın tamamı tek seferde verilir.",
			"set": {"kb_ap": 0.06, "kb_dur": 4.0, "kb_cap": 5, "kb_combo": 3, "kb_burst": 1.0, "kb_spread": false}},
	},
	"kanli_pence": {
		"weapons": ["pence"], "name": "Kanlı Tırpan", "element": "kanama",
		"desc": "Tırpan darbeleri kanama bırakır; ana hedefe her vurduğunda biraz can kazanırsın.",
		"base": {"text": "Her tırpan darbesi 3 saniyelik kanama bırakır (ana hedefte saniyede gücünün %30'u, alandaki diğer yaratıklarda %20'si; birikmez, her vuruş süreyi yeniler). Ana hedefe her tırpan darbesinde verdiğin hasarın %1'i kadar can kazanırsın (alandaki diğer yaratıklardan ve kanama hasarından can gelmez).",
			"set": {"kp_ap": 0.30, "kp_area": 0.6667, "kp_dur": 3.0, "kp_leech": 0.01, "bleeding_bonus": 0.0, "kp_kill_haste": 0.0, "kp_kill_heal": 0.0}},
	},
	"zincir_yildirim": {
		"weapons": ["lightning_staff"], "name": "Zincir Yıldırım", "element": "sok",
		"desc": "Kesintisiz bir şimşek ışını tutar; ışın hedeften yakındaki düşmanlara da zincirleme atlar.",
		"base": {"text": "Işın hedefinden en yakın 2 düşmana atlar (165 birim içinde, hasarın %50'si).",
			"set": {"chain_add": 2, "chain_pct": 0.50, "chain_range": 0.75, "chain_slow": 0.0}},
	},
	"seri_parmak": {
		"weapons": ["tabanca"], "name": "Seri Parmak", "element": "fiziksel",
		"desc": "Her öldürme silah hızını birkaç saniye artırır; art arda öldürdükçe etki birikir.",
		"base": {"text": "Öldürdüğün her düşman 3 saniye boyunca silah hızını %12 artırır. Etki 5 kata kadar üst üste biner ve her öldürme süreyi yeniler.",
			"set": {"sp_per": 0.12, "sp_cap": 5, "sp_dur": 3.0, "sp_extra": 0.0, "sp_full_double": false}},
	},
	"sicrayan_zehir": {
		"weapons": ["tuftuf"], "name": "Sıçrayan Zehir", "element": "zehir",
		"desc": "Atışların düşmanı zehirler. Zehirli düşman ölünce zehir yakındaki başka bir düşmana sıçrar.",
		"base": {"text": "Her atış düşmanı 6 saniye zehirler (saniyede gücünün %50'si; yığılmaz, tekrar vurmak yalnızca süreyi tazeler). Zehirlediğin düşman zehirliyken ölürse (kim öldürürse öldürsün) cesedinden bir damla 160 birim içindeki en yakın düşmana sıçrar: gücünün %100'ü kadar hasar verir ve onu da zehirler. Bir zincir en çok 4 kez sıçrar.",
			"set": {"poison_stacks": 1, "poison_dps": 0.50, "poison_dur": 6.0, "poison_cap": 1.0, "leap_ap": 1.0, "leap_range": 160.0, "leap_hops": 4, "leap_count": 1}},
	},
	"delici_mermi": {
		"weapons": ["tufek"], "name": "Delici Mermi", "element": "fiziksel",
		"desc": "Mermi ilk düşmanda durmaz, arkasındaki düşmanları da delip geçer.",
		"base": {"text": "Mermi arkasındaki 2 düşmanı da deler (toplam 3 düşmana vurur); delinen düşmanlar hasarın %70'ini alır.",
			"set": {"pierce": 2, "pierce_pct": 0.7, "pierce_ramp": 0.0, "proj_speed": 1.0, "slow_pct": 0.0, "shield_pen": 0.0}},
	},
	"dip_atis": {
		"weapons": ["pompali"], "name": "Dip Atış", "element": "fiziksel",
		"desc": "Her atış koni şeklinde saçma saçar; hedefe ne kadar yakınsan o kadar çok saçma isabet eder.",
		"base": {"text": "Her atış 6 saçma atar (14°'lik, ortaya yoğun koni); her saçma gücünün %42'sini vurur. Yakındaki hedefe hepsi isabet eder (toplam %252), orta mesafede 4, uzakta 2 saçma.",
			"set": {"pellets": 6, "cone_mult": 1.0, "push": 0.0, "full_every": 0, "pellet_bonus": 0.0}},
	},
	"kizisan_namlu": {
		"weapons": ["makineli"], "name": "Kızışan Namlu", "element": "fiziksel",
		"desc": "Şarjör yavaş başlar, ateş ettikçe hızlanır; şarjör bitince doldurulur ve hız başa döner.",
		"base": {"text": "30 mermilik şarjör. İlk atışlar saniyede ~2 mermi; her atış bir öncekinden %8 daha çabuk çıkar ve şarjörün son mermilerinde saniyede ~12 mermiye ulaşır. Şarjör bitince doldurulur (~3,4 sn) ve hız başa döner. Silah hızı hepsini hızlandırır.",
			"set": {"mag_add": 0, "hot_start": 0, "hot_dmg": 0.0, "ramp_floor_mult": 1.0, "hot_pierce": false, "reload_cut": 0.0, "ramp_speed": 0.0}},
	},
	"yankilanan_buyu": {
		"weapons": ["arcane"], "name": "Yankılanan Büyü", "element": "kaos",
		"desc": "Her 3. isabette hedefin yerinde bir kaos yarığı açılır; yarık kısa süre sonra patlayıp çevresine hasar verir.",
		"base": {"text": "Asanın her 3. isabeti (hangi düşmana olursa olsun) hedefin yerinde bir kaos yarığı açar. 0,8 saniye sonra yarık patlar: 45 birim içindekilere silah hasarının %100'ü kadar vurur.",
			"set": {"echo_chance": 0.0, "echo_pity": 2, "echo_delay": 0.8, "echo_dmg": 1.0, "echo_radius": 45.0, "echo_repeat": 0, "echo_stun": 0.0}},
	},
	"cirit": {
		"weapons": ["mizrak"], "name": "Cirit", "element": "fiziksel",
		"desc": "Saplama hedefin arkasındakilere de işler. Her 4. saplamada mızrağı fırlatırsın; cirit yolundaki herkesi deler.",
		"base": {"text": "Her 4. saplamada mızrağı hedefe doğru fırlatırsın: cirit senden 280 birim uzağa kadar düz bir hatta uçar ve yolundaki tüm düşmanlara gücünün %90'ı kadar hasar verir (saplamanın kendi hasarı da hedefe ve arkasındakilere işler). Mızrak 0,4 saniye sonra elinde yeniden belirir.",
			"set": {"cirit_every": 4, "cirit_range": 280.0, "cirit_speed": 1.0, "cirit_ap": 0.9, "cirit_vuln": 0.0, "cirit_skewer": 0}},
	},
	"uclu_ok": {
		"weapons": ["yay"], "name": "Üçlü Ok", "element": "fiziksel",
		"desc": "Her 3. atışta ana okun iki yanından yelpaze şeklinde ek oklar çıkar.",
		"base": {"text": "Her 3. atışta ana okun yanında 2 ok daha yelpaze halinde çıkar (yan oklar hasarın %60'ı).",
			"set": {"fan_every": 3, "fan_extra": 2, "fan_deg": 10.0, "fan_dmg": 0.6, "fan_haste": 0.0, "pierce": 0}},
	},
	"balista": {
		"weapons": ["crossbow"], "name": "Balista", "element": "fiziksel",
		"desc": "Her 4. atışta isabet ettiğin yere gökten dev bir ok düşer ve çevresine hasar verir.",
		"base": {"text": "Her 4. atışın isabet ettiği yere dev bir balista oku düşer: 70 birim içindekilere gücünün %150'si kadar hasar verir.",
			"set": {"bal_every": 4, "bal_ap": 1.5, "bal_radius": 70.0, "bal_stun": 0.0, "bal_second": 0.0}},
	},
	"seken_celik": {
		"weapons": ["boomerang"], "name": "Seken Çelik", "element": "fiziksel",
		"desc": "Çakram çarptığı düşmandan önce yakındaki başka bir düşmana seker, sonra sana döner.",
		"base": {"text": "Çakram çarptığı düşmandan sana dönmek yerine 100 birim içindeki en yakın başka düşmana bir kez seker (sekmede hasarın %40'ı), sonra döner.",
			"set": {"rico_count": 1, "rico_dmg": 0.4, "rico_range": 100.0, "rico_slow": 0.0, "mill_dur": 0.0, "mill_tick": 0.3, "mill_ap": 0.15, "mill_radius": 32.0}},
	},
	"kirik_buz": {
		"weapons": ["buz_asasi"], "name": "Kırağı Patlaması", "element": "donma",
		"desc": "Her isabet küçük bir buz patlaması yaratır; patlamanın içindeki herkes yavaşlar ve kısa süre donar.",
		"base": {"text": "Asanın her isabeti vurduğu yerde 52 birimlik bir kırağı patlaması açar: patlamanın içindeki herkes 3 saniye %30 yavaşlar ve 1 saniye donar. Çözülen düşman 3 saniye boyunca yeniden donmaz.",
			"set": {"blast_radius": 52.0, "blast_slow": 0.3, "blast_slow_dur": 3.0, "blast_freeze_dur": 1.0, "freeze_lockout": 3.0, "frozen_vuln": 0.0}},
	},
	"kivilcim_yagmuru": {
		"weapons": ["fisek"], "name": "Kıvılcım Yağmuru", "element": "yanma",
		"desc": "Dinamit patladığı yerde birkaç saniye kıvılcım yağar; kıvılcımlar alandaki düşmanlara hasar verir.",
		"base": {"text": "Dinamit patlayınca patlama yerinde 3 saniye boyunca rastgele kıvılcım patlamaları olur: 45 birimlik alanda 0,4 saniyede bir, her biri 22 birim içine gücünün %25'i kadar vurur.",
			"set": {"spark_dur": 3.0, "spark_gap": 0.4, "spark_ap": 0.25, "spark_area": 45.0, "spark_radius": 22.0, "spark_count": 1, "spark_mult": 1.0}},
	},
	"goz_kamastiran": {
		"weapons": ["gokkusagi"], "name": "Göz Kamaştıran Işık", "element": "kutsal",
		"desc": "Işını bir düşmanda kesintisiz tutarsan gözü kamaşır ve kısa süre saldıramaz. Boss ve elitler bunun yerine daha az hasar verir.",
		"base": {"text": "Işını aynı düşmanda 3 saniye kesintisiz tutunca gözü 1,5 saniye kamaşır: saldıramaz, yetenek kullanamaz, yerinde yalpalar. Bosslar ve elitler kamaşmaz; onun yerine 3 saniye boyunca %20 az hasar verir. Işın başka hedefe geçerse ya da kesilirse süre sıfırlanır; ışın tuttukça kalınlaşıp parlar.",
			"set": {"dz_need": 3.0, "dz_dur": 1.5, "dz_boss": 3.0, "dz_vuln": 0.0, "dz_burst": 0.0, "dz_burst_r": 70.0, "dz_burst_stun": 0.75, "dz_boss_pct": 0.2}},
	},
	"siper": {
		"weapons": ["kalkan"], "name": "Siper", "element": "fiziksel",
		"desc": "Kalkanla vurursun: önündeki herkes hasar alır ve geri itilir. Baktığın yönden gelen menzilli hasar azalır.",
		"base": {"text": "Kalkan darbesi önündeki herkese gücünün %150'si kadar hasar verir ve geri iter. Kalkanın baktığı yönden gelen menzilli atışların hasarı %30 azalır.",
			"set": {"siper_guard": 0.0, "siper_push": 0.0, "siper_heavy": 0.0, "siper_slow": 0.0, "siper_wall": 0, "siper_ap": 0.0}},
	},
	"denge": {
		"weapons": ["yinyang"], "name": "Denge", "element": "kutsal",
		"desc": "Her isabet en çok ihtiyacı olan oyuncuya kalkan verir. Herkesin kalkanı doluysa kalkan, hedefe ek hasar olarak döner.",
		"base": {"text": "Yin: kalkan alabilecek herkesin mana kalkanı doluysa vuruşun kalkanı boşa gitmez, hasara döner - hedef ayrıca gücünün %40'ı kadar hasar alır. Yang: mana kalkanı %30'un altındaki birine giden kalkan 1,25 katına çıkar (gücünün %10'u).",
			"set": {"ys_shield": 0.08, "yin_ap": 0.4, "yang_th": 0.3, "yang_mult": 1.25, "km_pct": 0.0, "km_dur": 2.0,
				"tc_every": 0, "tc_r": 90.0, "tc_dur": 3.0, "tc_ap": 0.35, "tc_shield": 0.05, "tc_yin": 0.1}},
	},
}


const STAT_DEFAULTS := {"range_mult": 1.0, "aoe_mult": 1.0, "proj_speed": 1.0, "cone_mult": 1.0, "elem_dur_mult": 1.0}


const STAT_POOL := {
	"kanayan_kesikler": [
		{"key": "kb_ap", "name": "Derin Kesik", "text": "Kanama hasarı yığın başına saniyede gücünün %1'i kadar artar.", "add": {"kb_ap": 0.01}, "cap": 4},
		{"key": "kb_dur", "name": "Uzun Kanama", "text": "Kanama 1 saniye daha uzun sürer.", "add": {"kb_dur": 1.0}, "cap": 3},
		{"key": "kb_cap", "name": "Kalın Damar", "text": "Kanama yığın sınırı 1 artar.", "add": {"kb_cap": 1}, "cap": 3},
		{"key": "kb_burst", "name": "Kan Patlaması", "text": "Kombonun 3. vuruşundaki patlamanın hasarı %20 artar.", "add": {"kb_burst": 0.2}, "cap": 4},
		{"key": "range", "name": "Uzun Kol", "text": "Saldırı menzili %8 artar.", "add": {"range_mult": 0.08}, "cap": 3},
	],
	"ates_nefesi": [
		{"key": "spray_rate", "name": "Yoğun Alev", "text": "Püskürtme %8 daha sık hasar verir.", "add": {"spray_rate": 0.08}, "cap": 3},
		{"key": "spray_ap", "name": "Kızgın Alev", "text": "Alev hasarı gücünün %3'ü kadar artar.", "add": {"spray_ap": 0.03}, "cap": 3},
		{"key": "elem_dur", "name": "Kalıcı Yanık", "text": "Yanma 0,5 saniye daha uzun sürer.", "add": {"elem_dur_mult": 0.1667}, "cap": 4},
		{"key": "elem_ap", "name": "Kor Ateşi", "text": "Yanma hasarı saniyede gücünün %2'si kadar artar.", "add": {"elem_ap": 0.02}, "cap": 3},
	],
	"zincir_yildirim": [
		{"key": "chain_add", "name": "Üçüncü Halka", "text": "Şimşek 1 düşmana daha atlar.", "add": {"chain_add": 1}, "cap": 3},
		{"key": "chain_pct", "name": "Güçlü Atlayış", "text": "Atlayan şimşeğin hasarı ışının %10'u kadar artar.", "add": {"chain_pct": 0.1}, "cap": 4},
		{"key": "chain_range", "name": "Geniş Zincir", "text": "Atlama menzili 20 birim uzar.", "add": {"chain_range": 0.0909}, "cap": 3},
		{"key": "range", "name": "Uzun Işın", "text": "Işın menzili %8 artar.", "add": {"range_mult": 0.08}, "cap": 3},
	],
	"seri_parmak": [
		{"key": "sp_per", "name": "Hızlı Parmak", "text": "Yığın başına silah hızı %2 artar.", "add": {"sp_per": 0.02}, "cap": 3},
		{"key": "sp_dur", "name": "Uzun Seri", "text": "Yığınlar 0,75 saniye daha uzun sürer.", "add": {"sp_dur": 0.75}, "cap": 3},
		{"key": "sp_cap", "name": "Çifte Seri", "text": "Yığın sınırı 1 artar.", "add": {"sp_cap": 1}, "cap": 3},
		{"key": "range", "name": "Uzun Namlu", "text": "Menzil %8 artar.", "add": {"range_mult": 0.08}, "cap": 3},
	],
	"sicrayan_zehir": [
		{"key": "poison_dps", "name": "Ağır Zehir", "text": "Zehir hasarı saniyede gücünün %5'i kadar artar.", "add": {"poison_dps": 0.05}, "cap": 3},
		{"key": "poison_dur", "name": "Uzun Etki", "text": "Zehir 1 saniye daha uzun sürer.", "add": {"poison_dur": 1.0}, "cap": 3},
		{"key": "leap_ap", "name": "Keskin Damla", "text": "Sıçrayan damlanın hasarı gücünün %15'i kadar artar.", "add": {"leap_ap": 0.15}, "cap": 4},
		{"key": "leap_hops", "name": "Uzun Zincir", "text": "Bir zincir 1 kez daha sıçrar.", "add": {"leap_hops": 1}, "cap": 2},
		{"key": "leap_range", "name": "Uzak Sıçrayış", "text": "Sıçrama menzili 20 birim uzar.", "add": {"leap_range": 20.0}, "cap": 3},
	],
	"delici_mermi": [
		{"key": "pierce", "name": "Sivri Uç", "text": "Mermi 1 düşman daha deler.", "add": {"pierce": 1}, "cap": 3},
		{"key": "pierce_ramp", "name": "Kinetik Enerji", "text": "Delinen her düşmanla mermi hasarı %5 daha artar.", "add": {"pierce_ramp": 0.05}, "cap": 3},
		{"key": "pierce_pct", "name": "Sert Çekirdek", "text": "Delinen düşmanlara giden hasar %8 artar.", "add": {"pierce_pct": 0.08}, "cap": 3},
		{"key": "proj_speed", "name": "Hızlı Mermi", "text": "Mermi %10 daha hızlı uçar.", "add": {"proj_speed": 0.1}, "cap": 3},
	],
	"yankilanan_buyu": [
		{"key": "echo_dmg", "name": "Güçlü Yankı", "text": "Yarık patlamasının hasarı silah hasarının %10'u kadar artar.", "add": {"echo_dmg": 0.1}, "cap": 4},
		{"key": "echo_radius", "name": "Geniş Yankı", "text": "Patlama alanı 6 birim büyür.", "add": {"echo_radius": 6.0}, "cap": 3},
		{"key": "echo_delay", "name": "Hızlı Yarık", "text": "Yarık 0,1 saniye daha erken patlar.", "add": {"echo_delay": -0.1}, "cap": 3},
		{"key": "echo_pity", "name": "Sık Yankı", "text": "Yarık her 3. yerine her 2. isabette açılır.", "add": {"echo_pity": -1}, "cap": 1, "rare_only": true},
	],
	"uclu_ok": [
		{"key": "fan_dmg", "name": "Keskin Yan Oklar", "text": "Yan okların hasarı ana okun %8'i kadar artar.", "add": {"fan_dmg": 0.08}, "cap": 3},
		{"key": "fan_extra", "name": "Geniş Yelpaze", "text": "Yelpazeye 1 yan ok eklenir.", "add": {"fan_extra": 1}, "cap": 2},
		{"key": "range", "name": "Uzun Atış", "text": "Menzil %8 artar.", "add": {"range_mult": 0.08}, "cap": 3},
		{"key": "fan_every", "name": "Seri Çekiş", "text": "Yelpaze her 3. yerine her 2. atışta çıkar.", "add": {"fan_every": -1}, "cap": 1, "rare_only": true},
	],
	"balista": [
		{"key": "bal_ap", "name": "Demir Uç", "text": "Balista okunun hasarı gücünün %20'si kadar artar.", "add": {"bal_ap": 0.2}, "cap": 4},
		{"key": "bal_radius", "name": "Geniş Krater", "text": "Balista okunun alanı 7 birim büyür.", "add": {"bal_radius": 7.0}, "cap": 3},
		{"key": "range", "name": "Uzun Kundak", "text": "Menzil %8 artar.", "add": {"range_mult": 0.08}, "cap": 3},
		{"key": "bal_every", "name": "Sık Kuşatma", "text": "Balista oku her 4. yerine her 3. atışta düşer.", "add": {"bal_every": -1}, "cap": 1, "rare_only": true},
	],
	"seken_celik": [
		{"key": "rico_count", "name": "Çift Sekme", "text": "Çakram 1 kez daha seker.", "add": {"rico_count": 1}, "cap": 2},
		{"key": "rico_dmg", "name": "Keskin Kenar", "text": "Sekme hasarı %8 artar.", "add": {"rico_dmg": 0.08}, "cap": 3},
		{"key": "rico_range", "name": "Uzun Kol", "text": "Sekme menzili 15 birim uzar.", "add": {"rico_range": 15.0}, "cap": 3},
		{"key": "range", "name": "Geniş Yay", "text": "Menzil %8 artar.", "add": {"range_mult": 0.08}, "cap": 3},
	],
	"kirik_buz": [
		{"key": "blast_radius", "name": "Geniş Soğuk", "text": "Kırağı patlamasının alanı 6 birim büyür.", "add": {"blast_radius": 6.0}, "cap": 3},
		{"key": "blast_freeze_dur", "name": "Derin Kırağı", "text": "Donma 0,4 saniye daha uzun sürer.", "add": {"blast_freeze_dur": 0.4}, "cap": 3},
		{"key": "blast_slow", "name": "Sert Ayaz", "text": "Yavaşlatma %5 artar.", "add": {"blast_slow": 0.05}, "cap": 3},
		{"key": "frozen_vuln", "name": "Kırılgan Buz", "text": "Donmuş düşman herkesten ve her şeyden %7 fazla hasar alır.", "add": {"frozen_vuln": 0.07}, "cap": 3},
		{"key": "range", "name": "Uzun Asa", "text": "Menzil %8 artar.", "add": {"range_mult": 0.08}, "cap": 3},
	],
	"kivilcim_yagmuru": [
		{"key": "spark_ap", "name": "Güçlü Kıvılcım", "text": "Kıvılcım hasarı gücünün %4'ü kadar artar.", "add": {"spark_ap": 0.04}, "cap": 3},
		{"key": "spark_gap", "name": "Sık Kıvılcım", "text": "Kıvılcımlar 0,03 saniye daha sık patlar.", "add": {"spark_gap": -0.03}, "cap": 3},
		{"key": "spark_dur", "name": "Uzun Yağmur", "text": "Kıvılcım yağmuru 0,5 saniye daha uzun sürer.", "add": {"spark_dur": 0.5}, "cap": 3},
		{"key": "spark_area", "name": "Geniş Alan", "text": "Kıvılcımların yağdığı alan 7 birim büyür.", "add": {"spark_area": 7.0}, "cap": 3},
		{"key": "area", "name": "Büyük Fitil", "text": "Dinamit patlamasının alanı %6 büyür.", "add": {"aoe_mult": 0.06}, "cap": 3},
	],
	"kanli_pence": [
		{"key": "kp_ap", "name": "Derin Biçiş", "text": "Kanama hasarı saniyede gücünün %3'ü kadar artar.", "add": {"kp_ap": 0.03}, "cap": 3},
		{"key": "kp_dur", "name": "Uzun Kanama", "text": "Kanama 0,75 saniye daha uzun sürer.", "add": {"kp_dur": 0.75}, "cap": 3},
		{"key": "kp_leech", "name": "Kan Emici", "text": "Can emme %0,5 artar.", "add": {"kp_leech": 0.005}, "cap": 2},
		{"key": "area", "name": "Geniş Biçim", "text": "Savuruş alanı %6 büyür.", "add": {"aoe_mult": 0.06}, "cap": 3},
	],
	"sismik_dalga": [
		{"key": "seis_chance", "name": "Halka Yankısı", "text": "Dalga ihtimali %4 artar.", "add": {"seis_chance": 0.04}, "cap": 3},
		{"key": "seis_radius", "name": "Genişleyen Halka", "text": "Dalganın yarıçapı 10 birim büyür.", "add": {"seis_radius": 10.0}, "cap": 3},
		{"key": "seis_ap", "name": "Tok Darbe", "text": "Dalga hasarı gücünün %8'i kadar artar.", "add": {"seis_ap": 0.08}, "cap": 3},
		{"key": "seis_targets", "name": "Kalabalık Sarsıntı", "text": "Dalga tam hasarla 1 düşmana daha vurur.", "add": {"seis_targets": 1}, "cap": 3},
	],
	"wind_sword": [
		{"key": "wave_chance", "name": "Yükselen Akım", "text": "Rüzgâr dalgası ihtimali %6 artar.", "add": {"wave_chance": 0.06}, "cap": 3},
		{"key": "wave_ap", "name": "Hırçın Rüzgâr", "text": "Dalga hasarı gücünün %8'i kadar artar.", "add": {"wave_ap": 0.08}, "cap": 3},
		{"key": "wave_size", "name": "Genişleyen Tayfun", "text": "Dalganın boyu ve menzili %12 büyür.", "add": {"wave_range": 21.6, "wave_width": 4.8}, "cap": 3},
		{"key": "wave_push", "name": "Sert Rüzgâr", "text": "Dalganın itmesi 10 birim artar.", "add": {"wave_push": 10.0}, "cap": 3},
	],
	"goz_kamastiran": [
		{"key": "dz_need", "name": "Hızlı Kamaşma", "text": "Kamaşma için gereken süre 0,3 saniye kısalır.", "add": {"dz_need": -0.3}, "cap": 3},
		{"key": "dz_dur", "name": "Uzun Kamaşma", "text": "Kamaşma 0,25 saniye, bosslardaki zayıflatma 0,5 saniye daha uzun sürer.", "add": {"dz_dur": 0.25, "dz_boss": 0.5}, "cap": 3},
		{"key": "dz_boss_pct", "name": "Derin Zayıflatma", "text": "Boss ve elitlerin hasar düşüşü %3 artar.", "add": {"dz_boss_pct": 0.03}, "cap": 3},
		{"key": "range", "name": "Uzun Işın", "text": "Işın menzili %8 artar.", "add": {"range_mult": 0.08}, "cap": 3},
	],
	"cirit": [
		{"key": "cirit_ap", "name": "Ağır Uç", "text": "Cirit hasarı gücünün %10'u kadar artar.", "add": {"cirit_ap": 0.1}, "cap": 4},
		{"key": "cirit_range", "name": "Uzun Atış", "text": "Cirit 30 birim daha uzağa ve %10 daha hızlı uçar.", "add": {"cirit_range": 30.0, "cirit_speed": 0.1}, "cap": 3},
		{"key": "range", "name": "Uzun Sap", "text": "Saplama menzili %6 artar.", "add": {"range_mult": 0.06}, "cap": 3},
		{"key": "cirit_every", "name": "Hafif Cirit", "text": "Cirit her 4. yerine her 3. saplamada atılır.", "add": {"cirit_every": -1}, "cap": 1, "rare_only": true},
	],
	"siper": [
		{"key": "siper_ap", "name": "Ağır Darbe", "text": "Darbe hasarı gücünün %10'u kadar artar.", "add": {"siper_ap": 0.0667}, "cap": 4},
		{"key": "siper_guard", "name": "Sağlam Siper", "text": "Önden gelen menzilli hasar %5 daha az işler.", "add": {"siper_guard": 0.05}, "cap": 3},
		{"key": "siper_push", "name": "Sert İtiş", "text": "Geri itme %15 artar.", "add": {"siper_push": 0.15}, "cap": 3},
		{"key": "area", "name": "Geniş Kalkan", "text": "Darbe alanı %6 büyür.", "add": {"aoe_mult": 0.06}, "cap": 3},
	],
	"denge": [
		{"key": "ys_shield", "name": "Kalın Sayfa", "text": "Vuruş başına kalkan gücünün %1'i kadar artar.", "add": {"ys_shield": 0.01}, "cap": 3},
		{"key": "yin_ap", "name": "Ağır Yin", "text": "Hasara dönen kalkan gücünün %5'i kadar artar.", "add": {"yin_ap": 0.05}, "cap": 3},
		{"key": "yang", "name": "Sıcak Yang", "text": "Yang eşiği %3, kalkan çarpanı 0,15 artar.", "add": {"yang_th": 0.03, "yang_mult": 0.15}, "cap": 3},
		{"key": "range", "name": "Uzun Erim", "text": "Menzil %8 artar.", "add": {"range_mult": 0.08}, "cap": 3},
	],
	"dip_atis": [
		{"key": "pellets", "name": "Çift Dolum", "text": "Her atışa 1 saçma eklenir.", "add": {"pellets": 1}, "cap": 3},
		{"key": "pellet_ap", "name": "Ağır Saçma", "text": "Saçma başına hasar gücünün %3'ü kadar artar.", "add": {"pellet_bonus": 0.0714}, "cap": 3},
		{"key": "cone_mult", "name": "Sıkı Demet", "text": "Koni %10 daralır; uzaktaki hedefe daha çok saçma isabet eder.", "add": {"cone_mult": -0.1}, "cap": 3},
		{"key": "range", "name": "Uzun Namlu", "text": "Menzil %6 artar.", "add": {"range_mult": 0.06}, "cap": 3},
	],
	"kizisan_namlu": [
		{"key": "mag_add", "name": "Uzatılmış Şarjör", "text": "Şarjör 4 mermi büyür.", "add": {"mag_add": 4}, "cap": 4},
		{"key": "reload_cut", "name": "Hızlı Doldurma", "text": "Doldurma süresi %8 kısalır.", "add": {"reload_cut": 0.08}, "cap": 3},
		{"key": "ramp_speed", "name": "Çabuk Isınma", "text": "Namlu daha çabuk ısınır: her atış %8 yerine %9 daha çabuk çıkar.", "add": {"ramp_speed": 0.13}, "cap": 3},
		{"key": "hot_start", "name": "Ilık Namlu", "text": "Şarjörün ilk atışları daha hızlı başlar (saniyede ~2 yerine ~2,5 mermi).", "add": {"hot_start": 3}, "cap": 3},
	],
}


static func stat_pool(id: String) -> Array:
	return STAT_POOL.get(id, [])


const UPGRADE_SLOTS := 3


static func upgrade_groups(id: String) -> Array:
	var keys: Array = stat_pool(id).map(func(s: Dictionary) -> String: return str(s["key"]))
	var out: Array = []
	var n: int = keys.size()
	var at: int = 0
	for g in UPGRADE_SLOTS:
		var take: int = n / UPGRADE_SLOTS + (1 if g < n % UPGRADE_SLOTS else 0)
		if take <= 0:
			continue
		out.append(keys.slice(at, at + take))
		at += take
	return out


static func pool_units(id: String) -> int:
	var u: int = 0
	for s: Dictionary in stat_pool(id):
		u += int(s["cap"])
	return u


static func stat_def(id: String, key: String) -> Dictionary:
	for s: Dictionary in stat_pool(id):
		if str(s["key"]) == key:
			return s
	return {}
