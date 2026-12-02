extends Node2D

const BuyucuFxScript := preload("res://scripts/buyucu_fx.gd") ## Büyücü pasifi güçlendirilmiş mermi görünümü (madde 188)
const AudioBuses := preload("res://scripts/audio_buses.gd")

const PhysicsInterp := preload("res://scripts/physics_interp.gd")
const BalanceLogScript: GDScript = preload("res://scripts/balance_log.gd")
const EnchantFx := preload("res://scripts/enchant_fx.gd")
const BackMountScript := preload("res://scripts/weapon_back_mount.gd") ## silahlar sırtta (madde 451; kukla remote_player.gd aynısı)

signal fired(direction: Vector2)

@export var projectile_scene: PackedScene
@export var fire_rate: float = 1.0
@export var damage: float = 10.0
@export var crit_chance: float = 0.05
@export var crit_damage: float = 1.5

## Max distance to a target before this weapon will consider it at all.
## 0 = unlimited attack_range.
@export var attack_range: float = 0.0

## When true, this weapon skips the travelling projectile entirely and hits
## the target instantly (e.g. a lightning strike) - impact_scene (if set) is
## spawned at the target's position as the visual feedback.
@export var hitscan: bool = false
@export var impact_scene: PackedScene

## Şimşek Asası (2026 güncellemesi): "kesintisiz ışın" modu - FireTimer/
## fire_rate tabanlı AYRIK atışlar tamamen devre dışı kalır (bkz.
## _on_fire_timer_timeout), bunun yerine _process() her karede menzildeki bir
## hedefe sürekli bir ışın (beam_scene) tutar ve beam_tick_interval saniyede
## BİR DEĞİL, saniyede 3 kez hasar uygular (taban değer artık 1.0 değil
## 1.0/3.0 - bkz. weapon_lightning.tscn, _deal_beam_tick'teki
## BEAM_TICK_DAMAGE_RATIO) - hedef menzilden çıkana/ölene kadar ışın hiç
## kaybolmaz. Diğer tüm silahlerde false (no-op) - bkz.
## _process_continuous_beam, Şimşek asası özellikleri.txt.
@export var continuous_beam: bool = false
@export var beam_scene: PackedScene
@export var beam_tick_interval: float = 0.3333333
## Tik başına hasar oranı (silah hasarının): Yıldırım 0,33 (saniyede ~3 tik), Gökkuşağı 1,0 (0,5 sn'de bir, madde 306).
@export var beam_tick_ratio: float = BEAM_TICK_DAMAGE_RATIO
## Işının ağ kanalı (oyuncu efekti öneki): "beam" = Yıldırım Asası (remote_player _beam_fx), "rbeam" = Gökkuşağı Asası (_rbeam_fx) - aynı
## oyuncuda iki ışın aynı anda açık olabildiği için kanallar ayrı (madde 299).
@export var beam_net_kind: String = "beam"
## Işın açıkken ikon titrer (Yıldırım; uzak kopya remote_player.gd _update_beam_tremor yalnız lightning_staff). Gökkuşağı titremez.
@export var beam_tremor: bool = true
## Işığın birincil hedeften sıçradığı EK düşman sayısı (0 = hiç sıçramaz) ve
## her sıçramanın verdiği hasar oranı (birincil hedefin o tikteki hasarına
## göre). Kullanıcı isteği (2026-09-26, "silahlarda sadece statlar kalsın"): saf silah SIÇRAMAZ (0) - sıçrama artık
## sadece efsundan gelir (Zincir Yıldırım, enchant_behavior.gd chain_bonus).
var chain_jump_count: int = 0
var chain_damage_percent: float = 0.5
## Kullanıcı isteği: "yıldırım asasının sekmesi sadece hedefin yakınındaki
## yaratıklara olmalı, çok uzaktaki yaratıklara bile sekiyor" - eskiden
## _apply_chain_jumps ekrandaki/haritadaki TÜM düşmanlar arasından mesafeye
## göre en yakın olanları seçiyordu ama bir MENZİL sınırı hiç yoktu, yani
## haritanın öbür ucundaki tek düşmana bile sıçrayabiliyordu. Artık sadece bu
## yarıçap içindeki düşmanlar aday sayılıyor.
## Silah/yetenek hedef seçiminde görünürlük şartı (bkz. VisionFogScript.can_target).
const VisionFogScript: GDScript = preload("res://scripts/vision_fog.gd")
const HideBrushScript: GDScript = preload("res://scripts/hide_brush.gd")


## Sahip saklanma çalılığında SAKLI mı (durum 1; madde 283): silah ne hedef alır ne ateş eder (içe çekili).
func _owner_hidden_in_brush(owner_node: Node) -> bool:
	return owner_node != null and HideBrushScript.is_hidden(owner_node)


## Silahın hedef süzgeci: sis görünürlüğü (VisionFogScript.can_target) + SAKLANMA ÇALILIĞI kuralı (2026-10-10, kullanıcı: "oyuncular saklanma çalısındayken
## sadece çalının içindeki düşmanlara saldırabilmeli, dışındakilere değil, çünkü gizli kalmamız gerek"): silahın sahibinin ayağı çalılık hücresindeyse yalnız
## ayağı da çalılık hücresinde olan yaratık hedeflenir. Uzak kuklanın silah kopyası kendi sahibinin (kuklanın) konumuyla aynı kuralı uygular.
func _can_target(e: Node) -> bool:
	if not VisionFogScript.can_target(e):
		return false
	var owner_char: Node2D = get_parent() as Node2D
	if owner_char == null or not (e is Node2D):
		return true
	## madde 283: SAKLI (durum 1) sahibin silahları içe çekilir ve kimseyi hedef almaz; halkaya giren yaratık onu görünce (durum 2) aşağıdaki çalılık kuralı geçerli.
	if HideBrushScript.is_hidden(owner_char):
		return false
	var tree: SceneTree = get_tree()
	if not HideBrushScript.contains(tree, owner_char.global_position + Vector2(0.0, HideBrushScript.FEET_OFFSET)):
		return true
	return HideBrushScript.contains(tree, (e as Node2D).global_position + Vector2(0.0, 6.0))
const WeaponTargetPriorityScript := preload("res://scripts/weapon_target_priority.gd")
const TuftufTargetingScript: GDScript = preload("res://scripts/tuftuf_targeting.gd")

const CHAIN_JUMP_RANGE := 220.0

## Zincir sıçrama görsel efekti (bkz. _apply_chain_jumps) - her sıçramada
## bir önceki hedeften yeni hedefe zikzak çizen kısa ömürlü bir elektrik arkı.
## Daha önce hiç kullanılmıyordu (sıçrama sessizce sadece hasar veriyordu) -
## kullanıcı bildirimi: "diğer yaratıklara sıçrarken çıkan efektler bozulmuş"
## aslında hiç efekt ÇIKMIYOR olmasıydı.
const FxLightningChainScene := preload("res://scenes/fx_lightning_chain.tscn")

var _beam_target: Node2D = null
var _beam_fx: Node = null
var _beam_interval: float = 0.5 ## o anki tik aralığı (sn) - vuruş sesinin sıklık kısması (fx_lightning_beam.gd rate_db)
var _beam_tick_timer: float = 0.0
## Gökkuşağı Asası finali (Gökkuşağı Mızrağı, özellik bayrağı "beam_pierce"): ışın yolundaki ek hedefler + GÖRÜŞ ELİPSİNİN KENARI
## (madde 306; madde 551: eskiden menzil sonu - kullanıcı "görüş açısına kadar dümdüz ... lux ultisine benzer").
var _beam_extra_targets: Array = []
var _beam_end: Vector2 = Vector2.ZERO
## IŞIN NAMLUNUN YÖNÜNDE (madde 549 ek 3, kullanıcı: "yıldırım ve gökkuşağı da öyle: boşa yıldırım/lazer atabilir, geçerken rastgele bir
## hedefe isabet edince hasar verebilir"): nişan oturmuşsa (hedefe AIM_SHOT_TOLERANCE_DEG içinde) ışın tam hedefe KİLİTLİ (eski davranış),
## savurmada ışın namlunun baktığı yönde uzanır: yolundaki ilk yaratığa (BEAM_HIT_RADIUS) değerse tik anında ona vurur, değmezse boşa gider.
## _beam_hit = ışının o an vurduğu birincil yaratık (kilitliyse hedef, savurmada ilk değen, hiçbiri yoksa null); _beam_tip = ışın efektinin
## "hedef" diye izlediği boş düğüm, her karede ışının ucuna (_beam_end) taşınır (efekt dosyaları değişmeden serbest uç çizer).
var _beam_hit: Node2D = null
var _beam_tip: Node2D = null
const BEAM_HIT_RADIUS := 14.0 ## temel ışının yaratığa değme payı: ışın yarı genişliği (BASE_W 6) + yaratık gövdesi (~8)
const BEAM_PIERCE_RADIUS := 23.0 ## ışın yarı genişliği (FINAL_W 11 x en çok 1,15 = ~13) + yaratık gövdesi (~10)
## Gökkuşağı Asası IŞIK SAÇILMASI (madde 551): her tikte birincil hedefin RBEAM_SPLASH_RADIUS içindeki en yakın RBEAM_SPLASH_MAX düşmana tik
## hasarının RBEAM_SPLASH_RATIO'su (finalde delinen ek hedefler hariç - onlar zaten tam hasar alır); görseli fx_rainbow_beam.gd Scatter.
const RBEAM_SPLASH_RATIO := 0.5
const RBEAM_SPLASH_RADIUS := 60.0
const RBEAM_SPLASH_MAX := 3 ## 2026-11-14 denge turu: 4 -> 3
## Işın en az bu kadar kapalı kaldıysa final yeniden "gönderilir" (uca koşar); hedef değişiminde baştan koşmaz.
const BEAM_RELAUNCH_MSEC := 300
var _beam_last_end_msec: int = -100000
const ProjectileRangeScript := preload("res://scripts/projectile_range.gd")

## Menzilli silahların ateşleme anında bir kerelik oynayan görsel (ör.
## Tabanca'nın ateşleme efekti) - saldırı yönüne döner. "" /null = efekt yok,
## davranış değişmez (ör. Ateş/Yıldırım Asası hiç ayarlamıyor).
## ÖNEMLİ: bu efekt tepede süzülen silah ikonundan DEĞİL, merminin de tam
## olarak başladığı noktadan (bu silahın kendi global_position'ı) çıkar -
## yoksa efekt kafanın üstündeki ikonda, mermi ise gövdeden çıkıyormuş gibi
## görünüp birbirinden kopuk dururdu. muzzle_flash_offset, efekti bu noktadan
## saldırı yönünde ne kadar öne kaydıracağını belirler (0 = tam merkezde).
@export var muzzle_flash_scene: PackedScene
@export var muzzle_flash_offset: float = 0.0
## Namlusu doku merkezinden geçmeyen çizim (Hafif Makineli Tüfek, madde 652: namlu ekseni merkezin 12 doku px üstünde): namlu ateşi ve
## mermi orta hattan değil ÇİZİLİ namlu ucundan (WeaponTip) çıkar, mermi yönü o noktadan hedefe. Kullanıcı 2026-11-13: "silahın
## ucundaki patlama tuhaf görünüyor" - alev namlunun 5 px altındaki orta hatta ve yana dönük çıkıyordu.
@export var fire_from_barrel_tip: bool = false

## Tüftüf: en yakın düşman yerine zehir önceliğine göre hedefler - kullanıcı
## isteği: "canı yüksek > hiç zehirlenmemiş > tüm yaratıklar" (bkz. tuftuf_
## targeting.gd; alan adı eski "en yüksek can" isteğinden kaldı). Hedef her
## ateşte tazelendiği için hedefin canı düştükçe/yeni yaratıklar geldikçe
## kendiliğinden "sürekli hedef değiştirir" hissi verir.
@export var target_highest_health: bool = false

## Buz Asası: DONMAMIŞ düşmanlara öncelik verir - menzildeki en yakın donmamış
## düşmanı hedefler, hepsi donmuşsa (veya menzilde donmamış yoksa) normal en
## yakın düşman mantığına düşer (bkz. _get_nearest_unfrozen_enemy).
@export var target_prefer_unfrozen: bool = false

## Kullanıcı isteği: "birden fazla buz asasına sahip olunca hepsi aynı
## yaratığa ateş ediyor, donmamış hedeflere ayrı ayrı hedef almalılar aynı
## hedefe odaklanmamalı hepsi bir anda (bosslar hariç)" - bu değişken, o anki
## karede _get_nearest_unfrozen_enemy()'nin seçtiği hedefi tutar; AYNI
## oyuncudaki DİĞER Buz Asası kopyaları (bkz. _get_sibling_frost_targets)
## bu değeri okuyup kendi seçimlerinde o hedefi (boss DEĞİLSE) hariç tutar.
var _claimed_frost_target: Node2D = null

## Buz Asası: her isabette hedefi dondurması için kullanılan etkinin açık
## olup olmadığını belirler (bkz. projectile.gd chill_stacks, enemy.gd apply_chill).
## 0 = bu silah donma uygulamaz.
var chill_stacks_per_hit: int = 0

## Ateş Asası pasifi: her isabette hedefi 3sn yakar (bkz. projectile.gd
## burn_on_hit_tick_damage, enemy.gd apply_burn) - saniye başına hasar,
## saldırı gücünün (damage_bonus) FIRE_STAFF_BURN_ATTACK_POWER_RATIO'su
## olarak player.gd _refresh_fire_staff_burn()'de hesaplanıp buraya
## yazılır (Hançer'in bleed_tick_damage_per_stack'iyle AYNI desen). 0 = bu
## silah yakma uygulamaz (diğer tüm silahler).
var burn_on_hit_tick_damage: float = 0.0

## Tüftüf'ün zehiri: isabet eden mermi hedefi zehirler (bkz. projectile.gd,
## enemy.gd apply_poison) - 0 = bu silah zehir uygulamaz (diğer tüm silahler).
## Kullanıcı isteği: "Tüftüfün zehri 100 defaya kadar stacklenebilsin ve zehir
## 20 saniye boyunca her saniye saldırı gücünün %5'i kadar hasar versin" -
## poison_tick_damage HER YÜKÜN saniyelik hasarı (player.gd _refresh_tuftuf_
## poison saldırı gücünden hesaplar), poison_max_stacks bir düşmandaki toplam
## yük üst sınırı, poison_duration bir yükün ömrü (sn) - bkz. enemy.gd
## apply_poison. (Eskiden poison_ramp_per_tick vardı: tek zehir + saniyede
## artan hasar; yük modeliyle kaldırıldı.)
@export var poison_tick_damage: float = 0.0
@export var poison_max_stacks: int = 0
@export var poison_duration: float = 0.0

## Kullanıcı isteği: "Tüftüfün hasarını gerçek hasara çevir" - bu silahın
## hasarı artık kalkanı TAMAMEN yok sayar (bkz. _fire_at() içindeki
## shield_pen = 1.0 ataması, Elara'nın Gerçek Hasar'ıyla (elara_true_damage_active) AYNI
## mekanizma - sadece Elara'daki gibi geçici bir hak DEĞİL, Tüftüf'te
## KALICI/her zaman açık). Diğer tüm silahlerde false, davranış değişmez.
@export var always_true_damage: bool = false

## Tüftüf: hem silahın kendi ikonu HEM DE attığı dart'ın görseli 10 tier'e
## (=dükkan seviyesine) kadar değişir - bkz. set_weapon_tier(), player.gd'nin
## _apply_tuftuf_tier() çağrısı. Diğer tüm silahlerde boş kalır, davranış
## değişmez.
@export var tier_icon_textures: Array[Texture2D] = []
@export var tier_dart_textures: Array[Texture2D] = []
var _current_tier: int = 1

## ŞARJÖR (2026-10-19, madde 296): Tabanca + Tüfek. Kural ve sayılar gun_mag_math.gd (DPS şarjörsüz hâlle eşit, saldırı hızı
## doldurmayı da hızlandırır), doldurma görseli + sesi gun_reload_fx.gd, kovan/şarjör düşmesi shell_casing_fx.gd. Eski kullanılmayan
## "Revolver reload" (ReloadAnim, reload_duration) bunun yerine geçti. max_ammo 0 = şarjörsüz (diğer silahlar) - davranış değişmez.
var max_ammo: int = 0
var current_ammo: int = 0
var is_reloading: bool = false
var _mag_key: String = ""
var _reload_progress: float = 0.0
var _reload_fx: Node = null
var _mag_idle_t: float = 0.0

## DÜZELTME (kullanıcı isteği: "zırh delme olmadığından yerini kalkan delme
## alacak") - Tüfek/Topuz/Uzunkılıç'ın dükkan tier'inden gelen silaha özel
## delme bonusları artık TEK bir stat'ta birleşiyor: weapon_shield_pen_bonus
## (bkz. _fire_at, player.gd _apply_tufek_tier/_apply_topuz_tier/
## _apply_uzunkilic_tier). Eskiden ayrı weapon_armor_pen_bonus (yüzdesel) ve
## weapon_armor_pen_flat_bonus (düz) vardı - zırh kaldırılınca ikisi de
## silindi, düz olanın kalkan tarafında doğal bir karşılığı olmadığı için
## sadece yüzdesel (Uzunkılıç'ın zaten kullandığı) stat kaldı.
var weapon_shield_pen_bonus: float = 0.0

## KALKAN DELME ÜST SINIRI (kullanıcı 2026-10-10: "kalkan delme üst sınırını %40 seviyesine düşür"): silah + eşya + Ruhani "Adc" + efsun kalkan delmesinin
## TOPLAMI bir isabette en çok %40 (eskiden %100'e kadar yığılabiliyordu). Gerçek hasar silahları (always_true_damage; 2026-09-25 sade silah turundan beri hiçbir silahta açık değil, madde 592) bilinçli istisna: onların
## kimliği kalkanı tamamen yok saymak.
const SHIELD_PEN_CAP := 0.40


static func cap_shield_pen(pen: float, true_damage: bool = false) -> float:
	if true_damage:
		return 1.0
	return clampf(pen, 0.0, SHIELD_PEN_CAP)

## Elara TEMEL (E) "Gerçek Hasar". Kullanıcı isteği (2026-09-25): "6 saldırı yerine 6 saniye sürsün", "bonus hasarını
## kaldır, saldırı hızını %30 TOPLAM saldırı hızı olarak güncelle (mevcut saldırı hızını güncel haliyle %30 arttıracak),
## bekleme süresi 25 sn". Eskiden silah başına 6 hak sayacı (+%50 hasar, x2 saldırı hızı) vardı - kaldırıldı. Artık
## oyuncudaki elara_true_damage_active bayrağı (elara_double_fire_active ile AYNI desen, süreyi player.gd'nin skill2
## makinesi yönetir): açıkken her atış kalkanı TAMAMEN yok sayar (gerçek hasar - kalan tek hasar etkisi) ve o anki
## TOPLAM atış hızı (kartlar/eşyalar/pasif/diğer yetenekler dahil, _effective_fire_wait'in geri kalanı) %30 artar.
## fire_rate_multiplier'a YAZILMIYOR (o alanı Matthew/Talon yetenekleri de kullanıyor, bitişte 1.0'a sıfırlıyorlar).
const TRUE_DAMAGE_ATTACK_SPEED_BONUS := 0.30


func _elara_true_damage_active() -> bool:
	return _player_flag("elara_true_damage_active")


## Tüm atış aralığı hesaplarının (FireTimer, yay çekilişi, şimşek ışını tiki) TEK kaynağı.
func _effective_fire_wait() -> float:
	var wait: float = fire_rate * minf(fire_rate_multiplier, _rim_spin_fire_mult)
	## Kullanıcı isteği (2026-09-28, yetenek evrimleri): "saldırı hızını toplam saldırı hızı yerine normal saldırı hızı olarak
	## değiştiriyoruz" - taban: silahın TABAN atış hızının %30'u kadar EKLENİR (kartlar/eşyalarla çarpılmaz); "Tam Odak"
	## evrimi (E finali, player.gd elara_focus_total) eski davranışı verir: o anki TOPLAM hız x1.3.
	if _elara_true_damage_active():
		if _player_flag("elara_focus_total") or _base_fire_rate <= 0.0:
			wait /= 1.0 + TRUE_DAMAGE_ATTACK_SPEED_BONUS ## saldırı hızı x1.3 = aralık /1.3
		else:
			wait = 1.0 / (1.0 / maxf(0.01, wait) + TRUE_DAMAGE_ATTACK_SPEED_BONUS / _base_fire_rate)
	if is_instance_valid(enchant_behavior):
		wait /= 1.0 + enchant_behavior.attack_speed_bonus() ## efsun saldırı hızı (ör. Çoklu Üfleme V)
		## Uzunkılıç "daha sık savrulur" efsun adımları (EnchantDefs "orbit_cd_mult" - eski dönen kılıçta aynı düşmana
		## tekrar vurma bekleme çarpanıydı): savrulan kılıçta doğrudan savuruş aralığı.
		if _is_uzunkilic:
			wait *= enchant_behavior.orbit_cd_mult()
	## Oyuncu geneli efsun hızlanması (Buz Tahtı, Napalm Fişeği V...) - tüm silahlara.
	var owner_p: Node = get_parent()
	if owner_p and owner_p.has_method("enchant_haste_value"):
		wait /= 1.0 + float(owner_p.enchant_haste_value())
	## Saldırı hızı üst sınırı (kullanıcı isteği 2026-10-11, GameManager.ATTACK_SPEED_CAP_PERCENT): kart/eşya havuzunun dışındaki hızlandırmalar
	## (efsun, yetenek çarpanları, Elara E) üst üste binse de silahın kendi taban hızının (dükkan seviyesi dahil) en çok 7 katına çıkılır.
	if _base_fire_rate > 0.0:
		wait = maxf(wait, _base_fire_rate * _shop_fire_rate_mult / (1.0 + GameManager.ATTACK_SPEED_CAP_PERCENT / 100.0))
	## Genel silah yavaşlatması (2026-10-17, GameManager.WEAPON_ATTACK_SPEED_MULT = 0.7): sınırdan SONRA - kart/eşya yüzdeleri ve sınır aynı kalır, her silah %30 yavaş vurur.
	return wait / GameManager.WEAPON_ATTACK_SPEED_MULT

## Yarı saldırı hızı (bkz. KALKAN_HASTE_EFFECT): ref (taban + demirci kademesi) aralığına göre gelen toplam hızlanma bu oranda işler.
## Yavaşlatma aynen kalır. Kalkan artık KULLANMIYOR (madde 342).
static func kalkan_softened_wait(wait: float, ref: float) -> float:
	if ref <= 0.0 or wait <= 0.0 or wait >= ref:
		return wait
	return ref / (1.0 + (ref / wait - 1.0) * KALKAN_HASTE_EFFECT)


## Elara ULTİ (R): 25sn boyunca her atış bu oranda hasar verir (%70) - "2 kez
## tetiklenir" kısmı _on_fire_timer_timeout/_process'teki draw-ready dalında
## _fire_at()'in İKİ KEZ çağrılmasıyla sağlanıyor (bkz. player.gd
## elara_double_fire_active).
const ELARA_DOUBLE_FIRE_DAMAGE_MULT := 0.7

## "2 kez tetiklenir" ikinci atışını AYNI karede değil, kısa bir gecikmeyle
## tetikler (bkz. _fire_at_delayed) - kullanıcı bildirimi: "2şer 2şer atıyor
## gibi görünmüyor". Sebep: yakın dövüş silahlarında _do_melee_swing() ikinci
## çağrıda önceki tween'i anında öldürüp SIFIRDAN başlatıyor (bkz. o
## fonksiyondaki "_melee_swing_tween.kill()"), yani aynı karede iki kez
## çağrılınca görsel olarak SADECE TEK bir savuruş oynuyordu - hasar aslında
## 2 kez uygulanıyordu (float text 2 kez çıkıyordu) ama göze tek vuruş gibi
## görünüyordu. Menzilli silahlerde de iki mermi tam üst üste spawn olup
## görsel olarak ayırt edilemiyordu. Küçük bir gecikmeyle iki atış artık
## gözle de ayrı ayrı seçilebiliyor.
const DOUBLE_FIRE_VISUAL_DELAY := 0.16
## Aynı atışta HEM Elara ulti'si HEM Kaos Kitabı şansı tetiklenirse (nadir
## ama mümkün), üçüncü atış bununla daha da ertelenir - ikisi de aynı gecikmeye
## denk gelip yine üst üste binmesin diye.
const ITEM_DOUBLE_FIRE_VISUAL_DELAY := 0.32


## Elara ulti'si / Kaos Kitabı pasifi için gecikmeli ikinci (veya üçüncü) atış
## - bkz. yukarıdaki DOUBLE_FIRE_VISUAL_DELAY yorumu. Hedef bu süre içinde
## ölür/geçersiz olursa ya da silah sahneden kaldırılırsa sessizce no-op olur.
## echo: Elara Çift Tetik'in ikinci tetiği - mermi silahın turkuaz ikizinin (ElaraFx.ECHO_OFFSET) konumundan, turkuaz ikiz görünümüyle
## çıkar (madde 178; Kaos Kitabı / Ilıdaric'in Kılıcı ikinci atışları normal kalır).
func _fire_at_delayed(target: Node2D, delay: float, echo: bool = false) -> void:
	await get_tree().create_timer(delay).timeout
	if not is_instance_valid(self) or not is_inside_tree():
		return
	if not is_instance_valid(target) or target.get("is_dead") == true:
		return
	_elara_echo_shot = echo
	_fire_at(target)
	_elara_echo_shot = false


## Talon Q (Hamle Vuruşu) sonrası: silah hedefine `count` atışı kısa aralıkla üst üste ateşler (2026-10-17).
## Sürekli ışın silahları (continuous_beam) atlanır - onlar _fire_at kullanmaz.
## 2026-11-09 (kullanıcı: "Q attığında sonraki 3 saldırısı yakınında bir hedef yoksa gerçekleşmiyor boşa gidiyor"): atış anında
## hedef yoksa atış düşüyordu. Artık hak SAKLANIR (_burst_left), ilk hedef menzile girince kalanlar `gap` arayla atılır
## (_process_burst, _process içinde - ölü/satıcı bölgesi/çalıda bekler). Yeni Q hakkı tazeler, üst üste binmez; ölünce silinir.
var _burst_left: int = 0
var _burst_gap: float = 0.07
var _burst_wait: float = 0.0


## Talon Silah Salvosu (Q) basış anında (2026-11-13, kullanıcı: "Q'nun bonusları ve saldırı hemen aktifleşmiyor, bir süre bekleyip
## aktifleşiyor; basıldığı anda oto saldırı bekleme süresi sıfırlanmalı"): FireTimer'ın wait_time'ı değişince SÜREN tur kısalmaz -
## eski (yavaş) aralığın kalanı bitmeden yeni hız işlemiyordu. Tur basışta sıfırlanır: ilk atış bir sonraki karede, sonrası güncel
## (hızlı) aralıkla. Yay: çekiliş atlanır (ok hemen gergin). Şarjör doluyorsa doldurma sürer (zaten güncel hızla kısalır).
## Işın silahlarında bekleme yok. MP: yalnız kaster zamanlayıcısı - atışın kendisi her zamanki yoldan (mermi/FX yayını) gider.
func reset_attack_cooldown() -> void:
	if continuous_beam or fire_timer == null or is_reloading:
		return
	if draw_before_fire:
		if _draw_ready or not icon_sprite:
			return
		if icon_sprite is AnimatedSprite2D and icon_sprite.sprite_frames and icon_sprite.sprite_frames.has_animation("draw"):
			if icon_sprite.animation_finished.is_connected(_on_draw_finished):
				icon_sprite.animation_finished.disconnect(_on_draw_finished)
			icon_sprite.frame = maxi(0, icon_sprite.sprite_frames.get_frame_count("draw") - 1)
			icon_sprite.pause() ## son karede gergin kalır, bir sonraki atış _start_draw_cycle ile yeniden çeker
		if draw_sound and draw_sound.playing:
			draw_sound.stop()
		_draw_ready = true
		return
	var gap: float = maxf(0.05, _effective_fire_wait())
	if max_ammo > 0:
		gap = maxf(0.05, _mag_next_gap(gap))
	fire_timer.start(0.01) ## start(süre) wait_time'ı da ezer -> hemen güncel aralığa geri al (taşma bir sonraki turda korunur)
	fire_timer.wait_time = gap


func fire_burst(count: int, gap: float) -> void:
	if continuous_beam or count <= 0:
		return
	_burst_left = maxi(_burst_left, count)
	_burst_gap = maxf(0.0, gap)
	_burst_wait = 0.0 ## ilk atış bir sonraki _process'te (ölü / satıcı bölgesi / çalı kapıları oradan geçer)


## Bekleyen Q atışı için hedef: salvoda baktığı yön (menzilli silah hayalete de ateş eder - mermi kendi çarpışmasıyla vurur);
## yakın dövüş hayalete savrulmaz, gerçek bir yaratık gelene kadar hak bekler.
func _burst_target() -> Node2D:
	if (fire_in_facing_direction or _rim_spin) and icon_sprite:
		var t: Node2D = _make_facing_direction_target()
		if melee and (t == null or not t.has_method("take_damage")):
			return null
		return t
	return _get_target_enemy()


func _process_burst(delta: float) -> void:
	if _burst_left <= 0:
		return
	_burst_wait -= delta
	while _burst_left > 0 and _burst_wait <= 0.0:
		var t: Node2D = _burst_target()
		if t == null:
			_burst_wait = 0.0 ## hedef yok: hak saklanır, her karede yeniden bakılır
			return
		_fire_at(t)
		_burst_left -= 1
		_burst_wait += _burst_gap
		if _burst_gap <= 0.0:
			_burst_wait = 0.0


## _fire_at_delayed(echo = true) sürerken açık - _fire_at mermiyi ikizden ve turkuaz çıkarır.
var _elara_echo_shot: bool = false


## _player_stat() sayısal (float) dönüyor - bool bir
## bayrağı (ör. elara_double_fire_active) okumak için ayrı, tip-güvenli bir
## yardımcı.
func _player_flag(stat_name: String) -> bool:
	var parent := get_parent()
	if parent and stat_name in parent:
		return bool(parent.get(stat_name))
	return false

## Tabanca: aynı hedefe her isabette hedefin üzerinde bir "yük" (mark)
## biriktirir - her yük o hedefe verilen hasarı %1 arttırır, isabet başına
## +1 yük (20 saniye boyunca isabet almazsa yük sıfırlanır - bkz. enemy.gd
## apply_mark_stack/get_mark_damage_mult). Bu değer, o hedefte birikebilecek
## AZAMİ yük sayısını (=yüzde tavanını, 1 yük = %1) belirler - tier'e göre
## büyür (bkz. player.gd _apply_tabanca_tier). 0 = bu silah mark uygulamaz
## (diğer tüm silahler).
var mark_max_stacks: int = 0

## Hançer: her saldırıda düşmanda "kanama yükü" bırakır - bleed_stacks_per_hit
## kadar yük eklenir (bleed_max_stacks'e kadar, aşmaz), her yük saniyede bir
## bleed_tick_damage_per_stack kadar hasar verir (bkz. enemy.gd apply_bleed).
## bleed_max_stacks = 0 -> bu silah kanama uygulamaz (diğer tüm silahler).
var bleed_tick_damage_per_stack: float = 0.0
var bleed_stacks_per_hit: int = 1
var bleed_max_stacks: int = 0

## Pençe: SADECE bu silahın kendi hasarından can çalar - oyuncunun genel
## lifesteal_percent/on_damage_dealt pasifinden (bkz. player.gd, kart/eşya
## can çalması) TAMAMEN bağımsız, ayrı bir silaha-özel yüzde. Ön-mitigasyon
## (zırhtan ÖNCEKİ) final_damage üzerinden hesaplanır - enemy.take_damage()'ı
## mitigasyon SONRASI değeri geri döndürecek şekilde değiştirmek çok daha
## invaziv olacağı için bilinçli bir basitleştirme (bkz. Pençeler
## Özellikleri.txt). 0 = bu silah can emmez (diğer tüm silahler).
## Kullanıcı isteği: "Pençenin can çalması can emme olarak gösterilecek ve
## hesaplanacak, yani verilen hasarın %'liği olarak can yenileyecek" - bu alan
## artık ("Can Emme") verilen hasarın YÜZDESİ (0.011 = %1.1): her isabette
## hasar * lifesteal_percent kadar can yenilenir (bkz. _apply_weapon_lifesteal).
## Alan adı (lifesteal_percent) player.gd/weapon_select/tooltip'lerle uyum için
## korundu, sadece anlamı olasılıktan hasar-yüzdesine döndü.
var lifesteal_percent: float = 0.0

## Tüfeğin delici mermisi: birincil hedeften SONRA bu kadar EK düşmana daha
## çarpar (0 = delmez, diğer tüm silahler), her ek isabette hasar
## pierce_damage_percent'e düşer (birincil hedef her zaman TAM hasar alır) -
## bkz. projectile.gd.
@export var pierce_count: int = 0
@export var pierce_damage_percent: float = 0.3
## Efekt sprite'ı saldırı yönüyle tam örtüşmeyebilir (ör. Tabanca'nın
## efekti "sağa 90°" düzeltme istiyor) - saldırı yönüne eklenen sabit bir
## düzeltme açısı (radyan).
@export var muzzle_flash_rotation_offset: float = 0.0

## Yakın dövüş modu: mermi yerine anında pençe vuruşu - hedefe
## tam hasar, hedefin çevresindeki düşmanlara (melee_aoe_radius içinde) hafif
## alan hasarı uygulanır ve savuruş efekti (fx_slash.gd) çizilir.
@export var melee: bool = false
@export var melee_aoe_radius: float = 60.0
@export var melee_aoe_damage_percent: float = 0.5
## Ana hedefe uygulanan hasar kaç parçaya bölünüp art arda verilecek (ör.
## Assasin Çocuk: 1 yerine 3 - "-30" yerine sırayla "-10","-10","-10").
## 1 = eski davranış, tek seferde tam hasar.
@export var melee_hit_segments: int = 1
@export var melee_hit_segment_delay: float = 0.1 ## parçalar arası saniye

## Yaratığa isabet edince çıkan isabet görseli - ör. Uzunkılıç için
## "İsabet 2", Topuz/Pençe için kan efekti (bkz. "isabet halinde efektler"
## klasörü, Ne neye uygulanacak.txt). "" /null olan tüm diğer silahlerde
## no-op, mevcut savuruş efektine (_spawn_slash_fx) hiç dokunmaz.
## GÜNCELLEME (kullanıcı düzeltmesi): ilk denemede bu efekt yanlışlıkla
## _spawn_slash_fx ile AYNI "silahın SAVURULDUĞU nokta" formülünü
## kullanıyordu - kullanıcı bunu düzeltti: "isabet halinde efektleri silah
## efektlerinden bağımsız ve ayrıdır, onlar yaratıkların üzerinde çıkarlar...
## yaratığın üstünde görünmeleri gerekiyor kılıcı takip etmeleri değil."
## Artık _spawn_melee_hit_fx, savuruş efektinden TAMAMEN BAĞIMSIZ olarak
## doğrudan hedefin (yaratığın) o anki gerçek konumunu (target_pos_at_attack)
## kullanır - bkz. _spawn_melee_hit_fx, çağrı yeri (_fire_at).
@export var hit_impact_scene: PackedScene
## Kullanıcı bildirimi: "çok ufak olmuş kılıçla topuzun isabet halinde
## efekti" - bu efektlerin sahneleri (fx_hit_slash_streak.tscn/
## fx_hit_blood_1.tscn) menzilli silahlerle (Tüfek/Bumerang) PAYLAŞILIYOR,
## o yüzden paylaşılan sahnenin taban ölçeğini büyütmek onları da büyütürdü.
## Bunun yerine SADECE bu silahin isabet efektine uygulanan ayrı bir çarpan -
## 1.0 (varsayılan, diğer tüm silahlerde) hiçbir şeyi değiştirmez.
@export var hit_impact_scale_mult: float = 1.0
## BULUNAN GERÇEK BUG (kullanıcı: "kılıcın saldırı animasyonu ve efekti ayrı
## yerlerde... hedefin üzerine gidip vurması gerekiyor"): isabet efekti
## sprite'ları (İsabet 2/mini kan efektleri) kendi 128x64 / 32x32 tuvalleri
## İÇİNDE ORTALANMIŞ DEĞİL - piksel analizi gösterdi ki içerik kareden kareye
## sabit bir açıda (aşağı-soldan yukarı-sağa) kayıyor, yani efekt HER ZAMAN
## aynı sabit yönde "savruluyormuş" gibi görünüyordu, gerçek saldırı yönünden
## TAMAMEN BAĞIMSIZ (rotasyon hiç ayarlanmıyordu). Bu yüzden kılıç örneğin
## aşağıya doğru vursa bile efekt hep yukarı-sağa doğru "kayıyordu" - ikon
## doğru yerde ama efekt yanlış YÖNDE göründüğü için "ayrı yerdeymiş" gibi
## algılanıyordu. Radyan cinsinden, silahın gerçek saldırı yönüne (direction.
## angle()) eklenen bir düzeltme açısı - piksel-tabanlı bir TAHMİN (görsel
## olarak doğrulanamadı, gerekirse ince ayar istenebilir). 0.0 (varsayılan,
## diğer tüm silahlerde) hiçbir şeyi değiştirmez.
@export var hit_impact_rotation_offset: float = 0.0

## Yakın dövüş ikonunun "dinlenme" (saldırı dışı) rotasyonu, derece cinsinden.
## Bıçak/Pençe'nin sanatı zaten dikey/yukarı bakan çizildiği için varsayılan
## 0° onlarda hiçbir şeyi değiştirmiyor. Uzunkılıç/Topuz'un sanatı YATAY
## çizili (uç sağa bakıyor) - kullanıcı bildirimi: "kılıç ve topuz yan
## duruyor, dik durmasını istiyorum kafanın üstündeyken" - bu iki silahte
## -90 verilerek uç yukarı baksın diye düzeltiliyor. SADECE dinlenme
## pozundaki rotasyonu etkiler; sprite_forward_angle_deg (saldırı yönü
## hesaplaması, _do_melee_swing) hâlâ ORİJİNAL (döndürülmemiş) sanata göre
## kalibreli, ona hiç dokunulmuyor.
@export var melee_icon_rest_rotation_deg: float = 0.0

## Sınıf ayrımı: yakıncı (melee) silahlar menzil kartlarından bu katsayı
## kadar etkilenir (+60 menzil kartı pençeye yalnızca +21 verir). Menzil
## büyüdükçe savuruş efekti de aynı oranda büyür (_spawn_slash_fx).
const MELEE_RANGE_BONUS_FACTOR := 0.35

## _do_melee_swing (ikon) ve _spawn_slash_fx (efekt) ikisi de bu değeri
## kullanır ki "Z" çizen savuruşun ikonun SON sıçradığı noktasıyla efektin
## belirdiği nokta HER ZAMAN birebir örtüşsün. Kullanıcı bildirimi: "hasar
## verme efekti silahın SAVURULDUĞU yerde olması gerekiyor, direkt yaratığın
## üzerinde değil" - efekt eskiden bu zigzag kaymasını (bkz. _melee_final_
## swing_offset) hiç hesaba katmıyordu, ikon 24px yana sıçrarken efekt tam
## ortada (kaymasız) kalıyordu, bu yüzden ikisi görsel olarak kopuk dururdu.
const MELEE_ZIGZAG_SPREAD := 24.0

## Menzilli (projectile) mermi görselinin ince ayarı - karaktere özel sprite
## kullanan mermilerde (ör. Büyücü Kız'ın kuyruklu yıldızı) sprite'ın çizili
## "ucu" saldırı yönüyle tam örtüşmeyebilir; rotation_offset bunu düzeltir.
## scale_mult mermi görselini büyütüp küçültür. İkisi de Characters.DEFS'ten
## (ve varsa CombatTuning'den) player.gd tarafından ayarlanır.
@export var ranged_projectile_rotation_offset: float = 0.0
@export var ranged_projectile_scale_mult: float = 1.0
## Yakın dövüş savuruş efektinin genel büyüklük çarpanı (menzil büyümesinden
## bağımsız, sabit bir ince ayar - bkz. CombatTuning debug paneli).
var melee_slash_fx_scale_mult: float = 1.0

## The following only apply to weapons that have a visible "Icon" sprite
## child (staves bought from the shop) - the base weapon has no sprite and
## just ignores all of it.
## All weapon icons fan out above the character like rays from a pivot point
## sitting just above the overhead health/shield bar (which sits at y = -92,
## see overhead_bar.gd). Player re-lays out the whole fan (see
## _reposition_weapon_icons) every time a weapon is added, so with 1 weapon
## it sits dead center, with 2+ they spread out evenly and symmetrically.
@export var hover_offset: Vector2 = Vector2(0, -100) ## the fan's pivot point
@export var fan_radius: float = 46.0 ## distance from the pivot to every icon
## Icons are drawn pointing at this angle at rotation 0 (degrees, measured
## the same way Vector2.angle() does), so we know the correction needed to
## make them visually aim at the target. Measured from the actual staff
## icon art (tip vs. handle pixels): both staves point at ~-48.5°.
@export var sprite_forward_angle_deg: float = -48.5
@export var recoil_distance: float = 10.0

## Asalar (fire/lightning) her açıda döndürülse de tuhaf durmuyor - ama
## Tabanca gibi belirgin bir "üst/alt"ı olan ikonlarda sola dönünce silah
## baş aşağı gibi görünüyor. true ise (Tabanca'da açık) sola bakarken ikon
## döndürülmez, bunun yerine yatay aynalanır (flip_h) - sağda hep normal
## halinde, solda hep aynalı görünür, hiçbir zaman "ters" durmaz.
@export var mirror_icon_when_aiming_left: bool = false

## Yay (Bow): atış artık FireTimer'ın kendi zamanlamasından DEĞİL, "çekiliş"
## animasyonunun BİTMESİNDEN tetiklenir - yay tam çekilmeden ok fırlatılamaz.
## _process() her karede _draw_ready true VE bir hedef varsa hemen ateş eder;
## _fire_at() hasar/delme/kritik mantığına hiç dokunulmadan aynen çalışır,
## sadece SONUNDA yeni bir çekiliş döngüsü başlatır (bkz. _start_draw_cycle,
## _on_draw_finished). fire_timer bu modda kullanılmaz (bkz. _on_fire_timer_
## timeout'taki erken çıkış).
@export var draw_before_fire: bool = false
## "draw" animasyonunun DOĞAL (1x hız) süresi - ateş hızı tier/yükseltmeyle
## kısaldıkça (bkz. player.gd _apply_yay_tier) animasyon da orantılı
## hızlandırılır ki TÜM atış döngüsü (çekiliş+atış) her zaman güncel ateş
## hızına denk gelsin (üst sınır draw_anim_speed_scale_max ile aşırı
## hızlanmayı engeller). 0 = hızlandırma yapılmaz.
@export var draw_anim_base_duration: float = 0.0
@export var draw_anim_speed_scale_max: float = 8.0
## DrawSound'un pitch_scale = 1.0 olduğu referans ateş aralığı (saniye) -
## saldırı hızı arttıkça (ateş aralığı kısaldıkça) perde de orantılı yükselir
## ("hızlı atarsa çekiş sesi de hızlı oynar"), üst sınır draw_sound_pitch_
## scale_max ile aşırı tizleşmeyi engeller (ses bu noktada süresinden erken
## kesilip yeniden başlayabilir - normal, döngü ne kadar hızlıysa o kadar sık
## kesilir). 0 = hızlandırma yapılmaz.
@export var draw_sound_base_duration: float = 0.0
@export var draw_sound_pitch_scale_max: float = 3.0
## NOT (kullanıcı bildirimi: "arkada sürekli çalan, benim eklemediğim bir kalkan sesi ... savaşta
## yay kullanırken oluyordu"): weapon_yay.tscn'in DrawSound'u kullanıcının bilerek sildiği
## yay_draw.mp3'ün yerine konmuş 8,95 sn'lik bir "Channel Power Up LOOP" dosyasıydı - her atışta
## baştan başlatılıp savaş boyunca sürekli bir vızıltı gibi çalıyordu. Yayın çekme sesi artık YOK
## (düğüm sahneden kaldırıldı, bu değişken null kalır ve aşağıdaki `if draw_sound` korumaları
## sessizce atlar). Yeni bir çekme sesi eklenecekse KISA (~1 sn altı, döngü olmayan) bir dosya olmalı
## (bkz. tests/test_weapon_sounds_not_long.gd).
@onready var draw_sound: AudioStreamPlayer2D = get_node_or_null("DrawSound")
## Ok görseli çekiliş sırasında yayın üzerinde durur - atış anında gizlenir,
## bir sonraki çekilişte tekrar görünür olur (bkz. weapon_yay.tscn Icon/
## HeldArrow).
@onready var held_arrow: Node2D = get_node_or_null("Icon/HeldArrow")
## Ok'un "draw" animasyonunun HER karesinde (frame_changed) alacağı yerel X
## konumu - ipin gerçekten geriye çekildiği görünsün diye kare kare ölçülmüş
## (draw1..draw5.png piksel analizi: ip ucu x=101,89,77,63,43 -> frame0'a göre
## 0,-12,-24,-38,-58). Boşsa (diğer tüm silahlerde) hiç uygulanmaz, ok sabit
## kalır.
@export var held_arrow_offsets: Array[float] = []
var _draw_ready: bool = false
var _frame_changed_connected: bool = false

## Yayın atış biçimi: her 3. saldırıdan sonra fazladan ok atar - saf formda
## sabit +1 (bkz. player.gd apply_owned_weapon_tier; eski seviye/dönüm noktası
## büyümesi 2026-09-25'te silindi). 0 = kapalı (diğer tüm silahlerde no-op).
var yay_multishot_bonus: int = 0
var _yay_attack_counter: int = 0
const YAY_MULTISHOT_TRIGGER_EVERY := 3
const YAY_MULTISHOT_VISUAL_DELAY := 0.09
## Saf formun ek ok sayısı (player.gd apply_owned_weapon_tier) - bir efsun ek okları kendisi yönetiyorsa
## (Ok Yağmuru, bkz. enchant_behavior.gd overrides_multishot) yay_multishot_bonus 0'a çekilir, efsun kalkınca geri gelir.
var _pure_yay_multishot: int = 0

func set_yay_multishot_bonus(bonus: int) -> void:
	_pure_yay_multishot = max(0, bonus)
	yay_multishot_bonus = 0 if (is_instance_valid(enchant_behavior) and enchant_behavior.overrides_multishot()) else _pure_yay_multishot


## ================================================================ EFSUN (2026-09-25)
## Bu silah kopyasının efsunu (bkz. EnchantDefs, player.gd _apply_enchant_to_weapon). Davranış bu silahın çocuğu olan
## bir Node'dur (scripts/weapon_traits/<id>.gd ya da eski kapalı kartlarda scripts/enchants/<id>.gd, temel: enchant_behavior.gd) - _fire_at/projectile.gd kancalarından çağrılır.
var enchant_behavior: Node = null
const WeaponTraitsScript := preload("res://scripts/weapon_traits/weapon_traits.gd")
var enchant_stats: Dictionary = {}
## Efsunun kendi ek atışları (yelpaze dart, ek ok, halka...) sırasında true - ek atış kendi ek atışını doğurmaz,
## "her N. saldırı" sayaçlarına girmez, yayın çekiliş döngüsünü baştan başlatmaz.
var _enchant_extra_shot: bool = false
var _shot_damage_mult: float = 1.0
var _shot_angle_offset: float = 0.0


func set_enchant(ench: Dictionary) -> void:
	if is_instance_valid(enchant_behavior):
		remove_child(enchant_behavior)
		enchant_behavior.queue_free()
	enchant_behavior = null
	enchant_stats = {}
	## Önceki efsunun değiştirdiği silah özellikleri (yakın dövüş parça sayısı vb.) saf hâline döner.
	for prop in _enchant_orig_props:
		set(prop, _enchant_orig_props[prop])
	_enchant_orig_props.clear()
	if not ench.is_empty():
		enchant_stats = EnchantDefs.resolve(ench, str(get_meta("shop_key", "")))
		## Davranış: silahın kalıcı özelliği scripts/weapon_traits/<id>.gd (2026-10-11 silah koduyla aynı yerde), eski kapalı
		## efsun kartı scripts/enchants/<id>.gd. Özgü script yoksa (tamamen ortak mekaniklerle çalışan) temel sınıf.
		var ench_id: String = str(ench.get("id", ""))
		var path: String = WeaponTraitsScript.script_path(ench_id) if WeaponTraitsScript.is_trait(ench_id) else "res://scripts/enchants/%s.gd" % ench_id
		if not ResourceLoader.exists(path):
			path = "res://scripts/enchant_behavior.gd"
		if not enchant_stats.is_empty():
			var b := Node.new()
			b.set_script(load(path))
			b.name = "EnchantBehavior"
			add_child(b)
			b.setup(self, enchant_stats)
			enchant_behavior = b
	yay_multishot_bonus = 0 if (is_instance_valid(enchant_behavior) and enchant_behavior.overrides_multishot()) else _pure_yay_multishot
	_recompute_attack_range()
	_mag_refresh_capacity() ## Makineli şarjör geliştirmeleri (madde 652)
	## Efsun kademesi parıltısı (bkz. enchant_weapon_glow.gd) - uzak kopyalara main.gd extra["ench_tiers"] ile gider.
	enchant_glow_tier = EnchantGlowScript.tier_for(ench)
	## Demirci geliştirmesi (kademe) stat de verir (2026-10-17): kademe başına hasar + saldırı hızı, kartlar/eşyalarla çarpışır.
	## Final sonrası güçlendirmeler (EnchantDefs.plus_count, sınırsız) kademeyi stat için 5'in üstüne taşır; sanat/parıltı 5'te kalır.
	var stat_tier: int = enchant_glow_tier + EnchantDefs.plus_count(ench)
	set_tier_damage_mult(tier_damage_mult(stat_tier))
	set_shop_fire_rate_mult(tier_fire_rate_mult(stat_tier))
	## Kademe göstergesi = kontür parıltısı (madde 35; madde 402'de Zanaatkâr kademe sanatının yerine geri açıldı) - görünüş
	## (doku) kademeyle DEĞİŞMEZ. Uzak kukla aynı parıltıyı ench_tiers'tan takar (remote_player.gd _apply_enchant_glows).
	if icon_sprite:
		EnchantGlowScript.attach(icon_sprite, enchant_glow_tier)


## Kademe (demirci geliştirmesi, 1-5; 0 = efsunsuz = 1. kademe) başına stat: her basamak (kademe-1) hasara +%10, atış aralığına -%5.
## Kademe 5: hasar x1,40, saldırı hızı ~x1,25. Eski seviye sistemindeki gibi geliştirme silahı gerçekten güçlendirir (2026-10-17, BALANCE_REV 54).
## 5'in üstü = final sonrası sınırsız güçlendirme (2026-10-19, BALANCE_REV 70): hasar aynı doğrusal +%10 (taban), saldırı hızı
## kademe 5 hızının +%5'i kadar artar (atış aralığı bölünür - doğrusal düşüş 21. kademede sıfıra inerdi).
const TIER_DAMAGE_PER_STEP := 0.10
const TIER_FIRE_RATE_PER_STEP := 0.05
const TIER_LINEAR_STEPS := 4 ## kademe 1 -> 5


static func tier_damage_mult(tier: int) -> float:
	return 1.0 + TIER_DAMAGE_PER_STEP * float(maxi(0, tier - 1))


static func tier_fire_rate_mult(tier: int) -> float:
	var steps: int = maxi(0, tier - 1)
	var linear: int = mini(steps, TIER_LINEAR_STEPS)
	return (1.0 - TIER_FIRE_RATE_PER_STEP * float(linear)) / (1.0 + TIER_FIRE_RATE_PER_STEP * float(steps - linear))


const EnchantGlowScript := preload("res://scripts/enchant_weapon_glow.gd")
var enchant_glow_tier: int = 0
const WeaponTierArt := preload("res://scripts/weapon_tier_art.gd")
const WeaponTipScript := preload("res://scripts/weapon_tip.gd")
const StaffTipFxScript := preload("res://scripts/staff_tip_fx.gd") ## asa ucu partikülleri (madde 299)
var _tier_art_key: String = ""
var _fixed_art_applied: bool = false


## Sabit sanatı ikona uygular (bkz. weapon_tier_art.gd; sanatı olmayan silah eski sahne ikonunda kalır). Bir kez, _ready'de:
## ölçek (doku pikseli WORLD_PX dünya px), ileri açı + yakın dövüş dinlenme dönüşü yeni çizime göre; gölge boyu, namlu noktası
## (Icon/Muzzle) ve namlu alevi mesafesi yeni ucun ölçüsüne göre. Demirci kademesi görünüşü DEĞİŞTİRMEZ (kontür parıltısı gösterir).
func _apply_fixed_art() -> void:
	if icon_sprite == null or _tier_art_key == "" or _fixed_art_applied:
		return
	if not WeaponTierArt.set_art(icon_sprite, _tier_art_key):
		return
	_fixed_art_applied = true
	var parent_scale: float = absf((get_parent() as Node2D).scale.x) if get_parent() is Node2D else WeaponTierArt.OWNER_ROOT_SCALE
	icon_sprite.scale = Vector2.ONE * WeaponTierArt.WORLD_PX * WeaponTierArt.size_mult(_tier_art_key) / (maxf(0.01, parent_scale) * _wand_scale_mult())
	_icon_base_scale = icon_sprite.scale
	sprite_forward_angle_deg = WeaponTierArt.FORWARD[_tier_art_key]
	if WeaponTierArt.REST.has(_tier_art_key):
		melee_icon_rest_rotation_deg = WeaponTierArt.REST[_tier_art_key]
	_icon_pixel_size = _measure_icon_pixel_size()
	if icon_sprite is Sprite2D:
		var tip: Vector2 = WeaponTipScript.tip_in_icon(icon_sprite, sprite_forward_angle_deg)
		if muzzle:
			muzzle.position = tip
		if muzzle_flash_offset > 0.0:
			muzzle_flash_offset = tip.length() * WeaponTierArt.WORLD_PX * WeaponTierArt.size_mult(_tier_art_key)


## Çizili namlu ucu (dünya) - fire_from_barrel_tip silahlarında ateş ve mermi buradan çıkar.
func _barrel_tip_global() -> Vector2:
	if icon_sprite is Sprite2D and (icon_sprite as Sprite2D).texture != null:
		return WeaponTipScript.tip_global(icon_sprite as Sprite2D, sprite_forward_angle_deg)
	return global_position


## _update_hover_follow'daki asa çarpanı (silah kökü ölçeği = sahip ölçeği x bu x form çarpanı).
func _wand_scale_mult() -> float:
	var is_wand: bool = _type_src.containsn("arcane") or _type_src.containsn("fire") or _type_src.containsn("lightning") or _type_src.containsn("buz")
	if not is_wand:
		return 1.0
	return 0.255 if _is_arcane else 0.3


## Efsunun değiştirdiği silah özellikleri - efsun değişince/kalkınca geri yüklenir (bkz. set_enchant).
var _enchant_orig_props: Dictionary = {}


func set_enchant_prop(prop: String, value: Variant) -> void:
	if not _enchant_orig_props.has(prop):
		_enchant_orig_props[prop] = get(prop)
	set(prop, value)


## Efsun ek atışı: hedefe doğru (+ açı), hasar çarpanıyla, gecikmeli olabilir. Hedef bu arada ölürse no-op.
func fire_enchant_shot(target: Node2D, delay: float, dmg_mult: float = 1.0, angle: float = 0.0) -> void:
	if delay > 0.0:
		await get_tree().create_timer(delay).timeout
		if not is_instance_valid(self) or not is_inside_tree():
			return
	if not is_instance_valid(target) or target.get("is_dead") == true:
		return
	var prev_extra: bool = _enchant_extra_shot
	_enchant_extra_shot = true
	_shot_damage_mult = dmg_mult
	_shot_angle_offset = angle
	_fire_at(target)
	_enchant_extra_shot = prev_extra
	_shot_damage_mult = 1.0
	_shot_angle_offset = 0.0


## POMPALI SAÇMALARI (madde 448, özellik Dip Atış - scripts/weapon_traits/dip_atis.gd): asıl atış 1 saçmadır; bu fonksiyon
## geri kalanları aynı hedefe doğru açılı atar. Hasar/kritik/kalkan delme ASIL atıştan alınır (_last_shot_*: tüm salvo tek vuruş
## sayılır, kritik salvo başına bir kez atılır) - fire_enchant_shot gibi yeniden _fire_at çağırmaz: namlu ateşi, kovan, geri tepme,
## ses ve ağ "weapon_fire" yayını salvo başına BİR kez (asıl atışta) kalır; her saçma yalnız mermi sahnesidir (uzak kopya için
## broadcast_projectile). angles: asıl atış yönünden sapma (radyan).
var _last_shot_damage: float = 0.0
var _last_shot_crit: bool = false
var _last_shot_shield_pen: float = 0.0


func fire_pellets(target: Node2D, angles: Array, dmg_mult: float = 1.0) -> void:
	if projectile_scene == null or not is_inside_tree() or get_tree().current_scene == null:
		return
	if not is_instance_valid(target) or _last_shot_damage <= 0.0:
		return
	## Asıl atışla AYNI yön (namlunun baktığı yön, madde 549 ek) - saçmalar onun etrafında koni açar.
	var base_dir: Vector2 = _last_shot_dir if _last_shot_dir != Vector2.ZERO else (target.global_position - global_position).normalized()
	var char_scale: Vector2 = Vector2.ONE
	var owner_char: Node = get_parent()
	if owner_char is Node2D:
		char_scale = (owner_char as Node2D).scale
	for a in angles:
		var dir: Vector2 = base_dir.rotated(float(a))
		var proj = projectile_scene.instantiate()
		get_tree().current_scene.add_child(proj)
		proj.global_position = global_position
		proj.direction = dir
		if "face_direction" in proj and proj.face_direction:
			proj.rotation = dir.angle() + ranged_projectile_rotation_offset
		if ranged_projectile_scale_mult != 1.0:
			proj.scale *= ranged_projectile_scale_mult
		proj.scale *= char_scale
		proj.damage = _last_shot_damage * dmg_mult
		proj.is_crit = _last_shot_crit
		proj.shield_pen_percent = _last_shot_shield_pen
		if "knockback_force" in proj:
			proj.knockback_force = _player_stat("knockback_force")
		if "source_weapon" in proj:
			proj.source_weapon = self
		if "slow_percent" in proj:
			proj.slow_percent = _player_stat("item_enemy_slow_percent")
		if NetworkManager.is_multiplayer_active:
			NetworkManager.broadcast_projectile.rpc(projectile_scene.resource_path, global_position, dir,
				float(proj.get("speed")) if "speed" in proj else 0.0, proj.scale, Vector2.ZERO, multiplayer.get_unique_id(), {})


## Efsunun bir noktadan doğurduğu mermi (Tam Çekiş'in bölünen okları) - mevcut mermi sahnesiyle, bu silahın isabet
## kancalarıyla ve uzak oyunculara yayınla. exclude: doğduğu noktadaki düşman(lar)a tekrar çarpmasın.
## Ertelenir: genelde bir merminin body_entered sinyali içinden çağrılıyor, fizik sorguları sırasında yeni Area2D
## eklemek "Can't change this state while flushing queries" hatası verir (efsun duman testinde yakalandı).
func spawn_enchant_projectile(from_pos: Vector2, dir: Vector2, dmg: float, exclude: Array = [], look: Dictionary = {}, metas: Dictionary = {}) -> void:
	call_deferred("_spawn_enchant_projectile_now", from_pos, dir, dmg, exclude, look, metas)


func _spawn_enchant_projectile_now(from_pos: Vector2, dir: Vector2, dmg: float, exclude: Array, look: Dictionary, metas: Dictionary) -> Node2D:
	if not projectile_scene or not is_inside_tree() or get_tree().current_scene == null:
		return null
	var proj = projectile_scene.instantiate()
	get_tree().current_scene.add_child(proj)
	proj.global_position = from_pos
	proj.direction = dir.normalized()
	if "face_direction" in proj and proj.face_direction:
		proj.rotation = dir.angle() + ranged_projectile_rotation_offset
	var owner_char: Node = get_parent()
	if owner_char is Node2D:
		proj.scale *= (owner_char as Node2D).scale
	proj.damage = dmg
	proj.is_crit = false
	if "source_weapon" in proj:
		proj.source_weapon = self
	if "_hit_bodies" in proj:
		for e in exclude:
			if is_instance_valid(e):
				proj._hit_bodies.append(e)
	for m in metas:
		proj.set_meta(m, metas[m])
	if not look.is_empty():
		EnchantFx.apply_projectile_look(proj, look)
	if NetworkManager.is_multiplayer_active:
		NetworkManager.broadcast_projectile.rpc(projectile_scene.resource_path, from_pos, proj.direction,
			float(proj.get("speed")) if "speed" in proj else 0.0, proj.scale, Vector2.ZERO, multiplayer.get_unique_id(), _net_look(look))
	return proj


## Kasterde YÖNÜ DEĞİŞEN mermi (efsun sekmesi - enchant_behavior._projectile_follow_up): uzak kopya ilk düşmanda biter,
## sekme noktasından yeni yöne yeni bir GÖRSEL kopya çıkar. Kopya içinde doğduğu düşmanı delip geçsin diye look "pierce"
## +1 (projectile.gd visual_pierce). 2026-09-30 çok oyunculu silah senkron analizi: eskiden uzak kopya sekmeyi hiç
## görmeden düz uçup düşmanların içinden geçiyordu (Seken Mermiler).
func broadcast_projectile_redirect(proj: Node2D, dir: Vector2, look: Dictionary) -> void:
	if not NetworkManager.is_multiplayer_active or projectile_scene == null or not is_instance_valid(proj):
		return
	var lk: Dictionary = look.duplicate()
	lk["pierce"] = int(lk.get("pierce", 0)) + 1
	NetworkManager.broadcast_projectile.rpc(projectile_scene.resource_path, proj.global_position, dir.normalized(),
		float(proj.get("speed")) if "speed" in proj else 0.0, proj.scale, Vector2.ZERO, multiplayer.get_unique_id(), _net_look(lk))


## Uzak kopyaya giden görünüm: "scale" zaten proj_scale ile gidiyor (iki kez çarpılmasın).
static func _net_look(look: Dictionary) -> Dictionary:
	if not look.has("scale"):
		return look
	var d: Dictionary = look.duplicate()
	d.erase("scale")
	return d


## projectile.gd isabetinden (bkz. orada) - efsun davranışına iletir.
func enchant_on_projectile_hit(proj: Node2D, body: Node, dmg: float, is_primary: bool) -> void:
	if is_instance_valid(enchant_behavior):
		enchant_behavior.on_hit(body, dmg, is_primary, proj)


func on_enchant_skill_used() -> void:
	if is_instance_valid(enchant_behavior):
		enchant_behavior.on_skill_used()


## ================================================================ BÜYÜCÜ KIZ PASİFİ "Büyü Dalgası" (2026-10-04)
## Kullanıcı isteği: "her yetenek kullandığında silahları aniden sertçe ileri itilip aynı anda atış yaparak verdikleri sonraki
## atışın hasarını %30 arttırır. (saldırı hızı bekleme süresi sıfırlanır ve aniden ateş ederler)". player.gd _buyucu_on_skill_used
## her silahta arcane_surge çağırır: güçlendirme BEKLEYEN bir çarpan olarak durur ve bir sonraki ASIL atışta (efsun ek atışları
## hariç) tüketilir (_take_surge_mult) - hemen ateş edilebiliyorsa (hedef var, şarjör/bumerang/ölü/satıcı engeli yok) FireTimer
## baştan kurulup o an ateşlenir; edilemiyorsa güçlendirme ilk fırsattaki atışa kalır. Işın silahında bir sonraki tik hemen
## atılır. Görsel: SİLAHIN KENDİSİNDE animasyon YOK (2026-11-11, kullanıcı: "silahları animasyon oynatıyordu, onu kaldır" - eski sert
## geri tepme / mor parlama / kıvılcım silindi; silah normal atışının geri tepmesiyle ateş eder). Pasif yine görünür: karakterin
## ayağından mor dalga (player.gd _buyucu_on_skill_used) + güçlendirilmiş mermi (BuyucuFx.style_surge_projectile).
var _surge_pending_mult: float = 1.0
## O an işlenen atış güçlendirilmiş mi (mermi görünümü için - _fire_at içinde kurulur).
var _surge_shot: bool = false


func arcane_surge(dmg_mult: float) -> void:
	_surge_pending_mult = maxf(_surge_pending_mult, dmg_mult)
	var owner_node: Node = get_parent()
	if owner_node == null or owner_node.get("is_dead") == true or owner_node.get("is_downed") == true 			or owner_node.get("is_in_merchant_zone") == true or not can_process():
		return
	var target: Node2D = _get_target_enemy() if continuous_beam else 			(_make_facing_direction_target() if ((fire_in_facing_direction or _rim_spin) and icon_sprite) else _get_target_enemy())
	if continuous_beam:
		## Kilitli bir hedef varsa bir sonraki karede tik atılır (_process_continuous_beam; kilit yoksa kilitlenince hemen).
		_beam_tick_timer = 0.0
		return
	if is_reloading or (single_active_projectile and _projectiles_in_flight > 0) or target == null:
		return ## ateş edilemiyor (şarjör doluyor / bumerang havada / hedef yok): güçlendirme ilk fırsattaki asıl atışa kalır
	if fire_timer and not draw_before_fire:
		fire_timer.start() ## saldırı bekleme süresi sıfırlanır - bir sonraki normal atış tam aralık sonra
	_fire_at(target)
	_item_on_attack(target)
	_mag_spend() ## şarjör (madde 296): güçlendirilmiş atış da bir tetik


## Bekleyen güçlendirmeyi tüketir (asıl atışlarda - efsun ek atışları çarpanı paylaşmaz).
func _take_surge_mult() -> float:
	if _surge_pending_mult <= 1.0 or _enchant_extra_shot:
		return 1.0
	var m: float = _surge_pending_mult
	_surge_pending_mult = 1.0
	BalanceLogScript.on_util("s:buyucu_pasif", "surge", 1.0) ## Shift ipucu "BU OYUNDA": güçlendirilmiş atış sayısı
	return m


func on_enchant_event(event: String, data: Dictionary) -> void:
	if is_instance_valid(enchant_behavior):
		enchant_behavior.on_event(event, data)


func _enchant_aoe_mult() -> float:
	return enchant_behavior.aoe_mult() if is_instance_valid(enchant_behavior) else 1.0


## Her gerçek ok atışından sonra çağrılır (hem draw_before_fire modundaki
## _process() dalından hem de - ileride gerekirse - _on_fire_timer_timeout'tan)
## - 3 atışta bir, dönüm noktasına göre büyüyen sayıda fazladan ok fırlatır.
func _process_yay_multishot_passive(target: Node2D) -> void:
	if yay_multishot_bonus <= 0 or not target or not is_instance_valid(target):
		return
	_yay_attack_counter += 1
	if _yay_attack_counter < YAY_MULTISHOT_TRIGGER_EVERY:
		return
	_yay_attack_counter = 0
	## Efsun ek atışı olarak (bkz. fire_enchant_shot): efsun sayaçlarına girmez, çekiliş döngüsünü baştan başlatmaz.
	for i in range(yay_multishot_bonus):
		fire_enchant_shot(target, YAY_MULTISHOT_VISUAL_DELAY * float(i + 1))

var rage_multiplier: float = 1.0
var fire_rate_multiplier: float = 1.0
## #56 DÜZELTME (Talon ULTİ "Devleşme"): "saldırılarının vuruş alanı (menzil
## değil) 2 katına çıkar" - melee_range'e (silahın hedef ARAMA menzili)
## DOKUNULMUYOR, sadece isabet alanının (melee_aoe_radius) etrafındaki
## sıçrama yarıçapı bu çarpanla büyütülüyor. rage_multiplier/fire_rate_
## multiplier ile AYNI desen: varsayılan 1.0, beceri bitince player.gd
## _end_skill_effects() tarafından geri 1.0'a çekilir.
var aoe_radius_multiplier: float = 1.0
var _fan_angle_deg: float = 0.0
var _icon_flipped: bool = false

## Base stats as configured on the scene, captured before any level-up bonus
## is layered on top - lets every weapon (base + bought staves) benefit from
## the same upgrade cards instead of only the base weapon.
var _base_attack_range: float = 0.0
var _base_damage: float = 0.0
var _base_fire_rate: float = 0.0
var _base_crit_chance: float = 0.0
var _base_crit_damage: float = 0.0

## Shop-bought staves (fire_staff/lightning_staff) also have their own shop
## level (1-30, separate from the shared level-up cards) - these two combine
## with the card bonus above so both systems stack instead of overriding
## each other. See set_shop_damage_bonus / set_shop_fire_rate_mult.
var _card_damage_bonus: float = 0.0
var _shop_damage_bonus: float = 0.0
var _card_fire_rate_mult: float = 1.0
var _shop_fire_rate_mult: float = 1.0

## "Saldırı gücü" (oyuncunun topladığı Hasar kartlarının toplamı,
## player.damage_bonus) bu silahın hasarına ne oranda yansır - varsayılan 1.0
## (=%100, herkesin aldığı normal pay, davranış hiçbir mevcut silahte
## değişmez). Tüftüf gibi bazı silahlerde bu oran özel olarak düşürülür (bkz.
## tüftüf özellikleri.txt "%50 saldırı gücü", player.gd _apply_tuftuf_tier).
## Kullanıcı isteği: "her silahın saldırı gücü oranını %10 azalt VE silahların
## başlangıç hasarlarını kaldır" - her silah sahnesinde bu oran ×0.9 edildi
## VE kendi sabit "damage" (başlangıç/taban) değeri 0'a çekildi (bkz. aşağıdaki
## _base_damage). Oyuncunun KENDİ taban "Hasar" statı (player.gd damage_bonus,
## varsayılan 10.0) buna dahil DEĞİL, o hâlâ bu oran üzerinden tam olarak
## yansıyor - yani silahsız/kartsız bir karakter hâlâ hasar verir, sadece
## silahın KENDİNE ÖZGÜ ekstra sabit hasarı kalktı.
@export var card_damage_bonus_ratio: float = 1.0

## Tier/dükkan seviyesinden gelen ÇARPIMSAL hasar bonusu (ör. Arcane
## Asası'nın dönüm noktası bonusları: tier 3/5/7/10'da +%8, kümülatif) -
## toplamsal _shop_damage_bonus YETMEZ çünkü bu çarpan card_damage_bonus'u
## (saldırı gücü payını) da kapsamalı. Varsayılan 1.0 = hiçbir etkisi yok,
## diğer tüm silahlerde davranış değişmez - bkz. set_tier_damage_mult().
var _tier_damage_mult: float = 1.0

@onready var fire_timer: Timer = $FireTimer
## Sprite2D (çoğu silah) VEYA AnimatedSprite2D (Yay - çekiliş animasyonu için)
## olabildiğinden artık türü sabitlenmemiş - kullanılan tüm üyeler (.texture
## hariç, o zaten tier_icon_textures boşken hiç çağrılmıyor) ikisinde de ortak.
@onready var icon_sprite = get_node_or_null("Icon")
var shadow_sprite: Sprite2D
var _icon_base_scale: Vector2 = Vector2.ONE
var _punch_tween: Tween = null
## Ikonun dokudan okunan GERÇEK (width, height) piksel boyutu - gölgenin
## silahın GERÇEK ŞEKLİNE göre (ince silah -> ince gölge, yuvarlak/kalın
## silah -> daha yuvarlak gölge) uzayıp genişlemesi için ikisi de saklanıyor,
## sadece genişlik yetmiyor (bkz. kullanıcı isteği: "bazı silahlar çok ince
## bazıları kalın veya yuvarlak").
var _icon_pixel_size: Vector2 = Vector2(64.0, 64.0)


## icon_sprite Sprite2D VEYA AnimatedSprite2D olabilir - ikisinde de dokunun
## gerçek (width, height) piksel boyutunu okur (yoksa 64x64 varsayılana düşer).
## ÖNEMLİ: tüm silah ikonları KARE (250x250 / 200x200) tuvaller üzerine
## çizilmiş - tuvalin tam boyutunu kullanmak "ince kılıç" ile "yuvarlak
## topuz"u AYNI (kare) oranda gösterirdi (kullanıcı isteği: "bazı silahlar
## çok ince bazıları kalın veya yuvarlak" - bunu yansıtmak için tuvalin
## KENDİSİ değil, içindeki GERÇEK GÖRÜNÜR (şeffaf olmayan) piksel alanının
## sıkı sınır kutusu (get_used_rect) ölçülüyor).
func _measure_icon_pixel_size() -> Vector2:
	var tex: Texture2D = null
	if icon_sprite is Sprite2D and icon_sprite.texture:
		tex = icon_sprite.texture
	elif icon_sprite is AnimatedSprite2D and icon_sprite.sprite_frames:
		var anim_name: StringName = icon_sprite.animation
		if anim_name != &"" and icon_sprite.sprite_frames.has_animation(anim_name):
			tex = icon_sprite.sprite_frames.get_frame_texture(anim_name, icon_sprite.frame)
	if not tex:
		return Vector2(64.0, 64.0)
	var img: Image = tex.get_image()
	if img:
		var used: Rect2i = img.get_used_rect()
		if used.size.x > 0 and used.size.y > 0:
			return Vector2(used.size)
	return tex.get_size()


## Optional marker placed at the icon's visual tip (e.g. the wand's end) so
## hitscan effects originate from there instead of the icon's center.
@onready var muzzle: Node2D = get_node_or_null("Icon/Muzzle")


## Arcane Asası: sadece asa ölçeği/ikonu için tür bayrağı. Eski pasifler (canı %30 altına %30 infaz, etrafta ölen
## düşmanlarla stacklenen 10'lu patlama) 2026-09-26'da silindi - kullanıcı isteği: "silahlarda sadece statlar kalsın".
var _is_arcane: bool = false
## Uzunkılıç: 2026-09-26'dan beri etrafta DÖNMEZ, hedefe savrulan bir yakın dövüş silahı (kullanıcı isteği: "artık
## etrafımızda dönmesi yerine hedeflediği düşmana doğru savurulsun") - savuruşun konum/zaman matematiği ve hilal efekti
## scripts/sword_swing_math.gd'de TEK yerde (remote_player.gd aynı dosyayı çağırır).
var _is_uzunkilic: bool = false
## Kılıcın saldırı gücü oranı (nerf notu: _ready). Süpürülen alandaki ikincil hedeflerin hasar yüzdesi player.gd UZUNKILIC_AOE_PERCENT'te.
const SWORD_AP_RATIO := 1.2
const SwordSwingMath := preload("res://scripts/sword_swing_math.gd")
const SalvoStrikeMath := preload("res://scripts/salvo_strike_math.gd") ## Talon E zincir ucu vuruş animasyonu (kukla remote_player.gd de kullanır)
const SwordHitFxScene := preload("res://scenes/fx_sword_hit.tscn")
## Bıçak "Kıvılcım Saplama" (madde 231): zikzak + boyalı X yerine üç saplama, hasar temas anlarında (bkz. _start_dagger_stab).
var _is_dagger: bool = false
const DaggerStabMath := preload("res://scripts/dagger_stab_math.gd")
## Topuz "Yer Sarsıntısı" (madde 235): yana park + turuncu halka yerine kaldır-indir, pişmiş yer/üst efekt, hasar temasta (bkz. _start_topuz_slam).
var _is_topuz: bool = false
const TopuzSlamMath := preload("res://scripts/topuz_slam_math.gd")
## Tırpan (eski Pençe, anahtar "pence") "Kara Hasat" (madde 512): saptan dönen 260 derecelik biçme + hayalet bıçak, pişmiş iz/üst/yer
## efekti, iki hasar parçası temas anlarında (bkz. _start_tirpan_reap; madde 237 Kanca Çekiş + pence_hook_math.gd silindi).
var _is_pence: bool = false
const TirpanReapMath := preload("res://scripts/tirpan_reap_math.gd")
## Mızrak "Işık Hattı" (madde 305): düz saplama, hattaki herkese tam hasar (hedef + arkasındakiler); özellik Cirit her N. saplamada
## mızrağı fırlatır (bkz. _start_mizrak_thrust, scripts/mizrak_thrust_math.gd, scripts/weapon_traits/cirit.gd).
var _is_mizrak: bool = false
const MizrakThrustMath := preload("res://scripts/mizrak_thrust_math.gd")
## Mızrak menzili (saplama hattı ayrıca hedefin 80 px gerisine uzanır - MizrakThrustMath.LINE_X1).
const MIZRAK_RANGE := 150.0
## Kalkan "Hayalet Kalkan" (madde 338): ikon DÖNMEZ, yüzü baktığı yöne dönük görünüş seçilir (8 yön); geniş darbe, önündeki
## herkese tam hasar + itme; özellik Siper hasarı/itmeyi güçlendirir (bkz. _start_kalkan_bash, scripts/kalkan_bash_math.gd,
## scripts/weapon_traits/siper.gd).
var _is_kalkan: bool = false
## Yin Yang Kitabı (madde 334): havada DİK durur (açık sayfalar okunsun), nişanla dönmez; kukla remote_player.gd "upright" meta'sı.
var _is_yinyang: bool = false
const YinYangBookScript := preload("res://scripts/yinyang_book.gd")
const KalkanBashMath := preload("res://scripts/kalkan_bash_math.gd")
const KalkanGuard := preload("res://scripts/kalkan_guard.gd") ## siper duruşu: menzilli atışları bloklar (madde 685)
## Üstüne gelen en yakın atışın yönü (sahibten atışa; ZERO = tehdit yok). Menzilde düşman yoksa kalkan buna döner ve gizliyse çıkar.
var _kalkan_threat: Vector2 = Vector2.ZERO
const KALKAN_RANGE := 110.0
## "Yarı saldırı hızı" kuralı (kalkan için yazıldı 2026-10-20 madde 340, kalkanda GERİ ALINDI madde 342; Yin Yang Kitabı'nda da kullanıcı isteğiyle
## geri alındı, madde 334 - şu an HİÇBİR silah çağırmıyor, sabit + kalkan_softened_wait ileride gerekirse diye duruyor):
## taban + demirci kademesinden hızlı her şey (kart/eşya/yetenek/efsun hızlanması) bu oranda işler (+%100 -> +%50). Bkz. kalkan_softened_wait.
const KALKAN_HASTE_EFFECT := 0.5


## Silah TÜRÜ tespiti için kaynak metin. BUG DÜZELTMESİ (kullanıcı bildirimi 2026-09-24: "saldırı hızı yükseltmeme rağmen
## azaldı / atış hızı ve saldırı hızı farklı algılanıyor" araştırmasında ölçüldü): tür eskiden düğüm ADINDAN ("WeaponYay"
## vb.) çıkarılıyordu, ama aynı silahın dükkandan alınan İKİNCİ kopyası aynı üst düğüme eklenince Godot çakışan adı
## "@Node2D@23" gibi bir şeyle değiştiriyor - ikinci yay %15 yavaşlatmayı almıyordu (ilk yay 0.728 sn, alınan yay 0.619 sn)
## ve ikinci bir Uzunkılıç/asa kopyası kendi özel davranışını tamamen kaybederdi. Sahne dosya yolu çakışmadan etkilenmez.
var _type_src: String = ""


func _ready() -> void:
	_type_src = scene_file_path if scene_file_path != "" else String(name)
	_is_uzunkilic = _type_src.containsn("uzunkilic") or _type_src.containsn("kılıç") or _type_src.containsn("kilic")
	_is_dagger = _type_src.get_file().get_basename() == "weapon_dagger"
	if _is_dagger:
		## Yakın dövüş bayrağı SAHNEDEN değil burada (kılıçla aynı neden, aşağıya bkz.): uzak kuklanın okuduğu geçici kopya
		## player.gd configure_melee'yi görmez - kukla bıçağı menzilli sanıp saplamayı hiç oynatmıyor, nişan döndürüyordu.
		melee = true
	_is_topuz = _type_src.get_file().get_basename() == "weapon_topuz"
	if _is_topuz:
		melee = true ## bıçaktaki aynı neden (madde 231): yoksa kukla topuzun vuruşunu hiç görmüyordu
	_is_pence = _type_src.get_file().get_basename() == "weapon_pence"
	if _is_pence:
		melee = true ## aynı neden: kukla pençenin savuruşunu hiç görmüyordu (sadece nişan dönmesi)
	_is_mizrak = _type_src.get_file().get_basename() == "weapon_mizrak"
	if _is_mizrak:
		melee = true ## bıçaktaki aynı neden (madde 231): kuklanın geçici kopyası da yakın dövüş + menzili görsün
		attack_range = MIZRAK_RANGE
	_is_yinyang = _type_src.get_file().get_basename() == "weapon_yinyang" ## madde 334: kitap nişanla dönmez (bkz. _face_dir)
	_is_kalkan = _type_src.get_file().get_basename() == "weapon_kalkan"
	if _is_kalkan:
		melee = true ## aynı neden (madde 231)
		attack_range = KALKAN_RANGE
	if _is_uzunkilic:
		## Kullanıcı isteği: "her silahın saldırı gücü oranını %10 azalt" -
		## eskiden 1.8, %10 azaltılmış hali 1.62.
		## NERF (2026-10-10, kullanıcı: "kılıç inanılmaz güçlü, nerflenmesi gerekiyor makul seviyelere"): 1.62 -> SWORD_AP_RATIO (1,2). KÖK NEDEN: dört yakın dövüş silahı AYNI atış aralığında
		## (1,11 sn) ama kılıcın saldırı gücü oranı diğerlerinin 1,7-2,1 katıydı (Bıçak 0,765, Pençe 0,9, Topuz 0,945; kılıç 1,62) ve süpürülen alandaki HERKESE tam hasar veriyordu
		## (diğerleri alan hasarında %50) - saldırı gücü arttıkça tek hedefte ~2 kat, kalabalıkta daha da fazla. Kılıç yine en sert tek vuruşlu yakın dövüş silahı kalır (kalın savuruş + Wind Sword).
		card_damage_bonus_ratio = SWORD_AP_RATIO
		## Yakın dövüş bayrağı SAHNEDEN değil burada: player.gd _configure_uzunkilic_melee'den ÖNCE ve uzak kuklanın
		## (remote_player.gd update_weapon_visuals) okuduğu geçici kopyada da doğru olsun - yoksa kukla kılıcı menzilli
		## sanıp hedefe nişan döndürürdü.
		melee = true
		attack_range = 115.0
		## İsabet: eski kırmızı "İsabet 2" çizgileri (sahnedeki fx_hit_slash_streak, x1.2, açı düzeltmeli) yeni çelik mavisi
		## hilalle çakışıyordu - kılıca özel küçük kesik parlaması (tools/gen_weapon_fx_sprites.py gen_sword_hit). Kesik
		## çizgisi saldırı yönüne dik çizildiği için açı düzeltmesi yok. Uzak kopya "melee_hit" ile aynı sahneyi alır.
		hit_impact_scene = SwordHitFxScene
		hit_impact_scale_mult = 1.0
		hit_impact_rotation_offset = 0.0
	_is_arcane = _type_src.containsn("arcane")
	if _type_src.containsn("yay") or _type_src.containsn("bow"):
		# Firing rate (saldırı hızı) %15 azaltılıyor (yani atış aralığı saniyesi %15 artıyor)
		fire_rate = fire_rate / 0.85
	
	# Menzilli silahların menzilini %10 azalt
	if not melee and not _is_uzunkilic:
		attack_range *= 0.9
		
	_base_attack_range = attack_range
	_base_damage = damage
	_base_fire_rate = fire_rate
	_base_crit_chance = crit_chance
	_base_crit_damage = crit_damage
	fire_timer.wait_time = fire_rate
	fire_timer.timeout.connect(_on_fire_timer_timeout)
	if icon_sprite:
		_tier_art_key = WeaponTierArt.key_from_scene(_type_src)
		var fixed_art: bool = WeaponTierArt.has_art(_tier_art_key) ## sabit sanatlı asanın v3 ikonu boşuna yüklenmesin (_apply_fixed_art ezer)
		# Asalar için yeni piksel-art görsellerini dinamik yükleme (tscn kilitlerini aşmak için)
		# Yeni 32x32 piksel görsellerin aşırı küçülmesini önlemek için ikon ölçeğini (0.99, 0.99) yapıyoruz.
		if _type_src.containsn("arcane"):
			if not fixed_art:
				icon_sprite.texture = load("res://assets/weapons/arcane/icon_v3.png")
			icon_sprite.scale = Vector2(0.99, 0.99)
		elif _type_src.containsn("fire"):
			if not fixed_art:
				icon_sprite.texture = load("res://assets/weapons/fire/firestaff_icon_v3.png")
			icon_sprite.scale = Vector2(0.99, 0.99)
		elif _type_src.containsn("lightning"):
			if not fixed_art:
				icon_sprite.texture = load("res://assets/weapons/lightning/icon_v3.png")
			icon_sprite.scale = Vector2(0.99, 0.99)
		elif _type_src.containsn("buz"):
			if not fixed_art:
				icon_sprite.texture = load("res://assets/weapons/buz_asasi/icon_v3.png")
			icon_sprite.scale = Vector2(0.99, 0.99)
		else:
			# Diğer silahların boyutunu %10 küçült (çarpımsal)
			icon_sprite.scale *= 0.9
		## Kullanıcı isteği (2026-09-25): tüm silahlar %15 küçük - uzak kuklada AYNI çarpan (bkz. WeaponOrbitMath).
		icon_sprite.scale *= WeaponOrbitMath.ICON_SIZE_MULT
		_icon_base_scale = icon_sprite.scale ## ateş "punch"ının döndüğü SABİT taban (bkz. WeaponJuice)
		## Sabit silah sanatı (madde 402; sanatı yoksa yukarıdaki eski ikon kalır). shop_key meta'sı add_child'dan SONRA atandığı
		## için anahtar sahne yolundan.
		_apply_fixed_art()
		## Asa ucu partikülleri (madde 299; asa değilse no-op). Kukla tarafı: remote_player.gd update_weapon_visuals (iki-yer kuralı).
		if icon_sprite is Sprite2D:
			StaffTipFxScript.attach(icon_sprite, _tier_art_key)

		top_level = true
		_target_local_offset = hover_offset + _fan_offset()
		_wf_shadow_y = _target_local_offset.y
		var parent = get_parent()
		if parent and parent is Node2D:
			global_position = parent.global_position + _target_local_offset
		else:
			position = _target_local_offset
		_hover_bob_phase = randf_range(0.0, TAU)
		
		shadow_sprite = Sprite2D.new()
		shadow_sprite.set_script(preload("res://scripts/shadow_blob.gd"))
		shadow_sprite.top_level = true
		## shadow_blob.gd PAYLAŞILAN bir script (karakterin kendi Shadow
		## node'u da aynısını kullanıyor) - o yüzden alpha'yı script'in
		## kendisinde DEĞİL, sadece BU node'un modulate'ında değiştiriyoruz
		## (karakterin kendi gölgesine dokunmadan). SHADOW_TRANSPARENCY:
		## kullanıcı isteği "%60 saydam olsun" - saydamlık YÜZDESİ, opaklık
		## DEĞİL, o yüzden modulate.a = 1.0 - saydamlık (yüksek saydamlık ->
		## düşük opaklık/alpha). Önceki deneme (modulate.a'yı doğrudan
		## yüzdeye eşitlemek) TERSİ etkiyi vermişti ("çok opak olmuş").
		const SHADOW_TRANSPARENCY := 0.6
		shadow_sprite.modulate = Color(1, 1, 1, 1.0 - SHADOW_TRANSPARENCY)
		## 2026-09-25: gölge KARAKTERİN ALTINDA çizilir (ayak gölgesiyle aynı katman, sahibin "Shadow" düğümünün hemen
		## arkası) - yukarıdaki slotların gölgesi artık karakterin arkasındaki zemine iniyor (bkz. WeaponOrbitMath.
		## hover_shadow_gap), silahın çocuğu kalsaydı karakterin bacaklarının ÜSTÜNE çizilirdi. top_level olduğu için
		## konumu yine bu script belirler; silah silinince _exit_tree gölgeyi de siler.
		## (Ertelenir: sahip o an çocuk kuruyor olabilir - "Parent node is busy".)
		_attach_shadow_under_owner.call_deferred()
		## KRİTİK: negatif z_index KULLANMA - top_level=true node'lar bile
		## z_index'i EBEVEYNDEN (Player, main.tscn'de z_index=1) miras alır,
		## yani z_index=-1 => efektif z = 1-1 = 0 = HARİTANIN/zeminin efektif
		## z'siyle (Harita/TileMapLayer, varsayılan 0) AYNI seviye - Harita
		## Player'dan SONRA sahneye eklendiği için eşit z'de zemin ÜSTTE
		## çiziliyor ve gölge tamamen zemin altında kalıp GÖRÜNMEZ oluyordu
		## (kullanıcı bildirimi: "hiçbir şey görünmüyor" - bu asıl sebepti).
		## Doğru çözüm: z_index'e hiç dokunma (aynı efektif seviyede kal,
		## Player/İkon ile birlikte zeminin ÜSTÜNDE kalır), sadece kardeş
		## node sıralamasında İkon'dan ÖNCE (index 0) konumlandır - böylece
		## aynı z katmanında ama İkonun ARKASINDA çizilir. (Yukarıda: artık sahibin ayak gölgesinin yanına taşınıyor.)
		## Ikonun gercek piksel genisligi (dokudan okunur) - sadece icon.scale'e
		## bakmak yetmez, cunku her silahin kaynak dokusu farkli boyutta.
		## Bu, golgenin ikona gore orantili olmasini sagliyor.
		_icon_pixel_size = _measure_icon_pixel_size()
		
		## melee_icon_rest_rotation_deg .tscn'den @export ile geliyor, yani
		## _ready() çalışana kadar zaten atanmış olur - configure_melee()'nin
		## "melee = true" ataması ise BUNDAN SONRA (buy_weapon_copy içinde
		## add_child()'dan sonra) geldiği için burada "melee" bayrağına değil,
		## doğrudan bu değere bakılıyor (Uzunkılıç/Topuz dışında hep 0.0, no-op).
		if melee_icon_rest_rotation_deg != 0.0:
			icon_sprite.rotation = deg_to_rad(melee_icon_rest_rotation_deg)
	_mag_setup()
	if draw_before_fire:
		_start_draw_cycle()
	## Fizik interpolasyonu (bkz. physics_interp.gd): hover takibi ve gölge _physics_process'te
	## -> kök + shadow_sprite AÇIK; icon_sprite KAPALI (nişan dönüşü _process'te, _update_aim).
	PhysicsInterp.opt_in(self, func(c: Node) -> bool: return c == shadow_sprite)


## Kalıcı "menzil" kartı bonusundan SONRA üstüne binen geçici bir çarpan -
## şu an sadece Şovalye (Paladin) ultisi kullanıyor (bkz. player.gd
## _skill_paladin_ulti, +%30). Kalıcı bonus muhasebesini (set_range_bonus)
## hiç bozmadan üstüne binmesi için son kullanılan bonus değeri ayrıca
## saklanıyor (_last_range_bonus) - set_temp_range_mult tek başına
## çağrıldığında da (bonus tekrar verilmeden) doğru sonucu hesaplayabilsin.
var _temp_range_mult: float = 1.0
var _last_range_bonus: float = 0.0


## Called by Player whenever the "menzil" upgrade changes, and once when a
## newly-bought weapon is attached, so every weapon shares the same range
## bonus. attack_range = 0 keeps meaning "unlimited" regardless of bonus.
## bonus = KESİR (0.12 = taban menzilin +%12'si); yakıncı silahlarda MELEE_RANGE_BONUS_FACTOR kadar payı uygulanır.
func set_range_bonus(bonus: float) -> void:
	_last_range_bonus = bonus
	_recompute_attack_range()


func set_temp_range_mult(mult: float) -> void:
	_temp_range_mult = mult
	_recompute_attack_range()


## Evcil Minik Cadı büyüsü (madde 509): ayrı çarpan - Şovalye ultisinin geçici çarpanıyla (aynı R'de ikisi birden açılabilir) çakışmasın.
var _pet_range_mult: float = 1.0


func set_pet_range_mult(mult: float) -> void:
	if is_equal_approx(mult, _pet_range_mult):
		return
	_pet_range_mult = mult
	_recompute_attack_range()


func _recompute_attack_range() -> void:
	if _base_attack_range <= 0.0:
		return
	## Yakıncı silahlar menzil bonusundan kısılmış pay alır.
	var effective_bonus: float = _last_range_bonus * (MELEE_RANGE_BONUS_FACTOR if melee else 1.0)
	## weapon_range_bonus artık KESİR (0.12 = +%12, bkz. player.gd) - taban menzil üstüne çarpan olarak biner.
	var enchant_range: float = enchant_behavior.range_mult() if is_instance_valid(enchant_behavior) else 1.0
	attack_range = _base_attack_range * (1.0 + effective_bonus) * _temp_range_mult * _pet_range_mult * enchant_range


## The following four are the same idea as set_range_bonus, but for the
## "hasar"/"ateş hızı"/"kritik oran"/"kritik hasar" level-up cards, so every
## weapon the player owns (base + bought staves) benefits from every pick,
## not just the base weapon.
func set_damage_bonus(bonus: float) -> void:
	_card_damage_bonus = bonus * card_damage_bonus_ratio
	_recompute_damage()


func set_fire_rate_mult(mult: float) -> void:
	_card_fire_rate_mult = mult
	fire_rate = max(0.15, _base_fire_rate * _card_fire_rate_mult * _shop_fire_rate_mult)


## Called by Player.set_weapon_shop_level() for weapons bought/leveled from
## the shop (fire_staff/lightning_staff) - stacks on top of whatever the
## level-up cards have already granted.
func set_shop_damage_bonus(bonus: float) -> void:
	_shop_damage_bonus = bonus
	_recompute_damage()


## Tier/dükkan seviyesi değiştiğinde (ör. Arcane Asası dönüm noktaları)
## çağrılır - saklanan çarpan, sonraki HER set_damage_bonus/set_shop_damage_
## bonus çağrısında (ör. yeni bir Hasar kartı alındığında) otomatik yeniden
## uygulanır, ayrı bir tetikleyiciye gerek kalmaz.
func set_tier_damage_mult(mult: float) -> void:
	_tier_damage_mult = mult
	_recompute_damage()


## 2026-10-12 DENEME (kullanıcı: "sınırı 3'e çekip silahların statlarını %50 arttıralım" + "yakın dövüş çok güçsüz, kimse almıyor (kılıç hariç, o menzilli gibi)"):
## TÜM silah hasarı x1,5 (silah sınırı 5 -> 3 telafisi); Bıçak/Pençe/Topuz ek x1,4 (toplam x2,1). Tek yer: `damage` bu çarpanla kurulur, mermi/ışın/püskürtme/
## savuruş hep `damage`ı okur. Kılıç (uzunkilic) menzilli gibi güçlü olduğundan ek buff almaz. Katalog metinleri (weapon_catalog.gd DESCRIPTIONS) buna göre güncel.
## 2026-10-14 (kullanıcı: "tüm silahlar aşırı güçlü olduğu için yeteneklerin anlamı kalmıyor, silahlar yeteneklerle eşit güçte olsun"): x1,5 -> x1,0.
## Kayıtlar (docs/balans): geç oyunda silah hasarın %70-97'si, yetenekler %3-30 (silah saldırı hızı x saldırı gücü ile ölçeklenir, yetenek sadece saldırı gücüyle).
## Yakın dövüş ek çarpanı (x1,4) kaldı. Eski deneme değeri 1,5 (silah sınırı 3 telafisi).
const WEAPON_DAMAGE_MULT := 1.0
const MELEE_EXTRA_DAMAGE_MULT := 1.4


func damage_stat_mult() -> float:
	var src: String = scene_file_path if scene_file_path != "" else String(name)
	if src.containsn("dagger") or src.containsn("pence") or src.containsn("topuz"):
		return WEAPON_DAMAGE_MULT * MELEE_EXTRA_DAMAGE_MULT
	return WEAPON_DAMAGE_MULT


func _recompute_damage() -> void:
	damage = (_base_damage + _card_damage_bonus + _shop_damage_bonus) * _tier_damage_mult * damage_stat_mult()


func set_shop_fire_rate_mult(mult: float) -> void:
	_shop_fire_rate_mult = mult
	fire_rate = max(0.15, _base_fire_rate * _card_fire_rate_mult * _shop_fire_rate_mult)


## weapon_crit_chance_bonus/weapon_crit_damage_bonus: Crossbow gibi silaha özel
## EK kritik bonusları (diğer tüm silahlerde 0 - no-op) - oyuncunun kart
## bonusuna (bonus parametresi) toplamsal olarak eklenir, üzerine yazmaz.
var weapon_crit_chance_bonus: float = 0.0
var weapon_crit_damage_bonus: float = 0.0

func set_crit_chance_bonus(bonus: float) -> void:
	crit_chance = clamp(_base_crit_chance + bonus + weapon_crit_chance_bonus, 0.0, 1.0)


func set_crit_damage_bonus(bonus: float) -> void:
	crit_damage = _base_crit_damage + bonus + weapon_crit_damage_bonus


## Boomerang: aynı anda sadece TEK bir mermi havada olabilir - geri dönüp
## kendini serbest bırakana kadar (bkz. boomerang_projectile.gd _on_returned)
## yeni bir atış tetiklenmez. Diğer tüm silahlerde false (no-op, davranış
## değişmez) - bkz. _on_fire_timer_timeout.
@export var single_active_projectile: bool = false
## DÜZELTME (kullanıcı bildirimi: "boomerang elarada bozuluyor. çifte tetik
## yeteneğinde 2 tane atması normal ama yetenek bitince bile 2 tane atmaya
## devam ediyor") - kök neden: bu eskiden tek bir bool'du. Elara ULTİ'si
## (çifte tetik) aktifken _fire_at_delayed() single_active_projectile
## kısıtlamasını (bkz. _on_fire_timer_timeout'taki kontrol) HİÇ görmeden
## _fire_at()'i doğrudan çağırıp İKİNCİ bir bumerangı havaya atıyordu - bu
## "yetenek açıkken 2 atması normal" kısmı için kasıtlı/doğru. Ama bool tek
## bir mermiyi temsil ettiği için, havada GERÇEKTEN 2 bumerang varken
## bunlardan HANGİSİ önce dönerse dönsün _on_boomerang_returned() bool'u
## direkt false'a çekiyordu - yani ikincisi hâlâ havadayken yeni bir atışa
## izin veriliyordu. Bu da yetenek bittikten SONRA bile üst üste binen iki
## bumerangın havada kalmaya devam etmesine (yani "hâlâ 2 atıyormuş" gibi
## görünmesine) yol açıyordu. Artık gerçek havadaki mermi SAYISI tutuluyor -
## kısıtlama sadece sayı 0'a inince (yani TÜM bumeranglar gerçekten dönünce)
## kalkıyor, bool'un "ilk dönen sıfırlar" hatasına artık kapalı.
var _projectiles_in_flight: int = 0

## Fişek: menzilli silahlerin varsayılan "her an en yakın düşmana dön"
## davranışını kapatır - kullanıcı bildirimi: "yaratıklara dönük pozisyonda
## durmalarına gerek yok fişeklerin, onlar yukardan ateşleniyor çünkü" - yani
## ikon hep aynı (dikey/yukarı) pozda kalır, sadece hover salınımı devam
## eder. true (varsayılan, diğer tüm silahlerde) eski davranış, hiçbir şey
## değişmez.
@export var icon_faces_target: bool = true

## Talon Silah Salvosu (bkz. player.gd _skill_talon_weapon_salvo/
## _end_talon_weapon_salvo) - true iken _on_fire_timer_timeout/_process
## (çekiliş-hazır dalı) _get_target_enemy() ile hedef ARAMAZ, bunun yerine
## _make_facing_direction_target() ile icon_sprite'ın O ANKİ (dairesel
## dizilimde sürekli dönen) rotasyonunun işaret ettiği yönde "hayalet" bir
## hedef üretir - kullanıcı isteği: "saldırı salvosu hedeflere doğru oluyor,
## ben baktıkları yöne doğru olsun istemiştim, hedef yoksa bile atmalı."
## false (varsayılan, diğer tüm silahlerde/durumlarda) no-op, eski davranış.
var fire_in_facing_direction: bool = false

## Fişek: fırlatılan mermi(ler) havadayken kafanın üstündeki ikonu gizler -
## bkz. _fire_at() sonundaki ilgili blok ve _on_ranged_projectile_landed().
## false (varsayılan, diğer tüm silahlerde) no-op.
@export var hide_icon_while_projectile_flying: bool = false
var _flying_projectile_count: int = 0


## hide_icon_while_projectile_flying açık olan silahlerin merminin (bkz.
## firework_projectile.gd _explode) çağırdığı geri bildirim - havadaki
## mermi sayısı sıfıra inince (üst üste atılan hepsi patlayınca) ikon
## tekrar görünür olur.
func _on_ranged_projectile_landed() -> void:
	_flying_projectile_count = max(0, _flying_projectile_count - 1)
	if _flying_projectile_count == 0 and icon_sprite:
		icon_sprite.visible = true
		_broadcast_weapon_icon_visibility(true)


## Boomerang: dönüm noktalarında (3/5/7/10) kümülatif "daha hızlı fırlatılır
## VE daha hızlı geri döner" bonusu - mermiyi HEM giderken HEM dönerken
## hızlandırır (fire_rate'i DEĞİL, doğrudan merminin kendi speed'ini çarpar -
## bkz. _fire_at, player.gd _apply_boomerang_tier). Diğer tüm silahlerde 1.0
## (no-op, merminin kendi speed'i hiç değişmez).
var projectile_speed_mult: float = 1.0
## bkz. _fire_at'teki single_active_projectile dalı (2026-09-24 denge turu). 2026-09-26 (kullanıcı: "gidiş dönüş hızını
## düşür bu zaten saldırı hızına göre artıyordu"): 0.8 -> 0.65; üstüne boomerang_projectile.gd uca yaklaşırken yavaşlayıp
## dönüşte hızlanıyor (ortalama ~%80) - tam menzilli bir atış eskisinden ~%35 yavaş. Saldırı hızı oranıyla artmaya devam eder.
const BOOMERANG_BASE_SPEED_MULT := 0.65


## Boomerang geri döndüğünde (bkz. boomerang_projectile.gd) çağrılır - bir
## sonraki atışın önü açılır, kafanın üstünde süzülen ikon tekrar görünür olur
## (bkz. _fire_at - atış anında gizlenmişti, "iki bumerang" görünmesin diye).
## Efsun: bumerang en uzak noktada / yakalandı (bkz. boomerang_projectile.gd), fişek patladı (firework_projectile.gd),
## sahip hasar aldı / kaçındı / ölüyor (player.gd).
func enchant_on_boomerang_apex(proj: Node2D) -> void:
	if is_instance_valid(enchant_behavior):
		enchant_behavior.on_boomerang_apex(proj)


func enchant_on_boomerang_caught(proj: Node2D) -> void:
	if is_instance_valid(enchant_behavior):
		enchant_behavior.on_boomerang_caught(proj)


## Çakram bir düşmandan diğerine sekti (Seken Çelik, madde 591 - boomerang_projectile.gd _try_bounce; yalnız kaster).
func enchant_on_boomerang_bounce(proj: Node2D, from_body: Node, to_body: Node) -> void:
	if is_instance_valid(enchant_behavior):
		enchant_behavior.on_boomerang_bounce(proj, from_body, to_body)


func enchant_on_explode(proj: Node2D, pos: Vector2) -> void:
	if is_instance_valid(enchant_behavior):
		enchant_behavior.on_explode(proj, pos)


func enchant_on_owner_damaged(amount: float, source: Node) -> float:
	return enchant_behavior.on_owner_damaged(amount, source) if is_instance_valid(enchant_behavior) else amount


func enchant_block_chance() -> float:
	return enchant_behavior.block_chance() if is_instance_valid(enchant_behavior) else 0.0


func enchant_on_blocked(amount: float, source: Node) -> void:
	if is_instance_valid(enchant_behavior):
		enchant_behavior.on_blocked(amount, source)


func enchant_on_dodge() -> void:
	if is_instance_valid(enchant_behavior):
		enchant_behavior.on_dodge()


func enchant_cheat_death() -> bool:
	return is_instance_valid(enchant_behavior) and enchant_behavior.cheat_death()


func _on_boomerang_returned() -> void:
	## bkz. _projectiles_in_flight üstündeki yorum - eskiden burada bool
	## direkt false'a çekiliyordu, çifte tetik ile havada 2 bumerang varken
	## ilk döneni "hepsi bitti" sanıp yeni atışın önünü erken açıyordu.
	_projectiles_in_flight = max(0, _projectiles_in_flight - 1)
	## Kafadaki ikon sadece havada GERÇEKTEN hiç bumerang kalmayınca geri
	## görünür olur - yoksa (çifte tetikte) ikinci bumerang hâlâ havadayken
	## ikon erken görünüp "kafada bir tane + havada bir tane" gibi görünürdü.
	if _projectiles_in_flight <= 0 and icon_sprite:
		icon_sprite.visible = true
		_broadcast_weapon_icon_visibility(true)


## Fişek: dönüm noktalarında (3/5/7/10) kümülatif büyüyen patlama genişliği
## çarpanı - firework_projectile.gd'nin (veya splash_radius kullanan başka
## herhangi bir merminin) splash_radius'unu büyütür. Diğer tüm silahlerde 1.0
## (no-op, bkz. _fire_at).
var splash_radius_mult: float = 1.0


## Tüftüf: hem kafanın üstündeki ikonu HEM DE bundan sonra atılacak dart'ların
## görselini verilen tier'e (1-10) günceller - player.gd'nin _apply_tuftuf_tier()
## fonksiyonu her seviye atlandığında çağırır. tier_icon_textures/
## tier_dart_textures boşsa (Tüftüf dışındaki tüm silahler) no-op.
func set_weapon_tier(tier: int) -> void:
	_current_tier = max(1, tier)
	if not tier_icon_textures.is_empty() and icon_sprite:
		var idx: int = clamp(_current_tier - 1, 0, tier_icon_textures.size() - 1)
		icon_sprite.texture = tier_icon_textures[idx]


## Reads a stat off the owning Player (weapons are always direct children of
## Player), defaulting to 0 if it's missing (e.g. in an editor preview).
func _player_stat(stat_name: String) -> float:
	var parent := get_parent()
	if parent and stat_name in parent:
		return parent.get(stat_name)
	return 0.0


## Called by Player._reposition_weapon_icons() every time the set of owned
## weapons changes, so the whole fan re-centers itself: 1 weapon sits dead
## center (angle 0), 2+ spread out evenly and symmetrically around it.
func set_fan_angle(angle_deg: float) -> void:
	_fan_angle_deg = angle_deg
	if icon_sprite:
		_target_local_offset = hover_offset + _fan_offset()
		var parent = get_parent()
		if parent:
			global_position = parent.global_position + _target_local_offset
		else:
			position = _target_local_offset


func _fan_offset() -> Vector2:
	var angle_rad: float = deg_to_rad(_fan_angle_deg)
	return Vector2(sin(angle_rad), -cos(angle_rad)) * fan_radius


## Player._reposition_weapon_icons() artık silahları eskisi gibi tek bir
## pivot etrafında sürekli açıyla (set_fan_angle) değil, kullanıcının
## çizdiği diyagrama göre sabit noktalara (WEAPON_ICON_SLOTS) yerleştiriyor -
## bu da doğrudan o noktayı verir, hover_offset/fan_radius hesabına girmez.
func set_icon_offset(offset: Vector2) -> void:
	if icon_sprite:
		_target_local_offset = offset
		_wf_shadow_y = offset.y
		var parent = get_parent()
		if parent and parent is Node2D:
			global_position = parent.global_position + _target_local_offset
		else:
			position = _target_local_offset


## Kafanın üstünde süzülen silah ikonu hafifçe yukarı-aşağı süzülüyormuş gibi
## görünsün diye küçük, zamana bağlı bir sinüs sallanması ekleniyor (bkz.
## kullanıcı bildirimi: "hafiften kafanın üstünde uçuyormuş gibi gözükmesini
## istiyorum o kadar"). ÖNCEKİ deneme (harekete göre GECİKMELİ takip - global_
## position'ı karakterin ANLIK konumuna doğru lerp'lemek) konumu hareket
## sırasında FARK EDİLİR şekilde kafadan kopartıyordu (hız ne kadar yüksekse
## sapma o kadar büyüyordu) - kullanıcı "silahların konumunu eski haline
## getir" diye bildirdi, o yüzden TAMAMEN kaldırıldı. self.position artık
## HER ZAMAN _target_local_offset'e göre TAM/rijit (eskisi gibi, karakterle
## birebir aynı hizada) - üstüne eklenen tek şey, hıza/harekete HİÇ bağlı
## olmayan, sabit küçük genlikli (HOVER_BOB_AMPLITUDE) bir salınım, o yüzden
## asla "geride kalmış" gibi görünmez, sadece nazikçe süzülür.
## Talon'un Ayna Formu'nda (R) silahlar %10 büyür (TalonFormationMath.FORM_SCALE_MULT) - player.gd her karede yazar,
## form bitince 1.0'a döner. scale atanan her yerde (hover takibi, dönen kılıç) çarpılır ki gölge/menzil hesabı tutarlı kalsın.
var form_scale_mult: float = 1.0
const HOVER_BOB_AMPLITUDE := WeaponFollowMath.BOB_AMPLITUDE ## px (kukla remote_player.gd de aynısını kullanır)
const HOVER_BOB_SPEED := WeaponFollowMath.BOB_SPEED ## rad/sn
var _target_local_offset: Vector2 = Vector2.ZERO
var _hover_bob_time: float = 0.0
## Her silah kendine özel rastgele bir faz ile başlar ki 5 slotun hepsi
## birbiriyle aynı anda, robotik biçimde yukarı/aşağı gitmesin.
var _hover_bob_phase: float = 0.0

## ---------- Şovalye kubbesi: silahlar kubbenin TEPESİNDEKİ taç dairesine dizilir (dome_weapon_ring.gd, 2026-10-14 / taç 2026-10-17) ----------
## Kubbenin içindeki oyuncunun silahı kafanın üstündeki slotu bırakıp dünyada sabit bir taç noktasına süzülür ve oradan ateş eder
## (mermi/savuruş taçtan çıkar; menzil/hedef merkezi ise DomeWeaponRing.aim_point - eski kenar halkası, bkz. _attack_origin; sesi
## audio_buses.gd route_rim_sound ile içeridekilere boğuk + yankılı gelir).
## DomeWeaponRing her fizik karesinde set_rim_target ile dünya konumunu verir (null = kubbeden çıktı, normal slota dön).
var _rim_active: bool = false
var _rim_world_pos: Vector2 = Vector2.ZERO
var _rim_aim_pos: Variant = null ## hedef arama merkezi (null = silahın kendi konumu)
var _rim_blend: float = 0.0
const RIM_BLEND_TIME := 0.45 ## slot <-> halka geçişi (sn)
const RIM_FOLLOW_RATE := 14.0 ## halka noktasına yumuşak yaklaşma
## Halkadaki silah (2026-10-19: taç yerine yine kubbe KENARI, dome_weapon_ring.gd rim_point) ön yarıda kubbenin ön kabuğunun
## (fx_paladin_barrier.gd, mutlak z 20) ÜSTÜNDE, arka yarıda altında (kabuğun arkasında görünür); geçişin ortasında değişir.
const RIM_Z_INDEX := 21
const RIM_BACK_Z_INDEX := 19
var _rim_z_on: bool = false
var _rim_front: bool = true
var _rim_z_value: int = 0


func set_rim_target(world_pos: Variant, aim_pos: Variant = null, front: bool = true) -> void:
	if world_pos == null:
		_rim_active = false
		_rim_aim_pos = null
		set_rim_spin(null)
		return
	_rim_active = true
	_rim_world_pos = world_pos
	_rim_aim_pos = aim_pos
	_rim_front = front


func _set_rim_z(on: bool) -> void:
	var z: int = (RIM_Z_INDEX if _rim_front else RIM_BACK_Z_INDEX) if on else 0
	if on == _rim_z_on and z == _rim_z_value:
		return
	_rim_z_on = on
	_rim_z_value = z
	z_as_relative = not on
	z_index = z


## Kubbe girdabı (Talon E Şovalye kubbesinde, dome_weapon_ring.gd, 2026-10-15): halkadaki silah halkayla dönerken dışa (`angle`, dünya açısı)
## bakar ve baktığı yöne ateş eder (fire_in_facing_direction gibi); atış aralığı çarpanı + hasar cezası girdaptan gelir. null = girdap bitti
## (ikon normal nişana döner). Talon'un kendi alanlarına (fire_rate_multiplier, fire_in_facing_direction) YAZMAZ - ayrı tutulur, etkin
## değer ikisinden güçlüsüdür (Talon'un kendi silahlarında ikisi aynı).
var _rim_spin: bool = false
var _rim_spin_fire_mult: float = 1.0
var _rim_spin_penalty: float = 0.0


func set_rim_spin(angle: Variant, fire_mult: float = 1.0, damage_penalty: float = 0.0) -> void:
	if angle == null:
		_rim_spin = false
		_rim_spin_fire_mult = 1.0
		_rim_spin_penalty = 0.0
		return
	_rim_spin = true
	_rim_spin_fire_mult = fire_mult
	_rim_spin_penalty = damage_penalty
	if icon_sprite:
		var pose: Dictionary = TalonFormationMath.compute_icon_pose(float(angle), deg_to_rad(sprite_forward_angle_deg), mirror_icon_when_aiming_left)
		icon_sprite.rotation = pose["rotation"]
		if mirror_icon_when_aiming_left:
			icon_sprite.flip_h = pose["flip_h"]
			_icon_flipped = pose["flip_h"]


func is_rim_spinning() -> bool:
	return _rim_spin


## Silah şu an (büyük ölçüde) halkada mı - ateş sesi/menzil merkezi bunu okur.
func is_on_dome_rim() -> bool:
	return _rim_active and _rim_blend >= 0.5 and not _owner_gone
var _floaty_global_pos: Vector2 = Vector2.ZERO
## Gölgenin (shadow_sprite) yükseklige gore azicik buyuyup kucalmesi icin
## en son hesaplanan bob degeri saklaniyor - bkz. _physics_process.
var _last_bob: float = 0.0

## Sahibi öldü ya da yere düştü (kullanıcı: "ölünce silahlar saydam görünüyor, direk karakterin içine girip kaybolsunlar, tıpkı çalıdaki gibi"):
## silahlar yere DÜŞMEZ (eski Minecraft tarzı düşüş/yerde saydam durma kalktı); saklanma çalılığındaki gibi göğse çekilip kaybolur
## (_wf_update: want false + bekleme payı yok), dirilince normal çıkış animasyonuyla geri gelir. Kubbe halkası da bırakılır.
var _owner_gone: bool = false


func _owner_incapacitated() -> bool:
	var owner_node: Node = get_parent()
	return owner_node != null and (owner_node.get("is_dead") == true or owner_node.get("is_downed") == true)

func _update_hover_follow(delta: float) -> void:
	if not icon_sprite:
		return
	_hover_bob_time += delta
	var bob: float = sin(_hover_bob_time * HOVER_BOB_SPEED + _hover_bob_phase) * HOVER_BOB_AMPLITUDE
	_last_bob = bob
	var parent_node: Node = get_parent()
	if parent_node and parent_node is Node2D:
		# Karakterin ölçeğini silaha uyguluyoruz (büyük görünmesini engeller)
		var is_wand: bool = _type_src.containsn("arcane") or _type_src.containsn("fire") or _type_src.containsn("lightning") or _type_src.containsn("buz")
		if is_wand:
			## Kullanıcı isteği: "Arcane Asası'nın boyutunu %15 düşür" - diğer
			## asalar (fire/lightning/buz) hâlâ 0.3, sadece Arcane için ek
			## %15 küçültme (0.3 * 0.85 = 0.255).
			var wand_scale: float = 0.255 if _is_arcane else 0.3
			scale = parent_node.scale * wand_scale * form_scale_mult
		else:
			scale = parent_node.scale * form_scale_mult
		
		# Karakterin ölçeğini mesafeye (offset) de uygulayarak yakın kalmalarını sağlıyoruz
		var target_global_pos = parent_node.global_position + (_target_local_offset + Vector2(0, bob)) * parent_node.scale

		## Şovalye kubbesi halkası (bkz. _rim_active notu): normal slot ile halka noktası arasında yumuşak geçiş; sürüklenme sınırı
		## (max_drift) bu fazda uygulanmaz - halka noktası dünyada sabit, silah ona yaklaşır.
		if (_rim_active or _rim_blend > 0.0) and not _owner_gone:
			_rim_blend = move_toward(_rim_blend, 1.0 if _rim_active else 0.0, delta / RIM_BLEND_TIME)
			_set_rim_z(_rim_blend >= 0.5)
			var rim_target: Vector2 = target_global_pos.lerp(_rim_world_pos + Vector2(0, bob), smoothstep(0.0, 1.0, _rim_blend))
			## Kubbe girdabında halka noktası hızla döner: yumuşak takip geride kalıp iç yörüngeye kaymasın, doğrudan noktada dur.
			if _floaty_global_pos == Vector2.ZERO or _floaty_global_pos.distance_to(rim_target) > 400.0 or (_rim_spin and _rim_blend >= 1.0):
				_floaty_global_pos = rim_target
			else:
				_floaty_global_pos = _floaty_global_pos.lerp(rim_target, 1.0 - exp(-RIM_FOLLOW_RATE * delta))
			global_position = _floaty_global_pos.round()
			_wf_force_shown()
			return

		## HÜCUM takibi (madde 247): eski "lerp 9 x dt + 20 px kopma sınırı" gecikmesi kalktı (yürürken hep ~9 dünya px geride
		## kalıyordu) - silah karaktere kilitli + hız yayıyla öne çıkar, görüşte düşman yokken içe çekilir (WeaponFollowMath).
		_floaty_global_pos = target_global_pos ## kubbe halkası geçişi buradan başlar
		_wf_update(parent_node as Node2D, bob, delta)
	else:
		position = _target_local_offset + Vector2(0, bob)


## ---------- HÜCUM takibi (madde 247; kural + sabitler WeaponFollowMath, görseller WeaponFollowFx; kukla remote_player.gd aynısı) ----------
var _wf_w: Vector2 = Vector2.ZERO ## hız yayı: gidiş yönü x hız oranı
var _wf_v: Vector2 = Vector2.ZERO
var _wf_vis: Dictionary = {} ## WeaponFollowMath.step_visibility durumu
var _wf_alpha: float = 1.0
var _wf_owner_prev: Vector2 = Vector2.INF
var _wf_owner_vel: Vector2 = Vector2.ZERO ## sahibin GERÇEK hareketi (konum farkı; duvara yaslanınca 0)
var _wf_prev_speed: float = 0.0
var _wf_glint_cd: float = 0.0
var _wf_reveal_glinted: bool = false
var _wf_shadow_y: float = 0.0 ## gölge boşluğu için o anki yerel yükseklik (çıkışta göğüsten)
var _wf_has_target: bool = false ## _process'teki nişan bu karede hedef buldu mu (menzilde düşman -> gizliyse çıkar)
var _wf_back: Sprite2D = null ## sırttaki görüntü (sahibin çocuğu, madde 451)


func _wf_update(owner_node: Node2D, bob: float, delta: float) -> void:
	var now: float = Time.get_ticks_msec() / 1000.0
	var op: Vector2 = owner_node.global_position
	if _wf_owner_prev == Vector2.INF or delta <= 0.0 or op.distance_to(_wf_owner_prev) > 200.0:
		_wf_owner_vel = Vector2.ZERO ## ilk kare / ışınlanma
	else:
		_wf_owner_vel = (op - _wf_owner_prev) / delta
	_wf_owner_prev = op
	var kind: int = WeaponFollowMath.slot_kind(_target_local_offset)
	var r: Array = WeaponFollowMath.spring_step(_wf_w, _wf_v, WeaponFollowMath.move_target(_wf_owner_vel),
			WeaponFollowMath.spring_w(kind), WeaponFollowMath.SPRING_ZETA, delta)
	_wf_w = r[0]
	_wf_v = r[1]
	var b: float = bob * WeaponFollowMath.bob_scale(_wf_w)
	_last_bob = b
	var home: Vector2 = _target_local_offset + WeaponFollowMath.charge_offset(kind, _wf_w) + Vector2(0.0, b)
	## Başka bir sistem silahı yönetiyorsa (Talon dizilimi/yetenek nişanı) gizleme yok; sahibi ölüyse/yerdeyse yine de içe çekilir.
	var force: bool = not icon_faces_target and not _owner_gone
	var sc: Dictionary = WeaponFollowMath.scan(owner_node)
	## Saklanma çalılığında SAKLIYKEN (madde 283) görüşte düşman olsa da içe çekilir (kullanıcı: "çalıya girince silahları içine çekilip kapansın").
	## Sahibi ölünce/yere düşünce de AYNI çekilme, bekleme payı olmadan (kullanıcı: "direk karakterin içine girip kaybolsunlar").
	if _is_kalkan and not _owner_gone:
		var th: Array = KalkanGuard.threat(owner_node)
		_kalkan_threat = th[0]
		_kalkan_threat_d = float(th[1])
	else:
		_kalkan_threat = Vector2.ZERO
		_kalkan_threat_d = INF
	if _is_kalkan:
		home = _kalkan_cover_home(home, owner_node, delta) ## siper alma (madde 701): atış tarafına, gövdenin önüne kayar
	var want: bool = (bool(sc["seen"]) or _wf_has_target or _kalkan_threat != Vector2.ZERO) and not _owner_gone and not HideBrushScript.is_hidden(owner_node)
	WeaponFollowMath.step_visibility(_wf_vis, want, force, now, kind, _owner_gone)
	if _is_kalkan:
		_kalkan_publish_guard(owner_node)
	## SIRT (madde 451): düşman yokken / çalıda silah göğse değil sırta girer; sahibi ölü/yerdeyse eski kural (göğüs, kaybolur).
	var mount: Dictionary = {}
	if not _owner_gone and not force and icon_sprite != null:
		mount = BackMountScript.pose(kind, BackMountScript.face_of(owner_node), _wf_owner_vel, now, _tier_art_key)
	var root_scale: Vector2 = scale ## pozdan önce (sahip x asa x form)
	var p: Dictionary = WeaponFollowMath.pose(_wf_vis, now, kind, home, mount)
	var st: int = int(_wf_vis["s"])
	scale *= float(p["scale"])
	rotation = float(p["spin"])
	var fwd_rad: float = deg_to_rad(sprite_forward_angle_deg)
	if float(p["blend"]) > 0.0:
		rotation = lerp_angle(rotation, BackMountScript.root_rotation(mount, icon_sprite, fwd_rad), float(p["blend"]))
	global_position = WeaponFollowMath.snap_half(op + (p["pos"] as Vector2) * owner_node.scale)
	_wf_shadow_y = (p["pos"] as Vector2).y - b
	var u: float = float(p["u"])
	var flash: float = 0.0
	if st == WeaponFollowMath.REVEAL and u >= WeaponFollowMath.GLINT_REVEAL_AT:
		flash = 0.6 * clampf(1.0 - (u - WeaponFollowMath.GLINT_REVEAL_AT) / 0.12, 0.0, 1.0)
	_wf_set_alpha(float(p["alpha"]), flash, float(p["shadow"]), float(p.get("dim", 0.0)))
	var on_back: bool = not mount.is_empty() and float(p["alpha"]) < 0.01 and is_visible_in_tree()
	if on_back or _wf_back != null:
		_wf_back = BackMountScript.ensure_sprite(owner_node, _wf_back)
		var owner_s: Vector2 = owner_node.scale if owner_node.scale.x != 0.0 else Vector2.ONE
		BackMountScript.place(_wf_back, owner_node, icon_sprite, mount, root_scale * _icon_base_scale / owner_s, fwd_rad, on_back)
	## Uç parıltısı: SADECE en üst kademe (demirci 5) - çıkışın sonunda ve karakter durunca.
	_wf_glint_cd = maxf(0.0, _wf_glint_cd - delta)
	var speed: float = _wf_owner_vel.length()
	if WeaponFollowMath.has_glint(WeaponTierArt.clamp_tier(enchant_glow_tier)):
		if st == WeaponFollowMath.REVEAL and not _wf_reveal_glinted and u >= WeaponFollowMath.GLINT_REVEAL_AT:
			_wf_reveal_glinted = true
			_wf_glint()
		elif st == WeaponFollowMath.SHOWN and _wf_glint_cd <= 0.0 and WeaponFollowMath.just_stopped(_wf_prev_speed, speed):
			_wf_glint()
	if st != WeaponFollowMath.REVEAL:
		_wf_reveal_glinted = false
	_wf_prev_speed = speed


func _wf_glint() -> void:
	_wf_glint_cd = WeaponFollowMath.GLINT_STOP_COOLDOWN
	WeaponFollowFx.spawn_glint(self, icon_sprite, sprite_forward_angle_deg)


## dim (madde 514): sırta girerken / sırttan çıkarken sırttaki karartmaya yakınlık (WeaponFollowMath pozu "dim").
func _wf_set_alpha(a: float, flash: float = 0.0, shadow_a: float = -1.0, dim: float = 0.0) -> void:
	_wf_alpha = a
	var c: Color = BackMountScript.dim_color(dim) * (1.0 + flash)
	modulate = Color(c.r, c.g, c.b, a)
	if shadow_sprite and is_instance_valid(shadow_sprite):
		shadow_sprite.modulate.a = 0.4 * (a if shadow_a < 0.0 else shadow_a) ## SHADOW_TRANSPARENCY 0,6 -> taban 0,4


## Kubbe halkası konumu kendisi yönetir: silah görünür, dönmez.
func _wf_force_shown() -> void:
	_wf_vis["s"] = WeaponFollowMath.SHOWN
	if _wf_back != null and is_instance_valid(_wf_back):
		_wf_back.visible = false
	_wf_shadow_y = _target_local_offset.y
	_wf_owner_prev = Vector2.INF
	rotation = 0.0
	if _wf_alpha != 1.0 or modulate != Color.WHITE:
		_wf_set_alpha(1.0)


## Uç yönü (madde 247): hedef menzilde değilse yürürken GİDİŞ YÖNÜNE, dururken görüşteki en yakın düşmana (hazır).
## Yakın dövüş silahı menzilde düşman varken dinlenme pozuna döner (savuruş oradan başlar).
func _wf_update_facing(delta: float) -> void:
	var owner_node := get_parent() as Node2D
	if owner_node == null or icon_sprite == null:
		return
	if mirror_icon_when_aiming_left and melee and _melee_swing_tween and _melee_swing_tween.is_running():
		return ## Tırpan biçerken aynalama (flip_h) vuruşun planına ait - hedef taraf değiştirse de vuruş ortasında dönmez
	if _is_kalkan and _kalkan_threat != Vector2.ZERO:
		_kalkan_threat_break_bash() ## Kalkan: gelen atış varken hedefin başında bekleme (madde 687)
	var sc: Dictionary = WeaponFollowMath.scan(owner_node)
	var focus_dir: Vector2 = ((sc["focus"] as Vector2) - global_position) if sc["seen"] else Vector2.ZERO
	var t: float = clampf(delta * WeaponFollowMath.TURN_RATE, 0.0, 1.0)
	if melee and sc["seen"] and attack_range > 0.0 and _attack_origin().distance_to(sc["focus"] as Vector2) <= attack_range:
		if _is_kalkan:
			_kalkan_face((sc["focus"] as Vector2) - global_position) ## kalkan dinlenme pozu yerine yüzünü düşmana çevirir
			return
		## Aynalanan yakın dövüş ikonu (Tırpan, madde 512): hedefin tarafına aynalanır, sap yine dik (TirpanReapMath.rest_pose).
		var rp: Array = TirpanReapMath.rest_pose(deg_to_rad(melee_icon_rest_rotation_deg), mirror_icon_when_aiming_left,
			(sc["focus"] as Vector2).x < global_position.x)
		if bool(rp[1]) != _icon_flipped:
			icon_sprite.flip_h = bool(rp[1])
			_icon_flipped = bool(rp[1])
			icon_sprite.rotation = float(rp[0])
		icon_sprite.rotation = lerp_angle(icon_sprite.rotation, float(rp[0]), t)
		return
	## Kalkan: menzilde düşman yok (saldıramıyor) -> gelen atışa dön, oyuncuyu koru (madde 685).
	if _is_kalkan and _kalkan_threat != Vector2.ZERO:
		_kalkan_face(_kalkan_threat)
		return
	var dir: Vector2 = WeaponFollowMath.idle_facing_dir(_wf_owner_vel, focus_dir)
	if dir == Vector2.ZERO:
		return
	_face_dir(dir, t)


## İkonun ucunu dünya yönü `dir`'e çevirir (aynalanan ikon dahil) - _update_aim ve _wf_update_facing ortak.
## max_step > 0: bu karede en çok dönülecek açı (radyan, madde 549 dönüş hızı sınırı); 0 = sınırsız (hücum takibi / dinlenme).
func _face_dir(dir: Vector2, t: float, max_step: float = 0.0) -> void:
	if _is_yinyang:
		return
	if _is_kalkan:
		_kalkan_face(dir)
		return
	var forward: float = deg_to_rad(sprite_forward_angle_deg)
	var r: Array = WeaponFollowMath.face_rotation(dir, forward, mirror_icon_when_aiming_left)
	if not mirror_icon_when_aiming_left:
		icon_sprite.rotation = WeaponFollowMath.turn_angle(icon_sprite.rotation, float(r[0]), t, max_step)
		return
	var flip: bool = r[1]
	if max_step > 0.0:
		## Sınırlı dönüş + aynalanan ikon (Tabanca/Tüfek): dönüş DÜNYA açısı üzerinden yürür, aynalama yeni açıdan türetilir - sınırı
		## (dikeyi) geçerken yön kesintisiz, yalnız ikon aynalanır (aşağıdaki "hedefe atla" dalı yavaş dönüşü boşa çıkarırdı).
		var cur: float = WeaponFollowMath.current_aim(icon_sprite.rotation, _icon_flipped, forward)
		var next_aim: float = WeaponFollowMath.turn_angle(cur, dir.angle(), t, max_step)
		var nr: Array = WeaponFollowMath.face_rotation(Vector2.from_angle(next_aim), forward, true)
		if bool(nr[1]) != _icon_flipped:
			icon_sprite.flip_h = nr[1]
			_icon_flipped = nr[1]
		icon_sprite.rotation = float(nr[0])
		return
	if flip != _icon_flipped:
		## Aynalama durumu değişti: ara kare yok (eski açı yeni aynalama uzayında anlamsız; geçiş noktasında görüntü aynı).
		icon_sprite.rotation = float(r[0])
		icon_sprite.flip_h = flip
		_icon_flipped = flip
		return
	icon_sprite.rotation = lerp_angle(icon_sprite.rotation, float(r[0]), t)


## How quickly the icon eases into the new aim angle - higher = snappier,
## lower = more of a lazy swing. Not a flat rotation speed, so it naturally
## slows down as it gets close (eased, not a sudden snap/teleport).
const AIM_EASE_RATE := 12.0

func _physics_process(delta: float) -> void:
	_owner_gone = _owner_incapacitated()
	if _owner_gone and _rim_blend != 0.0:
		_rim_blend = 0.0 ## ölünce kubbe halkası bırakılır, silahlar göğse çekilir
		_set_rim_z(false)
	_update_hover_follow(delta)
	_update_icon_shadow()


## Silahın kafanın üstünde süzülen ikonu için, İKONA BAĞLI (karakterin
## sabit ayak hizasına DEĞİL) makul bir mesafede asılı duran, ikonun kendi
## GÖRÜNÜR piksel şekline (_icon_pixel_size, sıkı bounding-box - bkz.
## _measure_icon_pixel_size) orantılı GENİŞLEYİP UZAYAN bir gölge oval'i
## çizer - ince bir kılıç ince, yuvarlak bir topuz/asa daha yuvarlak bir
## gölge bırakır (kullanıcı isteği).
##
## GEÇMİŞ: önce gölge ikonun hemen dibine (bkz. eski ~19px offset)
## sabitlenmişti - kullanıcı "yükseklik hissi yok" dedi. Sonra gölge
## karakterin GERÇEK ayak hizasına (parent.y+55, ~200px aşağı) taşındı -
## bu sefer TÜM silahlar aynı sabit yükseklikte süzüldüğü için (hover_offset
## sabit) gölgeler dümdüz, birbirinden kopuk, "ekranın altına serpiştirilmiş
## ayrı noktalar" gibi göründü (kullanıcı: "pek doğal durmuyor").
## Doğru denge: gölge yine İKONA GÖRE (karakterin ayak hizasına değil)
## konumlanır ama makul (~46px) bir boşlukla - hem "silah havada süzülüyor"
## hissini korur hem de ikondan kopmaz. Bu boşluk hover sallanmasına (bob)
## göre hafifçe açılıp kapanır - "silah yükseldikçe gölgesinden biraz daha
## uzaklaşır" hissi verir, ayrıca her silahın kendi rastgele bob fazı
## olduğu için (bkz. _hover_bob_phase) birden fazla silahın gölgesi ASLA
## robotik bir düz çizgide TAM senkron durmaz, organik biçimde titreşir.
func _update_icon_shadow() -> void:
	if not (shadow_sprite and is_instance_valid(shadow_sprite)):
		return
	if not icon_sprite:
		shadow_sprite.visible = false
		return
	## Kubbe kenarındaki silahın yerdeki gölgesi durur (taç dönemindeki gizleme 2026-10-19'da kalktı).
	shadow_sprite.visible = icon_sprite.visible
	if not shadow_sprite.visible:
		return

	## (Eski sabit HOVER_SHADOW_GAP 62 artık WeaponOrbitMath.HOVER_SHADOW_BASE_GAP - en alttaki slotun boşluğu.)
	## Kullanıcı bildirimi: "çok abartılı olmuş uçma animasyonları, aşırı
	## yukarı aşağı gidip geliyorlar" - eskiden gölge bob'a göre ±10px
	## kayıp ±%15 küçülüp büyüyordu, bu da (silahın kendi ~3.5px'lik ufak
	## sallanmasına kıyasla ORANSIZ büyük olduğu için) gölgenin abartılı
	## "pompalanıyor" gibi görünmesine yol açıyordu. Artık çok daha hafif -
	## sadece ince bir organik titreşim veriyor, "uçuyor" hissini ezmiyor.
	## bob > 0 -> silah şu an biraz YUKARIDA -> gölgeden biraz daha uzaklaşır (gap büyür, gölge küçülür)
	## bob < 0 -> silah biraz AŞAĞIDA -> gölgeye biraz daha yaklaşır (gap küçülür, gölge büyür)
	var bob_norm: float = _last_bob / max(0.001, HOVER_BOB_AMPLITUDE) ## -1..1
	## Yer noktası slot yüksekliğine göre (bkz. WeaponOrbitMath.hover_shadow_gap) ve KARAKTERİN ölçeğiyle - eskiden
	## silahın KENDİ ölçeğiyle (asalar 0.3) çarpılıyordu, asaların gölgesi ikonun hemen dibinde kalıyordu.
	var owner_scale: float = (get_parent() as Node2D).scale.y if get_parent() is Node2D else 1.0
	var gap: float = (WeaponOrbitMath.hover_shadow_gap(_wf_shadow_y) + bob_norm * 3.0) * owner_scale ## _wf_shadow_y: çıkışta göğüsten
	var bob_factor: float = 1.0 - bob_norm * 0.05

	## Kullanıcı isteği: "gölgelerin silahın boyutlarına göre genişleyip
	## uzamasını istiyorum çünkü bazı silahlar çok ince bazıları kalın veya
	## yuvarlak" - gölgenin GENİŞLİĞİ ikonun gerçek dokusunun eninden,
	## YÜKSEKLİĞİ ise dokunun boyundan ayrı ayrı hesaplanıyor. SHADOW_FLATTEN
	## "yere düşmüş gölge" hissi için yükseklik eksenini biraz bastırıyor.
	## SHADOW_SHRINK: kullanıcı isteği "%20 küçülsün" - genel bir çarpan.
	const SHADOW_FLATTEN := 0.55
	const SHADOW_SHRINK := 0.8
	var effective_width: float = _icon_pixel_size.x * icon_sprite.scale.x * scale.x
	var effective_height: float = _icon_pixel_size.y * icon_sprite.scale.y * scale.y
	var half_w: float = max(3.5, effective_width * 0.30 * bob_factor * SHADOW_SHRINK)
	var half_h: float = max(2.5, effective_height * 0.30 * SHADOW_FLATTEN * bob_factor * SHADOW_SHRINK)

	shadow_sprite.scale = Vector2(half_w, half_h)
	shadow_sprite.global_position = icon_sprite.global_position + Vector2(0, gap)

func _process(delta: float) -> void:
	if _strike_t >= 0.0: ## Talon E zincir ucu vuruşu (salvo_strike_pose) - ölü/satıcı kapılarından önce ilerler, bitince temizlenir
		_strike_t += delta
		if _strike_t >= _strike_dur:
			_strike_t = -1.0
	## Oyuncu öldüğünde/yere düştüğünde silah node'u (kendi Timer/_process
	## döngüsüyle Player'dan bağımsız çalışıyor) ateş etmeyi durdurmalı -
	## Player._physics_process'teki "if is_dead: return" koruması BU node'u
	## etkilemiyor (bkz. CLAUDE.md benzeri hata sınıfı: iki ayrı yer, biri
	## unutulmuş). Kullanıcı bildirimi: "ölen kişiler öldüğünde bile silahları
	## saldırmaya devam ediyor".
	var owner_node := get_parent()
	if owner_node and (owner_node.get("is_dead") == true or owner_node.get("is_downed") == true):
		if continuous_beam:
			## Şimşek Asası: hedefe kilitliyken oyuncu ölür/yere düşerse ışın
			## FX'i (get_tree().current_scene altına parent'lanmış, bu node'un
			## kendi görünürlüğünden bağımsız) sahipsiz kalıp sonsuza dek
			## çalışmaya devam ediyordu - bkz. _end_beam() aşağıdaki aynı
			## düzeltme (market bölgesi) ile aynı hata sınıfı.
			_end_beam()
		_cancel_reload() ## şarjör: ölen/düşen silahta doldurma pozu kalmasın (mermi sayısı korunur, dirilince yeniden başlar)
		_burst_left = 0 ## bekleyen Talon Q atışları ölümle düşer
		return
	## DÜZELTME (kullanıcı bildirimi: "Dükkanda yeni bir silah aldığımızda...
	## kalkanın içinden düşmanlara o silahla ateş edebiliyoruz bunun olmaması
	## gerekiyor") - seyyar satıcının güvenli bölgesi (bkz. player.gd
	## is_in_merchant_zone) enemy.gd tarafında ZATEN karşılıklı sayılıyordu
	## (yaratıklar bölgedeki oyuncuyu hiç hedeflemiyor/hasar veremiyor) ama
	## oyuncunun KENDİ silahları bölgenin DIŞINDAKİ yaratıklara ateş etmeye
	## devam edebiliyordu - artık gerçek bir ateşkes, silah da susuyor.
	if owner_node and owner_node.get("is_in_merchant_zone") == true:
		if continuous_beam:
			## Kullanıcı bildirimi: "Yıldırım asasına sahipken market alanının
			## içine girince effekt çıkmaya devam ediyor ama hasar vermiyor" -
			## process_mode zaten player.gd:set_combat_active() ile DISABLED
			## yapılıyor (bu satırın altına asla inemeyecek kadar erken), ama
			## o geçiş anıyla bu _process() çağrısı arasında bir kare farkı
			## olabilecek durumlar için burada da aynı temizliği yapıyoruz.
			_end_beam()
		return
	## Saklanma çalılığında SAKLIYKEN (madde 283 düzeltmesi, kullanıcı: "silahlar görünmüyor ancak hâlâ ateş edebiliyorlar"): satıcı bölgesindeki
	## ateşkesle aynı - silah tamamen susar. _can_target tek başına yetmiyordu: baktığı yöne ateş eden silahlar (fire_in_facing_direction,
	## kubbe girdabı _rim_spin) hedef seçmeden _make_facing_direction_target ile ateş ediyordu.
	if _owner_hidden_in_brush(owner_node):
		if continuous_beam:
			_end_beam()
		return
	## Şimşek Asası: FireTimer/fire_rate'i tamamen görmezden gelir, kendi
	## sürekli ışın döngüsünü işler (bkz. _process_continuous_beam).
	if continuous_beam:
		## Nişan ışından ÖNCE (madde 549 ek 3): ışın namlunun BAKTIĞI yönde uzanır, bu karenin nişan açısını okur.
		## Talon E / kubbe girdabında ikonun duruşunu formasyon yönetir (dışa bakar, döner) - _update_aim onu en yakın yaratığa çevirip
		## ışını menzildeki yaratığa kilitliyordu (2026-11-12, kullanıcı: "ışın menzile yaratık girince aktifleşiyor").
		if icon_sprite and not _beam_facing_mode():
			_wf_has_target = _update_aim(delta)
			if not _wf_has_target and icon_faces_target and not _rim_spin and not _rim_active:
				_wf_update_facing(delta) ## hücum takibi (madde 247)
		_process_continuous_beam(delta)
		if beam_tremor:
			_apply_beam_tremor()
		return

	_apply_ult_tremor()
	_process_burst(delta) ## Talon Q sonrası bekleyen ani atışlar (bkz. fire_burst)
	var target_wait: float = max(0.05, _effective_fire_wait())
	## Şarjörlü silah (madde 296): şarjör içinde daha sık ateş eder, aradaki fark doldurmada geri ödenir (GunMagMath).
	var timer_wait: float = maxf(0.05, _mag_next_gap(target_wait)) if max_ammo > 0 else target_wait
	if abs(fire_timer.wait_time - timer_wait) > 0.01:
		fire_timer.wait_time = timer_wait

	## Yay: saldırı hızı bir kart/tier ile değişirse (draw cycle ortasındayken
	## bile) çekiliş animasyonunun hızı her karede tazelenir - tüm atış döngüsü
	## güncel ateş hızına denk gelsin diye.
	if draw_before_fire and icon_sprite and draw_anim_base_duration > 0.0 \
			and icon_sprite is AnimatedSprite2D and icon_sprite.sprite_frames \
			and icon_sprite.sprite_frames.has_animation("draw"):
		icon_sprite.speed_scale = clamp(draw_anim_base_duration / target_wait, GameManager.WEAPON_ATTACK_SPEED_MULT, draw_anim_speed_scale_max) ## alt sınır 1.0 değil: genel -%30 yay çekilişini de yavaşlatır

	## Yay: yay TAM ÇEKİLMEDEN (draw animasyonu bitmeden) ok fırlatılamaz -
	## _draw_ready sadece _on_draw_finished() ile true olur (bkz. aşağıda).
	## Çekiliş bitince, ilk fırsatta (bir hedef belirir belirmez, aynı karede
	## bile olsa) hemen ateş edilir - fire_timer bu modda hiç kullanılmaz.
	if draw_before_fire and _draw_ready:
		var draw_target: Node2D = _make_facing_direction_target() if ((fire_in_facing_direction or _rim_spin) and icon_sprite) else _get_target_enemy()
		if draw_target:
			_fire_at(draw_target)
			## Elara ULTİ (R): Yay da "2 kez tetiklenir" kuralına uyar - ikinci
			## ok kısa bir gecikmeyle arkasından çıkar (bkz. _on_fire_timer_
			## timeout'taki birebir aynı mantık / DOUBLE_FIRE_VISUAL_DELAY).
			if _player_flag("elara_double_fire_active"):
				_fire_at_delayed(draw_target, DOUBLE_FIRE_VISUAL_DELAY, true)
			## Kaos Kitabı: bkz. _on_fire_timer_timeout'taki birebir aynı mantık.
			if randf() < _player_stat("item_double_fire_chance"):
				_fire_at_delayed(draw_target, ITEM_DOUBLE_FIRE_VISUAL_DELAY)
			_item_on_attack(draw_target)
			## Yay pasifi: her 3. saldırıda dönüm noktasına göre fazladan ok/oklar.
			_process_yay_multishot_passive(draw_target)

	## Şarjör (madde 296): doldurma ilerlemesi + savaş arası doldurma - bkz. _mag_process.
	if max_ammo > 0:
		_mag_process(delta, target_wait)

	## Yakın dövüş ikonu (bıçak) sürekli hedefe dönmez - sabit dururken 0
	## derece (dik, yukarı bakan) pozisyonda kalır, sadece saldırırken
	## _do_melee_swing() ile hedefe döner/gider. Menzilli silahlar (asalar/
	## tabanca) eskisi gibi her an en yakın düşmana dönmeye devam eder.
	## Reload sırasında da (Tabanca/Revolver) hedefe dönmeyi durdurur - silah
	## "elinde meşgul" görünsün diye.
	## Hücum takibi (madde 247): hedef menzilde değilse uç gidiş yönüne / görüşteki düşmana (hazır); yakın dövüş de (savuruşta
	## ikon gizli, uçan kopya dinlenme pozundan başlar - gizliyken dokunulmaz).
	if icon_sprite and not is_reloading and icon_faces_target and not _rim_spin and not _rim_active:
		if not melee:
			_wf_has_target = _update_aim(delta)
			if not _wf_has_target:
				_wf_update_facing(delta)
		elif icon_sprite.visible:
			_wf_update_facing(delta)


## Keeps the weapon icon turned towards the nearest enemy at all times, even
## while the fire timer is still on cooldown - eased so it swings smoothly
## into place instead of snapping instantly to the new angle.
## Dönen: hedef bulundu mu (yoksa uç hücum kuralıyla döner, bkz. _wf_update_facing).
func _update_aim(delta: float) -> bool:
	## Efsun kendi hedefini seçiyorsa (Destiny püskürtmesi normal atışın yerine geçer, koni en yakın düşmana) ikon ona döner -
	## silaha bağlı efekt (fx_enchant_sprite silah takibi) asanın baktığı yönden çıktığı için ikisi aynı yöne bakmalı.
	var target: Node2D = null
	if is_instance_valid(enchant_behavior):
		target = enchant_behavior.aim_target()
	if target == null:
		target = _get_target_enemy()
	if not target:
		return false
	var dir: Vector2 = (target.global_position - global_position).normalized()
	var t: float = clampf(delta * AIM_EASE_RATE, 0.0, 1.0)
	## Dönüş hızı sınırı (madde 549, Kademe 2) + ATIŞ YÖNÜ İKONA BAĞLI: mermi namlunun BAKTIĞI yönden çıkar (_shot_base_dir), ikon
	## yetişene kadar ateş sürer ama boşa gider. Sürekli ışın (Yıldırım/Gökkuşağı) da aynı: ışın namlunun yönünde uzanır, savurmada boşa
	## gider / yolundaki yaratığa değerse tik anında ona vurur (madde 549 ek 3, bkz. _update_beam_reach). Sınır uygulanmayan: Talon E
	## dizilimi (fire_in_facing_direction: mermi zaten ikonun baktığı yöne).
	var max_step: float = 0.0 if fire_in_facing_direction else deg_to_rad(WeaponFollowMath.AIM_MAX_TURN_DEG) * delta
	if max_step > 0.0:
		## Temiz nişan açısı (geri tepme "namlu kalkması" ikon dönüşüne artımlı ofset ekler; mermi bundan etkilenmesin): ikonla aynı yasayla
		## ilerler, yalnız atışlar için tutulur. Bayatsa (hedefsiz kalındı) ikonun şu anki bakışından yeniden başlar.
		var now_ms: int = Time.get_ticks_msec()
		if now_ms - _aim_angle_msec > AIM_ANGLE_STALE_MSEC:
			_aim_angle = WeaponFollowMath.current_aim(icon_sprite.rotation, mirror_icon_when_aiming_left and icon_sprite.get("flip_h") == true,
					deg_to_rad(sprite_forward_angle_deg))
		_aim_angle = WeaponFollowMath.turn_angle(_aim_angle, dir.angle(), t, max_step)
		_aim_angle_msec = now_ms
	_face_dir(dir, t, max_step)
	return true


## Temiz nişan açısı (radyan, dünya) + son güncelleme zamanı (_update_aim; atış yönü buna bağlı, bkz. _shot_base_dir).
const AIM_ANGLE_STALE_MSEC := 250
var _aim_angle: float = 0.0
var _aim_angle_msec: int = -100000
## Son atışın hedefe-sınırlı yönü (sapma açısı eklenmeden) - saçma salvosu (fire_pellets) aynı yönden açılır.
var _last_shot_dir: Vector2 = Vector2.ZERO


## Mermi bu silahta namlunun baktığı yönden mi çıkar (menzilli, ikonu hedefe dönen, ışın/dizilim/yakın dövüş/kalkan/kitap değil)?
func _shot_follows_icon() -> bool:
	return icon_sprite != null and is_instance_valid(icon_sprite) and icon_faces_target and not melee and not hitscan \
			and not fire_in_facing_direction and not _rim_spin and not _rim_active \
			and not _is_yinyang and not _is_kalkan


## Atış yönü: ikonun temiz nişan açısı (_aim_angle), hedefe en çok AIM_SHOT_TOLERANCE_DEG yaklaştırılmış. Nişan bayatsa (bu karede
## _update_aim çalışmadıysa: ilk kare, test, özel yol) eski kural: hedefe düz. `from`: yönün hesaplandığı nokta (mermi: silahın kendisi,
## sürekli ışın: namlu - madde 549 ek 3).
func _shot_base_dir(target: Node2D, from: Variant = null) -> Vector2:
	var origin: Vector2 = global_position if from == null else (from as Vector2)
	var to_target: Vector2 = (target.global_position - origin).normalized()
	if not _shot_follows_icon() or Time.get_ticks_msec() - _aim_angle_msec > AIM_ANGLE_STALE_MSEC:
		return to_target
	return WeaponFollowMath.shot_dir(Vector2.from_angle(_aim_angle), to_target, deg_to_rad(WeaponFollowMath.AIM_SHOT_TOLERANCE_DEG))



## Yay: bir sonraki atıştan önce oynayacak "ok çekiliş" animasyonu + sesini
## başlatır - hem ilk atıştan önce (_ready) hem de HER gerçek atıştan hemen
## sonra (_fire_at) çağrılır. Animasyon bitince _on_draw_finished() ile
## _draw_ready true olur - gerçek atış SADECE o zaman, _process()'te bir hedef
## belirir belirmez tetiklenir (bkz. _process, "çekmeden ok fırlatmamalı").
func _start_draw_cycle() -> void:
	if not draw_before_fire or not icon_sprite:
		return
	_draw_ready = false
	var target_wait: float = max(0.05, _effective_fire_wait())
	if held_arrow:
		held_arrow.visible = true
		held_arrow.position.x = 0.0
	if icon_sprite is AnimatedSprite2D and icon_sprite.sprite_frames and icon_sprite.sprite_frames.has_animation("draw"):
		if draw_anim_base_duration > 0.0:
			icon_sprite.speed_scale = clamp(draw_anim_base_duration / target_wait, GameManager.WEAPON_ATTACK_SPEED_MULT, draw_anim_speed_scale_max)
		## Ok'un ipi takip eden kare kare geri çekilişi (bkz. held_arrow_offsets)
		## - sadece bir kez bağlanır, "draw" her yeniden oynatıldığında zaten
		## frame 0'dan başladığı için ilk kare offseti (_on_draw_frame_changed
		## henüz çağrılmadan) yukarıdaki satırla elle sıfırlanıyor.
		if not _frame_changed_connected:
			icon_sprite.frame_changed.connect(_on_draw_frame_changed)
			_frame_changed_connected = true
		## Önceki döngüden kalma animation_finished bağlantılarını temizle,
		## yoksa aynı sinyal birden çok kez tetiklenip _draw_ready çakışması
		## yapabilir (bkz. kullanıcı bildirimi: "yay animasyonları çalışmıyor").
		if icon_sprite.animation_finished.is_connected(_on_draw_finished):
			icon_sprite.animation_finished.disconnect(_on_draw_finished)
		icon_sprite.animation_finished.connect(_on_draw_finished, CONNECT_ONE_SHOT)
		icon_sprite.stop()
		icon_sprite.play("draw")
	else:
		## SpriteFrames yoksa/animasyon bulunamazsa yine de kilitlenip
		## kalmasın diye hemen hazır sayılır.
		_draw_ready = true
	if draw_sound:
		if draw_sound_base_duration > 0.0:
			draw_sound.pitch_scale = clamp(draw_sound_base_duration / target_wait, 1.0, draw_sound_pitch_scale_max)
		draw_sound.play()


## "draw" animasyonu tam bitince çağrılır (CONNECT_ONE_SHOT) - yay artık tam
## gerilmiş durumda, _process() bir hedef bulur bulmaz ateş edecek.
func _on_draw_finished() -> void:
	_draw_ready = true


## "draw" animasyonunun HER karesinde çağrılır - ok görselini (HeldArrow) o
## karedeki ip konumuna göre kaydırır (bkz. held_arrow_offsets), böylece ok
## gerçekten ipte geriye doğru çekiliyormuş gibi görünür.
func _on_draw_frame_changed() -> void:
	if not held_arrow or held_arrow_offsets.is_empty():
		return
	var idx: int = icon_sprite.frame
	if idx >= 0 and idx < held_arrow_offsets.size():
		held_arrow.position.x = held_arrow_offsets[idx]


func _on_fire_timer_timeout() -> void:
	## bkz. _process() en başındaki aynı ölüm/yere düşme koruması - FireTimer
	## bu node'a ait ve Player öldükten sonra da tetiklenmeye devam edebiliyordu.
	var owner_node := get_parent()
	if owner_node and (owner_node.get("is_dead") == true or owner_node.get("is_downed") == true):
		return
	## 2026-10-19: sersemlemiş sahip (Minotaur savrulması, player.gd apply_stun) ateş etmez - zamanlayıcı tikler, atış atlanır.
	if owner_node and owner_node.get("is_stunned") == true:
		return
	## DÜZELTME (kullanıcı bildirimi: "Fişek tüfek ve bıçak market alanın
	## içinde saldırı yapmaya devam ediyor") - _process()'teki AYNI kontrol
	## sadece _process()'in KENDİ mantığını (namlu takibi vb.) atlıyordu,
	## FireTimer'ın kendisi (bu node'un çocuğu, ayrı bir engine zamanlayıcısı)
	## hâlâ tikleyip _fire_at()'i tetikleyebiliyordu - asıl hasarın verildiği
	## yer burasıydı ve hiç koruması yoktu (bkz. player.gd buy_weapon_copy'deki
	## eşleşen düzeltme - kök neden, bölgedeyken satın alınan silahın hiç
	## devre dışı bırakılmaması). Doğrudan koruma - totem_base.gd/
	## player_pet.gd'deki AYNI desen.
	if owner_node and owner_node.get("is_in_merchant_zone") == true:
		return
	if _owner_hidden_in_brush(owner_node): ## saklıyken ateş yok (madde 283)
		return
	if continuous_beam:
		## Şimşek Asası: FireTimer bu modda hiç kullanılmaz (bkz. _process,
		## _process_continuous_beam).
		return
	if is_reloading or draw_before_fire:
		## Yay: atış artık FireTimer'dan değil, çekiliş animasyonunun
		## bitmesinden tetiklenir (bkz. _process, _on_draw_finished).
		return
	## Boomerang: önceki mermi henüz geri dönmediyse yeni atış tetiklenmez.
	if single_active_projectile and _projectiles_in_flight > 0:
		return
	var target: Node2D = _make_facing_direction_target() if ((fire_in_facing_direction or _rim_spin) and icon_sprite) else _get_target_enemy()
	if target and _kalkan_postpone_bash():
		return ## Kalkan: atış üstüne gelirken darbeye çıkmaz, siperde bekler (madde 701)
	if target:
		_fire_at(target)
		## Elara ULTİ (R): "tüm silahlar 2 kez tetiklenir" - aynı hedefe kısa
		## bir gecikmeyle (bkz. DOUBLE_FIRE_VISUAL_DELAY) ikinci bir atış daha
		## (her ikisi de _fire_at() içindeki ELARA_DOUBLE_FIRE_DAMAGE_MULT
		## sayesinde zaten %60 hasarla işliyor).
		if _player_flag("elara_double_fire_active"):
			_fire_at_delayed(target, DOUBLE_FIRE_VISUAL_DELAY, true)
		## Kaos Kitabı: her silah bağımsız olarak %şans ile 2. kez ateşlenir
		## (kullanıcı isteği: "her silahın olasılığı birbirinden bağımsız").
		if randf() < _player_stat("item_double_fire_chance"):
			_fire_at_delayed(target, ITEM_DOUBLE_FIRE_VISUAL_DELAY)
		_item_on_attack(target)
		_mag_spend() ## şarjör: TETİK başına bir mermi (ek atışlar yemez - madde 296)
		_ramp_retime() ## Makineli: sıradaki (daha kısa) aralık hemen (madde 652)
	elif _is_yinyang:
		## Yin Yang Kitabı (madde 334, kullanıcı: "saldırması gerekmediğinde de kalkan verebilsin"): hedef yokken aynı aralıkta YALNIZ ak küre
		## kalkanı en boş oyuncuya taşır (hasar yok; kimse eksik değilse hiçbir şey) - kural + görsel + ağ YinYangBook.idle_shot.
		YinYangBookScript.idle_shot(self)


## ---------------------------------------------------------------- Eşya pasifleri (2026-10-02, bkz. items.gd)
## Ilıdaric'in Kılıcı: her silahın kendi saldırı sayacı - her 8. saldırı ikinci kez tetiklenir (Kaos Kitabı'nın kısa
## gecikmeli çift atışıyla aynı yol). Zamanbükenin Eldiveni: her saldırı Q/E'nin kalan bekleme süresini %3 azaltır.
const ITEM_ILIDARIC_EVERY := 8
var _item_attack_count: int = 0


func _item_on_attack(target: Node2D) -> void:
	var p: Node = get_parent()
	if p == null or not p.has_method("has_item"):
		return
	_item_attack_count += 1
	if p.has_item("ilidaricin_kilici") and _item_attack_count % ITEM_ILIDARIC_EVERY == 0 and is_instance_valid(target):
		_fire_at_delayed(target, ITEM_DOUBLE_FIRE_VISUAL_DELAY)
	p.item_on_weapon_attack()


## Assasin pasifi "Bıçak Uzmanlığı" (player.gd _assasin_passive_on_skill_used): yetenek kullanımından sonraki 3 sn boyunca silah vuruşlarına
## +%30 kritik şansı (madde 770 rework; eskiden kesin kritikti).
func _passive_crit_bonus() -> float:
	var p := get_parent()
	return float(p.assasin_passive_crit_bonus()) if p != null and p.has_method("assasin_passive_crit_bonus") else 0.0


## Azrail'in Gözü: oyuncunun bu yaratığa ilk vuruşu mu (player.gd item_first_hit işaretler) - işaret efekti burada.
func _item_first_hit(target: Node) -> bool:
	var p: Node = get_parent()
	if p == null or not p.has_method("item_first_hit") or not p.item_first_hit(target):
		return false
	var scene: PackedScene = load("res://scenes/fx_item_azrail_mark.tscn") as PackedScene if ResourceLoader.exists("res://scenes/fx_item_azrail_mark.tscn") else null
	if scene and is_instance_valid(target) and get_tree().current_scene:
		var fx: Node2D = scene.instantiate() as Node2D
		get_tree().current_scene.add_child(fx)
		fx.global_position = (target as Node2D).global_position
		if NetworkManager.is_multiplayer_active:
			NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "muzzle_flash", fx.global_position,
				{"scene_path": "res://scenes/fx_item_azrail_mark.tscn"})
	return true


## Vuruş başına eşya ek hasarı: Canavarlaştırma Özütü (hedefin mevcut canının %2'si, bosslara en fazla 40) + Azrail'in
## Gözü (ilk vuruşta saldırı gücünün %20'si).
const ITEM_CANAVAR_PERCENT := 0.02
const ITEM_CANAVAR_BOSS_CAP := 40.0
const ITEM_AZRAIL_AP_RATIO := 0.2


func _item_hit_bonus(target: Node, first_hit: bool) -> float:
	var p: Node = get_parent()
	if p == null or not p.has_method("has_item"):
		return 0.0
	var bonus: float = 0.0
	if p.has_item("canavarlastirma_ozutu") and is_instance_valid(target) and "health" in target:
		var extra: float = maxf(0.0, float(target.get("health"))) * ITEM_CANAVAR_PERCENT
		## 2026-10-20 denge turu (BALANCE_REV 95): tavan elitlere de uygulanır (yalnız boss tavanlıyken yüksek hız + alan/delme vuruş sayısı elitleri saniyeler içinde eritiyordu:
		## saniyede ~30-50 vuruşta %2'lik pay ~%45-65/sn can demek ve sonsuz moddaki bileşik can artışını siliyordu).
		if target.get("is_boss") == true or target.get("is_elite") == true:
			extra = minf(extra, ITEM_CANAVAR_BOSS_CAP)
		bonus += extra
	if first_hit:
		bonus += maxf(0.0, _player_stat("damage_bonus")) * ITEM_AZRAIL_AP_RATIO
	if p.has_method("item_kemik_take_bonus"):
		bonus += p.item_kemik_take_bonus() ## Kemik Kolye: yetenek sonrası ilk 6 saldırı (madde 486)
	return bonus


## Gladyatör/Barbar (yakın dövüş) ve Avcı/Gök Kartal (menzilli) hasar yüzdesi - weapon.melee'ye göre (madde 486).
func _item_class_mult() -> float:
	return _player_stat("item_melee_mult_bonus") if melee else _player_stat("item_ranged_mult_bonus")


## Kritik vuruş (Vampir Dişleri / Kan Kapanı can yenileme): oyuncuya bildirilir.
func _item_notify_crit(crit_damage: float) -> void:
	var p: Node = get_parent()
	if p != null and p.has_method("item_on_crit"):
		p.item_on_crit(crit_damage)


## ---------------------------------------------------------------- ŞARJÖR (2026-10-19, madde 296; kural + sayılar gun_mag_math.gd)
const GunMagMath := preload("res://scripts/gun_mag_math.gd")
const GunReloadFx := preload("res://scripts/gun_reload_fx.gd")
const ShellCasingFx := preload("res://scripts/shell_casing_fx.gd")
var _reload_scale: float = 1.0 ## doldurulacak mermi oranı (boş şarjör 1; savaş arası yarım şarjör daha kısa sürer - mermi başı bedel aynı)


func _mag_setup() -> void:
	_mag_key = WeaponTierArt.key_from_scene(scene_file_path)
	max_ammo = _mag_capacity()
	current_ammo = max_ammo
	is_reloading = false
	_ramp_shots = 0


## Şarjör boyu: tablo + özellik geliştirmesi ("mag_add": Makineli Uzatılmış/Tamburlu Şarjör, madde 652).
func _mag_capacity() -> int:
	var n: int = GunMagMath.mag_size(_mag_key)
	if n > 0 and is_instance_valid(enchant_behavior):
		n += maxi(0, enchant_behavior.n("mag_add"))
	return n


## Özellik değişti (demirci geliştirmesi oyun içinde): şarjör boyu güncellenir, eklenen yuvalar dolu gelir.
func _mag_refresh_capacity() -> void:
	if _mag_key == "" or max_ammo <= 0:
		return
	var cap: int = _mag_capacity()
	if cap == max_ammo:
		return
	var d: int = cap - max_ammo
	max_ammo = cap
	if not is_reloading:
		current_ammo = clampi(current_ammo + d, 0, cap)


## ---------------------------------------------------------------- HIZLANAN ŞARJÖR (Makineli, madde 652; kural gun_mag_math.gd "ramp")
## Şarjör içinde k. aralık max(tavan, başlangıç * 0,92^k) * W: ilk atışlar yavaş, giderek hızlanır; doldurmada sıfırlanır. Özellik
## "Kızışan Namlu": hot_start (Sıcak Namlu: doldurmadan sonra bu kadar adım ısınmış başlar), ramp_floor_mult (final: tavan hızı).
var _ramp_shots: int = 0 ## bu şarjörde tetiklenen atış (doldurma bitince 0)


func _ramp_on() -> bool:
	return max_ammo > 0 and GunMagMath.has_ramp(_mag_key)


func _ramp_hot() -> int:
	return maxi(0, enchant_behavior.n("hot_start")) if is_instance_valid(enchant_behavior) else 0


func _ramp_floor_mult() -> float:
	return clampf(enchant_behavior.f("ramp_floor_mult", 1.0), 0.3, 1.0) if is_instance_valid(enchant_behavior) else 1.0


## Sıradaki aralığın indeksi: n. atıştan sonraki aralık = n - 1 (+ sıcak başlangıç). Şarjörün ilk atışını beklerken de başlangıç.
func _ramp_next_k() -> int:
	return maxi(0, _ramp_shots - 1) + _ramp_hot()


## Sıradaki atış aralığı (sn): hızlanan şarjörde indeksli, diğer şarjörlü silahlarda sabit burst.
func _mag_next_gap(avg_wait: float) -> float:
	if GunMagMath.has_ramp(_mag_key):
		return GunMagMath.ramp_gap(_mag_key, avg_wait, _ramp_next_k(), _ramp_floor_mult())
	return GunMagMath.burst_wait(_mag_key, avg_wait)


## Şu an ATEŞLENEN mermi en yüksek hızda mı (_fire_at içinden: _mag_spend henüz çalışmadı -> önündeki aralık _ramp_shots - 1).
## Özellik "Kızgın Mermiler" / "Kurşun Fırtınası" delmesi bunu sorar.
func ramp_at_top() -> bool:
	if not _ramp_on() or _ramp_shots <= 0:
		return false
	return GunMagMath.ramp_at_top(_mag_key, _ramp_shots - 1 + _ramp_hot(), _ramp_floor_mult())


## 0..1 ısınma (atış sesi perdesi).
func ramp_heat() -> float:
	if not _ramp_on() or _ramp_shots <= 0:
		return 0.0
	return GunMagMath.ramp_heat(_mag_key, _ramp_shots - 1 + _ramp_hot(), _ramp_floor_mult())


## Zamanlayıcı tetikledi + mermi düştü: tekrar eden zamanlayıcı ESKİ aralıkla yeniden kurulmuştu (Timer önce time_left += wait_time,
## sonra sinyal) -> yeni aralıkla, kare taşması korunarak yeniden kur (yoksa her aralık bir öncekinin süresini kullanırdı).
func _ramp_retime() -> void:
	if not _ramp_on() or is_reloading or fire_timer == null or fire_timer.is_stopped():
		return
	var carry: float = minf(0.0, fire_timer.time_left - fire_timer.wait_time) ## -taşma (<= 0)
	var gap: float = maxf(0.05, _mag_next_gap(maxf(0.05, _effective_fire_wait())))
	fire_timer.start(maxf(0.01, gap + carry))
	fire_timer.wait_time = gap


## Tetik başına bir mermi (ek atışlar - Elara R / Kaos Kitabı / Ilıdaric / özellik ek mermisi / Talon salvosu - yemez). Son mermi
## gidince doldurma hemen başlar; bu atışın kendisi normal işler.
func _mag_spend() -> void:
	if max_ammo <= 0:
		return
	_mag_idle_t = 0.0
	current_ammo = maxi(0, current_ammo - 1)
	_ramp_shots += 1
	if current_ammo <= 0:
		_start_reload()


## _process'ten (sahip canlı, satıcı bölgesinde / çalıda değil): doldurma ilerlemesi (süre her karede güncel saldırı hızından -
## doldururken hız değişirse anında yansır) + menzilde hedef yokken yarım şarjörü doldurma.
func _mag_process(delta: float, avg_wait: float) -> void:
	if is_reloading:
		var dur: float = maxf(0.05, GunMagMath.reload_time(_mag_key, avg_wait) * _reload_scale)
		_reload_progress += delta / dur
		if is_instance_valid(_reload_fx):
			_reload_fx.set_progress(_reload_progress)
		if _reload_progress >= 1.0:
			_finish_reload((_reload_progress - 1.0) * dur)
		return
	if current_ammo < max_ammo and not _wf_has_target:
		_mag_idle_t += delta
		if _mag_idle_t >= GunMagMath.IDLE_RELOAD_DELAY:
			_start_reload()
	else:
		_mag_idle_t = 0.0


func _start_reload() -> void:
	if is_reloading or max_ammo <= 0:
		return
	is_reloading = true
	_reload_progress = 0.0
	_mag_idle_t = 0.0
	_reload_scale = clampf(float(max_ammo - current_ammo) / float(max_ammo), 0.2, 1.0)
	var dur: float = maxf(0.05, GunMagMath.reload_time(_mag_key, maxf(0.05, _effective_fire_wait())) * _reload_scale)
	var shells: int = max_ammo - current_ammo ## pompalı: yalnız eksik fişek sürülür (görsel + ses; süre kuralı aynı)
	_reload_fx = null
	## Poz yalnızca ikonun nişanı bu silahın elindeyken (Talon dizilimi / kubbe halkası dönüşü kendisi yönetir - orada süre yine işler).
	if icon_sprite and icon_faces_target and not _rim_spin and not _rim_active:
		_reload_fx = GunReloadFx.begin(self, icon_sprite, _mag_key, dur, get_parent() as Node2D, {
			"base_pos": Vector2.ZERO, "base_scale": _icon_base_scale, "forward_deg": sprite_forward_angle_deg,
			"external": true, "kill_tweens": _kill_punch_tween, "shells": shells})
	_broadcast_reload(dur, shells)


## overshoot: ilerlemenin 1'i aştığı süre (kare taşması) - bir sonraki atış aralığından düşülür, döngü tam N*W kalır.
func _finish_reload(overshoot: float = 0.0) -> void:
	is_reloading = false
	current_ammo = max_ammo
	_ramp_shots = 0 ## Makineli: yeni şarjör yine yavaş başlar
	_reload_progress = 0.0
	if is_instance_valid(_reload_fx):
		_reload_fx.finish()
	_reload_fx = null
	if fire_timer == null:
		return
	## Hedef varsa HEMEN ateş (şarjörsüz düzendeki atış anına denk), sonra şarjör içi aralık.
	## Doldururken nişan durmuştu: ilk atış eski açıdan çıkmasın, namlu hedefe anında döner.
	if icon_sprite and icon_faces_target and not _rim_spin and not _rim_active and not fire_in_facing_direction:
		var tg: Node2D = _get_target_enemy()
		if tg:
			_face_dir((tg.global_position - global_position).normalized(), 1.0)
	_on_fire_timer_timeout()
	## Şarjör içi aralık ATEŞTEN SONRA okunur (Makineli: ilk atış sayıldı, sıradaki aralık indeksi 0).
	var burst: float = maxf(0.05, _mag_next_gap(maxf(0.05, _effective_fire_wait())))
	fire_timer.start(maxf(0.02, burst - overshoot))


## Anında dolum (Elara Q / R basışı, madde 773): süren doldurma iptal (poz geri, uzak kopyaya d = 0), şarjör tam. Doldurma
## yarıda kesildiyse yeni şarjör sayılır (Makineli yavaş başlar); yarım şarjör tamamlandıysa ısınma korunur. Şarjörsüzde no-op.
func refill_magazine() -> void:
	if max_ammo <= 0:
		return
	if is_reloading:
		_cancel_reload()
		_ramp_shots = 0
		## Doldururken nişan durmuştu: hemen çıkacak atış eski açıdan olmasın (_finish_reload ile aynı).
		if icon_sprite and icon_faces_target and not _rim_spin and not _rim_active and not fire_in_facing_direction:
			var tg: Node2D = _get_target_enemy()
			if tg:
				_face_dir((tg.global_position - global_position).normalized(), 1.0)
	current_ammo = max_ammo
	_mag_idle_t = 0.0


## Sahip öldü / yere düştü: poz geri, doldurma yarıda kalır (mermi sayısı aynı, sonra yeniden başlar).
func _cancel_reload() -> void:
	if not is_reloading:
		return
	is_reloading = false
	_reload_progress = 0.0
	if is_instance_valid(_reload_fx):
		_reload_fx.abort()
	_reload_fx = null
	_broadcast_reload(0.0)


func _kill_punch_tween() -> void:
	if _punch_tween and _punch_tween.is_valid():
		_punch_tween.kill()


## Uzak kopyalar aynı doldurmayı oynatır (remote_player.gd _start_weapon_reload); d = 0 iptal.
func _broadcast_reload(dur: float, shells: int = -1) -> void:
	if not NetworkManager.is_multiplayer_active:
		return
	var owner_player: Node = get_parent()
	if not owner_player or not owner_player.has_method("_get_weapon_index"):
		return
	var slot_idx: int = owner_player._get_weapon_index(self)
	if slot_idx < 0:
		return
	NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "weapon_reload", global_position, {
		"slot_index": slot_idx, "d": dur, "n": shells})


func get_nearest_enemy() -> Node2D:
	return _get_nearest_enemy()


## Silahın kendi global_position'ı, ikonun süzüldüğü/karaktere göre
## konumlandığı yerde duruyor (hover_offset + fan/slot ofseti) - birden
## fazla silah sahibi olunduğunda (bkz. buy_weapon_copy) her biri karakterin
## etrafında FARKLI bir noktada durur. Menzil/en-yakın-düşman hesabı bu
## YÜZDEN silahın KENDİ konumunu kullanır - aksi halde (parent/karakter
## konumu kullanılsaydı) TÜM silahlar birebir aynı "en yakın düşmanı"
## seçerdi, yani her silah kendi bulunduğu tarafa değil, hep karaktere en
## yakın tek bir düşmana saldırırdı (bkz. kullanıcı bildirimi: "her silah
## kendi konumuna yakın yaratığa saldırması gerekirken karaktere en yakın
## yaratığa saldırıyorlar").
func _attack_origin() -> Vector2:
	## Menzil merkezi: dikeyde karakterin ortası, yatayda ikonun x'i (bkz. WeaponTargetPriority.range_center).
	var owner_node := get_parent() as Node2D
	if owner_node == null:
		return global_position
	if is_on_dome_rim():
		## Kubbe tacından ateş: menzil/hedef merkezi eski kenar halkasındaki noktası (dome_weapon_ring.gd aim_point; taç kubbenin
		## ~1,3 yarıçap yukarısında, oradan ölçülen menzil kubbenin güneyine yetişmezdi).
		return _rim_aim_pos if _rim_aim_pos != null else global_position
	return WeaponTargetPriorityScript.range_center(owner_node.global_position, global_position)


const EnemyWorldBridgeScript := preload("res://scripts/enemy_world/enemy_world_bridge.gd")
## Aday sorgusu (yeni yolda C++ ızgarası, eski yolda tüm grup) - aşağıdaki seçicilerin süzgeçleri aynen kalır.
const EnemyQueryScript := preload("res://scripts/enemy_world/enemy_query.gd")

func _get_nearest_enemy() -> Node2D:
	## Yaratık yeniden yazımı (PLAN Aşama 2/3): bu fonksiyon _update_aim üzerinden HER SİLAHTA HER KAREDE çağrılıyor - 1000
	## yaratıkta tüm grubu GDScript'te taramak silah başına ~1-2 ms. Yeni yolda kayıtlı yaratıklar C++'ta AYNI süzgeçle
	## (ölü değil, untargetable değil, VisionFog.can_target) aranır; C++'ta olmayan tek canlı "enemies" üyesi görev kopyaları.
	var ew: Object = EnemyWorldBridgeScript.fog_world(get_tree())
	if ew != null:
		var o: Vector2 = _attack_origin()
		var best: Node2D = ew.call("query_nearest", o, VisionFogScript.TARGETABLE_MIN_VISIBILITY) as Node2D
		var best_d: float = o.distance_to(best.global_position) if best != null else INF
		for c in get_tree().get_nodes_in_group("mission_copies"):
			if not is_instance_valid(c) or not c.is_in_group("enemies") or c.get("is_dead") == true:
				continue
			if not _can_target(c):
				continue
			var dc: float = o.distance_to((c as Node2D).global_position)
			if dc < best_d:
				best_d = dc
				best = c
		if best == null or (attack_range > 0.0 and best_d > attack_range):
			return null
		return best
	var enemies := get_tree().get_nodes_in_group("enemies")
	if enemies.is_empty():
		return null
	var origin: Vector2 = _attack_origin()
	var nearest: Node2D = null
	var nearest_dist := INF
	for e in enemies:
		if not is_instance_valid(e):
			continue
		# Corpses stay in the "enemies" group for their death animation before
		# being freed - skip them, otherwise weapons keep "locking on" to a
		# dying enemy (wasting shots that visibly fly toward it/past it)
		# instead of the actual nearest live threat.
		if e.get("is_dead") == true:
			continue
		if not _can_target(e):
			continue
		var d := origin.distance_to(e.global_position)
		if d < nearest_dist:
			nearest_dist = d
			nearest = e
	if nearest == null:
		return null
	if attack_range > 0.0 and nearest_dist > attack_range:
		return null
	return nearest


## bkz. fire_in_facing_direction üstündeki not - sahne ağacına hiç
## EKLENMEYEN (gerek yok: ebeveyni olmayan bir Node2D'nin global_position'ı
## zaten kendi position'ına eşittir), tek örneği tekrar tekrar yeniden
## konumlandırılan "hayalet" bir hedef döndürür. _fire_at() SADECE
## target.global_position (yön/VFX konumu) okur ve target.has_method(
## "take_damage") ile GERÇEK hasar uygulayıp uygulamayacağına karar verir -
## bu node'da o method YOK, yani "hedefsiz" bir yöne ateş etmiş gibi
## davranır; mermi/hitscan kendi çarpışmasıyla GERÇEK bir düşmana rastlarsa
## normal şekilde hasar verir.
var _facing_direction_target: Node2D = null

## Yakın dövüş silahları "hayalet" hedefe savurunca hiçbir yaratığa vurmaz (hayalet take_damage'sizdir) - sadece
## hayaletin etrafındaki melee alan payı uygulanırdı. Talon Silah Salvosu'nda bu, "silah ne kadar vuruyorsa o kadar
## vursun" kuralını bozuyordu; bu yüzden ışının üstünde (menzil içinde) gerçek bir yaratık varsa o hedef seçilir.
## Yaratığın gövde yarıçapına eklenen ışın payı (px):
const FACING_MELEE_RAY_MARGIN := 24.0

func _find_enemy_on_facing_ray(origin: Vector2, dir: Vector2, reach: float, margin: float = FACING_MELEE_RAY_MARGIN) -> Node2D:
	var ray_end: Vector2 = origin + dir * reach
	var best: Node2D = null
	var best_along: float = INF
	for e in EnemyQueryScript.candidates(get_tree(), origin, reach + EnemyQueryScript.BODY_PAD + margin):
		if not is_instance_valid(e) or e.get("is_dead") == true or not (e is Node2D):
			continue
		if not _can_target(e):
			continue
		var epos: Vector2 = (e as Node2D).global_position
		var closest: Vector2 = Geometry2D.get_closest_point_to_segment(epos, origin, ray_end)
		var body_radius: float = float(e._body_radius) if "_body_radius" in e else 20.0
		if epos.distance_to(closest) > body_radius + margin:
			continue
		var along: float = origin.distance_to(closest)
		if along < best_along:
			best_along = along
			best = e
	return best


## İkonun O ANKİ baktığı yön (Talon E dizilimi / kubbe girdabı: yuvanın dışa bakışı). Yakın dövüşte vuruş animasyonunun dönüşü
## (_strike_rot_now) çıkarılır: yön savuruşla sallanmasın, hep yuvanın dışa bakışı olsun.
func _icon_facing_dir() -> Vector2:
	var forward: float = deg_to_rad(sprite_forward_angle_deg)
	var base_rot: float = icon_sprite.rotation - _strike_rot_now()
	## Aynalanan ikonlarda (tabanca/tüfek, mirror_icon_when_aiming_left) sola bakarken rotasyon değil flip_h kullanılır:
	## _update_aim'deki "rotation = açı - PI + forward" formülünün tersi burada (namlu ters yöne ateş etmesin).
	var facing_angle: float = base_rot + forward
	if mirror_icon_when_aiming_left and icon_sprite.get("flip_h") == true:
		facing_angle = base_rot + PI - forward
	return Vector2(cos(facing_angle), sin(facing_angle))


func _make_facing_direction_target() -> Node2D:
	if not _facing_direction_target:
		_facing_direction_target = Node2D.new()
	var facing_dir: Vector2 = _icon_facing_dir()
	var reach: float = attack_range if attack_range > 0.0 else 400.0
	if melee:
		## Vuruş zincirin ucunda (bkz. TalonFormationMath.SALVO_MELEE_*): eskiden menzil boyu ışındaki yaratık seçiliyor, silah
		## zincirden kopup oraya savruluyordu. Artık yalnız ikonun önündeki kısa hat; hayalet de ikonun hemen önünde.
		reach = _salvo_melee_reach()
		var back: float = TalonFormationMath.SALVO_MELEE_BACK
		var on_blade: Node2D = _find_enemy_on_facing_ray(global_position - facing_dir * back, facing_dir, reach + back,
				TalonFormationMath.SALVO_MELEE_MARGIN)
		if on_blade:
			return on_blade
	_facing_direction_target.position = global_position + facing_dir * reach
	return _facing_direction_target


## Salvoda yakın dövüş vuruş hattının boyu (dünya px): menzil kartları + Talon Devleşme / efsun alanı ile büyür.
func _salvo_melee_reach() -> float:
	var grow_ratio: float = attack_range / _base_attack_range if _base_attack_range > 0.0 else 1.0
	return TalonFormationMath.SALVO_MELEE_REACH * maxf(0.25, grow_ratio * aoe_radius_multiplier * _enchant_aoe_mult())


## Silah Talon salvosunun (E) dizilimindeyken yakın dövüş vuruşu yuvada kalır (bkz. _salvo_melee_jab / _salvo_melee_contact).
func _salvo_melee_strike_active() -> bool:
	return melee and fire_in_facing_direction and icon_sprite != null


## Talon salvosu başlarken (player.gd _skill_talon_weapon_salvo): süren savuruş / zincir beklemesi ikonu dünyada bir noktada
## tutuyordu - kesilir, ikon yuvasına (zincirin ucuna) döner.
func cancel_melee_swing() -> void:
	if not melee or icon_sprite == null:
		return
	salvo_strike_clear()
	if _melee_swing_tween and _melee_swing_tween.is_valid():
		_melee_swing_tween.kill()
		icon_sprite.position = Vector2.ZERO
		icon_sprite.scale = _icon_base_scale
	_melee_swing_tween = null


## Salvoda yakın dövüş vuruş ANİMASYONU (2026-11-12, kullanıcı: "zincire bağlı saldırı animasyonu + spam"): ikon yuvasında (zincirin
## ucunda) kalır; silahın türüne göre (kılıç/tırpan yay çizer, bıçak üç kez saplar, balyoz kaldırıp indirir, mızrak/kalkan geri çekilip
## atılır) yuvaya göre örneklenir (SalvoStrikeMath, tek kaynak) - yuva döndükçe vuruş de döner. Konum/dönüş player.gd
## _talon_set_weapons_circular'da formasyon duruşuna EKLENİR (salvo_strike_pose). Kukla aynı örnekleyiciyi "weapon_fire"da başlatır.
## Salvo başlarken süren savuruş/zincir beklemesi (madde 347) cancel_melee_swing ile kesilir; ikon dinlenme ölçeğine döner.
var _strike_kind: String = ""
var _strike_t: float = -1.0 ## < 0: vuruş yok; saniye olarak ilerler
var _strike_dur: float = 0.0
var _strike_side: float = 1.0


func _salvo_strike_kind() -> String:
	if _is_uzunkilic:
		return "sword"
	if _is_dagger:
		return "dagger"
	if _is_topuz:
		return "hammer"
	if _is_pence:
		return "scythe"
	if _is_mizrak:
		return "spear"
	if _is_kalkan:
		return "shield"
	return ""


## Yeni vuruşu başlatır (öncekini keser - spam); süreyi (sn) döner (kuklaya "ss_dur" olarak gider).
func _salvo_strike_start() -> float:
	var kind: String = _salvo_strike_kind()
	if icon_sprite == null or kind == "":
		return 0.0
	if _melee_swing_tween and _melee_swing_tween.is_valid():
		_melee_swing_tween.kill()
	_melee_swing_tween = null
	if _punch_tween and _punch_tween.is_valid():
		_punch_tween.kill()
	icon_sprite.scale = _icon_base_scale
	icon_sprite.position = Vector2.ZERO
	_strike_kind = kind
	_strike_dur = SalvoStrikeMath.duration(kind, _effective_fire_wait())
	_strike_t = 0.0
	_strike_side = -_strike_side
	return _strike_dur


## Yuvanın dışa baktığı açıda vuruşun şu anki duruşu: {"pos": formasyon konumuna eklenir, "rot": formasyon dönüşüne eklenir}.
func salvo_strike_pose(outward_angle: float) -> Dictionary:
	if _strike_t < 0.0 or _strike_dur <= 0.0 or _strike_kind == "":
		return {"pos": Vector2.ZERO, "rot": 0.0}
	return SalvoStrikeMath.sample(_strike_kind, _strike_t / _strike_dur, _strike_side, outward_angle)


func _strike_rot_now() -> float:
	if _strike_t < 0.0:
		return 0.0
	return float(salvo_strike_pose(0.0)["rot"])


func salvo_strike_clear() -> void:
	_strike_t = -1.0
	_strike_kind = ""


## Salvoda yakın dövüş hasarı: silahın KENDİ temas kuralı (kılıç alanı, bıçak parçaları, topuz/tırpan, mızrak hattı, kalkan
## itmesi) hemen, zincir ucundaki noktada. Bıçak/mızrak/kalkanın kendi temas efektleri vuruş modülünün planından çıktığı için
## (kuklada yok) salvoda ortak kesik efekti kullanılır - iki ekranda "melee_hit" ile aynı.
const SALVO_FALLBACK_HIT_SCENE: PackedScene = preload("res://scenes/fx_hit_slash_streak.tscn")

func _salvo_melee_contact(target: Node2D, center: Vector2, real_hit: bool, final_damage: float, is_crit: bool, shield_pen: float,
		direction: Vector2) -> void:
	var speed: float = _melee_effect_speed_scale()
	if _is_uzunkilic:
		_sword_contact(target, center, real_hit, final_damage, is_crit, shield_pen, direction)
	elif _is_topuz:
		_topuz_contact(target, center, real_hit, final_damage, is_crit, shield_pen, direction)
	elif _is_pence:
		_pence_contact(target, center, real_hit, final_damage, is_crit, shield_pen, TirpanReapMath.segment_gap(speed), direction)
	else:
		if real_hit:
			_spawn_melee_hit_fx(direction, center, speed, hit_impact_scene if hit_impact_scene else SALVO_FALLBACK_HIT_SCENE)
		if _is_dagger:
			_dagger_contact(target, center, real_hit, final_damage, is_crit, shield_pen, DaggerStabMath.segment_gap(speed))
		elif _is_mizrak:
			_mizrak_contact(target, center, real_hit, final_damage, is_crit, shield_pen, direction, {}, speed, false)
		elif _is_kalkan:
			_kalkan_contact(target, center, real_hit, final_damage, is_crit, shield_pen, direction, {}, false)
		else:
			_melee_strike(target, center, real_hit, final_damage, is_crit, shield_pen)


## Hangi hedefleme moduna göre saldırılacağını seçer - Tüftüf hariç herkes
## en yakın düşmanı hedeflemeye devam eder (eski davranış).
func _get_target_enemy() -> Node2D:
	## Efsun hedef seçimi (Düello) - efsun null dönerse silahın normal seçimi.
	if is_instance_valid(enchant_behavior):
		var picked: Node2D = enchant_behavior.pick_target()
		if is_instance_valid(picked):
			return picked
	## Menzilde boss / görev kopyası varsa silah DAİMA onlara odaklanır (kullanıcı isteği 2026-09-25) - kural TEK yerde:
	## weapon_target_priority.gd (uzak kuklanın nişanı da aynısını çağırır).
	var priority: Node2D = WeaponTargetPriorityScript.nearest_priority_target(get_tree(), _attack_origin(), attack_range,
			func(e: Node) -> bool: return _can_target(e))
	if priority != null:
		if target_prefer_unfrozen:
			_claimed_frost_target = priority
		return priority
	if target_highest_health:
		return _get_highest_health_enemy()
	if target_prefer_unfrozen:
		return _get_nearest_unfrozen_enemy()
	return _get_nearest_enemy()


## Buz Asası: menzildeki en yakın DONMAMIŞ düşmanı hedefler (donmayı daha
## fazla düşmana yaymak için) - hiç donmamış düşman yoksa (hepsi is_frozen)
## normal en yakın düşman mantığına düşer (bkz. _get_nearest_enemy) ki asa
## "hedefsiz" kalıp ateş etmeyi bırakmasın.
##
## DÜZELTME (kullanıcı bildirimi: "buz asası veya büyücü kız ile donmuş
## düşmanlar hedef alınamıyor") - eskiden bu fonksiyon donmuş düşmanları
## MESAFEDEN BAĞIMSIZ tamamen göz ardı ediyordu: sürekli yeni (donmamış)
## düşman gelen bir dalgada, menzilde HER ZAMAN en az bir donmamış düşman
## bulunduğu için zaten donmuş (ve genelde çoktan yakın dövüş mesafesindeki)
## düşmanlar SONSUZA KADAR hedeflenemiyor, yani hiç bitirilemiyordu. Artık
## en yakın donmamış düşman İLE en yakın düşman (donmuş dahil) birlikte
## hesaplanıyor - en yakın düşman zaten donmamışsa hiçbir şey değişmiyor,
## ama en yakın düşman DONMUŞSA ve ondan belirgin şekilde (bkz.
## PREFER_UNFROZEN_MAX_EXTRA_DIST) daha yakın bir donmamış alternatif YOKSA
## artık o yakın donmuş düşman hedeflenmeye devam ediyor.
const PREFER_UNFROZEN_MAX_EXTRA_DIST := 80.0

## Kullanıcı isteği: aynı oyuncudaki DİĞER Buz Asası kopyalarının o anki
## hedeflerini (_claimed_frost_target) toplar - _get_nearest_unfrozen_enemy()
## bunları (bosslar hariç) hariç tutarak donmayı farklı yaratıklara yayar.
## get_parent() burada da (bkz. dosyanın başka yerlerindeki "owner_char"
## deseni) doğrudan oyuncu düğümünü verir - kardeş silahler onun diğer
## çocuklarıdır.
func _get_sibling_frost_targets() -> Array:
	var claimed: Array = []
	var owner_char: Node = get_parent()
	if not owner_char:
		return claimed
	for w in owner_char.get_children():
		if w == self or not (w is Node) or not w.has_method("get_claimed_frost_target"):
			continue
		var t = w.get_claimed_frost_target()
		if t:
			claimed.append(t)
	return claimed


## bkz. _get_sibling_frost_targets - Buz Asası olmayan silahlerde
## target_prefer_unfrozen=false olduğu için her zaman null döner (no-op).
func get_claimed_frost_target() -> Node2D:
	return _claimed_frost_target if target_prefer_unfrozen else null


func _get_nearest_unfrozen_enemy() -> Node2D:
	var enemies: Array = EnemyQueryScript.candidates(get_tree(), _attack_origin(), attack_range + 1.0 if attack_range > 0.0 else INF)
	if enemies.is_empty():
		_claimed_frost_target = null
		return null
	var origin: Vector2 = _attack_origin()
	var claimed_by_siblings: Array = _get_sibling_frost_targets()
	var nearest: Node2D = null
	var nearest_dist := INF
	var nearest_unfrozen: Node2D = null
	var nearest_unfrozen_dist := INF
	## Kullanıcı isteği: "birden fazla buz asasına sahip olunca hepsi aynı
	## yaratığa ateş ediyor" - en yakın donmamış adayın YANINDA, başka bir Buz
	## Asası kopyasının HENÜZ hedeflemediği (ya da hedef bir boss olduğu için
	## paylaşımın serbest olduğu) en yakın donmamış adayı da ayrıca izliyoruz.
	var nearest_unfrozen_unclaimed: Node2D = null
	var nearest_unfrozen_unclaimed_dist := INF
	for e in enemies:
		if not is_instance_valid(e):
			continue
		if e.get("is_dead") == true:
			continue
		if not _can_target(e):
			continue
		var d := origin.distance_to(e.global_position)
		if d < nearest_dist:
			nearest_dist = d
			nearest = e
		if e.get("is_frozen") != true:
			if d < nearest_unfrozen_dist:
				nearest_unfrozen_dist = d
				nearest_unfrozen = e
			var is_claimed_by_sibling: bool = e.get("is_boss") != true and claimed_by_siblings.has(e)
			if not is_claimed_by_sibling and d < nearest_unfrozen_unclaimed_dist:
				nearest_unfrozen_unclaimed_dist = d
				nearest_unfrozen_unclaimed = e
	if nearest == null:
		_claimed_frost_target = null
		return null
	if attack_range > 0.0 and nearest_dist > attack_range:
		_claimed_frost_target = null
		return null
	var result: Node2D
	# Sahiplenilmemiş (ya da boss olduğu için paylaşımı serbest) bir donmamış
	# aday varsa VE en yakın düşmandan aşırı uzak değilse (bkz.
	# PREFER_UNFROZEN_MAX_EXTRA_DIST), dağıtma davranışı için onu tercih et.
	if nearest_unfrozen_unclaimed and (nearest.get("is_frozen") != true or nearest_unfrozen_unclaimed_dist <= nearest_dist + PREFER_UNFROZEN_MAX_EXTRA_DIST) \
			and (attack_range <= 0.0 or nearest_unfrozen_unclaimed_dist <= attack_range):
		result = nearest_unfrozen_unclaimed
	# En yakın düşman zaten donmamışsa (en sık durum, sahiplenilmiş olsa
	# bile - hiç uygun alternatif yoksa boş kalmak yerine paylaşır) onu
	# hedefle.
	elif nearest.get("is_frozen") != true:
		result = nearest
	# En yakın düşman donmuş: yakınında (belirgin şekilde daha uzak
	# olmayan) donmamış bir alternatif varsa donmayı yaymak için onu
	# tercih et, yoksa donmuş düşmanı hedeflemeye devam et (bkz. yukarıdaki
	# düzeltme notu).
	elif nearest_unfrozen and nearest_unfrozen_dist <= nearest_dist + PREFER_UNFROZEN_MAX_EXTRA_DIST \
			and (attack_range <= 0.0 or nearest_unfrozen_dist <= attack_range):
		result = nearest_unfrozen
	else:
		result = nearest
	## DÜZELTME (kullanıcı bildirimi: "Buz asası aynı hedefe ateş etmemesi
	## gerekiyor (boss hariç) sürekli rasgele yakın başka DONMAMIŞ hedefleri
	## dondurmaya çalışan bir item bu") - üstteki mantık result'ı HEP
	## deterministik ("en yakın") seçiyordu, bu yüzden bir düşman tam donana
	## kadar (donma birkaç isabet gerektirebiliyor) hep AYNI hedefe
	## kilitleniyordu. Yukarıdaki hysteresis/sahiplenme/boss mantığı
	## DEĞİŞMEDİ (hâlâ hangi BÖLGENİN hedefleneceğine karar veriyor) - sadece
	## o bölgedeki KESİN seçim artık _pick_random_nearby_unfrozen ile
	## rastgele, isabetler farklı yaratıklara yayılıyor.
	var final_target: Node2D = _pick_random_nearby_unfrozen(result, claimed_by_siblings)
	_claimed_frost_target = final_target
	return final_target


## bkz. _get_nearest_unfrozen_enemy üstündeki DÜZELTME notu - preferred
## ZATEN donmuşsa (son çare fallback'i, uygun donmamış alternatif hiç
## yoktu) rastgeleliğe gerek yok, doğrudan onu döndürür. Değilse preferred'e
## PREFER_UNFROZEN_MAX_EXTRA_DIST içindeki AYNI şekilde uygun (donmamış,
## boss değilse sahiplenilmemiş) diğer adaylarla birlikte bir havuz kurup
## rastgele birini seçer.
func _pick_random_nearby_unfrozen(preferred: Node2D, claimed_by_siblings: Array) -> Node2D:
	if not is_instance_valid(preferred) or preferred.get("is_frozen") == true:
		return preferred
	var pool: Array = [preferred]
	for e in EnemyQueryScript.candidates(get_tree(), preferred.global_position, PREFER_UNFROZEN_MAX_EXTRA_DIST + 1.0):
		if e == preferred or not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		if not _can_target(e):
			continue
		if e.get("is_frozen") == true:
			continue
		if e.get("is_boss") != true and claimed_by_siblings.has(e):
			continue
		if preferred.global_position.distance_to(e.global_position) <= PREFER_UNFROZEN_MAX_EXTRA_DIST:
			pool.append(e)
	return pool[randi() % pool.size()]


## Tüftüf: hedef önceliği "canı yüksek > hiç zehirlenmemiş > tüm yaratıklar"
## (kullanıcı isteği) - kural TEK yerde, bkz. tuftuf_targeting.gd (remote_player.gd
## kozmetik kopyası da aynısını çağırıyor). Her ateşte (ve her _update_aim karesinde)
## yeniden hesaplandığı için hedefin canı düştükçe ya da yeni bir yaratık zehirlenip/
## belirdikçe hedef kendiliğinden değişir, ayrı bir takip mantığı gerekmez. Fonksiyon
## adı eski "en yüksek can" isteğinden kaldı (test_vision_targeting.gd kullanıyor).
func _get_highest_health_enemy() -> Node2D:
	var enemies: Array = EnemyQueryScript.candidates(get_tree(), _attack_origin(), attack_range + 1.0 if attack_range > 0.0 else INF)
	if enemies.is_empty():
		return null
	return TuftufTargetingScript.pick(enemies, _attack_origin(), attack_range, func(e: Node) -> bool: return _can_target(e))


## Şimşek Asası: her karede menzildeki hedefi tazeler - hedef değişirse
## (yenisi belirirse, öncekinin öldüğü/menzil dışına çıktığı için) eski ışın
## efekti kapatılıp yenisi başlar; hedef aynı kalırsa ışın sadece pozisyonunu
## güncellemeye devam eder (bkz. fx_lightning_beam.gd _process).
## ÖNEMLİ (bug fix - 2. tur): fx_lightning_beam.gd'nin ışını hiç "büyümüyor",
## setup() çağrılır çağrılmaz aynı karede TAM boyunda beliriyor (bkz. o script,
## _update_shape) - yani "ışın hedefe ulaşana kadar bekle" diye görsel bir
## ipucu yok, bekleme SÜRESİ tamamen hasarın kendisiyle sağlanmalı. Bu yüzden
## artık her hedef (DEĞİŞİMİ) - ister ışın hiç yokken ilk kez başlasın, ister
## bir düşman ölüp yerine hemen başka biri hedeflensin, FARK ETMEKSİZİN -
## sayaç TAM BİR tik aralığına sıfırlanır; hiçbir zaman anında (0 bekleme ile)
## hasar verilmez. Eskiden "ilk hedefe hemen bir tik" diye özel bir durum
## vardı - kullanıcı bunun "animasyon başlamadan/anında öldürüyor, hedef
## değişince aniden herşeye birden vuruyormuş gibi görünüyor" diye
## bildirmesi üzerine tamamen kaldırıldı.
## Tik aralığı sabit beam_tick_interval DEĞİL, diğer tüm silahlerin
## FireTimer.wait_time'ıyla BİREBİR AYNI formülle (fire_rate * fire_rate_
## multiplier) hesaplanıyor - böylece saldırı hızı kartları/tier bonusları
## tik sıklığını da hızlandırır ("saldırı hızına bağlı artıcak şekilde"
## isteği). beam_tick_interval (taban 1.0sn) hâlâ referans - fire_rate'in
## kendi taban değerine (_base_fire_rate) göre değişim ORANIYLA ölçeklenir,
## böylece tier 1 (hiç bonus yokken) tam olarak beam_tick_interval saniyede
## bir tık atar.
func _process_continuous_beam(delta: float) -> void:
	## Talon E (Silah Salvosu) / kubbe girdabı: ışın hedef aramaz, yaratık olsun olmasın ikonun BAKTIĞI yönde (dönerken de) düz açılır;
	## yolundaki ilk yaratığa tik anında vurur (savurma kuralı, _update_beam_reach). Hayalet hedef = ikonun önünde menzil boyu nokta.
	var facing: bool = _beam_facing_mode()
	var target: Node2D = _make_facing_direction_target() if facing else _get_target_enemy()
	if not target or not is_instance_valid(target):
		_end_beam(true)
		return
	var rate_ratio: float = _effective_fire_wait() / _base_fire_rate if _base_fire_rate > 0.0 else 1.0
	## BUG DÜZELTMESİ (2026-09-24 denge turu): Elara ULTİ'si (Çift Tetik) ışın silahında "2 kez tetiklenme"yi hiç
	## uygulamıyordu (FireTimer yolu ışında erken dönüyor) ama _deal_beam_tick her tiki yine x0.6 ile çarpıyordu -
	## ulti açıkken Yıldırım Asası %40 ZAYIFLIYORDU. Artık ışın 2 kat sık tikler (x0.6 ile birlikte diğer silahlar gibi x1.2).
	if _player_flag("elara_double_fire_active"):
		rate_ratio *= 0.5
	var effective_tick_interval: float = max(0.05, beam_tick_interval * rate_ratio)
	_beam_interval = effective_tick_interval
	if target != _beam_target and _beam_fx and is_instance_valid(_beam_fx) and _beam_fx.has_method("retarget") and not _beam_fx.get("_releasing"):
		## Gökkuşağı: hedef değişince ışın + giriş sesi baştan başlamaz (efekt zaten _beam_tip'i izler; ağda "rbeam_update" uç günceller).
		_beam_target = target
		_beam_tick_timer = effective_tick_interval
	elif target != _beam_target:
		## ışın bir süredir kapalıysa final yeniden gönderilir (uca koşar); hedef değişiminde (_end_beam az önce) koşmaz
		var launch: bool = not (_beam_fx and is_instance_valid(_beam_fx)) and Time.get_ticks_msec() - _beam_last_end_msec > BEAM_RELAUNCH_MSEC
		_end_beam()
		_beam_target = target
		## Hedef (yeniden) kilitlendiği HER an tik sayacı TAM aralığa
		## sıfırlanır - anında/aynı karede hasar asla verilmez (yukarıdaki
		## yoruma bkz.).
		_beam_tick_timer = effective_tick_interval
		if beam_scene:
			var origin_node: Node2D = muzzle if muzzle else (icon_sprite if icon_sprite else self)
			## Işın ucu: efekt hedef düğümü gibi _beam_tip'i izler; ışın görünmeden önce doğru yere konur.
			_ensure_beam_tip()
			_update_beam_reach(target, origin_node, facing)
			_beam_fx = beam_scene.instantiate()
			get_tree().current_scene.add_child(_beam_fx)
			if _beam_fx.has_method("setup"):
				_beam_fx.setup(origin_node, _beam_tip)
			if _beam_fx.has_method("set_launch"):
				_beam_fx.set_launch(launch)
			## İlk çakış sesi (madde 294) - uzakta "beam_start" alınınca remote_player.gd _start_beam_vfx çalar.
			if _beam_fx.has_method("play_strike_sfx"):
				_beam_fx.play_strike_sfx(_beam_end, get_instance_id())
			## Gökkuşağı finali: uç ve parlaklık ilk karede de doğru olsun (ağ başlangıcı da aynı veriyi taşır).
			_update_beam_reach(target, origin_node, facing)
			# Broadcast the exact muzzle position so remote beams start at the same point.
			if NetworkManager.is_multiplayer_active:
				var start_data: Dictionary = _beam_net_data(origin_node)
				if beam_net_kind == "beam":
					start_data["beam_type"] = "lightning"
				else:
					start_data["ln"] = launch
				NetworkManager.send_player_vfx(multiplayer.get_unique_id(), beam_net_kind + "_start", _beam_net_end(target), start_data)
	var origin_now: Node2D = muzzle if muzzle else (icon_sprite if icon_sprite else self)
	_update_beam_reach(target, origin_now, facing)
	# Keep both endpoints synchronized while the player or target moves.
	if NetworkManager.is_multiplayer_active and not NetworkManager.should_throttle("%s_%d" % [beam_net_kind, multiplayer.get_unique_id()], 0.05):
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), beam_net_kind + "_update", _beam_net_end(target), _beam_net_data(origin_now))
	_beam_tick_timer -= delta
	if _beam_tick_timer <= 0.0:
		_beam_tick_timer += effective_tick_interval
		## Tik anında ışının O AN değdiği yaratığa vurur (kilitliyse hedef; savurmada ışının ilk değdiği - hiçbiri yoksa boşa gider).
		var hit_positions: Array = []
		if _beam_hit != null and is_instance_valid(_beam_hit) and _beam_hit.get("is_dead") != true:
			hit_positions.append(_beam_hit.global_position)
			_deal_beam_tick(_beam_hit)
		for e in _beam_extra_targets:
			if is_instance_valid(e) and e.get("is_dead") != true:
				hit_positions.append((e as Node2D).global_position)
				_deal_beam_tick(e, true)
		## Gökkuşağı: vurulan her hedefte renk patlaması + vuruş sesi (Yıldırım kendi sesini _deal_beam_tick'te çalar).
		if not hit_positions.is_empty() and _beam_fx and is_instance_valid(_beam_fx) and _beam_fx.has_method("play_tick"):
			_beam_fx.play_tick(hit_positions)
			if NetworkManager.is_multiplayer_active:
				NetworkManager.send_player_vfx(multiplayer.get_unique_id(), beam_net_kind + "_hit", hit_positions[0], {"ps": hit_positions})


## Gökkuşağı Asası (madde 306): ışının ucu + delinen ek hedefler + özellik parlaklığı (tutma / kamaşma) her karede. Finalde (özellik
## bayrağı "beam_pierce") ışın hedef yönünde menzil sonuna uzanır, hattaki (BEAM_PIERCE_RADIUS) herkes ek hedef olur.
## facing: Talon E / kubbe girdabı - hedef yok, ışın ikonun baktığı yönde (hayalet hedef yalnız menzil için); asla kilitli sayılmaz.
func _update_beam_reach(target: Node2D, origin_node: Node2D, facing: bool = false) -> void:
	_beam_extra_targets.clear()
	_beam_hit = null
	var ench: Node = enchant_behavior if is_instance_valid(enchant_behavior) else null
	var pierce: bool = ench != null and ench.flag("beam_pierce")
	var a: Vector2 = origin_node.global_position
	var has_target: bool = is_instance_valid(target)
	var to_target: Vector2 = (target.global_position - a) if has_target else Vector2.ZERO
	## Işının yönü: ikonun temiz nişan açısı, hedefe en çok AIM_SHOT_TOLERANCE_DEG yaklaştırılmış (mermiyle aynı kural, _shot_base_dir).
	var dir: Vector2 = _icon_facing_dir() if facing else (_shot_base_dir(target, a) if has_target else Vector2.RIGHT)
	if dir == Vector2.ZERO:
		dir = Vector2.RIGHT
	## KİLİTLİ: nişan oturmuş, ışın tam hedefe (eski davranış). Değilse ışın namlunun baktığı yönde uzanır (boşa gidebilir).
	var locked: bool = not facing and (not has_target or to_target == Vector2.ZERO or absf(dir.angle_to(to_target)) < 0.001)
	if locked and has_target:
		_beam_hit = target
	if pierce and (has_target or facing):
		## madde 551: ışın sahibin görüş elipsinin kenarına kadar (kilitliyse en az hedefin biraz ötesine)
		var owner_node: Node2D = get_parent() as Node2D
		var center: Vector2 = owner_node.global_position if owner_node != null else a
		var edge: Vector2 = ProjectileRangeScript.vision_edge_along(a, dir, center, get_tree())
		var reach: float = a.distance_to(edge)
		if locked:
			reach = maxf(reach, a.distance_to(target.global_position) + 12.0)
		_beam_end = a + dir * reach
		var line: Array = _collect_pierce_targets(a, _beam_end, _beam_hit)
		if _beam_hit == null and not line.is_empty():
			## savurma: hattaki en yakın birincil sayılır (ışık saçılması + ses ondan), diğerleri delinen ek hedef
			line.sort_custom(func(x: Node, y: Node) -> bool:
				return a.distance_squared_to((x as Node2D).global_position) < a.distance_squared_to((y as Node2D).global_position))
			_beam_hit = line.pop_front() as Node2D
		_beam_extra_targets = line
	elif locked and has_target:
		_beam_end = target.global_position
	else:
		## savurma (temel ışın): menzil boyunca ilk değen yaratıkta biter, hiçbiri yoksa menzil sonunda boşa gider
		var reach_len: float = attack_range if attack_range > 0.0 else maxf(to_target.length() if not facing else 400.0, 1.0)
		var far: Vector2 = a + dir * reach_len
		var hits: Array = _beam_ray_hits(a, far, BEAM_HIT_RADIUS)
		if hits.is_empty():
			_beam_end = far
		else:
			_beam_hit = hits[0] as Node2D
			_beam_end = a + dir * clampf((_beam_hit.global_position - a).dot(dir), 0.0, reach_len)
	if _beam_tip != null and is_instance_valid(_beam_tip):
		_beam_tip.global_position = _beam_end
	if _beam_fx and is_instance_valid(_beam_fx):
		if _beam_fx.has_method("set_end"):
			_beam_fx.set_end(_beam_end, pierce)
		if _beam_fx.has_method("set_glow"):
			_beam_fx.set_glow(ench.beam_glow(_beam_hit) if ench != null else 0.0)
		## namlu parıltısı + uçtaki saçılma yalnız ışın bir yaratığa değerken (boşa giden / savrulan ışında yok)
		if _beam_fx.has_method("set_hit"):
			var touching: bool = _beam_hit != null and is_instance_valid(_beam_hit)
			_beam_fx.set_hit(touching, (_beam_hit as Node2D).global_position if touching else null)


## Işın bu karede ikonun baktığı yöne mi açılır (Talon E dizilimi / Şovalye kubbesi girdabı)? Yaratık aramaz, menzil dışını beklemez.
func _beam_facing_mode() -> bool:
	return (fire_in_facing_direction or _rim_spin) and icon_sprite != null


## Işın efektinin hedef diye izlediği boş düğüm (bkz. _beam_tip).
func _ensure_beam_tip() -> void:
	if _beam_tip != null and is_instance_valid(_beam_tip):
		return
	_beam_tip = Node2D.new()
	_beam_tip.name = "BeamTip"
	get_tree().current_scene.add_child(_beam_tip)
	_beam_tip.global_position = _beam_end


## a -> b doğrusuna `radius` içinde değen hedeflenebilir yaratıklar, a'dan uzaklığa göre sıralı (en yakın önce).
func _beam_ray_hits(a: Vector2, b: Vector2, radius: float) -> Array:
	var out: Array = []
	var half: float = a.distance_to(b) * 0.5
	for e in EnemyQueryScript.candidates(get_tree(), (a + b) * 0.5, half + radius):
		if not is_instance_valid(e) or e.get("is_dead") == true or not e.has_method("take_damage") or not _can_target(e):
			continue
		var p: Vector2 = (e as Node2D).global_position
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)) <= radius:
			out.append(e)
	out.sort_custom(func(x: Node, y: Node) -> bool:
		return a.distance_squared_to((x as Node2D).global_position) < a.distance_squared_to((y as Node2D).global_position))
	return out


func _collect_pierce_targets(a: Vector2, b: Vector2, primary: Node2D) -> Array:
	var out: Array = []
	var half: float = a.distance_to(b) * 0.5
	for e in EnemyQueryScript.candidates(get_tree(), (a + b) * 0.5, half + BEAM_PIERCE_RADIUS):
		if e == primary or not is_instance_valid(e) or e.get("is_dead") == true or not e.has_method("take_damage"):
			continue
		if not _can_target(e):
			continue
		var p: Vector2 = (e as Node2D).global_position
		if p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)) <= BEAM_PIERCE_RADIUS:
			out.append(e)
	return out


## Gökkuşağı Asası IŞIK SAÇILMASI (madde 551): birincil hedefin çevresindeki en yakın RBEAM_SPLASH_MAX düşmana tik hasarının yarısı.
## Zincir değil (sekmez), kamaşma saymaz; finalde ışının deldiği ek hedefler zaten tam hasar aldığı için atlanır. Kritik tikin hasarı yarıya
## iner ama kritik görünür (aynı tik).
func _apply_beam_splash(center: Vector2, primary: Node2D, tick_damage: float, is_crit: bool, shield_pen: float) -> void:
	var picks: Array = []
	for e in EnemyQueryScript.candidates(get_tree(), center, RBEAM_SPLASH_RADIUS):
		if e == primary or not is_instance_valid(e) or e.get("is_dead") == true or not e.has_method("take_damage"):
			continue
		if _beam_extra_targets.has(e) or not _can_target(e):
			continue
		var d2: float = center.distance_squared_to((e as Node2D).global_position)
		if d2 <= RBEAM_SPLASH_RADIUS * RBEAM_SPLASH_RADIUS:
			picks.append([d2, e])
	picks.sort_custom(func(x: Array, y: Array) -> bool: return float(x[0]) < float(y[0]))
	for i in range(mini(RBEAM_SPLASH_MAX, picks.size())):
		var e: Node = picks[i][1]
		BalanceLogScript.tag_weapon(self)
		e.take_damage(tick_damage * RBEAM_SPLASH_RATIO, is_crit, shield_pen)


## Işının şu an vurduğu düşmanlar (birincil + delinenler) - Göz Kamaştıran Işık özelliği tutma süresini bunlarla sayar.
func beam_targets() -> Array:
	var out: Array = []
	## Birincil = ışının O AN değdiği yaratık (_beam_hit; savurmada değişir -> tutma süresi sıfırlanır), hiçbirine değmiyorsa boş.
	if _beam_hit != null and is_instance_valid(_beam_hit) and _beam_fx != null and is_instance_valid(_beam_fx):
		out.append(_beam_hit)
		for e in _beam_extra_targets:
			if is_instance_valid(e) and e.get("is_dead") != true:
				out.append(e)
	return out


## Ağa giden ışın ucu: ışının gerçek ucu (kilitliyse hedefin konumu, savurmada namlunun yönündeki nokta, finalde görüş kenarı).
func _beam_net_end(target: Node2D) -> Vector2:
	if _beam_tip != null and is_instance_valid(_beam_tip):
		return _beam_end
	if _beam_fx and is_instance_valid(_beam_fx) and _beam_fx.get("pierce") == true:
		return _beam_end
	return target.global_position


func _beam_net_data(origin_node: Node2D) -> Dictionary:
	var d: Dictionary = {"from_pos": origin_node.global_position}
	if beam_net_kind == "rbeam" and _beam_fx and is_instance_valid(_beam_fx):
		d["pi"] = _beam_fx.get("pierce") == true
		d["h"] = snappedf(float(_beam_fx.get("glow")), 0.05)
		d["ht"] = _beam_hit != null and is_instance_valid(_beam_hit) ## ışın bir yaratığa değiyor mu (uzakta namlu parıltısı + saçılma)
		## finalde ışının ucu görüş kenarı: ışık saçılmasının merkezi (birincil hedef) ayrıca gider (madde 551)
		if d["pi"] and _beam_hit != null and is_instance_valid(_beam_hit):
			d["sp"] = _beam_hit.global_position
	return d


## Işını (varsa) kapatır - hedef kaybolduğunda/değiştiğinde çağrılır. soft: hedef kalmadı (ışın gerçekten bitiyor) - Gökkuşağı finali
## incelerek söner (fx release); hedef değişiminde hemen silinir (yenisi aynı karede açılır).
func _end_beam(soft: bool = false) -> void:
	if _beam_fx and is_instance_valid(_beam_fx):
		_beam_last_end_msec = Time.get_ticks_msec()
		if soft and _beam_fx.has_method("release"):
			_beam_fx.release()
		else:
			_beam_fx.queue_free()
	_beam_fx = null
	_beam_target = null
	_beam_hit = null
	_beam_extra_targets.clear()
	if _beam_tip != null and is_instance_valid(_beam_tip):
		_beam_tip.queue_free()
	_beam_tip = null
	_stop_beam_tremor()
	if NetworkManager.is_multiplayer_active:
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), beam_net_kind + "_stop", Vector2.ZERO, {})


## Yıldırım asası aktifken (ışın hedefe kilitli) ikon hafifçe titrer (kullanıcı isteği 2026-10-04). Uzak kopya: remote_player.gd
## _update_beam_tremor (AYNI WeaponJuice.tremor_offset). Konum yerelde Vector2.ZERO taban; kritik tikinin "jitter" tween'i
## (_punch_tween) sürerken ona karışılmaz.
var _beam_tremor_on: bool = false


func _apply_beam_tremor() -> void:
	if not icon_sprite or not _beam_fx or not is_instance_valid(_beam_fx):
		return
	if _punch_tween and _punch_tween.is_valid():
		return
	icon_sprite.position = WeaponJuice.tremor_offset(Time.get_ticks_msec() / 1000.0)
	_beam_tremor_on = true


## Elara ultisi (Çift Tetik) aktifken TÜM silah ikonları titrer (2026-10-10, kullanıcı isteği). Uzak kopya remote_player.gd _update_beam_tremor ("elara_double"
## bayrağı). Yakın dövüş/savuruş/kritik tween'i sürerken karışılmaz (ikon zaten hareket ediyor).
var _ult_tremor_on: bool = false


func _apply_ult_tremor() -> void:
	if not icon_sprite:
		return
	var owner_char: Node = get_parent()
	var on: bool = owner_char != null and owner_char.get("elara_double_fire_active") == true and owner_char.get("is_dead") != true and not melee
	if _punch_tween and _punch_tween.is_valid():
		return
	if on:
		icon_sprite.position = WeaponJuice.tremor_offset(Time.get_ticks_msec() / 1000.0 + float(get_index()) * 0.37)
		_ult_tremor_on = true
	elif _ult_tremor_on:
		icon_sprite.position = Vector2.ZERO
		_ult_tremor_on = false


func _stop_beam_tremor() -> void:
	if _beam_tremor_on and icon_sprite:
		icon_sprite.position = Vector2.ZERO
	_beam_tremor_on = false


func _attach_shadow_under_owner() -> void:
	if not (shadow_sprite and is_instance_valid(shadow_sprite)) or shadow_sprite.get_parent() != null:
		return
	var shadow_host: Node = get_parent()
	var foot_shadow: Node = shadow_host.get_node_or_null("Shadow") if shadow_host != null else null
	if foot_shadow != null:
		shadow_host.add_child(shadow_sprite)
		shadow_host.move_child(shadow_sprite, foot_shadow.get_index() + 1)
		shadow_sprite.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_ON
	else:
		add_child(shadow_sprite)
		move_child(shadow_sprite, 0)
	shadow_sprite.queue_redraw()


## Silah satılır/yok edilirse (bkz. player.gd remove_owned_weapon) açık kalmış
## bir ışın varsa (Şimşek Asası) sahipsiz kalmasın diye o da serbest bırakılır.
func _exit_tree() -> void:
	if continuous_beam:
		_end_beam()
	if _wf_back != null and is_instance_valid(_wf_back):
		_wf_back.queue_free() ## sırttaki görüntü sahibin çocuğu - silahla birlikte gitsin
	_wf_back = null
	## Gölge artık sahibin çocuğu (bkz. shadow_sprite kurulumu) - silahla birlikte gitsin.
	if shadow_sprite and is_instance_valid(shadow_sprite) and shadow_sprite.get_parent() != self:
		if shadow_sprite.get_parent() == null:
			shadow_sprite.free() ## henüz ağaca girmemiş (ertelenmiş ekleme) - sızıntı olmasın
		else:
			shadow_sprite.queue_free()


## Şimşek Asası artık saniyede 3 kez tik atıyor (beam_tick_interval taban
## 1/3sn), her tik TAM hasarın sadece %33'ünü veriyor (bkz. kullanıcı
## bildirimi: "saniyede 3 defa hasar vermesini ve her hasarın %33 vurmasını
## istiyorum, bu sayede hedef değiştirince tek atmıcak ve vurunca hiç
## vurmuyormuş gibi gözükmücek") - toplam saniyelik hasar ~aynı kalır
## (3 x %33 = %99 ≈ damage), sadece çok daha sık/küçük parçalara bölünmüş
## olur; hem "hedef değişince anında tek vuruşla öldürüyor" hissini hem de
## "vurunca hiç vurmuyormuş gibi" boşluk hissini ortadan kaldırır.
const BEAM_TICK_DAMAGE_RATIO := 0.33

## Şimşek Asası'nın tik hasarı: normal _fire_at()'teki hasar hesaplama
## zinciriyle AYNI (rage/Talon/kritik), sadece FireTimer
## yerine beam_tick_interval'a bağlı. Birincil hedefe BEAM_TICK_DAMAGE_RATIO
## kadarı, chain_jump_count kadar EK (en yakın farklı) düşmana bunun da
## chain_damage_percent'i kadarı uygulanır (bkz. _apply_chain_jumps).
## is_pierce: Gökkuşağı finalinde delinen ek hedef (madde 306) - tam hasar, ama ses/kritik animasyonu/Büyücü güçlendirmesi/zincir/fired yalnız birincilde.
func _deal_beam_tick(target: Node2D, is_pierce: bool = false) -> void:
	if not target.has_method("take_damage"):
		return
	var hit_pos: Vector2 = target.global_position
	var final_damage: float = damage * beam_tick_ratio * rage_multiplier
	## Büyücü Kız pasifi: güçlendirme ışın silahında bir sonraki tike (+%60) (silahta animasyon yok).
	final_damage *= 1.0 if is_pierce else _take_surge_mult()
	final_damage *= 1.0 + _player_stat("talon_damage_bonus")
	final_damage *= 1.0 - maxf(_player_stat("talon_salvo_damage_penalty"), _rim_spin_penalty) ## Talon E aktifken / kubbe girdabında -%25 (TalonFormationMath.SALVO_DAMAGE_PENALTY)
	var first_hit: bool = _item_first_hit(target)
	var is_crit: bool = first_hit or randf() < crit_chance + _passive_crit_bonus()
	if is_crit:
		final_damage *= crit_damage + _player_stat("item_crit_damage_bonus")
		## Kritik tik: asa hafifçe titrer (bkz. WeaponCritAnim "jitter") - uzak kopyaya da gider.
		if icon_sprite and not is_pierce:
			WeaponCritAnim.play_ranged(self, icon_sprite, _crit_key(), (target.global_position - global_position), Vector2.ZERO,
				_icon_base_scale, recoil_distance)
			if NetworkManager.is_multiplayer_active:
				_broadcast_weapon_fire_anim(target.global_position - global_position, Vector2.ZERO, 0.0, {"crit": true})
	var shield_pen: float = weapon_shield_pen_bonus
	## Elara TEMEL/ULTİ - bkz. _fire_at()'teki birebir aynı blok. Sürekli ışın
	## (Şimşek Asası) nadiren de olsa Elara'ya verilirse tikleri de aynı
	## kurala uysun diye burada da tekrarlanıyor.
	## (2026-09-28: Elara E artık kalkanı TAMAMEN yok saymıyor - kullanıcı: "Gerçek hasar bonusunu kaldırıyoruz". Evrimi "Delici
	## Oklar" isabet başına ek %15 gerçek hasar ekler - bkz. player.gd evo_weapon_hit.)
	if _player_flag("elara_double_fire_active"):
		final_damage *= ELARA_DOUBLE_FIRE_DAMAGE_MULT
	## Eldiven/Sigara: item_flat_hit_damage (düz +hasar) ve
	## item_damage_mult_bonus (%hasar artışı) - bkz. items.gd.
	final_damage += _player_stat("item_flat_hit_damage") + _item_hit_bonus(target, first_hit)
	final_damage *= 1.0 + _player_stat("item_damage_mult_bonus") + _item_class_mult()
	if is_crit:
		_item_notify_crit(final_damage)
	shield_pen += _player_stat("shield_pen_percent")
	## Efsun: ışın tiki de bir isabet - hasar değişikliği, kalkan delme, element (bkz. enchant_behavior.gd on_beam_tick).
	var ench: Node = enchant_behavior if is_instance_valid(enchant_behavior) else null
	if ench:
		final_damage = ench.modify_damage(final_damage * (1.0 + GameManager.enchant_damage_percent), target)
		shield_pen += ench.extra_shield_pen()
	shield_pen = cap_shield_pen(shield_pen, always_true_damage)
	BalanceLogScript.tag_weapon(self)
	target.take_damage(final_damage, is_crit, shield_pen)
	## Vuruş sesi hedefte (kritikte ağır) + uğultu çökmesi (fx_lightning_beam.gd, madde 294); ışın açıkken player.gd ortak ateş sesini çalmaz.
	## Uzak oyunculara "beam_hit": aynı ses dosyası + perde (remote_player.gd _beam_hit_sfx).
	if not is_pierce and _beam_fx and is_instance_valid(_beam_fx) and _beam_fx.has_method("play_tick_sfx"):
		var snd: Dictionary = _beam_fx.play_tick_sfx(hit_pos, is_crit, _beam_interval)
		if NetworkManager.is_multiplayer_active:
			NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "beam_hit", hit_pos, snd)
	if ench and is_instance_valid(target):
		ench.on_beam_tick(target, final_damage)
	## Şaman pasifi: bu tik = 1 "saldırı" (bkz. enemy.gd try_shaman_weapon_burn
	## üstündeki not) - yakma bu tikte EN FAZLA 1 düşmanda (birincil hedef ya
	## da bir sekme hedefi) tetiklenebilir, aşağı _apply_chain_jumps'a taşınır.
	var _shaman_burn_applied: bool = false
	if target.has_method("try_shaman_weapon_burn"):
		_shaman_burn_applied = target.try_shaman_weapon_burn()
	var jumps: int = chain_jump_count + (ench.chain_bonus() if ench else 0)
	var chain_pct: float = ench.chain_pct(chain_damage_percent) if ench else chain_damage_percent
	if jumps > 0 and not is_pierce and is_instance_valid(target):
		_apply_chain_jumps(target, final_damage * chain_pct, is_crit, shield_pen, _shaman_burn_applied, jumps)
	if not is_pierce and beam_net_kind == "rbeam":
		_apply_beam_splash(hit_pos, target, final_damage, is_crit, shield_pen)
	if not is_pierce:
		fired.emit((target.global_position - global_position).normalized())
	_apply_item_slow_on_hit(target)
	_evo_on_hit(target, final_damage, (target.global_position - global_position).normalized())


## Birincil hedefe EN YAKIN chain_jump_count kadar farklı düşmana (birincil
## hedefin kendisi hariç) chain_damage kadar hasar uygular. Her sıçrama
## bir önceki hedeften yeni hedefe görsel bir elektrik arkı (fx_lightning_
## chain) bırakır - önceden bu efekt hiç oluşturulmuyordu (bkz.
## FxLightningChainScene yorumu), sıçrama tamamen görünmezdi.
func _apply_chain_jumps(primary: Node2D, chain_damage: float, is_crit: bool, shield_pen: float, shaman_burn_applied: bool = false, jumps: int = -1) -> void:
	if jumps < 0:
		jumps = chain_jump_count
	var ench: Node = enchant_behavior if is_instance_valid(enchant_behavior) else null
	var jump_range: float = CHAIN_JUMP_RANGE * (ench.chain_range_mult() if ench else 1.0)
	var candidates: Array = []
	for e in EnemyQueryScript.candidates(get_tree(), primary.global_position, jump_range + 1.0):
		if e == primary or not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		if not e.has_method("take_damage"):
			continue
		if not _can_target(e):
			continue
		## DÜZELTME: sekme artık sadece birincil hedefin CHAIN_JUMP_RANGE
		## yarıçapı içindeki yaratıkları aday sayıyor (bkz. sabit üstündeki not).
		if primary.global_position.distance_to(e.global_position) > jump_range:
			continue
		candidates.append(e)
	candidates.sort_custom(func(a, b):
		return primary.global_position.distance_to(a.global_position) < primary.global_position.distance_to(b.global_position))
	var n: int = min(jumps, candidates.size())
	## Zincir görsel olarak sırayla sıçrasın diye (birincil -> 1. -> 2. -> ...)
	## bir önceki hedefi takip ediyoruz - sadece hepsi birincilden ayrı ayrı
	## sıçramış gibi değil, gerçek bir "zincir" hissi versin diye.
	var chain_from: Node2D = primary
	for i in range(n):
		var chain_to: Node2D = candidates[i]
		BalanceLogScript.tag_weapon(self)
		chain_to.take_damage(chain_damage, is_crit, shield_pen, true) ## zincir sıçraması = alan
		if not shaman_burn_applied and chain_to.has_method("try_shaman_weapon_burn"):
			shaman_burn_applied = chain_to.try_shaman_weapon_burn()
		_spawn_chain_lightning_fx(chain_from, chain_to)
		if ench:
			ench.on_hit(chain_to, chain_damage, false, null)
		chain_from = chain_to
	if ench:
		ench.on_chain(primary, candidates.slice(0, n), chain_damage)


## Bkz. _apply_chain_jumps üstündeki yorum - iki düşman arasında (veya
## birincil hedeften ilk sıçramaya) kısa ömürlü bir zikzak elektrik arkı
## oluşturur ve multiplayer'da uzak oyunculara da yayınlar.
func _spawn_chain_lightning_fx(from_node: Node2D, to_node: Node2D) -> void:
	if not FxLightningChainScene or not is_instance_valid(from_node) or not is_instance_valid(to_node):
		return
	var fx: Node2D = FxLightningChainScene.instantiate() as Node2D
	get_tree().current_scene.add_child(fx)
	if fx.has_method("setup"):
		fx.setup(from_node, to_node)
	## DÜZELTME: bu RPC, dosyadaki DİĞER tüm kozmetik broadcast'lerin
	## (muzzle_flash, recoil, wfire, hitscan_impact - hepsi NetworkManager.
	## should_throttle ile sınırlanıyor) aksine hiç throttle edilmiyordu.
	## _apply_chain_jumps() bunu HER sıçrama için ayrı ayrı çağırıyor (bkz.
	## o fonksiyondaki for döngüsü) ve bu da (özellikle Şimşek Asası'nın
	## saniyede 3 tik atan sürekli ışınıyla, bkz. _deal_beam_tick) chain_
	## jump_count arttıkça saniyede onlarca unreliable RPC'ye çıkıyordu.
	## Ziva relay'i bunu "flood" sayıp bağlantıyı sessizce kapatıyor (bkz.
	## dosya başındaki network_manager.gd notu) - katılımcıların Şimşek
	## Asası ateş eder etmez/oyuna girer girmez oyundan düşmesinin/donmasının
	## asıl nedeni muhtemelen buydu. Diğerleriyle aynı desene uyup burada da
	## throttle uyguluyoruz.
	if NetworkManager.is_multiplayer_active and not NetworkManager.should_throttle("chain_%d" % multiplayer.get_unique_id(), 0.05):
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "chain_lightning", to_node.global_position, {
			"from_pos": from_node.global_position,
		})


## Kitelama Seti: item_enemy_slow_percent > 0 ise hasar verilen düşmana 5sn'lik
## hareket yavaşlatma uygular (bkz. enemy.gd apply_slow/_process_slow) - hasar
## vermek etkiyi baştan başlatır (kullanıcı isteği), stack YAPMAZ. Item
## sahip değilse (item_enemy_slow_percent=0) hiçbir şey yapmaz.
func _apply_item_slow_on_hit(target: Node2D) -> void:
	var slow_percent: float = _player_stat("item_enemy_slow_percent")
	if slow_percent > 0.0 and is_instance_valid(target) and target.has_method("apply_slow"):
		target.apply_slow(slow_percent, 5.0)


## Yetenek evrimlerinin "saldırıların ..." etkileri (geri itme, yavaşlatma, ek gerçek hasar, kopya silah can çalması) - TEK
## kanca: isabet kararı burada, etkinin kendisi sahibin player.gd evo_weapon_hit'inde (evrim/buff durumunu o bilir).
## Mermiler projectile.gd'den evo_on_projectile_hit ile aynı yere gelir. Sahip bir oyuncu değilse (kopya/önizleme) no-op.
func _evo_on_hit(target: Node2D, dmg: float, dir: Vector2) -> void:
	var owner_p: Node = get_parent()
	if owner_p and owner_p.has_method("evo_weapon_hit") and is_instance_valid(target):
		owner_p.evo_weapon_hit(self, target, dmg, dir)


func evo_on_projectile_hit(body: Node, dmg: float, dir: Vector2) -> void:
	if body is Node2D:
		_evo_on_hit(body as Node2D, dmg, dir)


func _fire_at(target: Node2D) -> void:
	if _owner_hidden_in_brush(get_parent()): ## saklıyken ateş yok (madde 283) - gecikmeli/yankı/efsun/salvo atışlarının da son kapısı
		return
	## Şaman pasifi (Totem Auraları): bu TEK saldırı (bu _fire_at() çağrısı -
	## alan hasarlı bir yakın dövüş vuruşu birden fazla düşmana değebilir)
	## kapsamında yakma EN FAZLA 1 düşmanda tetiklenebilir - bkz. enemy.gd
	## try_shaman_weapon_burn() üstündeki kök neden notu.
	var _shaman_burn_applied: bool = false
	## Şarjör (madde 296): mermi burada DEĞİL tetikte düşer (_mag_spend) - ek atışlar (_fire_at_delayed, efsun/özellik ek mermisi,
	## Talon salvosu) şarjör yemez.

	## Yay: gerçek atış anında elde tutulan ok görseli kaybolur - _fire_at
	## sonunda başlayacak bir sonraki çekiliş döngüsü onu tekrar görünür yapar.
	if draw_before_fire and held_arrow:
		held_arrow.visible = false

	## Efsun: atış başı kancası (sayaçlar, "hazır" durumları) - hasar/kritik hesabından ÖNCE.
	var ench: Node = enchant_behavior if is_instance_valid(enchant_behavior) else null
	if ench:
		ench.on_fire(target, _enchant_extra_shot)
		## Efsun normal atışın YERİNE geçiyorsa (Destiny of Ice and Fire püskürtmesi - koni efsunun kendi zamanlayıcısıyla
		## işler) mermi/isabet hiç üretilmez; sadece atış sesi/ikon tepkisi kalır.
		if ench.replaces_shot():
			return
	var final_damage: float = damage * rage_multiplier
	final_damage *= 1.0 + _player_stat("talon_damage_bonus")
	final_damage *= 1.0 - maxf(_player_stat("talon_salvo_damage_penalty"), _rim_spin_penalty) ## Talon E aktifken / kubbe girdabında -%25 (TalonFormationMath.SALVO_DAMAGE_PENALTY)
	## Azrail'in Gözü (eşya): bu yaratığa ilk vuruş garanti kritik (+ aşağıda ek hasar).
	var first_hit: bool = _item_first_hit(target)
	var is_crit: bool = first_hit or randf() < crit_chance + _passive_crit_bonus() + (ench.crit_bonus(target) if ench else 0.0)
	if is_crit:
		## Son Felaket Pençesi: kritik çarpanına +0.5 (sınırı aşabilir).
		final_damage *= crit_damage + (ench.crit_damage_bonus(target) if ench else 0.0) + _player_stat("item_crit_damage_bonus")
	## Efsun: ek atış hasar çarpanı (ör. Ok Yağmuru ek okları %80) + efsunun kendi hasar değişikliği (güç, koşullu bonuslar).
	final_damage *= _shot_damage_mult * (1.0 + GameManager.enchant_damage_percent)
	## Büyücü Kız pasifi (bkz. arcane_surge): bekleyen güçlendirme bu asıl atışta tüketilir (+%60); mermi görünümü _fire_at'te (look["surge"]).
	var surge_mult: float = _take_surge_mult()
	_surge_shot = surge_mult > 1.0
	final_damage *= surge_mult
	if ench:
		final_damage = ench.modify_damage(final_damage, target)
	## ATIŞ YÖNÜ (madde 549 ek): menzilli silahta namlunun BAKTIĞI yön (hedefe en çok AIM_SHOT_TOLERANCE_DEG yaklaştırılmış) - ikon hedefe
	## dönene kadar mermi boşa gider; yakın dövüş / ışın / Talon dizilimi eski kuralda (hedefe düz ya da zaten ikonun yönü).
	var direction: Vector2 = _shot_base_dir(target)
	_last_shot_dir = direction
	if _shot_angle_offset != 0.0:
		direction = direction.rotated(_shot_angle_offset)
	## (2026-09-30: burada ilk sürümden kalma "get_skill_character_id() == 5 ise her atışta mor hız çizgisi" bloğu vardı. Q
	## yetenek id'si 5 olan karakter uzun zamandır yoktu - blok hiç çalışmıyordu; Assasin'in Q/E değişimiyle Q id'si 5
	## olunca aniden (ve sadece kasterin ekranında, yayınsız) her atışta çizgi çıkaracaktı. Bugünkü davranışı korumak için silindi.)
	## Hedefin konumu BİR KEZ burada yakalanır - aşağıda _apply_knockback
	## hedefi itip global_position'ını değiştirebiliyor, eğer ikon (yukarıda)
	## ve efekt (aşağıda) konumu iki farklı zamanda okusaydı ikisi birbirinden
	## kopardı. Artık ikisi de aynı, tutarlı noktayı kullanıyor.
	var target_pos_at_attack: Vector2 = target.global_position
	## melee_lunge_range_ratio > 0 olan silahlerde ikon VE efekt hedefin O ANKİ
	## gerçek konumuna değil, saldırı yönünde attack_range'in bu oranı kadar
	## SABİT bir noktaya giderdi - bkz. melee_lunge_range_ratio yorumu. Kullanıcı
	## bunun "yaratıkların üstüne saldırmıyor" görünmesine yol açtığını bildirdi,
	## bu yüzden artık HİÇBİR silah (Pençe/Topuz/Uzunkılıç dahil) bu parametreyi
	## configure_melee()'ye vermiyor - hepsi varsayılan 0.0'da, yani melee_at_
	## position HER ZAMAN gerçek hedef konumu (target_pos_at_attack) ile aynı.
	## Mekanizma ileride tekrar gerekirse diye kodda duruyor, şu an no-op.
	var melee_at_position: Vector2 = target_pos_at_attack
	if melee and melee_lunge_range_ratio > 0.0:
		melee_at_position = global_position + direction * (attack_range * melee_lunge_range_ratio)
	## Efektler (savuruş + isabet) artık DAMAGE/knockback'ten ÖNCE, burada
	## spawn ediliyor - konumları (melee_at_position/target_pos_at_attack)
	## zaten hasardan/knockback'ten önce sabitlendiği için bu sıralama
	## değişikliği hiçbir hasar/knockback değerini etkilemez, sadece
	## _do_melee_swing'e "ne kadar bekleyip döneceğini" (hold_duration)
	## önceden söyleyebilmemizi sağlar - bkz. kullanıcı bildirimi: "kesme
	## efekti bitmeden kılıcın geri dönmesi [sorunu]".
	var melee_effect_hold: float = 0.0
	var fire_extra: Dictionary = {}
	if is_crit:
		fire_extra["crit"] = true
	## Talon Silah Salvosu (E): yakın dövüş vuruşu zincirin ucunda - ikon yuvada kalıp dışa dürtülür (bkz. _salvo_melee_jab);
	## silaha özel savuruşlar dünyaya sabit planla ikonu dönen zincirden koparıp öteye atıyordu. Kukla "weapon_fire"ı formasyonda
	## zaten _kick_formation_icon ile oynatır.
	var salvo_strike: bool = _salvo_melee_strike_active()
	if salvo_strike:
		var strike_dur: float = _salvo_strike_start()
		if NetworkManager.is_multiplayer_active:
			fire_extra["ss_dur"] = snappedf(strike_dur, 0.005) ## kukla vuruşu aynı sürede oynatır (SalvoStrikeMath)
			_broadcast_weapon_fire_anim(direction, target_pos_at_attack, 0.0, fire_extra)
	elif melee and _is_uzunkilic:
		## Uzunkılıç: hedefe atılıp üstünden yay çizen kendi savuruşu (bkz. _start_sword_swing) - diğer yakın dövüş
		## silahlarının hedef üstündeki "Z" zikzağı ve eski kırmızı hilal (fx_uzunkilic_slash) kılıçta kullanılmıyor.
		_start_sword_swing(direction, target_pos_at_attack, is_crit)
	elif melee and _is_dagger:
		## Bıçak: "Kıvılcım Saplama" (madde 231) - geri çekilip üç saplama + pişmiş efekt; zikzak/boyalı X ve
		## broadcast_weapon_attack kopyası kullanılmıyor (uzak kukla efekti DaggerStabMath.play içinde kendisi çıkarır).
		_start_dagger_stab(direction, target_pos_at_attack, is_crit)
	elif melee and _is_topuz:
		## Topuz: "Yer Sarsıntısı" (madde 235) - kaldır, geri ger, tepeden indir + pişmiş iz/yer/üst efekt; eski yana park,
		## fx_topuz_slash ve broadcast_weapon_attack kopyası kullanılmıyor (uzak kukla efekti TopuzSlamMath.play içinde çıkarır).
		_start_topuz_slam(direction, target_pos_at_attack, is_crit)
	elif melee and _is_pence:
		## Tırpan: "Kara Hasat" (madde 512) - geri kurul, geril, 260 derece biç + hayalet bıçak ve pişmiş efektler; zikzak,
		## fx_pence_slash ve broadcast_weapon_attack kopyası kullanılmıyor (uzak kukla efekti TirpanReapMath.play içinde çıkarır).
		_start_tirpan_reap(direction, target_pos_at_attack, is_crit)
	elif melee and _is_mizrak:
		## Mızrak: "Işık Hattı" (madde 305) - süzül, geri çek, sapla + pişmiş ışık çizgisi; özellik Cirit'in sırasıysa fırlatma.
		## broadcast_weapon_attack kopyası kullanılmıyor (uzak kukla efekti MizrakThrustMath.play içinde çıkarır).
		_start_mizrak_thrust(direction, target_pos_at_attack, is_crit)
	elif melee and _is_kalkan:
		## Kalkan: "Hayalet Kalkan" (madde 338) - yüzü hedefe dönük öne çık, kurul, çarp + duraklama, temasta hayalet silüet.
		## broadcast_weapon_attack kopyası kullanılmıyor (uzak kukla aynı planı KalkanBashMath.play ile oynatır).
		_start_kalkan_bash(direction, target_pos_at_attack, is_crit)
	elif melee:
		var fx_speed: float = _melee_effect_speed_scale()
		var slash_fx_node: Node2D = _spawn_slash_fx(direction, melee_at_position, fx_speed)
		var hit_fx_node: Node2D = _spawn_melee_hit_fx(direction, target_pos_at_attack, fx_speed)
		if NetworkManager.is_multiplayer_active:
			var s_key: String = String(get_meta("shop_key", "dagger"))
			NetworkManager.broadcast_weapon_attack.rpc(global_position, target_pos_at_attack, s_key, "melee")
		melee_effect_hold = max(
			_fx_playback_duration(slash_fx_node, fx_speed),
			_fx_playback_duration(hit_fx_node, fx_speed))
		## Menzilli silahların ateş yönünün TERSİNE kaçtığı "geri tepme"
		## yerine, yakın dövüşte ikon hedefe doğru hızlı ileri-geri
		## (kesiyormuş gibi) hareket eder - bkz. _do_melee_swing(). Artık
		## efekt(ler) tamamen bitmeden dönmeye başlamıyor (melee_effect_hold).
		_do_melee_swing(direction, melee_at_position, melee_effect_hold, is_crit)
		if NetworkManager.is_multiplayer_active:
			_broadcast_weapon_fire_anim(direction, melee_at_position, melee_effect_hold, fire_extra)
	else:
		_do_recoil(direction, is_crit)
		_spawn_muzzle_flash(direction)
		if max_ammo > 0:
			GunReloadFx.on_shot(icon_sprite, _mag_key, direction, get_parent() as Node2D) ## boş kovan (madde 296; pompalıda pompa + kovan 0,2 sn sonra; kukla "weapon_fire"da)
		if NetworkManager.is_multiplayer_active:
			_broadcast_weapon_fire_anim(direction, Vector2.ZERO, 0.0, fire_extra)

	## Uzunkılıç/Tüfek/Topuz gibi silaha özel kalkan delme (weapon_shield_pen_bonus,
	## diğer tüm silahlerde 0 - no-op).
	var shield_pen: float = weapon_shield_pen_bonus

	## Tüftüf: her zaman gerçek hasar (bkz. always_true_damage üstündeki
	## yorum) - Elara'nın geçici hakkının aksine bonus çarpan YOK, sadece
	## kalkan yok sayılıyor.
	if always_true_damage:
		shield_pen = 1.0

	## Elara TEMEL (E) açıkken bu atış kalkanı tamamen yok sayar (gerçek hasar; bonus hasar 2026-09-25'te kaldırıldı,
	## bkz. TRUE_DAMAGE_ATTACK_SPEED_BONUS notu) - diğer tüm karakterlerde bayrak yok (no-op). Elara ULTİ (R) aktifken
	## (bkz. player.gd elara_double_fire_active) her atış sadece %70 hasar verir - "2 kez tetiklenir" kısmı bu
	## fonksiyonun İKİ KEZ çağrılmasıyla dışarıda sağlanıyor (bkz. _on_fire_timer_timeout, _process draw-ready dalı),
	## burada sadece oran düşüyor.
	## (2026-09-28: Elara E artık kalkanı TAMAMEN yok saymıyor - kullanıcı: "Gerçek hasar bonusunu kaldırıyoruz". Evrimi "Delici
	## Oklar" isabet başına ek %15 gerçek hasar ekler - bkz. player.gd evo_weapon_hit.)
	if _player_flag("elara_double_fire_active"):
		final_damage *= ELARA_DOUBLE_FIRE_DAMAGE_MULT

	## Eldiven/Sigara: item_flat_hit_damage (düz +hasar) ve
	## item_damage_mult_bonus (%hasar artışı) - bkz. items.gd. Keskin Uçlar:
	## shield_pen_percent genel kalkan delme.
	final_damage += _player_stat("item_flat_hit_damage") + _item_hit_bonus(target, first_hit)
	final_damage *= 1.0 + _player_stat("item_damage_mult_bonus") + _item_class_mult()
	if is_crit:
		_item_notify_crit(final_damage)
	shield_pen += _player_stat("shield_pen_percent")
	if ench:
		shield_pen += ench.extra_shield_pen() ## ör. Topuz Ağır Darbe II
	shield_pen = cap_shield_pen(shield_pen, always_true_damage)

	if melee:
		if salvo_strike:
			## Salvo: silahın kendi temas kuralı hemen, zincir ucundaki noktada (hayalette gerçek vuruş/alan payı yok).
			_salvo_melee_contact(target, target_pos_at_attack, target.has_method("take_damage"), final_damage, is_crit, shield_pen, direction)
		elif _is_uzunkilic:
			## Hasar bıçak hedefin üstünden geçtiği AN (bkz. SwordSwingMath.contact_delay) - hedef o arada ölürse/kaybolursa
			## savuruş yine son bilinen noktada alanına vurur (bkz. _sword_contact). Hayalet hedefte (Talon salvosu, ışında
			## yaratık yok) gerçek vuruş yok: alan payı da dağıtılmaz.
			get_tree().create_timer(SwordSwingMath.contact_delay(_melee_effect_speed_scale()), false).timeout.connect(
				_sword_contact.bind(target, target_pos_at_attack, target.has_method("take_damage"), final_damage, is_crit, shield_pen, direction))
		elif _is_dagger:
			## Bıçak: hasar parçaları saplamaların temas anlarında (DaggerStabMath.CONTACTS) - eskiden atış anındaydı, ilk sayı
			## ikon hedefe varmadan çıkıyordu. Ara parçalar da saplama aralığıyla (segment_gap) gelir.
			var d_speed: float = _melee_effect_speed_scale()
			get_tree().create_timer(DaggerStabMath.contact_delay(0, d_speed), false).timeout.connect(
				_dagger_contact.bind(target, target_pos_at_attack, target.has_method("take_damage"), final_damage, is_crit, shield_pen,
					DaggerStabMath.segment_gap(d_speed)))
		elif _is_topuz:
			## Topuz: hasar başı yere indiği AN (TopuzSlamMath.CONTACT) - eskiden atış anındaydı, topuz kalkmadan sayı çıkıyordu.
			get_tree().create_timer(TopuzSlamMath.contact_delay(_melee_effect_speed_scale()), false).timeout.connect(
				_topuz_contact.bind(target, target_pos_at_attack, target.has_method("take_damage"), final_damage, is_crit, shield_pen, direction))
		elif _is_pence:
			## Tırpan: 1. parça bıçak hedeften geçtiği AN, 2. parça biçme bitince (TirpanReapMath.CONTACTS / segment_gap) - eskiden ikisi de atış
			## anındaydı, sayılar pençe varmadan çıkıyordu.
			var p_speed: float = _melee_effect_speed_scale()
			get_tree().create_timer(TirpanReapMath.contact_delay(0, p_speed), false).timeout.connect(
				_pence_contact.bind(target, target_pos_at_attack, target.has_method("take_damage"), final_damage, is_crit, shield_pen,
					TirpanReapMath.segment_gap(p_speed), direction))
		elif _is_mizrak:
			## Mızrak: hasar ucun hedeften geçtiği AN (saplama CONTACT; ciritte uçan uç hedefin üstüne gelince), hattaki
			## herkese ışık çizgisi geçtikçe sırayla (bkz. _mizrak_contact).
			var m_speed: float = _melee_effect_speed_scale()
			var m_plan: Dictionary = _mizrak_plan
			var m_delay: float = MizrakThrustMath.throw_contact_delay(m_plan, m_speed) if bool(m_plan.get("throw", false)) \
				else MizrakThrustMath.contact_delay(m_speed)
			get_tree().create_timer(m_delay, false).timeout.connect(
				_mizrak_contact.bind(target, target_pos_at_attack, target.has_method("take_damage"), final_damage, is_crit, shield_pen,
					direction, m_plan, m_speed))
		elif _is_kalkan:
			## Kalkan: hasar çarpmanın bittiği AN (KalkanBashMath.CONTACT), önündeki herkese tam hasar + itme (bkz. _kalkan_contact).
			get_tree().create_timer(KalkanBashMath.contact_delay(_melee_effect_speed_scale()), false).timeout.connect(
				_kalkan_contact.bind(target, target_pos_at_attack, target.has_method("take_damage"), final_damage, is_crit, shield_pen,
					direction, _kalkan_plan))
		else:
			_melee_strike(target, target.global_position, target.has_method("take_damage"), final_damage, is_crit, shield_pen)
		## Efektler artık YUKARIDA (hasar/knockback'ten ÖNCE) spawn edildi -
		## bkz. melee_effect_hold ve _do_melee_swing çağrısı.
		fired.emit(direction)
		## kalkanın sesi (çarpma) temas anında: _kalkan_contact. Salvoda boşa (hayalete) dürtme sessiz - saniyede ~7 dürtme.
		if not _is_kalkan and (not salvo_strike or target.has_method("take_damage")):
			_play_attack_sound()
		if ench:
			ench.after_fire(target, _enchant_extra_shot)
		return

	if hitscan:
		if target.has_method("take_damage"):
			BalanceLogScript.tag_weapon(self)
			target.take_damage(final_damage, is_crit, shield_pen)
			_apply_knockback(target)
			_apply_item_slow_on_hit(target)
			_evo_on_hit(target, final_damage, direction)
			if target.has_method("try_shaman_weapon_burn"):
				_shaman_burn_applied = target.try_shaman_weapon_burn()
		if impact_scene:
			var fx = impact_scene.instantiate()
			get_tree().current_scene.add_child(fx)
			if fx.has_method("setup"):
				var origin_node: Node2D = muzzle if muzzle else (icon_sprite if icon_sprite else self)
				fx.setup(origin_node, target)
			else:
				fx.global_position = target.global_position
			# Broadcast hitscan impact to remote players
			## Relay flood korumasına takılmamak için sınırlanıyor (bkz.
			## NetworkManager.should_throttle) - çok hızlı ateş eden silahlar
			## saniyede onlarca isabet efekti göndermeye çalışabilir.
			if NetworkManager.is_multiplayer_active and not NetworkManager.should_throttle("hitscan_%d" % multiplayer.get_unique_id(), 0.08):
				NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "hitscan_impact", target.global_position, {
					"scene_path": impact_scene.resource_path
				})
		fired.emit(direction)
		_play_attack_sound()
		return

	if not projectile_scene:
		return
	var proj = projectile_scene.instantiate()
	get_tree().current_scene.add_child(proj)
	## Elara Çift Tetik ikinci tetiği: ikonun turkuaz ikizinden çıkar (bkz. _fire_at_delayed echo, elara_fx.gd).
	var spawn_pos: Vector2 = global_position + (ElaraFx.ECHO_OFFSET if _elara_echo_shot else Vector2.ZERO)
	if fire_from_barrel_tip and not _elara_echo_shot:
		spawn_pos = _barrel_tip_global()
		var to_t: Vector2 = target_pos_at_attack - spawn_pos
		if to_t.length() > 12.0:
			direction = to_t.normalized() ## namlu ucundan hedefe (orta hat yönüyle paralel giderse 5 px kaçırırdı)
	proj.global_position = spawn_pos
	proj.direction = direction
	if "face_direction" in proj and proj.face_direction:
		proj.rotation = direction.angle() + ranged_projectile_rotation_offset
	if ranged_projectile_scale_mult != 1.0:
		proj.scale *= ranged_projectile_scale_mult
	## Merminin ölçeğini karakterin ölçeğiyle senkronize et (büyük görünmesini
	## engeller). ÖNEMLİ: burada silahın kendi `scale`'ini (self.scale)
	## KULLANMIYORUZ - doğrudan karakterin (parent) scale'ini okuyoruz.
	## Sebep: Asa tipi silahlerde (_update_hover_follow'daki is_wand dalı)
	## self.scale, SADECE kafanın üstünde süzülen İKONUN küçük görünmesi için
	## karakter scale'inin 0.3 katına düşürülüyor. Eskiden burada self.scale
	## okunduğundan bu kozmetik ikon küçültmesi mermiye de sızıyor, TÜM asa
	## türlerinin (Arkan/Ateş/Buz Asası vb.) mermilerini gereksiz yere %70
	## küçültüyordu - kullanıcı bildirimi: "asaların attığı projectileların
	## boyutu çok küçük ... bazıları normal bazıları küçük" (tabanca/yay gibi
	## asa OLMAYAN menzilli silahler bu küçülmeye tabi olmadığından "normal",
	## asalar ise hep küçük görünüyordu).
	var char_scale: Vector2 = Vector2.ONE
	var owner_char: Node = get_parent()
	if owner_char and owner_char is Node2D:
		char_scale = (owner_char as Node2D).scale
	proj.scale *= char_scale
	proj.damage = final_damage
	proj.is_crit = is_crit
	proj.shield_pen_percent = shield_pen
	_last_shot_damage = final_damage ## saçma salvosu (fire_pellets, madde 448) aynı hasarı/kriti kullanır
	_last_shot_crit = is_crit
	_last_shot_shield_pen = shield_pen
	if "knockback_force" in proj:
		proj.knockback_force = _player_stat("knockback_force")
	## Mermi kendisini fırlatan silahı taşır (projectile.gd _on_body_entered sonundaki kill bildirimi, silahta
	## notify_kill yoksa no-op).
	if "source_weapon" in proj:
		proj.source_weapon = self
	## Kitelama Seti (bkz. items.gd/enemy.gd apply_slow): eskiden sadece
	## melee/hitscan isabetlerinde uygulanıyordu, mermi fırlatan (projectile_
	## scene kullanan) TÜM menzilli silahlerde (Tabanca/Tüfek/Yay/Arbalet/
	## Tüftüf/Fişek/Arkan/Ateş/Buz Asası vb.) hiç tetiklenmiyordu - bkz.
	## kullanıcı bildirimi: "yaratıkları yavaşlatmıyor". Artık knockback_force
	## ile birebir aynı şekilde mermiye taşınıyor (bkz. projectile.gd
	## _on_body_entered).
	if "slow_percent" in proj:
		proj.slow_percent = _player_stat("item_enemy_slow_percent")
	## Tüftüf: mevcut tier'in dart görseli mermiye uygulanır (Bullet adlı
	## Sprite2D varsa) ve zehir bilgisi mermiye taşınır - proje.gd çarpınca
	## hedefe apply_poison() çağırır (bkz. projectile.gd).
	if not tier_dart_textures.is_empty() and proj.has_node("Bullet"):
		var idx: int = clamp(_current_tier - 1, 0, tier_dart_textures.size() - 1)
		proj.get_node("Bullet").texture = tier_dart_textures[idx]
	if poison_tick_damage > 0.0 and "poison_tick_damage" in proj:
		proj.poison_tick_damage = poison_tick_damage
		proj.poison_max_stacks = poison_max_stacks
		proj.poison_duration = poison_duration
	## Tüfek: delici mermi - birincil hedeften sonra pierce_count kadar ek
	## düşmana daha (azalan yüzde hasarla) çarpar (bkz. projectile.gd).
	if pierce_count > 0 and "pierce_count" in proj:
		proj.pierce_count = pierce_count
		proj.pierce_damage_percent = pierce_damage_percent
	## Tabanca: hedefte biriken "yük" (mark) sayısının azami tavanı - bkz.
	## projectile.gd _on_body_entered.
	if mark_max_stacks > 0 and "mark_max_stacks" in proj:
		proj.mark_max_stacks = mark_max_stacks
	## Buz Asası: her isabette hedefe soğuma yükü uygular (bkz. projectile.gd
	## _on_body_entered, enemy.gd apply_chill).
	if chill_stacks_per_hit > 0 and "chill_stacks" in proj:
		proj.chill_stacks = chill_stacks_per_hit
	## Ateş Asası pasifi: her isabette hedefi yakar (bkz. projectile.gd
	## _on_body_entered/_apply_splash_damage, enemy.gd apply_burn).
	if burn_on_hit_tick_damage > 0.0 and "burn_on_hit_tick_damage" in proj:
		proj.burn_on_hit_tick_damage = burn_on_hit_tick_damage
	## Fişek: hedefin ateş anındaki SABİT konumu (aşağıda knockback ile
	## değişebilecek target.global_position değil, en üstte bir kez yakalanan
	## target_pos_at_attack) - mermi her zaman bu noktaya iner (bkz.
	## firework_projectile.gd). Diğer tüm mermilerde bu alan yok, no-op.
	if "target_position" in proj:
		proj.target_position = target_pos_at_attack
		## Namlunun baktığı yöne atıldıysa (ikon hedefe dönmemişken) iniş noktası da o yönde, hedefle AYNI uzaklıkta (madde 549 ek).
		if _shot_follows_icon() and not _last_shot_dir.is_equal_approx((target_pos_at_attack - global_position).normalized()):
			proj.target_position = global_position + _last_shot_dir * (target_pos_at_attack - global_position).length()
	if splash_radius_mult != 1.0 and "splash_radius" in proj:
		proj.splash_radius *= splash_radius_mult
	## Boomerang: tier'e göre büyüyen gidiş/dönüş hız çarpanı + havada tek
	## mermi kısıtlaması (bkz. player.gd _apply_boomerang_tier,
	## boomerang_projectile.gd).
	if projectile_speed_mult != 1.0 and "speed" in proj:
		proj.speed *= projectile_speed_mult
	if single_active_projectile:
		## Kullanıcı isteği (2026-09-24 denge turu: "boomerangın hızını azaltıp saldırı hızına bağlı olarak hızlı
		## gidip dönmesini sağla") - bumerang havada tek mermiyle sınırlı olduğu için saldırı hızı kartları ona HİÇ
		## yaramıyordu (uçuş süresi ~1.4sn'ye kilitliydi). Artık taban hız x0.8, üstüne saldırı hızı oranı (taban atış
		## aralığı / şu anki etkin aralık - kartlar, eşyalar, Elara Gerçek Hasar vb. dahil) kadar hızlanır. Uzak
		## oyunculara giden hız aşağıdaki proj_speed okumasıyla bu son değerden alınır.
		if "speed" in proj:
			## Genel silah yavaşlatması (WEAPON_ATTACK_SPEED_MULT) mermi HIZINA yansımasın: oran eski (yavaşlatmasız) tabana göre.
			var attack_speed_ratio: float = _base_fire_rate / maxf(0.01, _effective_fire_wait()) / GameManager.WEAPON_ATTACK_SPEED_MULT if _base_fire_rate > 0.0 else 1.0
			proj.speed *= BOOMERANG_BASE_SPEED_MULT * maxf(1.0, attack_speed_ratio)
		_projectiles_in_flight += 1
		if "return_callback_target" in proj:
			proj.return_callback_target = self
		if "player_node" in proj:
			proj.player_node = get_parent()
		if "return_anchor" in proj:
			proj.return_anchor = self ## çakram karakterin ortasına değil bu silahın yuvasına döner (boomerang_projectile.gd)
		## Boomerang: kafanın üstünde süzülen ikon, mermi havadayken (dönene
		## kadar) gizlenir - "fırlatılan bumerang" ile "kafadaki bumerang"
		## AYNI ANDA görünüp iki ayrı bumerang varmış gibi durmasın diye (bkz.
		## kullanıcı bildirimi: "fırlatılan, kafadaki bumeranglardan olmalı,
		## ayrı bir projectile değil"). Yay'ın held_arrow'u gizleme deseniyle
		## birebir aynı mantık.
		if icon_sprite:
			## Kritik fırlatmada ikon önce savrulur (bkz. WeaponCritAnim "throw"), SONRA gizlenir.
			if is_crit and WeaponCritAnim.kind_of(_crit_key()) == "throw":
				get_tree().create_timer(WeaponCritAnim.THROW_DURATION, false).timeout.connect(_hide_icon_if_still_flying)
			else:
				icon_sprite.visible = false
				_broadcast_weapon_icon_visibility(false)
	## Fişek: kafanın üstündeki ikon, ateşlenen fişek(ler) havadayken (henüz
	## inip patlamadan) gizlenir - kullanıcı isteği: "fırlatıldığı esnada
	## karakterin üstünden de yok olmalı tekrar spawnlanana kadar". Fişek
	## single_active_projectile OLMADIĞI (üst üste birden fazla fişek havada
	## olabilir) için boomerang'daki gibi tek bir bool yerine bir SAYAÇ
	## kullanılıyor - havadaki fişek sayısı sıfıra inince (hepsi patlayınca)
	## ikon tekrar görünür olur (bkz. _on_ranged_projectile_landed).
	if hide_icon_while_projectile_flying:
		_flying_projectile_count += 1
		if icon_sprite:
			## Kritik fırlatmada ikon önce savrulur (bkz. WeaponCritAnim "throw"), SONRA gizlenir.
			if is_crit and WeaponCritAnim.kind_of(_crit_key()) == "throw":
				get_tree().create_timer(WeaponCritAnim.THROW_DURATION, false).timeout.connect(_hide_icon_if_still_flying)
			else:
				icon_sprite.visible = false
				_broadcast_weapon_icon_visibility(false)
		if "return_callback_target" in proj:
			proj.return_callback_target = self
	## Efsun: mermiye delme/hız/işaret yazılır; görünüm (renk/iz/ölçek) kasterde uygulanır VE aşağıda uzak kopyaya gider.
	var look: Dictionary = {}
	if ench:
		ench.configure_projectile(proj, target, _enchant_extra_shot)
		look = ench.projectile_look(proj)
		if not look.is_empty():
			EnchantFx.apply_projectile_look(proj, look)
	## Elara E kehribar iz / R ikinci tetiği turkuaz ikiz mermi (madde 178): kasterde burada, uzak kopyada aynı anahtarla
	## EnchantFx.apply_projectile_look -> ElaraFx.style_projectile.
	var elara_mode: int = ElaraFx.projectile_mode(self, _elara_echo_shot)
	if elara_mode > 0:
		look = look.duplicate() ## efsunun döndürdüğü sözlük paylaşılıyor olabilir - anahtar sonraki atışlara sızmasın
		look["elara"] = elara_mode
		ElaraFx.style_projectile(proj, elara_mode)
	## Büyücü pasifi (madde 188): güçlendirilmiş atışın mermisi namlu parlaması + mor iz + isabette mor patlama - uzak kopyada aynı anahtarla
	## EnchantFx.apply_projectile_look -> BuyucuFx.style_surge_projectile. Efsun ek atışları güçlendirmeyi paylaşmaz (_take_surge_mult).
	if _surge_shot and not _enchant_extra_shot:
		look = look.duplicate()
		look["surge"] = true
		BuyucuFxScript.style_surge_projectile(proj)
	## Kritik bumerang havada daha hızlı döner (kullanıcı seçimi 2026-09-29) - kasterde burada, uzak kopyada "look" ile.
	if is_crit and "spin_speed_deg" in proj:
		proj.spin_speed_deg *= CRIT_SPIN_MULT
		look["spin_mult"] = CRIT_SPIN_MULT
	## Multiplayer: broadcast projectile so other players see it.
	if NetworkManager.is_multiplayer_active:
		var scene_path: String = projectile_scene.resource_path
		var proj_speed: float = proj.get("speed") if "speed" in proj else 0.0
		var proj_scale: Vector2 = proj.scale
		var target_pt: Vector2 = proj.get("target_position") if "target_position" in proj else Vector2.ZERO
		NetworkManager.broadcast_projectile.rpc(scene_path, spawn_pos, direction, proj_speed, proj_scale, target_pt, multiplayer.get_unique_id(), _net_look(look))
	fired.emit(direction)
	_play_attack_sound()
	## Efsun ek atışı yayın çekiliş döngüsünü baştan başlatmaz (asıl atışın döngüsü zaten başladı).
	if draw_before_fire and not _enchant_extra_shot:
		_start_draw_cycle()
	if ench:
		ench.after_fire(target, _enchant_extra_shot)


## Silahın bu karaktere özel savuruş efekti sahnesi ("" = prosedürel pençe).
var melee_slash_fx_scene: String = ""
## Efektin karakter merkezinden ne kadar dışa kaydırılacağı (karaktere özel;
## bkz. Characters.DEFS "slash_fx_offset"). 0 = tam merkezde, sadece
## saldırı yönüne döner (ör. hilal efekti).
var melee_slash_fx_offset: float = 95.0
## Efekt VE savuruş ikonu (bıçak) ikisi de hedefin bu kadar üzerine
## (ekrana göre sabit, yukarı) kaydırılır - ikisi de AYNI sabitten okuduğu
## için birbirinden kopup uzaklaşmazlar (bkz. _spawn_slash_fx ve
## _do_melee_swing). "Efektle bıçak aynı yerde olmalı" + "üstlerine doğru
## gitsin" isteklerinin ikisini birden karşılamak için eklendi.
## ÖNEMLİ: bu değer melee_range'den (110) BÜYÜK olmamalı - yoksa hedefe doğru
## olan yer değiştirme (max ~menzil kadar) bu sabit tarafından ezilir ve nokta
## hedeften kopup oyuncunun tepesine doğru kayar (120 denendi, tam da bu
## hataya yol açtı - "yaratıkların üstünde değil karakterin üstünde rastgele
## bir konumda" diye bildirildi). Artık menzilin çok altında, ılımlı bir
## değer: yaratığın üst gövdesine/başına doğru iner ama ondan kopmaz.
# Kullanıcı isteği: Saldırı efekti ve silah hamlesi yaratığın üstünde (yukarı kaymış) değil,
# tam olarak yaratığın bulunduğu konumda tetiklenir (above_offset = 0.0).
var melee_slash_fx_above_offset: float = 0.0
## Efektin sprite'ı saldırı yönüyle tam simetrik çizilmemiş olabilir (ör.
## hilal biraz bir yana açık duruyor) - bu, saldırı yönüne eklenen sabit bir
## düzeltme açısı (radyan), merkezi/konumu etkilemez, sadece görsel yönü ince
## ayarlar (bkz. Characters.DEFS "slash_fx_rotation_offset").
var melee_slash_fx_rotation_offset: float = 0.0
## true ise efekt saldırı yönüne göre hiç dönmez - rotasyonu her zaman
## melee_slash_fx_rotation_offset'te sabit kalır, sadece KONUMU (hangi
## tarafta belireceği) saldırı yönüne göre değişir. Yere vuran bir darbe/
## patlama gibi, her zaman aynı açıda "yere çakılmış" görünmesi gereken
## efektler için (ör. Şovalye Adam'ın gürz darbesi - bkz. Characters.DEFS
## "slash_fx_fixed_rotation").
var melee_slash_fx_fixed_rotation: bool = false
## true ise (sabit rotasyonla birlikte kullanılır) efekt döndürülmez, bunun
## yerine saldırı yönüne göre yatay/dikey AYNALANIR (flip_h/flip_v) - ör.
## Şovalye Adam'ın yere vuran darbesi hep aynı açıda kalır ama sola/sağa,
## yukarı/aşağı saldırınca aynalanarak yön hissi verir (bkz. Characters.DEFS
## "slash_fx_mirror").
var melee_slash_fx_mirror: bool = false

## Dagger (Characters.MAIN_WEAPON) HİÇ dokunulmadı: 0.0 = eski davranış,
## ikon/efekt hedefin O ANKİ gerçek mesafesine göre lunge yapar (bkz.
## _fire_at, _do_melee_swing) - bu da hedef zaten çok yakınken (sık rastlanan
## durum) neredeyse hiç lunge olmamasına yol açıyordu ("hedefe fazla
## yaklaşmıyorlar" - bkz. kullanıcı bildirimi). >0.0 (Pençe/Topuz/Uzunkılıç'ta
## ~0.85) ise lunge mesafesi artık gerçek hedef mesafesinden BAĞIMSIZ, doğrudan
## attack_range'in bu oranı kadar sabit bir mesafeye gider - "menziline bağlı
## olarak karakterden uzaklaşıp" isteğini karşılar, her saldırıda tutarlı,
## belirgin bir atılım hissi verir. Hasar/AOE hesaplaması bu görsel konumdan
## TAMAMEN bağımsız (gerçek target node'una göre çalışır), o yüzden bu sadece
## kozmetik bir değişiklik, oynanışı etkilemez.
var melee_lunge_range_ratio: float = 0.0


## Yakın dövüş vuruşunun hasar kısmı (ana hedef + çevresine alan payı). Eskiden _fire_at'in içindeydi; Uzunkılıç hasarı
## savuruşun temas anında (gecikmeli) verdiği için ayrıldı - diğer yakın dövüş silahları hâlâ _fire_at'ten ANINDA çağırır.
## target null olabilir (kılıç savrulurken hedef öldü): o zaman sadece center çevresine alan payı. real_hit false = hayalet
## hedef, alan payı yok.
## seg_gap: hasar parçaları arası süre (< 0 = melee_hit_segment_delay; bıçak saplama aralığını verir).
func _melee_strike(target: Node2D, center: Vector2, real_hit: bool, final_damage: float, is_crit: bool, shield_pen: float, seg_gap: float = -1.0) -> void:
	if not is_inside_tree():
		return
	var ench: Node = enchant_behavior if is_instance_valid(enchant_behavior) else null
	var _shaman_burn_applied: bool = false
	if target != null and target.has_method("take_damage"):
		## Bölünmüş vuruş (Assasin Çocuk): tek seferde tam hasar yerine,
		## eşit parçalara bölünüp art arda uygulanır - "-30" yerine
		## sırayla "-10","-10","-10" gibi. Geri tepme tek seferde,
		## saldırının başında uygulanır (vuruş anındaki fiziksel itiş).
		_apply_knockback(target)
		_deal_melee_damage(target, final_damage, is_crit, shield_pen, seg_gap)
		_apply_item_slow_on_hit(target)
		_evo_on_hit(target, final_damage, (target.global_position - global_position).normalized())
		## Hançer: birincil hedefte kanama yükü bırakır (bkz. enemy.gd
		## apply_bleed) - diğer tüm silahlerde bleed_max_stacks=0, no-op.
		if bleed_max_stacks > 0 and target.has_method("apply_bleed"):
			target.apply_bleed(bleed_tick_damage_per_stack, bleed_stacks_per_hit, bleed_max_stacks)
		## Pençe: SADECE bu silahın kendi vuruşundan can çalar - diğer tüm
		## silahlerde lifesteal_percent=0, no-op (bkz. _apply_weapon_lifesteal).
		if lifesteal_percent > 0.0:
			_apply_weapon_lifesteal(final_damage)
		if target.has_method("try_shaman_weapon_burn"):
			_shaman_burn_applied = target.try_shaman_weapon_burn()
		if ench:
			ench.on_hit(target, final_damage, true, null)
	## Hafif alan hasarı: hedefin çevresindeki diğer düşmanlar da
	## savuruştan pay alır (tam hasarın melee_aoe_damage_percent'i).
	## DÜZELTME (kullanıcı bildirimi: "yaratıklara tam saldırırken anlık
	## fps düşürüyor") - HER yakın dövüş vuruşunda TÜM "enemies" grubunu
	## (158'e kadar) tarayıp mesafe hesaplıyordu; artık Enemy.
	## get_enemies_near ile (bkz. enemy.gd - ayrışma ızgarasının genel
	## amaçlı sürümü) SADECE gerçekten menzildeki yaratıklar geliyor.
	## Hayalet hedefe (Talon Salvosu, ışında yaratık yok) savurulmuşsa gerçek bir vuruş yok: etrafına
	## alan payı da dağıtılmaz (aksi halde boşa atan silah alan hasarı veriyordu).
	var aoe_victims: Array = Enemy.get_enemies_near(get_tree(), center, melee_aoe_radius * aoe_radius_multiplier * _enchant_aoe_mult()) if real_hit else []
	for e in aoe_victims:
		if e == target:
			continue
		if e.has_method("take_damage"):
			## DÜZELTME (kullanıcı isteği 2026-09-24: "alan hasarı veren silahların efektifliğinin %33 olmasını
			## istemiyorum") - eskiden burada ayrıca ×0.33 (GameManager.AOE_DAMAGE_EFFECTIVENESS) vardı; asıl istek
			## sadece alan hasarında CAN EMMENİN %33 olmasıydı (LIFESTEAL_EFFECTIVENESS, dokunulmadı). Sıçrama artık
			## silahın kendi melee_aoe_damage_percent payını (varsayılan %50) aynen verir.
			BalanceLogScript.tag_weapon(self)
			e.take_damage(final_damage * melee_aoe_damage_percent, false, shield_pen, true)
			_apply_knockback(e)
			_apply_item_slow_on_hit(e)
			## Hançer: kullanıcı isteği - kanama sadece isabet ettiği İLK
			## yaratığa değil, savuruşun değdiği TÜM yaratıklara
			## uygulanmalı (bkz. yukarıdaki birincil hedef bleed'i, diğer
			## tüm silahlerde bleed_max_stacks=0, no-op).
			if bleed_max_stacks > 0 and e.has_method("apply_bleed"):
				e.apply_bleed(bleed_tick_damage_per_stack, bleed_stacks_per_hit, bleed_max_stacks)
			## Şaman pasifi: kullanıcı isteği - alan hasarlı bir savuruş
			## değdiği TÜM düşmanları değil, bu saldırı başına SADECE 1
			## düşmanı yakabilir (bkz. _shaman_burn_applied üstündeki not).
			if not _shaman_burn_applied and e.has_method("try_shaman_weapon_burn"):
				_shaman_burn_applied = e.try_shaman_weapon_burn()
			if ench:
				ench.on_hit(e, final_damage * melee_aoe_damage_percent, false, null)


## ---------------------------------------------------------------- Uzunkılıç savuruşu (2026-09-26)
## Her savuruşta yay yönü değişir (sağdan sola / soldan sağa) - art arda vuruşlar tekdüze durmasın.
var _sword_side: float = 1.0


## Görsel boyut çarpanı: savuruş efektiyle (_spawn_slash_fx) aynı kurallar - menzil kartlarıyla büyür, Talon Devleşme
## (aoe_radius_multiplier) ve efsun alan çarpanıyla (ör. Ateş Kılıcı x2) gerçek vuruş alanıyla birlikte büyür.
func _sword_size_mult() -> float:
	var grow_ratio: float = attack_range / _base_attack_range if _base_attack_range > 0.0 else 1.0
	return grow_ratio * aoe_radius_multiplier * _enchant_aoe_mult()


func _start_sword_swing(direction: Vector2, target_pos: Vector2, is_crit: bool = false) -> void:
	if not icon_sprite or not is_inside_tree():
		return
	var size: float = _sword_size_mult()
	var owner_node: Node = get_parent()
	var owner_scale: float = (owner_node as Node2D).scale.x if owner_node is Node2D else 1.0
	var speed: float = _melee_effect_speed_scale()
	var hold: float = _melee_chain_hold(speed) ## madde 347: sonraki savuruş gelene kadar dönmez
	if _melee_swing_tween and _melee_swing_tween.is_valid():
		_melee_swing_tween.kill()
	if is_crit:
		## Kritik: yay yerine düz saplama - uç aynı contact_delay anında hedefe girer (hasar zamanlaması değişmez).
		var stab: Dictionary = SwordSwingMath.make_stab_plan(direction, target_pos, size, owner_scale)
		_melee_swing_tween = SwordSwingMath.play_stab(self, icon_sprite, stab, deg_to_rad(sprite_forward_angle_deg), Vector2.ZERO,
			deg_to_rad(melee_icon_rest_rotation_deg), speed, hold)
	else:
		_sword_side = -_sword_side
		var plan: Dictionary = SwordSwingMath.make_plan(direction, target_pos, _sword_side, size, owner_scale)
		_melee_swing_tween = SwordSwingMath.play(self, icon_sprite, plan, deg_to_rad(sprite_forward_angle_deg), Vector2.ZERO,
			deg_to_rad(melee_icon_rest_rotation_deg), speed, get_tree().current_scene, hold)
	if NetworkManager.is_multiplayer_active:
		## Uzak kukla aynı planı KENDİ ölçeğiyle kurar (bkz. remote_player.gd _animate_weapon_fire_full) - yay yönü, boyut,
		## hız ve bekleme bu savuruşa özel olduğu için gönderilir.
		var sword_extra: Dictionary = {"sword_side": _sword_side, "sword_size": size, "sword_speed": speed, "chain_hold": hold}
		if is_crit:
			sword_extra["crit"] = true
		_broadcast_weapon_fire_anim(direction, target_pos, 0.0, sword_extra)


## Bıçak hedefin üstünden geçtiği an (bkz. _fire_at'teki zamanlayıcı). target_v tipsiz: zamanlayıcı beklerken hedef
## serbest bırakılmış olabilir (serbest bir referans tipli parametreye gelirse hata verir).
func _sword_contact(target_v: Variant, center: Vector2, real_hit: bool, final_damage: float, is_crit: bool, shield_pen: float, direction: Vector2) -> void:
	if not is_inside_tree():
		return
	var owner_node: Node = get_parent()
	if owner_node and (owner_node.get("is_dead") == true or owner_node.get("is_downed") == true or owner_node.get("is_in_merchant_zone") == true):
		return
	var target: Node2D = null
	if is_instance_valid(target_v) and target_v is Node2D and (target_v as Node2D).get("is_dead") != true:
		target = target_v as Node2D
		center = target.global_position
	if real_hit:
		_spawn_melee_hit_fx(direction, center, _melee_effect_speed_scale())
	var ench: Node = enchant_behavior if is_instance_valid(enchant_behavior) else null
	if ench:
		ench.on_revolution(center) ## efsunların "her N savuruşta" sayacı (eski dönen kılıçta çeyrek tur)
	_melee_strike(target, center, real_hit, final_damage, is_crit, shield_pen)


## ---------------------------------------------------------------- Bıçak saplaması (madde 231)
## Görsel boyut: savuruş efektinin eski kuralıyla aynı (menzil kartları, Talon Devleşme alan çarpanı, F9 ölçek ayarı) -
## plan noktaları ve pişmiş efekt birlikte büyür.
func _dagger_size_mult() -> float:
	var grow_ratio: float = attack_range / _base_attack_range if _base_attack_range > 0.0 else 1.0
	return grow_ratio * melee_slash_fx_scale_mult * aoe_radius_multiplier


func _start_dagger_stab(direction: Vector2, target_pos: Vector2, is_crit: bool = false) -> void:
	if not icon_sprite or not is_inside_tree():
		return
	var size: float = _dagger_size_mult()
	var owner_node: Node = get_parent()
	var owner_scale: float = (owner_node as Node2D).scale.x if owner_node is Node2D else 1.0
	var speed: float = _melee_effect_speed_scale()
	if _melee_swing_tween and _melee_swing_tween.is_valid():
		_melee_swing_tween.kill()
	var plan: Dictionary = DaggerStabMath.make_plan(direction, target_pos, size, owner_scale)
	var hold: float = _melee_chain_hold(speed) ## madde 347: sonraki vuruş gelene kadar dönmez
	_melee_swing_tween = DaggerStabMath.play(self, icon_sprite, plan, deg_to_rad(sprite_forward_angle_deg), Vector2.ZERO,
		deg_to_rad(melee_icon_rest_rotation_deg), _icon_base_scale, speed, is_crit, get_tree().current_scene, hold)
	if NetworkManager.is_multiplayer_active:
		## Uzak kukla aynı planı KENDİ ölçeğiyle kurar (bkz. remote_player.gd _animate_weapon_fire_full) ve efekti de
		## kendisi çıkarır - boyut, hız ve bekleme bu vuruşa özel olduğu için gönderilir.
		var d_extra: Dictionary = {"dagger_size": size, "dagger_speed": speed, "chain_hold": hold}
		if is_crit:
			d_extra["crit"] = true
		_broadcast_weapon_fire_anim(direction, target_pos, 0.0, d_extra)


## İlk saplamanın temas anı (bkz. _fire_at'teki zamanlayıcı); kalan parçalar seg_gap arayla. target_v tipsiz: zamanlayıcı
## beklerken hedef serbest bırakılmış olabilir. Hedef öldüyse/kaybolduysa son bilinen noktaya alan payı (kılıçla aynı kural).
func _dagger_contact(target_v: Variant, center: Vector2, real_hit: bool, final_damage: float, is_crit: bool, shield_pen: float, seg_gap: float) -> void:
	if not is_inside_tree():
		return
	var owner_node: Node = get_parent()
	if owner_node and (owner_node.get("is_dead") == true or owner_node.get("is_downed") == true or owner_node.get("is_in_merchant_zone") == true):
		return
	var target: Node2D = null
	if is_instance_valid(target_v) and target_v is Node2D and (target_v as Node2D).get("is_dead") != true:
		target = target_v as Node2D
		center = target.global_position
	_melee_strike(target, center, real_hit, final_damage, is_crit, shield_pen, seg_gap)


## ---------------------------------------------------------------- Topuz "Yer Sarsıntısı" (madde 235)
## Görsel boyut = alan hasarı çarpanları (Talon Devleşme alan çarpanı, efsun alan çarpanı) x F9 ölçek ayarı: toz dalgası
## k = 1'de alan sınırına (95 px) gider, alan büyüdükçe birlikte büyür. Menzil büyümesi dahil DEĞİL (alanı büyütmüyor).
func _topuz_size_mult() -> float:
	return melee_slash_fx_scale_mult * aoe_radius_multiplier * _enchant_aoe_mult()


func _start_topuz_slam(direction: Vector2, target_pos: Vector2, is_crit: bool = false) -> void:
	if not icon_sprite or not is_inside_tree():
		return
	var size: float = _topuz_size_mult()
	var owner_node: Node = get_parent()
	var owner_scale: float = (owner_node as Node2D).scale.x if owner_node is Node2D else 1.0
	var speed: float = _melee_effect_speed_scale()
	if _melee_swing_tween and _melee_swing_tween.is_valid():
		_melee_swing_tween.kill()
	var plan: Dictionary = TopuzSlamMath.make_plan(direction, target_pos, size, owner_scale)
	var hold: float = _melee_chain_hold(speed) ## madde 347: sonraki vuruş gelene kadar dönmez
	_melee_swing_tween = TopuzSlamMath.play(self, icon_sprite, plan, deg_to_rad(sprite_forward_angle_deg), Vector2.ZERO,
		deg_to_rad(melee_icon_rest_rotation_deg), _icon_base_scale, speed, is_crit, get_tree().current_scene, hold)
	if NetworkManager.is_multiplayer_active:
		## Uzak kukla aynı planı KENDİ ölçeğiyle kurar (bkz. remote_player.gd _animate_weapon_fire_full) ve efektleri de
		## kendisi çıkarır - boyut, hız ve bekleme bu vuruşa özel olduğu için gönderilir.
		var t_extra: Dictionary = {"topuz_size": size, "topuz_speed": speed, "chain_hold": hold}
		if is_crit:
			t_extra["crit"] = true
		_broadcast_weapon_fire_anim(direction, target_pos, 0.0, t_extra)


## Başın yere indiği an (bkz. _fire_at'teki zamanlayıcı). target_v tipsiz: zamanlayıcı beklerken hedef serbest bırakılmış
## olabilir. Hedef öldüyse/kaybolduysa son bilinen noktaya alan payı (kılıçla aynı kural). Kan isabeti de temasta.
func _topuz_contact(target_v: Variant, center: Vector2, real_hit: bool, final_damage: float, is_crit: bool, shield_pen: float, direction: Vector2) -> void:
	if not is_inside_tree():
		return
	var owner_node: Node = get_parent()
	if owner_node and (owner_node.get("is_dead") == true or owner_node.get("is_downed") == true or owner_node.get("is_in_merchant_zone") == true):
		return
	var target: Node2D = null
	if is_instance_valid(target_v) and target_v is Node2D and (target_v as Node2D).get("is_dead") != true:
		target = target_v as Node2D
		center = target.global_position
	if real_hit and target != null:
		_spawn_melee_hit_fx(direction, center, _melee_effect_speed_scale())
	_melee_strike(target, center, real_hit, final_damage, is_crit, shield_pen)


## ---------------------------------------------------------------- Tırpan "Kara Hasat" (madde 512; eski Pençe, anahtar "pence")
## Görsel boyut: eski savuruş efektinin kuralı (bıçakla aynı - menzil kartları, Talon Devleşme alan çarpanı, F9 ölçek ayarı);
## plan noktaları, pişmiş efektler ve vuruş boyunca tırpanın kendisi birlikte büyür.
func _pence_size_mult() -> float:
	return _dagger_size_mult()


func _start_tirpan_reap(direction: Vector2, target_pos: Vector2, is_crit: bool = false) -> void:
	if not icon_sprite or not is_inside_tree():
		return
	var size: float = _pence_size_mult()
	var owner_node: Node = get_parent()
	var owner_scale: float = (owner_node as Node2D).scale.x if owner_node is Node2D else 1.0
	var speed: float = _melee_effect_speed_scale()
	if _melee_swing_tween and _melee_swing_tween.is_valid():
		_melee_swing_tween.kill()
	var plan: Dictionary = TirpanReapMath.make_plan(direction, target_pos, size, owner_scale)
	var hold: float = _melee_chain_hold(speed) ## madde 347: sonraki vuruş gelene kadar dönmez
	_melee_swing_tween = TirpanReapMath.play(self, icon_sprite, plan, deg_to_rad(sprite_forward_angle_deg), Vector2.ZERO,
		deg_to_rad(melee_icon_rest_rotation_deg), _icon_base_scale, speed, is_crit, get_tree().current_scene, hold)
	_icon_flipped = float(plan["side"]) < 0.0 ## play sola saldırıda ikonu aynalar (bıçak önde) - nişan kuralı bunu bilsin
	if NetworkManager.is_multiplayer_active:
		## Uzak kukla aynı planı KENDİ ölçeğiyle kurar (bkz. remote_player.gd _animate_weapon_fire_full) ve efektleri de
		## kendisi çıkarır - boyut, hız ve bekleme bu vuruşa özel olduğu için gönderilir (anahtar adları eski Pençe'den).
		var p_extra: Dictionary = {"pence_size": size, "pence_speed": speed, "chain_hold": hold}
		if is_crit:
			p_extra["crit"] = true
		_broadcast_weapon_fire_anim(direction, target_pos, 0.0, p_extra)


## Bıçağın hedeften geçtiği an (bkz. _fire_at'teki zamanlayıcı); 2. parça seg_gap sonra (biçme sonu). target_v tipsiz: zamanlayıcı beklerken hedef
## serbest bırakılmış olabilir. Hedef öldüyse/kaybolduysa son bilinen noktaya alan payı (kılıçla aynı kural). Kan isabeti de temasta.
func _pence_contact(target_v: Variant, center: Vector2, real_hit: bool, final_damage: float, is_crit: bool, shield_pen: float, seg_gap: float, direction: Vector2) -> void:
	if not is_inside_tree():
		return
	var owner_node: Node = get_parent()
	if owner_node and (owner_node.get("is_dead") == true or owner_node.get("is_downed") == true or owner_node.get("is_in_merchant_zone") == true):
		return
	var target: Node2D = null
	if is_instance_valid(target_v) and target_v is Node2D and (target_v as Node2D).get("is_dead") != true:
		target = target_v as Node2D
		center = target.global_position
	if real_hit and target != null:
		_spawn_melee_hit_fx(direction, center, _melee_effect_speed_scale())
		_play_hit_sound() ## tırpan isabet sesi: saldırı başına bir kez (2. parça yırtma aynı sesin içinde)
	_melee_strike(target, center, real_hit, final_damage, is_crit, shield_pen, seg_gap)


## ---------------------------------------------------------------- Mızrak "Işık Hattı" + cirit (madde 305)
## Son saldırının planı (görsel + hasar zamanı aynı plandan: _fire_at'teki zamanlayıcı bunu bağlar).
var _mizrak_plan: Dictionary = {}


## Görsel boyut + hat boyu: bıçakla aynı kural (menzil kartları, Talon Devleşme alan çarpanı, F9 ölçek ayarı).
func _mizrak_size_mult() -> float:
	return _dagger_size_mult()


## Cirit (silah özelliği): bu saldırı fırlatma mı? Efsun sayacı _fire_at başında (on_fire) arttı. {} = normal saplama.
func _mizrak_throw_params() -> Dictionary:
	var ench: Node = enchant_behavior if is_instance_valid(enchant_behavior) else null
	if ench == null or not ench.has_method("wants_throw") or not bool(ench.wants_throw()):
		return {}
	var p: Dictionary = ench.throw_params()
	var owner_node: Node2D = get_parent() as Node2D
	p["from"] = owner_node.global_position if owner_node else global_position
	return p


func _start_mizrak_thrust(direction: Vector2, target_pos: Vector2, is_crit: bool = false) -> void:
	var size: float = _mizrak_size_mult()
	var owner_node: Node = get_parent()
	var owner_scale: float = (owner_node as Node2D).scale.x if owner_node is Node2D else 1.0
	var speed: float = _melee_effect_speed_scale()
	## Hat KARAKTERDEN hedefe (silahın kafa üstündeki duruş noktasından değil): yakın hedefte duruş noktası hattı ~35 derece
	## eğiyordu ve oyuncunun hizasında arkada sıralanan yaratıkları ıskalıyordu (gerçek çizici yakalaması, madde 305).
	if owner_node is Node2D and (target_pos - (owner_node as Node2D).global_position).length() > 4.0:
		direction = (target_pos - (owner_node as Node2D).global_position).normalized()
	var plan: Dictionary = MizrakThrustMath.make_plan(direction, target_pos, size, owner_scale, _mizrak_throw_params())
	_mizrak_plan = plan
	if not icon_sprite or not is_inside_tree():
		return
	if _melee_swing_tween and _melee_swing_tween.is_valid():
		_melee_swing_tween.kill()
	var on_release: Callable = _mizrak_release.bind(plan) if bool(plan["throw"]) else Callable()
	var hold: float = _melee_chain_hold(speed) ## madde 347: sonraki saplama gelene kadar dönmez (ciritte kullanılmaz)
	_melee_swing_tween = MizrakThrustMath.play(self, icon_sprite, plan, deg_to_rad(sprite_forward_angle_deg), Vector2.ZERO,
		deg_to_rad(melee_icon_rest_rotation_deg), _icon_base_scale, speed, is_crit, get_tree().current_scene, on_release, hold)
	if NetworkManager.is_multiplayer_active:
		## Uzak kukla aynı planı KENDİ ölçeğiyle kurar (bkz. remote_player.gd _animate_weapon_fire_full) ve efektleri de
		## kendisi çıkarır - boyut, hız, bekleme ve ciritin uçuş boyu/hızı bu vuruşa özel olduğu için gönderilir.
		var m_extra: Dictionary = {"mizrak_size": size, "mizrak_speed": speed, "chain_hold": hold}
		if bool(plan["throw"]):
			m_extra["mizrak_travel"] = float(plan["travel"])
			m_extra["mizrak_fly"] = float(plan["fly_speed"])
		if is_crit:
			m_extra["crit"] = true
		_broadcast_weapon_fire_anim(plan["dir"], target_pos, 0.0, m_extra) ## kukla planı bu yönle kurar (karakterden hedefe)


## Ciritin bırakıldığı an (MizrakThrustMath.play tween'i çağırır): hasar simülasyonu özellikte (cirit.gd), yıldızlar uçuş hattında.
func _mizrak_release(plan: Dictionary) -> void:
	if not is_inside_tree():
		return
	var ench: Node = enchant_behavior if is_instance_valid(enchant_behavior) else null
	if ench and ench.has_method("release_cirit"):
		ench.release_cirit(MizrakThrustMath.release_point(plan), plan["dir"], float(plan["travel"]), float(plan["fly_speed"]), float(plan["k"]))
	MizrakThrustMath.schedule_hit_stars(self, plan, MizrakThrustMath.throw_victims(get_tree(), plan), 0.0, get_tree().current_scene, 1.0)


## Ucun hedeften geçtiği an (bkz. _fire_at'teki zamanlayıcı). Hattaki herkes (hedef + arkasındakiler) TAM hasar alır, ışık çizgisi
## (ciritte uçan uç) geçtikçe sırayla. target_v tipsiz: zamanlayıcı beklerken hedef serbest bırakılmış olabilir. Hayalet hedefte
## (Talon salvosu) gerçek vuruş yok: hat da vurmaz.
func _mizrak_contact(target_v: Variant, center: Vector2, real_hit: bool, final_damage: float, is_crit: bool, shield_pen: float,
		direction: Vector2, plan: Dictionary, speed: float, show_fx: bool = true) -> void:
	if not is_inside_tree() or not real_hit:
		return
	var owner_node: Node = get_parent()
	if owner_node and (owner_node.get("is_dead") == true or owner_node.get("is_downed") == true or owner_node.get("is_in_merchant_zone") == true):
		return
	var target: Node2D = null
	if is_instance_valid(target_v) and target_v is Node2D and (target_v as Node2D).get("is_dead") != true:
		target = target_v as Node2D
	if plan.is_empty():
		var o_scale: float = (owner_node as Node2D).scale.x if owner_node is Node2D else 1.0
		plan = MizrakThrustMath.make_plan(direction, center, _mizrak_size_mult(), o_scale)
	var is_throw: bool = bool(plan.get("throw", false))
	var victims: Array = MizrakThrustMath.line_victims(get_tree(), plan, target)
	if not victims.is_empty():
		_play_hit_sound() ## mızrak isabet sesi: saplama başına bir kez (hattaki kaç yaratık olursa olsun)
	for v in victims:
		var delay: float = 0.0
		if v != target:
			if is_throw:
				delay = maxf(0.0, MizrakThrustMath.local_x(plan, (v as Node2D).global_position)) * float(plan["k"]) / float(plan["fly_speed"])
			else:
				delay = MizrakThrustMath.pass_delay(plan, (v as Node2D).global_position) / maxf(0.01, speed)
		if delay <= 0.001:
			_mizrak_hit_one(v, final_damage, is_crit, shield_pen, v == target, direction)
		else:
			get_tree().create_timer(delay, false).timeout.connect(_mizrak_hit_one.bind(v, final_damage, is_crit, shield_pen, false, direction))
	if not is_throw and show_fx: ## salvoda (show_fx false) kuklada karşılığı yok - ortak kesik efekti çıkar
		MizrakThrustMath.schedule_hit_stars(self, plan, victims, 0.0, get_tree().current_scene, speed)


## Hattaki tek bir yaratığa vuruş. Birincil hedef: evrim/şaman yakma kancaları; diğerleri delinen (alan sayılır: can emme %33).
## Cirit Yarık Zırh'ı (vuln_mult) birincilde efsunun modify_damage'ında zaten uygulandı.
func _mizrak_hit_one(e_v: Variant, amount: float, is_crit: bool, shield_pen: float, is_primary: bool, direction: Vector2) -> void:
	if not is_instance_valid(e_v) or not (e_v is Node2D) or not (e_v as Node).has_method("take_damage") or (e_v as Node).get("is_dead") == true:
		return
	var owner_node: Node = get_parent()
	if owner_node and owner_node.get("is_in_merchant_zone") == true:
		return
	var e: Node2D = e_v as Node2D
	var ench: Node = enchant_behavior if is_instance_valid(enchant_behavior) else null
	if not is_primary and ench and ench.has_method("vuln_mult"):
		amount *= float(ench.vuln_mult(e))
	_apply_knockback(e)
	BalanceLogScript.tag_weapon(self)
	e.take_damage(amount, is_crit, shield_pen, not is_primary)
	_apply_item_slow_on_hit(e)
	if is_primary:
		_evo_on_hit(e, amount, direction)
		if e.has_method("try_shaman_weapon_burn"):
			e.try_shaman_weapon_burn()
	if ench:
		ench.on_hit(e, amount, is_primary, null)


## ---------------------------------------------------------------- Kalkan "Hayalet Kalkan" (madde 338)
## Son darbenin planı (görsel + hasar aynı plandan: _fire_at'teki zamanlayıcı bunu bağlar).
var _kalkan_plan: Dictionary = {}


## Siper duruşu (madde 685): ekranda (çıkış / gösterim) olan kalkanın görünen yüz yönünü sahibe yayınlar - mermiler KalkanGuard.try_block ile
## o yöndeki +-60 derece yaya giren atışı hasarsız söndürür. Gizli (sırtta) / sahip ölü ise koruma yok. Uzak kukla aynısını yapar.
func _kalkan_publish_guard(owner_node: Node2D) -> void:
	var st: int = int(_wf_vis.get("s", WeaponFollowMath.HIDDEN))
	if _owner_gone or icon_sprite == null or st == WeaponFollowMath.HIDDEN or st == WeaponFollowMath.RETRACT:
		KalkanGuard.clear(owner_node)
		return
	var sector: int = int(icon_sprite.get_meta(KalkanBashMath.META_SECTOR, -1))
	if sector < 0:
		return
	if not _kalkan_react_cb.is_valid():
		_kalkan_react_cb = Callable(self, "_kalkan_block_react")
	KalkanGuard.publish(owner_node, KalkanGuard.sector_dir(sector), _kalkan_react_cb, kalkan_guard_reduction())


## Siper duruşunun menzilli atış hasar azaltması (madde 705): %30 + Sağlam Siper (siper.gd). main.gd bunu "kguard" ile kuklaya da yollar.
func kalkan_guard_reduction() -> float:
	var ench: Node = enchant_behavior if is_instance_valid(enchant_behavior) else null
	if ench != null and ench.has_method("guard_reduction"):
		return float(ench.call("guard_reduction"))
	return KalkanGuard.DAMAGE_REDUCTION


## Blok tepkisi (madde 687): kalkan atıştan uzağa kısa geri tepme + ezilme yapar. Darbe (tween) ikonu yönetirken karışılmaz (kıvılcım + ses yine çıkar).
## Uzak kukla aynısını remote_player.gd kalkan_block_react ile oynatır (KalkanGuard.recoil ortak).
var _kalkan_react_cb: Callable = Callable()
var _kalkan_recoil_tween: Tween = null
var _kalkan_release_msec: int = 0 ## darbenin sarsılarak oturduğu an (KalkanBashMath.settle_delay): bundan sonra gelen atış tehdidi beklemeyi böler


## Siper alma (madde 701): KalkanGuard.cover_step durumu; darbe sürerken donar (darbe yolu kaymasın). home/dönüş YEREL birim
## (global = sahip + pos x sahip ölçeği, bkz. _wf_update).
var _kalkan_cover: Dictionary = {}
var _kalkan_threat_d: float = INF
var _kalkan_postpone_msec: int = -1 ## ertelenen darbenin ilk erteleme anı (-1 = ertelenmiyor)


func _kalkan_cover_home(home: Vector2, owner_node: Node2D, delta: float) -> Vector2:
	if not _kalkan_bash_running():
		KalkanGuard.cover_step(_kalkan_cover, _kalkan_threat, delta)
	var e: float = KalkanGuard.cover_blend(_kalkan_cover)
	if e <= 0.0:
		return home
	var s: Vector2 = owner_node.scale
	if absf(s.x) < 0.0001 or absf(s.y) < 0.0001:
		return home
	return home.lerp(KalkanGuard.cover_world(_kalkan_cover) / s, e)


## Atış çok yakınken yeni darbeye çıkma, siperde kal (en çok POSTPONE_MAX_MSEC). true = bu tur ertelendi.
func _kalkan_postpone_bash() -> bool:
	if not _is_kalkan or _kalkan_threat_d > KalkanGuard.IMMINENT_DIST:
		_kalkan_postpone_msec = -1
		return false
	var now: int = Time.get_ticks_msec()
	if _kalkan_postpone_msec < 0:
		_kalkan_postpone_msec = now
	elif now - _kalkan_postpone_msec > KalkanGuard.POSTPONE_MAX_MSEC:
		_kalkan_postpone_msec = -1
		return false
	var gap: float = maxf(0.05, _effective_fire_wait())
	fire_timer.start(0.08) ## kısa sonra yeniden dene; start(süre) wait_time'ı ezer -> sonraki turlar tam aralık (reset_attack_cooldown deseni)
	fire_timer.wait_time = gap
	return true


func _kalkan_block_react(to_shot: Vector2) -> void:
	KalkanGuard.cover_hit(_kalkan_cover, to_shot)
	if icon_sprite == null or not icon_sprite.is_inside_tree():
		return
	if _kalkan_bash_running():
		if Time.get_ticks_msec() < _kalkan_release_msec:
			return ## darbe henüz oturmadı (hasar/itme zamanı bozulmasın): kıvılcım + ses yine çıkar
		_kalkan_threat_break_bash()
	if _kalkan_recoil_tween and _kalkan_recoil_tween.is_valid():
		_kalkan_recoil_tween.kill()
	_kalkan_recoil_tween = KalkanGuard.recoil(self, icon_sprite, to_shot, Vector2.ZERO, _kalkan_rest_scale())


func _kalkan_rest_scale() -> Vector2:
	return Vector2(absf(_icon_base_scale.x), absf(_icon_base_scale.y))


func _kalkan_bash_running() -> bool:
	return _melee_swing_tween != null and _melee_swing_tween.is_valid() and _melee_swing_tween.is_running()


## Gelen atış (tehdit) varken darbenin hedefin başındaki beklemesi/dönüşü bölünür: kalkan hedeften atışa döner (yüz yönü _kalkan_face'te tehdide
## ayarlanır). Darbe oturana kadar (vuruş + sarsılma) bölünmez - hasar/itme zamanları değişmez.
func _kalkan_threat_break_bash() -> void:
	if not _kalkan_bash_running() or Time.get_ticks_msec() < _kalkan_release_msec:
		return
	_melee_swing_tween.kill()
	_melee_swing_tween = null
	if _kalkan_recoil_tween and _kalkan_recoil_tween.is_valid():
		_kalkan_recoil_tween.kill()
	_kalkan_recoil_tween = create_tween() ## ikon hedefin başındaki yerinden gövdeye yumuşakça döner (ışınlanmasın)
	_kalkan_recoil_tween.tween_property(icon_sprite, "position", Vector2.ZERO, 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_kalkan_recoil_tween.parallel().tween_property(icon_sprite, "scale", _kalkan_rest_scale(), 0.12)


## Kalkanın görünüş/hayalet sayfası: görünüş kademeyle değişmez (madde 402) -> hep 1. seviye.
func _kalkan_tier() -> int:
	return 1


## Yüzü `dir`'e bakan görünüş (dönme yerine). Darbe oynarken dokunulmaz (plan kendi görünüşünü kurar).
func _kalkan_face(dir: Vector2) -> void:
	if icon_sprite == null or _kalkan_bash_running():
		return
	if _kalkan_threat != Vector2.ZERO:
		dir = _kalkan_threat ## üstüne gelen atış her yönelmenin önüne geçer: kalkan düşmana değil atışa hizalanır (madde 687)
	KalkanBashMath.face(icon_sprite, _kalkan_tier(), dir)


func _start_kalkan_bash(direction: Vector2, target_pos: Vector2, is_crit: bool = false) -> void:
	var size: float = _dagger_size_mult() ## bıçak/mızrakla aynı boyut kuralı (menzil kartları, Devleşme, F9)
	var owner_node: Node = get_parent()
	var owner_scale: float = (owner_node as Node2D).scale.x if owner_node is Node2D else 1.0
	var owner_pos: Vector2 = (owner_node as Node2D).global_position if owner_node is Node2D else global_position
	## Yön KARAKTERDEN hedefe (mızraktaki ders, madde 305): silahın kafa üstündeki duruş noktasından değil.
	if owner_node is Node2D and (target_pos - owner_pos).length() > 4.0:
		direction = (target_pos - owner_pos).normalized()
	var ench: Node = enchant_behavior if is_instance_valid(enchant_behavior) else null
	var wall: bool = ench != null and ench.has_method("wants_wall") and bool(ench.wants_wall())
	var plan: Dictionary = KalkanBashMath.make_plan(direction, target_pos, size, owner_scale, wall, owner_pos)
	_kalkan_plan = plan
	if not icon_sprite or not is_inside_tree():
		return
	if _melee_swing_tween and _melee_swing_tween.is_valid():
		_melee_swing_tween.kill()
	var speed: float = _melee_effect_speed_scale()
	var hold: float = _melee_chain_hold(speed) ## madde 347: sonraki darbe gelene kadar dönmez
	if _kalkan_recoil_tween and _kalkan_recoil_tween.is_valid():
		_kalkan_recoil_tween.kill() ## blok geri tepmesi darbenin ilk adımıyla çekişmesin
	_kalkan_release_msec = Time.get_ticks_msec() + int(KalkanBashMath.settle_delay(speed) * 1000.0)
	_melee_swing_tween = KalkanBashMath.play(self, icon_sprite, plan, _kalkan_tier(), Vector2.ZERO, _icon_base_scale, speed, is_crit,
		get_tree().current_scene, hold)
	if NetworkManager.is_multiplayer_active:
		## Uzak kukla aynı planı KENDİ ölçeğiyle kurar ve hayaleti/halkaları kendisi çıkarır (bkz. remote_player.gd
		## _animate_weapon_fire_full) - boyut, hız, bekleme, kademe ve Final bu vuruşa özel olduğu için gönderilir.
		var k_extra: Dictionary = {"kalkan_size": size, "kalkan_speed": speed, "kalkan_tier": _kalkan_tier(), "chain_hold": hold}
		if wall:
			k_extra["kalkan_wall"] = true
		if is_crit:
			k_extra["crit"] = true
		_broadcast_weapon_fire_anim(plan["dir"], target_pos, 0.0, k_extra)


## Çarpmanın bittiği an (bkz. _fire_at'teki zamanlayıcı): önündeki herkes (Final'de çevredeki herkes) TAM hasar alır ve itilir;
## özellik (Siper) hasar çarpanını verir, ardından yavaşlatır / sersemletir. target_v tipsiz: zamanlayıcı beklerken hedef serbest
## bırakılmış olabilir. Hayalet hedefte (Talon salvosu) gerçek vuruş yok.
func _kalkan_contact(target_v: Variant, center: Vector2, real_hit: bool, final_damage: float, is_crit: bool, shield_pen: float,
		direction: Vector2, plan: Dictionary, show_fx: bool = true) -> void:
	if not is_inside_tree() or not real_hit:
		return
	var owner_node: Node = get_parent()
	if owner_node and (owner_node.get("is_dead") == true or owner_node.get("is_downed") == true or owner_node.get("is_in_merchant_zone") == true):
		return
	var target: Node2D = null
	if is_instance_valid(target_v) and target_v is Node2D and (target_v as Node2D).get("is_dead") != true:
		target = target_v as Node2D
	if plan.is_empty():
		var o_scale: float = (owner_node as Node2D).scale.x if owner_node is Node2D else 1.0
		plan = KalkanBashMath.make_plan(direction, center, _dagger_size_mult(), o_scale)
	if owner_node is Node2D:
		plan["owner"] = (owner_node as Node2D).global_position ## Final halkası karakterin O ANKİ yerinde
	var ench: Node = enchant_behavior if is_instance_valid(enchant_behavior) else null
	var amount: float = final_damage
	if ench and ench.has_method("bash_damage_mult"):
		amount *= float(ench.bash_damage_mult(bool(plan.get("wall", false))))
	var victims: Array = KalkanBashMath.victims(get_tree(), plan, target)
	for v in victims:
		_kalkan_hit_one(v, amount, is_crit, shield_pen, v == target, direction, plan)
	if ench and ench.has_method("on_bash"):
		ench.on_bash(victims, bool(plan.get("wall", false)))
	if show_fx: ## salvoda (show_fx false) kuklada karşılığı yok - ortak kesik efekti çıkar
		KalkanBashMath.spawn_rings(get_tree().current_scene, victims, plan)
	_play_attack_sound()


## Darbedeki tek bir yaratık. Birincil hedef: evrim/şaman kancaları; diğerleri alan sayılır (can emme %33). İtme bosslarda yok
## (enemy.gd apply_skill_push), oyuncunun kendi itme statı (Kitelama) ayrıca işler.
func _kalkan_hit_one(e_v: Variant, amount: float, is_crit: bool, shield_pen: float, is_primary: bool, direction: Vector2,
		plan: Dictionary) -> void:
	if not is_instance_valid(e_v) or not (e_v is Node2D) or not (e_v as Node).has_method("take_damage") or (e_v as Node).get("is_dead") == true:
		return
	var e: Node2D = e_v as Node2D
	_apply_knockback(e)
	if e.has_method("apply_skill_push"):
		var push_mult: float = 1.0
		if is_instance_valid(enchant_behavior) and enchant_behavior.has_method("bash_push_mult"):
			push_mult = float(enchant_behavior.bash_push_mult()) ## Siper "Sert İtiş"
		e.apply_skill_push(KalkanBashMath.push_dir(plan, e.global_position), KalkanBashMath.push_distance(plan) * push_mult)
	BalanceLogScript.tag_weapon(self)
	e.take_damage(amount, is_crit, shield_pen, not is_primary)
	_apply_item_slow_on_hit(e)
	if is_primary:
		_evo_on_hit(e, amount, direction)
		if e.has_method("try_shaman_weapon_burn"):
			e.try_shaman_weapon_burn()
	var ench: Node = enchant_behavior if is_instance_valid(enchant_behavior) else null
	if ench:
		ench.on_hit(e, amount, is_primary, null)


## Ana hedefe hasarı melee_hit_segments'e göre böler: 1 ise eskisi gibi tek
## seferde, >1 ise eşit parçalara bölüp melee_hit_segment_delay arayla art
## arda uygular (her parça enemy.take_damage'ı ayrı çağırdığı için ekranda
## ayrı ayrı hasar sayıları belirir). Hedef ilk parçalardan ölürse
## enemy.take_damage zaten is_dead kontrolüyle sonraki parçaları no-op yapar.
func _deal_melee_damage(target: Node, total_damage: float, is_crit: bool, shield_pen: float, seg_gap: float = -1.0) -> void:
	if melee_hit_segments <= 1:
		BalanceLogScript.tag_weapon(self)
		target.take_damage(total_damage, is_crit, shield_pen)
		return
	var gap: float = melee_hit_segment_delay if seg_gap < 0.0 else seg_gap
	var per_hit: float = total_damage / float(melee_hit_segments)
	for i in range(melee_hit_segments):
		if i == 0:
			BalanceLogScript.tag_weapon(self)
			target.take_damage(per_hit, is_crit, shield_pen)
		else:
			get_tree().create_timer(i * gap).timeout.connect(
				_apply_delayed_segment.bind(target, per_hit, is_crit, shield_pen))


## target tipsiz: parça zamanlayıcısı dolduğunda hedef serbest bırakılmış olabilir - tipli parametreye serbest nesne
## gelince çağrı "Cannot convert argument" hatasıyla düşüyordu (efsunların darbe sayısını artırmasıyla daha sık).
func _apply_delayed_segment(target, amount: float, is_crit: bool, shield_pen: float) -> void:
	## DÜZELTME (kullanıcı bildirimi: "Fişek tüfek ve bıçak market alanın
	## içinde saldırı yapmaya devam ediyor") - bu get_tree().create_timer()
	## ile gecikmeli tetiklendiği için (bkz. _deal_melee_damage), silahın
	## KENDİ process_mode'undan bağımsız çalışır - bir vuruş tam bölgeye
	## girerken başlamışsa sonraki parçaları hâlâ hasar verebiliyordu
	## (bıçağın 3 parçası en savunmasız - bkz. Characters.MAIN_WEAPON
	## melee_hit_segments).
	var owner_node := get_parent()
	if owner_node and owner_node.get("is_in_merchant_zone") == true:
		return
	if is_instance_valid(target) and target.has_method("take_damage"):
		BalanceLogScript.tag_weapon(self)
		target.take_damage(amount, is_crit, shield_pen)


## Pençe: vuruşun kendi hasarının lifesteal_percent'i kadarını doğrudan
## oyuncuya can olarak geri verir - player.gd'nin genel can çalma pasifinden
## (lifesteal_percent/on_damage_dealt) tamamen ayrı bir yol izler.
func _apply_weapon_lifesteal(amount: float) -> void:
	var parent := get_parent()
	if not parent or not ("health" in parent) or not ("max_health" in parent):
		return
	if parent.get("is_dead") == true:
		return
	var cur_health: float = parent.get("health")
	var max_hp: float = parent.get("max_health")
	if cur_health >= max_hp or amount <= 0.0:
		return
	## Kullanıcı isteği: "Pençenin can çalması can emme olarak gösterilecek ve
	## hesaplanacak yani bu can emme verilen hasarın %'liği olarak can
	## yenileyecek". ESKİ DÜZELTME (bkz. player.gd::
	## on_damage_dealt - genel Can Çalma kartı/eşyası için "%X ihtimalle 1 can")
	## Pençe'nin KENDİ can emmesini de olasılığa çevirmişti; bu geri alındı:
	## Pençe artık DETERMİNİSTİK, vurduğu hasarın lifesteal_percent'i kadar
	## can yeniler (hasar tabanlı; genel %33 GameManager.LIFESTEAL_EFFECTIVENESS
	## çarpanı BİLEREK uygulanmıyor - silah kartında/tooltip'inde yazan yüzde ile
	## gerçekte yenilenen aynı olsun).
	var new_health: float = min(max_hp, cur_health + amount * lifesteal_percent)
	parent.set("health", new_health)
	if parent.has_signal("health_changed"):
		parent.emit_signal("health_changed", new_health, max_hp)


## Yakın dövüşçüler için: silahı kısa menzilli, alan hasarlı moda alır,
## savuruş seslerini (kombo çalıcı) ve varsa özel savuruş efektini bağlar.
## Player, karakter tanımından (Characters.DEFS) çağırır.
func configure_melee(range_px: float, aoe_radius: float, aoe_percent: float,
		sound_paths: Array = [], slash_fx: String = "", slash_fx_offset: float = 95.0,
		slash_fx_rotation_offset: float = 0.0, hit_segments: int = 1,
		slash_fx_scale_mult: float = 1.0, sound_volume_db: float = -12.0,
		slash_fx_fixed_rotation: bool = false, slash_fx_mirror: bool = false,
		lunge_range_ratio: float = 0.0) -> void:
	melee = true
	attack_range = range_px
	_base_attack_range = range_px
	melee_aoe_radius = aoe_radius
	melee_aoe_damage_percent = aoe_percent
	melee_slash_fx_scene = slash_fx
	melee_slash_fx_offset = slash_fx_offset
	melee_slash_fx_rotation_offset = slash_fx_rotation_offset
	melee_hit_segments = max(1, hit_segments)
	melee_slash_fx_scale_mult = slash_fx_scale_mult
	melee_slash_fx_fixed_rotation = slash_fx_fixed_rotation
	melee_slash_fx_mirror = slash_fx_mirror
	melee_lunge_range_ratio = lunge_range_ratio
	if not sound_paths.is_empty() and get_node_or_null("AttackSound") == null:
		var s := Node2D.new()
		s.name = "AttackSound"
		s.set_script(load("res://scripts/melee_swing_sound.gd"))
		add_child(s)
		s.setup(sound_paths, sound_volume_db)


## _do_melee_swing (ikonu Z çizerek zigzag'a sokan aynı fonksiyon) ile bu
## fonksiyonun SON zigzag noktasını hesaplarken kullandığı formül BİREBİR
## aynı olmalı - aksi halde ikon savuruşun sonunda bir yana sıçrarken efekt
## tam ortada (kaymasız) kalır ve "silah bir yerde, efekt başka yerde"
## kopukluğu oluşur (bkz. kullanıcı bildirimi: "hasar verme efekti ile
## silahın SAVURULDUĞU yerde olması gerekiyor, direkt yaratığın üzerinde
## değil"). reps/side mantığı _do_melee_swing'in points[] döngüsüyle aynı.
func _melee_final_swing_offset(direction: Vector2) -> Vector2:
	var reps: int = max(1, melee_hit_segments)
	var last_side: float = 1.0 if (reps - 1) % 2 == 0 else -1.0
	var perp: Vector2 = Vector2(-direction.y, direction.x)
	return perp * MELEE_ZIGZAG_SPREAD * last_side


## Savuruş efekti artık karakterden sabit bir mesafede DEĞİL, doğrudan
## hedefin (yaratığın) gerçek konumuna yakın bir noktada beliriyor - hedef
## menzil içinde nerede olursa olsun (yakın/uzak) efekt hep yaratığın
## üzerinde/hemen yanında çıkar. Tam üstüne binip görüşü kapatmasın diye
## saldırı yönünün TERSİNE (oyuncuya doğru) melee_slash_fx_offset kadar
## geri çekilir, ve melee_slash_fx_above_offset kadar yukarı kayar - bu
## İKİNCİ ofset, ikonun (_do_melee_swing) gittiği noktayla TAM AYNI sabitten
## okunur. ÜÇÜNCÜ olarak _melee_final_swing_offset() ile ikonun savuruşun
## SONUNDA sıçradığı zigzag kayması da eklenir (bkz. yukarıdaki not) - bu
## üçü sayesinde ikon efektle TAM AYNI dünya noktasına gelir, ikisi asla
## birbirinden kopup uzaklaşmaz. Saldırı yönüne göre döner (düşman hangi
## yöndeyse o yöne bakar). Karaktere özel efekt sahnesi (melee_slash_fx_scene)
## varsa o kullanılır, yoksa prosedürel pençe yayı (fx_slash.gd) çizilir (o,
## eskisi gibi karakterin tam merkezinde kalır).
## speed_scale: bkz. _melee_effect_speed_scale - efektin gerçek oynama hızı,
## saldırı hızıyla orantılı büyür ki kılıç/topuz efekt bitmeden dönmeyi
## BEKLERKEN bile hızlı saldırılarda tıkanmasın. Node2D'yi (fx'i) döner ki
## çağıran taraf (_fire_at) gerçek oynama süresini hesaplayabilsin (bkz.
## _fx_playback_duration).
func _spawn_slash_fx(direction: Vector2, at_position: Vector2, speed_scale: float = 1.0) -> Node2D:
	var fx: Node2D
	var is_image_fx := melee_slash_fx_scene != "" and ResourceLoader.exists(melee_slash_fx_scene)
	if is_image_fx:
		fx = (load(melee_slash_fx_scene) as PackedScene).instantiate()
	else:
		fx = Node2D.new()
		fx.set_script(load("res://scripts/fx_slash.gd"))
	
	# Efektin hareket halindeyken karakteri takip etmeyip dünyada sabit kalması için
	# doğrudan ana sahneye (current_scene) çocuk olarak ekliyoruz.
	get_tree().current_scene.add_child(fx)
	
	var parent_node = get_parent()
	var parent_global_pos = parent_node.global_position if parent_node is Node2D else global_position
	
	## Menzil kartlarıyla menzil büyüdükçe savuruş efekti de orantılı büyür
	## (sahnenin kendi taban ölçeği korunarak çarpılır).
	var grow_ratio: float = attack_range / _base_attack_range if _base_attack_range > 0.0 else 1.0
	if is_image_fx:
		fx.global_position = at_position - direction * melee_slash_fx_offset \
			+ Vector2(0, -melee_slash_fx_above_offset) + _melee_final_swing_offset(direction)
	else:
		# Görsel olmayan (prosedürel pençe vb.) efektleri cast edildiği andaki konuma sabitliyoruz
		fx.global_position = parent_global_pos
	## Sabit rotasyon modunda (ör. yere vuran bir darbe) efekt hep aynı açıda
	## durur - sadece konumu (hangi tarafta belireceği) yöne göre değişir.
	fx.rotation = melee_slash_fx_rotation_offset if melee_slash_fx_fixed_rotation \
		else direction.angle() + melee_slash_fx_rotation_offset
	var p_scale = parent_node.scale if parent_node is Node2D else Vector2.ONE
	## DÜZELTME (kullanıcı bildirimi: "talon ultisini açınca saldırıların
	## alanı büyümüyor, veya efektler büyümediği için büyümemiş gibi
	## görünüyor"): Talon'un Devleşme ultisi weapon.gd'nin aoe_radius_
	## multiplier'ını (bkz. dosya başındaki var tanımı, gerçek vuruş alanı
	## hesabında kullanılıyor - _fire_at içindeki melee_aoe_radius *
	## aoe_radius_multiplier satırı) 2 katına çıkarıyordu ama bu savuruş
	## efekti SADECE menzil kartlarının grow_ratio'suna göre büyüyordu -
	## aoe_radius_multiplier hiç hesaba katılmıyordu. Mekanik olarak alan
	## gerçekten 2 katına çıkıyordu ama görsel efekt aynı kalınca "büyümemiş
	## gibi" görünüyordu. Normal (aoe_radius_multiplier == 1.0) durumda bu
	## çarpım no-op, davranış değişmiyor.
	fx.scale *= grow_ratio * melee_slash_fx_scale_mult * aoe_radius_multiplier * p_scale
	## Ayna modu: rotasyon sabit kalırken efekt saldırı yönüne göre yatay/
	## dikey aynalanır - hep aynı taraftan saldırıyormuş hissi vermez.
	## fx.set() kullanılır çünkü flip_h/flip_v sadece Sprite2D/
	## AnimatedSprite2D'de var, fx'in statik tipi Node2D.
	if melee_slash_fx_mirror:
		fx.set("flip_h", direction.x < 0.0)
		fx.set("flip_v", direction.y < 0.0)
	if "speed_scale" in fx:
		fx.speed_scale = speed_scale
	## Pençe efekti (fx_claw_slash.gd) savuruşun MERKEZİNE hizalanır - konumu savuruşun son noktası (yukarısı), izler
	## ikonun süpürdüğü yol boyunca yırtılsın diye (kullanıcı isteği 2026-09-24: "saldırı animasyonuyla uyumlu").
	if is_image_fx and fx.has_method("align_to_swing"):
		fx.align_to_swing(-_melee_final_swing_offset(direction))
	return fx


## Savuruş efektinden (melee_slash_fx_scene, _spawn_slash_fx) TAMAMEN
## BAĞIMSIZ - kullanıcı düzeltmesi: "isabet halinde efektleri silah
## efektlerinden bağımsız ve ayrıdır onlar yaratıkların üzerinde çıkarlar."
## Bu yüzden silahın SAVURULDUĞU konum yerine doğrudan hedefin (yaratığın)
## ateş anındaki gerçek konumu (target_pos, çağrı yerinde target_pos_at_
## attack) kullanılır - ranged silahlerin _spawn_impact()'indeki mantıkla
## aynı fikir. Rotasyon (bkz. hit_impact_rotation_offset yorumu) saldırı
## yönüne göre ayarlanır - yoksa efekt sprite'ının kendi sabit "savrulma"
## açısı gerçek saldırı yönüyle çakışmayınca yanlış yöne doğru çıkmış gibi
## görünür. hit_impact_scene boşsa (dagger dahil, ayarlanmayan tüm
## silahlerde) hiçbir şey yapmaz.
## scene: silahın kendi isabet efekti yerine (salvoda bıçak/mızrak/kalkan, bkz. _salvo_melee_contact) - ofset/ölçek ayarları
## yalnız silahın kendi efektine uygulanır.
func _spawn_melee_hit_fx(direction: Vector2, target_pos: Vector2, speed_scale: float = 1.0, scene: PackedScene = null) -> Node2D:
	var own: bool = scene == null or scene == hit_impact_scene
	var fx_scene: PackedScene = hit_impact_scene if scene == null else scene
	if not fx_scene:
		return null
	var fx = fx_scene.instantiate()
	get_tree().current_scene.add_child(fx)
	fx.global_position = target_pos
	fx.rotation = direction.angle() + (hit_impact_rotation_offset if own else 0.0)
	if own and hit_impact_scale_mult != 1.0:
		fx.scale *= hit_impact_scale_mult
	## _spawn_slash_fx'teki AYNI düzeltme (bkz. oradaki not) - isabet efekti
	## de savuruş efektiyle aynı şekilde Talon Devleşme'nin aoe_radius_
	## multiplier'ı ile büyüsün diye. Normalde (1.0) no-op.
	if aoe_radius_multiplier != 1.0:
		fx.scale *= aoe_radius_multiplier
	if "speed_scale" in fx:
		fx.speed_scale = speed_scale
	# Broadcast melee hit impact to remote players
	if NetworkManager.is_multiplayer_active:
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "melee_hit", target_pos, {
			"scene_path": fx_scene.resource_path,
			"rotation": fx.rotation,
			"scale_mult": aoe_radius_multiplier
		})
	return fx


## fx'in (AnimatedSprite2D tabanlı bir isabet/savuruş efekti) "play"
## animasyonunun GERÇEK (speed_scale uygulanmış) oynama süresi - _do_melee_
## swing'in dönmeden önce ne kadar bekleyeceğini hesaplamak için kullanılır
## (bkz. kullanıcı isteği: "efekt bitmeden kılıç geri dönmesin"). fx null'sa
## ya da AnimatedSprite2D/SpriteFrames tabanlı değilse (ör. prosedürel pençe
## yayı fx_slash.gd) 0 döner - bekleme yok, eski davranış.
func _fx_playback_duration(fx: Node2D, speed_scale: float) -> float:
	if fx == null or not is_instance_valid(fx) or not ("sprite_frames" in fx):
		return 0.0
	var frames: SpriteFrames = fx.get("sprite_frames")
	if not frames:
		return 0.0
	## Varyantlı efektler (ör. fx_claw_slash.gd "v0/v1/v2") kendi _ready'sinde başka bir animasyon oynatır - o an oynayan
	## animasyon varsa onun süresi, yoksa klasik "play".
	var anim_name: StringName = &"play"
	var current: Variant = fx.get("animation")
	if current != null and frames.has_animation(StringName(str(current))) and fx.has_method("is_playing") and fx.call("is_playing"):
		anim_name = StringName(str(current))
	if not frames.has_animation(anim_name):
		return 0.0
	var fps: float = frames.get_animation_speed(anim_name)
	if fps <= 0.0:
		return 0.0
	var count: int = frames.get_frame_count(anim_name)
	return (count / fps) / max(0.01, speed_scale)


## Saldırı hızı arttıkça (fire_rate küçüldükçe) isabet/savuruş efektleri de
## orantılı hızlanır - kullanıcı isteği: "saldırı hızı artınca efekt daha
## hızlı olsun ki daha hızlı dönüp saldırabilsin." MAX ile aşırı yüksek
## saldırı hızında efektin saçma derecede titrek/hızlı oynamasının önüne
## geçilir. _base_fire_rate/fire_rate <= 1.0 olan (yani hızlanmamış) tüm
## silahlerde sonuç hep 1.0 - no-op.
const MELEE_EFFECT_SPEED_SCALE_MAX := 3.0
## Yakın dövüş ZİNCİRİ (madde 347): altı vuruş modülünde (kılıç/bıçak/topuz/pençe/mızrak/kalkan) silah vuruştan sonra dönmeden bekler ve
## sonraki vuruş oradan başlar - hız katı dönüşü değil yalnız vuruş hareketini aralığa sığdırır (aralık yetiyorsa x1, okunur kalır).
const MeleeChainMath := preload("res://scripts/melee_chain_math.gd")

func _melee_effect_speed_scale() -> float:
	if _melee_busy(1.0) > 0.0:
		return MeleeChainMath.fit_speed(_melee_busy, maxf(0.05, _effective_fire_wait()))
	if _base_fire_rate <= 0.0 or fire_rate <= 0.0:
		return 1.0
	return clamp(_base_fire_rate / fire_rate, 1.0, MELEE_EFFECT_SPEED_SCALE_MAX)


## Zincirli vuruş modülünün hareket süresi (dönüş hariç) bu hızda; zincirsiz silahta 0.
func _melee_busy(speed: float) -> float:
	if not melee:
		return 0.0
	if _is_uzunkilic:
		return SwordSwingMath.busy_duration(speed)
	if _is_dagger:
		return DaggerStabMath.busy_duration(speed)
	if _is_topuz:
		return TopuzSlamMath.busy_duration(speed)
	if _is_pence:
		return TirpanReapMath.busy_duration(speed)
	if _is_mizrak:
		return MizrakThrustMath.busy_duration(speed)
	if _is_kalkan:
		return KalkanBashMath.busy_duration(speed)
	return 0.0


## Vuruştan sonra dönmeden önceki bekleme (sonraki vuruşun beklenen anı + pay); kukla da aynısını "chain_hold" ile alır.
func _melee_chain_hold(speed: float) -> float:
	return MeleeChainMath.hold_time(_melee_busy(speed), maxf(0.05, _effective_fire_wait()))


## Silaha özel ateşleme sesi: sahnesinde "AttackSound" adında bir
## AudioStreamPlayer2D varsa onu çalar (ör. ateş asası) - yoksa sessizce
## geçer, oyuncunun genel ateş sesi player.gd'de zaten çalıyor.
func _play_attack_sound() -> void:
	var s: Node = get_node_or_null("AttackSound")
	if s == null:
		return
	var on_rim: bool = is_on_dome_rim()
	if s.has_method("play_swing"):
		## Çok sesli çalıcılar: random_sfx_player.gd (Kılıç/Yay/Arbalet - rastgele biri, çalınanı döner -> yayınlanır) ya da kombo
		## melee_swing_sound.gd (Bıçak/Pençe/Mızrak zinciri, adımlarını döner -> tek mesajda "chain" olarak yayınlanır, madde 406).
		if s.has_method("set_rim_muffled"):
			s.set_rim_muffled(on_rim)
		var played: Variant = s.play_swing()
		if played is AudioStreamPlayer2D:
			_broadcast_attack_sound(played as AudioStreamPlayer2D, on_rim)
		elif played is Array and not (played as Array).is_empty():
			_broadcast_attack_chain(played as Array, on_rim)
	elif s is AudioStreamPlayer2D:
		AudioBuses.route_rim_sound(s, on_rim) ## kubbe halkasından ateş: içerideki dinleyiciye sert boğuk
		## Geniş rastgele perde aralığı: art arda vuruşlar tekdüze/spam gibi
		## hissettirmesin.
		s.pitch_scale = randf_range(0.88, 1.12) * float(s.get_meta("pitch_base", 1.0)) ## pitch_base: derin sesli silah (Pompalı, madde 448)
		if _ramp_on():
			s.pitch_scale = randf_range(0.95, 1.05) * (1.0 + 0.08 * ramp_heat()) ## Makineli: hızlandıkça perde hafif yükselir (madde 652)
		s.play()
		_broadcast_attack_sound(s, on_rim)


## İSABET sesi (2026-11-09, madde 505): sahnedeki "HitSound" (random_sfx_player.gd, kullanıcının dosyasından ayrılmış 2-3 varyanttan
## rastgele biri) TEMAS anında çalar - Mızrak (_mizrak_contact) ve Tırpan/eski Pençe (_pence_contact, ilk saplanma). Diğer oyunculara
## atış sesiyle aynı "weapon_sound" mesajıyla gider (MP iki-yer kuralı). Kalkan'ın isabet sesi kendi AttackSound'u (zaten temasta çalar).
func _play_hit_sound() -> void:
	var s: Node = get_node_or_null("HitSound")
	if s == null or not s.has_method("play_swing"):
		return
	var on_rim: bool = is_on_dome_rim()
	if s.has_method("set_rim_muffled"):
		s.set_rim_muffled(on_rim)
	var played: Variant = s.play_swing()
	if played is AudioStreamPlayer2D:
		_broadcast_attack_sound(played as AudioStreamPlayer2D, on_rim)


## Çalınan atış sesini diğer oyunculara yollar (alıcı: network_manager.gd "weapon_sound" - aynı dosya + perde + ses seviyesi, uzak kısma ve
## mesafe kuralı orada).
func _broadcast_attack_sound(s: AudioStreamPlayer2D, on_rim: bool) -> void:
	if not NetworkManager.is_multiplayer_active or s.stream == null or s.stream.resource_path == "":
		return
	NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "weapon_sound", global_position, {
		"sound_path": s.stream.resource_path,
		"pitch": s.pitch_scale,
		"rim": on_rim, ## kubbe halkasından çalıyorsa alıcılar sesi silahın konumunda çalar (boğuk ses halkası)
		## DÜZELTME: gerçek volume_db taşınmıyordu, katılımcılar bu
		## silahın sesini her zaman 0dB (tam ses) duyuyordu (bkz.
		## network_manager.gd "weapon_sound" case'indeki yorum).
		"volume_db": s.volume_db,
	})


## Bıçak/Pençe/Mızrak kombo zinciri (melee_swing_sound.gd play_swing dönüşü): bütün adımlar tek "weapon_sound" mesajında, alıcı
## network_manager.gd aynı gecikmelerle çalar (madde 406). Mesaj sayısı tek sesli silahlarla aynı (saldırı başına 1).
func _broadcast_attack_chain(steps: Array, on_rim: bool) -> void:
	if not NetworkManager.is_multiplayer_active:
		return
	var chain: Array = []
	for st: Variant in steps:
		if st is Dictionary and str((st as Dictionary).get("sound_path", "")) != "":
			chain.append(st)
	if chain.is_empty():
		return
	NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "weapon_sound", global_position, {"chain": chain, "rim": on_rim})


## Talon's rage: shoves whatever was just hit away from the shooter. 0 force
## (every character but Talon, and Talon outside his rage window) is a no-op.
func _apply_knockback(target: Node2D) -> void:
	## Tek isabette absürt bir mesafeye ışınlanmasın diye tavan (çok sayıda
	## Kitelama Seti kopyasıyla knockback_force teorik olarak çok büyüyebilir).
	var force: float = min(_player_stat("knockback_force"), 400.0)
	if force <= 0.0 or not is_instance_valid(target):
		return
	var dir: Vector2 = (target.global_position - global_position).normalized()
	## force = İTİŞ MESAFESİ (px) - bkz. enemy.gd apply_knockback_distance (yumuşak, sönümlenen, istemciden host'a iletilir).
	if target.has_method("apply_knockback_distance"):
		target.apply_knockback_distance(dir, force)
	elif target.has_method("apply_knockback_force"):
		target.apply_knockback_force(dir, force)
	else:
		target.global_position += dir * force


## muzzle_flash_scene ayarlıysa (ör. Tabanca) merminin başladığı tam noktadan
## saldırı yönüne dönük bir kerelik efekt oynatır; ayarlı değilse (Ateş/
## Yıldırım Asası gibi) hiçbir şey yapmaz.
func _spawn_muzzle_flash(direction: Vector2) -> void:
	if not muzzle_flash_scene:
		return
	var fx = muzzle_flash_scene.instantiate()
	get_tree().current_scene.add_child(fx)
	fx.global_position = _barrel_tip_global() if fire_from_barrel_tip else global_position + direction * muzzle_flash_offset
	fx.rotation = direction.angle() + muzzle_flash_rotation_offset
	# Broadcast to remote players
	## Relay flood korumasına takılmamayı garantilemek için sınırlanıyor
	## (bkz. NetworkManager.should_throttle) - hızlı ateşli silahlar saniyede
	## onlarca namlu alevi göndermeye çalışabilir.
	if NetworkManager.is_multiplayer_active:
		var player_id: int = multiplayer.get_unique_id()
		if not NetworkManager.should_throttle("muzzle_%d" % player_id, 0.05):
			NetworkManager.send_player_vfx(player_id, "muzzle_flash", fx.global_position, {
				"scene_path": muzzle_flash_scene.resource_path,
				"rotation": fx.rotation
			})


## BUG DÜZELTMESİ (derin multiplayer denetimi bulgusu: "boomerang ve fişek
## kullanan biri saldırı yaptığında ... diğer oyunculara yeni bir boomerang
## ve yeni bir fişek projectile olarak fırlatılıyormuş gibi görünüyor") -
## kök neden: icon_sprite.visible = false/true (bkz. _fire_at içindeki
## boomerang/fişek dalları, _on_boomerang_returned, _on_ranged_projectile_
## landed, ve tabanca'nın _start_reload/_finish_reload'ı) SADECE yerel,
## hiç ağa yayınlanmıyordu. Uzak izleyicide kafadaki ikon UÇUŞ BOYUNCA
## görünür kalmaya devam edip GERÇEKTEN uçan mermiyle ÜST ÜSTE bindiği için
## "iki ayrı boomerang/fişek" varmış gibi görünüyordu. recoil/fire_anim ile
## AYNI desen - slot_index + görünürlük yayınlanır, remote_player.gd
## kendi kopyasındaki aynı slottaki ikonu gizler/gösterir.
func _broadcast_weapon_icon_visibility(is_visible: bool) -> void:
	if not NetworkManager.is_multiplayer_active:
		return
	var owner_player: Node = get_parent()
	if not owner_player or not owner_player.has_method("_get_weapon_index"):
		return
	var slot_idx: int = owner_player._get_weapon_index(self)
	if slot_idx < 0:
		return
	NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "weapon_icon_visibility", global_position, {
		"slot_index": slot_idx,
		"visible": is_visible,
	})


## Kritik bumerangın havadaki dönüş hızı çarpanı (bkz. _fire_at, boomerang_projectile.gd spin_speed_deg).
const CRIT_SPIN_MULT := 1.6


## Bu silahın kritik animasyon anahtarı (dükkan anahtarı - bkz. weapon_crit_anim.gd STYLES).
func _crit_key() -> String:
	return String(get_meta("shop_key", ""))


## Kritik fırlatma savurması bitince (bkz. _fire_at) - mermi o arada döndüyse/patladıysa ikon zaten görünür kalmalı.
func _hide_icon_if_still_flying() -> void:
	if icon_sprite and (_flying_projectile_count > 0 or _projectiles_in_flight > 0):
		icon_sprite.visible = false
		_broadcast_weapon_icon_visibility(false)


## Small kick opposite the fire direction, purely cosmetic on the icon
## sprite (doesn't affect hover_offset / firing origin).
func _do_recoil(direction: Vector2, is_crit: bool = false) -> void:
	if not icon_sprite:
		return
	## Kritik: silaha özel sert animasyon (bkz. weapon_crit_anim.gd) - uzak kopya "weapon_fire" yayınındaki "crit" ile aynısını
	## oynatır, bu yüzden ayrı "weapon_recoil" yayını gönderilmez (iki tween aynı ikonda çekişirdi).
	if is_crit and WeaponCritAnim.kind_of(_crit_key()) != "":
		if _punch_tween and _punch_tween.is_valid():
			_punch_tween.kill()
		_punch_tween = WeaponCritAnim.play_ranged(self, icon_sprite, _crit_key(), direction, Vector2.ZERO, _icon_base_scale, recoil_distance)
		return
	if _punch_tween and _punch_tween.is_valid():
		_punch_tween.kill()
	if WeaponJuice.has_ranged_recoil(_crit_key()):
		## Yay/crossbow/tabanca/ateş-buz asası/tüfek/tüftüf (kullanıcı isteği 2026-10-04): daha okunur geri tepme + namlu kalkması
		## (bkz. WeaponJuice.RANGED_RECOIL - uzak kopya remote_player.gd _animate_weapon_fire_full aynısını oynatır).
		_punch_tween = WeaponJuice.ranged_recoil(self, icon_sprite, _crit_key(), direction, Vector2.ZERO, _icon_base_scale, recoil_distance)
	else:
		var kick: Vector2 = -direction * recoil_distance
		var tw := create_tween()
		tw.tween_property(icon_sprite, "position", kick, 0.04)
		tw.tween_property(icon_sprite, "position", Vector2.ZERO, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		## Ezilip esneyen "punch" (bkz. weapon_juice.gd - uzak kopya remote_player.gd de aynısını oynatır).
		_punch_tween = WeaponJuice.fire_punch(self, icon_sprite, _icon_base_scale)
	# Broadcast weapon recoil to remote players
	if NetworkManager.is_multiplayer_active:
		# Determine slot index from parent's weapon list
		var owner_player: Node = get_parent()
		if owner_player and owner_player.has_method("_get_weapon_index"):
			var slot_idx: int = owner_player._get_weapon_index(self)
			## Relay flood korumasına takılmamak için sınırlanıyor (bkz.
			## NetworkManager.should_throttle).
			if slot_idx >= 0 and not NetworkManager.should_throttle("recoil_%d_%d" % [multiplayer.get_unique_id(), slot_idx], 0.05):
				## DÜZELTME (mimari sadeleştirme): recoil_distance bu silahın
				## KENDİ sabit @export değeri - "hangi silah tepiyor" bilgisi
				## (slot_index) zaten yeterli, alıcı taraf (remote_player.gd)
				## o slottaki GERÇEK silahın recoil_distance'ını zaten kendi
				## update_weapon_visuals()'ında yakalayıp saklıyor (bkz.
				## _weapon_recoil_distance). Görsel/sabit bir değeri ayrıca
				## ağdan göndermek hem gereksiz trafik hem de iki tarafın
				## sayısı bir gün birbirinden sapabilir diye gereksiz risk.
				NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "weapon_recoil", global_position, {
					"slot_index": slot_idx,
				})


## Multiplayer: uzak oyuncunun silah ikonuna ateş animasyonu oynatması için
## broadcast. slot_index + fire_direction + tam melee/menzilli parametrelerini
## gönderir, remote_player.gd'de _animate_weapon_fire karşılar.
func _broadcast_weapon_fire_anim(fire_direction: Vector2, melee_target_pos: Vector2 = Vector2.ZERO, hold_dur: float = 0.0, extra: Dictionary = {}) -> void:
	var owner_player: Node = get_parent()
	if not owner_player or not owner_player.has_method("_get_weapon_index"):
		return
	var slot_idx: int = owner_player._get_weapon_index(self)
	if slot_idx < 0:
		return
	## Relay flood korumasına takılmamak için sınırlanıyor (bkz.
	## NetworkManager.should_throttle) - yüksek ateş hızlı silahlarda animasyon
	## zaten görsel olarak ~20/sn üzerinde fark edilmiyor.
	## Kritikler sınırlamaya takılmaz (seyrek ve görsel olarak önemli).
	if not extra.get("crit", false) \
			and NetworkManager.should_throttle("wfire_%d_%d" % [multiplayer.get_unique_id(), slot_idx], 0.05):
		return
	## DÜZELTME (mimari sadeleştirme - kullanıcı isteği: "singleplayerda zaten
	## kayıtlı animasyon/efekt bilgilerinin multiplayerdan gereksiz yere
	## alınması yerine kendi bilgisiyle gerçekleşmesi"): is_melee, reps,
	## forward_deg, rest_rotation_deg, slash_fx_offset, slash_fx_above_offset
	## ve recoil_distance HEPSİ bu silahın KENDİ sabit @export/tanım
	## değerleri - hangi oyuncunun ateş ettiği zaten runtime'da değişmiyor.
	## remote_player.gd zaten update_weapon_visuals() içinde GERÇEK weapon.gd
	## sahnesinden bunların birebir aynısını (silinmeden hemen önce) yakalayıp
	## _weapon_melee/_weapon_forward_angle_deg/_weapon_rest_rotation_deg/vb.
	## dizilerinde saklıyor (nişan açısı zaten aynı desenle ağdan çıkarılmıştı,
	## bkz. _update_local_weapon_aim notu). Burada SADECE gerçekten o ana
	## özel olan gerçek olaylar kalıyor: hangi slot ateş etti, hangi yöne,
	## (yakın dövüşse) nereye vurdu, ne kadar tuttu.
	var payload: Dictionary = {
		"slot_index": slot_idx,
		"direction_x": fire_direction.x,
		"direction_y": fire_direction.y,
		"target_pos_x": melee_target_pos.x,
		"target_pos_y": melee_target_pos.y,
		"hold_duration": hold_dur,
	}
	payload.merge(extra) ## ör. Uzunkılıç: sword_side/sword_size/sword_speed (bkz. _start_sword_swing)
	NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "weapon_fire", global_position, payload)


## Aynı anda tek bir savuruş animasyonu koşmalı - hızlı ateş hızında yeni bir
## saldırı öncekini yarıda keserse eski tween'in "hayalet" bir hedefe doğru
## devam etmesini engeller.
var _melee_swing_tween: Tween = null

## Yakın dövüş ikonu (kafanın üstünde süzülen bıçak) saldırmadığı sürece SABİT
## durur: konumu Vector2.ZERO (hover noktasında), rotasyonu 0° (dik, yukarı
## bakan - bkz. _process()'te artık melee ikonlar için _update_aim hiç
## çağrılmıyor). Saldırınca ikon, hedefin biraz YUKARISINA (yaratığın üzerine)
## gidip orada saldırı yönüne dik eksende sağa/sola sıçrayarak zigzag (Z)
## çizer - melee_hit_segments kadar (ana silah: 3) sıçrama - her segment
## kendi yönüne döner, gerçek bir kesme vuruşu gibi görünsün diye. En sonda
## yumuşakça geri hover konumuna ve 0° rotasyona döner.
## hold_duration: kullanıcı bildirimi "kesme efekti bitmeden kılıcın geri
## dönmesi" sorunu - ikon artık son zigzag noktasına ULAŞTIKTAN sonra, geri
## dönüş tween'ine başlamadan ÖNCE bu kadar (isabet/savuruş efektinin gerçek
## oynama süresi, bkz. _fx_playback_duration) BEKLİYOR. 0.0 (efekt yoksa/
## efekt AnimatedSprite2D değilse) = eski davranış, hiç bekleme yok.
func _do_melee_swing(direction: Vector2, at_position: Vector2, hold_duration: float = 0.0, is_crit: bool = false) -> void:
	if not icon_sprite:
		return
	var reps: int = max(1, melee_hit_segments)
	## _spawn_slash_fx() efekti "at_position - direction * melee_slash_fx_offset
	## + Vector2(0, -melee_slash_fx_above_offset)" noktasına koyuyor. direction
	## zaten (target.global_position - global_position).normalized() olduğu
	## için (target.global_position - global_position) = direction *
	## hedefe_olan_mesafe eşitliğinden yararlanılıp bu nokta doğrudan bu
	## silahın kendi (Weapon) uzayındaki bir yerel konuma çevrilebiliyor.
	## AYNI iki sabit (melee_slash_fx_offset, melee_slash_fx_above_offset)
	## kullanıldığı için ikon efektle TAM AYNI dünya noktasına gelir - biri
	## değişse bile ikisi birbirinden asla kopmaz.
	var distance_to_target: float = global_position.distance_to(at_position)
	var strike_center: Vector2 = direction * max(0.0, distance_to_target - melee_slash_fx_offset) + Vector2(0, -melee_slash_fx_above_offset)
	var forward: float = deg_to_rad(sprite_forward_angle_deg)

	## Kritik: bıçak saplar / pençe çapraz yırtar / topuz tepeden iner (bkz. weapon_crit_anim.gd) - zikzak yerine.
	if is_crit and WeaponCritAnim.is_melee_kind(_crit_key()):
		if _melee_swing_tween and _melee_swing_tween.is_valid():
			_melee_swing_tween.kill()
		_melee_swing_tween = WeaponCritAnim.play_melee(self, icon_sprite, _crit_key(), direction, Vector2.ZERO, strike_center,
			forward, deg_to_rad(melee_icon_rest_rotation_deg), _icon_base_scale, hold_duration)
		return

	## Zigzag noktaları: saldırı yönüne dik eksende (perp) sırayla sağa/sola
	## kayan noktalar - yaratığın üzerinde bir "Z" çizerek kesiyormuş hissi
	## verir (düz tek ileri-geri yerine). Yukarı ofsetle orantılı küçültüldü.
	var perp: Vector2 = Vector2(-direction.y, direction.x)
	var points: Array[Vector2] = []
	for i in range(reps):
		var side: float = 1.0 if i % 2 == 0 else -1.0
		points.append(strike_center + perp * MELEE_ZIGZAG_SPREAD * side)

	if _melee_swing_tween and _melee_swing_tween.is_valid():
		_melee_swing_tween.kill()

	var tw := create_tween()
	_melee_swing_tween = tw
	var prev_pos: Vector2 = Vector2.ZERO
	for i in range(points.size()):
		var p: Vector2 = points[i]
		var seg_dir: Vector2 = p - prev_pos
		var seg_rotation: float = (seg_dir.angle() - forward) if seg_dir.length() > 1.0 else (direction.angle() - forward)
		var dur: float = 0.12 if i == 0 else 0.09
		tw.tween_property(icon_sprite, "position", p, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(icon_sprite, "rotation", seg_rotation, dur).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		prev_pos = p

	## Efekt(ler) tamamen bitene kadar burada bekle - bkz. yukarıdaki
	## hold_duration yorumu. 0.0 ise (efekt yok/AnimatedSprite2D değil)
	## tween_interval hiç eklenmiyor, davranış eskisiyle birebir aynı.
	if hold_duration > 0.0:
		tw.tween_interval(hold_duration)

	## Kafanın üstündeki dinlenme konumuna dönüş: mesafe büyüdüğü için süre de
	## uzatıldı (0.18 -> 0.26sn), TRANS_SINE + EASE_IN_OUT ile yavaş başlayıp
	## yavaş biten yumuşak bir "ease-ease" kavis çizer, ani durmaz. Rotasyon
	## sabit 0.0'a DEĞİL, bu silahın kendi dinlenme açısına (bkz.
	## melee_icon_rest_rotation_deg - Uzunkılıç/Topuz'da -90°) döner, yoksa
	## her saldırıdan sonra ikon "dik" pozundan çıkıp tekrar yan yatardı.
	tw.tween_property(icon_sprite, "position", Vector2.ZERO, 0.26).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.parallel().tween_property(icon_sprite, "rotation", deg_to_rad(melee_icon_rest_rotation_deg), 0.26).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
