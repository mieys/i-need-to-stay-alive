extends Node

## Shaman totem yetenekleri - SIFIRDAN pixel tasarım doğrulaması (2026-09-21, kullanıcı isteği: "shamanın skil totemlerinin efektlerini,
## ikonlarını ve seslerini sıfırdan tasarla, pixel tarzda 48x48"): totem sprite'ları, cast/dikilme/sönme/rün efektleri, ikonlar, sesler.
## (Eski AŞAMA 2 hali: sprite sheet'li efektler - artık prosedürel 1 texel efektler, bkz. fx_shaman_cast.gd / fx_totem_puff.gd.)
##
## Kullanıcı istekleri:
##   "Shaman adlı karakterin skill efektlerini skil uygun şekilde tasarla"
##   "pixel sanatında yapıyorsun dimi efektleri, oyunum pixel çünkü?"
##
## Dönüştürülenler: eskiden tüm totem 0.25 ölçeğinden 1.0'a YUMUŞAK bir
## tween'le (TRANS_BACK) büyütülüyordu + toprak tozu ondalıklı ölçekli
## CPUParticles2D idi. Artık: piksel adımlı yükselme + piksel-art toz
## sprite'ları + yetenek renginde rün parlaması.

const PLANT_SCENE := "res://scenes/fx_totem_plant_dust.tscn"
const COLLAPSE_SCENE := "res://scenes/fx_totem_collapse_dust.tscn"
const RUNE_SCENE := "res://scenes/fx_totem_rune_flash.tscn"
## Ağ yayını yalnızca sahne YOLUNU taşıdığı için yetenek türü SAHNEYE gömülü `kind` olmalı (CLAUDE.md hata sınıfı).
const CAST_SCENES := {
	"res://scenes/fx_shaman_cast_shield.tscn": "shield",
	"res://scenes/fx_shaman_cast_attack.tscn": "attack",
}
const PUFF_SCENES := {
	"res://scenes/fx_totem_plant_dust.tscn": "plant",
	"res://scenes/fx_totem_collapse_dust.tscn": "collapse",
	"res://scenes/fx_totem_rune_flash.tscn": "rune",
}
const TOTEM_SCENES := [
	"res://scenes/totem_shield.tscn",
	"res://scenes/totem_attack.tscn",
]
const SKILL_ICONS := [
	"res://assets/skills/shaman_kalkan_totemi_icon.png",
	"res://assets/skills/shaman_saldiri_totemi_icon.png",
]
const SFX_PATH := "res://scripts/shaman_sfx.gd"
const SMOOTH_DRAW_SCRIPTS := [
	"res://scripts/fx_shaman_cast.gd", "res://scripts/fx_totem_puff.gd", "res://scripts/fx_totem_fire_bolt.gd",
	"res://scripts/totem_link_ribbon.gd", "res://scripts/totem_base.gd", "res://scripts/totem_attack.gd", "res://scripts/totem_rune_stone.gd",
]
const TOTEM_BASE_PATH := "res://scripts/totem_base.gd"
const PLAYER_PATH := "res://scripts/player.gd"


func _read(path: String) -> String:
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ""
	return f.get_as_text()


## Yorumları soyar - "şu kod YOK olmalı" tipi kontroller kodun kendisini
## görmeli, o kodu AÇIKLAYAN yorumları değil (yoksa bir düzeltmeyi anlatan
## yorum, düzeltmenin kendisiyle karıştırılır).
func _strip_comments(src: String) -> String:
	var out: PackedStringArray = PackedStringArray()
	for line: String in src.split("\n"):
		if line.strip_edges().begins_with("#"):
			continue
		var idx: int = line.find("#")
		out.append(line.substr(0, idx) if idx != -1 else line)
	return "\n".join(out)


func _assert_procedural_fx_scene(path: String, expected_kind: String) -> Node2D:
	var packed: PackedScene = load(path)
	assert(packed != null, "%s yüklenebilmeli" % path)
	var inst: Node = packed.instantiate()
	assert(inst is Node2D, "%s kökü Node2D olmalı" % path)
	assert(inst.get_script() != null, "%s script taşımalı" % path)
	assert(String(inst.get("kind")) == expected_kind,
		"%s türü sahneye gömülü olmalı (bulunan %s, beklenen %s)" % [path, inst.get("kind"), expected_kind])
	return inst as Node2D


