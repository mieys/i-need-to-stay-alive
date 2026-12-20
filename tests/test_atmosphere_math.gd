extends Node

## Kullanıcı isteği doğrulaması (2026-09-25): gün-gece döngüsü + hava durumu (bkz. scripts/atmosphere_math.gd,
## scripts/atmosphere.gd, scripts/night_glow_catalog.gd).
##
## Doğrulananlar:
##  - 10 dk'lık döngü, koşu sabah başlar, gündüz tamamen aydınlık (renk ayarı birim -> ekran geçişi hiç çizilmez),
##  - kararma KADEMELİ: ikindi hafif, gün batımında tekdüze artan, gece tam, gün doğumunda tekdüze azalan; hiçbir
##    anda sıçrama yok (döngü sınırı 600=0 dahil),
##  - görüş yarıçapı gece tam %25 dar, gündüz aynen, arası karanlıkla orantılı,
##  - gece zifiri DEĞİL (ortam parlaklığı alt sınırın üstünde) ve mavi kanal en az kararıyor (ay ışığı),
##  - ışıklar gündüz görünmez (kazanç 0), gece görünür; yağmurlu gündüz hafif görünür,
##  - yağmur sahneyi karartıp soldurur, rüzgar neredeyse dokunmaz,
##  - hava seçimi %50/%25/%25 dağılım,
##  - ışık kataloğu: istenen silah mermileri/namlu ateşleri/asa uçları kayıtlı, kan/toz parlamıyor.

const AtmosphereMath := preload("res://scripts/atmosphere_math.gd")
const GlowCatalog := preload("res://scripts/night_glow_catalog.gd")


func test_cycle_is_ten_minutes_and_starts_in_daylight() -> void:
	assert(is_equal_approx(AtmosphereMath.CYCLE_LENGTH, 600.0))
	assert(AtmosphereMath.phase_name(AtmosphereMath.START_TIME) == "Gündüz")
	assert(AtmosphereMath.darkness(AtmosphereMath.START_TIME) == 0.0)


func test_full_day_is_untouched() -> void:
	var g: Dictionary = AtmosphereMath.grade(150.0, 0.0, 0.0)
	assert(AtmosphereMath.is_identity(g))
	assert(float(g["light_gain"]) < 0.001)
	assert(is_equal_approx(AtmosphereMath.vision_multiplier(150.0), 1.0))


func test_darkness_is_gradual_and_continuous() -> void:
	var prev: float = AtmosphereMath.darkness(0.0)
	var t: float = 0.5
	while t <= AtmosphereMath.CYCLE_LENGTH:
		var d: float = AtmosphereMath.darkness(t)
		## 0.5 sn'de en fazla küçük bir adım (sıçrama yok). En dik yer 60 sn'lik gün batımı: ~0.022/0.5sn.
		assert(absf(d - prev) < 0.03)
		prev = d
		t += 0.5
	## İkindi hafifçe başlar (gün batımından önce), gece tam karanlık.
	assert(AtmosphereMath.darkness(AtmosphereMath.DAY_END - 10.0) > 0.0)
	assert(AtmosphereMath.darkness(AtmosphereMath.DAY_END - 10.0) < 0.2)
	assert(is_equal_approx(AtmosphereMath.darkness(450.0), 1.0))


func test_darkness_monotonic_through_dusk_and_dawn() -> void:
	var prev: float = -1.0
	var t: float = AtmosphereMath.DAY_END - AtmosphereMath.AFTERNOON_LEAD
	while t <= AtmosphereMath.DUSK_END:
		var d: float = AtmosphereMath.darkness(t)
		assert(d >= prev - 0.0001)
		prev = d
		t += 1.0
	prev = 2.0
	t = AtmosphereMath.NIGHT_END
	while t < AtmosphereMath.CYCLE_LENGTH:
		var d2: float = AtmosphereMath.darkness(t)
		assert(d2 <= prev + 0.0001)
		prev = d2
		t += 1.0


func test_night_vision_does_not_shrink() -> void:
	## 2026-10-18: "gece görüş açısı azalmasın" - gece/gün batımı/gün doğumu her saatte çarpan 1.0.
	assert(is_equal_approx(AtmosphereMath.NIGHT_VISION_MULT, 1.0))
	assert(is_equal_approx(AtmosphereMath.vision_multiplier(450.0), 1.0))
	var dusk_mid: float = AtmosphereMath.vision_multiplier((AtmosphereMath.DAY_END + AtmosphereMath.DUSK_END) * 0.5)
	assert(is_equal_approx(dusk_mid, 1.0))
	var t: float = 0.0
	while t < AtmosphereMath.CYCLE_LENGTH:
		assert(is_equal_approx(AtmosphereMath.vision_multiplier(t), 1.0))
		t += 5.0


