extends RefCounted


const TRAITS := {
	"dagger": "kanayan_kesikler", "pence": "kanli_pence", "topuz": "sismik_dalga", "uzunkilic": "wind_sword",
	"fire_staff": "ates_nefesi", "lightning_staff": "zincir_yildirim", "tabanca": "seken_kursun", "tuftuf": "sicrayan_zehir",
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
		"upgrades": [
			{"name": "Kavurucu Uç", "text": "Alevin ucundaki ateş bulutuna yakalanan düşmanlar %40 fazla hasar alır.",
				"set": {"tip_bonus": 0.4}},
			{"name": "Yoğun Alev", "text": "Püskürtme %20 daha sık hasar verir (0,36 → 0,30 saniyede bir).", "add": {"spray_rate": 0.2}},
			{"name": "Kalıcı Yanık", "text": "Yanma süresi %30 uzar (3 → 3,9 saniye).", "add": {"elem_dur_mult": 0.3}},
			{"name": "Nefes Basıncı", "text": "Alev değdiği düşmanları hafifçe geri iterek yaklaşmalarını engeller (bosslar hariç).", "set": {"spray_push": 14.0}},
		],
		"final": {"name": "Ejderha Nefesi", "text": "Isınan Nefes: kesintisiz püskürttükçe alev ısınır, hasarı her saniye %15 artar (en çok %45; püskürtme kesilince sıfırlanır). Alevin ucuna saniyede bir lav birikintisi düşer: 3 saniye kalır, içindekiler saniyede gücünün %20'si kadar yanar.",
			"set": {"heat": true, "heat_rate": 0.15, "heat_cap": 0.45, "dragon": true}},
	},
	"wind_sword": {
		"weapons": ["uzunkilic"], "name": "Wind Sword", "element": "fiziksel",
		"desc": "Bazı savuruşlar ileri doğru bir rüzgâr dalgası çıkarır; dalga değdiği düşmanlara vurur ve onları geri savurur.",
		"base": {"text": "Her savuruş %50 ihtimalle ileri doğru 180 birim giden bir rüzgar dalgası yaratır: değdiği düşmanlara gücünün %75'i kadar hasar verir ve onları 60 birim savurur.",
			"set": {"wave_chance": 0.5, "wave_ap": 0.75, "wave_range": 180.0, "wave_width": 40.0, "wave_push": 60.0, "wave_slow": 0.0}},
		"upgrades": [
			{"name": "Yükselen Akım", "text": "Rüzgar dalgası oluşturma şansı: %50 → %65.", "add": {"wave_chance": 0.15}},
			{"name": "Hırçın Rüzgar", "text": "Rüzgar dalgasının hasarı: gücünün %75'i → %95'i.", "add": {"wave_ap": 0.2}},
			{"name": "Hava Presi", "text": "İtme mesafesi %40 artar (60 → 84 birim) ve savrulan düşmanlar 1,5 saniye %30 yavaşlar.",
				"add": {"wave_push": 24.0}, "set": {"wave_slow": 0.3}},
			{"name": "Genişleyen Tayfun", "text": "Rüzgar dalgasının genişliği ve menzili %35 büyür (menzil 180 → 243 birim).",
				"add": {"wave_range": 63.0, "wave_width": 14.0}},
		],
		"final": {"name": "Fırtına Biçici", "text": "Her savuruş rüzgar dalgası yaratır. Dalganın duvara ya da engele çarptırdığı düşmanlar %100 ek hasar alır ve 1 saniye sersemler.",
			"set": {"wave_chance_final": 1.0, "wall_slam": true}},
	},
	"sismik_dalga": {
		"weapons": ["topuz"], "name": "Sismik Dalga", "element": "fiziksel",
		"desc": "Bazı vuruşlar yerden bir şok dalgası yayar; dalga çevredeki düşmanlara hasar verir ve onları sarsar.",
		"base": {"text": "Her vuruş %40 ihtimalle vuruş noktasından yayılan bir dalga çıkarır (4 vuruş üst üste çıkmazsa sonraki kesin çıkar): 110 birim içindeki en yakın 4 düşmana gücünün %50'si kadar hasar verir (kalabalıkta fazlası %35'ini alır) ve hepsini 20 birim sarsar (balyozun menzilinden atmaz).",
			"set": {"seis_chance": 0.40, "seis_pity": 4, "seis_radius": 110.0, "seis_ap": 0.5, "seis_push": 20.0, "seis_pulses": 1, "seis_targets": 4}},
		"upgrades": [
			{"name": "Halka Yankısı", "text": "Dalga ihtimali: %40 → %50.", "add": {"seis_chance": 0.10}},
			{"name": "Genişleyen Halka", "text": "Dalganın yarıçapı %25 büyür (110 → 137,5 birim).", "add": {"seis_radius": 27.5}},
			{"name": "Tok Darbe", "text": "Dalganın hasarı gücünün %50'si → %70'i olur, itme 20 → 30 birim.", "add": {"seis_ap": 0.2, "seis_push": 10.0}},
			{"name": "Çift Nabız", "text": "Tek dalga yerine art arda 2 dalga yayılır.", "add": {"seis_pulses": 1}},
		],
		"final": {"name": "Episantr", "text": "Dalga ihtimali %60 olur. Dalga düşmanları 1,5 saniye yere serer (sersemletir); savrulan düşmanlar birbirine çarparsa ikisi de gücünün %30'u kadar hasar alır.",
			"set": {"seis_chance_final": 0.6, "seis_knockdown": 1.5, "seis_collide": 0.3}},
	},
	"kanayan_kesikler": {
		"weapons": ["dagger"], "name": "Kanayan Kesikler", "element": "kanama",
		"desc": "Her vuruş kanama bırakır ve kanamalar üst üste biner. Kombonun 3. vuruşu hedefteki tüm kanamayı tek seferde patlatır.",
		"base": {"text": "Her vuruş 4 saniyelik bir kanama yığını bırakır (yığın başına saniyede gücünün %6'sı). Yığınlar 5'e kadar üst üste biner. Kombonun 3. vuruşu hedefteki kanamaları anında patlatır: kalan hasarın tamamı tek seferde verilir.",
			"set": {"kb_ap": 0.06, "kb_dur": 4.0, "kb_cap": 5, "kb_combo": 3, "kb_burst": 1.0, "kb_spread": false}},
		"upgrades": [
			{"name": "Derin Kesik", "text": "Kanama hasarı: yığın başına saniyede gücünün %6'sı → %8'i.", "add": {"kb_ap": 0.02}},
			{"name": "Uzun Kanama", "text": "Kanama 2 saniye daha uzun sürer (4 → 6 sn).", "add": {"kb_dur": 2.0}},
			{"name": "Kalın Damar", "text": "Kanama yığın sınırı 5 → 8.", "add": {"kb_cap": 3}},
			{"name": "Kan Patlaması", "text": "Kombonun 3. vuruşundaki patlama hasarı %50 artar.", "add": {"kb_burst": 0.5}},
		],
		"final": {"name": "Kızıl Hasat", "text": "Kanayan bir düşman ölünce yığınlarının tamamı 100 birim içindeki en yakın düşmana geçer. Patlatma kombosu 3 vuruştan 2 vuruşa düşer.",
			"set": {"kb_spread": true, "kb_combo": 2}},
	},
	"kanli_pence": {
		"weapons": ["pence"], "name": "Kanlı Tırpan", "element": "kanama",
		"desc": "Tırpan darbeleri kanama bırakır; ana hedefe her vurduğunda biraz can kazanırsın.",
		"base": {"text": "Her tırpan darbesi 3 saniyelik kanama bırakır (ana hedefte saniyede gücünün %30'u, alandaki diğer yaratıklarda %20'si; birikmez, her vuruş süreyi yeniler). Ana hedefe her tırpan darbesinde verdiğin hasarın %1'i kadar can kazanırsın (alandaki diğer yaratıklardan ve kanama hasarından can gelmez).",
			"set": {"kp_ap": 0.30, "kp_area": 0.6667, "kp_dur": 3.0, "kp_leech": 0.01, "bleeding_bonus": 0.0, "kp_kill_haste": 0.0, "kp_kill_heal": 0.0}},
		"upgrades": [
			{"name": "Derin Biçiş", "text": "Kanama hasarı: saniyede gücünün %30'u → %35'i (alandaki diğerlerinde %20 → %23).", "add": {"kp_ap": 0.05}},
			{"name": "Uzun Kanama", "text": "Kanama 1,5 saniye daha uzun sürer (3 → 4,5 sn).", "add": {"kp_dur": 1.5}},
			{"name": "Kan Emici", "text": "Can emme oranı: %1 → %2.", "add": {"kp_leech": 0.01}},
			{"name": "Yırtıcı Darbe", "text": "Kanayan düşmana verdiğin hasar %15 artar.", "set": {"bleeding_bonus": 0.15}},
		],
		"final": {"name": "Kan Susuzluğu", "text": "Kanayan bir düşmanı öldürdüğünde 3 saniye boyunca saldırı hızın %20 artar ve maksimum canının %0,5'i kadar iyileşirsin.",
			"set": {"kp_kill_haste": 0.2, "kp_kill_heal": 0.005}},
	},
	"zincir_yildirim": {
		"weapons": ["lightning_staff"], "name": "Zincir Yıldırım", "element": "sok",
		"desc": "Kesintisiz bir şimşek ışını tutar; ışın hedeften yakındaki düşmanlara da zincirleme atlar.",
		"base": {"text": "Işın hedefinden en yakın 2 düşmana atlar (165 birim içinde, hasarın %50'si).",
			"set": {"chain_add": 2, "chain_pct": 0.50, "chain_range": 0.75, "chain_slow": 0.0}},
		"upgrades": [
			{"name": "Güçlü Atlayış", "text": "Atlayan şimşeğin hasarı: ışının %50'si → %65'i.", "add": {"chain_pct": 0.15}},
			{"name": "Geniş Zincir", "text": "Atlama menzili %40 uzar (165 → 231 birim).", "add": {"chain_range": 0.3}},
			{"name": "Üçüncü Halka", "text": "Atlama sayısı 2 → 3.", "add": {"chain_add": 1}},
			{"name": "Çarpılma", "text": "Atlayan şimşeğin vurduğu düşmanlar 1 saniye %25 yavaşlar.", "set": {"chain_slow": 0.25}},
		],
		"final": {"name": "Fırtına Zinciri", "text": "Atlama sayısı 2 daha artar ve atlayan şimşeklerin hasarı ışının %100'üne çıkar.",
			"add": {"chain_add": 2}, "set": {"chain_pct": 1.0}},
	},
	"seken_kursun": {
		"weapons": ["tabanca"], "name": "Seken Kurşun", "element": "fiziksel",
		"desc": "Mermiler vurdukları düşmandan yakındaki başka bir düşmana seker. Şarjör boyunca isabet ettirdikçe sekme sayısı artar.",
		"base": {"text": "İsabet eden mermi 120 birim içindeki başka bir düşmana seker; her sekiş bir öncekinin %60'ı kadar hasar verir. Şarjörün ilk mermisi 1 kez seker, isabet eden her atış sonraki mermilerin sekmesini 1 artırır (en çok 5). Şarjör değişince sayı başa döner.",
			"set": {"sk_start": 1, "sk_cap": 5, "sk_keep": 0.6, "sk_range": 120.0, "sk_last": false}},
		"upgrades": [
			{"name": "Sert Çekirdek", "text": "Sekişte korunan hasar: %60 → %70.", "add": {"sk_keep": 0.1}},
			{"name": "Uzun Sekiş", "text": "Sekme mesafesi: 120 → 160 birim.", "add": {"sk_range": 40.0}},
			{"name": "Hazır Namlu", "text": "Şarjörün ilk mermisi 1 yerine 2 kez seker.", "add": {"sk_start": 1}},
			{"name": "Bitmeyen Yol", "text": "En fazla sekme sayısı: 5 → 7.", "add": {"sk_cap": 2}},
		],
		"final": {"name": "Son Kurşun", "text": "Şarjörün son mermisi sekerken hasar kaybetmez; yakında yeni düşman kalmazsa daha önce vurduklarına birer kez daha seker.",
			"set": {"sk_last": true}},
	},
	"sicrayan_zehir": {
		"weapons": ["tuftuf"], "name": "Sıçrayan Zehir", "element": "zehir",
		"desc": "Atışların düşmanı zehirler. Zehirli düşman ölünce zehir yakındaki başka bir düşmana sıçrar.",
		"base": {"text": "Her atış düşmanı 6 saniye zehirler (saniyede gücünün %50'si; yığılmaz, tekrar vurmak yalnızca süreyi tazeler). Zehirlediğin düşman zehirliyken ölürse (kim öldürürse öldürsün) cesedinden bir damla 160 birim içindeki en yakın düşmana sıçrar: gücünün %100'ü kadar hasar verir ve onu da zehirler. Bir zincir en çok 4 kez sıçrar.",
			"set": {"poison_stacks": 1, "poison_dps": 0.50, "poison_dur": 6.0, "poison_cap": 1.0, "leap_ap": 1.0, "leap_range": 160.0, "leap_hops": 4, "leap_count": 1}},
		"upgrades": [
			{"name": "Keskin Damla", "text": "Sıçrama hasarı: gücünün %100'ü → %120'si.", "add": {"leap_ap": 0.2}},
			{"name": "Uzun Zincir", "text": "Bir zincir en çok 4 → 5 kez sıçrar.", "add": {"leap_hops": 1}},
			{"name": "Uzak Sıçrayış", "text": "Sıçrama menzili 160 → 200 birim.", "add": {"leap_range": 40.0}},
			{"name": "Uzun Etki", "text": "Zehir 2 saniye daha uzun sürer (6 → 8 sn); zehirli düşmanın ölüp damla sıçratabileceği süre de uzar.", "add": {"poison_dur": 2.0}},
		],
		"final": {"name": "Kara Veba", "text": "Zehirli düşman ölünce iki damla iki ayrı düşmana sıçrar.", "set": {"leap_count": 2}},
	},
	"delici_mermi": {
		"weapons": ["tufek"], "name": "Delici Mermi", "element": "fiziksel",
		"desc": "Mermi ilk düşmanda durmaz, arkasındaki düşmanları da delip geçer.",
		"base": {"text": "Mermi arkasındaki 2 düşmanı da deler (toplam 3 düşmana vurur); delinen düşmanlar hasarın %70'ini alır.",
			"set": {"pierce": 2, "pierce_pct": 0.7, "pierce_ramp": 0.0, "proj_speed": 1.0, "slow_pct": 0.0, "shield_pen": 0.0}},
		"upgrades": [
			{"name": "Sivri Uç", "text": "Delinen düşman sayısı 2 → 3.", "add": {"pierce": 1}},
			{"name": "Kinetik Enerji", "text": "Delinen her düşmanla mermi hasarı %10 artar.", "add": {"pierce_ramp": 0.10}},
			{"name": "Hızlı Mermi", "text": "Mermi %25 daha hızlı uçar.", "set": {"proj_speed": 1.25}},
			{"name": "Ezici Darbe", "text": "Vurulan düşmanlar 1 saniye %20 yavaşlar.", "set": {"slow_pct": 0.2, "slow_dur": 1.0}},
		],
		"final": {"name": "Zırh Delen Salvo", "text": "Mermi 3 düşman daha deler ve düşmanların kalkan korumasını %30 yok sayar.",
			"add": {"pierce": 3}, "set": {"shield_pen": 0.3}},
	},
	"dip_atis": {
		"weapons": ["pompali"], "name": "Dip Atış", "element": "fiziksel",
		"desc": "Her atış koni şeklinde saçma saçar; hedefe ne kadar yakınsan o kadar çok saçma isabet eder.",
		"base": {"text": "Her atış 6 saçma atar (14°'lik, ortaya yoğun koni); her saçma gücünün %42'sini vurur. Yakındaki hedefe hepsi isabet eder (toplam %252), orta mesafede 4, uzakta 2 saçma.",
			"set": {"pellets": 6, "cone_mult": 1.0, "push": 0.0, "full_every": 0, "pellet_bonus": 0.0}},
		"upgrades": [
			{"name": "Çift Dolum", "text": "Saçma sayısı 2 artar (6 → 8).", "add": {"pellets": 2}},
			{"name": "Sıkı Demet", "text": "Koni %35 daralır (14° → 9,1°); orta ve uzak mesafede daha çok saçma isabet eder.", "set": {"cone_mult": 0.65}},
			{"name": "Kırıcı Darbe", "text": "100 birim içinde vurduğun sıradan yaratıklar geri itilir (bosslar ve elitler itilmez).", "set": {"push": 28.0}},
			{"name": "Tam Yük", "text": "Her 4. atış çift yüktür: saçma sayısı iki katına çıkar ve koni %30 genişler.", "set": {"full_every": 4}},
		],
		"final": {"name": "Kasırga Yükü", "text": "Saçma sayısı 4 artar ve Tam Yük her 3. atışta çıkar.",
			"add": {"pellets": 4}, "set": {"full_every": 3}},
	},
	"kizisan_namlu": {
		"weapons": ["makineli"], "name": "Kızışan Namlu", "element": "fiziksel",
		"desc": "Şarjör yavaş başlar, ateş ettikçe hızlanır; şarjör bitince doldurulur ve hız başa döner.",
		"base": {"text": "30 mermilik şarjör. İlk atışlar saniyede ~2 mermi; her atış bir öncekinden %8 daha çabuk çıkar ve şarjörün son mermilerinde saniyede ~12 mermiye ulaşır. Şarjör bitince doldurulur (~3,4 sn) ve hız başa döner. Silah hızı hepsini hızlandırır.",
			"set": {"mag_add": 0, "hot_start": 0, "hot_dmg": 0.0, "ramp_floor_mult": 1.0, "hot_pierce": false, "reload_cut": 0.0, "ramp_speed": 0.0}},
		"upgrades": [
			{"name": "Uzatılmış Şarjör", "text": "Şarjör 10 mermi büyür (30 → 40); doldurma süresi değişmez. Eklenen mermiler en yüksek hızda çıkar.", "add": {"mag_add": 10}},
			{"name": "Tamburlu Şarjör", "text": "Şarjör 10 mermi daha büyür (diğer kartla birlikte 30 → 50); doldurma süresi değişmez.", "add": {"mag_add": 10}},
			{"name": "Sıcak Namlu", "text": "Doldurmadan sonra namlu soğumaz: yeni şarjör ısınmış başlar (ilk atışlar saniyede ~2 yerine ~5 mermi).", "set": {"hot_start": 10}},
			{"name": "Kızgın Mermiler", "text": "En yüksek hızdayken çıkan mermiler %25 fazla hasar verir.", "set": {"hot_dmg": 0.25}},
		],
		"final": {"name": "Kurşun Fırtınası", "text": "En yüksek hız %33 artar (saniyede ~12 → ~16 mermi). En yüksek hızdaki mermiler hedefi delip arkasındaki ilk düşmana da tam hasar verir.",
			"set": {"ramp_floor_mult": 0.75, "hot_pierce": true}},
	},
	"yankilanan_buyu": {
		"weapons": ["arcane"], "name": "Yankılanan Büyü", "element": "kaos",
		"desc": "Her 3. isabette hedefin yerinde bir kaos yarığı açılır; yarık kısa süre sonra patlayıp çevresine hasar verir.",
		"base": {"text": "Asanın her 3. isabeti (hangi düşmana olursa olsun) hedefin yerinde bir kaos yarığı açar. 0,8 saniye sonra yarık patlar: 45 birim içindekilere silah hasarının %100'ü kadar vurur.",
			"set": {"echo_chance": 0.0, "echo_pity": 2, "echo_delay": 0.8, "echo_dmg": 1.0, "echo_radius": 45.0, "echo_repeat": 0, "echo_stun": 0.0}},
		"upgrades": [
			{"name": "Sık Yankı", "text": "Yarık her 3. yerine her 2. isabette açılır.", "add": {"echo_pity": -1}},
			{"name": "Güçlü Yankı", "text": "Yankı patlamasının hasarı: silah hasarının %100'ü → %120'si.", "add": {"echo_dmg": 0.2}},
			{"name": "Geniş Yankı", "text": "Yankı patlamasının alanı 45 → 60 birim.", "add": {"echo_radius": 15.0}},
			{"name": "Çift Yankı", "text": "Yankı 0,5 saniye sonra bir kez daha patlar (hasarın %50'si).", "add": {"echo_repeat": 1}},
		],
		"final": {"name": "Çınlayan Boşluk", "text": "Yarık bir isabet daha erken açılır (Sık Yankı ile birlikte her isabette) ve patlamaya yakalananlar 0,5 saniye sersemler.",
			"add": {"echo_pity": -1}, "set": {"echo_stun": 0.5}},
	},
	"cirit": {
		"weapons": ["mizrak"], "name": "Cirit", "element": "fiziksel",
		"desc": "Saplama hedefin arkasındakilere de işler. Her 4. saplamada mızrağı fırlatırsın; cirit yolundaki herkesi deler.",
		"base": {"text": "Her 4. saplamada mızrağı hedefe doğru fırlatırsın: cirit senden 280 birim uzağa kadar düz bir hatta uçar ve yolundaki tüm düşmanlara gücünün %90'ı kadar hasar verir (saplamanın kendi hasarı da hedefe ve arkasındakilere işler). Mızrak 0,4 saniye sonra elinde yeniden belirir.",
			"set": {"cirit_every": 4, "cirit_range": 280.0, "cirit_speed": 1.0, "cirit_ap": 0.9, "cirit_vuln": 0.0, "cirit_skewer": 0}},
		"upgrades": [
			{"name": "Hafif Cirit", "text": "Cirit her 4. saplama yerine her 3. saplamada fırlatılır.", "add": {"cirit_every": -1}},
			{"name": "Uzun Atış", "text": "Ciritin menzili 280 → 360 birim, cirit %25 daha hızlı uçar.", "add": {"cirit_range": 80.0, "cirit_speed": 0.25}},
			{"name": "Ağır Uç", "text": "Ciritin hasarı: gücünün %90'ı → %120'si.", "add": {"cirit_ap": 0.3}},
			{"name": "Yarık Zırh", "text": "Ciritin vurduğu düşmanlar 3 saniye boyunca mızrağından %15 fazla hasar alır.", "set": {"cirit_vuln": 0.15}},
		],
		"final": {"name": "Şişleyen Cirit", "text": "Cirit vurduğu ilk 3 düşmanı ucuna geçirip yolun sonuna kadar sürükler ve orada yere çakılır: şişlenen düşmanlar 1 saniye sersemler ve gücünün %100'ü kadar ek hasar alır, çakıldığı yerin 70 birim çevresindekiler gücünün %50'si kadar hasar alır. Bosslar sürüklenmez, sadece hasar alır.",
			"set": {"cirit_skewer": 3}},
	},
	"uclu_ok": {
		"weapons": ["yay"], "name": "Üçlü Ok", "element": "fiziksel",
		"desc": "Her 3. atışta ana okun iki yanından yelpaze şeklinde ek oklar çıkar.",
		"base": {"text": "Her 3. atışta ana okun yanında 2 ok daha yelpaze halinde çıkar (yan oklar hasarın %60'ı).",
			"set": {"fan_every": 3, "fan_extra": 2, "fan_deg": 10.0, "fan_dmg": 0.6, "fan_haste": 0.0, "pierce": 0}},
		"upgrades": [
			{"name": "Seri Çekiş", "text": "Yelpaze her 3. atış yerine her 2. atışta çıkar.", "add": {"fan_every": -1}},
			{"name": "Keskin Yan Oklar", "text": "Yan okların hasarı: ana okun %60'ı → %75'i.", "add": {"fan_dmg": 0.15}},
			{"name": "Geniş Yelpaze", "text": "Yan ok sayısı 2 → 4 (toplam 5 ok).", "add": {"fan_extra": 2}},
			{"name": "Delici Uçlar", "text": "Oklar bir düşmanı delip geçer.", "set": {"pierce": 1}},
		],
		"final": {"name": "Ok Yağmuru Salvosu", "text": "Yan ok sayısı 2 daha artar ve her yelpazeden sonra 1,5 saniye boyunca saldırı hızın %30 artar.",
			"add": {"fan_extra": 2}, "set": {"fan_haste": 0.3}},
	},
	"balista": {
		"weapons": ["crossbow"], "name": "Balista", "element": "fiziksel",
		"desc": "Her 4. atışta isabet ettiğin yere gökten dev bir ok düşer ve çevresine hasar verir.",
		"base": {"text": "Her 4. atışın isabet ettiği yere dev bir balista oku düşer: 70 birim içindekilere gücünün %150'si kadar hasar verir.",
			"set": {"bal_every": 4, "bal_ap": 1.5, "bal_radius": 70.0, "bal_stun": 0.0, "bal_second": 0.0}},
		"upgrades": [
			{"name": "Sık Kuşatma", "text": "Balista oku her 4. atış yerine her 3. atışta düşer.", "add": {"bal_every": -1}},
			{"name": "Demir Uç", "text": "Balista okunun hasarı: gücünün %150'si → %200'ü.", "add": {"bal_ap": 0.5}},
			{"name": "Geniş Krater", "text": "Okun etki alanı %30 büyür (70 → 91 birim).", "add": {"bal_radius": 21.0}},
			{"name": "Sarsıcı Düşüş", "text": "Okun düştüğü yerdeki düşmanlar 0,5 saniye sersemler.", "set": {"bal_stun": 0.5}},
		],
		"final": {"name": "Çifte Kuşatma", "text": "Balista iki ok indirir: ikinci ok 0,45 saniye sonra aynı yere düşer ve ilk ok kadar vurur.",
			"set": {"bal_second": 1.0}},
	},
	"seken_celik": {
		"weapons": ["boomerang"], "name": "Seken Çelik", "element": "fiziksel",
		"desc": "Çakram çarptığı düşmandan önce yakındaki başka bir düşmana seker, sonra sana döner.",
		"base": {"text": "Çakram çarptığı düşmandan sana dönmek yerine 100 birim içindeki en yakın başka düşmana bir kez seker (sekmede hasarın %40'ı), sonra döner.",
			"set": {"rico_count": 1, "rico_dmg": 0.4, "rico_range": 100.0, "rico_slow": 0.0, "mill_dur": 0.0, "mill_tick": 0.3, "mill_ap": 0.15, "mill_radius": 32.0}},
		"upgrades": [
			{"name": "Çift Sekme", "text": "Sekme sayısı 1 → 2.", "add": {"rico_count": 1}},
			{"name": "Keskin Kenar", "text": "Sekme hasarı: %40 → %55.", "add": {"rico_dmg": 0.15}},
			{"name": "Uzun Kol", "text": "Sekme menzili %40 uzar (100 → 140 birim).", "add": {"rico_range": 40.0}},
			{"name": "Çentik", "text": "Sekerek vurulan düşmanlar 1 saniye %20 yavaşlar.", "set": {"rico_slow": 0.2}},
		],
		"final": {"name": "Çelik Değirmen", "text": "Çakram geri dönmeye başladığı yerde kendinin çelik bir kopyasını bırakır: kopya 2,5 saniye yerinde testere gibi döner ve 32 birim içindekilere 0,3 saniyede bir gücünün %15'i kadar vurur. Aynı anda en fazla 1 kopya olur.",
			"set": {"mill_dur": 2.5}},
	},
	"kirik_buz": {
		"weapons": ["buz_asasi"], "name": "Kırağı Patlaması", "element": "donma",
		"desc": "Asanın her isabeti patlayıp alandaki herkesi yavaşlatır; geliştirdikçe her patlama alandakileri dondurur.",
		"base": {"text": "Asanın her isabeti vurduğu yerde 52 birimlik bir kırağı patlaması açar: patlamanın içindeki herkes 3 saniye %30 yavaşlar.",
			"set": {"blast_radius": 52.0, "blast_slow": 0.3, "blast_slow_dur": 3.0, "blast_freeze_dur": 0.0, "freeze_lockout": 3.0, "frozen_vuln": 0.0}},
		"upgrades": [
			{"name": "Geniş Soğuk", "text": "Patlama alanı 52 → 70 birim.", "add": {"blast_radius": 18.0}},
			{"name": "Sert Ayaz", "text": "Yavaşlatma %30 → %45, süresi 3 → 5 saniye.", "add": {"blast_slow": 0.15, "blast_slow_dur": 2.0}},
			{"name": "İlk Kırağı", "text": "Her patlama alandaki herkesi 1,2 saniye dondurur. Çözülen düşman 3 saniye boyunca yeniden donmaz.", "set": {"blast_freeze_dur": 1.2}},
			{"name": "Derin Kırağı", "text": "Donma süresi 1,2 → 2 saniye ve donmuş düşmanlar herkesten ve her şeyden %20 fazla hasar alır.", "set": {"blast_freeze_dur": 2.0, "frozen_vuln": 0.2}},
		],
		"final": {"name": "Buzul Patlaması", "text": "Patlama alanı 70 → 88 birime çıkar ve donma süresi 3 saniyeye çıkar.",
			"set": {"blast_radius": 88.0, "blast_freeze_dur": 3.0}},
	},
	"kivilcim_yagmuru": {
		"weapons": ["fisek"], "name": "Kıvılcım Yağmuru", "element": "yanma",
		"desc": "Dinamit patladığı yerde birkaç saniye kıvılcım yağar; kıvılcımlar alandaki düşmanlara hasar verir.",
		"base": {"text": "Dinamit patlayınca patlama yerinde 3 saniye boyunca rastgele kıvılcım patlamaları olur: 45 birimlik alanda 0,4 saniyede bir, her biri 22 birim içine gücünün %25'i kadar vurur.",
			"set": {"spark_dur": 3.0, "spark_gap": 0.4, "spark_ap": 0.25, "spark_area": 45.0, "spark_radius": 22.0, "spark_count": 1, "spark_mult": 1.0}},
		"upgrades": [
			{"name": "Sık Kıvılcım", "text": "Kıvılcımlar 0,4 yerine 0,3 saniyede bir patlar.", "add": {"spark_gap": -0.1}},
			{"name": "Uzun Yağmur", "text": "Yağmur 1,5 saniye daha uzun sürer (3 → 4,5 sn).", "add": {"spark_dur": 1.5}},
			{"name": "Güçlü Kıvılcım", "text": "Kıvılcım hasarı: gücünün %25'i → %35'i.", "add": {"spark_ap": 0.10}},
			{"name": "Geniş Alan", "text": "Kıvılcımların yağdığı alan 45 → 65 birim.", "add": {"spark_area": 20.0}},
		],
		"final": {"name": "Kıvılcım Fırtınası", "text": "Her seferinde 2 kıvılcım patlar ve kıvılcım hasarları %50 artar.",
			"set": {"spark_count": 2, "spark_mult": 1.5}},
	},
	"goz_kamastiran": {
		"weapons": ["gokkusagi"], "name": "Göz Kamaştıran Işık", "element": "kutsal",
		"desc": "Işını bir düşmanda kesintisiz tutarsan gözü kamaşır ve kısa süre saldıramaz. Boss ve elitler bunun yerine daha az hasar verir.",
		"base": {"text": "Işını aynı düşmanda 3 saniye kesintisiz tutunca gözü 1,5 saniye kamaşır: saldıramaz, yetenek kullanamaz, yerinde yalpalar. Bosslar ve elitler kamaşmaz; onun yerine 3 saniye boyunca %20 az hasar verir. Işın başka hedefe geçerse ya da kesilirse süre sıfırlanır; ışın tuttukça kalınlaşıp parlar.",
			"set": {"dz_need": 3.0, "dz_dur": 1.5, "dz_boss": 3.0, "dz_vuln": 0.0, "dz_burst": 0.0, "dz_burst_r": 70.0, "dz_burst_stun": 0.75, "dz_boss_pct": 0.2}},
		"upgrades": [
			{"name": "Hızlı Kamaşma", "text": "Kamaşma için gereken süre 3 → 2 saniye.", "add": {"dz_need": -1.0}},
			{"name": "Uzun Kamaşma", "text": "Kamaşma 1,5 → 2,25 saniye sürer; bosslardaki zayıflatma 3 → 4,5 saniye.", "add": {"dz_dur": 0.75, "dz_boss": 1.5}},
			{"name": "Kör Nokta", "text": "Gözü kamaşmış düşman herkesten %20 fazla hasar alır.", "set": {"dz_vuln": 0.2}},
			{"name": "Işık Saçılması", "text": "Kamaşma anında 70 birim içindeki düşmanlar gücünün %60'ı kadar hasar alır ve 0,75 saniye kamaşır.",
				"set": {"dz_burst": 0.6}},
		],
		"final": {"name": "Gökkuşağı Mızrağı", "text": "Işın artık ilk düşmanda durmaz: görüş alanının sonuna kadar dümdüz ve kalın uzanır, yolundaki her düşmanı delip geçer ve hepsine tam hasar verir. Delinen her düşmanın kamaşma süresi aynı anda işler.",
			"set": {"beam_pierce": true}},
	},
	"siper": {
		"weapons": ["kalkan"], "name": "Siper", "element": "fiziksel",
		"desc": "Kalkanla vurursun: önündeki herkes hasar alır ve geri itilir. Baktığın yönden gelen menzilli hasar azalır.",
		"base": {"text": "Kalkan darbesi önündeki herkese gücünün %150'si kadar hasar verir ve geri iter. Kalkanın baktığı yönden gelen menzilli atışların hasarı %30 azalır.",
			"set": {"siper_guard": 0.0, "siper_push": 0.0, "siper_heavy": 0.0, "siper_slow": 0.0, "siper_wall": 0, "siper_ap": 0.0}},
		"upgrades": [
			{"name": "Sağlam Siper", "text": "Kalkanın baktığı yönden gelen menzilli atışların hasarı %30 yerine %50 azalır.", "set": {"siper_guard": 0.2}},
			{"name": "Sert İtiş", "text": "Darbenin geri itmesi %50 artar (45 → 67 birim; bosslar itilmez).", "set": {"siper_push": 0.5}},
			{"name": "Ağır Kenar", "text": "Mana kalkanın %50'nin üstündeyken darbe hasarı %30 artar (gücünün %150'si → %195'i).", "set": {"siper_heavy": 0.3}},
			{"name": "Sarsıcı Darbe", "text": "Darbenin vurduğu düşmanlar 1,5 saniye %25 yavaşlar.", "set": {"siper_slow": 0.25}},
		],
		"final": {"name": "Yıkılmaz Duvar", "text": "Her 5. darbe çevrendeki 140 birim içindeki herkese vurur: gücünün %225'i kadar hasar, 1 saniye sersemletme ve iki kat itme (90 birim; bosslar itilmez).",
			"set": {"siper_wall": 5}},
	},
	"denge": {
		"weapons": ["yinyang"], "name": "Denge", "element": "kutsal",
		"desc": "Her isabet en çok ihtiyacı olan oyuncuya kalkan verir. Herkesin kalkanı doluysa kalkan, hedefe ek hasar olarak döner.",
		"base": {"text": "Yin: kalkan alabilecek herkesin mana kalkanı doluysa vuruşun kalkanı boşa gitmez, hasara döner - hedef ayrıca gücünün %40'ı kadar hasar alır. Yang: mana kalkanı %30'un altındaki birine giden kalkan 1,25 katına çıkar (gücünün %10'u).",
			"set": {"ys_shield": 0.08, "yin_ap": 0.4, "yang_th": 0.3, "yang_mult": 1.25, "km_pct": 0.0, "km_dur": 2.0,
				"tc_every": 0, "tc_r": 90.0, "tc_dur": 3.0, "tc_ap": 0.35, "tc_shield": 0.05, "tc_yin": 0.1}},
		"upgrades": [
			{"name": "Kalın Sayfa", "text": "Vuruş başına kalkan: gücünün %8'i → %10'u.", "add": {"ys_shield": 0.02}},
			{"name": "Ağır Yin", "text": "Hasara dönen kalkan: gücünün %40'ı → %55'i.", "add": {"yin_ap": 0.15}},
			{"name": "Sıcak Yang", "text": "Yang eşiği %30 → %40, kalkan 1,25 kat → 1,6 kat.", "set": {"yang_th": 0.4, "yang_mult": 1.6}},
			{"name": "Kara Mühür", "text": "Kürenin vurduğu düşman 2 saniye boyunca %10 az hasar verir (bosslar dahil).", "set": {"km_pct": 0.1}},
		],
		"final": {"name": "Tai Chi Mührü", "text": "Her 6. vuruşta hedefin altında 90 birimlik dönen bir mühür açılır ve 3 saniye kalır: içindeki düşmanlar saniyede gücünün %35'i kadar hasar alır, mühür her saniye kalkanı en boş oyuncuya gücünün %5'i kadar mana kalkanı gönderir (kimse alamıyorsa mühürdeki düşmanlara gücünün %10'u kadar ek hasar olur).",
			"set": {"tc_every": 6}},
	},
}
