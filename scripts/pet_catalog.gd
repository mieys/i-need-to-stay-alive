extends RefCounted


const Loc := preload("res://scripts/localization.gd")
const SIMPLE_KEYS := ["uzayli", "araknea", "cin", "paskalya", "balon", "damla", "fok", "kaplumbaga", "ari", "baykus", "penguen"]
const KEYS := ["kopek", "kelebek", "peri", "slime", "hayalet",
	"uzayli", "araknea", "cin", "paskalya", "balon", "damla", "fok", "kaplumbaga", "ari", "baykus", "penguen", "ayi", "dovuscu"]
const DEFAULT_KEY := "kopek"
const SHELVED := ["uzayli"]
const NAMES := {"kopek": "Köpek", "kelebek": "Savaş Kuşu", "peri": "Metanet Kuşu", "slime": "Minik Cadı",
	"hayalet": "Hayalet", "uzayli": "Uzaylı", "araknea": "Araknea", "cin": "Cin", "paskalya": "Paskalya Tavşanı", "balon": "Balon",
	"damla": "Damla", "fok": "Fok", "kaplumbaga": "Kaplumbağa", "ari": "Arı", "penguen": "Yavru Penguen", "baykus": "Baykuş", "ayi": "Ayı", "dovuscu": "Dövüşçü Kedi"}
