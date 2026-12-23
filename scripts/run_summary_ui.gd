extends RefCounted
const Loc := preload("res://scripts/localization.gd")


const TierDisplayScript: GDScript = preload("res://scripts/tier_display.gd")
const MetaProgressScript: GDScript = preload("res://scripts/meta_progress.gd")


@warning_ignore("integer_division")
static func format_time(seconds: float) -> String:
	var total: int = maxi(int(seconds), 0)
	var h: int = total / 3600
	var m: int = (total % 3600) / 60
	var s: int = total % 60
	if h > 0:
		return "%d:%02d:%02d" % [h, m, s]
	return "%02d:%02d" % [m, s]


static func record_value_text(key: String, summary: Dictionary) -> String:
	match key:
		"time", "victory_time":
			return format_time(float(summary.get("time", 0.0)))
		"tier":
			return Loc.t("Kademe %s") % TierDisplayScript.to_roman(int(summary.get("tier", 1)))
		"kills":
			return "%d" % int(summary.get("kills", 0))
		"layer":
			return Loc.t("Kat %d") % int(summary.get("layer", 0))
	return ""


static func mastery_text(gained: int) -> String:
	var mu: GDScript = load("res://scripts/meta_upgrades.gd") as GDScript
	var xp: int = int(MetaProgressScript.mastery_xp())
	var lv: int = int(mu.call("level_for_xp", xp))
	var up: int = lv - int(mu.call("level_for_xp", maxi(0, xp - gained)))
	var t: String = Loc.t("+%d Ustalık Puanı · Seviye %d") % [gained, lv]
	if up > 0 and bool(mu.get("path_mode")):
		var step: int = int(mu.get("PATH_GATE_STEP"))
		t += Loc.t(" (+%d seviye)") % up
		if lv / step > (lv - up) / step:
			t += Loc.t(" · Ruh Yolu'nda yeni sıra açıldı")
	elif up > 0:
		t += Loc.t(" (+%d seviye, Ruh Ağacı'nda puan seni bekliyor)") % up
	return t
