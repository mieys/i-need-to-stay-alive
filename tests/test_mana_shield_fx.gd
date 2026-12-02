extends Node

## Mana Kalkanı görseli (mana_shield_fx.gd, madde 148/569): darbe = baloncuk yüzeyi (yakın: yama, menzilli: + kıvılcım),
## kalkanı bitiren darbede her taraftan kırılma, artışta yer mührü + doldu taraması, azalmada (yetenek bedeli/kazma) ve
## Savaş kalkanında yenilenme görseli YOK, Kale mor / Enerji sarı.

const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const FxScript: GDScript = preload("res://scripts/mana_shield_fx.gd")
const DT := 1.0 / 60.0

var _spawned: Array[Node] = []
var _prev_char_id: int = 1
var _prev_character: int = 1


func _make_player() -> Node:
	if get_tree().current_scene == null:
		get_tree().current_scene = self
	_prev_char_id = GameManager.selected_char_id
	_prev_character = GameManager.selected_character
	GameManager.selected_char_id = 1
	GameManager.selected_character = 1
	NetworkManager.is_multiplayer_active = false
	var player: Node = PlayerScene.instantiate()
	add_child(player)
	_spawned.append(player)
	player.mana_shield_on = true ## madde 842: kalkan yalnız açıkken korur
	return player


func _cleanup() -> void:
	GameManager.selected_char_id = _prev_char_id
	GameManager.selected_character = _prev_character
	for n: Node in _spawned:
		if is_instance_valid(n):
			n.free()
	_spawned.clear()


