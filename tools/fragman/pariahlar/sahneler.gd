extends RefCounted

const GUNDUZ := 150.0
const AKSAM := 362.0
const GECE := 455.0
const ACIK := 0
const RUZGAR := 1
const FIRTINA := 3

const YARATIK := {
	"dort_kose": ["slime1", "goblin1", "goblin2", "rat1"],
	"col_ada": ["iskelet1", "gnoll1", "iskelet2"],
	"bataklik_ada": ["kertenkele1", "zombie1", "rat2"],
	"kis_ada": ["slime4", "ork2", "slime2", "slime4"],
	"iki_ada": ["goblin1", "ork1", "goblin2", "goblin1"],
}

const SIRA := [1, 7, 14, 10, 5, 8, 11, 18, 12, 15, 2, 9, 4, 13, 3, 17, 16, 19]

const SAHNE := {
	1: {"harita": "dort_kose", "yer": Vector2(1130, 806), "saat": GUNDUZ, "silah": ["tabanca", "uzunkilic", "boomerang"], "ekran": Vector2(500, 610),
		"sirala": ["skill3", "skill", "skill2"], "sure": {"skill3": 1.6, "skill": 3.0, "skill2": 1.4}},
	2: {"harita": "dort_kose", "yer": Vector2(960, 474), "saat": GUNDUZ,
		"sure": {"skill": 2.4, "skill2": 1.8, "skill3": 3.0}},
	3: {"harita": "dort_kose", "yer": Vector2(1540, 560), "saat": 338.0, "hava": FIRTINA,
		"sure": {"skill": 1.6, "skill2": 2.2, "skill3": 2.8}},
	4: {"harita": "kis_ada", "yer": Vector2(1560, 700), "saat": GECE, "silah": ["arcane"], "yaratik": ["slime2", "slime4"],
		"sirala": ["skill2", "skill3", "skill"], "sure": {"skill2": 1.8, "skill3": 2.2, "skill": 1.6}},
	5: {"harita": "bataklik_ada", "yer": Vector2(1380, 1160), "saat": GUNDUZ, "silah": ["dagger"], "ekran": Vector2(560, 660), "can": 5.0,
		"sirala": ["skill2", "skill3", "skill"], "sure": {"skill": 2.0, "skill2": 1.4, "skill3": 3.2}},
	7: {"harita": "iki_ada", "yer": Vector2(790, 1066), "saat": GUNDUZ, "dost": 2,
		"sure": {"skill": 2.0, "skill2": 2.2, "skill3": 3.0}},
	8: {"harita": "dort_kose", "yer": Vector2(1716, 506), "saat": GUNDUZ, "silah": ["tabanca", "makineli"], "can": 6.0,
		"sirala": ["skill3", "skill", "skill2"], "sure": {"skill3": 2.4, "skill": 2.0, "skill2": 1.6}},
	9: {"harita": "col_ada", "yer": Vector2(1100, 1410), "saat": GUNDUZ, "ekran": Vector2(380, 610), "hareket": {"skill": "dur", "skill2": "dur"},
		"sirala": ["skill2", "skill", "skill3"], "sure": {"skill2": 1.6, "skill": 1.2, "skill3": 3.4}},
	10: {"harita": "kis_ada", "yer": Vector2(1206, 652), "saat": AKSAM, "dost": 16,
		"sure": {"skill": 2.0, "skill2": 2.2, "skill3": 2.4}},
	11: {"harita": "iki_ada", "yer": Vector2(2690, 1090), "saat": GECE,
		"sure": {"skill": 2.0, "skill2": 2.0, "skill3": 3.4}},
	12: {"harita": "kis_ada", "yer": Vector2(1780, 900), "saat": GUNDUZ, "yaratik": ["slime4", "slime2"],
		"sirala": ["skill2", "skill", "skill3"], "sure": {"skill2": 2.0, "skill": 2.6, "skill3": 3.2}},
	13: {"harita": "bataklik_ada", "yer": Vector2(1100, 760), "saat": 345.0,
		"sure": {"skill": 2.0, "skill2": 2.2, "skill3": 3.4}},
	14: {"harita": "col_ada", "yer": Vector2(1216, 800), "saat": GUNDUZ,
		"sure": {"skill": 2.0, "skill2": 2.2, "skill3": 3.0}},
	15: {"harita": "bataklik_ada", "yer": Vector2(1430, 1300), "saat": GUNDUZ,
		"sure": {"skill": 2.2, "skill2": 2.4, "skill3": 2.4}},
	16: {"harita": "kis_ada", "yer": Vector2(1590, 1060), "saat": GUNDUZ,
		"sirala": ["skill2", "skill", "skill3"], "sure": {"skill2": 1.6, "skill": 2.6, "skill3": 3.6}},
	17: {"harita": "iki_ada", "yer": Vector2(846, 1322), "saat": GUNDUZ, "ekran": Vector2(440, 610),
		"sirala": ["skill3", "skill", "skill2"], "sure": {"skill3": 1.8, "skill": 2.2, "skill2": 1.9}},
	18: {"harita": "col_ada", "yer": Vector2(1226, 716), "saat": GUNDUZ, "ekran": Vector2(500, 610), "hava": RUZGAR,
		"sure": {"skill": 2.4, "skill2": 1.8, "skill3": 3.6}},
	19: {"harita": "dort_kose", "yer": Vector2(1236, 470), "saat": GUNDUZ, "silah": ["yay"], "dost": 1,
		"sure": {"skill": 2.4, "skill2": 2.2, "skill3": 3.0}},
}