const STATS := {
	"uzayli": {"item_skill_shield_cost_reduction": 0.15},
	"araknea": {"crit_chance_bonus": 0.06},
	"cin": {"luck": 10.0},
	"paskalya": {"consumable_bonus": 0.2},
	"balon": {"pickup_range_percent": 0.5},
	"damla": {"item_health_regen": 4.0},
	"fok": {"all_damage_percent": 0.05},
	"kaplumbaga": {"shielded_damage_reduction": 0.08},
	"ari": {"all_damage_percent": 0.05},
	"penguen": {"item_shield_regen_percent": 0.15},
	"baykus": {"crit_chance_bonus": 0.10},
}
const STAT_LABELS := {
	"item_skill_shield_cost_reduction": ["yetenek kalkan bedeli", "neg_pct"], "crit_chance_bonus": ["kritik şansı", "pct"],
	"item_extra_gold_chance": ["fazladan altın şansı", "pct"], "heal_shield_power": ["iyileştirme ve kalkan gücü", "pct"],
	"pickup_range_percent": ["toplama mesafesi", "pct"], "item_health_regen": ["can yenilenmesi", "flat"],
	"luck": ["şans", "flat"], "consumable_bonus": ["yiyecek ve iksir etkisi", "pct"],
	"all_damage_percent": ["hasar", "pct"], "item_shield_regen_percent": ["mana kalkanı yenilenmesi", "pct"], "shielded_damage_reduction": ["kalkan varken alınan hasar", "neg_pct"],
}
const FLYING := ["cin", "balon", "ari"]
const VISUAL_SCALE := {"uzayli": 0.85, "kelebek": 0.7, "peri": 0.7}
const KELEBEK_ATTACK_SPEED := 0.10
const KELEBEK_CURRENT_HP_PERCENT := 0.08
const KELEBEK_BOSS_CURRENT_HP_PERCENT := 0.006
const KELEBEK_SHOT_INTERVAL := 0.2
const KELEBEK_BOSS_SHOT_INTERVAL := 1.0
const PERI_HEAL_INTERVAL := 6.0
const PERI_HEAL_RATIO := 0.10
const PERI_HEAL_MAX_HP_RATIO := 0.015
const SLIME_ULT_CDR := 0.15
const SLIME_BUFF_PERCENT := 0.15
const SLIME_BUFF_TIME := 10.0
const SLIME_COOLDOWN := 45.0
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
const DOVUSCU_HIT_RATIO := 0.15
const DOVUSCU_LEASH := 120.0
const ARAKNEA_SEEK_RADIUS := 150.0
const ARAKNEA_LEASH := 260.0
const ARAKNEA_BITE_INTERVAL := 0.25
const ARAKNEA_BITE_RATIO := 0.2
const ARAKNEA_MAXHP_PER_SEC := 0.03
const ARAKNEA_BOSS_MAXHP_PER_SEC := 0.002
const ARAKNEA_POOP_TIME := 3.0
const ARAKNEA_REST := 1.0
const CIN_CHEST_INTERVAL := 300.0
const CIN_FIRST_CHEST := 240.0
const BALON_WORRY_AT := 0.7
const BALON_SCARED_AT := 0.5
const BALON_POP_AT := 0.3
const BALON_POP_RADIUS := 110.0
const BALON_POP_PUSH := 90.0
const BALON_POP_STUN := 1.5
const BALON_COOLDOWN := 45.0
const DAMLA_SPLASH_EVERY := 8.0
const DAMLA_RADIUS := 160.0
const DAMLA_SLOW := 0.3
const DAMLA_SLOW_TIME := 6.0
const FOK_WAVE_EVERY := 15.0
const FOK_WAVE_RATIO := 0.6
const FOK_WAVE_PUSH := 46.0
const FOK_CROWD := 3
const KAPLUMBAGA_SHIELD_RATIO := 0.10
const KAPLUMBAGA_COOLDOWN := 30.0
const PENGUEN_SLIDE_EVERY := 10.0
const PENGUEN_SLIDE_RATIO := 0.4
const PENGUEN_FREEZE_TIME := 2.5
const PENGUEN_CROWD := 3
const ARI_HONEY_EVERY := 30.0
const ARI_HONEY_TIME := 8.0
const ARI_HONEY_PERCENT := 0.08
const BAYKUS_EVERY := 12.0
const BAYKUS_MARK_TIME := 10.0
const BAYKUS_CRIT_DAMAGE := 0.30
const BAYKUS_RANGE := 230.0
const PASKALYA_FORAGE_EVERY := 45.0
const PASKALYA_FIRST_FORAGE := 25.0
const PASKALYA_DIG_TIME := 3.0
const PASKALYA_BASKET_MAX := 3
const PASKALYA_HP_TRIGGER := 0.4
const PASKALYA_MANA_TRIGGER := 0.25
const PASKALYA_GIVE_GAP := 4.0
const PASKALYA_BUFF_SPEED := 25.0
const PASKALYA_BUFF_TIME := 6.0
const PASKALYA_LOOT := {"food1": 45.0, "food2": 15.0, "potion": 28.0, "buff": 12.0}
const DESCRIPTIONS := {
	"kopek": "Yakındaki yaratıklara saldırır. Statları senin statlarınla aynıdır.",
	"kelebek": "+%10 silah hızı. Silahlarının vurduğuna lazer atar (mevcut canının %8'i, boss ve elitlere %0,6).",
	"peri": "Canın eksikken 6 saniyede bir can basar (gücünün %10'u ya da azami canının %1,5'i, hangisi büyükse).",
	"slime": "Ulti bekleme süren %15 azalır (bekleme süresi azaltma sınırından ayrı hesaplanır). Ultini kullanınca büyü yapar: 10 sn canın, hasarın, boyun ve menzilin %15 artar. (45 sn bekleme)",
	"hayalet": "+%5 sıvışma. Canın %25'in altına düşünce üstünü kaplar: 8 sn görünmez ve dokunulmaz olursun. (80 sn bekleme)",
	"uzayli": "Yeteneklerin %15 daha az mana kalkanı harcar.",
	"araknea": "+%6 kritik vuruş şansı. Yakındaki bir yaratığın üstüne tırmanıp onu hareketsiz bırakır ve kafasından başlayarak yer, ölene kadar bırakmaz (çeyrek saniyede bir gücünün %20'si + azami canının %0,75'i; bosslarda azami canın yalnız %0,05'i ve boss hareketsiz kalmaz). Yediğini arkasında kaka olarak bırakır.",
	"cin": "+10 şans. 5 dakikada bir yalnız sana bir sandık getirir (ilki 4. dakikada); sandık paylaşılmaz, dükkan sırasında açılır.",
	"paskalya": "Yiyecek ve iksirlerden %20 daha çok etki alırsın. Çevredeki ağaç ve otlardan arada bir elma, et, mana iksiri ya da hız otu toplayıp sepetinde biriktirir (en çok 3). Canın %40'ın ya da manan %25'in altına düşünce koşup sana verir.",
	"balon": "Altın, XP ve eşyaları %50 daha uzaktan toplarsın. Canın azaldıkça korkar; %30'un altına düşünce korkudan patlar: çevrendeki yaratıkları savurur ve 1,5 sn sersemletir (bosslar hariç). 45 sn sonra yeniden şişer.",
	"damla": "+4 can yenilenmesi. 8 saniyede bir çevrendeki tüm yaratıklara su sıçratıp ıslatır: 6 saniye %30 yavaşlarlar (bosslar hariç).",
	"fok": "+%5 hasar. 15 saniyede bir kalabalığa doğru koca bir dalga yollar: dalga geçtiği yerdeki yaratıkları geri iter ve gücünün %60'ı kadar hasar verir (bosslar itilmez, yalnız hasar alır).",
	"kaplumbaga": "Kalkanın varken aldığın hasar %8 azalır. Kalkanın kırılınca seni kabuk gibi saran yeni bir kalkan açar: kalkanının %10'u anında geri gelir. (30 sn bekleme)",
	"ari": "+%5 hasar. 30 saniyede bir sana bal verir: 8 saniye boyunca bütün statların %8 artar (can, güç, silah hızı, kritik, kalkan, kalkan delme, sıvışma, hareket hızı ve diğerleri).",
	"baykus": "+%10 kritik vuruş şansı. 12 saniyede bir çevrendeki en güçlü yaratığı işaretler: 10 saniye boyunca o yaratığa vurulan kritikler +%30 kritik hasar verir (takım arkadaşlarınınki de).",
	"penguen": "+%15 mana kalkanı yenilenmesi. 10 saniyede bir kalabalığın içinden karnının üstünde kayar: değdiği yaratıklara gücünün %40'ı kadar hasar verir ve onları 2,5 saniye dondurur (bosslar donmaz, yalnız hasar alır).",
	"ayi": "Dayanıklı tank: canı seninkinin 4 katıdır. Pençe atar, yere çakar ve kükreyip yakınındaki yaratıkları kendine çeker (bosslar hariç). Canı azalınca bir çalıya saklanıp kaybolur, 30 sn sonra dolu canla döner.",
	"dovuscu": "Çevrendeki yaratıklara sıçrayıp hızlı yumruk ve tekmeler atar, hep yandan vurur (vuruş başına gücünün %15'i). Bir yeteneğin yaratığa isabet edince ona atlar: uçan tekme ve kombo, toplam gücünün %123'ü (her yetenek için 1 kez).",
}
const FRAMES := {
	"kopek": ["res://assets/pets/dog/dog_frames.tres", &"idle_down"],
	"kelebek": ["res://assets/pets/savas_kusu/savas_kusu_frames.tres", &"perch_side"],
	"peri": ["res://assets/pets/metanet_kusu/metanet_kusu_frames.tres", &"perch_side"],
	"slime": ["res://assets/pets/slime/slime_frames.tres", &"idle_down"],
	"hayalet": ["res://assets/pets/hayalet/hayalet_frames.tres", &"idle"],
	"uzayli": ["res://assets/pets/uzayli/uzayli_frames.tres", &"idle_down"],
	"araknea": ["res://assets/pets/araknea/araknea_frames.tres", &"idle_down"],
	"cin": ["res://assets/pets/cin/cin_frames.tres", &"idle_down"],
	"paskalya": ["res://assets/pets/paskalya/paskalya_frames.tres", &"idle_down"],
	"balon": ["res://assets/pets/balon/balon_frames.tres", &"idle_down"],
	"damla": ["res://assets/pets/damla/damla_frames.tres", &"idle_down"],
	"fok": ["res://assets/pets/fok/fok_frames.tres", &"idle_down"],
	"kaplumbaga": ["res://assets/pets/kaplumbaga/kaplumbaga_frames.tres", &"idle_down"],
	"ari": ["res://assets/pets/ari/ari_frames.tres", &"idle_down"],
	"baykus": ["res://assets/pets/baykus/baykus_frames.tres", &"idle_down"],
	"penguen": ["res://assets/pets/penguen/penguen_frames.tres", &"idle_down"],
	"ayi": ["res://assets/pets/ayi/ayi_frames.tres", &"otur"],
	"dovuscu": ["res://assets/pets/dovuscu/dovuscu_frames.tres", &"idle"],
}

