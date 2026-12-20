class_name EnchantDefs
extends RefCounted
const Loc := preload("res://scripts/localization.gd")


static var enabled: bool = false

const GENERAL_REACTION_POWER := 0.03
const GENERAL_DAMAGE_PERCENT := 0.02
const BANISH_PER_RUN := 3
const CARD_TIER := 3
const FINAL_CARD_TIER := 4
const STEP_CARDS := 4

const ELEMENTS := {
	"zehir": {"name": "Zehir", "color": Color("#8fd65a")},
	"yanma": {"name": "Yanma", "color": Color("#ff8a3c")},
	"donma": {"name": "Donma", "color": Color("#8fd0ff")},
	"kanama": {"name": "Kanama", "color": Color("#e0484e")},
	"sok": {"name": "Şok", "color": Color("#ffe35a")},
	"isaret": {"name": "İşaret", "color": Color("#c98cff")},
	"kaos": {"name": "Kaos", "color": Color("#e08cff")},
	"kutsal": {"name": "Kutsal", "color": Color("#fff2b0")},
	"radyasyon": {"name": "Radyasyon", "color": Color("#b6f25a")},
	"golge": {"name": "Gölge", "color": Color("#9a6ad8")},
	"fiziksel": {"name": "Fiziksel", "color": Color("#d9d2c4")},
}

const WEAPON_NAMES := {
	"dagger": "Bıçak", "fire_staff": "Ateş Asası", "lightning_staff": "Yıldırım Asası", "tabanca": "Tabanca",
	"tuftuf": "Zehir Asası", "tufek": "Tüfek", "arcane": "Arcane Asası", "yay": "Yay", "crossbow": "Arbalet",
	"boomerang": "Çakram", "buz_asasi": "Buz Asası", "fisek": "Dinamit", "pence": "Tırpan", "topuz": "Balyoz",
	"uzunkilic": "Uzunkılıç", "gokkusagi": "Gökkuşağı Asası", "mizrak": "Mızrak", "kalkan": "Kalkan", "yinyang": "Sihirli Küre", "pompali": "Pompalı Tüfek", "makineli": "Hafif Makineli Tüfek",
}

