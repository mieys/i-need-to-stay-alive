extends RefCounted

const KUKLA_YAKIN := [Vector2(62, 15), Vector2(90, -5), Vector2(92, 28)]

const PET := {
	"kopek": {
		"anlat": "Oyuncu durur, köpek yaklaşan yaratıklara tek tek koşup ısırarak öldürür.",
		"guc": 25.0, "yaratik": [["iskelet1", Vector2(104, -26)], ["iskelet1", Vector2(150, 24)], ["slime1", Vector2(-108, 26)]], "yaratik_can": 1.0, "sure": 6.0,
	},
	"kelebek": {
		"anlat": "Silah kuklalara vurdukça kuş aynı hedeflere lazer yollar.",
		"silah": true, "kukla": KUKLA_YAKIN, "sure": 6.0,
	},
	"peri": {
		"anlat": "Yaratıklar oyuncunun canını düşürür, kuş üst üste can basar.",
		"guc": 60.0, "yaratik": [["iskelet1", Vector2(96, 10)]], "yaratik_can": 6.0, "yaratik_hasar": 0.4,
		"can": 0.4, "sure": 9.0,
		"adimlar": [[1.6, "evcil"], [4.0, "evcil"], [6.4, "evcil"]],
	},
	"slime": {
		"anlat": "Oyuncu ultisini kullanır, cadı büyü yapar, oyuncu büyüyüp güçlenir.",
		"silah": true, "kukla": KUKLA_YAKIN, "sure": 13.6,
		"adimlar": [[1.2, "evcil"], [1.4, "ulti"]],
	},
	"hayalet": {
		"anlat": "Yaratıklar sıkıştırır, can %25'in altına düşünce hayalet oyuncuyu örter ve yaratıklar hedefini kaybeder.",
		"yaratik": [["iskelet1", Vector2(76, -16)], ["iskelet1", Vector2(92, 16)], ["slime1", Vector2(-78, 12)]], "yaratik_can": 6.0,
		"can": 0.6, "kalkan": 0.5, "taban": 0.12, "sure": 13.0,
		"adimlar": [[2.6, "can", 0.4], [3.6, "evcil"], [3.6, "can", 0.2], [6.2, "git", Vector2(-70, -14)], [9.0, "git", Vector2(0, 0)]],
	},
	"araknea": {
		"anlat": "Örümcek yaratığın üstüne tırmanır, hareketsiz bırakıp yer, sonra arkasında kakasını bırakır.",
		"guc": 12.0, "yaratik": [["iskelet1", Vector2(92, -14)], ["slime1", Vector2(118, 24)]], "yaratik_can": 1.6, "sure": 10.0,
	},
	"cin": {
		"anlat": "Cin zıplayıp oyuncuya bir sandık verir.",
		"sure": 4.0, "adimlar": [[1.0, "sandik"], [1.0, "evcil"]],
	},
	"paskalya": {
		"anlat": "Tavşan çalıdan yiyecek toplar, oyuncunun canı düşünce koşup verir.",
		"kalkan": 0.6, "sure": 9.0,
		"adimlar": [[0.3, "cali", Vector2(88, 14)], [0.9, "topla", Vector2(72, 20)], [6.6, "can", 0.3], [6.6, "sepet", "food2"]],
	},
	"balon": {
		"anlat": "Uzaktaki kristaller toplanır, can azaldıkça balon korkar, %30'un altında patlayıp yaratıkları savurur ve sersemletir, sonra yeniden şişer.",
		"yaratik": [["iskelet1", Vector2(80, -18)], ["iskelet1", Vector2(96, 14)], ["slime1", Vector2(-84, -10)], ["slime1", Vector2(-76, 22)]], "yaratik_can": 6.0,
		"kalkan": 0.5, "taban": 0.2, "sure": 11.0,
		"adimlar": [[0.2, "xp", [Vector2(20, -74), Vector2(-30, -72), Vector2(74, 26)]], [1.6, "can", 0.62], [3.0, "can", 0.42], [4.6, "can", 0.27],
				[7.6, "can", 1.0], [8.0, "evcil"]],
	},
	"damla": {
		"anlat": "Yaratıklar yürürken damla hepsine su sıçratır, ıslananlar belirgin yavaşlar.",
		"yaratik": [["iskelet1", Vector2(172, -28)], ["iskelet1", Vector2(190, 0)], ["iskelet1", Vector2(174, 30)], ["slime1", Vector2(-124, -16)], ["slime1", Vector2(-128, 18)]],
		"yaratik_can": 6.0, "sure": 7.0, "adimlar": [[1.1, "evcil"]],
	},
	"fok": {
		"anlat": "Kalabalık yaklaşır, fok dalga yollar, dalga hepsine vurup geri iter.",
		"guc": 25.0, "yaratik": [["iskelet1", Vector2(132, -10)], ["iskelet1", Vector2(140, 10)], ["iskelet1", Vector2(156, -2)], ["slime1", Vector2(164, 14)], ["slime1", Vector2(170, -14)]],
		"yaratik_can": 6.0, "sure": 7.0, "adimlar": [[0.6, "evcil"], [4.2, "evcil"]],
	},
	"kaplumbaga": {
		"anlat": "Yaratıklar kalkanı kırar, kaplumbağa kabuk gibi yeni bir kalkan açar.",
		"yaratik": [["iskelet1", Vector2(70, -12)], ["iskelet1", Vector2(84, 14)], ["slime1", Vector2(-72, 8)]], "yaratik_can": 6.0,
		"kalkan": 0.5, "sure": 6.5, "adimlar": [[0.0, "evcil"], [3.2, "kalkan", 0.005]],
	},
	"ari": {
		"anlat": "Arı oyuncunun çevresinde dönüp bal verir, güçlenen oyuncu kuklalara daha hızlı vurur.",
		"silah": true, "kukla": KUKLA_YAKIN, "sure": 11.0, "adimlar": [[1.4, "evcil"]],
	},
	"baykus": {
		"anlat": "Baykuş kalabalığın en güçlü yaratığını işaretler, işaretli yaratık kritiklerden daha çok hasar alır.",
		"silah": true, "guc": 10.0, "kritik": 0.6,
		"yaratik": [["ork1", Vector2(104, 2), 3.0], ["iskelet1", Vector2(124, -24)], ["iskelet1", Vector2(130, 26)]], "yaratik_can": 14.0, "yaratik_hasar": 0.3,
		"sure": 11.5, "adimlar": [[1.4, "evcil"]],
	},
	"penguen": {
		"anlat": "Penguen kalabalığın içinden kayar, değdiği yaratıklar donar.",
		"guc": 25.0, "yaratik": [["iskelet1", Vector2(108, 6)], ["iskelet1", Vector2(126, 14)], ["iskelet1", Vector2(144, 4)], ["slime1", Vector2(162, 14)], ["slime1", Vector2(176, 6)]],
		"yaratik_can": 6.0, "sure": 6.5, "adimlar": [[0.5, "evcil"]],
	},
	"ayi": {
		"anlat": "Ayı kükreyip yaratıkları kendine çeker, pençe atıp yere çakar; canı azalınca çalıya saklanır, sonra dolu canla döner.",
		"guc": 25.0, "yaratik": [["iskelet1", Vector2(88, -20)], ["iskelet1", Vector2(98, 16)], ["iskelet1", Vector2(112, 0)], ["slime1", Vector2(-82, -10)], ["slime1", Vector2(-86, 18)]],
		"yaratik_can": 8.0, "yaratik_hasar": 0.4, "sure": 18.0, "adimlar": [[9.0, "evcil_can", 0.1], [13.6, "evcil"]],
	},
	"dovuscu": {
		"anlat": "Kedi kuklaya yandan yumruk ve tekme atar; oyuncunun yeteneği isabet edince uçan tekmeyle o hedefe atlar.",
		"guc": 40.0, "kukla": [Vector2(62, 15), Vector2(112, -20), Vector2(116, 24)], "sure": 7.5, "adimlar": [[3.0, "yetenek", "skill"]],
	},
}