func _step(fx: Node, seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		fx._process(DT)
		t += DT


func _shield(player: Node, hp: float, mx: float) -> void:
	player.item_shield_max = mx
	player.item_shield_hp = hp


func test_layers_and_palettes() -> void:
	var p: Node = _make_player()
	var fx: Node2D = p.get_node_or_null("ManaShieldFx")
	var back: Node2D = p.get_node_or_null("ManaShieldBack")
	assert(fx != null and back != null, "oyuncuya mana kalkanı katmanları eklenmeli")
	assert(back.show_behind_parent, "arka katman karakterin ardında çizilir")
	assert(fx.get_index() > p.get_node("AnimatedSprite2D").get_index(), "ön katman karakter sprite'ından sonra")
	## Efekt eşlemesi (2026-11-09, ShieldEnchantDefs.EFFECT_OF): Standart sarı (eski Enerji), Enerji mor (eski Kale), Kale mavi (eski Standart).
	fx.set_shield_type("shield_standart")
	var st: Color = fx._mat.get_shader_parameter("c2")
	assert(st.is_equal_approx(FxScript.PALETTES["shield_enerji"][2]))
	assert(st.r > st.b and st.g > st.b, "Standart (başlangıç) kalkan sarı mühür göstermeli")
	fx.set_shield_type("shield_enerji")
	var en: Color = fx._ground_mat.get_shader_parameter("c2")
	assert(en.is_equal_approx(FxScript.PALETTES["shield_kale"][2]))
	assert(en.b > en.g and en.r > en.g, "Enerji artık mor mühür göstermeli")
	fx.set_shield_type("shield_kale")
	var kale: Color = fx._mat.get_shader_parameter("c2")
	assert(kale.is_equal_approx(FxScript.PALETTES["shield_standart"][2]))
	assert(kale.b > kale.r and kale.b > kale.g, "Kale artık mavi (eski Standart) mühür göstermeli")
	fx.set_shield_type("shield_savas")
	assert((fx._mat.get_shader_parameter("c2") as Color).is_equal_approx(FxScript.PALETTES["shield_savas"][2]), "Savaş eşleşmez, kendi kırmızısı")
	## Kart/ikon renkleri türün kimliği: eşlemeden etkilenmez (Kale mor, Enerji sarı).
	var kc: Color = ShieldEnchantDefs.TYPES["shield_kale"]["color"]
	var ec: Color = ShieldEnchantDefs.TYPES["shield_enerji"]["color"]
	assert(kc.b > kc.g and ec.r > ec.b and ec.g > ec.b, "kart renkleri değişmez: mor / sarı")
	assert(ShieldEnchantDefs.effect_key("shield_standart") == "shield_enerji" and ShieldEnchantDefs.effect_key("shield_enerji") == "shield_kale" \
			and ShieldEnchantDefs.effect_key("shield_kale") == "shield_standart" and ShieldEnchantDefs.effect_key("shield_savas") == "shield_savas" \
			and ShieldEnchantDefs.effect_key("") == "", "üçlü döngü")
	fx.set_shield_type("")
	assert((fx._mat.get_shader_parameter("c2") as Color).is_equal_approx(FxScript.PALETTES["shield_standart"][2]), "bilinmeyen tür = Standart")
	_cleanup()


## Baloncuk sprite'ı da aynı eşlemeyi izler (shield_visual.gd + ShieldEnchantDefs.EFFECT_OF, 2026-11-09).
func test_bubble_sprite_follows_effect_mapping() -> void:
	var p: Node = _make_player()
	var sv: Node2D = p.shield_visual
	var def_frames: SpriteFrames = sv._default_frames
	assert(def_frames != null)
	var en_frames: SpriteFrames = sv.TYPE_FRAMES["shield_enerji"]
	var kale_frames: SpriteFrames = sv.TYPE_FRAMES["shield_kale"]
	sv.set_shield_type("shield_standart")
	assert(sv.bubble.sprite_frames == en_frames, "Standart (başlangıç) kalkan Enerji baloncuğunu göstermeli")
	assert(sv.get_night_glow_color().is_equal_approx(sv.TYPE_GLOW_COLORS["shield_enerji"]), "gece ışığı da Enerji'nin")
	sv.set_shield_type("shield_enerji")
	assert(sv.bubble.sprite_frames == kale_frames, "Enerji, Kale baloncuğunu göstermeli")
	sv.set_shield_type("shield_kale")
	assert(sv.bubble.sprite_frames == def_frames, "Kale, eski Standart (sahne varsayılanı) baloncuğunu göstermeli")
	assert(sv.get_night_glow_color().is_equal_approx(sv.DEFAULT_GLOW_COLOR), "gece ışığı da eski Standart'ın")
	sv.set_shield_type("shield_savas")
	assert(sv.bubble.sprite_frames == sv.TYPE_FRAMES["shield_savas"], "Savaş eşleşmez")
	_cleanup()


## Madde 569: darbe baloncuğa DIŞARIDAN vurur - dönen mühür / arka katman yok; yakın dövüş = yama, menzilli = yama + kıvılcım.
func test_hit_bubble_surface_and_ranged() -> void:
	var p: Node = _make_player()
	var fx: Node2D = p.get_node("ManaShieldFx")
	var back: Node2D = p.get_node("ManaShieldBack")
	var back_children: int = back.get_child_count()
	var fx_children: int = fx.get_child_count()
	fx.hit(PI, false) ## soldan, yakın dövüş
	assert(fx.hit_count() == 1 and fx.hit_count(true) == 0, "yakın dövüş darbesi: yama, kıvılcım yok")
	fx.hit(-PI / 2.0, false) ## kuzeyden
	assert(back.get_child_count() == back_children and fx.get_child_count() == fx_children, "darbe arka/ön katmana mühür doğurmaz (izometrik disk yok)")
	fx.ranged_hit(0.3)
	assert(fx.hit_count() == 3 and fx.hit_count(true) == 1, "menzilli darbe kıvılcımlı")
	assert((fx._hits[2]["spark"] as Array).size() == FxScript.SPARK_OFFS.size(), "menzilli darbede seken kıvılcımlar")
	fx.ranged_hit_if_missing(0.3)
	assert(fx.hit_count(true) == 1, "mermi kopyası zaten gösterdiyse hasar yolu ikinci kez oynatmaz")
	assert(fx._surf != null and fx._surf_mat.shader == FxScript.HIT_SHADER, "baloncuk yüzeyi katmanı kurulu")
	_step(fx, FxScript.HIT_LIFE + 0.05)
	assert(fx.hit_count() == 0 and not fx.is_anything_visible(), "darbeler söner")
	_cleanup()


func test_bubble_rule_radius_and_touch() -> void:
	var Rule: GDScript = load("res://scripts/shield_bubble_hit.gd")
	var p: Node2D = _make_player()
	_shield(p, 0.0, 150.0)
	assert(Rule.radius_of(p) == 0.0, "kalkan yokken kural yok (gövde isabeti)")
	_shield(p, 40.0, 150.0)
	var bub: Node2D = p.get_node("ShieldVisual/BubbleSprite")
	var r: float = Rule.radius_of(p)
	assert(absf(r - Rule.BUBBLE_R * absf(bub.global_scale.x)) < 0.01, "yarıçap baloncuğun gerçek ölçeğinden (%f)" % r)
	var c: Vector2 = Rule.center_of(p)
	assert(Rule.touches(p, c + Vector2(r + 5.0, 0.0), 6.0), "kenara değen mermi baloncuğa çarpar")
	assert(not Rule.touches(p, c + Vector2(r + 8.0, 0.0), 6.0), "uzaktaki mermi değmez")
	assert(Rule.is_ranged_kind("projectile") and Rule.is_ranged_kind("bone") and not Rule.is_ranged_kind("thorns"))
	var fx: Node2D = p.get_node("ManaShieldFx")
	Rule.impact(p, c + Vector2(0.0, -r))
	assert(fx.hit_count(true) == 1, "değme anı kalkanda menzilli darbe efekti oynatır")
	assert(absf(angle_difference(float(fx._hits[0]["angle"]), -PI / 2.0)) < 0.01, "efekt değdiği noktada (kuzey)")
	p.is_dead = true
	assert(Rule.radius_of(p) == 0.0, "ölüyken kural yok")
	_cleanup()


func test_break_from_all_sides() -> void:
	var p: Node = _make_player()
	var fx: Node2D = p.get_node("ManaShieldFx")
	fx.hit_only = false ## oyuncuda kapalı (madde 151); kırılma/yenilenme görseli hâlâ kodda, burada doğrudan sınanır
	fx.hit(0.4, false)
	fx.hit(0.0, true)
	assert(fx.hit_count() == 0, "kırılma darbe efektlerini kaldırır")
	assert(fx._break_back.visible and fx._break_front.visible, "kırılma: ön + arka katman birlikte")
	_step(fx, FxScript.BREAK_DURATION * 0.5)
	assert(fx._break_front.frame > 0, "kırılma ilerler")
	var before: Vector2 = fx._break_front.global_position
	p.global_position += Vector2(40.0, 0.0) ## oyuncu yürüdü
	_step(fx, DT)
	assert(fx._break_front.global_position.distance_to(before) < 0.5, "parçalar dünyada sabit, oyuncuyla kaymaz")
	_step(fx, FxScript.BREAK_DURATION)
	assert(not fx.is_anything_visible(), "kırılma bitince oyuncunun üstünde hiçbir şey kalmaz")
	var debris: Node2D = get_tree().current_scene.get_node_or_null("ManaShieldDebris")
	assert(debris != null, "kırıklar yere düşer (dünyada ayrı düğüm)")
	_spawned.append(debris)
	assert(debris.global_position.distance_to(p.global_position) > 10.0, "kırıklar kırıldığı yerde kalır")
	_cleanup()


func test_regen_progress_then_full() -> void:
	var p: Node = _make_player()
	var fx: Node2D = p.get_node("ManaShieldFx")
	fx.hit_only = false ## oyuncuda kapalı (madde 151); kırılma/yenilenme görseli hâlâ kodda, burada doğrudan sınanır
	fx.set_shield_type("shield_standart")
	_shield(p, 0.0, 150.0)
	_step(fx, 0.05)
	assert(not fx.is_anything_visible(), "boş + bekleme: görsel yok")
	_shield(p, 10.0, 150.0) ## ilk tik
	_step(fx, 0.5)
	assert(fx.is_regen_shown() and fx._ground.visible, "artış yer mührünü açar")
	var prog: float = fx._ground_mat.get_shader_parameter("progress")
	assert(absf(prog - 10.0 / 150.0) < 0.01, "dolan kısım = kalkan / azami (%f)" % prog)
	_step(fx, FxScript.REGEN_HOLD + 0.3)
	assert(not fx._ground.visible, "tik gelmeyince yer mührü söner")
	_shield(p, 140.0, 150.0)
	_step(fx, 0.05)
	assert(fx.is_regen_shown())
	_shield(p, 150.0, 150.0) ## doldu
	_step(fx, 0.05)
	assert(fx._rise_front.visible and fx._rise_back.visible, "doldu: ayaktan başa tarama")
	assert(not fx.is_regen_shown())
	_step(fx, FxScript.RISE_DURATION + 0.1)
	assert(not fx.is_anything_visible(), "doldu animasyonu biter, kalkan dolu = görünmez")
	_cleanup()


func test_no_visual_on_spend_max_change_or_savas() -> void:
	var p: Node = _make_player()
	var fx: Node2D = p.get_node("ManaShieldFx")
	fx.hit_only = false ## oyuncuda kapalı (madde 151); kırılma/yenilenme görseli hâlâ kodda, burada doğrudan sınanır
	_shield(p, 150.0, 150.0)
	_step(fx, 0.05)
	_shield(p, 110.0, 150.0) ## yetenek bedeli / kazma vuruşu: azalma
	_step(fx, 0.3)
	assert(not fx.is_anything_visible(), "azalma görsel üretmez (çatlak yok)")
	_shield(p, 250.0, 250.0) ## kart/eşya azami kalkanı büyüttü
	_step(fx, 0.05)
	assert(not fx.is_anything_visible(), "azami değişince artış yenilenme sayılmaz")
	fx.set_shield_type("shield_savas")
	_shield(p, 100.0, 250.0)
	_step(fx, 0.05)
	_shield(p, 104.0, 250.0)
	_step(fx, 0.05)
	assert(not fx.is_regen_shown(), "Savaş kalkanı yenilenmede yer mührü göstermez")
	fx.hit(PI, false)
	assert(fx.hit_count() == 1, "Savaş kalkanı darbede efekt gösterir")
	_cleanup()


func test_suppressed_hides_and_ignores() -> void:
	var p: Node = _make_player()
	var fx: Node2D = p.get_node("ManaShieldFx")
	fx.hit_only = false ## oyuncuda kapalı (madde 151); kırılma/yenilenme görseli hâlâ kodda, burada doğrudan sınanır
	_shield(p, 20.0, 150.0)
	_step(fx, 0.05)
	_shield(p, 30.0, 150.0)
	_step(fx, 0.05)
	fx.hit(PI, false)
	assert(fx.is_anything_visible())
	fx.suppress()
	assert(not fx.is_anything_visible(), "ölü/düşmüş: anında gizlenir")
	fx.hit(0.0, true)
	assert(not fx.is_anything_visible(), "gizliyken darbe görsel üretmez")
	_cleanup()


func test_take_damage_uses_mana_seal_not_old_crack() -> void:
	var p: Node = _make_player()
	var fx: Node2D = p.get_node("ManaShieldFx")
	assert(fx.hit_only, "oyuncuda sadece darbe efekti açık (madde 151: gerisi eski kalkan)")
	_shield(p, 150.0, 150.0)
	p.shield_protection = 0.65
	p._last_damage_taken_at_msec = -100000
	p.take_damage(40.0, null)
	assert(p.item_shield_hp < 150.0, "kalkan hasarın bir kısmını soğurdu")
	assert(fx.hit_count() == 1 and fx.hit_count(true) == 0, "darbe efekti doğdu (temas = yakın dövüş, kıvılcımsız)")
	for c: Node in p.get_children():
		assert(c.get_script() != load("res://scripts/fx_shield_hit.gd"), "eski çatlak efekti artık doğmamalı")
	assert(p._damage_flash_timer <= 0.0, "eski baloncuk hasar flaşı da yok")
	_shield(p, 5.0, 150.0)
	p._last_damage_taken_at_msec = -100000
	p.take_damage(40.0, null)
	assert(p.item_shield_hp <= 0.0)
	assert(not fx._break_front.visible, "hit_only: kırılma görseli oynamaz (eski baloncuğun kırılması gösterilir)")
	assert(fx.hit_count() == 1, "kalkanı bitiren darbe efekt bırakmaz (sadece önceki darbeninki kalır)")
	## Yenilenme (artış) görseli de kapalı: eski baloncuk yenilenmeyi gösterir.
	_shield(p, 0.0, 150.0)
	_step(fx, 0.05)
	_shield(p, 30.0, 150.0)
	_step(fx, 0.2)
	assert(not fx.is_regen_shown(), "hit_only: yenilenme yer mührü yok")
	## Menzilli hasar (madde 572): efekti mermi kopyası baloncuğa değerken oynattı -> hasar yolu ikinci kez oynatmaz.
	fx.hide_all()
	_shield(p, 150.0, 150.0)
	fx.ranged_hit(0.0)
	p._last_damage_taken_at_msec = -100000
	p.take_special_damage(30.0, null, "projectile")
	assert(p.item_shield_hp < 150.0, "menzilli hasar kalkandan düştü")
	assert(fx.hit_count() == 1 and fx.hit_count(true) == 1, "menzilli darbe efekti çift oynamaz")
	assert(p._special_dmg_kind == "", "tür hasardan sonra sıfırlanır")
	_cleanup()
