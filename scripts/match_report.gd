extends RefCounted
const Loc := preload("res://scripts/localization.gd")


const BalanceLogScript := preload("res://scripts/balance_log.gd")
const DamageStats := preload("res://scripts/damage_stats.gd")
const PetCatalogScript := preload("res://scripts/pet_catalog.gd")
const StatsPanelScript := preload("res://scripts/stats_panel.gd")

const VERSION := 1
const MAX_WEAPONS := 8
const MAX_ITEMS := 24
const MAX_TAKEN := 6
const MAX_UTIL := 3
const NUM_MAX := 1.0e12
const SLOTS := ["q", "e", "r", "p", "f", "diger"]
const CC_KINDS := ["root", "slow", "fear", "freeze", "stun", "mad"]
const STAT_DEFS := [
	["ap", "Saldırı Gücü", "damage"], ["atk", "Saldırı Hızı", "fire_rate"], ["crit", "Kritik", "crit_chance"],
	["hp", "Azami Can", "max_health"], ["regen", "Can Yenilenmesi", "health_regen"], ["shield", "Mana Kalkanı", "shield_amount"],
	["prot", "Kalkan Soğurma", "shield_protection"], ["dodge", "Sıvışma", "dodge"], ["cdr", "Bekleme Azalması", "cooldown_reduction"],
	["ls", "Can Çalma", "lifesteal"], ["heal_pow", "İyileştirme Gücü", "heal_power"], ["pen", "Kalkan Delme", "shield_pen_percent"],
	["spd", "Hareket Hızı", "speed"], ["range", "Menzil", "range"], ["luck", "Şans", "luck"], ["exp", "Tecrübe Kazancı", "exp_gain"],
]

static var _last: Dictionary = {}


static func clear() -> void:
	_last = {}


static func build_local(player: Node) -> Dictionary:
	if BalanceLogScript._dealt.is_empty() and BalanceLogScript._taken.is_empty() and not _last.is_empty():
		return _last.duplicate(true)
	var dealt: Dictionary = BalanceLogScript.dealt_snapshot()
	var gain: Dictionary = BalanceLogScript.gain_snapshot()
	var prevented: Dictionary = BalanceLogScript.prevented_snapshot()
	var util: Dictionary = BalanceLogScript.util_snapshot()
	var out: Dictionary = {"v": VERSION, "char": int(GameManager.selected_char_id), "spirit": str(GameManager.selected_spiritual),
			"pet": PetCatalogScript.selected(), "kills": int(GameManager.run_kills)}
	out["dealt"] = float(player.get("match_damage_dealt")) if player != null and is_instance_valid(player) else DamageStats.total_damage(dealt)
	out["taken"] = float(player.get("match_damage_taken")) if player != null and is_instance_valid(player) else 0.0
	var heal := 0.0
	var shield := 0.0
	for s in gain:
		heal += float((gain[s] as Array)[0])
		shield += float((gain[s] as Array)[1])
	out["heal"] = heal
	out["shield"] = shield
	var prev := 0.0
	for s in prevented:
		prev += float(prevented[s])
	out["prevented"] = prev
	var hits := 0
	var crits := 0
	for s in dealt:
		hits += int((dealt[s] as Array)[1])
		crits += int((dealt[s] as Array)[2])
	out["hits"] = hits
	out["crits"] = crits
	var cc := 0.0
	for s in util:
		for k in CC_KINDS:
			cc += float((util[s] as Dictionary).get(k, 0.0))
	out["cc"] = int(cc)
	out["downs"] = BalanceLogScript._downs.size()
	var gold: int = int(BalanceLogScript._gold_kill[1])
	for k in BalanceLogScript._gold_assist:
		gold += int((BalanceLogScript._gold_assist[k] as Array)[1])
	out["gold"] = gold
	out["support"] = int(BalanceLogScript._sup_sent)
	var wl: Array = []
	for r: Dictionary in DamageStats.weapon_rows(dealt).slice(0, MAX_WEAPONS):
		wl.append([str(r["key"]), float(r["dmg"]), int(r["hits"]), int(r["crit"]), int(r.get("tier", 0))])
	out["weapons"] = wl
	var gw: Array = []
	for e in GameManager.owned_weapons:
		if e is Dictionary and gw.size() < MAX_WEAPONS:
			gw.append([str(e.get("key", "")), DamageStats.weapon_tier(str(e.get("key", "")))])
	out["gear_w"] = gw
	var sl: Array = []
	for slot: String in SLOTS:
		var t: Dictionary = DamageStats.slot_totals(slot, dealt, gain)
		var u: Dictionary = t.get("util", {})
		var ul: Array = []
		for m in DamageStats.UTIL_LABELS.keys():
			if float(u.get(m, 0.0)) > 0.0 and ul.size() < MAX_UTIL:
				ul.append([str(m), float(u[m])])
		if float(t["dmg"]) <= 0.0 and float(t["heal"]) <= 0.0 and float(t["shield"]) <= 0.0 and ul.is_empty():
			continue
		var crit_pct: float = 100.0 * float(t["crit"]) / float(maxi(int(t["hits"]), 1)) if int(t["hits"]) > 0 else 0.0
		sl.append([slot, float(t["dmg"]), float(t["heal"]), float(t["shield"]), crit_pct, ul])
	out["skills"] = sl
	var il: Array = []
	var idx: Dictionary = {}
	for e in GameManager.owned_items:
		var k: String = str((e as Dictionary).get("key", "")) if e is Dictionary else ""
		if k == "":
			continue
		if idx.has(k):
			(il[idx[k]] as Array)[1] = int((il[idx[k]] as Array)[1]) + 1
		elif il.size() < MAX_ITEMS:
			idx[k] = il.size()
			il.append([k, 1])
	out["items"] = il
	var pt: Dictionary = DamageStats.pet_totals(str(out["pet"]), dealt, gain, prevented)
	out["pet_t"] = [float(pt["dmg"]), float(pt["heal"]), float(pt["shield"]), float(pt["prevented"]), int(pt["drops"])]
	var fam: Dictionary = {}
	for key in BalanceLogScript._taken:
		var f: String = str(key).get_slice(":", 0)
		fam[f] = float(fam.get(f, 0.0)) + float(BalanceLogScript._taken[key])
	var tl: Array = []
	for f in fam:
		tl.append([f, float(fam[f])])
	tl.sort_custom(func(a, b) -> bool: return float(a[1]) > float(b[1]))
	out["taken_by"] = tl.slice(0, MAX_TAKEN)
	if float(out["taken"]) <= 0.0:
		for f in fam:
			out["taken"] = float(out["taken"]) + float(fam[f])
	out["stats"] = stat_lines(player)
	_last = out.duplicate(true)
	return out


