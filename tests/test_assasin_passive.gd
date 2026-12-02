extends Node

## Assasin Çocuk pasifi "Bıçak Uzmanlığı" (kullanıcı bildirimi 2026-10-08: "assasin çocuğun pasifi çalışmıyor"): yetenek kullanımından sonraki
## 3 saniye boyunca garantili kritik. KÖK NEDEN: pasif hiç uygulanmamıştı (sadece characters.gd açıklama metni). + Q (Şahin Hamlesi) yük başı
## bekleme 8 sn. Gerçek Player + sahte yaratıklarla (bkz. test_assasin_evolutions.gd düzeni).
## REWORK (madde 770, 2026-11-16): garantili kritik yerine 3 sn +%30 kritik şansı + %15 hareket hızı + birimlerin içinden geçme;
## görsel "Gölge Yankısı" (kırmızı silüet kopyaları).

const PlayerScene: PackedScene = preload("res://scenes/player.tscn")
const ASSASIN := 5


class FakeEnemy extends Node2D:
	var is_dead: bool = false
	var crits: Array = []

	func take_damage(_amount: float, is_crit: bool = false, _pen: float = 0.0, _is_area: bool = false) -> void:
		crits.append(is_crit)


var _spawned: Array[Node] = []
var _prev_scene: Node = null
var _prev_char_id: int = 1
var _prev_character: int = 1


func _make_player() -> Node:
	_prev_scene = get_tree().current_scene
	get_tree().current_scene = self
	_prev_char_id = GameManager.selected_char_id
	_prev_character = GameManager.selected_character
	GameManager.selected_char_id = ASSASIN
	GameManager.selected_character = int(Characters.DEFS[ASSASIN]["skill"])
	NetworkManager.is_multiplayer_active = false
	var p: Node = PlayerScene.instantiate()
	add_child(p)
	_spawned.append(p)
	p.global_position = Vector2(1000.0, 1000.0)
	p.item_shield_max = 1000.0
	p.item_shield_hp = 1000.0
	## Taban %5 yetenek kritiği de sıfırlansın: kritik SADECE pasiften gelsin.
	p.crit_chance_bonus = -p.ABILITY_BASE_CRIT_CHANCE
	return p


func _cleanup() -> void:
	NetworkManager.is_multiplayer_active = false
	GameManager.selected_char_id = _prev_char_id
	GameManager.selected_character = _prev_character
	for n: Node in _spawned:
		if is_instance_valid(n):
			n.free()
	_spawned.clear()
	if _prev_scene != null and is_instance_valid(_prev_scene) and _prev_scene.get_parent() == get_tree().root:
		get_tree().current_scene = _prev_scene


func test_passive_is_off_until_a_skill_is_used_then_lasts_three_seconds() -> void:
	var p := _make_player()
	assert(not p.assasin_passive_active() and p.assasin_passive_crit_bonus() == 0.0, "yetenek kullanılmadan pasif kapalı")
	assert(not p._roll_ability_crit(), "kritik şansı sıfırken yetenek kritiği çıkmamalı (pasif kapalı)")
	p._assasin_passive_on_skill_used()
	assert(p.assasin_passive_active() and is_equal_approx(p.assasin_passive_crit_bonus(), 0.30), "yetenekten sonra +%30 kritik")
	## Taban şans sıfır: kritik oranı ~%30 olmalı (garantili DEĞİL). Sabit tohum - tekrarlanabilir.
	seed(764)
	var crits: int = 0
	for i in range(2000):
		if p._roll_ability_crit():
			crits += 1
	assert(crits > 500 and crits < 700, "pasif açık + taban %%0: yetenek kritiği ~%%30 olmalı: %d / 2000" % crits)
	p._process_assasin_dash2_charges(2.9)
	assert(p.assasin_passive_active(), "2,9 sn sonra hâlâ aktif")
	p._process_assasin_dash2_charges(0.2)
	assert(not p.assasin_passive_active(), "3 sn dolunca biter")
	assert(not p._roll_ability_crit(), "bitince yetenek kritiği geri normale")
	_cleanup()


## +%15 hareket hızı (get_effective_move_speed toplamına) ve birimlerin içinden geçme (yaratık itişi atlanır + is_ghost_now).
func test_passive_gives_move_speed_and_passes_through_units() -> void:
	var p := _make_player()
	var before: float = p.get_effective_move_speed()
	assert(not p.is_ghost_now(), "pasif kapalıyken hayalet değil")
	var e := FakeEnemy.new()
	e.add_to_group("enemies")
	add_child(e)
	_spawned.append(e)
	e.global_position = p.global_position + Vector2(10.0, 0.0)
	p.velocity = Vector2(100.0, 0.0)
	p._block_movement_into_enemies()
	assert(p.velocity.x < 99.0, "pasif kapalıyken yaratığa doğru hız kesilmeli: %s" % str(p.velocity))
	p._assasin_passive_on_skill_used()
	var after: float = p.get_effective_move_speed()
	assert(after > before * 1.10 and after <= before * 1.1501, "pasif +%%15 hız (toplamsal): %.2f -> %.2f" % [before, after])
	assert(p.is_ghost_now(), "pasif açıkken yaratıklar içinden geçer (köprü is_ghost_now okur)")
	p.velocity = Vector2(100.0, 0.0)
	p._block_movement_into_enemies()
	assert(is_equal_approx(p.velocity.x, 100.0), "pasif açıkken yaratık hızı kesmemeli: %s" % str(p.velocity))
	p._process_assasin_dash2_charges(3.1)
	assert(is_equal_approx(p.get_effective_move_speed(), before) and not p.is_ghost_now(), "süre bitince hız + hayalet geri normale")
	_cleanup()


