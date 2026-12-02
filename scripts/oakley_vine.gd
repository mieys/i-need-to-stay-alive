extends Node2D
const BalanceLogScript: GDScript = preload("res://scripts/balance_log.gd")

## Yaratık aday sorgusu (yeni yolda C++ ızgarası, eski yolda tüm "enemies" grubu; süzgeçler çağıranda aynen kalır).
const EnemyQueryScript := preload("res://scripts/enemy_world/enemy_query.gd")

## Oakley'in Sarmaşıklar yeteneği (E, kullanıcı isteği: "Oakley yeni
## yetenekleri" 2. Yetenek - SADECE Oakley, Melek'e dokunulmadı) - yaratıklar
## arasında yavaşça dolaşan, isabet ettiği yaratığı sabitleyen bir sarmaşık.
## player.gd _skill_oakley_vines() üç tanesini oluşturur.
##
## DÜZELTME (kullanıcı bildirimi: "sarmaşıklar yaratıklar arasında yavaşça
## hareket etmeli ve her isabet ettiği yaratığı sabitlemeliydi ama sadece 3
## yaratığa çarpıp yok oluyor") - eskiden her sarmaşık CAST ANINDA en yakın
## TEK bir yaratığa kilitlenip ona doğru hızla gidiyor, ilk isabette
## queue_free() ile YOK OLUYORDU (yani en fazla 3 isabet, sonra yetenek
## bitiyordu). Artık bir sarmaşık isabet ettiğinde YOK OLMUYOR - hedefi
## sabitleyip (aynı yaratığa hemen tekrar vurmasın diye _recent_hits
## cooldown'una alıp) YENİ bir yakın yaratık arıyor, LIFETIME (6sn) dolana
## kadar bunu tekrarlıyor. Sabit hedef yoksa (herkes cooldown'da/menzil
## dışında) rastgele bir yöne doğru yavaşça "dolaşıyor" (_wander), donmuş
## durmuyor.
##
## DÜZELTME (kullanıcı isteği: "senkronize et, ben nasıl görüyosam diğer
## oyuncular da öyle görmeli") - eskiden bu efekt SADECE döken oyuncunun
## kendi istemcisinde vardı (hasar/sabitleme enemy.gd'nin host-yetkili
## senkronuyla zaten TÜM istemcilere doğru yansıyordu, ama sarmaşığın
## GÖRSELİ hiç yayınlanmıyordu). Artık skeleton_pet.gd/golem_pet.gd'nin
## "gerçek kopya kendi konumunu periyodik yayınlar, kozmetik kopya SADECE
## bunu takip eder, kendi başına AI çalıştırmaz" deseniyle (bkz.
## network_manager.gd broadcast_oakley_vine_spawn/despawn/state) BİREBİR
## aynı şekilde diğer istemcilere de gösteriliyor. Kozmetik kopyanın gerçek
## bir Enemy referansı olmadığı için (bkz. mark_as_network_visual) hedefin
## KENDİSİ değil ANLIK KONUMU (target_pos) gönderiliyor - Line2D'yi buna göre
## çiziyor. Spawn/despawn yayını player.gd _skill_oakley_vines()'ta yapılıyor
## (bkz. oradaki not - necro pet'lerle AYNI "player.gd spawn/despawn yayınlar,
## pet/vine kendi state'ini yayınlar" görev ayrımı).
## Silah/yetenek hedef seçiminde görünürlük şartı (bkz. VisionFogScript.can_target).
const VisionFogScript: GDScript = preload("res://scripts/vision_fog.gd")

## Çıkış / gömülme tek seferlik sayfaları (tools/gen_oakley_fx.py - bkz. oakley_vine_visual.gd dosya başı notu).
const EMERGE_FRAMES := preload("res://assets/fx/oakley/vine_emerge_frames.tres")
const FX_TEXEL := 1.212
## Kare 44x40, zemin y=31 (merkez 20).
const EMERGE_OFFSET := Vector2(0.0, -11.0 * FX_TEXEL)
## Sarmaşık yerin altında ilerlediği için kasterin GÖVDE merkezinden değil AYAK hizasından doğar (oyuncu kökü ~gövde
## ortası, ayaklar ~+30). Gerçek (player.gd) ve kozmetik (remote_player.gd) kopya aynı sabiti kullanır.
const CASTER_FEET_OFFSET := Vector2(0.0, 30.0)
const NETWORK_STATE_THROTTLE := 0.2 ## saniyede ~5 kez - skeleton_pet.gd _broadcast_network_state ile AYNI aralık