func test_cast_scenes_carry_their_kind() -> void:
	for path: String in CAST_SCENES.keys():
		_assert_procedural_fx_scene(path, CAST_SCENES[path]).free()


func test_plant_collapse_and_rune_puffs_carry_their_kind() -> void:
	for path: String in PUFF_SCENES.keys():
		var fx: Node2D = _assert_procedural_fx_scene(path, PUFF_SCENES[path])
		assert(fx.has_method("setup_tint"), "%s setup_tint taşımalı (rün rengi için)" % path)
		fx.free()


## Totem sahneleri (madde 557'den beri RÜN TAŞI, ayrıntı tests/test_shaman_rune_stone.gd): 32x32 taş, Shaman pikselinin %70'i (0.632;
## "neredeyse Shaman kadar büyük, %30 küçült"), NEAREST, TotemSprite adıyla (TotemBase bulur).
func test_totem_scenes_use_48px_pixel_sprites() -> void:
	for path: String in TOTEM_SCENES:
		var inst: Node = (load(path) as PackedScene).instantiate()
		var spr: Sprite2D = inst.get_node_or_null("TotemSprite") as Sprite2D
		assert(spr != null, "%s 'TotemSprite' (rün taşı Sprite2D) taşımalı" % path)
		assert(spr.texture_filter == CanvasItem.TEXTURE_FILTER_NEAREST, "%s NEAREST olmalı" % path)
		assert(is_equal_approx(spr.scale.x, 0.632), "%s Shaman pikselinin %%70'i (0.632) olmalı" % path)
		assert(spr.texture.get_width() == 32 and spr.texture.get_height() == 32, "%s taşı 32x32 olmalı - bkz. tools/gen_shaman_rune_stones.py (bulunan %s)" % [path, spr.texture.get_size()])
		inst.free()


## İkonlar 48x48 sanat pikseli ızgarasında çizilip x3 (144x144) dosyaya yazılıyor - projedeki tüm yetenek ikonlarının standardı
## (assets/skills altında 38 ikon 144x144; 2026-10-03 test güncellemesi, eskiden dosya da 48x48'di).
func test_skill_icons_are_48px() -> void:
	for path: String in SKILL_ICONS:
		var tex: Texture2D = load(path)
		assert(tex != null, "%s yüklenebilmeli" % path)
		assert(tex.get_width() == 144 and tex.get_height() == 144, "%s 144x144 (48 sanat pikseli x3) olmalı (bulunan %s)" % [path, tex.get_size()])


func test_shaman_sounds_exist() -> void:
	var sfx: Object = load(SFX_PATH)
	assert(sfx != null, "shaman_sfx.gd yüklenebilmeli")
	var paths: Array = sfx.PLANT.values() + [sfx.EXPIRE, sfx.SHIELD_PULSE, sfx.BOLT_SHOT, sfx.BOLT_HIT, sfx.AREA_PULSE]
	for path: String in paths:
		assert(path.begins_with(sfx.DIR), "%s Shaman ses klasöründe olmalı" % path)
		if ResourceLoader.exists(path):
			assert(load(path) is AudioStream, "%s ses dosyası yüklenebilmeli" % path)


## Sıfırdan pixel tasarım: düzgün daire/yay/çizgi çizimleri (yumuşak vektör) Shaman efekt kodunda KALMAMALI.
func test_shaman_fx_code_has_no_smooth_vector_drawing() -> void:
	for path: String in SMOOTH_DRAW_SCRIPTS:
		var src: String = _strip_comments(_read(path))
		assert(not src.is_empty(), "%s okunabilmeli" % path)
		for banned in ["draw_circle(", "draw_arc(", "draw_polyline(", "draw_line(", "draw_colored_polygon(", "CPUParticles2D"]:
			assert(not src.contains(banned), "%s içinde yumuşak çizim (%s) OLMAMALI - pixel tarzı" % [path, banned])