## Her yetenek kullanımı (E hamle, Q, R) sayacı kurar; yeni kullanım süreyi yeniler.
func test_every_skill_use_arms_the_passive_and_refreshes_it() -> void:
	var p := _make_player()
	assert(p.assasin_dash2_charges == 2)
	p._try_assasin_dash2()
	assert(p.assasin_passive_active(), "E (Şahin Hamlesi) pasifi tetiklemeli")
	p._process_assasin_dash2_charges(2.5)
	p._try_assasin_dash2()
	p._process_assasin_dash2_charges(0.6)
	assert(p.assasin_passive_active(), "ikinci kullanım süreyi yenilemeli (2,5 + 0,6 > 3 olsa da aktif)")
	p._assasin_passive_timer = 0.0
	p._activate_skill()
	assert(p.skill_state == "active" and p.assasin_passive_active(), "Q (Gölge Adımı) pasifi tetiklemeli")
	p._assasin_passive_timer = 0.0
	var target := FakeEnemy.new()
	target.add_to_group("enemies")
	add_child(target)
	_spawned.append(target)
	target.global_position = Vector2(1100.0, 1000.0)
	p._activate_skill3()
	assert(p.skill3_state == "active" and p.assasin_passive_active(),
		"R (Gölge Hücumu) pasifi tetiklemeli: durum=%s sayaç=%s kalkan=%s" % [p.skill3_state, p._assasin_passive_timer, p.item_shield_hp])
	_cleanup()


## Silah vuruşları da +%30 kritik şansı (weapon.gd _passive_crit_bonus) - gerçek silah.
func test_weapon_hits_get_the_crit_bonus_while_the_passive_is_active() -> void:
	var p := _make_player()
	for w in p.owned_weapon_nodes.duplicate():
		if is_instance_valid(w):
			w.queue_free()
	p.owned_weapon_nodes.clear()
	GameManager.owned_weapons = [{"key": "dagger", "level": 1}]
	assert(p.buy_weapon_copy("dagger", 1), "silah verilemedi")
	var w: Node = p.owned_weapon_nodes[0]
	w.crit_chance = 0.0
	assert(w._passive_crit_bonus() == 0.0, "pasif kapalıyken silah kritik bonusu yok")
	p._assasin_passive_on_skill_used()
	assert(is_equal_approx(w._passive_crit_bonus(), 0.30), "pasif açıkken silaha +%30 kritik şansı")
	p._process_assasin_dash2_charges(3.1)
	assert(w._passive_crit_bonus() == 0.0, "süre bitince kapanır")
	GameManager.owned_weapons = []
	_cleanup()


## UÇTAN UCA: Şimşek Asası'nın gerçek ışın tiki (weapon.gd _deal_beam_tick): %0 şansla pasif kapalıyken hiç kritik yok; %70 şans + pasif (+%30)
## = %100 -> her tik kritik (bonus gerçekten vuruşa ekleniyor).
func test_real_beam_tick_crits_only_while_the_passive_is_active() -> void:
	var p := _make_player()
	for w in p.owned_weapon_nodes.duplicate():
		if is_instance_valid(w):
			w.queue_free()
	p.owned_weapon_nodes.clear()
	GameManager.owned_weapons = [{"key": "lightning_staff", "level": 1}]
	assert(p.buy_weapon_copy("lightning_staff", 1), "silah verilemedi")
	var w: Node = p.owned_weapon_nodes[0]
	w.crit_chance = 0.0
	var target := FakeEnemy.new()
	target.add_to_group("enemies")
	add_child(target)
	_spawned.append(target)
	target.global_position = Vector2(1100.0, 1000.0)
	for i in range(20):
		w._deal_beam_tick(target)
	assert(target.crits.size() == 20 and not target.crits.has(true), "pasif kapalı + %0 şans: hiç kritik yok: %s" % str(target.crits))
	target.crits.clear()
	w.crit_chance = 0.70
	p._assasin_passive_on_skill_used()
	for i in range(20):
		w._deal_beam_tick(target)
	assert(target.crits.size() == 20 and not target.crits.has(false), "%%70 + pasif %%30: her tik kritik: %s" % str(target.crits))
	GameManager.owned_weapons = []
	_cleanup()