func test_night_is_dark_blue_but_not_pitch_black() -> void:
	var g: Dictionary = AtmosphereMath.grade(465.0, 0.0, 0.0)
	var a: Color = g["ambient"]
	assert(AtmosphereMath.luminance(a) > 0.35)
	assert(AtmosphereMath.luminance(a) < 0.65) ## 2026-09-25: gece biraz daha aydınlık (DARKNESS_SCALE 0.68)
	assert(a.b > a.g and a.g > a.r)
	assert(float(g["light_gain"]) > 0.7)
	assert(float(g["glow_gain"]) > 0.2)


## Kullanıcı geri bildirimi (2026-09-25): "gecenin karanlığını %20 azalt, parıltıları %20 azalt, karakterden çıkan
## parıltı sırıtmasın".
func test_night_darkness_and_glow_are_twenty_percent_lower() -> void:
	var raw: Color = AtmosphereMath.raw_time_grade(465.0)[0]
	var scaled: Color = AtmosphereMath.time_grade(465.0)[0]
	assert(is_equal_approx(1.0 - scaled.r, (1.0 - raw.r) * AtmosphereMath.DARKNESS_SCALE))
	assert(is_equal_approx(1.0 - scaled.b, (1.0 - raw.b) * AtmosphereMath.DARKNESS_SCALE))
	assert(AtmosphereMath.DARKNESS_SCALE < 0.8, "gece ilk turdan (x0.8) daha aydınlık olmalı")
	var g: Dictionary = AtmosphereMath.grade(465.0, 0.0, 0.0)
	var raw_gain: float = clampf((1.0 - AtmosphereMath.luminance(raw)) * AtmosphereMath.LIGHT_GAIN_SCALE, 0.0, 1.0)
	assert(is_equal_approx(float(g["light_gain"]), raw_gain * 0.8))
	## Karakter ışığı en karanlık anda bile parıltı (bloom) eşiğinin (shader bloom_threshold 0.2) altında kalır.
	var overlay_script: GDScript = load("res://scripts/atmosphere_overlay.gd")
	assert(float(overlay_script.PLAYER_LIGHT_ENERGY) * float(g["light_gain"]) < 0.2)


func test_sunset_is_warm_and_sunrise_is_pink() -> void:
	var sunset: Color = AtmosphereMath.grade(360.0, 0.0, 0.0)["ambient"]
	assert(sunset.r > sunset.g and sunset.g > sunset.b)
	var sunrise: Color = AtmosphereMath.grade(570.0, 0.0, 0.0)["ambient"]
	assert(sunrise.r > sunrise.b and sunrise.b > sunrise.g * 0.95)


func test_rain_dims_and_desaturates_wind_barely_changes() -> void:
	var clear: Dictionary = AtmosphereMath.grade(150.0, 0.0, 0.0)
	var rainy: Dictionary = AtmosphereMath.grade(150.0, 1.0, 0.0)
	var windy: Dictionary = AtmosphereMath.grade(150.0, 0.0, 1.0)
	assert(AtmosphereMath.luminance(rainy["ambient"]) < AtmosphereMath.luminance(clear["ambient"]) - 0.1)
	assert(float(rainy["saturation"]) < 0.85)
	assert(float(rainy["light_gain"]) > 0.1) ## yağmurlu gündüz ışıklar hafifçe görünür
	assert(absf(AtmosphereMath.luminance(windy["ambient"]) - 1.0) < 0.03)


func test_weather_pick_distribution() -> void:
	## 2026-09-25: Sağanak eklendi - 45/20/20/15.
	var counts := [0, 0, 0, 0]
	for i in range(1000):
		counts[AtmosphereMath.pick_weather((float(i) + 0.5) / 1000.0)] += 1
	assert(counts[AtmosphereMath.Weather.CLEAR] == 450)
	assert(counts[AtmosphereMath.Weather.WINDY] == 200)
	assert(counts[AtmosphereMath.Weather.RAINY] == 200)
	assert(counts[AtmosphereMath.Weather.STORM] == 150)


func test_storm_grade_darker_than_rain_and_flash_brightens() -> void:
	var rainy: Dictionary = AtmosphereMath.grade(150.0, 1.0, 0.0)
	var storm: Dictionary = AtmosphereMath.grade(150.0, 1.0, 1.0, 1.0)
	assert(AtmosphereMath.luminance(storm["ambient"]) < AtmosphereMath.luminance(rainy["ambient"]) - 0.1, "Sağanak yağmurdan koyu olmalı")
	var flash: Dictionary = AtmosphereMath.grade(465.0, 1.0, 1.0, 1.0, 1.0)
	assert(AtmosphereMath.luminance(flash["ambient"]) > 1.1, "Yıldırım flaşı gece bile ekranı aydınlatmalı")
	var t: Vector3 = AtmosphereMath.weather_targets(AtmosphereMath.Weather.STORM)
	assert(t == Vector3(1.0, 1.0, 1.0), "Sağanak = yağmur + rüzgar + fırtına tam şiddet")