## player.gd _skill_oakley_vines() tarafından atanır - broadcast_oakley_vine_
## state'in hangi kozmetik kopyaya karşılık geldiğini eşlemek için (bkz.
## network_manager.gd _find_remote_player + remote_player.gd _vine_visuals).
var network_instance_id: String = ""
## true ise bu KOZMETİK bir kopya (başka bir istemcide dolaşan gerçek
## sarmaşığın izleyicisi) - bkz. mark_as_network_visual(). Kendi AI'ı
## (hedef arama/hasar/sabitleme/dolaşma) TAMAMEN kapanır, SADECE
## update_network_vine_state() ile gelen konuma yumuşakça kayar.
var _is_network_visual: bool = false
var _network_target_position: Vector2 = Vector2.ZERO
var _network_target_point: Vector2 = Vector2.ZERO
var _network_has_target: bool = false

const SPEED := 110.0 ## yavaşça hareket etsin diye eski 340'tan düşürüldü
const WANDER_SPEED := 55.0
const LIFETIME := 6.0
const HIT_RADIUS := 22.0
const ROOT_DURATION := 4.0
const BOSS_SLOW_PERCENT := 0.30
const DAMAGE_RATIO := 0.40 ## saldırı gücünün %40'ı (madde 861: %60 -> %40)
## Yeni hedef ararken bu mesafedeki yaratıklardan RASTGELE biri seçilir -
## "en yakına" değil, böylece 3 sarmaşık aynı yaratığa üşüşmez, dağınık
## davranır (kullanıcı isteği: "rastgele hareket etmesi").
const RETARGET_SEARCH_RADIUS := 280.0
## Bir yaratığa isabet ettikten sonra AYNI yaratığın tekrar hedef olarak
## seçilmemesi için kısa bir süre - yoksa sarmaşık tek bir yaratığın
## üstünde salınıp tekrar tekrar aynısını vurabilirdi.
const TARGET_HIT_COOLDOWN := 1.5

var _damage_bonus: float = 0.0
## Yetenek evrimleri (madde 348, player.gd _skill_oakley_vines): evrimsiz oyuncuda hepsi eski sabit.
var _damage_ratio: float = DAMAGE_RATIO ## Dikenli Sarmaşık
var _root_duration: float = ROOT_DURATION ## Sıkı Dolanma
var _boss_slow: float = BOSS_SLOW_PERCENT ## Sıkı Dolanma
var _vuln: float = 0.0 ## Kök Hapishanesi: sabitlenen / yavaşlatılan hedefin alacağı ek hasar oranı (0 = yok)
var _lifetime_remaining: float = LIFETIME
var _target: Node2D = null
## Pixel tarzı dikenli sarmaşık görseli (bkz. oakley_vine_visual.gd) - eskiden Line2D'ydi; `points` arayüzü aynı kaldı.
var _visual: Node2D = null
var _recent_hits: Dictionary = {} ## instance_id -> kalan cooldown süresi
## Madde 861: bu kullanımda hasar almış hedefler (instance_id -> true). Aynı kullanımın TÜM sarmaşıkları aynı sözlüğü
## paylaşır (player.gd _skill_oakley_vines): hedef başına tek hasar; sabitleme / yavaşlatma tekrar işleyebilir.
var _damaged: Dictionary = {}
var _wander_point: Vector2 = Vector2.ZERO
var _has_wander_point: bool = false


func setup(caster_damage_bonus: float, evo: Dictionary = {}, shared_damaged: Dictionary = {}) -> void:
	_damaged = shared_damaged
	_damage_bonus = caster_damage_bonus
	_damage_ratio = float(evo.get("damage_ratio", DAMAGE_RATIO))
	_root_duration = float(evo.get("root_duration", ROOT_DURATION))
	_boss_slow = float(evo.get("boss_slow", BOSS_SLOW_PERCENT))
	_vuln = float(evo.get("vuln", 0.0))


func _ready() -> void:
	z_index = 0 ## toprağın altında ilerler: zeminde, karakterlerin altında (negatif z harita altında kalır)
	## Kardeş sarmaşıklar birbirinin hedefini görebilsin (bkz. _pick_new_target - aynı yaratığa üşüşmesinler).
	if not _is_network_visual:
		add_to_group("oakley_vines")
	_visual = Node2D.new()
	_visual.set_script(preload("res://scripts/oakley_vine_visual.gd"))
	add_child(_visual)
	## Toprağın içinden çıkış: toprak çatlar, dikenli filiz fışkırıp geri çekilir (gerçek + kozmetik kopyada aynı).
	## Çağıranlar (player.gd/remote_player.gd) konumu artık add_child'dan ÖNCE atıyor (eskiden sonra: toz patlaması dünya
	## merkezinde çıkıyor, ilk hedef (0,0)'a göre seçiliyordu). Ertelemek yine de zararsız ve eski çağıranlara karşı güvenli.
	_spawn_ground_fx.call_deferred(EMERGE_FRAMES, &"burst", EMERGE_OFFSET)
	_pick_new_target()


