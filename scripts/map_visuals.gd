extends RefCounted
## Haritanın profil tabanlı renk / zemin ayarı (MapColorGrade) TEK yerden: oyun (main.gd) ve karakter seçimi önizlemesinin antrenman
## alanı (character_showcase.gd) aynı profil değerleriyle aynı çağrıyı yapar -> ada değişince önizleme de kendiliğinden aynı görünür.
## Profil sözlüğü MapProfiles.get_profile(id) / current() biçiminde.

const MapColorGradeScript := preload("res://scripts/map_color_grade.gd")


static func color_grade(harita: Node, profile: Dictionary, hide_strays: bool) -> void:
	MapColorGradeScript.attach(harita, true, hide_strays, int(profile.get("cimen_stil", 0)), int(profile.get("toprak_stil", 0)),
		float(profile.get("yesil_uyum", 0.0)), profile.get("su_ayar", MapColorGradeScript.WATER_TINT_OFF))