## DÖNÜŞÜM: yumuşak ölçek tween'i ve ondalıklı-ölçekli partikül GİTMELİ;
## yerine piksel adımlı yükselme + sprite tabanlı toz gelmeli.
func test_totem_base_no_longer_uses_smooth_scaling() -> void:
	var src: String = _strip_comments(_read(TOTEM_BASE_PATH))
	assert(not src.is_empty(), "totem_base.gd okunabilmeli")
	assert(not src.contains("TRANS_BACK"),
		"yumuşak ölçek tween'i (TRANS_BACK) kaldırılmış olmalı - piksel sprite'ı yamuk gösteriyordu")
	assert(src.contains("roundf"),
		"yükselme tam piksele sabitlenmeli (roundf) - pixel-art netliği için")
	assert(src.contains("func _spawn_dust_child("), "dikilme tozu (çocuk) fonksiyonu olmalı")
	assert(src.contains("func _spawn_dust_sibling("), "sönme tozu (kardeş) fonksiyonu olmalı")
	assert(src.contains("func _spawn_rune_flash("), "yetenek renginde rün parlaması olmalı")
	assert(src.contains("preload(\"res://scenes/fx_totem_plant_dust.tscn\")"), "dikilme tozu sahnesi bağlı olmalı")
	assert(src.contains("preload(\"res://scenes/fx_totem_collapse_dust.tscn\")"), "sönme tozu sahnesi bağlı olmalı")
	assert(src.contains("preload(\"res://scenes/fx_totem_rune_flash.tscn\")"), "rün parlaması sahnesi bağlı olmalı")


## GÖRÜNMEZLİK REGRESYONU KORUMASI: bu projede z_index = -1 daha önce
## totemi/partikülü zemin katmanlarının ALTINA atıp tamamen görünmez
## yapmıştı (bkz. totem_base.gd dosya başı notu). Bir daha girmemeli.
func test_totem_base_has_no_negative_z_index() -> void:
	var src: String = _strip_comments(_read(TOTEM_BASE_PATH))
	assert(not src.contains("z_index = -1"),
		"totem_base.gd'de z_index = -1 OLMAMALI - zemin katmanlarının altına düşürüp görünmez yapıyor")


## Sönme efekti totemle birlikte YOK OLMAMALI: totem queue_free edilirken
## efekti çocuk olarak bırakmak onu da siliyordu (pratikte hiç görünmüyordu).
func test_expire_spawns_dust_as_sibling() -> void:
	var src: String = _strip_comments(_read(TOTEM_BASE_PATH))
	var idx: int = src.find("func _on_expire()")
	assert(idx != -1, "_on_expire bulunmalı")
	var end: int = src.find("func _process(", idx)
	if end == -1:
		end = src.length()
	var body: String = src.substr(idx, end - idx)
	assert(body.contains("_spawn_dust_sibling(CollapseDustScene)"),
		"sönme tozu KARDEŞ olarak eklenmeli (çocuk olursa totemle birlikte silinir)")


## Kullanıcı isteği (2026-11-11): "shaman Q ve E yeteneğini kullandığında kendi üzerinde bir efekt çıkıyor, çıkmasın" - Q/E'de
## karakterin üstünde cast parlaması (fx_shaman_cast_*) OYNAMAMALI (ne yerelde ne ağ yayınıyla); totemin kendi efektleri duruyor.
func test_shaman_q_e_play_no_cast_fx_on_caster() -> void:
	var src: String = _strip_comments(_read(PLAYER_PATH))
	assert(not src.contains("ShamanCastShieldScene"), "kalkan cast parlaması karakterin üstünde oynamamalı")
	assert(not src.contains("ShamanCastAttackScene"), "saldırı cast parlaması karakterin üstünde oynamamalı")
	assert(not src.contains("fx_shaman_cast"), "player.gd fx_shaman_cast sahnelerine bağlanmamalı")
	assert(src.contains("_spawn_shaman_totem(TotemShieldScene"), "Kalkan Totemi hâlâ dikilmeli")
	assert(src.contains("_spawn_shaman_totem(TotemAttackScene"), "Saldırı Totemi hâlâ dikilmeli")
	## Eski jenerik patlama artık Shaman yeteneklerinde KULLANILMAMALI.
	src = _read(PLAYER_PATH)
	assert(not src.contains("_spawn_burst(Color(0.35, 0.65, 1.0))"), "eski jenerik kalkan patlaması kaldırılmalı")
	assert(not src.contains("_spawn_burst(Color(1.0, 0.55, 0.25))"), "eski jenerik saldırı patlaması kaldırılmalı")
	assert(not src.contains("_spawn_burst(Color(0.65, 0.35, 0.85))"), "eski jenerik alan patlaması kaldırılmalı")


