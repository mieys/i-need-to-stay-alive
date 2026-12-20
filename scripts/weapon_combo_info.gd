extends RefCounted

const Combos := preload("res://scripts/weapon_combos.gd")
const Texts := preload("res://scripts/weapon_combo_texts.gd")
const BalanceLogScript := preload("res://scripts/balance_log.gd")
const TYPE_NAMES := {"kalici": "Kalıcı", "etkilesim": "Etkileşim", "aralikli": "Aralıklı"}


static func own_damage(key: String, dealt: Dictionary = {}, util: Dictionary = {}) -> float:
	if dealt.is_empty():
		dealt = BalanceLogScript.dealt_snapshot()
	if util.is_empty():
		util = BalanceLogScript.util_snapshot()
	var r: Array = dealt.get("w:" + key, [0.0, 0, 0])
	var via: float = float((util.get("cw:" + key, {}) as Dictionary).get("dmg", 0.0))
	return maxf(0.0, float(r[0]) - via)


static func combo_damage(n: int, util: Dictionary = {}) -> float:
	if util.is_empty():
		util = BalanceLogScript.util_snapshot()
	var row: Dictionary = util.get("c:%d" % n, {})
	return float(row.get("hasar", 0.0)) + float(row.get("ek_hasar", 0.0)) + float(row.get("dot_hasar", 0.0))


static func combo_triggers(n: int, util: Dictionary = {}) -> float:
	if util.is_empty():
		util = BalanceLogScript.util_snapshot()
	return float((util.get("c:%d" % n, {}) as Dictionary).get("tetik", 0.0))


static func combo_keys(entries: Array) -> Array:
	return Combos.own_keys(entries)


static func combo_gain(n: int, gain: Dictionary = {}) -> Array:
	if gain.is_empty():
		gain = BalanceLogScript.gain_snapshot()
	var r: Array = gain.get("c:%d" % n, [0.0, 0.0])
	return [float(r[0]), float(r[1])]


static func pair_info(a: String, b: String) -> Dictionary:
	var r: Dictionary = Combos.row_for(a, b)
	if r.is_empty():
		return {}
	var n: int = int(r["n"])
	return {"n": n, "live": Combos.is_live(n), "type": str(r["type"]), "desc": Texts.desc(n)}


static func type_name(t: String) -> String:
	return str(TYPE_NAMES.get(t, ""))