## Assasin olmayan karakterde pasif hiçbir şey yapmaz.
func test_non_assasin_never_gets_the_passive() -> void:
	var p := _make_player()
	GameManager.selected_character = 1 ## Oakley'nin yeteneği
	GameManager.selected_char_id = 2 ## pasif kimliği roster'dan okunur (2026-11-12: yetenek id'sinden değil) - Oakley
	p._assasin_passive_on_skill_used()
	assert(not p.assasin_passive_active(), "Assasin olmayan oyuncuda pasif yok")
	_cleanup()


func test_e_hamle_recharge_is_eight_seconds_per_charge() -> void:
	var p := _make_player()
	assert(is_equal_approx(p.ASSASIN_DASH2_RECHARGE_TIME, 8.0), "yük başı 8 sn")
	p._try_assasin_dash2()
	assert(p.assasin_dash2_charges == 1 and is_equal_approx(p._assasin_dash2_recharge_timer, 8.0), "yük harcanınca 8 sn'lik dolum başlar")
	p._process_assasin_dash2_charges(7.9)
	assert(p.assasin_dash2_charges == 1, "7,9 sn'de yük gelmez")
	p._process_assasin_dash2_charges(0.2)
	assert(p.assasin_dash2_charges == 2, "8 sn'de yük geri gelir")
	assert(String(Characters.DEFS[ASSASIN]["skill2_desc"]).contains("8sn"), "açıklama 8sn demeli (Şahin Hamlesi E'de)")
	_cleanup()


## Pasif GÖRSELİ "Gölge Yankısı" (madde 770; eski kırmızı dış hat madde 183): tetiklenince gövdeye TEK "AssasinPassiveFx" düğümü (gövde
## sprite'ının ARKASINDA) eklenir: 5 düz silüet kopyası (yakın çift iki yanda, uzak çift, hareket izi); yeni kullanım ikinci düğüm açmadan
## süreyi yeniler, süre dolunca silinir; Assasin olmayan oyuncuda görsel de yok.
func test_passive_visual_follows_the_passive_window() -> void:
	const EchoShader: Shader = preload("res://shaders/assasin_passive_echo.gdshader")
	var p := _make_player()
	assert(p.get_node_or_null("AssasinPassiveFx") == null, "yetenek kullanılmadan görsel yok")
	p._assasin_passive_on_skill_used()
	var fx: Node = p.get_node_or_null("AssasinPassiveFx")
	assert(fx != null, "pasif tetiklenince görsel düğümü eklenmeli")
	var body_sprite: Node2D = p.get_node("AnimatedSprite2D") as Node2D
	assert(fx.get_index() < body_sprite.get_index(), "kopyalar karakterin ARKASINDA çizilmeli (çocuk sırası)")
	fx._process(0.4)
	var echoes: Array = fx.echo_nodes()
	assert(echoes.size() == 5, "5 kopya: %d" % echoes.size())
	for e: Sprite2D in echoes:
		assert(e.material is ShaderMaterial and (e.material as ShaderMaterial).shader == EchoShader, "kopya silüet shader'ı")
	var near_l: Sprite2D = echoes[0]
	var near_r: Sprite2D = echoes[1]
	assert(near_l.visible and near_r.visible and near_l.texture != null, "yakın çift görünür + karakter karesini alır")
	assert(near_l.position.x < body_sprite.position.x and near_r.position.x > body_sprite.position.x,
		"yakın çift gövdenin iki yanında: %s / %s" % [near_l.position, near_r.position])
	assert(not (echoes[4] as Sprite2D).visible, "gövde yerinde dururken iz kopyası çizilmez")
	assert(near_l.self_modulate.a > 0.3, "kopya görünür alfada: %s" % near_l.self_modulate)
	fx._process(2.5)
	p._assasin_passive_on_skill_used()
	var count: int = 0
	for c: Node in p.get_children():
		if String(c.name).begins_with("AssasinPassiveFx"):
			count += 1
	assert(count == 1 and is_equal_approx(float(fx.call("time_left")), p.ASSASIN_PASSIVE_DURATION),
		"yeniden kullanım aynı düğümü yenilemeli: düğüm=%d kalan=%.2f" % [count, float(fx.call("time_left"))])
	fx._process(p.ASSASIN_PASSIVE_DURATION + 0.05)
	assert(fx.is_queued_for_deletion(), "süre dolunca görsel silinmeli")
	_cleanup()
	var other := _make_player()
	GameManager.selected_character = 1
	GameManager.selected_char_id = 2 ## Assasin değil (pasif kimliği roster'dan okunur)
	other._assasin_passive_on_skill_used()
	assert(other.get_node_or_null("AssasinPassiveFx") == null, "Assasin olmayan oyuncuda pasif görseli yok")
	_cleanup()
