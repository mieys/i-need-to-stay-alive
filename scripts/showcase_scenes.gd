extends RefCounted

const ALLY := {2: 7, 7: 2, 10: 16, 12: 2}

const FOES := {
	"kukla": {},
	"saldiri": {"iskelet1": 3},
	"kalabalik": {"iskelet1": 4, "slime1": 2},
	"uzak": {"lich1": 2, "iskelet1": 2},
	"muttefik": {"iskelet1": 4},
	"dost": {},
}

const HP_MULT := {"kukla": 1.0, "saldiri": 3.0, "kalabalik": 2.5, "uzak": 3.0, "muttefik": 3.0}

const SLOTS := {
	"1:skill": {"sahne": "kukla", "sure": 3.0},
	"1:skill2": {"sahne": "kukla"},
	"1:skill3": {"sahne": "kukla", "sure": 4.5},
	"2:skill": {"sahne": "kukla", "sure": 4.5},
	"2:skill2": {"sahne": "kukla"},
	"2:skill3": {"sahne": "muttefik", "m_yara": 0.35, "yakin": 80.0, "sure": 4.5, "hareket": "cekil", "yer": Vector2(10, 0)},
	"3:skill": {"sahne": "kukla"},
	"3:skill2": {"sahne": "kalabalik", "yakin": 90.0, "hareket": "ileri", "sure": 3.0},
	"3:skill3": {"sahne": "kukla", "hareket": "dolas", "sure": 3.5, "ikinci": true},
	"4:skill": {"sahne": "kukla"},
	"4:skill2:0": {"sahne": "kukla"},
	"4:skill3:0": {"sahne": "kukla"},
	"4:skill2:1": {"sahne": "kukla", "sure": 4.5},
	"4:skill3:1": {"sahne": "kukla", "sure": 4.5},
	"5:skill": {"sahne": "kukla", "hareket": "ileri", "sure": 3.5},
	"5:skill2": {"sahne": "kukla"},
	"5:skill3": {"sahne": "kukla"},
	"7:skill": {"sahne": "kukla", "kalkan": 0.3, "sure": 4.5},
	"7:skill2": {"sahne": "muttefik", "m_yara": 0.7, "yakin": 40.0, "sure": 4.5},
	"7:skill3": {"sahne": "uzak", "muttefik": true, "yakin": 80.0, "sure": 4.5},
	"8:skill": {"sahne": "kukla", "sure": 3.0},
	"8:skill2": {"sahne": "kukla", "hareket": "ileri", "sure": 2.5},
	"8:skill3": {"sahne": "kukla", "sure": 4.5},
	"9:skill": {"sahne": "kukla", "hareket": "geri", "sure": 1.2},
	"9:skill2": {"sahne": "kukla", "hareket": "geri", "sure": 1.5, "tekrar": 3},
	"9:skill3": {"sahne": "kukla", "sure": 4.5},
	"10:skill": {"sahne": "dost", "m_yara": 0.35, "yara": 0.6, "sure": 3.0},
	"10:skill2": {"sahne": "dost", "m_yara": 0.8, "sure": 4.5},
	"10:skill3": {"sahne": "muttefik", "m_yara": 0.4, "yakin": 45.0, "sure": 3.0},
	"11:skill": {"sahne": "kukla", "ruh": 30, "sure": 2.5, "ikinci": true},
	"11:skill2": {"sahne": "kukla", "ruh": 30, "sure": 2.5, "ikinci": true},
	"11:skill3": {"sahne": "kukla", "sure": 4.5},
	"12:skill": {"sahne": "kukla", "sure": 4.5, "hareket": "cekil", "yer": Vector2(6, -18)},
	"12:skill2": {"sahne": "muttefik", "m_yara": 0.8, "yakin": 60.0, "sure": 4.5, "hareket": "cekil", "yer": Vector2(6, 18)},
	"12:skill3": {"sahne": "kukla", "sure": 4.5, "yer": Vector2(-30, 0)},
	"13:skill": {"sahne": "kukla", "yara": 0.6},
	"13:skill2": {"sahne": "kukla", "hareket": "ileri", "sure": 3.0},
	"13:skill3": {"sahne": "kukla", "yara": 0.5, "sure": 4.5},
	"14:skill": {"sahne": "kukla", "sure": 3.0, "ikinci": true},
	"14:skill2": {"sahne": "kukla", "sure": 3.0},
	"14:skill3": {"sahne": "kukla", "sure": 4.5},
	"15:skill": {"sahne": "kukla", "hareket": "dolas", "sure": 3.5, "ikinci": true},
	"15:skill2": {"sahne": "kukla", "yara": 0.6, "hareket": "dolas", "sure": 3.5},
	"15:skill3": {"sahne": "kukla", "tekrar": 3, "sure": 2.4},
	"16:skill": {"sahne": "kukla", "hareket": "dolas", "sure": 4.5},
	"16:skill2": {"sahne": "uzak", "yakin": 130.0, "tut": 0.2},
	"16:skill3": {"sahne": "kukla", "hareket": "hedef", "sure": 7.5},
	"17:skill": {"sahne": "kalabalik", "yakin": 60.0, "sure": 4.5},
	"17:skill2": {"sahne": "kukla", "sure": 3.5, "ikinci": true},
	"17:skill3": {"sahne": "kukla", "yara": 0.45, "sure": 4.5},
	"18:skill": {"sahne": "kalabalik", "yakin": 80.0, "sure": 3.5, "ikinci": true},
	"18:skill2": {"sahne": "kukla", "sure": 2.5},
	"18:skill3": {"sahne": "kalabalik", "yakin": 60.0, "sure": 9.5},
	"19:skill": {"sahne": "muttefik", "sure": 4.5},
	"19:skill2": {"sahne": "muttefik", "hareket": "dolas", "sure": 4.5},
	"19:skill3": {"sahne": "muttefik", "m_yara": 0.5, "yara": 0.6, "sure": 5.5},
}