## Kullanıcı isteği (2026-09-29): "E ve R nin etkileri artık birleştiriliyor ... yavaşlatma etkisi kaldırılıyor. E ve R artık
## yeni Q yeteneği oluyor. Q yeteneği artık E yeteneği olacak. R yeteneğini sonra yazacağım."
func test_shaman_kit_after_merge() -> void:
	var def: Dictionary = Characters.DEFS[12]
	assert(int(def.get("skill", 0)) == 27, "Shaman Q = Saldırı Totemi (27) olmalı")
	assert(int(def.get("skill2", 0)) == 26, "Shaman E = Kalkan Totemi (26) olmalı")
	assert(int(def.get("skill3", 0)) == 49, "Shaman R = Elemental Golem (49) - 2026-09-30, bkz. test_shaman_golem.gd")
	var src: String = _strip_comments(_read(PLAYER_PATH))
	assert(src.contains("27: _skill_shaman_attack_totem()"), "Q match bloğunda Saldırı Totemi olmalı")
	assert(src.contains("26: _skill_shaman_shield_totem()"), "E match bloğunda Kalkan Totemi olmalı")
	assert(not src.contains("_skill_shaman_area_totem"), "eski Alan Totemi dispatch'i kalmamalı")
	assert(src.contains("skill2_id == 26 or"), "Kalkan Totemi E'de de kalkan harcamamalı")
	assert(not ResourceLoader.exists("res://scenes/totem_area.tscn"), "eski Alan Totemi sahnesi silinmiş olmalı")


## Alan hasarı kodu tek yerde (totem_base.gd "ALAN HASARI"); 2026-10-21'den beri YALNIZ Kalkan Totemi açar (Saldırı Totemi'nden bug olarak kaldırıldı).
func test_only_shield_totem_has_area_damage_without_slow() -> void:
	var base_src: String = _strip_comments(_read(TOTEM_BASE_PATH))
	assert(base_src.contains("AREA_DAMAGE_ATTACK_POWER_RATIO := 0.20"), "alan hasarı (saldırı gücünün %20'si/sn) totem tabanında olmalı")
	assert(base_src.contains("func _process_area_damage("), "alan hasar tiki olmalı")
	for path in ["res://scripts/totem_attack.gd", "res://scripts/totem_shield.gd"]:
		var src: String = _strip_comments(_read(path))
		assert(src.contains("area_damage_enabled = true") == path.ends_with("totem_shield.gd"), "%s: alan hasarı sadece Kalkan Totemi'nde açık olmalı" % path)
		assert(not src.contains("func _process_area_damage("), "%s: kopya kod yok" % path)
		## Temel yavaşlatma yok; yalnızca Kalkan Totemi'nin "Yapışkan Zemin" evrimi (shaman_e3, 2026-10-04) yavaşlatabilir.
		assert(not src.contains("apply_slow") or (path.ends_with("totem_shield.gd") and src.contains('"shaman_e3"')), "%s: yavaşlatma yok (evrim hariç)" % path)
	assert(not base_src.contains("apply_slow"), "alan YAVAŞLATMAMALI")
	var inst: Node = (load("res://scenes/totem_attack.tscn") as PackedScene).instantiate()
	assert(float(inst.get("totem_radius")) == 260.0, "ateş menzili 260 kalmalı")
	inst.free()