const SPIRIT := {
	"para": {
		"anlat": "Oyuncu dolaşırken düzenli aralıkla +5 altın gelir.",
		"sure": 7.5, "adimlar": [[0.4, "dolas"], [1.2, "altin"], [3.6, "altin"], [6.0, "altin"]],
	},
	"can": {
		"anlat": "Oyuncu ve arkadaşı yaralı, yaratıklar vurur; yetenekle ikisi de can ve kalkan kazanır, 3 saniye vuruşlar işlemez.",
		"yaratik": [["iskelet1", Vector2(-76, -10)], ["iskelet1", Vector2(-80, 18)], ["iskelet1", Vector2(116, -14)], ["iskelet1", Vector2(120, 18)]], "yaratik_can": 6.0,
		"muttefik": Vector2(48, 4), "can": 0.45, "kalkan": 0.5, "m_can": 0.45, "m_kalkan": 0.2, "sure": 8.0, "adimlar": [[2.8, "bas"]],
	},
	"adc": {
		"anlat": "Önce normal vuruş görünür, yetenekten sonra silah belirgin hızlanır ve vurdukça can emer.",
		"silah": true, "guc": 60.0, "kukla": KUKLA_YAKIN, "can": 0.5, "sure": 14.0, "adimlar": [[2.8, "bas"]],
	},
	"tank": {
		"anlat": "Yaratıklar oyuncuya vurur, vuran her yaratık iki katı hasar yer ve sonunda ölür.",
		"yaratik": [["iskelet1", Vector2(76, -8)], ["iskelet1", Vector2(-76, 6)]], "yaratik_can": 3.0,
		"kalkan": 0.6, "sure": 12.0, "adimlar": [[1.6, "bas"]],
	},
	"taktik": {
		"anlat": "Yaratıklar oyuncuyu köşeye sıkıştırır, oyuncu ileri ışınlanıp aralarından geçer ve hızla uzaklaşır.",
		"yaratik": [["iskelet1", Vector2(-16, -16)], ["iskelet1", Vector2(-4, 6)], ["iskelet1", Vector2(-14, 26)]], "yaratik_can": 6.0,
		"yer": Vector2(-94, 2), "sure": 6.5,
		"adimlar": [[1.5, "bas", Vector2.RIGHT], [1.9, "git", Vector2(150, -34)], [3.0, "git", Vector2(92, -44)], [4.2, "git", Vector2(150, 30)]],
	},
	"savas_sevki": {
		"anlat": "Her öldürme şevk sayacını artırır, 50 olunca kalıcı +1 güç gelir; canı azalmış iri yaratık tek vuruşta ölür.",
		"silah": true, "guc": 60.0, "sevk": 45, "sure": 5.8,
		"yaratik": [["iskelet1", Vector2(66, -10)], ["iskelet1", Vector2(84, 14)], ["iskelet1", Vector2(108, -16)], ["iskelet1", Vector2(130, 10)], ["ork1", Vector2(150, -4), 30.0, 0.07]],
		"yaratik_can": 1.0,
	},
	"kalkan_bagi": {
		"anlat": "Oyuncu arkadaşına bağ kurar; arkadaş vuruldukça iki kalkan birlikte azalır, oyuncunun kazandığı kalkan arkadaşına da geçer.",
		"yaratik": [["iskelet1", Vector2(136, 4)], ["slime1", Vector2(-90, 6)]], "yaratik_can": 6.0,
		"muttefik": Vector2(56, 4), "m_can": 0.9, "m_kalkan": 0.8, "kalkan": 0.8, "sure": 11.0,
		"adimlar": [[1.4, "bag"], [6.6, "kalkan_ver", 0.35], [8.6, "kalkan_ver", 0.35]],
	},
	"toplayici": {
		"anlat": "Yakındaki kristaller geniş menzille kendiliğinden gelir, sonra F ile alandaki bütün kristaller oyuncuya uçar.",
		"sure": 4.8,
		"adimlar": [[0.3, "xp", [Vector2(70, 10), Vector2(-68, -14), Vector2(12, -70)]],
				[0.3, "xp", [Vector2(106, -34), Vector2(128, -8), Vector2(112, 24), Vector2(150, 30), Vector2(166, -26), Vector2(174, 6), Vector2(-96, -30), Vector2(-104, 6), Vector2(-98, 32)]],
				[2.6, "bas"]],
	},
	"hucum": {
		"anlat": "Oyuncu ve arkadaşı aynı anda hızlanır: oyuncu daha hızlı koşar ve daha hızlı vurur.",
		"silah": true, "kukla": KUKLA_YAKIN, "muttefik": Vector2(-62, 8), "sure": 13.6, "adimlar": [[0.3, "dolas"], [2.8, "bas"]],
	},
	"zaman": {
		"anlat": "Yaratıklar normal hızda gelirken zaman kırılır, hepsi 8 saniye ağır çekimde kalır, süre bitince yeniden hızlanırlar.",
		"yaratik": [["iskelet1", Vector2(176, -30)], ["iskelet1", Vector2(200, -2)], ["iskelet1", Vector2(178, 30)], ["slime1", Vector2(-126, -22)], ["slime1", Vector2(-130, 20)], ["lich1", Vector2(204, 20)]],
		"yaratik_can": 6.0, "sure": 11.5, "adimlar": [[0.8, "bas"]],
	},
}


static func get_for(kind: String, key: String) -> Dictionary:
	match kind:
		"pet":
			return PET.get(key, {})
		"spirit":
			return SPIRIT.get(key, {})
	return {}