const DEFAULT_SLOT := {"sahne": "kukla"}
const WEAPON_SLOTS := ["1:skill", "1:skill2", "1:skill3", "4:skill2", "4:skill3", "5:skill2", "8:skill", "8:skill3", "19:skill"]
const SPIRIT_STAGE := {"can": "saldiri", "tank": "saldiri", "kalkan_bagi": "muttefik"}
const SPIRIT_ALLY := 7


static func for_slot(cid: int, slot: String, set_idx: int = 0) -> Dictionary:
	var key: String = "%d:%s:%d" % [cid, slot, set_idx]
	if SLOTS.has(key):
		return SLOTS[key]
	key = "%d:%s:0" % [cid, slot]
	if SLOTS.has(key):
		return SLOTS[key]
	return SLOTS.get("%d:%s" % [cid, slot], DEFAULT_SLOT)


static func scene_of(cfg: Dictionary) -> Dictionary:
	var sahne: String = str(cfg.get("sahne", "kukla"))
	return {"foes": (FOES.get(sahne, {}) as Dictionary).duplicate(), "hp": float(HP_MULT.get(sahne, 1.0)), "kukla": sahne == "kukla"}


static func wants_weapon(cid: int, slot: String) -> bool:
	return WEAPON_SLOTS.has("%d:%s" % [cid, slot])


static func needs_ally(cfg: Dictionary) -> bool:
	return str(cfg.get("sahne", "")) in ["muttefik", "dost"] or bool(cfg.get("muttefik", false))


static func stage_for(cid: int, kind: String, slots: Array, set_idx: int = 0, key: String = "") -> Dictionary:
	var out := {"foes": {}, "hp": 1.0, "ally": 0, "kukla": false}
	if kind != "char" and kind != "skill":
		var sahne: String = str(SPIRIT_STAGE.get(key, "kukla")) if kind == "spirit" else "kukla"
		out["kukla"] = sahne == "kukla"
		out["foes"] = (FOES.get(sahne, {}) as Dictionary).duplicate()
		out["hp"] = float(HP_MULT.get(sahne, 1.0))
		if sahne == "muttefik":
			out["ally"] = SPIRIT_ALLY if cid != SPIRIT_ALLY else int(ALLY.get(cid, 2))
		return out
	var foes: Dictionary = {}
	var hp: float = 1.0
	var any_ally: bool = false
	var any_foe: bool = false
	var any_kukla: bool = false
	for slot: String in slots:
		var cfg: Dictionary = for_slot(cid, slot, set_idx)
		var sahne: String = str(cfg.get("sahne", "kalabalik"))
		if sahne == "kukla":
			any_kukla = true
			continue
		any_foe = true
		var f: Dictionary = FOES.get(sahne, {})
		for k: String in f:
			foes[k] = maxi(int(foes.get(k, 0)), int(f[k]))
		hp = maxf(hp, float(HP_MULT.get(sahne, 1.0)))
		if needs_ally(cfg):
			any_ally = true
	out["kukla"] = any_kukla or not any_foe
	out["foes"] = foes
	out["hp"] = hp
	if any_ally:
		out["ally"] = int(ALLY.get(cid, 0))
	return out
