class_name ShieldEnchantDefs
extends RefCounted
const Loc := preload("res://scripts/localization.gd")


const STANDART := "shield_standart"
const ENCHANT_KEYS := ["shield_savas", "shield_enerji", "shield_kale"]
const CARD_TIER := 3

const TYPES := {
	"shield_standart": {
		"name": "Mana",
		"power": 150.0, "absorption": 0.65, "regen": 10.0, "delay": 8.0, "always_regen": false,
	},
	"shield_savas": {
		"name": "Savaş Mana Kalkanı",
		"power": 220.0, "absorption": 0.60, "regen": 5.0, "delay": 0.0, "always_regen": true,
		"desc": "Savaştayken bile yenilenir, hasar alınca beklemez (son 3 sn içinde hasar aldıysan yarı hızda).",
		"color": Color(0.95, 0.3, 0.3),
		"upgrades": [
			{"limit": 0, "power": 60.0, "regen": 2.0},
			{"limit": 8, "power": 60.0, "absorption": 0.03},
		],
	},
	"shield_enerji": {
		"name": "Enerji Mana Kalkanı",
		"power": 160.0, "absorption": 0.55, "regen": 14.0, "delay": 5.5, "always_regen": false,
		"desc": "Hasar alınca kısa bir süre bekler, sonra çok hızlı dolar.",
		"color": Color(1.0, 0.84, 0.26),
		"upgrades": [
			{"limit": 0, "power": 50.0, "regen": 6.0},
			{"limit": 5, "power": 50.0, "absorption": 0.03},
			{"limit": 8, "power": 50.0, "delay": -0.5},
		],
	},
	"shield_kale": {
		"name": "Kale Mana Kalkanı",
		"power": 260.0, "absorption": 0.75, "regen": 7.0, "delay": 8.0, "always_regen": false,
		"desc": "En çok mana kalkanı ve en yüksek soğurma, ama yavaş dolar.",
		"color": Color(0.66, 0.42, 0.96),
		"upgrades": [
			{"limit": 0, "power": 100.0, "regen": 3.5},
			{"limit": 5, "power": 100.0, "absorption": 0.04},
			{"limit": 8, "power": 100.0, "delay": -0.5},
		],
	},
}

const EFFECT_OF := {
	"shield_standart": "shield_enerji",
	"shield_enerji": "shield_kale",
	"shield_kale": "shield_standart",
}

const ICONS := {
	"shield_standart": "res://assets/ui/shields/type_standart.png",
	"shield_savas": "res://assets/ui/shields/type_savas.png",
	"shield_enerji": "res://assets/ui/shields/type_enerji.png",
	"shield_kale": "res://assets/ui/shields/type_kale.png",
}


static func owned_type() -> String:
	if GameManager.shield_enchant != "":
		return GameManager.shield_enchant
	return STANDART if GameManager.shield_standart_level > 0 else ""


static func can_toggle() -> bool:
	return GameManager.shield_enchant != ""


static func effect_key(key: String) -> String:
	return str(EFFECT_OF.get(key, key))


static func type_name(key: String) -> String:
	return Loc.t(str(TYPES.get(key, {}).get("name", key)))


static func upgrade_count(index: int) -> int:
	var ups: Array = GameManager.shield_enchant_ups
	return int(ups[index]) if index >= 0 and index < ups.size() else 0


static func stats() -> Dictionary:
	var key: String = owned_type()
	if key == "":
		return {}
	var def: Dictionary = TYPES[key]
	var out: Dictionary = {"key": key, "name": def["name"], "power": float(def["power"]),
		"absorption": float(def["absorption"]), "regen": float(def["regen"]), "delay": float(def["delay"]),
		"always_regen": bool(def["always_regen"])}
	if key == GameManager.shield_enchant:
		var ups: Array = def.get("upgrades", [])
		for i in range(ups.size()):
			var n: int = upgrade_count(i)
			for stat in ["power", "absorption", "regen", "delay"]:
				out[stat] = float(out[stat]) + float(ups[i].get(stat, 0.0)) * n
	out["regen"] = float(out["regen"]) * GameManager.SHIELD_REGEN_SPEED_MULT
	return out


static func pool_cards() -> Array:
	var cards: Array = []
	if GameManager.shield_enchant == "":
		for key in ENCHANT_KEYS:
			cards.append({"type": "shield_pick", "slot": -1, "id": key})
		return cards
	var ups: Array = TYPES[GameManager.shield_enchant].get("upgrades", [])
	for i in range(ups.size()):
		var limit: int = int(ups[i].get("limit", 0))
		if limit > 0 and upgrade_count(i) >= limit:
			continue
		cards.append({"type": "shield_up", "slot": -1, "id": "%s#%d" % [GameManager.shield_enchant, i], "index": i})
	return cards


static func apply(card: Dictionary) -> void:
	match str(card.get("type", "")):
		"shield_pick":
			var key: String = str(card.get("id", ""))
			if not ENCHANT_KEYS.has(key) or GameManager.shield_enchant != "":
				return
			GameManager.shield_enchant = key
			var counts: Array = []
			counts.resize((TYPES[key].get("upgrades", []) as Array).size())
			counts.fill(0)
			GameManager.shield_enchant_ups = counts
		"shield_up":
			var i: int = int(card.get("index", -1))
			if i < 0 or i >= GameManager.shield_enchant_ups.size():
				return
			GameManager.shield_enchant_ups[i] = upgrade_count(i) + 1