static func stat_lines(p: Node) -> Array:
	if p == null or not is_instance_valid(p):
		return []
	var pct := func(v: float) -> String: return StatsPanelScript.format_percent(v)
	var t: Dictionary = {}
	t["ap"] = str(int(round(float(p.call("get_displayed_attack_power"))))) if p.has_method("get_displayed_attack_power") else "-"
	t["atk"] = "+%%%d" % int(round(float(p.call("get_attack_speed_bonus_percent")))) if p.has_method("get_attack_speed_bonus_percent") else "-"
	var w: Variant = p.call("get_primary_weapon") if p.has_method("get_primary_weapon") else null
	t["crit"] = ("%%%d (x%.2f)" % [int(float(w.get("crit_chance")) * 100.0), float(w.get("crit_damage"))]) if w != null and is_instance_valid(w) else "-"
	t["hp"] = str(int(round(float(p.get("max_health"))))) if "max_health" in p else "-"
	if "heal_regen_card_bonus" in p:
		var regen: float = float(p.get("heal_regen_card_bonus")) + (float(p.get("item_health_regen")) if "item_health_regen" in p else 0.0)
		t["regen"] = Loc.t("%s/5sn") % StatsPanelScript.format_luck(snappedf(regen, 0.1))
	t["shield"] = str(int(round(float(p.get("item_shield_max"))))) if "item_shield_max" in p else "-"
	t["prot"] = "%%%d" % int(round(float(p.get("shield_protection")) * 100.0)) if "shield_protection" in p else "-"
	t["dodge"] = "%%%d" % int(round(float(p.get("dodge_chance")) * 100.0)) if "dodge_chance" in p else "-"
	if p.has_method("get_cooldown_reduction"):
		t["cdr"] = pct.call(float(p.call("get_cooldown_reduction")))
	if p.has_method("get_total_lifesteal"):
		t["ls"] = pct.call(float(p.call("get_total_lifesteal")))
	if p.has_method("get_heal_shield_power"):
		t["heal_pow"] = "+%%%d" % int(round(float(p.call("get_heal_shield_power")) * 100.0))
	if "shield_pen_percent" in p:
		t["pen"] = "%%%d" % int(round(StatsPanelScript.effective_shield_pen(float(p.get("shield_pen_percent"))) * 100.0))
	t["spd"] = str(int(round(float(p.call("get_base_move_speed"))))) if p.has_method("get_base_move_speed") else "-"
	t["range"] = "+%%%d" % int(round(float(p.get("weapon_range_bonus")) * 100.0)) if "weapon_range_bonus" in p else "-"
	t["luck"] = StatsPanelScript.format_luck(float(p.get("luck"))) if "luck" in p else "-"
	t["exp"] = "%%%d" % int(round(GameManager.effective_exp_gain(float(p.get("exp_gain_percent"))) * 100.0)) if "exp_gain_percent" in p else "-"
	var out: Array = []
	for d: Array in STAT_DEFS:
		out.append([str(d[0]), str(t.get(d[0], "-"))])
	return out


