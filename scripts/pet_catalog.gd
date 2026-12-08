extends RefCounted


const Loc := preload("res://scripts/localization.gd")
const SIMPLE_KEYS := ["uzayli", "araknea", "cin", "paskalya", "balon", "damla"]
const KEYS := ["kopek", "papagan", "kelebek", "peri", "kirpi", "slime", "hayalet",
	"uzayli", "araknea", "cin", "paskalya", "balon", "damla", "ayi"]
const DEFAULT_KEY := "kopek"
const NAMES := {"kopek": "Köpek", "papagan": "Papağan", "kelebek": "Kelebek Ruhu", "peri": "Peri", "kirpi": "Kirpi", "slime": "Minik Cadı",
	"hayalet": "Hayalet", "uzayli": "Uzaylı", "araknea": "Araknea", "cin": "Cin", "paskalya": "Paskalya Tavşanı", "balon": "Balon",
	"damla": "Damla", "ayi": "Ayı"}
const STATS := {
	"uzayli": {"item_skill_shield_cost_reduction": 0.15},
	"araknea": {"crit_chance_bonus": 0.06},
	"cin": {"item_extra_gold_chance": 0.12},
	"paskalya": {"heal_shield_power": 0.12},
	"balon": {"pickup_range_percent": 0.5},
	"damla": {"item_health_regen": 4.0},
}
const STAT_LABELS := {
	"item_skill_shield_cost_reduction": ["yetenek kalkan bedeli", "neg_pct"], "crit_chance_bonus": ["kritik şansı", "pct"],
	"item_extra_gold_chance": ["fazladan altın şansı", "pct"], "heal_shield_power": ["iyileştirme ve kalkan gücü", "pct"],
	"pickup_range_percent": ["toplama mesafesi", "pct"], "item_health_regen": ["can yenilenmesi", "flat"],
}
const FLYING := ["cin", "balon"]
const VISUAL_SCALE := {"uzayli": 0.85}
const LUCK_BONUS := 10.0
const KELEBEK_ATTACK_SPEED := 0.10
const KELEBEK_CURRENT_HP_PERCENT := 0.08
const KELEBEK_BOSS_CURRENT_HP_PERCENT := 0.006
const KELEBEK_SHOT_INTERVAL := 0.2
const KELEBEK_BOSS_SHOT_INTERVAL := 1.0
const PERI_HEAL_INTERVAL := 6.0
const PERI_HEAL_RATIO := 0.10
const PERI_HEAL_MAX_HP_RATIO := 0.015
const KIRPI_REFLECT_RATIO := 0.12
const KIRPI_SHIELD_REDUCTION := 0.08
const SLIME_ULT_CDR := 0.15
const SLIME_BUFF_PERCENT := 0.15
const SLIME_BUFF_TIME := 8.0
const SLIME_COOLDOWN := 60.0
const HAYALET_DODGE := 0.05
const HAYALET_HP_THRESHOLD := 0.25
const HAYALET_COVER_TIME := 8.0
const HAYALET_COOLDOWN := 80.0
const AYI_HP_MULT := 4.0
const AYI_ARMOR := 0.5
const AYI_MAX_LOSS_PER_SEC := 0.04
const AYI_FEAR_HP := 0.2
const AYI_COOLDOWN := 30.0
const AYI_ROAR_RADIUS := 60.0
const AYI_ROAR_INTERVAL := 4.5
const AYI_TAUNT_TIME := 5.0
const AYI_CLAW_RATIO := 0.3
const AYI_CLAW_TARGETS := 3
const AYI_SLAM_RATIO := 0.4
const AYI_SLEEP_REGEN := 0.05
const DESCRIPTIONS := {
	"kopek": "Yakındaki yaratıklara saldırır. Statları senin statlarınla aynıdır.",
	"papagan": "Ağaçları gagalayıp yere eşya düşürür (yiyecek, kalkan, nadiren mıknatıs/parçacık). +10 şans verir.",
	"kelebek": "+%10 saldırı hızı. Silahlarının vurduğuna lazer atar (mevcut canının %8'i, boss ve elitlere %0,6).",
	"peri": "Canın eksikken 6 saniyede bir can basar (saldırı gücünün %10'u ya da azami canının %1,5'i, hangisi büyükse).",
	"kirpi": "Saldıran yaratıklar mana kalkanı gücünün %12'si kadar hasar alır. Mana kalkanın varken %8 az hasar alırsın.",
	"slime": "Ulti bekleme süren %15 azalır (bekleme süresi azaltma sınırından ayrı hesaplanır). Ultini kullanınca büyü yapar: 8 sn canın, hasarın, boyun ve menzilin %15 artar. (60 sn bekleme)",
	"hayalet": "+%5 sıvışma. Canın %25'in altına düşünce üstünü kaplar: 8 sn görünmez ve dokunulmaz olursun. (80 sn bekleme)",
	"uzayli": "Yeteneklerin %15 daha az mana kalkanı harcar.",
	"araknea": "+%6 kritik vuruş şansı.",
	"cin": "Öldürdüğün yaratıklardan %12 ihtimalle fazladan altın düşer.",
	"paskalya": "Sağladığın tüm can ve kalkan %12 büyür.",
	"balon": "Altın, XP ve eşyaları %50 daha uzaktan toplarsın.",
	"damla": "+4 can yenilenmesi.",
	"ayi": "Dayanıklı tank: canı seninkinin 4 katıdır. Pençe atar, yere çakar ve kükreyip yakınındaki yaratıkları kendine çeker (bosslar hariç). Canı azalınca bir çalıya saklanıp kaybolur, 30 sn sonra dolu canla döner.",
}
const FRAMES := {
	"kopek": ["res://assets/pets/dog/dog_frames.tres", &"idle_down"],
	"papagan": ["res://assets/characters/korsan_parrot/parrot_frames.tres", &"perch"],
	"kelebek": ["res://assets/pets/kelebek_ruhu/kelebek_frames.tres", &"fly_down"],
	"peri": ["res://assets/pets/peri/peri_frames.tres", &"fly_down"],
	"kirpi": ["res://assets/pets/kirpi/kirpi_frames.tres", &"acik_down"],
	"slime": ["res://assets/pets/slime/slime_frames.tres", &"idle_down"],
	"hayalet": ["res://assets/pets/hayalet/hayalet_frames.tres", &"idle"],
	"uzayli": ["res://assets/pets/uzayli/uzayli_frames.tres", &"idle_down"],
	"araknea": ["res://assets/pets/araknea/araknea_frames.tres", &"idle_down"],
	"cin": ["res://assets/pets/cin/cin_frames.tres", &"idle_down"],
	"paskalya": ["res://assets/pets/paskalya/paskalya_frames.tres", &"idle_down"],
	"balon": ["res://assets/pets/balon/balon_frames.tres", &"idle_down"],
	"damla": ["res://assets/pets/damla/damla_frames.tres", &"idle_down"],
	"ayi": ["res://assets/pets/ayi/ayi_frames.tres", &"otur"],
}