## Süre dolunca (gerçek) ya da despawn yayını gelince (kozmetik kopya, bkz. remote_player.gd _despawn_vine_visual) düğüm
## silinir; arkada bıraktığı gövde parçaları kendi tween'leriyle söner (oakley_vine_visual.gd). İki taraf AYNI fonksiyonu çağırır.
func despawn() -> void:
	if is_queued_for_deletion():
		return
	## 2026-10-18 (madde 266): baş da gövde parçaları gibi küçülerek gider (eskiden düğümle birlikte bir anda yok oluyordu).
	if is_instance_valid(_visual) and _visual.has_method("shrink_head_away"):
		_visual.shrink_head_away()
	queue_free()


func _spawn_ground_fx(frames: SpriteFrames, anim: StringName, offset: Vector2) -> void:
	if not is_inside_tree() or get_tree().current_scene == null:
		return
	var fx := AnimatedSprite2D.new()
	fx.sprite_frames = frames
	fx.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fx.scale = Vector2.ONE * FX_TEXEL
	fx.z_index = 0
	get_tree().current_scene.add_child(fx)
	fx.global_position = global_position + offset
	fx.animation_finished.connect(fx.queue_free)
	fx.play(anim)


## bkz. dosya başı DÜZELTME notu - kozmetik kopyalar (_is_network_visual)
## KENDİ yapay zekasını hiç çalıştırmaz, SADECE gelen ağ konumuna yumuşakça
## kayar (skeleton_pet.gd _process'teki AYNI erken dal deseni).
func mark_as_network_visual() -> void:
	_is_network_visual = true


## broadcast_oakley_vine_state RPC'sinin (bkz. network_manager.gd) çağırdığı
## istemci tarafı karşılığı.
func update_network_vine_state(pos: Vector2, target_pos: Vector2, has_target: bool) -> void:
	_network_target_position = pos
	_network_target_point = target_pos
	_network_has_target = has_target


func _process(delta: float) -> void:
	if _is_network_visual:
		global_position = global_position.lerp(_network_target_position, min(1.0, delta * 12.0))
		_visual.points = PackedVector2Array([Vector2.ZERO, _network_target_point - global_position]) if _network_has_target else PackedVector2Array()
		return

	_lifetime_remaining -= delta
	if _lifetime_remaining <= 0.0:
		despawn()
		return

	for id in _recent_hits.keys():
		_recent_hits[id] -= delta
		if _recent_hits[id] <= 0.0:
			_recent_hits.erase(id)

	if not is_instance_valid(_target) or bool(_target.get("is_dead")):
		_pick_new_target()

	if is_instance_valid(_target):
		_has_wander_point = false
		var to_target: Vector2 = _target.global_position - global_position
		var dist: float = to_target.length()
		_visual.points = PackedVector2Array([Vector2.ZERO, to_target])
		if dist <= HIT_RADIUS:
			_on_hit()
			_broadcast_network_state()
			return
		global_position += (to_target / dist) * SPEED * delta
	else:
		## Menzilde uygun (cooldown'da olmayan) yaratık yoksa donup kalmasın
		## diye rastgele bir noktaya doğru yavaşça sürükleniyor - her adımda
		## yeniden hedef arıyor, biri menzile girer girmez ona yöneliyor.
		_visual.points = PackedVector2Array()
		if not _has_wander_point or global_position.distance_to(_wander_point) < 12.0:
			_wander_point = global_position + Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)).normalized() * randf_range(50.0, 120.0)
			_has_wander_point = true
		var to_wander: Vector2 = _wander_point - global_position
		if to_wander.length() > 1.0:
			global_position += to_wander.normalized() * WANDER_SPEED * delta
	_broadcast_network_state()


## Sadece GERÇEK sarmaşık (kozmetik olmayan) çalıştırır - bkz. dosya başı
## DÜZELTME notu, skeleton_pet.gd _broadcast_network_state ile AYNI desen.
func _broadcast_network_state() -> void:
	if not NetworkManager.is_multiplayer_active or network_instance_id.is_empty():
		return
	if NetworkManager.should_throttle("oakleyvine_%s" % network_instance_id, NETWORK_STATE_THROTTLE):
		return
	var target_point: Vector2 = _target.global_position if is_instance_valid(_target) else global_position
	NetworkManager.broadcast_oakley_vine_state.rpc(multiplayer.get_unique_id(), network_instance_id, global_position, target_point, is_instance_valid(_target))