static func sanitize(raw: Variant) -> Dictionary:
	if not (raw is Dictionary):
		return {}
	var d: Dictionary = raw
	var out: Dictionary = {"v": VERSION}
	out["char"] = clampi(_i(d.get("char")), -1, 999)
	out["spirit"] = _s(d.get("spirit"))
	out["pet"] = _s(d.get("pet"))
	for k in ["dealt", "taken", "heal", "shield", "prevented"]:
		out[k] = _n(d.get(k))
	for k in ["kills", "hits", "crits", "downs", "gold", "support", "cc"]:
		out[k] = int(_n(d.get(k)))
	var wl: Array = []
	for r: Array in _rows(d.get("weapons"), MAX_WEAPONS, 5):
		wl.append([_s(r[0]), _n(r[1]), int(_n(r[2])), int(_n(r[3])), clampi(_i(r[4]), 0, 9)])
	out["weapons"] = wl
	var gw: Array = []
	for r: Array in _rows(d.get("gear_w"), MAX_WEAPONS, 2):
		gw.append([_s(r[0]), clampi(_i(r[1]), 0, 99)])
	out["gear_w"] = gw
	var sl: Array = []
	for r: Array in _rows(d.get("skills"), SLOTS.size(), 6):
		if not SLOTS.has(str(r[0])):
			continue
		var ul: Array = []
		for u: Array in _rows(r[5], MAX_UTIL, 2):
			ul.append([_s(u[0]), _n(u[1])])
		sl.append([str(r[0]), _n(r[1]), _n(r[2]), _n(r[3]), clampf(_n(r[4]), 0.0, 100.0), ul])
	out["skills"] = sl
	var il: Array = []
	for r: Array in _rows(d.get("items"), MAX_ITEMS, 2):
		il.append([_s(r[0]), clampi(_i(r[1]), 1, 99)])
	out["items"] = il
	var pt: Variant = d.get("pet_t")
	out["pet_t"] = [_n(pt[0]), _n(pt[1]), _n(pt[2]), _n(pt[3]), int(_n(pt[4]))] if pt is Array and (pt as Array).size() >= 5 else [0.0, 0.0, 0.0, 0.0, 0]
	var tl: Array = []
	for r: Array in _rows(d.get("taken_by"), MAX_TAKEN, 2):
		tl.append([_s(r[0]), _n(r[1])])
	out["taken_by"] = tl
	var st: Array = []
	for r: Array in _rows(d.get("stats"), STAT_DEFS.size(), 2):
		st.append([_s(r[0]), _s(r[1])])
	out["stats"] = st
	return out


static func _rows(v: Variant, limit: int, min_len: int) -> Array:
	var out: Array = []
	if not (v is Array):
		return out
	for r in (v as Array):
		if out.size() >= limit:
			break
		if r is Array and (r as Array).size() >= min_len:
			out.append(r)
	return out


static func _n(v: Variant) -> float:
	if not (v is float or v is int):
		return 0.0
	var f: float = float(v)
	if is_nan(f) or is_inf(f):
		return 0.0
	return clampf(f, 0.0, NUM_MAX)


static func _i(v: Variant) -> int:
	return int(v) if (v is int or v is float) else 0


static func _s(v: Variant) -> String:
	return str(v).left(40) if (v is String or v is StringName) else ""


static func slot_display(rep: Dictionary, slot: String) -> Array:
	var def: Dictionary = Characters.get_def(int(rep.get("char", -1)))
	var sp: Dictionary = (load("res://scripts/spiritual_skills.gd") as GDScript).call("get_def", str(rep.get("spirit", "")))
	match slot:
		"q":
			return [str(def.get("skill_name", "Q")), str(def.get("skill_icon", ""))]
		"e":
			return [str(def.get("skill2_name", "E")), str(def.get("skill2_icon", ""))]
		"r":
			return [str(def.get("skill3_name", "R")), str(def.get("skill3_icon", ""))]
		"p":
			return [str(def.get("passive_name", "Pasif")), str(def.get("passive_icon", ""))]
		"f":
			return [str(sp.get("name", "Ruhani yok")), str(sp.get("icon", ""))]
	return ["Diğer: evcil, eşya, süregelen", ""]
