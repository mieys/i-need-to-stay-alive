extends RefCounted
## Yaratık parçalanması MALZEME PROFİLLERİ (madde 1413). TEK YER: pişirme aracı (tools/bake_creature_gibs.gd) okur, çalışma zamanı okumaz.
## mode: "human" = insansı etiketleme (kafa/kol/bacak/gövde, PlayerGibs varyantları), "chunk" = sprite eşit olmayan parçalara bölünür
##       (target = yaklaşık parça sayısı), "ghost" = beden parçası yok, pikseller yukarı süzülüp dağılan ektoplazma noktalarına dönüşür.
## organs: PlayerGibs.ORGANS adları (yoksa varsayılan et/bağırsak listesi), ropes: bağırsak ipi, drops/pool: damla ve gölcük çarpanı
## (pool 0 = gölcük yok), blood: false = kan yok (CreatureBlood rengi toz/kırıntı/öz suyu/jöle rengidir, "kan" değil; yalnız ad olarak).
## Renk: her yaratık için CreatureBlood.BY_ID (yoksa kırmızı).

const PROFILES := {
	"insan": {"mode": "human", "blood": true},
	"kemik": {"mode": "human", "blood": false, "organs": ["kemik", "kafatasi", "kemik", "kemik"], "ropes": false, "drops": 0.8, "pool": 0.0},
	"jole": {"mode": "chunk", "blood": false, "target": 12, "organs": ["damla"], "ropes": false, "drops": 1.4, "pool": 1.0},
	"tas": {"mode": "chunk", "blood": false, "target": 9, "organs": ["tas"], "ropes": false, "drops": 1.0, "pool": 0.0},
	"bitki": {"mode": "chunk", "blood": false, "target": 10, "organs": ["talas", "yaprak", "yaprak", "damla"], "ropes": false, "drops": 0.9, "pool": 0.5},
	"mantar": {"mode": "chunk", "blood": false, "target": 8, "organs": ["damla", "cekirdek"], "ropes": false, "drops": 1.0, "pool": 0.6},
	"kabak": {"mode": "chunk", "blood": false, "target": 9, "organs": ["cekirdek", "damla", "talas"], "ropes": false, "drops": 0.9, "pool": 0.6},
	"ruh": {"mode": "ghost", "blood": false, "hold": 0.3},
	"kucuk": {"mode": "chunk", "blood": true, "target": 4, "organs": ["parca", "et"], "ropes": false, "drops": 0.6, "pool": 0.7},
	"solucan": {"mode": "chunk", "blood": true, "target": 8, "organs": ["damla", "et"], "ropes": false, "drops": 1.0, "pool": 0.9},
	"goz": {"mode": "chunk", "blood": true, "target": 8, "organs": ["et", "damla"], "ropes": false, "drops": 0.9, "pool": 0.8},
	"canavar": {"mode": "chunk", "blood": true, "target": 10, "organs": ["et", "parca", "kemik"], "ropes": false, "drops": 1.0, "pool": 1.0},
}

const MEMBERS := {
	"insan": ["goblin1", "goblin2", "goblin3", "ork1", "ork2", "ork3", "gnoll1", "gnoll2", "gnoll3", "zombie1", "zombie2", "zombie3",
		"vampire1", "vampire2", "vampire3", "demon1", "demon2", "demon3", "iblis1", "iblis2", "iblis3", "minotaur1", "wendigo1",
		"kertenkele1", "kertenkele2", "kertenkele3", "kardes_buyu1", "kardes_kilic1", "kardes_ok1"],
	"kemik": ["iskelet1", "iskelet2", "iskelet3", "lich1", "lich2", "lich3"],
	"jole": ["slime1", "slime2", "slime3", "slime4", "slime5", "slime6", "slime7", "pelte1", "pelte2", "pelte3"],
	"tas": ["golem1", "golem2", "golem3"],
	"bitki": ["agac1", "agac2", "agac3", "bitki1", "bitki2", "bitki3", "gonca1", "filiz1"],
	"mantar": ["mantar1", "mantar2", "mantar3"],
	"kabak": ["kabak1", "balkabagi1"],
	"ruh": ["hayalet1", "hayalet2", "hayalet3", "banshee1"],
	"kucuk": ["rat1", "rat2", "rat3", "yarasa1", "ucansetan1"],
	"solucan": ["sandworm1"],
	"goz": ["rontgen1", "rontgen2", "rontgen3"],
	"canavar": ["medusa1"],
}
## Bilerek dışarıda: underground1 (hurt sayfası 8x32 yer tutucu, gerçek sprite yok).
const EXCLUDED: Array[String] = ["underground1"]

static var _by_id: Dictionary = {}


static func profile_of(id: String) -> String:
	if _by_id.is_empty():
		for p: String in MEMBERS:
			for i: String in MEMBERS[p]:
				_by_id[i] = p
	return String(_by_id.get(id, ""))


static func all_ids() -> Array[String]:
	var out: Array[String] = []
	for p: String in MEMBERS:
		for i: String in MEMBERS[p]:
			out.append(i)
	return out


static func ids_of(profile: String) -> Array[String]:
	var out: Array[String] = []
	for i: String in MEMBERS.get(profile, []):
		out.append(i)
	return out