## DÜZELTME (kullanıcı isteği: "Oakleyin sarmaşıkları en yakın düşmana
## öncelik vermeli") - eskiden menzildeki (cooldown'da olmayan) yaratıklardan
## RASTGELE birine kilitleniyordu (bkz. RETARGET_SEARCH_RADIUS üstündeki
## eski not - 3 sarmaşığın aynı yaratığa üşüşmemesi içindi). Artık en
## yakın olan seçiliyor.
func _pick_new_target() -> void:
	## Kullanıcı isteği (2026-09-21): "Oakley'in sarmaşıkları 3 tane olmalı" - 3 sarmaşık zaten oluşuyordu ama üçü de EN YAKIN
	## AYNI yaratığa kilitlenip aynı yerde üst üste biniyor, ekranda tek sarmaşık gibi görünüyordu. Artık her sarmaşık, kardeşlerinin
	## henüz KİLİTLENMEDİĞİ en yakın yaratığı seçer (en yakın önceliği korunur); hepsi doluysa (yaratık sayısı 3'ten azsa) yine
	## en yakına gider.
	var claimed: Dictionary = {}
	for other in get_tree().get_nodes_in_group("oakley_vines"):
		if other == self or not is_instance_valid(other):
			continue
		var other_target: Variant = other.get("_target")
		if other_target != null and is_instance_valid(other_target):
			claimed[(other_target as Node).get_instance_id()] = true
	var best: Node2D = null
	var best_dist: float = INF
	var best_any: Node2D = null
	var best_any_dist: float = INF
	for e in EnemyQueryScript.candidates(get_tree(), global_position, RETARGET_SEARCH_RADIUS + 1.0):
		if not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		if _recent_hits.has(e.get_instance_id()):
			continue
		if not VisionFogScript.can_target(e):
			continue
		var d: float = global_position.distance_to(e.global_position)
		if d > RETARGET_SEARCH_RADIUS:
			continue
		if d < best_any_dist:
			best_any = e
			best_any_dist = d
		if not claimed.has(e.get_instance_id()) and d < best_dist:
			best = e
			best_dist = d
	_target = best if best != null else best_any


func _on_hit() -> void:
	if is_instance_valid(_target) and not bool(_target.get("is_dead")):
		if _target.has_method("take_damage") and not _damaged.has(_target.get_instance_id()):
			_damaged[_target.get_instance_id()] = true
			BalanceLogScript.tag(&"s:oakley_sarmasik")
			_target.call("take_damage", _damage_bonus * _damage_ratio)
		var is_boss: bool = bool(_target.get("is_boss"))
		if is_boss:
			if _target.has_method("apply_slow"):
				## DÜZELTME: apply_slow(percent, duration, allow_boss=false) -
				## 3. argüman verilmezse varsayılan false'a düşüp enemy.gd'nin
				## "if is_dead or (is_boss and not allow_boss): return" kontrolü
				## bossu SESSİZCE yavaşlatmıyordu, "bossları sabitleyemez ama
				## %30 yavaşlatır" isteği hiç çalışmıyordu.
				BalanceLogScript.on_cc("s:oakley_sarmasik", "slow", _target, _root_duration)
				_target.call("apply_slow", _boss_slow, _root_duration, true)
		else:
			if _target.has_method("apply_root"):
				BalanceLogScript.on_cc("s:oakley_sarmasik", "root", _target, _root_duration)
				_target.call("apply_root", _root_duration)
		## Kök Hapishanesi: sabitliyken / yavaşken tüm kaynaklardan ek hasar (enemy.gd "vuln", çok oyunculuda host'a gider).
		if _vuln > 0.0 and _target.has_method("apply_element"):
			_target.call("apply_element", "vuln", {"pct": _vuln, "dur": _root_duration})
		_recent_hits[_target.get_instance_id()] = TARGET_HIT_COOLDOWN
	## DÜZELTME (kök neden): eskiden burada queue_free() vardı - sarmaşık
	## isabetten SONRA artık ölmüyor, hemen yeni bir hedef arıyor (bkz.
	## _process'teki "not is_instance_valid(_target)" dalı bir sonraki karede
	## bunu zaten yapar, burada sadece hedefi boşaltmak yeterli).
	_target = null
