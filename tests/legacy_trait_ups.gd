extends RefCounted

const LEGACY := {
	"ates_nefesi": {
		"upgrades": [
			{"name": "Kavurucu Uç", "text": "Alevin ucundaki ateş bulutuna yakalanan düşmanlar %40 fazla hasar alır.",
				"set": {"tip_bonus": 0.4}},
			{"name": "Yoğun Alev", "text": "Püskürtme %20 daha sık hasar verir (0,36 → 0,30 saniyede bir).", "add": {"spray_rate": 0.2}},
			{"name": "Kalıcı Yanık", "text": "Yanma süresi %30 uzar (3 → 3,9 saniye).", "add": {"elem_dur_mult": 0.3}},
			{"name": "Nefes Basıncı", "text": "Alev değdiği düşmanları hafifçe geri iterek yaklaşmalarını engeller (bosslar hariç).", "set": {"spray_push": 14.0}},
		],
		"final": {"name": "Ejderha Nefesi", "text": "Isınan Nefes: kesintisiz püskürttükçe alev ısınır, hasarı her saniye %15 artar (en çok %45; püskürtme kesilince sıfırlanır). Alevin ucuna saniyede bir lav birikintisi düşer: 3 saniye kalır, içindekiler saniyede gücünün %20'si kadar yanar.",
			"set": {"heat": true, "heat_rate": 0.15, "heat_cap": 0.45, "dragon": true}}
	},
	"wind_sword": {
		"upgrades": [
			{"name": "Yükselen Akım", "text": "Rüzgar dalgası oluşturma şansı: %50 → %65.", "add": {"wave_chance": 0.15}},
			{"name": "Hırçın Rüzgar", "text": "Rüzgar dalgasının hasarı: gücünün %75'i → %95'i.", "add": {"wave_ap": 0.2}},
			{"name": "Hava Presi", "text": "İtme mesafesi %40 artar (60 → 84 birim) ve savrulan düşmanlar 1,5 saniye %30 yavaşlar.",
				"add": {"wave_push": 24.0}, "set": {"wave_slow": 0.3}},
			{"name": "Genişleyen Tayfun", "text": "Rüzgar dalgasının genişliği ve menzili %35 büyür (menzil 180 → 243 birim).",
				"add": {"wave_range": 63.0, "wave_width": 14.0}},
		],
		"final": {"name": "Fırtına Biçici", "text": "Her savuruş rüzgar dalgası yaratır. Dalganın duvara ya da engele çarptırdığı düşmanlar %100 ek hasar alır ve 1 saniye sersemler.",
			"set": {"wave_chance_final": 1.0, "wall_slam": true}}
	},
	"sismik_dalga": {
		"upgrades": [
			{"name": "Halka Yankısı", "text": "Dalga ihtimali: %40 → %50.", "add": {"seis_chance": 0.10}},
			{"name": "Genişleyen Halka", "text": "Dalganın yarıçapı %25 büyür (110 → 137,5 birim).", "add": {"seis_radius": 27.5}},
			{"name": "Tok Darbe", "text": "Dalganın hasarı gücünün %50'si → %70'i olur, itme 20 → 30 birim.", "add": {"seis_ap": 0.2, "seis_push": 10.0}},
			{"name": "Çift Nabız", "text": "Tek dalga yerine art arda 2 dalga yayılır.", "add": {"seis_pulses": 1}},
		],
		"final": {"name": "Episantr", "text": "Dalga ihtimali %60 olur. Dalga düşmanları 1,5 saniye yere serer (sersemletir); savrulan düşmanlar birbirine çarparsa ikisi de gücünün %30'u kadar hasar alır.",
			"set": {"seis_chance_final": 0.6, "seis_knockdown": 1.5, "seis_collide": 0.3}}
	},
	"kanayan_kesikler": {
		"upgrades": [
			{"name": "Derin Kesik", "text": "Kanama hasarı: yığın başına saniyede gücünün %6'sı → %8'i.", "add": {"kb_ap": 0.02}},
			{"name": "Uzun Kanama", "text": "Kanama 2 saniye daha uzun sürer (4 → 6 sn).", "add": {"kb_dur": 2.0}},
			{"name": "Kalın Damar", "text": "Kanama yığın sınırı 5 → 8.", "add": {"kb_cap": 3}},
			{"name": "Kan Patlaması", "text": "Kombonun 3. vuruşundaki patlama hasarı %50 artar.", "add": {"kb_burst": 0.5}},
		],
		"final": {"name": "Kızıl Hasat", "text": "Kanayan bir düşman ölünce yığınlarının tamamı 100 birim içindeki en yakın düşmana geçer. Patlatma kombosu 3 vuruştan 2 vuruşa düşer.",
			"set": {"kb_spread": true, "kb_combo": 2}}
	},
	"kanli_pence": {
		"upgrades": [
			{"name": "Derin Biçiş", "text": "Kanama hasarı: saniyede gücünün %30'u → %35'i (alandaki diğerlerinde %20 → %23).", "add": {"kp_ap": 0.05}},
			{"name": "Uzun Kanama", "text": "Kanama 1,5 saniye daha uzun sürer (3 → 4,5 sn).", "add": {"kp_dur": 1.5}},
			{"name": "Kan Emici", "text": "Can emme oranı: %1 → %2.", "add": {"kp_leech": 0.01}},
			{"name": "Yırtıcı Darbe", "text": "Kanayan düşmana verdiğin hasar %15 artar.", "set": {"bleeding_bonus": 0.15}},
		],
		"final": {"name": "Kan Susuzluğu", "text": "Kanayan bir düşmanı öldürdüğünde 3 saniye boyunca saldırı hızın %20 artar ve maksimum canının %0,5'i kadar iyileşirsin.",
			"set": {"kp_kill_haste": 0.2, "kp_kill_heal": 0.005}}
	},
	"zincir_yildirim": {
		"upgrades": [
			{"name": "Güçlü Atlayış", "text": "Atlayan şimşeğin hasarı: ışının %50'si → %65'i.", "add": {"chain_pct": 0.15}},
			{"name": "Geniş Zincir", "text": "Atlama menzili %40 uzar (165 → 231 birim).", "add": {"chain_range": 0.3}},
			{"name": "Üçüncü Halka", "text": "Atlama sayısı 2 → 3.", "add": {"chain_add": 1}},
			{"name": "Çarpılma", "text": "Atlayan şimşeğin vurduğu düşmanlar 1 saniye %25 yavaşlar.", "set": {"chain_slow": 0.25}},
		],
		"final": {"name": "Fırtına Zinciri", "text": "Atlama sayısı 2 daha artar ve atlayan şimşeklerin hasarı ışının %100'üne çıkar.",
			"add": {"chain_add": 2}, "set": {"chain_pct": 1.0}}
	},
	"seri_parmak": {
		"upgrades": [
			{"name": "Hızlı Parmak", "text": "Yığın başına saldırı hızı: %12 → %15.", "add": {"sp_per": 0.03}},
			{"name": "Uzun Seri", "text": "Yığınlar 1,5 saniye daha uzun sürer (3 → 4,5 sn).", "add": {"sp_dur": 1.5}},
			{"name": "Çifte Seri", "text": "Yığın sınırı 5 → 7.", "add": {"sp_cap": 2}},
			{"name": "Kurşun Yağmuru", "text": "3 ve üstü yığındayken her atış %20 ihtimalle ek bir mermi daha atar.", "set": {"sp_extra": 0.2}},
		],
		"final": {"name": "Ölüm Sağanağı", "text": "Yığın sınırı 3 artar ve sınıra ulaşınca her atış iki mermi atar.",
			"add": {"sp_cap": 3}, "set": {"sp_full_double": true}}
	},
	"sicrayan_zehir": {
		"upgrades": [
			{"name": "Keskin Damla", "text": "Sıçrama hasarı: gücünün %100'ü → %120'si.", "add": {"leap_ap": 0.2}},
			{"name": "Uzun Zincir", "text": "Bir zincir en çok 4 → 5 kez sıçrar.", "add": {"leap_hops": 1}},
			{"name": "Uzak Sıçrayış", "text": "Sıçrama menzili 160 → 200 birim.", "add": {"leap_range": 40.0}},
			{"name": "Uzun Etki", "text": "Zehir 2 saniye daha uzun sürer (6 → 8 sn); zehirli düşmanın ölüp damla sıçratabileceği süre de uzar.", "add": {"poison_dur": 2.0}},
		],
		"final": {"name": "Kara Veba", "text": "Zehirli düşman ölünce iki damla iki ayrı düşmana sıçrar.", "set": {"leap_count": 2}}
	},
	"delici_mermi": {
		"upgrades": [
			{"name": "Sivri Uç", "text": "Delinen düşman sayısı 2 → 3.", "add": {"pierce": 1}},
			{"name": "Kinetik Enerji", "text": "Delinen her düşmanla mermi hasarı %10 artar.", "add": {"pierce_ramp": 0.10}},
			{"name": "Hızlı Mermi", "text": "Mermi %25 daha hızlı uçar.", "set": {"proj_speed": 1.25}},
			{"name": "Ezici Darbe", "text": "Vurulan düşmanlar 1 saniye %20 yavaşlar.", "set": {"slow_pct": 0.2, "slow_dur": 1.0}},
		],
		"final": {"name": "Zırh Delen Salvo", "text": "Mermi 3 düşman daha deler ve düşmanların kalkan korumasını %30 yok sayar.",
			"add": {"pierce": 3}, "set": {"shield_pen": 0.3}}
	},
	"dip_atis": {
		"upgrades": [
			{"name": "Çift Dolum", "text": "Saçma sayısı 2 artar (6 → 8).", "add": {"pellets": 2}},
			{"name": "Sıkı Demet", "text": "Koni %35 daralır (14° → 9,1°); orta ve uzak mesafede daha çok saçma isabet eder.", "set": {"cone_mult": 0.65}},
			{"name": "Kırıcı Darbe", "text": "100 birim içinde vurduğun sıradan yaratıklar geri itilir (bosslar ve elitler itilmez).", "set": {"push": 28.0}},
			{"name": "Tam Yük", "text": "Her 4. atış çift yüktür: saçma sayısı iki katına çıkar ve koni %30 genişler.", "set": {"full_every": 4}},
		],
		"final": {"name": "Kasırga Yükü", "text": "Saçma sayısı 4 artar ve Tam Yük her 3. atışta çıkar.",
			"add": {"pellets": 4}, "set": {"full_every": 3}}
	},
	"kizisan_namlu": {
		"upgrades": [
			{"name": "Uzatılmış Şarjör", "text": "Şarjör 10 mermi büyür (30 → 40); doldurma süresi değişmez. Eklenen mermiler en yüksek hızda çıkar.", "add": {"mag_add": 10}},
			{"name": "Tamburlu Şarjör", "text": "Şarjör 10 mermi daha büyür (diğer kartla birlikte 30 → 50); doldurma süresi değişmez.", "add": {"mag_add": 10}},
			{"name": "Sıcak Namlu", "text": "Doldurmadan sonra namlu soğumaz: yeni şarjör ısınmış başlar (ilk atışlar saniyede ~2 yerine ~5 mermi).", "set": {"hot_start": 10}},
			{"name": "Kızgın Mermiler", "text": "En yüksek hızdayken çıkan mermiler %25 fazla hasar verir.", "set": {"hot_dmg": 0.25}},
		],
		"final": {"name": "Kurşun Fırtınası", "text": "En yüksek hız %33 artar (saniyede ~12 → ~16 mermi). En yüksek hızdaki mermiler hedefi delip arkasındaki ilk düşmana da tam hasar verir.",
			"set": {"ramp_floor_mult": 0.75, "hot_pierce": true}}
	},
	"yankilanan_buyu": {
		"upgrades": [
			{"name": "Sık Yankı", "text": "Yarık her 3. yerine her 2. isabette açılır.", "add": {"echo_pity": -1}},
			{"name": "Güçlü Yankı", "text": "Yankı patlamasının hasarı: silah hasarının %100'ü → %120'si.", "add": {"echo_dmg": 0.2}},
			{"name": "Geniş Yankı", "text": "Yankı patlamasının alanı 45 → 60 birim.", "add": {"echo_radius": 15.0}},
			{"name": "Çift Yankı", "text": "Yankı 0,5 saniye sonra bir kez daha patlar (hasarın %50'si).", "add": {"echo_repeat": 1}},
		],
		"final": {"name": "Çınlayan Boşluk", "text": "Yarık bir isabet daha erken açılır (Sık Yankı ile birlikte her isabette) ve patlamaya yakalananlar 0,5 saniye sersemler.",
			"add": {"echo_pity": -1}, "set": {"echo_stun": 0.5}}
	},
	"cirit": {
		"upgrades": [
			{"name": "Hafif Cirit", "text": "Cirit her 4. saplama yerine her 3. saplamada fırlatılır.", "add": {"cirit_every": -1}},
			{"name": "Uzun Atış", "text": "Ciritin menzili 280 → 360 birim, cirit %25 daha hızlı uçar.", "add": {"cirit_range": 80.0, "cirit_speed": 0.25}},
			{"name": "Ağır Uç", "text": "Ciritin hasarı: gücünün %90'ı → %120'si.", "add": {"cirit_ap": 0.3}},
			{"name": "Yarık Zırh", "text": "Ciritin vurduğu düşmanlar 3 saniye boyunca mızrağından %15 fazla hasar alır.", "set": {"cirit_vuln": 0.15}},
		],
		"final": {"name": "Şişleyen Cirit", "text": "Cirit vurduğu ilk 3 düşmanı ucuna geçirip yolun sonuna kadar sürükler ve orada yere çakılır: şişlenen düşmanlar 1 saniye sersemler ve gücünün %100'ü kadar ek hasar alır, çakıldığı yerin 70 birim çevresindekiler gücünün %50'si kadar hasar alır. Bosslar sürüklenmez, sadece hasar alır.",
			"set": {"cirit_skewer": 3}}
	},
	"uclu_ok": {
		"upgrades": [
			{"name": "Seri Çekiş", "text": "Yelpaze her 3. atış yerine her 2. atışta çıkar.", "add": {"fan_every": -1}},
			{"name": "Keskin Yan Oklar", "text": "Yan okların hasarı: ana okun %60'ı → %75'i.", "add": {"fan_dmg": 0.15}},
			{"name": "Geniş Yelpaze", "text": "Yan ok sayısı 2 → 4 (toplam 5 ok).", "add": {"fan_extra": 2}},
			{"name": "Delici Uçlar", "text": "Oklar bir düşmanı delip geçer.", "set": {"pierce": 1}},
		],
		"final": {"name": "Ok Yağmuru Salvosu", "text": "Yan ok sayısı 2 daha artar ve her yelpazeden sonra 1,5 saniye boyunca saldırı hızın %30 artar.",
			"add": {"fan_extra": 2}, "set": {"fan_haste": 0.3}}
	},
	"balista": {
		"upgrades": [
			{"name": "Sık Kuşatma", "text": "Balista oku her 4. atış yerine her 3. atışta düşer.", "add": {"bal_every": -1}},
			{"name": "Demir Uç", "text": "Balista okunun hasarı: gücünün %150'si → %200'ü.", "add": {"bal_ap": 0.5}},
			{"name": "Geniş Krater", "text": "Okun etki alanı %30 büyür (70 → 91 birim).", "add": {"bal_radius": 21.0}},
			{"name": "Sarsıcı Düşüş", "text": "Okun düştüğü yerdeki düşmanlar 0,5 saniye sersemler.", "set": {"bal_stun": 0.5}},
		],
		"final": {"name": "Çifte Kuşatma", "text": "Balista iki ok indirir: ikinci ok 0,45 saniye sonra aynı yere düşer ve ilk ok kadar vurur.",
			"set": {"bal_second": 1.0}}
	},
	"seken_celik": {
		"upgrades": [
			{"name": "Çift Sekme", "text": "Sekme sayısı 1 → 2.", "add": {"rico_count": 1}},
			{"name": "Keskin Kenar", "text": "Sekme hasarı: %40 → %55.", "add": {"rico_dmg": 0.15}},
			{"name": "Uzun Kol", "text": "Sekme menzili %40 uzar (100 → 140 birim).", "add": {"rico_range": 40.0}},
			{"name": "Çentik", "text": "Sekerek vurulan düşmanlar 1 saniye %20 yavaşlar.", "set": {"rico_slow": 0.2}},
		],
		"final": {"name": "Çelik Değirmen", "text": "Çakram geri dönmeye başladığı yerde kendinin çelik bir kopyasını bırakır: kopya 2,5 saniye yerinde testere gibi döner ve 32 birim içindekilere 0,3 saniyede bir gücünün %15'i kadar vurur. Aynı anda en fazla 1 kopya olur.",
			"set": {"mill_dur": 2.5}}
	},
	"kirik_buz": {
		"upgrades": [
			{"name": "Geniş Soğuk", "text": "Patlama alanı 52 → 70 birim.", "add": {"blast_radius": 18.0}},
			{"name": "Sert Ayaz", "text": "Yavaşlatma %30 → %45, süresi 3 → 5 saniye.", "add": {"blast_slow": 0.15, "blast_slow_dur": 2.0}},
			{"name": "İlk Kırağı", "text": "Her patlama alandaki herkesi 1,2 saniye dondurur. Çözülen düşman 3 saniye boyunca yeniden donmaz.", "set": {"blast_freeze_dur": 1.2}},
			{"name": "Derin Kırağı", "text": "Donma süresi 1,2 → 2 saniye ve donmuş düşmanlar herkesten ve her şeyden %20 fazla hasar alır.", "set": {"blast_freeze_dur": 2.0, "frozen_vuln": 0.2}},
		],
		"final": {"name": "Buzul Patlaması", "text": "Patlama alanı 70 → 88 birime çıkar ve donma süresi 3 saniyeye çıkar.",
			"set": {"blast_radius": 88.0, "blast_freeze_dur": 3.0}}
	},
	"kivilcim_yagmuru": {
		"upgrades": [
			{"name": "Sık Kıvılcım", "text": "Kıvılcımlar 0,4 yerine 0,3 saniyede bir patlar.", "add": {"spark_gap": -0.1}},
			{"name": "Uzun Yağmur", "text": "Yağmur 1,5 saniye daha uzun sürer (3 → 4,5 sn).", "add": {"spark_dur": 1.5}},
			{"name": "Güçlü Kıvılcım", "text": "Kıvılcım hasarı: gücünün %25'i → %35'i.", "add": {"spark_ap": 0.10}},
			{"name": "Geniş Alan", "text": "Kıvılcımların yağdığı alan 45 → 65 birim.", "add": {"spark_area": 20.0}},
		],
		"final": {"name": "Kıvılcım Fırtınası", "text": "Her seferinde 2 kıvılcım patlar ve kıvılcım hasarları %50 artar.",
			"set": {"spark_count": 2, "spark_mult": 1.5}}
	},
	"goz_kamastiran": {
		"upgrades": [
			{"name": "Hızlı Kamaşma", "text": "Kamaşma için gereken süre 3 → 2 saniye.", "add": {"dz_need": -1.0}},
			{"name": "Uzun Kamaşma", "text": "Kamaşma 1,5 → 2,25 saniye sürer; bosslardaki zayıflatma 3 → 4,5 saniye.", "add": {"dz_dur": 0.75, "dz_boss": 1.5}},
			{"name": "Kör Nokta", "text": "Gözü kamaşmış düşman herkesten %20 fazla hasar alır.", "set": {"dz_vuln": 0.2}},
			{"name": "Işık Saçılması", "text": "Kamaşma anında 70 birim içindeki düşmanlar gücünün %60'ı kadar hasar alır ve 0,75 saniye kamaşır.",
				"set": {"dz_burst": 0.6}},
		],
		"final": {"name": "Gökkuşağı Mızrağı", "text": "Işın artık ilk düşmanda durmaz: görüş alanının sonuna kadar dümdüz ve kalın uzanır, yolundaki her düşmanı delip geçer ve hepsine tam hasar verir. Delinen her düşmanın kamaşma süresi aynı anda işler.",
			"set": {"beam_pierce": true}}
	},
	"siper": {
		"upgrades": [
			{"name": "Sağlam Siper", "text": "Kalkanın baktığı yönden gelen menzilli atışların hasarı %30 yerine %50 azalır.", "set": {"siper_guard": 0.2}},
			{"name": "Sert İtiş", "text": "Darbenin geri itmesi %50 artar (45 → 67 birim; bosslar itilmez).", "set": {"siper_push": 0.5}},
			{"name": "Ağır Kenar", "text": "Mana kalkanın %50'nin üstündeyken darbe hasarı %30 artar (gücünün %150'si → %195'i).", "set": {"siper_heavy": 0.3}},
			{"name": "Sarsıcı Darbe", "text": "Darbenin vurduğu düşmanlar 1,5 saniye %25 yavaşlar.", "set": {"siper_slow": 0.25}},
		],
		"final": {"name": "Yıkılmaz Duvar", "text": "Her 5. darbe çevrendeki 140 birim içindeki herkese vurur: gücünün %225'i kadar hasar, 1 saniye sersemletme ve iki kat itme (90 birim; bosslar itilmez).",
			"set": {"siper_wall": 5}}
	},
	"denge": {
		"upgrades": [
			{"name": "Kalın Sayfa", "text": "Vuruş başına kalkan: gücünün %15'i → %18'i.", "add": {"ys_shield": 0.03}},
			{"name": "Ağır Yin", "text": "Hasara dönen kalkan: gücünün %40'ı → %55'i.", "add": {"yin_ap": 0.15}},
			{"name": "Sıcak Yang", "text": "Yang eşiği %30 → %40, kalkan 1,5 kat → 2 kat.", "set": {"yang_th": 0.4, "yang_mult": 2.0}},
			{"name": "Kara Mühür", "text": "Kürenin vurduğu düşman 2 saniye boyunca %10 az hasar verir (bosslar dahil).", "set": {"km_pct": 0.1}},
		],
		"final": {"name": "Tai Chi Mührü", "text": "Her 6. vuruşta hedefin altında 90 birimlik dönen bir mühür açılır ve 3 saniye kalır: içindeki düşmanlar saniyede gücünün %35'i kadar hasar alır, mühür her saniye kalkanı en boş oyuncuya gücünün %5'i kadar mana kalkanı gönderir (kimse alamıyorsa mühürdeki düşmanlara gücünün %10'u kadar ek hasar olur).",
			"set": {"tc_every": 6}}
	},
}


static func resolve(rec: Dictionary, wkey: String = "") -> Dictionary:
	var st: Dictionary = EnchantDefs.resolve(rec, wkey)
	var id: String = str(rec.get("id", ""))
	if not LEGACY.has(id):
		return st
	var ups: Array = (rec.get("ups", []) as Array).duplicate()
	ups.sort()
	for i in ups:
		EnchantDefs._apply_step(st, LEGACY[id]["upgrades"][int(i)])
	if bool(rec.get("final", false)):
		EnchantDefs._apply_step(st, LEGACY[id]["final"])
	return st


static func apply(w: Node, rec: Dictionary) -> void:
	w.call("set_enchant", rec)
	var b: Node = w.get("enchant_behavior")
	if b == null or not is_instance_valid(b) or not LEGACY.has(str(rec.get("id", ""))):
		return
	var st: Dictionary = resolve(rec, str(w.get_meta("shop_key", "")))
	w.set("enchant_stats", st)
	b.call("setup", w, st)
	w.call("_recompute_attack_range")
	w.call("_mag_refresh_capacity")