func test_glow_catalog_covers_requested_weapons() -> void:
	for path in ["res://scenes/fire_projectile.tscn", "res://scenes/ice_bolt_projectile.tscn", "res://scenes/tabanca_projectile.tscn",
			"res://scenes/tufek_projectile.tscn", "res://scenes/firework_projectile.tscn", "res://scenes/fx_revolver_muzzle.tscn",
			"res://scenes/fx_tufek_muzzle.tscn", "res://scenes/fx_lightning_beam.tscn"]:
		assert(GlowCatalog.BY_SCENE.has(path))
		assert(ResourceLoader.exists(path))
	for path in ["res://scenes/weapon_fire.tscn", "res://scenes/weapon_buz_asasi.tscn", "res://scenes/weapon_lightning.tscn", "res://scenes/weapon_fisek.tscn"]:
		assert(GlowCatalog.WEAPON_TIPS.has(path))
		assert(ResourceLoader.exists(path))
	## Namlu ateşi kısa bir flaş.
	assert(float(GlowCatalog.BY_SCENE["res://scenes/fx_revolver_muzzle.tscn"]["d"]) > 0.0)
	## Kataloğa yazılmış her sahne/script gerçekten var (yeniden adlandırılınca ışık sessizce kaybolmasın).
	for path in GlowCatalog.BY_SCENE.keys():
		assert(ResourceLoader.exists(path))
	for path in GlowCatalog.BY_SCRIPT.keys():
		assert(ResourceLoader.exists(path))


func test_blood_and_dust_do_not_glow() -> void:
	var blood := AnimatedSprite2D.new()
	blood.scene_file_path = "res://scenes/fx_hit_blood_1.tscn"
	assert(GlowCatalog.profile_for(blood).is_empty())
	var unknown_fx := Node2D.new()
	unknown_fx.scene_file_path = "res://scenes/fx_brand_new_effect.tscn"
	assert(not GlowCatalog.profile_for(unknown_fx).is_empty()) ## yeni efekt varsayılan hafif parıltı alır
	blood.free()
	unknown_fx.free()


## Madde 744: yaratık yetenek dünya efektleri türe göre parlar ("st" = data.style) - büyülü türler ışık alır, fiziksel türler
## (mızrak / ok / tırpan) almaz; kodla kurulan oyuncu büyüleri (Peri / Minik Cadı / Melek / Yin Yang ak küre) katalogda.
func test_enemy_world_fx_glow_by_style() -> void:
	var shot := Node2D.new()
	shot.set_script(load("res://scripts/creature_shot.gd"))
	shot.set("data", {"style": "crystal"})
	var raw: Dictionary = GlowCatalog.profile_for(shot)
	assert(not raw.is_empty())
	var prof: Dictionary = GlowCatalog.resolve(shot, raw)
	assert(not prof.is_empty(), "kristal kıymığı parlamalı")
	assert(bool(prof["hide_in_fog"]), "yaratık büyüsü sisin içinde çizilmez")
	shot.set("data", {"style": "spear"})
	assert(GlowCatalog.resolve(shot, raw).is_empty(), "mızrak (fiziksel) parlamaz")
	shot.set("data", {})
	assert(GlowCatalog.resolve(shot, raw).is_empty(), "stilsiz veri parlamaz")
	shot.free()
	var zone := Node2D.new()
	zone.set_script(load("res://scripts/kardes_zone.gd"))
	var zraw: Dictionary = GlowCatalog.profile_for(zone)
	zone.set("data", {"style": "meteor"})
	assert(not GlowCatalog.resolve(zone, zraw).is_empty(), "meteor parlamalı")
	zone.set("data", {"style": "slash"})
	assert(GlowCatalog.resolve(zone, zraw).is_empty(), "kılıç kesiği parlamaz")
	zone.free()
	for path in ["res://scripts/fx_peri_heal.gd", "res://scripts/fx_slime_spell.gd", "res://scripts/fx_melek_heal_sparkle.gd",
			"res://scripts/yinyang_light.gd", "res://scripts/banshee_wave.gd", "res://scripts/totem_aura_border.gd"]:
		assert(GlowCatalog.BY_SCRIPT.has(path), path)
	var stone := Node2D.new()
	stone.scene_file_path = "res://scenes/fx_petrify.tscn"
	assert(GlowCatalog.profile_for(stone).is_empty(), "taşlaşma parlamaz")
	stone.free()