static var _icon_cache: Dictionary = {}


static func is_valid(key: String) -> bool:
	return KEYS.has(key)


## Oyuncunun seçebileceği evcil mi (is_valid yalnız "tanımlı mı" der; rafa kaldırılanlar da tanımlıdır).
static func is_playable(key: String) -> bool:
	return is_valid(key) and not SHELVED.has(key)


static func playable_keys() -> Array:
	return KEYS.filter(func(k: String) -> bool: return is_playable(k))


static func is_simple(key: String) -> bool:
	return SIMPLE_KEYS.has(key)


static func is_flying(key: String) -> bool:
	return FLYING.has(key)


static func visual_scale(key: String) -> float:
	return float(VISUAL_SCALE.get(key, 1.0))


static func stats(key: String) -> Dictionary:
	return STATS.get(key, {})


static func consumable_mult(body: Node) -> float:
	if body == null or not is_instance_valid(body):
		return 1.0
	var b: Variant = body.get("consumable_bonus")
	if b != null:
		return 1.0 + maxf(0.0, float(b))
	var sp: Node = body.get_node_or_null("BasitEvcil")
	if sp == null:
		return 1.0
	var st: Dictionary = STATS.get(str(sp.get("kind")), {})
	return 1.0 + maxf(0.0, float(st.get("consumable_bonus", 0.0)))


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
	return k if is_playable(k) else DEFAULT_KEY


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


static func cd_rate(body: Node) -> float:
	return float(body.call("pet_cd_rate")) if is_instance_valid(body) and body.has_method("pet_cd_rate") else 1.0