const DEFS := {
	"destiny": {
		"weapons": ["fire_staff", "buz_asasi"], "name": "Destiny of Ice and Fire", "element": "yanma",
		"element_by_weapon": {"buz_asasi": "donma"},
		"desc": "Asa mermi atmak yerine en yakın düşmana doğru sürekli ateş (Ateş Asası) ya da buz (Buz Asası) püskürtür.",
		"base": {"text": "Normal atışın yerine 60°'lik, 140 birim menzilli bir koni püskürtürsün. Koninin içindeki herkes 0,25 saniyede bir gücünün %27'si kadar hasar alır. Ateş: 3 saniye yanar (saniyede gücünün %14'ü). Buz: koninin içinde 2 saniye kalan düşman 1,5 saniye donar. Püskürtme silah hızınla hızlanır.",
			"set": {"spray_angle": 60.0, "spray_range": 140.0, "spray_tick": 0.25, "spray_ap": 0.27, "spray_rate": 0.0,
				"elem_ap": 0.14, "elem_dur": 3.0, "freeze_build": 2.0, "freeze_time": 1.5, "elem_dur_mult": 1.0, "spray_push": 0.0}},
		"upgrades": [
			{"name": "Genişleyen Boğaz", "text": "Püskürtme açısı %20 genişler (60° → 72°) ve menzili %15 uzar (140 → 161 birim).",
				"add": {"spray_angle": 12.0, "spray_range": 21.0}},
			{"name": "Yoğunlaştırılmış Element", "text": "Püskürtmenin hasar verme sıklığı %20 hızlanır.", "add": {"spray_rate": 0.2}},
			{"name": "Kalıcı Yanık / Soğuk Isırığı", "text": "Püskürtmenin uyguladığı yanma ya da donmanın süresi %30 uzar (yanma 3 → 3,9 sn, donma 1,5 → 1,95 sn).",
				"add": {"elem_dur_mult": 0.3}},
			{"name": "Nefes Basıncı", "text": "Koni temas ettiği düşmanları hafifçe geriye iterek yaklaşmalarını engeller.", "set": {"spray_push": 14.0}},
		],
		"final": {"name": "Ejderha Hükmü", "text": "Püskürtmenin boyutu iki katına çıkar. Ateş nefesi yere lav birikintileri bırakır (3 saniye, içindekiler saniyede gücünün %20'si kadar yanar). Buz nefesi zemini dondurur: donmuş zemindeki düşmanlar tamamen donar ve sersemler.",
			"set": {"spray_size": 2.0, "dragon": true}},
	},
	"valerius": {
		"weapons": ["dagger", "pence"], "name": "Blade of Valerius", "element": "kanama",
		"desc": "Saldırılar arasında düşmanlara saplanan shurikenler fırlatırsın; geri döndüklerinde verdikleri hasarın bir kısmı can olarak döner.",
		"base": {"text": "Her 3. saldırında en yakın 2 düşmana birer shuriken fırlatırsın: çarpınca gücünün %45'i kadar hasar verir, 5 saniye saplı kalıp saniyede %8 hasar verir, sonra sana geri döner ve verdiği hasarın %1'i kadar can getirir.",
			"set": {"shuriken_every": 3, "shuriken_count": 2, "shuriken_hit": 0.45, "shuriken_dot": 0.08, "shuriken_stick": 5.0,
				"shuriken_leech": 0.01, "shuriken_dmg_mult": 1.0}},
		"upgrades": [
			{"name": "Keskin Yıldızlar", "text": "Shurikenlerin hasarı %25 artar.", "add": {"shuriken_dmg_mult": 0.25}},
			{"name": "Hızlı Kan Bağı", "text": "Shurikenler düşmanda 5 yerine 3 saniye kalır (can daha erken döner).", "add": {"shuriken_stick": -2.0}},
			{"name": "Açgözlü Çelik", "text": "Can emme oranı: %1 → %2.", "add": {"shuriken_leech": 0.01}},
			{"name": "Üçüz Bıçak", "text": "Fırlatılan shuriken sayısı: 2 → 3.", "add": {"shuriken_count": 1}},
		],
		"final": {"name": "Valerius'un İntikamı", "text": "Geri dönen shurikenler yolundaki tüm düşmanları delip geçer (gücünün %60'ı). Dönüşte düşman öldüren shurikenin can emmesi %4'e çıkar.",
			"set": {"return_pierce": true, "return_hit": 0.6, "kill_leech": 0.04}},
	},
	"wind_sword": {
		"weapons": ["uzunkilic"], "name": "Wind Sword", "element": "fiziksel",
		"desc": "Kılıç savuruşları şansa bağlı olarak düşmanları savuran ileri doğru bir rüzgar dalgası yaratır.",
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
	"endless_void": {
		"weapons": ["arcane"], "name": "Endless Void", "element": "kaos",
		"desc": "İsabetler boşluk yükü biriktirir; yük dolunca hedefin yerinde düşmanları içine çeken bir karadelik açılır.",
		"base": {"text": "Her isabet 1 boşluk yükü verir. 8 yükte son vurduğun düşmanın yerinde 3 saniyelik bir karadelik açılır: 80 birim içindeki düşmanları çeker ve saniyede gücünün %30'u kadar hasar verir.",
			"set": {"void_stacks": 8, "void_radius": 80.0, "void_pull": 1.0, "void_dps": 0.30, "void_dur": 3.0}},
		"upgrades": [
			{"name": "Hafifleyen Eşik", "text": "Karadelik için gereken yük: 8 → 6.", "add": {"void_stacks": -2}},
			{"name": "Kozmik Çekim", "text": "Karadeliğin çekim yarıçapı %25 büyür (80 → 100 birim) ve daha güçlü çeker.",
				"add": {"void_radius": 20.0, "void_pull": 0.5}},
			{"name": "Boşluğun Aşınması", "text": "Karadeliğin hasarı: saniyede gücünün %30'u → %40'ı.", "add": {"void_dps": 0.10}},
			{"name": "Olay Ufku", "text": "Karadelik 2 saniye daha uzun kalır (3 → 5 sn).", "add": {"void_dur": 2.0}},
		],
		"final": {"name": "Tekillik Çöküşü", "text": "Karadeliğin süresi bitince merkezinde dev bir patlama olur: içindeki tüm düşmanlara gücünün %150'si kadar hasar.",
			"set": {"void_collapse": 1.5}},
	},
	"arrow_rain": {
		"weapons": ["crossbow", "yay"], "name": "Arrow Rain", "element": "fiziksel",
		"desc": "İsabetler şansa bağlı olarak hedefin üstüne bir süre yağan bir ok yağmuru çağırır.",
		"base": {"text": "Her isabet %20 ihtimalle hedefin üstüne 3 saniyelik bir ok yağmuru çağırır (6 isabet üst üste çıkmazsa sonraki kesin çıkar): 70 birim içindekiler 0,5 saniyede bir gücünün %16'sı kadar hasar alır.",
			"set": {"rain_chance": 0.20, "rain_pity": 6, "rain_radius": 70.0, "rain_dur": 3.0, "rain_tick": 0.5, "rain_ap": 0.16}},
		"upgrades": [
			{"name": "Fırtına Nişanı", "text": "Ok yağmuru ihtimali: %20 → %30.", "add": {"rain_chance": 0.10}},
			{"name": "Geniş Kapsama", "text": "Ok yağmurunun alanı %25 büyür (70 → 87,5 birim).", "add": {"rain_radius": 17.5}},
			{"name": "Sık Yaylım", "text": "Oklar daha sık düşer: hasar aralığı %20 kısalır (0,5 → 0,4 sn).", "add": {"rain_tick": -0.1}},
			{"name": "Demir Sağanak", "text": "Yağmur 1,5 saniye daha uzun sürer (3 → 4,5 sn).", "add": {"rain_dur": 1.5}},
		],
		"final": {"name": "Gökyüzü Gazabı", "text": "Tetiklenme ihtimali %40 olur. Yağmurun altındaki düşmanların kalkan koruması %30 düşer ve yağmur bittiğinde merkeze dev bir balista oku düşer: 90 birim içindekilere gücünün %200'ü kadar hasar.",
			"set": {"rain_chance_final": 0.40, "rain_shield_break": 0.3, "ballista": 2.0}},
	},
	"beam_of_zeus": {
		"weapons": ["lightning_staff"], "name": "Beam of Zeus", "element": "sok",
		"desc": "Belirli aralıklarla en kalabalık yöne kendiliğinden, düşmanları delip geçen kalın bir yıldırım ışını atarsın.",
		"base": {"text": "15 saniyede bir en kalabalık yöne 2,5 saniyelik, delip geçen kalın bir ışın atarsın: değdiği düşmanlar 0,25 saniyede bir gücünün %20'si kadar hasar alır. Asanın normal ışını da devam eder.",
			"set": {"zeus_cd": 15.0, "zeus_dur": 2.5, "zeus_tick": 0.25, "zeus_ap": 0.20, "zeus_width": 18.0, "zeus_len": 320.0, "zeus_push": 0.0}},
		"upgrades": [
			{"name": "Statik Depolama", "text": "Işının bekleme süresi 3 saniye kısalır (15 → 12 sn).", "add": {"zeus_cd": -3.0}},
			{"name": "Yüksek Voltaj", "text": "Işının hasarı: gücünün %20'si → %30'u.", "add": {"zeus_ap": 0.10}},
			{"name": "Geniş Frekans", "text": "Işın %30 kalınlaşır ve isabet alan düşmanları geri iter.", "add": {"zeus_width": 5.4}, "set": {"zeus_push": 24.0}},
			{"name": "Aşırı Yükleme", "text": "Işının bekleme süresi 3 saniye daha kısalır (diğer bekleme kartıyla birlikte 15 → 9 sn).", "add": {"zeus_cd": -3.0}},
		],
		"final": {"name": "Olimpos Yıldırımı", "text": "Bekleme süresi 7 saniyeye iner. Işının değdiği düşmanlar aşırı yüklenir; ışın bittiği an her biri patlar (gücünün %80'i) ve en yakın 3 düşmana zincirleme şimşek atlar (%50).",
			"set": {"zeus_cd_final": 7.0, "overcharge": true}},
	},
	"trail": {
		"weapons": ["fire_staff", "lightning_staff"], "name": "Magma Trail / Lightning Trail", "element": "yanma",
		"element_by_weapon": {"lightning_staff": "sok"},
		"desc": "Atışların yolu boyunca zeminde bir süre kalan, üstünden geçen düşmanları yakan (Ateş) ya da çarpan (Yıldırım) bir iz bırakır.",
		"base": {"text": "Her atışın geçtiği hat boyunca zeminde 2 saniyelik bir iz kalır (Yıldırım Asası'nda ışının hattı, saniyede bir): izin üstündeki düşmanlar saniyede gücünün %20'si kadar hasar alır.",
			"set": {"trail_dur": 2.0, "trail_width": 20.0, "trail_dps": 0.20, "trail_slow": 0.0}},
		"upgrades": [
			{"name": "Kalıcı Kalıntı", "text": "İz 1,5 saniye daha uzun kalır (2 → 3,5 sn).", "add": {"trail_dur": 1.5}},
			{"name": "Geniş Kanal", "text": "İzin genişliği %25 büyür (20 → 25 birim).", "add": {"trail_width": 5.0}},
			{"name": "Kavurucu Zemin", "text": "İzin hasarı %30 artar (saniyede gücünün %20'si → %26'sı).", "add": {"trail_dps": 0.06}},
			{"name": "Köstekleyen Hat", "text": "İzin üstündeki düşmanlar %25 yavaşlar.", "set": {"trail_slow": 0.25}},
		],
		"final": {"name": "Kıyamet Patikası", "text": "Süresi dolan iz patlar: hattın üstündekilere gücünün %60'ı kadar hasar; patlamaya yakalananlar 3 saniye boyunca yanar ya da çarpılır (saniyede %10).",
			"set": {"trail_blast": 0.6, "trail_blast_dot": 0.10}},
	},
	"hunters_eye": {
		"weapons": ["tufek", "crossbow"], "name": "Hunter's Eye", "element": "isaret",
		"desc": "Canı azalmış düşmanlara daha çok vurur, çok azalmışları infaz edersin; her isabet kalıcı gücüne dönüşen avcı işareti biriktirir.",
		"base": {"text": "Canı %50'nin altındaki düşmanlara (bosslar dahil) %40 fazla hasar verirsin. Canı %20'nin altındaki normal yaratıkları vurduğun an infaz edersin (bosslar ve Kademe 7+ elit yaratıklar hariç). Her isabet 1 avcı işareti verir; 50 işarette kalıcı olarak +1 güç kazanırsın.",
			"set": {"exec_chance": 1.0, "exec_hp": 0.20, "low_hp_line": 0.5, "low_hp_bonus": 0.4, "marks_per_ap": 50, "exec_orb": 0.0}},
		"upgrades": [
			{"name": "Ölümcül Hassasiyet", "text": "İnfaz eşiği yükselir: canı %20 → %25'in altındaki yaratıklar infaz edilir.", "add": {"exec_hp": 0.05}},
			{"name": "Seri Takip", "text": "1 güç için gereken işaret 10 azalır (50 → 40).", "add": {"marks_per_ap": -10}},
			{"name": "Avcının Ganimeti", "text": "İnfaz edilen her düşman %25 ihtimalle sana uçan bir can küresi düşürür (maksimum canının %5'i).", "set": {"exec_orb": 0.25}},
			{"name": "Keskin Odak", "text": "Canı azalmış düşmanlara verdiğin ek hasar %40 → %60 olur ve gereken işaret 10 azalır (diğer kartla birlikte 30 işaret).",
				"add": {"low_hp_bonus": 0.2, "marks_per_ap": -10}},
		],
		"final": {"name": "Kusursuz Avcı", "text": "Elit yaratıklar (Kademe 7+) da canları %10'un altına inince infaz edilir. Her infazdan sonraki 3 saniye boyunca bu silahın tüm atışları kritik vurur.",
			"set": {"exec_elite": 1.0, "exec_elite_hp": 0.10, "exec_crit_time": 3.0}},
	},
	"loaded_chamber": {
		"weapons": ["crossbow", "tufek"], "name": "Loaded Chamber", "element": "fiziksel",
		"desc": "Belirli sayıda atışta bir, çok daha büyük ve güçlü bir mermi atarsın.",
		"base": {"text": "Her 4. atış güçlendirilmiş bir mermidir: 2,2 kat hasar verir ve 1,5 kat büyüktür.",
			"set": {"charged_every": 4, "charged_mult": 2.2, "charged_bonus": 0.0, "charged_scale": 1.5, "charged_pierce": 0}},
		"upgrades": [
			{"name": "Dolu Kovan", "text": "Güçlü merminin hasarı %35 artar (2,2 → 3 kat).", "add": {"charged_bonus": 0.35}},
			{"name": "Hızlı Besleme", "text": "Güçlü mermi 1 atış daha sık gelir (her 4. → her 3. atış).", "add": {"charged_every": -1}},
			{"name": "Kinetik Boyut", "text": "Güçlü mermi %30 daha büyür ve değdiği ilk düşmanı delip geçer.", "add": {"charged_scale": 0.45, "charged_pierce": 1}},
			{"name": "Sarsıcı Darbe", "text": "Güçlü mermi değdiği ilk düşmanı 0,5 saniye sersemletir.", "set": {"charged_stun": 0.5}},
		],
		"final": {"name": "Ağır Kuşatma", "text": "Güçlü mermi çarptığı an şok dalgası yaratır: ilk hedefi 1 saniye sersemletir ve 100 birim içindeki tüm düşmanlara gücünün %120'si kadar hasar verir.",
			"set": {"charged_shock": 1.2}},
	},
	"bigerang": {
		"weapons": ["boomerang"], "name": "BIGerang", "element": "fiziksel",
		"desc": "Bumerang düşmanları delip geçer ve vurdukça büyür; büyüdükçe daha çok vurur, büyüklüğü atıştan atışa korunur.",
		"base": {"text": "Bumerang düşmanları delip geçer, %30 daha hızlı gider, %40 daha hızlı döner ve dönüşte de vurur. Her isabette %8 büyür (en fazla 2 kat); büyüklük atıştan atışa korunur, 2 saniye isabet olmazsa küçülmeye başlar. Büyüdükçe hasarı artar (2 katta +%30).",
			"set": {"grow": 0.08, "grow_max": 2.0, "size_dmg": 0.3, "out_speed": 1.3, "pierce_ramp": 0.0}},
		"upgrades": [
			{"name": "Hızlı Genleşme", "text": "İsabet başına büyüme: %8 → %12.", "add": {"grow": 0.04}},
			{"name": "Kütle Kazancı", "text": "Büyüklüğün hasara katkısı iki katına çıkar (2 katta +%30 → +%60).", "add": {"size_dmg": 0.3}},
			{"name": "Uzak Uçuş", "text": "Bumerangın gidiş-dönüş menzili %25 uzar.", "set": {"range_mult": 1.25}},
			{"name": "Dev Boyut", "text": "En büyük boyut: 2 kat → 2,5 kat.", "add": {"grow_max": 0.5}},
		],
		"final": {"name": "Titanyum Girdabı", "text": "En büyük boyuta ulaşan bumerang çevresindeki düşmanları (120 birim) içine çeken ve 0,3 saniyede bir gücünün %10'u kadar vuran bir hava burgacı yaratır. Büyüklük artık hiç küçülmez.",
			"set": {"titan": true}},
	},
	"nuukler": {
		"weapons": ["fisek"], "name": "Nuukler", "element": "radyasyon",
		"desc": "Fişek patladığı yerde bir süre kalan radyasyon alanı bırakır.",
		"base": {"text": "Fişek patladığı yere 60 birimlik bir radyasyon alanı bırakır: 3 saniye boyunca içindekiler saniyede gücünün %15'i kadar hasar alır.",
			"set": {"rad_radius": 60.0, "rad_dur": 3.0, "rad_dps": 0.15, "rad_slow": 0.0, "rad_vuln": 0.0}},
		"upgrades": [
			{"name": "Radyoaktif Yoğunluk", "text": "Radyasyonun hasarı %25 artar (saniyede %15 → %18,75).", "add": {"rad_dps": 0.0375}},
			{"name": "Kalıcı Sızıntı", "text": "Radyasyon alanı 2 saniye daha uzun kalır (3 → 5 sn).", "add": {"rad_dur": 2.0}},
			{"name": "Geniş Serpinti", "text": "Radyasyon alanı %25 büyür (60 → 75 birim).", "add": {"rad_radius": 15.0}},
			{"name": "Doku Çürümesi", "text": "Radyasyondaki düşmanlar %30 yavaşlar ve aldıkları tüm hasar %20 artar.", "set": {"rad_slow": 0.3, "rad_vuln": 0.2}},
		],
		"final": {"name": "Termonükleer Çekirdek", "text": "Fişek çarptığı an bir mantar bulutu çıkarır (100 birim içine gücünün %200'ü). Radyasyon alanı düşmanların kalkanını tamamen yok sayar.",
			"set": {"mushroom": 2.0, "rad_pen": 1.0}},
	},
	"matryoshka": {
		"weapons": ["fisek"], "name": "Matryoshka Fireworks", "element": "yanma",
		"desc": "Fişek patladığında etrafa küçük fişekler saçar; onlar da ayrıca patlar.",
		"base": {"text": "Fişek patladığında etrafa 2 küçük fişek saçılır (60 birim uzağa): her biri 35 birimde fişeğin hasarının %40'ı kadar patlar.",
			"set": {"mini_count": 2, "mini_ratio": 0.4, "mini_dmg_mult": 1.0, "mini_range": 60.0, "mini_radius": 35.0, "mini_stun": 0.0}},
		"upgrades": [
			{"name": "Ek Parça", "text": "Küçük fişek sayısı 2 artar (2 → 4).", "add": {"mini_count": 2}},
			{"name": "Yıkıcı Kapsül", "text": "Küçük fişeklerin hasarı %25 artar.", "add": {"mini_dmg_mult": 0.25}},
			{"name": "Geniş Dağılım", "text": "Küçük fişeklerin menzili ve patlama alanı %25 büyür.", "add": {"mini_range": 15.0, "mini_radius": 8.75}},
			{"name": "Kör Edici Kıvılcım", "text": "Küçük fişeklerin patlamasına yakalananlar 1 saniye sersemler.", "set": {"mini_stun": 1.0}},
		],
		"final": {"name": "Sonsuz Kaskad", "text": "Patlayan her küçük fişek bir kez daha 2 mikro fişeğe bölünür (her biri fişeğin hasarının %20'si).",
			"set": {"micro": 0.2}},
	},
	"donen_saldiri": {
		"weapons": ["pence", "uzunkilic"], "name": "Dönen Saldırı", "element": "kanama",
		"desc": "Birkaç saniyede bir, sıradaki vuruşun çevrendeki herkesi biçen 360°'lik bir savurmaya dönüşür.",
		"base": {"text": "3 saniyede bir, sıradaki vuruşun 360°'lik bir savurmaya dönüşür: 90 birim içindeki tüm düşmanlara gücünün %80'i kadar hasar.",
			"set": {"spin_cd": 3.0, "spin_ap": 0.8, "spin_radius": 90.0}},
		"upgrades": [
			{"name": "Keskin Çember", "text": "Çember savurmasının hasarı: gücünün %80'i → %105'i.", "add": {"spin_ap": 0.25}},
			{"name": "Kısa Hazırlık", "text": "Çember savurması daha sık gelir (3 → 2,5 saniyede bir).", "add": {"spin_cd": -0.5}},
			{"name": "Geniş Yarıçap", "text": "Savurmanın alanı %25 genişler (90 → 112,5 birim).", "add": {"spin_radius": 22.5}},
			{"name": "Refleks Hamlesi", "text": "Çember savurması daha sık gelir (diğer kartla birlikte 2 saniyede bir).", "add": {"spin_cd": -0.5}},
		],
		"final": {"name": "Kan Kasırgası", "text": "Savurma değdiği herkese 4 saniyelik kanama uygular (saniyede gücünün %8'i) ve çevrende 120 birim içindeki düşman mermilerini yok eden bir hava dalgası çıkarır.",
			"set": {"spin_bleed": 0.08, "spin_ward": 120.0}},
	},
	"prizm": {
		"weapons": ["buz_asasi", "arcane"], "name": "Prizm", "element": "donma", "element_by_weapon": {"arcane": "kaos"},
		"desc": "İsabetler şansa bağlı olarak havada bir kristal bırakır; kristalin içinden geçen mermilerin bölünüp saçılmasını sağlar.",
		"base": {"text": "Her isabet %35 ihtimalle hedefin yerinde 4 saniyelik bir kristal bırakır (4 isabet üst üste çıkmazsa sonraki kesin çıkar; aynı anda en fazla 4 kristal). Kristali yaratan mermi hemen, sonra kristalden geçen her mermin 2 kopyaya bölünüp saçılır (her kopya %60 hasar).",
			"set": {"crystal_chance": 0.35, "crystal_pity": 4, "crystal_max": 4, "crystal_dur": 4.0, "crystal_size": 24.0, "crystal_split": 2, "split_ratio": 0.6}},
		"upgrades": [
			{"name": "Kristal Çağrısı", "text": "Kristal çıkma ihtimali: %35 → %45.", "add": {"crystal_chance": 0.10}},
			{"name": "Dayanıklı Prizma", "text": "Kristal 3 saniye daha uzun kalır (4 → 7 sn).", "add": {"crystal_dur": 3.0}},
			{"name": "Çoğul Kırılma", "text": "Bölünen kopya sayısı 1 artar (2 → 3).", "add": {"crystal_split": 1}},
			{"name": "Geniş Odak", "text": "Kristal %30 büyür, mermileri yakalaması kolaylaşır.", "add": {"crystal_size": 7.2}},
		],
		"final": {"name": "Kırılma Matrisi", "text": "Kristalden çıkan kopyalar en yakın düşmanlara hafifçe güdümlenir. Süresi biten kristal patlayıp çevresine 6 delici şarapnel saçar (her biri gücünün %40'ı).",
			"set": {"split_homing": true, "shrapnel": 0.4}},
	},
	"bumerang_testeresi": {
		"weapons": ["boomerang"], "name": "Bumerang Testeresi", "element": "fiziksel",
		"desc": "Bumerang uç noktada bir süre yerinde dönen bir testereye dönüşür.",
		"base": {"text": "Bumerang uç noktada 1,5 saniye yerinde döner: 40 birim içindekilere 0,3 saniyede bir gücünün %30'u kadar hasar verir, sonra geri döner.",
			"set": {"saw_dur": 1.5, "saw_tick": 0.3, "saw_ap": 0.3, "saw_radius": 40.0, "saw_pull": false}},
		"upgrades": [
			{"name": "Uzayan Dönüş", "text": "Testere 1,5 saniye daha uzun döner (1,5 → 3 sn).", "add": {"saw_dur": 1.5}},
			{"name": "Yüksek Devir", "text": "Testere %25 daha sık vurur (0,3 → 0,24 sn).", "add": {"saw_tick": -0.06}},
			{"name": "Geniş Dişler", "text": "Testerenin çapı %20 büyür (40 → 48 birim).", "add": {"saw_radius": 8.0}},
			{"name": "Girdap Tutuşu", "text": "Dönen testere yakındaki düşmanları merkezine çekip içinde tutar.", "set": {"saw_pull": true}},
		],
		"final": {"name": "Öğütücü", "text": "Testere döndüğü her saniye hasarını %15 artırır; dönüş yolunda değdiği herkese kesin kritik vurur.",
			"set": {"saw_ramp": 0.15, "return_crit": true}},
	},
	"seken_mermiler": {
		"weapons": ["tabanca", "tuftuf"], "name": "Seken Mermiler", "element": "fiziksel",
		"desc": "Mermiler vurduğu düşmandan sıradakine seker ve her sekişte güçlenir.",
		"base": {"text": "Mermin vurduktan sonra 220 birim içindeki başka düşmanlara 4 kez seker; her sekişte hasarı %5 artar.",
			"set": {"bounce": 4, "bounce_pct": 1.0, "bounce_ramp": 0.05, "bounce_range": 1.0}},
		"upgrades": [
			{"name": "Ek Sıçrama", "text": "Sekme sayısı 1 artar (4 → 5).", "add": {"bounce": 1}},
			{"name": "Kinetik Hızlanma", "text": "Sekiş başına hasar artışı: %5 → %10.", "add": {"bounce_ramp": 0.05}},
			{"name": "Genişletilmiş Açı", "text": "Sekme mesafesi %30 uzar (220 → 286 birim).", "add": {"bounce_range": 0.3}},
			{"name": "Sonsuz Sekiş", "text": "Sekme sayısı 2 artar (diğer kartla birlikte 4 → 7).", "add": {"bounce": 2}},
		],
		"final": {"name": "Kinetik Çığ", "text": "Sekiş başına hasar artışı %15 olur. Mermi son hedefine vardığında biriktirdiği tüm ek hasarı 70 birimlik bir patlamayla çevreye saçar.",
			"set": {"bounce_ramp": 0.15, "avalanche": true}},
	},
	"earthquake": {
		"weapons": ["topuz"], "name": "Earthquake", "element": "fiziksel",
		"desc": "Her 3 vuruşta bir, vuruş yönünde düşmanları sersemleten bir sarsıntı hattı açarsın.",
		"base": {"text": "Her 3. vuruşta vuruş yönünde 200 birimlik bir sarsıntı hattı açılır: üstündekiler gücünün %100'ü kadar hasar alır ve 0,5 saniye sersemler.",
			"set": {"quake_every": 3, "quake_len": 200.0, "quake_width": 40.0, "quake_ap": 1.0, "quake_stun": 0.5}},
		"upgrades": [
			{"name": "Derin Yarık", "text": "Sarsıntının menzili %25 uzar (200 → 250 birim).", "add": {"quake_len": 50.0}},
			{"name": "Yıkıcı Sarsıntı", "text": "Sarsıntının hasarı %25 artar (gücünün %100'ü → %125'i).", "add": {"quake_ap": 0.25}},
			{"name": "Ağır Şok", "text": "Sersemletme 0,75 saniye uzar (0,5 → 1,25 sn).", "add": {"quake_stun": 0.75}},
			{"name": "Geniş Fay", "text": "Sarsıntı hattı %30 genişler (40 → 52 birim).", "add": {"quake_width": 12.0}},
		],
		"final": {"name": "Tektonik Kırılma", "text": "Sarsıntının geçtiği hat 3 saniye yarık kalır (üstündekiler %30 yavaşlar, saniyede gücünün %15'i kadar hasar alır) ve hattın ucunda dev bir kaya sütunu fırlar: 80 birim içine gücünün %150'si.",
			"set": {"rift": true, "pillar": 1.5}},
	},
	"sismik_dalga": {
		"weapons": ["topuz"], "name": "Sismik Dalga", "element": "fiziksel",
		"desc": "Balyoz yere vurduğunda şansa bağlı olarak vuruş noktasından yayılan, düşmanları sarsan bir şok dalgası çıkar.",
		"base": {"text": "Her vuruş %40 ihtimalle vuruş noktasından yayılan bir dalga çıkarır (4 vuruş üst üste çıkmazsa sonraki kesin çıkar): 110 birim içindeki en yakın 8 düşmana gücünün %70'i kadar hasar verir (kalabalıkta fazlası %35'ini alır) ve hepsini 20 birim sarsar (balyozun menzilinden atmaz).",
			"set": {"seis_chance": 0.40, "seis_pity": 4, "seis_radius": 110.0, "seis_ap": 0.7, "seis_push": 20.0, "seis_pulses": 1}},
		"upgrades": [
			{"name": "Halka Yankısı", "text": "Dalga ihtimali: %40 → %50.", "add": {"seis_chance": 0.10}},
			{"name": "Genişleyen Halka", "text": "Dalganın yarıçapı %25 büyür (110 → 137,5 birim).", "add": {"seis_radius": 27.5}},
			{"name": "Tok Darbe", "text": "Dalganın hasarı gücünün %70'i → %90'ı olur, itme 20 → 30 birim.", "add": {"seis_ap": 0.2, "seis_push": 10.0}},
			{"name": "Çift Nabız", "text": "Tek dalga yerine art arda 2 dalga yayılır.", "add": {"seis_pulses": 1}},
		],
		"final": {"name": "Episantr", "text": "Dalga ihtimali %60 olur. Dalga düşmanları 1,5 saniye yere serer (sersemletir); savrulan düşmanlar birbirine çarparsa ikisi de gücünün %30'u kadar hasar alır.",
			"set": {"seis_chance_final": 0.6, "seis_knockdown": 1.5, "seis_collide": 0.3}},
	},
	"tektonik_yarik": {
		"weapons": ["topuz", "uzunkilic"], "name": "Tektonik Yarık", "element": "fiziksel",
		"desc": "Her darbe zemini kırar; vuruş yönünde düşmanları yakan ve yavaşlatan çatlaklar bırakır.",
		"base": {"text": "Her vuruş, vuruş yönünde 120 birimlik bir zemin yarığı açar: 2 saniye açık kalır, üstündekiler saniyede silah hasarının %30'unu alır.",
			"set": {"crack_len": 120.0, "crack_width": 20.0, "crack_dur": 2.0, "crack_wdmg": 0.30, "crack_slow": 0.0, "crack_vuln": 0.0,
				"crack_x_every": 0, "crack_close": 0.0}},
		"upgrades": [
			{"name": "Seviye 2", "text": "Yarığın genişliği iki katına çıkar; üstündeki düşmanlar %40 yavaşlar ve %20 fazla hasar alır.",
				"set": {"crack_width": 40.0, "crack_slow": 0.4, "crack_vuln": 0.2}},
			{"name": "Seviye 3", "text": "Her 3. vuruş yarığı \"X\" biçiminde çapraz patlatır: değdiği düşmanlara silah hasarının %60'ı ve 0,75 saniye havaya savrulma (sersemleme).",
				"set": {"crack_x_every": 3, "crack_x_dmg": 0.6, "crack_x_stun": 0.75}},
			{"name": "Seviye 4", "text": "Yarık kapanırken içindekilere silah hasarının %40'ı kadar vurur; içerideki her düşman için bu hasar %15 artar.",
				"set": {"crack_close": 0.4}},
		],
		"final": {"name": "Fay Kırığı", "text": "Yarık kapanırken zemin lav ve sivri kayalarla fışkırır: hattaki tüm düşmanlar merkeze çekilip ezilir ve silah hasarının %400'ü kadar (içerideki her düşman için %15 fazla) tek bir sismik patlama olur.",
			"set": {"fault": 4.0}},
	},
	"golge_yankisi": {
		"weapons": ["dagger", "pence"], "name": "Gölge Yankısı", "element": "golge",
		"desc": "Tamamladığın vuruş serileri arkanda, komboyu gecikmeli tekrarlayan bir gölge bırakır.",
		"base": {"text": "Tamamladığın her kombo (Bıçak: 3 vuruş, Tırpan: 2 vuruş) hedefin yerinde bir gölge bırakır; gölge 1,5 saniye sonra komboyu aynı yerde silah hasarının %35'iyle tekrarlar.",
			"set": {"shade_dmg": 0.35, "shade_bleed": 0.0, "shade_swap": false, "shade_max": 1, "shade_life": 4.0}},
		"upgrades": [
			{"name": "Seviye 2", "text": "Gölgenin hasarı %55'e çıkar; kestiği düşmanlara 3 saniyelik Derin Kanama bulaşır (saniyede silah hasarının %20'si).",
				"set": {"shade_dmg": 0.55, "shade_bleed": 0.2}},
			{"name": "Seviye 3", "text": "Bir hareket tuşuna çift bastığında en son gölgenle yer değiştirirsin ve 0,5 saniye hasar almazsın.",
				"set": {"shade_swap": true}},
			{"name": "Seviye 4", "text": "Aynı anda 2 gölge olabilir. İki gölgenin arasında duruyorsan %20 silah hızı kazanırsın.",
				"set": {"shade_max": 2}},
		],
		"final": {"name": "Bin Bıçak Dansı", "text": "Sahada 2 gölge varken kombo tamamlarsan sen ve gölgelerin 0,75 saniye hedef alınamaz olursunuz; 80 birim içindeki düşmanlar arasında ışınlanarak 8 ardışık darbe indirirsin (toplam silah hasarının %500'ü).",
			"set": {"dance": 5.0}},
	},
	"astral_yorunge": {
		"weapons": ["boomerang", "arcane"], "name": "Astral Yörünge", "element": "kaos",
		"desc": "Vuran mermiler kaybolmak yerine etrafında yörüngeye girip koruyucu bir testere çemberi oluşturur.",
		"base": {"text": "İsabet eden mermi etrafında 3 saniye döner; değdiği düşmanlara silah hasarının %40'ı kadar vurur (en fazla 1 yörünge nesnesi).",
			"set": {"orbit_max": 1, "orbit_dur": 3.0, "orbit_dmg": 0.4, "orbit_speed": 1.0, "orbit_ward": false, "orbit_knock": 0.0}},
		"upgrades": [
			{"name": "Seviye 2", "text": "Yörüngede 2 nesne olabilir; yörünge çemberi sana gelen düşman mermilerini yok eder.",
				"add": {"orbit_max": 1}, "set": {"orbit_ward": true}},
			{"name": "Seviye 3", "text": "Yörünge %40 hızlı döner ve değdiği düşmanları geri iter.", "add": {"orbit_speed": 0.4}, "set": {"orbit_knock": 30.0}},
			{"name": "Seviye 4", "text": "Yörüngede 3 nesne olabilir. 3 nesne dönerken %15 hareket hızı ve %10 hasar azaltma kazanırsın.",
				"add": {"orbit_max": 1}, "set": {"orbit_full_buff": true}},
		],
		"final": {"name": "Olay Ufku", "text": "3 nesne birleşip 5 saniyelik dev bir kozmik diske dönüşür: bosslar dışındaki düşmanları içine çeker, 0,3 saniyede bir silah hasarının %90'ı kadar vurur ve süre bitince dışa patlayarak herkesi savurur.",
			"set": {"cosmic": 0.9}},
	},
}

const WeaponTraits := preload("res://scripts/weapon_traits/weapon_traits.gd")


static func trait_of(weapon_key: String) -> String:
	return WeaponTraits.trait_of(weapon_key)


static func new_trait_record(weapon_key: String) -> Dictionary:
	var id: String = trait_of(weapon_key)
	return {"id": id, "ups": [], "final": false, "picks": []} if id != "" else {}


const RARE_CHANCE := 0.2
const STAT_CHOICES := 3


static func card_count(ench: Dictionary) -> int:
	return (ench.get("ups", []) as Array).size() + (1 if is_complete(ench) else 0) + plus_count(ench)


static func picks_of(ench: Dictionary) -> Array:
	return ench.get("picks", [])


static func pick_units(id: String, pick: Dictionary) -> int:
	var sd: Dictionary = WeaponTraits.stat_def(id, str(pick.get("k", "")))
	if sd.is_empty():
		return 0
	return 2 if bool(pick.get("r", false)) and not bool(sd.get("rare_only", false)) else 1


static func stat_units(ench: Dictionary) -> Dictionary:
	var id: String = str(ench.get("id", ""))
	var out: Dictionary = {}
	for p in picks_of(ench):
		if p is Dictionary:
			var k: String = str((p as Dictionary).get("k", ""))
			out[k] = int(out.get(k, 0)) + pick_units(id, p)
	return out


static func stat_left(ench: Dictionary, key: String) -> int:
	var sd: Dictionary = WeaponTraits.stat_def(str(ench.get("id", "")), key)
	if sd.is_empty():
		return 0
	return maxi(0, int(sd["cap"]) - int(stat_units(ench).get(key, 0)))


static func pool_open(ench: Dictionary) -> bool:
	for sd: Dictionary in WeaponTraits.stat_pool(str(ench.get("id", ""))):
		if stat_left(ench, str(sd["key"])) > 0:
			return true
	return false


static func roll_stat_options(ench: Dictionary, count: int = STAT_CHOICES, rng: RandomNumberGenerator = null) -> Array:
	var id: String = str(ench.get("id", ""))
	var keys: Array = []
	for sd: Dictionary in WeaponTraits.stat_pool(id):
		if stat_left(ench, str(sd["key"])) > 0:
			keys.append(str(sd["key"]))
	var out: Array = []
	while out.size() < count and not keys.is_empty():
		var rare: bool = (rng.randf() if rng else randf()) < RARE_CHANCE
		var allowed: Array = keys if rare else keys.filter(func(k: String) -> bool:
			return not bool(WeaponTraits.stat_def(id, k).get("rare_only", false)))
		if allowed.is_empty():
			allowed = keys
		var k: String = str(allowed[(rng.randi() if rng else randi()) % allowed.size()])
		var sd2: Dictionary = WeaponTraits.stat_def(id, k)
		if rare and not bool(sd2.get("rare_only", false)) and stat_left(ench, k) < 2:
			rare = false
		if bool(sd2.get("rare_only", false)):
			rare = true
		keys.erase(k)
		out.append({"k": k, "r": rare})
	return out


static func all_stat_options(ench: Dictionary) -> Array:
	var out: Array = []
	for sd: Dictionary in WeaponTraits.stat_pool(str(ench.get("id", ""))):
		out.append({"k": str(sd["key"]), "r": bool(sd.get("rare_only", false))})
	return out


static func scaled_numbers(text: String, n: int) -> String:
	if n <= 0 or text.contains("~") or text.contains("yerine") or text.contains("instead"):
		return ""
	var re := RegEx.create_from_string("(%?)(\\d+(?:[.,]\\d+)?)(%?)(\\.?)")
	var parts: Array = []
	for m: RegExMatch in re.search_all(text):
		var tail: String = text.substr(m.get_end(), 2)
		if tail.length() > 0 and tail[0].to_upper() != tail[0].to_lower():
			return ""
		if m.get_string(4) == "." and tail.length() > 1 and tail[1] != tail[1].to_upper():
			return ""
		var raw: String = m.get_string(2)
		var v: float = float(raw.replace(",", ".")) * float(n)
		var s: String = str(snappedf(v, 0.01))
		if s.ends_with(".0"):
			s = s.left(s.length() - 2)
		parts.append(m.get_string(1) + (s.replace(".", ",") if raw.contains(",") else s) + m.get_string(3))
	return " / ".join(parts)


static func stat_line(id: String, pick: Dictionary) -> Dictionary:
	var sd: Dictionary = Loc.localized(":".join(["stat", id, str(pick.get("k", ""))]), WeaponTraits.stat_def(id, str(pick.get("k", ""))))
	if sd.is_empty():
		return {}
	var rare: bool = bool(pick.get("r", false))
	var double: bool = rare and not bool(sd.get("rare_only", false))
	return {"name": str(sd["name"]), "text": str(sd["text"]), "rare": rare, "double": double, "cap": int(sd["cap"])}


static func _apply_pick(stats: Dictionary, id: String, pick: Dictionary) -> void:
	var sd: Dictionary = WeaponTraits.stat_def(id, str(pick.get("k", "")))
	if sd.is_empty():
		return
	var mult: float = float(pick_units(id, pick)) if not bool(sd.get("rare_only", false)) else 1.0
	for k in sd["add"]:
		if not stats.has(k):
			stats[k] = WeaponTraits.STAT_DEFAULTS.get(k, 0.0)
		var v: Variant = sd["add"][k]
		if v is int and stats[k] is int:
			stats[k] = int(stats[k]) + int(v) * int(mult)
		else:
			stats[k] = float(stats[k]) + float(v) * mult


const SELL_REFUND_RATIO := 0.7


static func sell_refund_gold(entry: Dictionary) -> int:
	return int(round(int(entry.get("spent", 0)) * SELL_REFUND_RATIO))


static func sell_refund_shards(entry: Dictionary) -> int:
	return int(round(int(entry.get("shards_spent", 0)) * SELL_REFUND_RATIO))


const GROUP_COSTS := [4, 6, 8]


static func uses_groups(ench: Dictionary) -> bool:
	if not WeaponTraits.is_trait(str(ench.get("id", ""))):
		return false
	if ench.has("groups"):
		return true
	return (ench.get("ups", []) as Array).is_empty() and not bool(ench.get("final", false)) and int(ench.get("plus", 0)) <= 0


static func groups_of(ench: Dictionary) -> Array:
	return WeaponTraits.upgrade_groups(str(ench.get("id", "")))


static func groups_taken(ench: Dictionary) -> Array:
	return ench.get("groups", [])


static func groups_left(ench: Dictionary) -> int:
	return maxi(0, groups_of(ench).size() - groups_taken(ench).size())


static func group_cost(ench: Dictionary) -> int:
	var n: int = groups_taken(ench).size()
	var slots: int = groups_of(ench).size()
	var at: int = clampi(n + GROUP_COSTS.size() - maxi(1, slots), 0, GROUP_COSTS.size() - 1)
	return int(GROUP_COSTS[at])


static func add_group(ench: Dictionary, g: int) -> bool:
	var groups: Array = groups_of(ench)
	var taken: Array = groups_taken(ench).duplicate()
	if g < 0 or g >= groups.size() or taken.has(g):
		return false
	var id: String = str(ench.get("id", ""))
	var picks: Array = (ench.get("picks", []) as Array).duplicate()
	for k in groups[g]:
		var left: int = maxi(0, int(WeaponTraits.stat_def(id, str(k)).get("cap", 0)) - _units_in(picks, id, str(k)))
		for _i in left:
			picks.append({"k": str(k), "r": false})
	ench["picks"] = picks
	taken.append(g)
	ench["groups"] = taken
	if not ench.has("ups"):
		ench["ups"] = []
	return id != ""


static func _units_in(picks: Array, id: String, key: String) -> int:
	var u: int = 0
	for p in picks:
		if p is Dictionary and str((p as Dictionary).get("k", "")) == key:
			u += pick_units(id, p)
	return u


static func group_stat_tier(ench: Dictionary) -> int:
	var units: int = WeaponTraits.pool_units(str(ench.get("id", "")))
	var slots: int = maxi(1, groups_of(ench).size())
	return 1 + roundi(float(maxi(0, units - 1)) * float(groups_taken(ench).size()) / float(slots))


static func stat_tier(ench: Dictionary, glow_tier: int) -> int:
	if uses_groups(ench):
		return group_stat_tier(ench)
	return glow_tier + plus_count(ench)


static func record_shards_spent(entry: Dictionary, amount: int) -> void:
	if amount > 0:
		entry["shards_spent"] = int(entry.get("shards_spent", 0)) + amount


static func new_weapon_entry(weapon_key: String, level: int = 1, spent: int = 0, shards_spent: int = 0) -> Dictionary:
	var e: Dictionary = {"key": weapon_key, "level": level, "spent": spent}
	record_shards_spent(e, shards_spent)
	var rec: Dictionary = new_trait_record(weapon_key)
	if not rec.is_empty():
		e["enchant"] = rec
	return e


const RENAMED_TRAITS := {"destiny": "ates_nefesi"}


static func ensure_trait(entry: Dictionary) -> bool:
	if entry.has("enchant") and not (entry["enchant"] as Dictionary).is_empty():
		var rec: Dictionary = entry["enchant"]
		var old_id: String = str(rec.get("id", ""))
		var want: String = trait_of(str(entry.get("key", "")))
		if RENAMED_TRAITS.get(old_id, "") == want and want != "":
			rec["id"] = want
			return true
		return false
	var rec: Dictionary = new_trait_record(str(entry.get("key", "")))
	if rec.is_empty():
		return false
	entry["enchant"] = rec
	return true


static func upgrade_rows(id: String) -> Array:
	var def: Dictionary = get_def(id)
	var out: Array = []
	if def.is_empty():
		return out
	if WeaponTraits.is_trait(id):
		for i in range(STEP_CARDS + 1):
			out.append({"index": i, "name": (Loc.t("Geliştirme %d") % (i + 1)) if i < STEP_CARDS else Loc.t("Son Kademe"),
				"text": Loc.t("Rastgele 3 geliştirmeden birini seçersin."), "final": i == STEP_CARDS})
		return out
	if not def.has("upgrades") or not def.has("final"):
		return out
	var ups: Array = def["upgrades"]
	for i in range(ups.size()):
		out.append({"index": i, "name": str(ups[i]["name"]), "text": str(ups[i]["text"]), "final": false})
	out.append({"index": ups.size(), "name": str(def["final"]["name"]), "text": str(def["final"]["text"]), "final": true})
	return out


static func get_def(id: String) -> Dictionary:
	var t: Dictionary = WeaponTraits.DEFS.get(id, {})
	return Loc.localized("en:" + id, t if not t.is_empty() else DEFS.get(id, {}))


static func has_weapon(weapon_key: String) -> bool:
	return WEAPON_NAMES.has(weapon_key)


static func enchants_for(weapon_key: String) -> Array:
	var out: Array = []
	if not enabled:
		return out
	for id in DEFS:
		if (DEFS[id]["weapons"] as Array).has(weapon_key):
			out.append(id)
	return out


static func element_of(id: String, weapon_key: String) -> String:
	var def: Dictionary = get_def(id)
	return str((def.get("element_by_weapon", {}) as Dictionary).get(weapon_key, def.get("element", "fiziksel")))


static func element_color(element: String) -> Color:
	return Color(ELEMENTS.get(element, ELEMENTS["fiziksel"])["color"])


static func element_name(element: String) -> String:
	return str(ELEMENTS.get(element, ELEMENTS["fiziksel"])["name"])


static func upgrades_taken(ench: Dictionary) -> Array:
	return ench.get("ups", [])


static func is_complete(ench: Dictionary) -> bool:
	return bool(ench.get("final", false))


static func plus_count(ench: Dictionary) -> int:
	return maxi(0, int(ench.get("plus", 0))) if is_complete(ench) else 0


static func resolve(ench: Dictionary, weapon_key: String = "") -> Dictionary:
	var id: String = str(ench.get("id", ""))
	var def: Dictionary = get_def(id)
	if def.is_empty():
		return {}
	var stats: Dictionary = {"id": id, "weapon": weapon_key, "element": element_of(id, weapon_key)}
	_apply_step(stats, def["base"])
	var ups: Array = (upgrades_taken(ench) as Array).duplicate()
	stats["up_count"] = ups.size()
	stats["is_final"] = is_complete(ench)
	if WeaponTraits.is_trait(id):
		for p in picks_of(ench):
			if p is Dictionary:
				_apply_pick(stats, id, p)
		return stats
	ups.sort()
	var def_ups: Array = def.get("upgrades", [])
	for i in ups:
		if i is int and int(i) >= 0 and int(i) < def_ups.size():
			_apply_step(stats, def_ups[int(i)])
	if stats["is_final"] and def.has("final"):
		_apply_step(stats, def["final"])
	return stats


static func _apply_step(stats: Dictionary, step: Dictionary) -> void:
	for k in step.get("set", {}):
		stats[k] = step["set"][k]
	for k in step.get("add", {}):
		stats[k] = float(stats.get(k, 0.0)) + float(step["add"][k])