## Madde 744: tetiklenen eşya efektleri (item_trigger_fx_base.gd) top_level + dünya orijininde durur - ışık (0,0)'da değil
## karakterin göğsünde yanmalı ve ömrünün sonunda sönmeli.
func test_item_trigger_fx_glow_follows_owner() -> void:
	var owner_body := Node2D.new()
	owner_body.position = Vector2(900.0, 640.0)
	add_child(owner_body)
	var fx: Node2D = (load("res://scenes/fx_item_sun_will.tscn") as PackedScene).instantiate()
	owner_body.add_child(fx)
	assert(not GlowCatalog.profile_for(fx).is_empty(), "Güneş İradesi parlamalı")
	assert(fx.global_position.is_equal_approx(Vector2.ZERO), "taban top_level orijinde (testin varsayımı)")
	var seg: Array = fx.call("get_glow_segment")
	assert(seg.size() == 2)
	assert(Vector2(seg[0]).distance_to(owner_body.global_position) < 40.0, "ışık karakterin üstünde: %s" % str(seg[0]))
	assert(float(fx.call("get_night_glow_energy")) > 0.99)
	fx.set("_t", float(fx.get("_life")))
	assert(float(fx.call("get_night_glow_energy")) < 0.01, "ömür sonunda söner")
	owner_body.free()
	var fangs := Node2D.new()
	fangs.scene_file_path = "res://scenes/fx_item_bone_fangs.tscn"
	assert(GlowCatalog.profile_for(fangs).is_empty(), "kemik dişler parlamaz")
	fangs.free()


## 2026-11-14: "gece ve gündüz eşit uzunluklarda sürsün" - saat hızı evreye göre; gündüz = gece (gerçek sn), tam döngü 900 sn.
func test_day_and_night_last_equally_long_in_real_time() -> void:
	var real := {"day": 0.0, "dusk": 0.0, "night": 0.0, "dawn": 0.0}
	var t: float = 0.0
	var dt: float = 0.05
	var elapsed: float = 0.0
	while elapsed < 900.0 - 0.001:
		var name: String = AtmosphereMath.phase_name(t)
		var key: String = {"Gündüz": "day", "Gün batımı": "dusk", "Gece": "night", "Gün doğumu": "dawn"}[name]
		real[key] += dt
		t += AtmosphereMath.clock_rate(t) * dt
		elapsed += dt
	assert(absf(float(real["day"]) - float(real["night"])) < 1.0, "gündüz %.1f sn, gece %.1f sn" % [real["day"], real["night"]])
	assert(absf(float(real["dusk"]) - float(real["dawn"])) < 1.0, "gün batımı/doğumu eşit")
	assert(absf(t - 600.0) < 1.0, "900 sn = tam döngü: %.1f" % t)


func test_day_tone_full_at_noon_and_gone_at_night() -> void:
	assert(is_equal_approx(AtmosphereMath.tone_strength(150.0, 0.0, 0.0), 1.0))
	assert(AtmosphereMath.tone_strength(450.0, 0.0, 0.0) < 0.001)
	assert(AtmosphereMath.tone_strength(150.0, 1.0, 0.0) < 0.5)
	assert(AtmosphereMath.tone_strength(150.0, 0.0, 1.0) < 0.6)
	var prev: float = AtmosphereMath.tone_strength(0.0, 0.0, 0.0)
	var t: float = 0.0
	while t < 1200.0:
		var k: float = AtmosphereMath.tone_strength(t, 0.0, 0.0)
		assert(absf(k - prev) < 0.03)
		prev = k
		t += 0.5


func test_day_tone_colors_stay_gentle_on_every_map() -> void:
	var profiles: GDScript = load("res://scripts/map_profiles.gd")
	for id: String in profiles.UNLOCK_ORDER:
		var colors: Array = profiles.get_profile(id).get("gunduz_tonu", [])
		assert(colors.size() == 2, id)
		var u: Dictionary = AtmosphereMath.tone_uniforms(colors[0], colors[1])
		for key: String in ["tone_low", "tone_high"]:
			var v: Vector3 = u[key]
			assert(minf(v.x, minf(v.y, v.z)) >= 0.79 and maxf(v.x, maxf(v.y, v.z)) <= 1.17, id + " " + key)


func test_overlay_draws_by_day_only_with_tone() -> void:
	var o: CanvasLayer = load("res://scripts/atmosphere_overlay.gd").new()
	add_child(o)
	var g: Dictionary = AtmosphereMath.grade(150.0, 0.0, 0.0)
	g["tone"] = 1.0
	o.call("apply", g, false)
	assert(not o.call("is_active"))
	o.call("set_tone", [Color(0.3, 0.14, 0.3), Color(1.0, 0.84, 0.56)])
	o.call("apply", g, false)
	assert(o.call("is_active"))
	o.call("apply", g, true)
	assert(not o.call("is_active"))
	g["tone"] = 0.0
	o.call("apply", g, false)
	assert(not o.call("is_active"))
	o.queue_free()