static var _icon_cache: Dictionary = {}


static func is_valid(key: String) -> bool:
	return KEYS.has(key)


static func is_simple(key: String) -> bool:
	return SIMPLE_KEYS.has(key)


static func is_flying(key: String) -> bool:
	return FLYING.has(key)


static func visual_scale(key: String) -> float:
	return float(VISUAL_SCALE.get(key, 1.0))


static func stats(key: String) -> Dictionary:
	return STATS.get(key, {})


static func frames(key: String) -> SpriteFrames:
	var spec: Array = FRAMES.get(key, [])
	if spec.is_empty() or not ResourceLoader.exists(str(spec[0])):
		return null
	return load(str(spec[0])) as SpriteFrames


static func stat_lines(key: String) -> Array:
	var out: Array = []
	var st: Dictionary = stats(key)
	for prop: String in st:
		var spec: Array = STAT_LABELS.get(prop, [prop, "flat"])
		var v: float = float(st[prop])
		var amount: String
		match str(spec[1]):
			"pct":
				amount = Loc.pct("+%%%d" % int(round(v * 100.0)))
			"neg_pct":
				amount = Loc.pct("-%%%d" % int(round(v * 100.0)))
			_:
				amount = ("+%d" % int(round(v))) if is_equal_approx(v, round(v)) else ("+" + String.num(v, 1))
		out.append([amount, str(spec[0])])
	return out


static func selected() -> String:
	var k: String = str(GameManager.selected_pet)
	return k if is_valid(k) else DEFAULT_KEY


static func display_name(key: String) -> String:
	return str(NAMES.get(key, key.capitalize()))


static func description(key: String) -> String:
	return str(DESCRIPTIONS.get(key, ""))


static func icon(key: String) -> Texture2D:
	if _icon_cache.has(key):
		return _icon_cache[key]
	var spec: Array = FRAMES.get(key, [])
	if spec.is_empty() or not ResourceLoader.exists(str(spec[0])):
		return null
	var frames: SpriteFrames = load(str(spec[0])) as SpriteFrames
	if frames == null or not frames.has_animation(spec[1]) or frames.get_frame_count(spec[1]) == 0:
		return null
	var tex: Texture2D = frames.get_frame_texture(spec[1], 0)
	var result: Texture2D = tex
	var img: Image = tex.get_image() if tex else null
	if img != null:
		var used: Rect2i = img.get_used_rect()
		if used.size.x > 0 and used.size.y > 0 and tex is AtlasTexture:
			var at := AtlasTexture.new()
			at.atlas = (tex as AtlasTexture).atlas
			var base: Rect2 = (tex as AtlasTexture).region
			at.region = Rect2(base.position + Vector2(used.position), Vector2(used.size))
			result = at
	_icon_cache[key] = result
	return result