static func describe(card: Dictionary, out: Dictionary) -> void:
	var kind: String = str(card.get("type", ""))
	var now: Dictionary = stats()
	var tier_name: String = Loc.t(str(TierSystem.NAMES[CARD_TIER - 1]))
	out["category"] = Loc.t("Mana Kalkanı efsunu")
	out["banishable"] = false
	if kind == "shield_pick":
		var key: String = str(card.get("id", ""))
		var def: Dictionary = TYPES.get(key, {})
		out["title"] = Loc.t(str(def.get("name", key)))
		out["icon"] = str(ICONS.get(key, ""))
		out["color"] = def.get("color", Color.WHITE)
		out["tier_line"] = Loc.t("%s · Mana Kalkanı") % tier_name
		out["body"] = Loc.pct(Loc.t(str(def.get("desc", ""))))
		return
	var i: int = int(card.get("index", 0))
	var def2: Dictionary = TYPES.get(GameManager.shield_enchant, {})
	var up: Dictionary = (def2.get("upgrades", []) as Array)[i]
	out["title"] = Loc.t("%s · Geliştirme %d") % [Loc.t(str(def2.get("name", ""))), i + 1]
	out["icon"] = str(ICONS.get(GameManager.shield_enchant, ""))
	out["color"] = def2.get("color", Color.WHITE)
	out["tier_line"] = Loc.t("%s · Mana Kalkanı geliştirmesi") % tier_name
	var after2: Dictionary = now.duplicate()
	for stat in ["power", "absorption", "regen", "delay"]:
		after2[stat] = float(now.get(stat, 0.0)) + float(up.get(stat, 0.0)) * (GameManager.SHIELD_REGEN_SPEED_MULT if stat == "regen" else 1.0)
	out["body"] = _compare_lines(now, after2, false)


static func _compare_lines(before: Dictionary, after: Dictionary, all_lines: bool) -> String:
	var lines: Array = []
	var b_pow: float = float(before.get("power", 0.0))
	var a_pow: float = float(after.get("power", 0.0))
	if all_lines or not is_equal_approx(b_pow, a_pow):
		lines.append(Loc.t("Mana Kalkanı: %d → %d") % [int(round(b_pow)), int(round(a_pow))])
	var b_abs: float = float(before.get("absorption", 0.0))
	var a_abs: float = float(after.get("absorption", 0.0))
	if all_lines or not is_equal_approx(b_abs, a_abs):
		lines.append(Loc.t("Hasar soğurma: %%%d → %%%d") % [int(round(b_abs * 100.0)), int(round(a_abs * 100.0))])
	var b_reg: float = float(before.get("regen", 0.0))
	var a_reg: float = float(after.get("regen", 0.0))
	if all_lines or not is_equal_approx(b_reg, a_reg):
		lines.append(Loc.t("Yenilenme: %s/sn → %s/sn") % [_num(b_reg), _num(a_reg)])
	var b_del: float = float(before.get("delay", 0.0))
	var a_del: float = float(after.get("delay", 0.0))
	if all_lines or not is_equal_approx(b_del, a_del):
		lines.append(Loc.t("Bekleme: %s → %s") % [_delay_text(before), _delay_text(after)])
	return "\n".join(lines)


static func _delay_text(s: Dictionary) -> String:
	if s.is_empty():
		return "-"
	if bool(s.get("always_regen", false)):
		return Loc.t("yok (savaşta da dolar)")
	return Loc.t("%s sn") % _num(float(s.get("delay", 0.0)))


static func _num(v: float) -> String:
	return str(int(round(v))) if is_equal_approx(v, round(v)) else "%.1f" % v


static func hud_tip() -> String:
	var st: Dictionary = stats()
	if st.is_empty():
		return "Mana Kalkanı Yuvası (Boş)"
	var lines: Array[String] = [Loc.t(str(st["name"]))]
	var desc: String = str((TYPES[st["key"]] as Dictionary).get("desc", ""))
	if desc != "":
		lines.append(Loc.pct(Loc.t(desc)))
	lines.append("")
	lines.append(Loc.t("Mana Kalkanı: %d") % int(round(float(st["power"]))))
	lines.append(Loc.t("Hasar soğurma: %%%d") % int(round(float(st["absorption"]) * 100.0)))
	lines.append(Loc.t("Yenilenme: %s/sn") % _num(float(st["regen"])))
	lines.append(Loc.t("Bekleme: %s") % Loc.t(_delay_text(st)))
	return "\n".join(lines)


static func summary() -> String:
	if GameManager.shield_enchant == "":
		return ""
	var total: int = 0
	for n in GameManager.shield_enchant_ups:
		total += int(n)
	return Loc.t("Mana Kalkanı: %s (%d geliştirme)") % [type_name(GameManager.shield_enchant), total]
