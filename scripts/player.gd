extends CharacterBody2D
const Loc := preload("res://scripts/localization.gd") ## dil desteği: Loc.t / Loc.pct (madde 446)

const AudioBuses := preload("res://scripts/audio_buses.gd")

const PhysicsInterp := preload("res://scripts/physics_interp.gd")
const PaladinDome := preload("res://scripts/paladin_dome.gd") ## Şovalye R: elips alan + havada süzülme
const WallSlideScript := preload("res://scripts/wall_slide.gd")
const IceSlideMath := preload("res://scripts/ice_slide_math.gd") ## buz kayması (madde 680)
const HideBrushScript := preload("res://scripts/hide_brush.gd")
const DungeonWorldScript := preload("res://scripts/dungeon/dungeon_world.gd")
const MapProfilesScript := preload("res://scripts/map_profiles.gd") ## harita seçimi (madde 444)
const IslandSafety := preload("res://scripts/island_safety.gd") ## adada denize / dış adacığa atılma engeli ve geri süzülme
const LevelSpecialCardsScript := preload("res://scripts/level_special_cards.gd") ## madde 367: takas level kartları
const DepthOccludersFeet := preload("res://scripts/depth_occluders.gd")
const BalanceLogScript: GDScript = preload("res://scripts/balance_log.gd")
const LimboScript := preload("res://scripts/limbo.gd") ## madde 438: ruh hâli (level/sandık menüsü)
const LimboFxScript := preload("res://scripts/limbo_fx.gd")
const ManaShieldFxScript := preload("res://scripts/mana_shield_fx.gd")
const ShieldBubbleHitScript := preload("res://scripts/shield_bubble_hit.gd")
const MetaUpgrades: GDScript = preload("res://scripts/meta_upgrades.gd")
const GoldRewardFx := preload("res://scripts/gold_reward_fx.gd")
const DeathBlood := preload("res://scripts/death_blood.gd")
const CameraShakeScript: GDScript = preload("res://scripts/camera_shake.gd")

## Characters 1-6's active skill always lasted 10s with a 20s total cooldown.
## Öykü/Talha/Matthew (7-9) each need their own numbers instead, so the fixed
## duration/cooldown became per-character - see _skill_duration/_skill_cooldown
## and _skill_timing_for(). DEFAULT_* keeps 1-6 behaving exactly as before.
## Silah/yetenek hedef seçiminde görünürlük şartı (bkz. VisionFogScript.can_target).
const VisionFogScript: GDScript = preload("res://scripts/vision_fog.gd")
## Vampir Çocuk: silah çekilme/yarasa yörüngesi formülleri remote_player.gd ile PAYLAŞILIR.
const VampirMath := preload("res://scripts/vampir_math.gd")
const VampirBatSwarmScript: GDScript = preload("res://scripts/vampir_bat_swarm.gd")
## Suriyeli Hadime: sabitler/lanet eğrisi/form görünümü/ceset remote_player.gd ve network_manager.gd ile PAYLAŞILIR.
const HadimeMath := preload("res://scripts/hadime_math.gd")
const CadiMath := preload("res://scripts/cadi_math.gd")
## Shaman R - Elemental Golem: sayılar/klip adları/form görünümü remote_player.gd, ground_shadow.gd ve hud.gd ile PAYLAŞILIR.
const ShamanGolemMath := preload("res://scripts/shaman_golem_math.gd")
## Matthew rework (2026-10-12, madde 98): şimşek kiti - sayılar/formüller/sprite sayfaları remote_player.gd ile PAYLAŞILIR.
const MatthewLightning := preload("res://scripts/matthew_lightning.gd")
## Klip adı kuralları (remote_player.gd ile ortak) ve dükkan/kart ekranı izleyicisi - bkz. o dosyaların üst notları.
const CharAnim := preload("res://scripts/char_anim.gd")
const MineSites := preload("res://scripts/mine_sites.gd")
const MineWorld := preload("res://scripts/mine_world.gd")
const MobileUIScript := preload("res://scripts/mobile_ui.gd")
const KorsanParrotScript := preload("res://scripts/korsan_parrot.gd")
const KelebekRuhuScript := preload("res://scripts/kelebek_ruhu.gd")
const PeriPetScript := preload("res://scripts/peri_pet.gd")
const KirpiPetScript := preload("res://scripts/kirpi_pet.gd")
const SlimePetScript := preload("res://scripts/slime_pet.gd")
const HayaletPetScript := preload("res://scripts/hayalet_pet.gd")
const SlimeRangeRingScript := preload("res://scripts/slime_range_ring.gd")
const EnemyQueryScript := preload("res://scripts/enemy_world/enemy_query.gd")
## Assasin ULTİ (Gölge Hücumu) efektleri - kaster + ağ kopyası aynı yardımcı (2026-10-16).
const AssasinUltFxScript := preload("res://scripts/assasin_ult_fx.gd")
const KORSAN_CHAR_ID := 9 ## Characters.DEFS roster id'si
const ReadingUiWatcher := preload("res://scripts/reading_ui_watcher.gd")
const EventSfx := preload("res://scripts/event_sfx.gd")

const DEFAULT_SKILL_DURATION := 10.0
const DEFAULT_SKILL_COOLDOWN := 20.0
const SKILL_TIMING := {
	## Oakley ULTİ (Can Basma): anında %15 can + sonraki 6sn boyunca saniyede
	## bir kendine/müttefikine can yenileyen tik (bkz. _skill_heal/
	## _process_healer_heal_tick).
	1: {"duration": 6.0, "cooldown": 20.0},
	7: {"duration": 6.0, "cooldown": 60.0}, ## artık kullanılmıyor (eski _skill_heal_aura eşlemesi) ama zararsız
	## #56 DÜZELTME: id 8 (100sn bekleme) eski bir ULTİ zamanlaması kalıntısıydı
	## - Yer Sarsıntısı artık Talon'un TEMEL'i (bkz. SKILL2_TIMING[8], 20sn
	## bekleme), hiçbir karakterin ULTİ'si id 8 değil, bu kayıt kaldırıldı.
	## eski Talon ULTİ (Devleşme, skill id 15) - kullanıcı isteğiyle ("Talon
	## yeni skilleri") TAMAMEN yeni bir kitle değiştirildi, bkz. id 38 (Ayna
	## Formu) aşağıda. Kayıt zararsız olduğu için siliniyor, sadece not
	## bırakılıyor (bkz. bu dosyadaki AYNI desen, ör. id 7).
	15: {"duration": 15.0, "cooldown": 120.0}, ## artık kullanılmıyor (eski Devleşme) ama zararsız
	## Talon ULTİ (Hamle Vuruşu, skill id 38) - kullanıcı isteği: "R ile Q'nun
	## yerini değiştir" (eskiden Ayna Formu buradaydı, bkz. SKILL3_TIMING[37]
	## şimdi orada). "duration" Elara'nın Kalkan Sıçraması'yla (id 31) AYNI
	## desen - sadece kısa hamle penceresi, gerçek kısıt 4sn bekleme.
	## Kullanıcı isteği (2026-09-28, yetenek evrimleri): "Q yeteneğindeki %4 eksik kalkan yenileme özelliğini kaldırıp bekleme
	## süresini 10 saniyeye yükseltiyoruz çünkü geliştirmeye eklenecek" - 4 -> 10 sn (Çevik Hamle evrimi %30 kısaltır).
	## 2026-11-12 DASH YETENEKLERİ E'DE (kullanıcı kararı, KALICI): Talon Hamle Vuruşu (38) -> SKILL2_TIMING. Talon Q artık Silah Salvosu (36).
	36: {"duration": 3.0, "cooldown": 20.0}, ## 15 -> 20 (BALANCE_REV 133: bekleme süre BİTİNCE başlar, CDR ile ~%37 açık kalıyordu); önceki yuvası E
	9: {"duration": 15.0, "cooldown": 120.0}, ## Matthew: up to 15s shield dome (artık R/skill3 - bkz. SKILL3_TIMING notu, kayıt burada da zararsız duruyor)
	## Matthew YENİ Q (Tilki Hücumu, skill id 43, kullanıcı isteği 2026-09-22): anlık bir aksiyon - "duration"
	## Talon'un Hamle Vuruşu'yla (id 38) AYNI desen, sadece kısa bir görsel pencere, gerçek kısıt 8sn bekleme.
	## Kullanıcı isteği (2026-09-28, yetenek evrimleri): "artık düşmanları geri itmiyor ve bekleme süresi 10 saniye olacak" - 8 -> 10.
	43: {"duration": 0.35, "cooldown": 10.0},
	## Şovalye (Paladin): Koruma Baloncuğu - sabit bir süresi YOK, kalkanı
	## (item_shield_hp) tükenene kadar sürer (bkz. _process_paladin_ulti).
	## "duration" burada sadece bir güvenlik tavanı - normal şartlarda hiç
	## dolmaz çünkü _process_paladin_ulti kalkan biter bitmez becerinin
	## kendisini erken bitirip cooldown'a sokuyor.
	## Kullanıcı isteği: bekleme süresi 120sn'ye düşürüldü (eskiden 180sn).
	## 2026-09-25 slot değişimi: Koruma Baloncuğu artık R/skill3 (bkz. SKILL3_TIMING[11]) - bu kayıt zararsız duruyor.
	## (Eski Şovalye Koruma Baloncuğu kaydı - R'de, asıl kayıt SKILL3_TIMING[11] - burada ölüydü; 2026-11-12'de id 11 Elara'nın Q'su oldu.)
	## Elara Q = Gerçek Hasar (id 11; dash/Sıvışma 12 artık E'de): eskiden SKILL2_TIMING'deydi. 2026-10-10: 25 -> 20 sn (kullanıcı isteği).
	11: {"duration": 6.0, "cooldown": 20.0},
	## Şovalye Adam YENİ Q - Kalkan Yenileme + Kışkırtma (id 45, kullanıcı isteği 2026-09-25: "E si yeni Q olacak").
	## Eskiden E/skill2 id 10'du (Melek/Oakley ile paylaşılan id) - Q/skill tablosunda karışmasın diye Şovalye'ye özel
	## yeni id açıldı. Sayılar eski E ile AYNI: 6sn kalkan yenileme, 25sn bekleme (bkz. SOVALYE_KALKAN_YENILEME_COOLDOWN).
	45: {"duration": 6.0, "cooldown": 22.5}, ## 2026-10-10 kullanıcı: "Şovalye adamın yeteneklerinin bekleme süresini %10 azalt" (25 -> 22,5)
	## DÜZELTME (kullanıcı isteği: "Elaranın R ile Q yeteneğinin yerini
	## değiştir") - eskiden Çift Tetik buradaydı (bkz. SKILL3_TIMING[31]
	## şimdi orada), id 12 Kalkan Sıçraması'nın (dash) evi oldu.
	## SONRAKİ DÜZELTME (kullanıcı isteği 2026-09-22: "Elaranın Q yeteneği
	## artık dash atmak yerine... 3 saniye boyunca %60 hareket hızı %50
	## sıvışma ve birimlerin içinden geçebilme... 10 saniye bekleme süresi")
	## - dash TAMAMEN kaldırıldı (bkz. player.gd _skill_elara_evasion),
	## "duration" artık gerçek 3sn'lik buff süresiyle AYNI (ikon aktif
	## çerçevesi buf boyunca doğru görünsün - Oakley'nin Koruyucu Büyü'süyle
	## AYNI desen, bkz. SKILL3_TIMING[39] notu), bekleme 6 -> 10sn.
	## 2026-11-12: Sıvışma (id 12) E'ye taşındı (SKILL2_TIMING[12]). Q'da Assasin Gölge Adımı (id 30): eskiden SKILL2_TIMING'deydi (6 sn
	## görünmezlik + odak, 60 sn bekleme; "Uzun Gölge" evrimi süreyi _evo_timing'de uzatır).
	30: {"duration": 16.0, "cooldown": 60.0}, ## Gölge Adımı: 2026-11-17 görünmezlik 6 -> 16 sn (madde 774; odak 2 sn ayrıca eklenir)
	## DÜZELTME (kullanıcı bildirimi: "assasin çocuğun Q'su oakleyin Q su gibi
	## çalışıyor"): Assasin Çocuk'un ULTİ'si (Gölge Hücumu) eskiden id 5'ti,
	## characters.gd'de "skill": 16 olarak güncellendi (bkz. o dosyadaki
	## yorum) ama bu zamanlama kaydı 5'te unutulmuştu - _skill_timing_for(16)
	## bunu bulamayıp varsayılana (10sn/20sn) düşüyordu. Artık doğru id'de.
	## SONRAKİ DÜZELTME (kullanıcı isteği: "Assasin çocuğun R si ile Q
	## skillinin yerini değiştir") - Gölge Hücumu artık R/skill3'te, bu
	## kayıt SKILL3_TIMING[16]'ya taşındı (bkz. aşağısı), Gölge Adımı'nın
	## (id 30) eski SKILL3_TIMING kaydı da buraya taşındı.
	## 2026-09-30 ("E yeteneği artık Q, Q yeteneği de artık E olsun"): Gölge Adımı (30) SKILL2_TIMING'e taşındı; Q artık
	## Şahin Hamlesi (id 5) - yük tabanlı, standart makineyi kullanmadığı için burada bilerek girdisi YOK.
	## Korsan ULTİ (Patlat, skill id 18): bırakılmış tüm bombaları anında
	## patlatır - "duration" sadece kısa bir görsel/güvenlik penceresi,
	## gerçek kısıt (varsa) bekleme süresi (bkz. _skill_korsan_detonate_all).
	## DÜZELTME (kullanıcı isteği 2026-09-22: "Korsanın Q'sunun bekleme süresini
	## kaldır") - eskiden 20sn'ydi (#39 düzeltmesiyle 30'dan düşürülmüştü), artık
	## 0 - tek gerçek kısıt "BOMBA YOK" kontrolü (elde bomba olmadan tetiklenmez).
	18: {"duration": 0.4, "cooldown": 0.0},
	## DÜZELTME (kullanıcı isteği: "Necromancer in R sini golem çıkarma ile
	## değiştir") - Golem Çağır (id 20) artık R/skill3'te, bu kayıt
	## SKILL3_TIMING[20]'ye taşındı (bkz. aşağısı).
	## Büyücü Kız ULTİ (Büyü Değişimi, skill id 3): kullanıcı isteğiyle eski
	## "Hızlı Ateş" (10sn saldırı hızı buff'ı) TAMAMEN kaldırıldı - artık
	## sadece TEMEL yeteneğin 4 varyasyonu arasında sırayla geçiş yapıyor
	## (bkz. _skill_buyucu_switch_variation, BUYUCU_VARIATION_NAMES). Anlık
	## bir aksiyon olduğu için "duration" sadece kısa bir görsel pencere,
	## kısa "cooldown" ise ULTİ'ye basılı tutup varyasyonları spam'lemeyi
	## önlüyor.
	3: {"duration": 0.25, "cooldown": 1.0},
	## DÜZELTME: Shaman ULTİ (Kalkan Totemi, skill id 26) - bu kayıt eksikti,
	## _skill_timing_for(26) varsayılana (10sn/20sn) düşüyordu, yani totem
	## 60sn değil 20sn'de bir tekrar dikilebiliyordu.
	## DÜZELTME (kullanıcı isteği: "totem bıraktığında yetenek aktifmiş gibi
	## görünmesin, karakterden bağımsız oldukları için gerek yok, skiller
	## direk bekleme süresine girsin") - "duration" artık totemin ömrünü
	## TAKLİT ETMİYOR (eski tasarım: HUD ilerleme halkasını totemle senkron
	## tutmak içindi); atıldığı an zaten cooldown'a geçtiği için (bkz.
	## _enter_shaman_totem_cooldown) bu değer artık hiç kullanılmıyor, 0
	## bırakıldı. Bekleme süresi de 60 -> 45sn (kullanıcı isteği).
	## Kullanıcı isteği (2026-09-29): "E ve R artık yeni Q yeteneği oluyor, Q yeteneği artık E yeteneği olacak" - Kalkan
	## Totemi (26) SKILL2_TIMING'e taşındı; Q artık Saldırı Totemi (27, eski E + eski R'nin alan hasarı, yavaşlatmasız).
	27: {"duration": 0.0, "cooldown": 20.0}, ## 2026-10-21: 45 -> 20 sn (kullanıcı isteği; yük başına, bkz. _shaman_q_recharge_time)
	## DÜZELTME (kullanıcı isteği: "Oakleyin R yeteneği artık boşta kalan Q
	## yeteneği olacak") - Arı Sürüsü (skill id 33): eskiden SKILL3_TIMING[33]
	## idi (R iken), "Bulunduğu konuma 10sn süren bir arı sürüsü salar", 20sn
	## bekleme - sayılar DEĞİŞMEDİ, sadece taşındı.
	33: {"duration": 10.0, "cooldown": 20.0},
	## Vampir Çocuk Q'su (Kan Emme, skill id 40): anlık bir aksiyon - "duration" sadece kısa bir
	## görsel pencere, gerçek kısıt 6sn bekleme (bkz. _skill_vampir_blood_drain).
	## Kullanıcı isteği (2026-09-21): "Vampir çocuk'un Q sunun bekleme süresini 6 saniyeye düşür" (eskiden 8sn).
	40: {"duration": 0.4, "cooldown": 6.0},
	## Suriyeli Hadime Q'su (Lanet Kitabı, id 46): AÇ/KAPA kanal - süresi yok (tekrar basılınca / kalkan yetmeyince
	## biter, bkz. _process_hadime_q). "duration" sadece HUD'un "aktif" çerçevesi dolu görünsün diye büyük bir tavan;
	## bekleme süresi kanal bitince başlar. Standart _activate_skill() HİÇ çağrılmaz (Necro iskeletiyle aynı bypass).
	46: {"duration": 9999.0, "cooldown": HadimeMath.Q_COOLDOWN},
	## Cadı Q'su (Zehirli Duman, id 51): AÇ/KAPA - Hadime Q'suyla aynı düzen (süre tavanı sadece HUD çerçevesi için; standart
	## _activate_skill() hiç çağrılmaz, bkz. _cadi_toggle_q).
	51: {"duration": 9999.0, "cooldown": CadiMath.Q_COOLDOWN},
}
var _skill_duration: float = DEFAULT_SKILL_DURATION
var _skill_cooldown: float = DEFAULT_SKILL_COOLDOWN

## İkinci (temel) yetenek slotu - şimdilik sadece Oakley kullanıyor ("skill2"
## alanı, bkz. characters.gd). Ana "skill" (R tuşu, ulti) sisteminden
## TAMAMEN ayrı kendi durum makinesine sahip (skill2_state/skill2_timer/
## skill2_total_elapsed), böylece ikisi birbirinden bağımsız süre/bekleme
## süresiyle aynı anda farklı aşamalarda olabilir. "skill2" alanı olmayan
## karakterlerde bu makine hiç tetiklenmez (get_skill2_id() 0 döner).
const DEFAULT_SKILL2_DURATION := 5.0
const DEFAULT_SKILL2_COOLDOWN := 15.0
const SKILL2_TIMING := {
	## Oakley + Şovalye (Paladin) TEMEL: Kalkan Yenileme - artık 5sn değil 6sn
	## sürüyor (kullanıcı isteği: "6 saniye boyunca her saniye ... kalkan
	## yenilesin", bkz. _skill_kalkan_yenileme/_process_healer_shield_tick).
	10: {"duration": 6.0, "cooldown": 15.0},
	## Elara TEMEL (Gerçek Hasar). Kullanıcı isteği (2026-09-25): "6 saldırı yerine 6 saniye sürsün", "bekleme süresini
	## 25 saniyeye düşür" - eskiden süresizdi (silah başına 6 hak tükenince biterdi, 9999 güvenlik tavanı), 35sn bekleme.
	## Elara E = Sıvışma (id 12) - 2026-11-12 DASH YETENEKLERİ E'DE (kullanıcı kararı, KALICI); Gerçek Hasar (11) artık Q'da (SKILL_TIMING[11]).
	## "duration" gerçek 3sn'lik buff süresiyle AYNI (ikon aktif çerçevesi doğru görünsün), bekleme 10 sn.
	12: {"duration": ELARA_EVASION_DURATION, "cooldown": 10.0},
	## Matthew TEMEL (Vahşi Hız, id 21): kendine+tilkisine 10sn boyunca %40
	## saldırı hızı + %15 hareket hızı (bkz. _skill_matthew_haste,
	## player_pet.gd _get_speed_mult/_get_attack_speed_mult - tilki tarafı
	## zaten kendi kendine bu id'yi dinliyordu, DÜZELTME (kullanıcı bildirimi:
	## "matthewin E yeteneği kendinde işlemiyor ve onda efektler çalışmıyor"):
	## eksik olan SADECE Matthew'in KENDİSİNE uygulanan kısmıydı).
	## Kullanıcı isteği (2026-09-28, yetenek evrimleri): "etki süresi 6 saniyeye düşecek çünkü geliştirmelere ekleniyor" - 10 -> 6.
	21: {"duration": 6.0, "cooldown": 35.0},
	## Matthew YENİ E "Elektrik Topu" (id 50, 2026-10-12 rework, madde 98): 3 sn top formu, 20 sn bekleme. (Vahşi Hız, id 21, artık
	## hiçbir karakterde yok - kaydı yukarıda zararsız duruyor.) Sayılar matthew_lightning.gd BALL_DURATION / BALL_COOLDOWN ile aynı.
	50: {"duration": 3.0, "cooldown": 20.0},
	## Şovalye Adam Koruma Bariyeri (id 29) - 2026-09-25 slot değişimi ("R si de E olacak"): SKILL3_TIMING'den buraya
	## (sayılar AYNI: 15sn aktif, 60sn bekleme).
	29: {"duration": 15.0, "cooldown": 54.0}, ## 2026-10-10: %10 kısaldı (60 -> 54), bkz. SKILL_TIMING[45]
	## Assasin Çocuk E = Gölge Adımı (id 30) - 2026-09-30 Q/E değişimiyle SKILL_TIMING'den buraya (sayılar AYNI: 6 sn görünmezlik,
	## 60 sn bekleme; "Uzun Gölge" evrimi süreyi _evo_timing'de uzatır). Şahin Hamlesi (id 5, yük tabanlı) artık Q'da ve standart
	## makineyi kullanmadığı için hiçbir tabloda girdisi yok (bkz. _physics_process "skill" dalı, ASSASIN_DASH2_* sabitleri).
	## Assasin E = Şahin Hamlesi (id 5, yük tabanlı - standart makineyi KULLANMAZ, bu kayıt sadece HUD ipucundaki bekleme satırı için: yük başına
	## ASSASIN_DASH2_RECHARGE_TIME). Gölge Adımı (30) 2026-11-12'de Q'ya taşındı (SKILL_TIMING[30]).
	5: {"duration": 0.0, "cooldown": 8.0},
	## eski Talon TEMEL (Yer Sarsıntısı, skill2 id 8) - "Talon yeni skilleri"
	## isteğiyle TAMAMEN yeni bir kitle değiştirildi, bkz. id 36 (Silah
	## Salvosu) aşağıda. Kayıt zararsız olduğu için siliniyor, not bırakılıyor.
	8: {"duration": 1.0, "cooldown": 20.0}, ## artık kullanılmıyor (eski Yer Sarsıntısı) ama zararsız
	## Talon TEMEL (Silah Salvosu, skill2 id 36): "3sn boyunca tüm silahlar
	## dışa dönük dönüp saldırır, %200 saldırı hızı kazanır" (bkz. _skill_
	## talon_weapon_salvo). "duration" gerçek 3sn'lik dönüş süresiyle birebir
	## eşleşiyor.
	## Talon E = Hamle Vuruşu (id 38) - 2026-11-12 DASH YETENEKLERİ E'DE (kullanıcı kararı, KALICI); Silah Salvosu (36) artık Q'da (SKILL_TIMING[36]).
	## "duration" atılış süresiyle AYNI sabit (fx_talon_dash.gd de okur), bekleme 10 sn (2026-09-28 evrimler: Q 4 -> 10 sn).
	38: {"duration": TalonFormationMath.DASH_TIME, "cooldown": 10.0},
	## Büyücü Kız TEMEL'inin 4 varyasyonu (bkz. BUYUCU_VARIATION_SKILL2_IDS/
	## _buyucu_try_activate_variation) - standart skill2_state makinesini
	## KULLANMIYORLAR (her varyasyon kendi bekleme sayacını, get_skill2_id()'nin
	## dinamik döndüğü id'ye göre BURADAN okuyor), Korsan/Necromancer'ın
	## şarj-tabanlı TEMEL'leriyle AYNI mimari desen.
	22: {"duration": 0.35, "cooldown": 4.0}, ## Varyasyon 1: Arcane Lanet
	23: {"duration": 0.5, "cooldown": 35.0}, ## Varyasyon 2: Don Nova (2026-10-04: 30 -> 45; 2026-10-10 Büyücü buff: 45 -> 35)
	24: {"duration": 15.0, "cooldown": 30.0}, ## Varyasyon 3: Hortum (2026-10-04: 45 -> 30)
	25: {"duration": 3.0, "cooldown": 75.0}, ## Varyasyon 4: Meteor Patlaması (2026-10-10 Büyücü buff: kanal 5 -> 3 sn, bekleme 120 -> 75)
	## Shaman E = Kalkan Totemi (id 26) - 2026-09-29 slot değişimiyle SKILL_TIMING'den buraya (sayılar AYNI, bkz. SKILL_TIMING[27]
	## üstündeki notlar: "duration" kullanılmıyor, 45sn bekleme). Saldırı Totemi (27) artık Q'da.
	26: {"duration": 0.0, "cooldown": 45.0},
	## Necromancer E = Kemik Okçusu (id 20, kit 2026-11-16): ruh (NecroArmyMath.ARCHER_SOUL_COST) + kısa bekleme, standart skill2_state
	## makinesi; ruh/okçu sınırı ön kontrolü _activate_skill2 başında (_necro_can_summon). Bekleme = NecroArmyMath.ARCHER_COOLDOWN.
	20: {"duration": 0.0, "cooldown": 0.2},
	## Vampir Çocuk TEMEL (Yarasa Formu, skill2 id 41): 5sn dönüşüm, ardından 22sn bekleme -
	## standart skill2_state makinesini kullanır (bkz. _skill_vampir_bat_form/_end_skill2_effects).
	41: {"duration": 5.0, "cooldown": 22.0},
	## Suriyeli Hadime TEMEL (Kara Delik, id 47 - 2026-09-25 ikinci istekle "Kara Büyü"nün yerine): 6 sn duran kara delik,
	## 18 sn bekleme (proje kuralı: bekleme aktif süre bitince başlar) - standart skill2 makinesi.
	47: {"duration": HadimeMath.HOLE_DURATION, "cooldown": HadimeMath.HOLE_COOLDOWN},
	## Cadı TEMEL (Uçan Süpürge, id 52): 8 sn süpürgede, 20 sn bekleme - standart skill2 makinesi (bitiş _end_skill2_effects).
	52: {"duration": CadiMath.E_DURATION, "cooldown": CadiMath.E_COOLDOWN},
}
var _skill2_duration: float = DEFAULT_SKILL2_DURATION
var _skill2_cooldown: float = DEFAULT_SKILL2_COOLDOWN

## ---------- Üçüncü aktif yetenek slotu (skill3, R tuşu) ----------
## Motor değişikliği (kullanıcı isteği: Shaman'ın 3 BAĞIMSIZ totem yeteneği
## var, her biri kendi 60sn'sinde) - eskiden bir karakterin en fazla 2
## bağımsız soğuma süreli aktif yeteneği olabiliyordu (skill=ulti/Q,
## skill2=temel/E - bkz. game_manager.gd _setup_input_actions). Büyücü Kız'ın 4
## varyasyonu TEK slotu (skill2) paylaşıyor, o yüzden Shaman'a uymuyor (3
## totemin HEPSİ aynı anda aktif/kendi bekleme süresinde olmalı). Bu üçüncü
## slot skill/skill2 ile BİREBİR simetrik, genel bir motor özelliği olarak
## eklendi - "skill3" alanı olmayan karakterlerde get_skill3_id() 0 döner,
## hiçbir ek UI/tuş görünmez (bkz. hud.gd/game_manager.gd).
const SKILL3_TIMING := {
	## (Shaman'ın eski R'si Alan Saldırı Totemi (id 28) 2026-09-29'da Saldırı Totemi'ne (Q, id 27) birleştirildi.)
	## Shaman YENİ R - Elemental Golem (id 49 = ShamanGolemMath.R_SKILL_ID, 2026-09-30): 20 sn form, standart skill3 makinesi
	## (süre dolunca _end_skill3_effects formu bitirir). Bkz. dosya sonundaki "SHAMAN: ELEMENTAL GOLEM" bloğu.
	49: {"duration": ShamanGolemMath.DURATION, "cooldown": ShamanGolemMath.COOLDOWN},
	## DÜZELTME (kullanıcı isteği: "Elaranın R ile Q yeteneğinin yerini
	## değiştir") - eskiden Kalkan Sıçraması buradaydı (bkz. SKILL_TIMING[12]
	## şimdi orada), id 31 artık Çift Tetik'in (bkz. player.gd
	## _skill_elara_double_fire) yeni evi - "duration" gerçek buff süresiyle
	## birebir eşleşiyor, 120sn bekleme.
	## Kullanıcı isteği (2026-09-24 denge turu): süre 25sn -> 15sn (hasar %60 aynı kaldı).
	31: {"duration": 15.0, "cooldown": 100.0}, ## 2026-10-10: 120 -> 100 sn (kullanıcı isteği)
	## DÜZELTME (kullanıcı isteği: "Assasin çocuğun R si ile Q skillinin
	## yerini değiştir") - eskiden Gölge Adımı (id 30) buradaydı (bkz.
	## SKILL_TIMING[30] şimdi orada), id 16 artık Gölge Hücumu'nun
	## (bkz. player.gd _skill_assasin_dash) yeni evi.
	## Kullanıcı isteği (2026-09-24 denge turu): Gölge Hücumu artık 25 hedeflik bir zincir değil, 10sn süren bir
	## saldırı penceresi (bkz. _skill_assasin_dash) - "duration" o pencerenin kendisi.
	## Kullanıcı isteği (2026-10-16): "ultisi bundan sonra 10 saniye bekleme süresine sahip olsun ve sadece kendi görüş açısındaki
	## yaratıklara en fazla 20 kez olacak şekilde vursun" - bekleme 90 -> 10 sn; 10 sn'lik pencere artık sadece güvenlik tavanı,
	## zincir ASSASIN_DASH_MAX_HITS çarpışta biter.
	## Kullanıcı isteği (2026-11-06): bekleme 10 -> 18 sn, en fazla 20 -> 15 çarpış (temel tempoyla ~3,3 sn), hasar %300 -> %450.
	16: {"duration": 10.0, "cooldown": 18.0},
	## Melek ULTİ (Kutsal Korku, id 32) - 2026-10-11 rework: "duration" = havalanma (hareket kilidi + kanat FX, tek kaynak
	## fx_melek_ascend.gd LIFE); korku/yavaşlatma (5sn) enemy.gd'nin kendi sayaçlarında ayrıca tutulur.
	32: {"duration": MELEK_R_ASCEND_TIME, "cooldown": 120.0},
	## Şovalye Adam Koruma Baloncuğu (id 11) - 2026-09-25 slot değişimi ("Q su R olacak"): SKILL_TIMING[11]'den buraya.
	## "duration" sadece güvenlik tavanı; gerçek bitiş kalkan tükenince (bkz. _process_paladin_ulti).
	11: {"duration": 60.0, "cooldown": 108.0}, ## 2026-10-10: %10 kısaldı (120 -> 108), bkz. SKILL_TIMING[45]
	## DÜZELTME (kullanıcı isteği: "Oakleyin R yeteneği artık boşta kalan Q
	## yeteneği olacak") - Arı Sürüsü (eskiden burada, id 33) Q'ya taşındı
	## (bkz. SKILL_TIMING[33] şimdi orada). Yeni R (Koruyucu Büyü, id 39):
	## "... aktif kalır... (60 saniye bekleme süresi)" - kullanıcı isteği; süre
	## ilk istekte 8 yazılmıştı, kullanıcı düzeltmesiyle (2026-09-20) 10sn oldu.
	## 2026-10-18 (madde 266): id 39 artık HAYAT AĞACI - "duration" ağacın ayakta kaldığı süreyle (OakleyTree.DURATION) AYNI
	## sabite bağlı, ikon "aktif" çerçevesi ağaç dururken görünsün. Bekleme 60 sn aynı kaldı.
	39: {"duration": OakleyTree.DURATION, "cooldown": 60.0},
	## Kullanıcı isteği: Korsan'ın yeni 3. yeteneği (Bombardıman, id 34) -
	## "etrafındaki büyük bir alana 8 saniye boyunca bombardımana alır, her
	## saniye %150 saldırı gücü kadar hasar verir." Standart skill3_state
	## makinesi KULLANILIYOR (Büyücü/Necromancer'ın aksine basit, sabit süreli
	## bir kanal) - "duration" gerçek 8sn'lik bombardıman süresiyle birebir
	## eşleşiyor (bkz. KORSAN_BOMBARDMENT_DURATION, _skill_korsan_bombardment).
	## Kullanıcı isteği (2026-09-27): "korsanın ultisinin bekleme süresini 90 saniye yap" (eskiden 40).
	34: {"duration": 8.0, "cooldown": 90.0},
	## Talon'un yeni 3. yeteneği (Ayna Formu, skill3 id 37) - kullanıcı isteği:
	## "R ile Q'nun yerini değiştir" (eskiden Hamle Vuruşu buradaydı, bkz.
	## SKILL_TIMING[38] şimdi orada). "15sn boyunca her silahının bir aynalı
	## kopyası belirir" (bkz. _skill_talon_mirror_form), 120sn bekleme.
	37: {"duration": 15.0, "cooldown": 120.0},
	## Necromancer ULTİ = Ölüler Ordusu (id 44, kit 2026-11-16): ordu anında çıkar, kendi süresi player.gd _process_necro_army'de
	## (10 / R2 ile 15 sn) - buradaki süre yalnız HUD aktiflik çerçevesi. Bekleme = NecroArmyMath.ARMY_COOLDOWN.
	44: {"duration": 0.0, "cooldown": 60.0},
	## DÜZELTME (kullanıcı isteği 2026-09-22: "Matthew'in yeni skili... kalkan yeteneğini R'ye yerleştir") -
	## Feda Kalkanı (id 9) artık R/skill3'te, bu kayıt SKILL_TIMING[9]'dan buraya taşındı (sayılar AYNI:
	## en fazla 15sn'lik kalkan çemberi, 120sn bekleme).
	9: {"duration": 15.0, "cooldown": 120.0},
	## Vampir Çocuk ULTİ (Kan Yarasaları, skill3 id 42; madde 857): 20 sn aktif, elle kapatılamaz, sonra 90 sn bekleme -
	## standart skill3 makinesi. Bedel kalkan yerine saniyede candır (bkz. _vampir_process_bats).
	42: {"duration": 20.0, "cooldown": 90.0},
	## Suriyeli Hadime ULTİ (Karabasan, id 48): 15 sn form, 100 sn bekleme - standart skill3 makinesi (bitiş
	## _end_skill3_effects -> _end_hadime_nightmare).
	48: {"duration": HadimeMath.R_DURATION, "cooldown": HadimeMath.R_COOLDOWN},
	## Cadı ULTİ (İksir Çantası, id 53): YÜK tabanlı (5 yük, yük başına 8 sn) - standart makine kullanılmaz (bkz.
	## _cadi_try_throw); bu giriş sadece ipucundaki bekleme süresi için.
	53: {"duration": 0.0, "cooldown": CadiMath.R_RECHARGE},
}
var _skill3_duration: float = DEFAULT_SKILL2_DURATION
var _skill3_cooldown: float = DEFAULT_SKILL2_COOLDOWN

## ---------- Şovalye (Paladin): Koruma Baloncuğu + Kışkırtma ----------
## paladin_zone_active/paladin_zone_radius dışarıdan (enemy.gd, enemy_
## projectile.gd) okunuyor - "player" node'unda bu iki alan varsa ve
## paladin_zone_active true ise, o yarıçapın içine hiçbir yaratık/menzilli
## saldırı giremiyor (bkz. enemy.gd _physics_process min_separation,
## enemy_projectile.gd _physics_process).
var paladin_zone_active: bool = false
var paladin_zone_radius: float = 0.0

var _paladin_movement_locked: bool = false
## #28 DÜZELTME: multiplayer'da ESC menüsü artık get_tree().paused KULLANMIYOR
## (bkz. main.gd _toggle_pause notu - tüm sahne ağacını durdurmak host'ta
## simülasyonu HERKES için dondurüyordu). Bunun yerine SADECE menüyü açan
## oyuncunun kendi karakteri bu bayrakla hareketsiz bırakılıyor.
var _menu_input_locked: bool = false

## ---------- Chat ----------
## Kullanıcı isteği: "enter tuşuna basarak mesaj yazabiliriz" - chat kutusu
## odaktayken true, hud.gd tarafından set edilir. _menu_input_locked'ın
## AKSİNE (o SADECE hareketi kilitler, yetenek/kalkan modu tuşları hâlâ
## çalışır - Şovalye'nin Koruma Baloncuğu gibi "hareketsiz ama yetenek
## kullanabilir" durumlar için bilerek öyle) bu bayrak hareketi VE yetenek
## tuşlarını (Q/E/R) birlikte kilitler - yoksa mesaj içindeki harfler (ör.
## "q", "e", "r") yanlışlıkla yetenek tetikleyebilirdi.
var is_chat_typing: bool = false

## ---------- Dükkan / envanter açıkken yetenek tuşları ----------
## Kullanıcı bildirimi (2026-10-08): "dükkan açıkken joystick kullanan insanlar hala yetenek kullanabiliyor... bir tuş hem seçme tuşu
## hem skill tuşu olduğu için market açıkken o tuşa basmak o skili de tetikler". Kök neden: yetenekler `Input.is_action_just_pressed`
## okur (global bayrak - bir ekranın set_input_as_handled'ı onu durdurmaz) ve dükkanlar oyunu DURAKLATMADIĞI için (hareket zaten
## `_reading_filter_input` ile kilitli) yetenek girişi hiç süzülmüyordu; seyyar satıcıda `is_in_merchant_zone` kilidi tesadüfen koruyordu,
## demirci/envanter/mini dükkanda koruma YOKTU. Artık kayıtlı engelleyici panel (GameManager.register_blocking_panel: seyyar satıcı,
## demirci, mini dükkan, envanter) ya da açık okuma ekranı varken yetenek tuşları oyuna gitmez. KUYRUK: ekran kapanırken basılan tuş
## (örn. kapat düğmesi aynı zamanda yetenek tuşuysa) aynı karede yeteneği tetiklemesin diye kapanıştan sonra kısa süre daha kilitli kalır.
## Her fizik karesinde `_refresh_ui_skill_block` ile yenilenir (tuşa basılmasa da), kontrol `_skill_keys_blocked`.
const UI_SKILL_BLOCK_TAIL_MSEC := 150
var _ui_skill_block_until_msec: int = 0


func _refresh_ui_skill_block() -> void:
	if _reading_screen_open or GameManager.is_any_blocking_panel_open():
		_ui_skill_block_until_msec = Time.get_ticks_msec() + UI_SKILL_BLOCK_TAIL_MSEC


## Yetenek tuşları (Q/E/R/F ve kumanda karşılıkları) şu an oyuna iletilmemeli mi? (sohbet yazımı ya da açık dükkan/envanter)
func _skill_keys_blocked() -> bool:
	return is_chat_typing or is_stunned or Time.get_ticks_msec() < _ui_skill_block_until_msec or _matthew_q_dashing \
			or GameManager.run_surrendered ## is_stunned: Minotaur savrulması sersemliği (apply_stun); teslimden sonra yetenek yok (madde 540)
var _chat_bubble: Node2D = null

## hud.gd (yerel mesaj gönderildiğinde) VE network_manager.gd
## (broadcast_chat_message RPC alıcı tarafta - başka bir oyuncu bu KARAKTER
## host/tek-oyunculu bağlamında "yerel" oyuncuysa, bkz. main.gd) tarafından
## çağrılır.
func show_chat_bubble(text: String) -> void:
	if _chat_bubble and _chat_bubble.has_method("show_message"):
		_chat_bubble.show_message(text)

## ---------- Ev içi (house interior) ----------
## Kullanıcı isteği: "eve çok yaklaşınca F'ye basarak içeri girilsin,
## içerideyken yaratıklar saldıramamalı" - true iken oyuncu "ev içinde"
## sayılır: enemy.gd _find_closest_target_player() bu bayrağı is_invisible_now
## ile AYNI şekilde kontrol edip oyuncuyu hedef listesinden tamamen çıkarıyor
## (yaratıklar ona doğru yürümüyor/saldırmıyor/mermi atmıyor), enemy_spawner.gd
## da bu bayrak açıkken yeni yaratık üretmeyi durduruyor - bkz.
## house_interior.gd (giriş/çıkış tetikleyicisi).
var is_indoors: bool = false

## ---------- Zindan (madde 373, scripts/dungeon/) ----------
## Oyuncu bir zindanın içindeyse zindan kimliği (dungeon_defs.gd), değilse "". is_indoors'tan FARKLI: zindandaki oyuncu yaratıkların hedefidir
## (yalnız AYNI zindandakilerin - C++ EnemyWorld bölge kuralı); dış dünya görselleri/sesleri (gün-gece katmanı, bulut, yağmur/şimşek, akarsu) susar.
## Ağa main.gd durum anlık görüntüsü "in_dungeon" ile gider (remote_player.gd). Giriş/çıkış: dungeon_manager.gd.
var in_dungeon: String = ""


## Yeraltı haritası (madde 444: profilde "hava" kapalı, ör. Kadim Derinlikler) baştan sona yeraltı: dış hava/gün ışığı yok. Bir kez okunur.
var _map_underground: int = -1


func is_underground_now() -> bool:
	if _map_underground < 0:
		_map_underground = 0 if MapProfilesScript.feature("hava") else 1
	return in_dungeon != "" or _map_underground == 1


## Hareket/ışınlanma sınırı: zindandaysa zindanın dikdörtgeni, değilse oyun alanı (GameManager.get_map_world_rect).
func play_bounds() -> Rect2:
	if in_dungeon != "":
		return DungeonWorldScript.rect_of(in_dungeon)
	return GameManager.get_map_world_rect()
## Açılış (madde 313, house_interior.gd place_player_for_intro): evde koltukta OTURARAK başla - doluyken ride_<yön> (oturuşun son
## karesi, cadı süpürgesiyle ortak klip; ağdan klip adıyla gider) oynar; ilk hareket boşaltır (kalkar).
var intro_seat_face: String = ""


## ---------- Seyyar Satıcı güvenli bölgesi ----------
## Kullanıcı isteği: "Dükkanın olduğu alanda ... bir alan olur ... oyuncular
## o bölgeye girince yaratıklar tarafından görünmez olurlar ... Bariyerin
## içindeyken silahlar çalışmaz. Yaratıklar bariyerin içine giremezler." -
## is_indoors ile BİREBİR AYNI desen (enemy.gd _find_closest_target_player()
## bu bayrağı da kontrol edip oyuncuyu hedef dışı bırakır, bkz. o dosyadaki
## yorum) ama AYRI bir bayrak: is_indoors'un kendi (ev'e özel) anlamına/
## davranışına DOKUNULMUYOR, ikisi bağımsız çalışıyor. bkz.
## traveling_merchant.gd (giriş/çıkış tetikleyicisi - oyuncunun kendi
## _physics_process'i GameManager.merchant_zone_active/pos/radius'a göre
## mesafe kontrolü yapıp bunu ayarlıyor).
var is_in_merchant_zone: bool = false

func is_in_merchant_zone_now() -> bool:
	return is_in_merchant_zone


## Şovalye'nin kalkan baloncuğu gibi tamamen YAKINLIK bazlı - F'ye basmaya
## gerek yok, sınırı geçince otomatik açılır/kapanır. SADECE durum
## DEĞİŞİMİNDE (girerken/çıkarken) set_combat_active() çağrılır, her karede
## değil - gereksiz process_mode toggling'inden kaçınmak için.
func _process_merchant_zone_state() -> void:
	var should_be_in_zone: bool = GameManager.merchant_zone_active \
			and global_position.distance_to(GameManager.merchant_zone_pos) <= GameManager.MERCHANT_ZONE_RADIUS
	if should_be_in_zone == is_in_merchant_zone:
		return
	is_in_merchant_zone = should_be_in_zone
	set_combat_active(not is_in_merchant_zone)


## ---------- Güvenli alanda ZAMAN DONAR (madde 325, 2026-10-20) ----------
## Kullanıcı: "demirciye veya seyyar satıcının koruma alanına girince kalkan ve can yenilenmeyecek, yetenekler ve ruhani yetenekler v.b.
## bekleme süresi devam etmeyecek (zaman donmuş gibi) - insanlar güvenli alanı abuse etmesin" (koruma ücreti kalktı, yerine bu geldi).
## Güvenli alan = seyyar satıcının koruma bölgesi (`is_in_merchant_zone`) + demirci iç mekanı (ev DEĞİL: `HouseSiege.in_smithy`).
## Donanlar (hepsi yalnız BU makinenin oyuncusu - sağlık/bekleme zaten sahibinde yürür): can/kalkan yenilenmesi (`_rdelta`), Q/E/R + ruhani
## + yük dolumu + eşya bekleme sayaçları (`_rdelta`, `_cd_delta`), `heal`/`heal_shield` (evcil, dost, totem, pasifler hiçbir şey basmaz).
## Donmayanlar: yetenek/buff AKTİF süreleri (hareketi kilitleyen kanal/ulti takılı kalmasın), hasar (yanma/kanama).
func is_safe_zone_frozen() -> bool:
	return in_limbo or is_in_merchant_zone or HouseSiege.in_smithy(self)


## ---------- RUH HÂLİ (madde 438, 2026-11-07) ----------
## Level kartı / pazar / sandık akışı boyunca main.gd _refresh_limbo çağırır. Oyuncu düğümü PROCESS_MODE_DISABLED olur: _process/_physics_process
## durur (Q/E/R bekleme + AKTİF süreler, buff, pasif, yenilenme, form - hepsi kaldığı yerde), fizikten çıkar (toplama/çarpışma yok). Hasar/CC/itme/
## can-kalkan kapalı (take_damage, apply_stun, apply_knockback_force, apply_enemy_burn, heal - is_safe_zone_frozen). Silahlar gizlenir; sprite
## ALWAYS kalır (okuma klibi oynar, ReadingUiWatcher), mavi ruh görseli limbo_fx.gd. Dünyadaki yetenek düğümleri limbo.gd'de donar.
## DİKKAT: get_tree().create_timer(...) ile süre tutan yetenek kodu bu donmayı GÖRMEZ (sahne ağacı zamanlayıcısı süreç modundan bağımsız) - yeni
## süreli yetenek yazarken delta sayacı kullan.
var in_limbo: bool = false
var _limbo_prev_pm: int = Node.PROCESS_MODE_INHERIT
var _limbo_prev_anim_pm: int = Node.PROCESS_MODE_INHERIT


func is_in_limbo_now() -> bool:
	return in_limbo


func set_limbo(on: bool) -> void:
	if on == in_limbo:
		return
	in_limbo = on
	if on:
		velocity = Vector2.ZERO
		_knockback_velocity = Vector2.ZERO
		if has_method("clear_input_state"):
			call("clear_input_state")
		_limbo_prev_pm = int(process_mode)
		process_mode = Node.PROCESS_MODE_DISABLED
		for w in owned_weapon_nodes:
			if is_instance_valid(w):
				w.visible = false
				if w.get("continuous_beam") == true and w.has_method("_end_beam"):
					w._end_beam()
		if is_instance_valid(anim):
			_limbo_prev_anim_pm = int(anim.process_mode)
			anim.process_mode = Node.PROCESS_MODE_ALWAYS ## okuma klibi (ya da formun son karesi) oynasın
			LimboFxScript.attach(self, anim)
		return
	process_mode = _limbo_prev_pm as Node.ProcessMode
	LimboFxScript.detach(self)
	for w in owned_weapon_nodes:
		if is_instance_valid(w):
			w.visible = not is_in_merchant_zone ## satıcı bölgesinde set_combat_active zaten gizli tutar
	## Menüden dönen oyuncu hemen hareket edebilsin: okuma pozunun "kapanınca bir süre daha" uzantısı burada beklenmez.
	_reading_release_token += 1
	_finish_reading()
	if is_instance_valid(anim):
		anim.process_mode = _limbo_prev_anim_pm as Node.ProcessMode


## Güvenli alanda donan sayaçlar için süre: donukken 0, değilse `delta`.
func _rdelta(delta: float) -> float:
	return 0.0 if is_safe_zone_frozen() else delta


## Q/E/R makinesi için: yalnız "cooldown" (bekleme) donar; "active" süre akmaya devam eder.
func _cd_delta(state: String, delta: float) -> float:
	return 0.0 if state == "cooldown" and is_safe_zone_frozen() else delta


## PASİFLER + EVCİL HAYVAN (madde 327, kullanıcı: "o esnada pasifler ve petler hala çalışıyor çalışmamalıydı"): güvenli alanda
## karakter pasifleri (`_process_character_passive` hiç çalışmaz), öldürme pasifleri (Altın Avcısı, Necro ruhu, Savaş Şevki, eşya öldürme sayaçları),
## Kirpi/Kelebek/Peri/Papağan/köpek, totemler ve Necro kafatası DURUR. Yeni bir pasif/evcil mantığı eklersen `is_safe_zone_frozen()`
## kapısını koy (sayaç ise `_rdelta`). Sürekli stat verenler (Elara seviye hızı, Cadı şans tılsımı, Şovalye direnci...) süre işlemediği için etkilenmez.
## Donarken kapanması gereken görsel durumlar burada: Matthew'in yıldırım izi çizilmez/değmez (momentum donuk kalır, çıkınca devam).
func _quiet_passives_in_safe_zone() -> void:
	if GameManager.selected_char_id == 3 and is_instance_valid(_matthew_trail) and int(_matthew_trail.get("level")) != 0:
		_matthew_trail.set("level", 0)


## Güvenli alan simgesi (bar üstü kum saati, overhead_bar.gd): durum DEĞİŞİNCE bar bilgilendirilir (her karede çağrılır, ucuz).
var _safe_zone_icon_on: bool = false


func _sync_safe_zone_icon() -> void:
	var frozen: bool = is_safe_zone_frozen()
	if frozen == _safe_zone_icon_on:
		return
	_safe_zone_icon_on = frozen
	if overhead_bar != null:
		overhead_bar.set_time_frozen(frozen)


## Ölü/yerde yatan oyuncunun yetenek BEKLEME sayaçları akmaya devam eder (madde 325, kullanıcı: "oyuncular ölünce yetenekler dolmuyor, o
## dolabilir"). Sadece bekleme + yük dolumu (standart Q/E/R makinesinin "cooldown" dalı + yük/dolum sayaçları); aktif süreler donuk kalır
## (diriltilince kaldığı yerden devam eder), ruhani F bekleme sayacı `_process_spirit`in ölü dalında ilerler.
func _process_cooldowns_while_down(delta: float) -> void:
	var d: float = _rdelta(delta)
	if d <= 0.0:
		return
	if skill_state == "cooldown":
		_process_skill(d)
	if skill2_state == "cooldown":
		_process_skill2(d)
	if skill3_state == "cooldown":
		_process_skill3(d)
	_process_shaman_q_charges(d)
	_process_assasin_dash2_charges(d)
	_process_necro_skeleton_cooldown(d)
	_tick_korsan_recharge(d)
	_tick_buyucu_cooldowns(d)
	if _is_cadi():
		_tick_cadi_r_recharge(d)


## bkz. main.gd _toggle_pause() / pause_menu.gd - ESC menüsü açılıp
## kapanırken LOKAL oyuncunun hareketini kilitler/serbest bırakır.
func set_menu_input_locked(locked: bool) -> void:
	_menu_input_locked = locked or GameManager.run_surrendered ## teslimden sonra ESC menüsünü kapatmak kilidi açmaz (madde 540)
var _paladin_barrier_instance: Node2D = null
## %55 küçültüldü (280 -> 126, bkz. kullanıcı isteği). Bilerek TEK bir sabit
## üzerinden yönetiliyor: bu değer HEM baloncuğun çizim yarıçapını (fx_
## paladin_barrier.gd'ye aktarılır) HEM DE gerçek engelleme/kalkan-saldırısı
## mesafesini (enemy.gd min_separation) belirliyor - ikisi aynı sayıdan
## geldiği için görünen boyut ile gerçek sınır HER ZAMAN birebir eşleşmeye
## devam eder (bkz. az önce düzeltilen "2 kat büyük görünüyor" bugu; sadece
## görsel bir ölçek çarpanı eklemek o bugu geri getirirdi).
const PALADIN_ULTI_ZONE_RADIUS := 126.0
const PALADIN_ULTI_RANGE_MULT := 1.3
## Kullanıcı isteği: "şovalye adamın kalkan baloncuğunun hasar azaltmasını
## %90'dan %95'e yükselt" - eskiden 0.2 (metinlerde yanlışlıkla "%90" yazsa
## da GERÇEKTE %80 azaltıyordu) idi, artık gerçekten %95 azaltıyor.
## SONRAKİ TUR (kullanıcı isteği: "şovalye adamın ultisi açıkkenki hasar
## azaltmasını %95'ten %90'a düşür"): 0.05 (%95 azaltım) -> 0.10 (%90 azaltım).
## SONRAKİ TUR (kullanıcı isteği: "şovalye adamın kalkan baloncuğunun hasar
## azaltımını %95'e yükselt (eğer zaten %95 se %97 ye yükselt)"): kod o an
## %90'daydı (0.10, yukarıdaki notun sonucu), yani "%95'e" dalı geçerli oldu:
## 0.10 -> 0.05. Bu sabit hem take_damage()'daki kalkan-havuzu maliyetini hem
## take_paladin_barrier_damage()'daki baloncuk hasarını yönetiyor (başka kopyası
## yok) - characters.gd skill_desc'teki "%95" metni buna bağlı, birlikte tut.
## SONRAKİ TUR (2026-10-17, kullanıcı isteği: "şovalye adamın ultisi alınan hasarı %92 azaltsın"): 0.05 -> 0.08 (%92 azaltım);
## characters.gd skill3_desc "%92" ve testteki beklenen değer birlikte güncellendi.
const PALADIN_ULTI_SHIELD_COST_MULT := 0.08 ## kalkanın aldığı hasar %92 azalır
const PALADIN_TAUNT_RADIUS := 500.0
## Kullanıcı isteği: "şovalye adamın E yeteneğini aktifleştirdiğinde etrafındaki
## yaratıkların agrosunu 5 saniye boyunca kendine çekmelidir" - E (skill2 id 10,
## Kalkan Yenileme) kendi 6sn'lik kalkan yenilemesine EK olarak bu süreyle
## kışkırtır (bkz. _skill_kalkan_yenileme/_skill_paladin_taunt).
const PALADIN_TAUNT_DURATION := 5.0

@export var speed: float = Characters.BASE_MOVE_SPEED ## genel hız ayarı: 300'den %20 düşürülüp, kullanıcı isteğiyle %5 artırıldı (240 -> 252) - artık Characters.BASE_MOVE_SPEED'ten okunuyor (remote_player.gd ile PAYLAŞILAN tek kaynak, bkz. oradaki not)
@export var max_health: float = 100.0
@export var pickup_range: float = 60.0

## Newer build-crafting stats picked up from level-up cards.
var exp_gain_percent: float = 0.0  ## 0.15 = +15% XP from every orb
## Her 1 şans puanı yaratıkların "birşey düşürme" ihtimalini +%1 arttırır
## (bkz. enemy.gd _drop_gold/_drop_food - artık ÇARPAN değil DÜZ toplama).
## Kullanıcı isteğiyle "Şans" kartı artık +1 (eskiden +0.075) veriyor.
var luck: float = 0.0
## Kullanıcı isteği (2026-09-21): "level atlama kartlarında menzili ve toplama mesafesini %lik olarak göster" - iki stat da artık GERÇEKTEN
## yüzdesel (kartta yazan yüzde = uygulanan yüzde): weapon_range_bonus = KESİR (0.12 = +%12), her silahın taban menzilinin (yakıncılarda
## MELEE_RANGE_BONUS_FACTOR kadar payı) ve bomba yarıçapının üstüne çarpan olarak biner; pickup_range_percent de taban toplama mesafesinin.
var weapon_range_bonus: float = 0.0 ## KESİR: her silahın attack_range'ine +%X (bkz. weapon.gd set_range_bonus)
## Kart kaynaklı ham sıyrılma şansı en fazla %60 olabilir (bkz.
## DODGE_CHANCE_CAP) - bunu AŞAN kart puanları DÜZELTME (zırh kaldırıldı):
## eskiden zırha dönüşen taşma artık basitçe boşa gidiyor (bkz. apply_upgrade
## "dodge" dalı). DÜZELTME (2026-09-24): kalkan modu/Deri Çizme hareket bonusu
## artık bu cap'in DIŞINDA değil - tüm stat kaynakları take_damage'da birlikte
## kırpılır, sadece yetenekler (Elara Q) üstüne çıkabilir (bkz. effective_dodge).
## 2026-10-10 (kullanıcı: "sınırı %40'a düşürüp Rüzgâr Yürüyen Çizmeleri ile %50 olabilmesini sağla"): genel sınır 0,6 -> 0,4; çizmelerle 0,5 (dodge_cap()).
## Ham değer (dodge_chance) artık eklenirken 1,0'da kırpılır, sınır KULLANIMDA uygulanır (take_damage) - sınır eşyayla değişebildiği için.
const DODGE_CHANCE_CAP := 0.4
const DODGE_CHANCE_CAP_BOOTS := 0.5
var dodge_chance: float = 0.0      ## 0-1 chance to fully evade incoming damage

## Yeni stat: "Bekleme Süresi Azaltma" (level kartı, bkz. apply_upgrade
## "cooldown_reduction" dalı, level_up_screen.gd) - yeteneklerin (skill VE
## skill2) bekleme süresini bu oranda azaltır, bkz. _activate_skill/
## _activate_skill2. Kart başına +%4, üst sınır %60.
const COOLDOWN_REDUCTION_CAP := 0.60
var cooldown_reduction_percent: float = 0.0

## Etkin bekleme azaltma: kart yolu (aşağıdaki kart dalı) zaten COOLDOWN_REDUCTION_CAP'te kırpıyordu ama eşyalar (Kol Saati vb.) genel stat yoluyla
## sınırsız ekleniyordu - 20 Kol Saati %100 yapıp beklemeyi sıfırlıyordu (2026-10-13). Ham değer (eşya al/sat simetrisi için) olduğu gibi tutulur,
## bekleme hesapları ve gösterimler HEP bu fonksiyondan okur.
func get_cooldown_reduction() -> float:
	return clampf(cooldown_reduction_percent, 0.0, COOLDOWN_REDUCTION_CAP)


## Bu stat şu an sınırına ulaşmış mı (daha fazla eşya/kart ona boşa gider)? Sandık, böyle bir stat içeren eşyayı bu oyuncuya çıkarmaz
## (kullanıcı isteği 2026-10-13: "sınıra ulaşmış statların olduğu şeyler sandıktan çıkmasın"). Sadece GERÇEKTEN kırpılan statlar: kaçınma,
## kalkan delme, kalkan soğurma, kritik şansı, bekleme azaltma. (Saldırı hızı taşması saldırı gücüne döndüğü için boşa gitmez - sayılmaz.)
func is_stat_capped(stat_name: String) -> bool:
	match stat_name:
		"dodge_chance":
			return dodge_chance >= dodge_cap() - 0.0001
		"shield_pen_percent":
			return shield_pen_percent >= 1.0 - 0.0001
		"shield_protection_bonus":
			return shield_protection >= SHIELD_PROTECTION_CAP - 0.0001
		"crit_chance_bonus":
			return crit_chance_bonus >= 1.0 - 0.0001
		"cooldown_reduction_percent":
			return cooldown_reduction_percent >= COOLDOWN_REDUCTION_CAP - 0.0001
	return false


## Eşyanın statlarından en az biri sınırına ulaşmışsa true (sandık havuzundan elenir).
func item_has_capped_stat(key: String) -> bool:
	for stat_name in Items.get_def(key).get("stats", {}):
		if is_stat_capped(str(stat_name)):
			return true
	return false

## Read live by weapon.gd/projectile.gd - 0 means "no effect", same convention
## as talon_damage_bonus. Currently only Talon's rage sets these.
var knockback_force: float = 0.0 ## pixels a hit target is shoved back on a successful hit
## Kalıcı geri tepme statı (seviye kartlarından). knockback_force bunun
## üzerine geçici bonusları (Talon öfkesi) ekleyerek hesaplanan efektif değer.
var knockback_stat: float = 0.0
## Kalkan Miktarı statı: maksimum kalkanı yüzde olarak arttırır
## (refresh_shield_stats formülüne çarpan olarak girer).
var shield_max_percent: float = 0.0
var damage_taken_mult: float = 1.0 ## multiplies incoming health damage (Talon's rage: 0.65)

## ---------- Eşyalar (Items - bkz. scripts/items.gd) ----------
## Silahların aksine seviyelenmiyorlar, dükkandan sabit fiyata satın alınıp
## envanterde biriktiriliyorlar (bkz. GameManager.owned_items, buy_item/
## remove_owned_item). Statları _apply_item_stats() ile GENEL bir dinamik
## set/get döngüsünde uygulanıyor - bu yüzden Items.DEFS'teki her "stats"
## anahtarı ya doğrudan var olan bir player.gd stat'ına (max_health,
## damage_bonus, shield_pen_percent, luck, exp_gain_percent, shield_max_percent,
## heal_regen_bonus, dodge_chance, knockback_stat) ya da aşağıdaki YENİ,
## sadece eşyalara özel stat'lardan birine karşılık gelmeli.
var max_item_slots: int = 1 ## 1. seviyede 1 slot (oyun başlangıcı), sonraki seviyelerde +1 (bkz. level_up())

## Eldiven/Sigara/Keskin Uçlar - weapon.gd _fire_at/_deal_beam_tick tarafından
## _player_stat() ile canlı okunuyor, doğrudan final_damage/shield_pen'e
## ekleniyor (silaha özel bonuslarla AYNI yerde, TÜM silahlara eşit uygulanır).
var item_flat_hit_damage: float = 0.0 ## Eldiven: +5 düz hasar/isabet
var item_damage_mult_bonus: float = 0.0 ## Sigara: verilen hasara %arttırım
var shield_pen_percent: float = 0.0 ## Keskin Uçlar: genel kalkan delme

## Eldiven/Kaos Kitabı - _apply_weapon_bonuses_to() içinde fire_rate_mult'a
## EK bir çarpan olarak uygulanıyor (Elara pasifiyle aynı desende, "1.0 -
## toplam yüzde" şeklinde birleştiriliyor, çarpımsal DEĞİL toplamsal).
var item_fire_rate_percent: float = 0.0
## Deri Çizme/Kitelama Seti - _physics_process() velocity hesabında ekstra
## bir çarpan (1.0 + bu) olarak uygulanıyor.
var item_speed_percent: float = 0.0
## "Hız" level-up kartı - kullanıcı isteği: "flat sayı yerine yüzdesel olsun,
## kart başına +%4". item_speed_percent (eşyalar) ile AYNI mantıkla
## (additive, (1.0 + toplam) çarpanı) ama ayrı bir biriktiricide tutuluyor ki
## eşya statlarıyla karışmasın.
var speed_card_percent: float = 0.0
## Hasat Çantası - get_pickup_range()'te çarpan olarak uygulanıyor.
var item_pickup_range_percent: float = 0.0
## "Toplama Mesafesi" kartı: taban toplama mesafesine +%X (KESİR, 0.30 = +%30) - bkz. get_pickup_range().
var pickup_range_percent: float = 0.0

## Kaos Kitabı: her atışta (silah başına, bağımsız) bu ihtimalle ikinci bir
## atış daha yapılır - bkz. weapon.gd _on_fire_timer_timeout / bow draw dalı.
var item_double_fire_chance: float = 0.0
## Kitelama Seti: bir düşmana hasar verildiğinde o düşmana uygulanan hız
## azaltma yüzdesi (bkz. weapon.gd -> enemy.gd apply_slow, 5sn, yeniden
## vurulunca süre baştan başlar).
var item_enemy_slow_percent: float = 0.0
## Şanslı Zar: düşman altın düşürürken EK bir %ihtimalle 1 altın daha
## düşürmesi (bkz. enemy.gd _drop_gold).
var item_extra_gold_chance: float = 0.0
## Hasat Çantası: XP toplarken bu ihtimalle 1 can yenilenir (bkz. add_xp()).
var item_xp_heal_chance: float = 0.0
## Vampir Dişi pasifi: bir düşmanı öldürünce bu kadar can yenilenir (bkz.
## on_enemy_killed/on_enemy_killed_remote). Eşya stack'lendiği için kopya
## sayısıyla additive büyür (2 kopya = öldürmede 2 can).
var item_kill_heal_amount: float = 0.0
## Yetenek Kitabı pasifi: yeteneklerin kalkan bedelini (bkz.
## SKILL_SHIELD_COST_*/_activate_skill, _activate_skill2,
## _skill_buyucu_switch_variation'daki skill2_shield_cost) bu oranda azaltır.
var item_skill_shield_cost_reduction: float = 0.0

## Kalkan Yüzüğü - kalkan formüllerine (refresh_shield_stats/_shield_hit_
## regen_delay/_process_item_shield) doğrudan giren üç ayrı terim.
var item_shield_power_flat: float = 0.0 ## +ham kalkan gücü (max hesaba girer)
var item_shield_delay_reduction: float = 0.0 ## -yenilenme bekleme süresi (sn)
var item_shield_regen_percent: float = 0.0 ## +yenilenme hızı çarpanı

## Deri Çizme pasifi: SADECE hareket halindeyken aktif olan sıyrılma bonusu.
## item_move_dodge_base = eşya sayısınca biriken POTANSİYEL güç (satın
## alınca/satılınca _apply_item_stats ile güncellenir), item_move_dodge_
## active = HER FİZİK KARESİNDE oyuncu hareket ediyorsa base'e eşitlenir,
## değilse 0 - bkz. _physics_process/take_damage effective_dodge.
var item_move_dodge_base: float = 0.0
var item_move_dodge_active: float = 0.0

## Vitamin pasifi: hasar alındıktan sonraki 5sn boyunca aktif olan geçici
## can yenilenmesi. _bonus = eşya sayısınca biriken POTANSİYEL güç (saniye
## başına), _timer = geri sayım - bkz. take_damage()/_process_item_passives.
var item_vitamin_regen_bonus: float = 0.0
var item_vitamin_regen_timer: float = 0.0

## Fraction of incoming damage the item shield's HP pool eats while it has
## charge left; the rest always reaches health. Taban değer AKTİF KALKAN
## TÜRÜNE göre değişiyor (bkz. shield_enchant_defs.gd "absorption") - kartlar
## (level_up_screen "shield_protection" perk'i, artık "Kalkan Soğurma" adıyla,
## bkz. o dosyadaki UPGRADES) +%4 puan ekliyor, ayrı bir shield_protection_bonus
## biriktiricisinde (bkz. aşağıda) tutuluyor, gerçek kullanılan shield_protection
## her zaman _recompute_shield_protection() ile taban+bonus toplanıp bu
## sabitle sınırlanarak yeniden hesaplanıyor. Kullanıcı isteğiyle ("kalkan
## soğurma en fazla %92 olsun") kart/tür kaynaklı ham emilim en fazla %92
## olabilir (Kalkan Bağı/Şovalye cezası gibi anlık katmanlar dahil toplam da
## bu tavanda kırpılır, bkz. take_damage effective_protection) - cap'i AŞAN kısım
## (apply_upgrade'teki "shield_protection" dalına bkz.) doğrudan
## shield_max_percent'e (maksimum kalkana) 1:1 dönüşür, hiç kaybolmaz.
const SHIELD_PROTECTION_CAP := 0.92
var shield_protection: float = 0.0 ## computed - see _recompute_shield_protection()
var shield_protection_bonus: float = 0.0 ## accumulated from level-up perk picks ("Kalkan Soğurma"), +0.04 each

## ---------- Kalkan türleri ----------
## Tür verisi + kalkan efsunları TEK kaynak: scripts/shield_enchant_defs.gd (Standart başlangıç kalkanı, Savaş/Enerji/Kale
## efsunları ve geliştirmeleri). Burada sadece oyuncuya özgü kurallar: hasar sonrası bekleme en az bu kadar olur
## (Kalkan Yüzüğü / Enerji-Kale "bekleme -0.5" geliştirmeleri bunun altına indiremez).
const SHIELD_REGEN_DELAY_FLOOR := 1.5

## Talon pasifi (bkz. _talon_add_passive_stack/_passive_talon) - weapon.gd bunu `_player_stat("talon_damage_bonus")`
## ile okuyup final_damage'e ekliyor.
var talon_damage_bonus: float = 0.0

## Level-up weapon stat bonuses, applied to every weapon the player owns
## (base weapon + any bought staves) - see _apply_weapon_bonuses().
## Kullanıcı isteği: "bundan böyle her karakter oyuna 10 saldırı gücüyle
## başlayacak" - eskiden 0'dan başlıyordu, artık taban 10 (bkz.
## on_team_leveled_up'taki +1/level artışı için de aynı istek).
var damage_bonus: float = 10.0
var fire_rate_mult: float = 1.0
var crit_chance_bonus: float = 0.0
var crit_damage_bonus: float = 0.0
## Level atlama kartı "Kritik Hasar"ın tier 1 değeri (bkz. apply_upgrade "crit_damage", level_up_screen.gd UPGRADES).
const CRIT_DAMAGE_CARD_BASE := 0.06

## Kullanıcı isteği: "bundan sonra bütün yetenekler kritik vuruş yapabilir ve
## kritik vuruş hasar artışından etkilenebilir (can ve kalkan verme de dahil
## bunlar pozitif olarak artacak)" - eskiden SADECE silah oto-saldırıları
## (bkz. weapon.gd _base_crit_chance/_base_crit_damage + crit_chance_bonus/
## crit_damage_bonus) kritik vurabiliyordu, karakter yetenekleri (skill/skill2
## fonksiyonları) hiç kritik hesaba katmıyordu. Taban değerler weapon.gd'nin
## varsayılan @export değerleriyle (0.05/1.5) BİREBİR TUTARLI tutuldu - aynı
## crit_chance_bonus/crit_damage_bonus kart statları burada da kullanılıyor,
## böylece "Kritik Oran"/"Kritik Hasar" kartları artık yetenekleri de
## güçlendiriyor. Hasar veren yeteneklerde normal hasarı artırıyor, can/kalkan
## veren yeteneklerde ise verilen can/kalkan miktarını artırıyor - ikisi de
## "pozitif olarak artış" (kullanıcının deyimiyle).
const ABILITY_BASE_CRIT_CHANCE := 0.05
const ABILITY_BASE_CRIT_DAMAGE := 1.5

func _roll_ability_crit() -> bool:
	## Assasin pasifi "Bıçak Uzmanlığı" (madde 770): yetenekten sonraki 3 sn +%30 (bkz. _assasin_passive_on_skill_used)
	return randf() < clamp(ABILITY_BASE_CRIT_CHANCE + crit_chance_bonus + assasin_passive_crit_bonus(), 0.0, 1.0)


## amount: yeteneğin normal (kritiksiz) miktarı - hasar, iyileştirme ya da
## kalkan miktarı farketmez, üçü için de AYNI kritik çarpanı uygulanıyor.
func _apply_ability_crit(amount: float, is_crit: bool) -> float:
	if not is_crit:
		return amount
	return amount * (ABILITY_BASE_CRIT_DAMAGE + crit_damage_bonus)

var health: float
## Oyun sonu istatistik ekranı (kullanıcı isteği: "oyun sonuna istatistik
## penceresi ekleyip kimin ne kadar vurduğunu ne kadar hasar tankladığını
## göster") - bu maç boyunca biriken toplamlar. Verdiği hasar: enemy.gd
## take_damage()'ın en başında (bkz. orada, host/client ayrımından ÖNCE,
## çünkü bu fonksiyon HER ZAMAN vuran client'ın kendi makinesinde en az bir
## kez çalışır) yerel oyuncuya eklenir - böylece host olmayan bir client'ın
## vuruşu da doğru şekilde KENDİSİNE atfedilir. Aldığı hasar: kendi
## take_damage()'ında (yukarıda) toplanır. Oyun bitince (bkz. main.gd
## _on_player_died/NetworkManager.sync_match_stats) herkese yayınlanır.
var match_damage_dealt: float = 0.0
var match_damage_taken: float = 0.0
var level: int = 1
var xp: float = 0.0
## Kullanıcı isteği: "seviye atlamak %30 zorlaşsın" - eski taban 10.0'dı,
## seviye başına büyüme oranı (level_up()'taki *1.12) AYNEN korunuyor, sadece
## eğri baştan %30 yukarı kaydırılıyor (10 * 1.3 = 13) - bu sayede HER
## seviye, eskisine göre tam olarak %30 daha fazla XP istiyor (oran sabit
## kaldığı için eğrinin şekli değişmiyor, sadece tamamı %30 daha zor).
var xp_to_next_level: float = 13.0
var is_dead: bool = false
## Klasik canlanma sistemi (kullanıcı isteği: "multiplayerda dirilme olayı
## ölür ölmez olmamalı. öldükten sonra arkadaşının 3 saniye boyunca
## yakınında durması gereksin seni diriltebilmek için") - main.gd/
## remote_player.gd bu bayrağı zaten senkronize edip bekliyordu (bkz.
## main.gd state_snapshot "is_downed" alanı, remote_player.gd "yerde yatan
## müttefik griye boyanır" görseli), ama BURASI (asıl durumun sahibi) hiç
## yazılmamıştı - eskiden GameManager.revives_remaining > 0 olduğu sürece
## ölüm ANINDA otomatik/koşulsuz canlandırılıyordu (bkz. die()), hiçbir
## müttefik yakınlığı gerekmiyordu. Artık (SADECE çok oyunculuda - tek
## oyunculuda kimse canlandıramayacağı için eski anlık davranış korunuyor,
## bkz. die()) ölüm anında bu bayrak açılıp is_dead da (hareket/saldırı/
## tekrar hasarı bloklamak için, bkz. _physics_process/take_damage) true
## yapılır; _process_downed() bir müttefik REVIVE_RANGE içinde kaldığı
## sürece REVIVE_CHANNEL_TIME kadar ilerleyen bir kanal başlatır - tamamlanırsa
## gerçek canlanma (_complete_revive) gerçekleşir.
## DÜZELTME (kullanıcı bildirimi: "Oyuncular öldükten sonra diğerleri onu
## diriltmediğinde 1 dakika sonra falan kalıcı olarak ölüyor ve diriltilemeyip
## izleyiciye atılıyor, böyle olmaması lazım") - eskiden burada 30sn'lik bir
## "kanama" süresi (DOWNED_BLEEDOUT_TIME) vardı, dolunca _finalize_death()
## ile KALICI ölüme (izleyici modu) düşülüyordu. Artık yere düşen oyuncu
## SÜRE SINIRI OLMADAN diriltilmeyi bekler. Kalıcı ölüm SADECE diriltebilecek
## hayatta (yerde olmayan) hiçbir takım arkadaşı kalmadığında olur (bkz.
## DOWNED_NO_RESCUER_GRACE/_process_downed) - yoksa herkes yerdeyken oyun hiç
## bitmezdi (host "herkes kalıcı öldü mü" kararını _finalize_death'teki died
## bildirimlerine göre veriyor, bkz. network_manager.gd _check_all_players_dead).
var is_downed: bool = false
var _downed_time: float = 0.0
var _revive_progress: float = 0.0
const REVIVE_CHANNEL_TIME := 3.0
const REVIVE_RANGE := 90.0
## Diriltebilecek hayatta hiçbir müttefik YOKKEN kalıcı ölüme düşmeden önce
## beklenen süre - bağlantı/spawn zamanlaması yüzünden "remote_players" grubunun
## anlık boş görünmesi (bkz. die() üstündeki eski not) ya da bir müttefikin tam
## o an yeniden bağlanması yüzünden haksız yere kalıcı ölüme düşülmesin diye pay
## bırakılıyor. Süre boyunca oyuncunun solundaki geri sayım bu payı gösterir.
const DOWNED_NO_RESCUER_GRACE := 10.0
var _no_rescuer_time: float = 0.0
## Kullanıcı isteği: "birini diriltince 3 saniye boyunca ölümsüzlük veren bir
## buff olmalı dirilten ve diriltilen kişide" - bkz. _complete_revive()
## (diriltilen, yerel olarak) ve network_manager.gd grant_revive_
## invulnerability RPC'si (dirilten, uzak bir peer olabileceği için ağ
## üzerinden).
const REVIVE_INVULNERABILITY_TIME := 3.0
var is_revive_invulnerable: bool = false
var facing: String = "down"

var is_shielded: bool = false
## shield_visual baloncuğu artık HEM Şovalye Adam'ın R-tuşu becerisi
## (is_shielded, beceri süresince kalıcı görünür) HEM DE dükkandan alınan
## Sihirli Kalkan (item_shield_hp) tarafından sürülüyor - bkz.
## _update_shield_bubble(). Sihirli Kalkan tarafı KALICI değil: baloncuk
## sadece hasar alırken (kısa bir flaş süresi, _damage_flash_timer) ve
## kalkan gerçekten yenilenirken (_shield_regenerating) görünür, boşta
## dolu dururken görünmez.
var _bubble_active: bool = false
## Shaman Kalkan Totemi şeridine bağlıyken kalkan baloncuğu açık kalır (madde 567, kullanıcı: "kalkan C aktifken karakterlerin kendi
## kalkan yenilenme efekti aktif olsa ve bu bağ kalkana bağlı olsa"). totem_shield.gd her karede set_shaman_link() ile tazeler.
var _shaman_link_timer: float = 0.0
const SHAMAN_LINK_HOLD := 0.35


func set_shaman_link() -> void:
	_shaman_link_timer = SHAMAN_LINK_HOLD
var _shield_regenerating: bool = false
var _damage_flash_timer: float = 0.0
const SHIELD_DAMAGE_FLASH_DURATION := 0.6
## is_shielded'ın bir önceki karedeki değeri - _update_shield_bubble()'ın
## "Şovalye Adam'ın becerisi TAM BU KARE bitti mi" (gerçek bir "kalkan
## kırıldı" anı, pop hak eder) diye ayırt edebilmesi için (bkz. o fonksiyon).
var _shield_active_prev_frame: bool = false
var is_invisible: bool = false
var is_assasin_dashing: bool = false
var assasin_dash_hits: int = 0
var _assasin_dash_fx: Node2D = null
var skill_speed_multiplier: float = 1.0
## Matthew'in TEMEL yeteneği (Vahşi Hız, skill2 id 21) için AYRI bir hareket
## hızı çarpanı - skill_speed_multiplier'dan bağımsız çünkü o SADECE ULTİ (R,
## skill_state) sistemine ait ve _end_skill_effects()'te sıfırlanıyor; bu ise
## TEMEL (E, skill2_state) sisteminde yaşayıp _end_skill2_effects()'te
## sıfırlanıyor (bkz. _skill_matthew_haste).
var skill2_speed_multiplier: float = 1.0
var heal_regen_bonus: float = 0.0
## heal_regen_bonus GEÇİCİ - Öykü'nün heal becerileri onu aktivasyonda
## MUTLAK olarak set eder (bkz. _skill_heal/_skill_heal_aura_falan) ve HER
## beceri bitişinde _end_skill_effects() onu 0.0'a sıfırlar (karaktere özel
## değil, TÜM karakterlerin ortak beceri-bitiş temizliği). "Can Yenilenmesi"
## level kartının bonusu bu yüzden AYRI, hep kalıcı bir biriktiricide
## tutuluyor - _process_regen() ikisini toplar, ama kart bonusuna hiçbir
## beceri (ne aktivasyon ne bitiş) asla dokunmaz.
## DÜZELTME (kullanıcı isteği #50: "her karakter 0.5 can yenilenmesiyle
## başlasın") - başlangıç değeri 0.0 -> 0.5. Bu, her karakterin maça "Can
## Yenilenmesi" kartını bir kez almış gibi başlamasını sağlar; level
## kartıyla alınan her ek +0.5 üstüne eklenmeye devam eder.
## Kullanıcı isteği (2026-10-02): "can yenilenmesi statını 5 saniyede bir etkilenmesini istiyorum örneğin 1 can yenilenmesi
## 5 saniyede 1 can yenilenmesi demek ... can yenilenmesi veren statları 3 kat güçlendir ki dengelensin. Örneğin tier 1
## level atlama kartı 2 can yenilenmesi ile başlasın." - stat artık "5 saniyede X can" (bkz. STAT_REGEN_INTERVAL,
## _process_regen); başlangıç 0.5 -> 1.5 (x3), kart tier başına 0.5 -> 2 (kullanıcının örneği).
const BASE_HEALTH_REGEN_STAT := 1.5
const HEALTH_REGEN_CARD_PER_TIER := 2.0
var heal_regen_card_bonus: float = BASE_HEALTH_REGEN_STAT

## Matthew R "Plazma Yükü" (id 9) AÇIK mı - ad tarihî (eski Feda/Yıldırım Kalkanı): madde 787'den beri kalkan YOK, hasar emmez;
## bayrak yalnız "ulti sürüyor" demek (şarj birikir, R'ye tekrar basmak patlatır, rf evrimi yavaşlatır). Bkz. _skill_shield_dome /
## _pop_matthew_dome; diğer oyunculara main.gd extra["mt"][3] (ulti basamağı) ile gider.
var matthew_dome_active: bool = false

## Resting sprite scale - Talha's rage grows past this, and every place that
## resets the sprite after a bounce/skill effect settles back to it. Used to
## be a flat constant tuned for the 32x32-sourced characters (1-6), but
## Baykuş (5) uses a much higher-resolution source atlas (see
## _load_character_frames()'s CHAR_ANIM_SCALE) so it needs its own value -
## set per-character in _load_character_frames(), this is just the fallback.
var char_base_anim_scale: Vector2 = Vector2(4.2, 4.2)

var skill_state: String = "ready"
var skill_timer: float = 0.0
var skill_total_elapsed: float = 0.0

var skill2_state: String = "ready"
var skill2_timer: float = 0.0
var skill2_total_elapsed: float = 0.0
var skill3_state: String = "ready"
var skill3_timer: float = 0.0
var skill3_total_elapsed: float = 0.0
## Kalkan Yenileme (skill2 id 10) aktif olduğu sürece true - _process_
## kalkan_yenileme() bu bayrağa bakarak her frame kalkan ekler.
var is_kalkan_yenileme_active: bool = false

signal health_changed(current, max_value)
signal xp_changed(current, needed)
signal leveled_up(new_level)
signal stats_changed
signal item_shield_changed(current, max_value)
## MANA KALKANI AÇ/KAPA (madde 842, kullanıcı 2026-11-30): TAB ("mana_shield" eylemi). Kalkan YALNIZ açıkken korur: hasar emmez, mermiler
## baloncukta sönmez, Kalkan Bağı'ndan ödünç alınmaz, Kirpi'nin kalkan azaltması işlemez. Yetenek bedelleri ve yenilenme eskisi gibi (kapalıyken
## de kalkan havuzu dolar/harcanır). Oyuna KAPALI başlanır. Uzak oyunculara main.gd extra["mana_shield_on"] ile gider.
var mana_shield_on: bool = false
var _mana_show_timer: float = 0.0 ## açılışta baloncuğun kısa süre görünmesi
const ShieldVisualScript := preload("res://scripts/shield_visual.gd")
signal died

@onready var anim: AnimatedSprite2D = $AnimatedSprite2D
@onready var shield_visual: Node2D = $ShieldVisual
## Mana Kalkanı görseli "B - Mühür" (mana_shield_fx.gd, madde 148): darbe/kırılma/yenilenme/doldu. _ready'de eklenir.
var mana_fx: Node2D = null
@onready var shadow: Node2D = $Shadow
@onready var overhead_bar = $OverheadBar
## Kullanıcı isteği: "birisi düştüğünde diğerleri onu canlandırmak için bir
## süre var ama o süre görünmüyor" - bkz. downed_timer_label.gd/
## get_downed_remaining_seconds()/_process_downed.
@onready var downed_timer_label = $DownedTimerLabel
@onready var name_label: Label = $NameLabel
@onready var fire_sound: AudioStreamPlayer2D = $FireSound
## Kullanıcı bildirimi: "öldüğümüz zaman mapin sol üst kısmına geliyor
## kamera ve orda sabit kalıyor" - bkz. die() fonksiyonundaki düzeltme.
@onready var death_camera: Camera2D = get_node_or_null("Camera2D")

const FloatingText := preload("res://scenes/floating_text.tscn")
## Hiçbir karakterin ayrı, ücretsiz, "sabit" bir ana silahı YOK ve artık hiç
## otomatik başlangıç silahı da yok (kullanıcı isteği) - oyuncunun main.gd
## silah seçim ekranından seçtiği silah, dükkandan alınmış GİBİ diğerleriyle
## birebir aynı muamele gören normal bir owned_weapons kopyası olarak
## owned_weapon_nodes'a girer (bkz. weapon_select_screen.gd/main.gd
## _grant_selected_item).
const DaggerWeaponScene := preload("res://scenes/weapon_dagger.tscn")
const FireWeaponScene := preload("res://scenes/weapon_fire.tscn")
const LightningWeaponScene := preload("res://scenes/weapon_lightning.tscn")
const TabancaWeaponScene := preload("res://scenes/weapon_tabanca.tscn")
const TuftufWeaponScene := preload("res://scenes/weapon_tuftuf.tscn")
const TufekWeaponScene := preload("res://scenes/weapon_tufek.tscn")
const ArcaneWeaponScene := preload("res://scenes/weapon_arcane.tscn")
const YayWeaponScene := preload("res://scenes/weapon_yay.tscn")
const CrossbowWeaponScene := preload("res://scenes/weapon_crossbow.tscn")
const BoomerangWeaponScene := preload("res://scenes/weapon_boomerang.tscn")
const BuzAsasiWeaponScene := preload("res://scenes/weapon_buz_asasi.tscn")
const FisekWeaponScene := preload("res://scenes/weapon_fisek.tscn")
const PenceWeaponScene := preload("res://scenes/weapon_pence.tscn")
const TopuzWeaponScene := preload("res://scenes/weapon_topuz.tscn")
const UzunkilicWeaponScene := preload("res://scenes/weapon_uzunkilic.tscn")
const GokkusagiWeaponScene := preload("res://scenes/weapon_gokkusagi.tscn") ## Gökkuşağı Asası (madde 306)
const MizrakWeaponScene := preload("res://scenes/weapon_mizrak.tscn") ## madde 305
const KalkanWeaponScene := preload("res://scenes/weapon_kalkan.tscn") ## madde 338
const YinYangWeaponScene := preload("res://scenes/weapon_yinyang.tscn") ## madde 334
const PompaliWeaponScene := preload("res://scenes/weapon_pompali.tscn") ## madde 448
const MakineliWeaponScene := preload("res://scenes/weapon_makineli.tscn") ## madde 652

## Skill VFX sahneleri - runtime load() yerine preload() (frame drop önler)
const FxOykuHealScene := preload("res://scenes/fx_oyku_heal.tscn")
const FxWaveBeamScene := preload("res://scenes/fx_wave_beam.tscn")
## Korsan pixel FX'leri (bomba/patlama/bombardiman mermisi/alan) ve ortak sayilari - bkz. korsan_fx_math.gd, pixel_draw.gd.
const KorsanFxMath := preload("res://scripts/korsan_fx_math.gd")
const PixelDrawScript := preload("res://scripts/pixel_draw.gd")
const FxKorsanStrikeScene := preload("res://scenes/fx_korsan_strike.tscn")
const FxKorsanZoneScene := preload("res://scenes/fx_korsan_zone.tscn")
## Talon pixel FX'leri (E dash izi, Q zincirli bag, R ofke formu; dash'ler 2026-11-12'den beri E'de) - bkz. _skill_talon_dash/_skill_talon_weapon_salvo/_skill_talon_mirror_form.
const FxTalonDashScene := preload("res://scenes/fx_talon_dash.tscn")
const FxTalonChainsScene := preload("res://scenes/fx_talon_chains.tscn")
const FxTalonFormScene := preload("res://scenes/fx_talon_form.tscn")
const FxBuyucuFastfireScene := preload("res://scenes/fx_buyucu_fastfire.tscn")
const FxShieldActiveScene := preload("res://scenes/fx_shield_active.tscn")
const FxPaladinCastScene := preload("res://scenes/fx_paladin_cast.tscn")
const FxPaladinShatterScene := preload("res://scenes/fx_paladin_shatter.tscn")
const FxAssasinStealthScene := preload("res://scenes/fx_assasin_stealth.tscn")
const FxKalkanYenilemeScene := preload("res://scenes/fx_kalkan_yenileme.tscn")
const FxSovalyeTauntScene := preload("res://scenes/fx_sovalye_taunt.tscn")
const FxSovalyeGuardScene := preload("res://scenes/fx_sovalye_guard.tscn")
const FxTalhaRageScene := preload("res://scenes/fx_talha_rage.tscn")
const FxMatthewSacrificeScene := preload("res://scenes/fx_matthew_sacrifice.tscn")
const FxMatthewExplosionScene := preload("res://scenes/fx_matthew_explosion.tscn")
const FxMatthewFoxShieldScene := preload("res://scenes/fx_matthew_fox_shield.tscn")
const FxBuyucuTornadoScene := preload("res://scenes/fx_buyucu_tornado.tscn")
const FxArcaneBlastScene := preload("res://scenes/fx_arcane_blast.tscn") ## "Arcane Patlama" Yıldız Tozu (madde 563; eski fx_mage_passive_burst silindi)
## DÜZELTME (kullanıcı bildirimi: "matthewin temel yeteneği arkasında hız
## izleri çıkarmıyor tilkisinde çıkıyor ama kendisine çıkmıyor") - player_pet.
## gd'nin AYNI efekti (FxSpeedLineScene, bkz. o script'in _spawn_speed_line'ı)
## sadece tilki için _physics_process'te owner_player.is_skill2_active() +
## get_skill2_id()==21 kontrolüyle tetikleniyordu; Matthew'in KENDİ karakteri
## için hiç eşdeğer bir çağrı yoktu. Aşağıda AYNI sahne/desen Matthew'in
## kendisine de uygulanıyor (bkz. _process_matthew_speed_lines).
const FxSpeedLineScene := preload("res://scenes/fx_speed_line.tscn")
var _matthew_speed_line_timer: float = 0.0

var regen_display_accum: float = 0.0

## Can yenilenmesi de tıpkı kalkan yenilenmesi gibi artık "smooth" değil,
## saniyede TAM 1 tik ile toplu artıyor (kullanıcı isteği: "can
## yenilenmesinde de aynı olmalı" - bkz. SHIELD_REGEN_TICK_INTERVAL/
## _process_shield_regen_tick ile birebir aynı desen).
const HEALTH_REGEN_TICK_INTERVAL := 1.0
var _health_regen_tick_timer: float = 0.0
var _health_regen_tick_pending: float = 0.0
## Can yenilenmesi STATI (kart + başlangıç + eşya pasifi) = 5 saniyede toplam can (2026-10-02, bkz. heal_regen_card_bonus üstündeki not);
## madde 476'dan beri toplu değil, saniyelik tikte beşte biri (_process_regen). Yeteneklerin süreli iyileştirmesi (heal_regen_bonus, ör.
## Oakley Q) stat değil, yukarıdaki saniyelik tikte "saniyede X" olarak kalır.
const STAT_REGEN_INTERVAL := 5.0

var item_shield_hp: float = 0.0
var item_shield_max: float = 0.0
var item_shield_regen_delay: float = 0.0
## Savaş Kalkanı: son hasardan bu yana kalan "savaşta" süresi; bu sürede yenilenme x SAVAS_COMBAT_REGEN_MULT (kullanıcı 2026-10-12).
const SAVAS_COMBAT_WINDOW := 3.0
const SAVAS_COMBAT_REGEN_MULT := 0.5
var _shield_combat_timer: float = 0.0
## Bir yetenek kullanıldıktan sonra kalkan yenilenmesini TAMAMEN durdurmaz
## (bkz. item_shield_regen_delay - o SADECE hasar alınca dolar), sadece
## _shield_hit_regen_delay() kadar bir süre boyunca yenilenme hızını %50
## düşürür (bkz. _process_item_shield/_process_kalkan_yenileme). "Bir
## yetenek kullandıktan sonra kalkan yenilenmesi durmayacak (hasar
## alınmadığı sürece) ama kalkan %50 daha yavaş yenilenecek" (kullanıcı isteği).
## Yetenek kullanınca kalkan yenilenme yavaşlaması: %20 yavaş (çarpan 0,8), 5 sn (kullanıcı 2026-11-08; eskiden %50 + hasar gecikmesi kadar).
const ABILITY_SLOW_MULT := 0.8
const ABILITY_SLOW_DURATION := 5.0
var item_shield_ability_slow_timer: float = 0.0
var spray_timer: float = 0.0
var base_modulate: Color = Color(1, 1, 1, 1)

## Kalkan yenilenmesi artık her karede yumuşakça (smooth) artmıyor - kullanıcı
## isteği: "kalkan yenilenmelerinin saniye/tick olmasını istiyorum anlık
## olarak smooth bir şekilde artmasını istemiyorum." Tüm pasif kalkan regen
## kaynakları (_process_item_shield taban yenilenmesi +
## _process_kalkan_yenileme) artık gerçek item_shield_hp'yi HEMEN değiştirmek
## yerine bu ortak biriktiriciye (_shield_regen_tick_pending) yazıyor;
## gerçek artış SADECE _process_shield_regen_tick() içinde, sabit aralıklarla
## (SHIELD_REGEN_TICK_INTERVAL) toplu halde uygulanıyor - toplam yenilenme
## miktarı/hızı DEĞİŞMEDİ, sadece HUD/bar'daki artış artık düzenli "tik"lerle
## oluyor, sürekli akıcı bir kayma değil.
const SHIELD_REGEN_TICK_INTERVAL := 1.0 ## saniyede TAM 1 tik (kullanıcı isteği: "saniyede 2 tick artıyor" - 0.5 idi, 1.0'a düzeltildi)
var _shield_regen_tick_timer: float = 0.0
var _shield_regen_tick_pending: float = 0.0

## Şovalye ultisi (Koruma Baloncuğu) aktifken kalkana gelen darbelerin
## gösterge metnini biriktirir - PALADIN_ULTI_SHIELD_COST_MULT çok küçük
## olduğu için (0.1) tek bir darbenin kalkana verdiği hasar çoğu zaman 1'in
## altında kalıp yuvarlanınca "0" olarak görünüyordu (bkz. kullanıcı bildirimi
## "gereksiz yere 0 yazıları çıkıyor"). Artık _spawn_floating_text SADECE
## birikmiş miktar en az 1'e ulaştığında çağrılıyor - toplam gösterilen sayı
## yine doğru, sadece anlamsız "0" spam'i kayboluyor.
var _paladin_barrier_dmg_display_accum: float = 0.0

## XP pickup combo: pitch climbs a bit with every orb collected back-to-back
## and resets once there's a short gap with no pickups.
## Kullanıcı isteği (bildirim: "orbları üst üste toplayınca pitch artış efekti
## hemen kayboluyor, üst üste toplamalarda pitch artışı için daha fazla zaman
## gerekiyor") - eski 0.35sn'lik pencere çok kısaydı: mıknatısla gelen orb
## akışı 0.35sn'den uzun bir boşlukla bölündüğü anda seri sıfırlanıyor ve
## pitch hemen 1.0'a düşüyordu. Artık 1.0sn - üst üste toplamalar gerçekten
## üst üste sayılıyor ve pitch kademesi (bkz. XP_STREAK_PITCH_STEP) kesintisiz
## yükselebiliyor. Not: bu yalnızca "ne kadar süre ara verilirse seri sıfırlanır"
## eşiği; pitch'in kendisi hâlâ her toplamada XP_STREAK_PITCH_STEP kadar artar.
const XP_STREAK_RESET_TIME := 1.0
## Kullanıcı isteği (bildirim: "pitch daha yavaş artsın çünkü onlarca orb
## topluyoruz") - eski ayar (adım 0.06 / tavan 14) tek bir orb akışında çok
## hızlı tırmanıyordu: 14 orb'da pitch 1.84'e (neredeyse bir oktav tiz) dayanıp
## TAVANA takılıyor, sonraki onlarca orb'da hiçbir değişim duyulmuyordu - yani
## "onlarca orb" toplandığında etki yarısından sonra ölü kalıyordu. Adım bu
## yüzden 3 kat küçültüldü (0.02): pitch her orb'da çok yumuşak yükseliyor.
##
## Kullanıcı isteği (bildirim: "tavan pitch 50 orbda olsun" + "50 orba dengeli
## bir şekilde yay") - tırmanış artık 50 orb'ın TAMAMINA eşit yayılıyor:
## tavan tam olarak 50. orb'da doluyor, ne önce takılıyor ne de sonrası boş
## kalıyor. Adım, tavan pitch'i 2.0 (bir oktav - çok tiz) yapmasın diye
## 0.02 -> 0.01'e indirildi: tavan pitch = 1.0 + 50*0.01 = 1.50, yani tam bir
## BEŞLİ (perfect fifth, ~7 yarım perde) - müzik olarak dengeli/doğal
## duran, tırmalamayan bir tepe. Her orb +0.01 pitch (≈0.17 yarım perde):
## tek tek neredeyse fark edilmez ama 50 orb boyunca birikimi net duyulur.
## NOT: pitch_scale bir FREKANS ÇARPANI olduğu için (2.0 = bir oktav) eşit
## pitch_scale adımları eşit MÜZİKAL aralıklara denk gelir - yani yükseliş
## zaten "dengeli"dir, duyusal olarak hızlanıp yavaşlamaz.
const XP_STREAK_PITCH_STEP := 0.01
const XP_STREAK_MAX := 50
var xp_pickup_streak: int = 0
var xp_streak_timer: float = 0.0
@onready var xp_pickup_sound: AudioStreamPlayer2D = $XPPickupSound

## Aynı anda (ör. bir seferde 4 orb) toplanınca hepsi TEK bir
## AudioStreamPlayer2D'yi çağırıyordu - her .play() bir öncekini kesiyordu,
## o yüzden 4 toplasan da tek ses duyuluyordu. Artık her toplama kendi geçici
## (tek seferlik) çalıcısını alıyor ve aralarına minicik bir gecikme
## (XP_SOUND_STAGGER_DELAY) ekleniyor ki hepsi duyulsun ama üst üste binip
## "tek ses" gibi olmasın - bkz. _play_xp_pickup_sound()/_fire_xp_sound().
const XP_SOUND_STAGGER_DELAY := 0.045
var _xp_sound_queue_count: int = 0

## Kullanıcı isteği (bildirim: "4 yürüme sesi ekledim bu sesler rastgele bir
## şekilde çalacak karakter hareket ederken. Ayrıca her seferinde fark
## edilmeyecek derecede çok az pitch farkı eklemeni istiyorum. seslerini %75
## azaltmayı unutma").
##
## ÖNCEKİ PLAN (tek ses, yürürken döngüde) BIRAKILDI: player.tscn'de artık 4
## ayrı (~0.3sn'lik TEK adım) ses var (WalkSound1..4) ve yürürken bunlar belli
## bir adım aralığıyla (WALK_STEP_INTERVAL) RASTGELE çalınır - böylece adımlar
## hep aynı sesi tekrarlıyormuş gibi durmaz (bkz. _play_walk_step).
##
## Ses seviyeleri player.tscn'de -12.04 dB (lineer 0.25 = %75 azaltılmış) -
## projedeki diğer seslerle aynı desen (volume_db sahnede, mantık script'te).
##
## Adım aralığı VE seslerin tizliği karakterin anlık GERÇEK hareket hızına
## bağlıdır: normal hızda aralık WALK_STEP_INTERVAL, pitch 1.0; hız arttıkça
## adımlar sıklaşır ve tizleşir (bkz. _update_walk_sound).
##
## Taban adım aralığı (sn): normal hızda iki adım sesi arasındaki süre.
## Kullanıcı isteği (bildirim: "adım sesleri çok hızlı geliyor %30 azaltır
## mısın gelme hızını"): eski 0.375sn'lik aralık %30 UZATILDI (0.375 / 0.7 =
## 0.536) - böylece saniyedeki adım sayısı %30 azalır (2.67 -> 1.87 adım/sn).
## SONRAKİ GERİ BİLDİRİM (bildirim: "biraz arttır çok yavaş oldu bu kez de"):
## 0.536 fazla yavaş kaldığı için aralık ikisinin ARASINA çekildi - 0.45sn
## (2.22 adım/sn): hem "çok hızlı" bulunan eski 0.375'ten yavaş, hem de "çok
## yavaş" bulunan 0.536'dan hızlı.
##
## Kullanıcı isteği (bildirim: "karakterin hareket hızıyla eşitlememiz gerek"):
## aralık, karakterin O ANKİ GERÇEK hareket hızı oranına bölünüyor (bkz.
## _update_walk_sound). Hız oranı hem adım aralığını böler hem seslerin
## pitch'ini çarpar, yani:
##     adım başına alınan yol = hız x aralık = (taban hız x oran) x
##     (WALK_STEP_INTERVAL / oran) = SABİT
## - adımlar karakterin hızıyla birebir eşleşir: hızlanınca adımlar hem
## sıklaşır hem tizleşir, ama iki adım arasında alınan mesafe hep aynı kalır.
const WALK_STEP_INTERVAL := 0.45
## Hız çarpanının sınırları - bu TEK sınır hem adım aralığını hem seslerin
## tizliğini belirler: 0.85 = belirgin yavaşlatılmış (seyrek/kalın adımlar),
## 1.8 = çok hızlı (sık/tiz adımlar).
const WALK_SPEED_RATIO_MIN := 0.85
const WALK_SPEED_RATIO_MAX := 1.8
## Kullanıcı bildirimi: "hareket hızı artınca adım sesleri çok gereksiz hızlı
## spamlanıyor, daha yavaş etkilenmesi gerek hareket hızından" - adımların
## ARALIĞI artık speed_ratio'yu DOĞRUDAN değil, 1.0'a bu oranda yaklaştırılmış
## (dampened) haliyle bölüyor (bkz. _update_walk_sound). Sesin TİZLİĞİ hâlâ
## tam speed_ratio'yu kullanıyor (bununla ilgili bir şikayet yoktu) - sadece
## adımların SIKLIĞI hıza daha az duyarlı.
const WALK_STEP_INTERVAL_SPEED_INFLUENCE := 0.5
## Her adımda pitch'e eklenen ÇOK KÜÇÜK rastgele sapma (±%4 ≈ 0.7 yarım perde):
## aynı sesin tekrar tekrar çalındığı belli olmasın, ama kulağa "farklı ses"
## gibi de gelmesin (kullanıcı isteği: "fark edilmeyecek derecede çok az").
const WALK_SOUND_PITCH_JITTER := 0.04
## Sahnede bulunan TÜM adım sesi çalıcıları - bkz. _collect_walk_sounds().
@onready var _walk_sounds: Array[AudioStreamPlayer2D] = _collect_walk_sounds()
## Sıradaki adıma kalan süre (sn) - dolduğunda rastgele bir adım sesi çalınır.
var _walk_step_timer: float = 0.0
@onready var shield_hit_sound: AudioStreamPlayer2D = $ShieldHitSound
## Kullanıcı isteği: "kalkansız hasar alma adında bir ses ekledim bu ses kalkan
## yokken karakter hasar alırsa çıkacak." - kalkanın EMTİĞİ isabetlerde
## shield_hit_sound, kalkan YOKKEN cana işleyen isabetlerde bu çalar
## (bkz. take_damage -> shield_absorbed_hit).
@onready var no_shield_damage_sound: AudioStreamPlayer2D = $NoShieldDamageSound
## Sadece Büyücü Kız (selected_char_id == 4) için - bkz. _activate_skill().
@onready var buyucu_ulti_sound: AudioStreamPlayer2D = $BuyucuUltiSound

## How many times each level-up card id has been picked this run, so the
## level-up screen can show "daha önce N kez alındı".
var upgrade_counts: Dictionary = {}
## Seçilen seviye kartları (id, tier) sırayla - geri katılımda AYNI yoldan (apply_upgrade) tekrar uygulanır (2026-10-04).
var upgrade_log: Array = []


## Masaüstü kamera yakınlaştırması (player.tscn Camera2D zoom 2,0 x bu = 2,25). Kullanıcı %15 istedi; %12,5 seçildi çünkü tuval 1920x1080 tam ekran 2560x1440'a
## x4/3 ölçekleniyor: zoom 2,25 x 4/3 = TAM 3 ekran pikseli / harita pikseli (keskin, kaydırırken titremesiz). 2,3 -> 3,07 px (her ~15 pikselde bir 4 px sütun = yürürken
## hafif dalgalanma); eski 2,0 -> 2,67 px. 1080p ekranda 2,25 px (eskisi 2 px tam). Telefon etkilenmez (bkz. _ready).
const DESKTOP_CAMERA_CLOSER := 1.0 ## 2026-10-10 2. tur: kullanıcı yakınlaştırmayı iptal etti ("%12.5 uzaklaştır, iptal et") -> eski 2,0. Çarpan yerinde (1,0 = etkisiz).


func get_upgrade_count(id: String) -> int:
	return upgrade_counts.get(id, 0)


func _ready() -> void:
	## Fizik interpolasyonu (bkz. physics_interp.gd): _physics_process'te hareket ediyor; Camera2D ve
	## silah kökleri (hover takibi _physics_process'te) de AÇIK kalır, diğer çocuklar KAPALI.
	PhysicsInterp.opt_in(self, func(c: Node) -> bool: return c is Camera2D or c.has_method("_update_hover_follow"))
	add_to_group("player")
	## Telefon: arayüz ölçeği dünyayı da büyütür - kamera zoom'u geri alır (bkz. mobile_ui.gd).
	if death_camera:
		## Masaüstü %12,5 yakın (2026-10-10, kullanıcı: "kamerayı yaklaştır %15 kadar ama harita/oyuncu glitchli olmasın"): 2,0 -> 2,25 (neden: DESKTOP_CAMERA_CLOSER). Telefon kendi
		## CAMERA_CLOSER'ıyla 2,0 tabanından AYNI kalır (zaten 3,25).
		var base_zoom: Vector2 = death_camera.zoom * (1.0 if MobileUIScript.enabled else DESKTOP_CAMERA_CLOSER)
		death_camera.zoom = MobileUIScript.camera_zoom(base_zoom)
	## Kullanıcı isteği: "oyundaki tüm oynanabilir karakterleri ve yaratıkları
	## v.s %5 küçültüp hareket hızlarını %10 azaltmanı istiyorum" - bkz.
	## EntityScale. Sahnedeki speed değeri elle değiştirilmedi, çarpan burada
	## uygulanıyor (enemy.gd'deki GLOBAL_SPEED_SCALE ile aynı desen).
	## ÖNEMLİ: _anim_base_speed biraz aşağıda bu değerden okunduğu için koşma
	## animasyonu eşiği de kendiliğinden aynı oranda kayar; ayrıca yaratıkları
	## takip eden evcil hayvanlar da hızlarını `player.speed`ten türettiği için
	## (bkz. golem_pet.gd/skeleton_pet.gd/wraith_pet.gd setup_from_player,
	## player_pet.gd FOLLOW_SPEED_MULT) onlar da kendiliğinden %10 yavaşlar.
	## Karakter başına başlangıç statları (Characters.BASE_STATS, madde 123): Can / Hız / Saldırı Gücü (karakter başına Saldırı Hızı bonusu 2026-11-14 kaldırıldı).
	var base_stats: Dictionary = Characters.get_base_stats(GameManager.selected_char_id)
	max_health = float(base_stats["hp"])
	## Hız: oyundaki gerçek taban sahnedeki `speed` (91); listedeki değer 252'lik ortak ölçekte olduğu için ORAN olarak uygulanır.
	speed *= float(base_stats["speed"]) / Characters.BASE_MOVE_SPEED
	damage_bonus = float(base_stats["ap"])
	fire_rate_mult = 1.0
	speed *= EntityScale.SPEED
	health_changed.connect(overhead_bar.set_health)
	item_shield_changed.connect(overhead_bar.set_shield)
	## Şapkalar örtülmesin (kullanıcı bildirimi 2026-09-25) - remote_player.gd de AYNI sabiti uygular.
	overhead_bar.set_offset(overhead_bar.CHARACTER_Y_OFFSET)
	health = max_health
	health_changed.emit(health, max_health)
	xp_changed.emit(xp, xp_to_next_level)
	_anim_base_speed = speed
	if name_label:
		name_label.text = NetworkManager.local_player_name if NetworkManager.is_multiplayer_active else ""
		name_label.visible = UISound.show_player_names
		UISound.player_names_changed.connect(func() -> void:
			if is_instance_valid(name_label):
				name_label.visible = UISound.show_player_names)
	_load_character_frames()
	## KALICI GELİŞTİRMELER (Ruh Mağazası, madde 126): lifesteal vb. _load_character_frames'de karakter tanımından atandığı için ondan SONRA.
	_apply_meta_upgrades()
	_apply_signature_stat()
	## Kullanıcı isteği (bkz. EntityScale): görselin ölçeği
	## _load_character_frames() içinde (char_base_anim_scale) küçültülüyor,
	## burada da gövde çemberi + kalkan baloncuğu küçültülüyor. Kök düğüm
	## BİLEREK ölçeklenmiyor: Camera2D kökün çocuğu olduğu için onu
	## ölçeklemek görüş alanını/zoom'u da değiştirirdi (istenen sadece
	## karakterin küçülmesi).
	_apply_entity_size_scale()
	if anim:
		anim.play("idle_down")
	if shield_visual:
		shield_visual.visible = false
		if shield_visual.has_method("set_shield_type"):
			shield_visual.set_shield_type(_owned_shield_type_key())
	mana_fx = ManaShieldFxScript.attach(self, false) ## sesler eski baloncukta; burada SADECE darbe mührü
	mana_fx.hit_only = true
	mana_fx.set_shield_type(_owned_shield_type_key())
	_recompute_shield_protection()
	health_changed.emit(health, max_health)
	refresh_shield_stats()

	## NOT: Adım sesleri artık TEK SEFERLİK (bkz. yukarıdaki yürüme sesi notu),
	## bu yüzden burada stream döngü ayarı YAPILMIYOR. Önceki "tek ses döngüde
	## çalar" planında (yürüme sesi.mp3) stream'i çalışma zamanında döngüye
	## almak gerekiyordu; şimdi her adım kendi sesini bir kez çalıp bitiyor.

	## Chat balonu (bkz. scripts/chat_bubble.gd) - remote_player.gd'deki
	## AYNI script, ikisi de dinamik olarak oluşturuluyor.
	_chat_bubble = Node2D.new()
	_chat_bubble.set_script(preload("res://scripts/chat_bubble.gd"))
	add_child(_chat_bubble)

	## Kullanıcı isteği: "kimsenin başlangıç silahı yok" - artık hiçbir
	## otomatik silah verilmiyor (eski _grant_starting_weapon()/STARTING_
	## WEAPON_BY_CHAR kaldırıldı). Oyuncu main.gd'nin gösterdiği silah seçim
	## ekranından (bkz. weapon_select_screen.gd) seçtiği silahla
	## GameManager.owned_weapons'a eklenir - o an owned_weapons boş olduğu
	## için aşağıdaki döngü bu noktada henüz hiçbir şey kurmaz, sorun değil.

	## Dükkandan satın alınan TÜM silahlar (başlangıç silahı dahil) burada
	## sırayla geri yükleniyor - en fazla get_max_owned_weapons() tane, türü
	## karışık olabilir, HER kopyanın kendine özel bir seviyesi var (bkz.
	## GameManager.owned_weapons, buy_weapon_copy).
	for entry in GameManager.owned_weapons:
		buy_weapon_copy(entry.get("key", ""), entry.get("level", 1), true) ## defteri AYNEN yansıt (eski kayıt/host devri kopya içerebilir)

	## buy_weapon_copy() zaten her çağrıldığında yeniden konumlandırıyor, ama
	## hiç silah alınmamışsa (yukarıdaki döngü hiç çalışmazsa - normalde
	## olmaz, herkesin en az 1 başlangıç silahı var) bu hiç tetiklenmez - o
	## yüzden burada bir kere daha, koşulsuz çağrılıyor.
	_reposition_weapon_icons()


## Dükkandan satın alınabilecek/başlangıçta sahip olunabilecek silahların
## sahneleri - buy_weapon_copy() bununla instantiate eder.
const WEAPON_SCENES_BY_KEY := {
	"dagger": DaggerWeaponScene,
	"fire_staff": FireWeaponScene, "lightning_staff": LightningWeaponScene,
	"tabanca": TabancaWeaponScene, "tuftuf": TuftufWeaponScene, "tufek": TufekWeaponScene,
	"arcane": ArcaneWeaponScene, "yay": YayWeaponScene,
	"crossbow": CrossbowWeaponScene, "boomerang": BoomerangWeaponScene,
	"buz_asasi": BuzAsasiWeaponScene, "fisek": FisekWeaponScene,
	"pence": PenceWeaponScene, "topuz": TopuzWeaponScene,
	"uzunkilic": UzunkilicWeaponScene, "mizrak": MizrakWeaponScene, "gokkusagi": GokkusagiWeaponScene,
	"kalkan": KalkanWeaponScene, "yinyang": YinYangWeaponScene, "pompali": PompaliWeaponScene, "makineli": MakineliWeaponScene,
}

## Dükkandan satın alınan/başlangıçta sahip olunan silahlar - türü karışık
## olabilir ama en fazla bu kadar (başlangıç silahı dahil toplam). Herkes
## için aynı: WEAPON_ICON_SLOTS.size() ile birebir (kullanıcının çizdiği
## yıldız diyagramındaki 5 nokta) - artık "ana silah ayrı sayılır mı"
## sorusu yok, çünkü ayrı bir ana silah kavramı hiç yok.
## 2026-10-12 DENEME (kullanıcı): silah sınırı 5 -> 3 (8 kişilik oda yükü + net build kimliği); telafi: silah hasarı +%50 (weapon.gd WEAPON_DAMAGE_MULT), yakın dövüşe ek buff.
const MAX_OWNED_WEAPONS := 3

func get_max_owned_weapons() -> int:
	## Talon'un Ayna Formu (skill id 38, bkz. _skill_talon_mirror_form) 15sn
	## boyunca silah sayısını 2 katına çıkarır - buy_weapon_copy()'nin normal
	## 5 sınırını geçici olarak gevşetir ki gerçek kopyalar (kendi setup/
	## bonus/tier mantığıyla, bkz. o fonksiyon) oluşturulabilsin.
	if _talon_mirror_form_active:
		return MAX_OWNED_WEAPONS * 2
	return MAX_OWNED_WEAPONS

## owned_weapons ile SIRA/INDEX olarak birebir eşleşen gerçek node dizisi -
## GameManager.owned_weapons sadece veriyi (key/level/spent) tutar, bu dizi
## sahnedeki gerçek Weapon instance'larını tutar. Her node'a hangi silah
## türü olduğu "shop_key" meta'sıyla etiketlenir (bkz. set_owned_weapon_level).
var owned_weapon_nodes: Array = []


## HUD/stats panel gibi "tek bir silahın statlarını göster" ihtiyacı olan
## yerler için - başlangıç silahı (owned_weapon_nodes[0]) döner, hiç silah
## yoksa (normalde asla olmaz, herkes en az 1 tane ile başlar) null döner.
func get_primary_weapon():
	if owned_weapon_nodes.size() > 0 and is_instance_valid(owned_weapon_nodes[0]):
		return owned_weapon_nodes[0]
	return null


## Gösterge için "Saldırı Gücü" (stats_panel.gd + hud_stat_panel.gd ortak kaynağı): ilk silahın taban hasarı x Talon bonusu.
## weapon.gd _fire_at/_deal_beam_tick vuruş anında `damage * (1 + talon_damage_bonus)` uyguluyor (Talon pasif yükleri +%5/yük,
## Ayna Formu kopya cezası -%4/kopya); gösterge yalnız `w.damage` yazınca bu bonus sayıya hiç yansımıyordu (2026-11-13).
## Salvo/kubbe girdabı gibi kısa süreli cezalar bilerek katılmaz (sayı titremesin).
func get_displayed_attack_power() -> float:
	var w = get_primary_weapon()
	if w == null:
		return 0.0
	return float(w.damage) * maxf(1.0 + talon_damage_bonus, 0.0)


## Ağ silah SLOTU (main.gd'nin "weapon_keys" sırası = shop_key'i olan owned_weapon_nodes sırası = uzak kuklanın
## _weapon_icons index'i) - silaha bağlı efektler (Destiny püskürtmesi) iki ekranda aynı silahı bulsun diye.
func get_weapon_net_slot(w: Node) -> int:
	var slot: int = 0
	for node in owned_weapon_nodes:
		if not is_instance_valid(node) or str(node.get_meta("shop_key", "")).is_empty():
			continue
		if node == w:
			return slot
		slot += 1
	return -1


## [ikon Sprite2D, sprite_forward_angle_deg] - remote_player.gd get_weapon_icon_info ile AYNI imza (fx_enchant_sprite.gd
## silah takibi ikisini de aynı çağrıyla kullanır). Bulunamazsa boş dizi.
func get_weapon_icon_info(slot: int) -> Array:
	var i: int = 0
	for node in owned_weapon_nodes:
		if not is_instance_valid(node) or str(node.get_meta("shop_key", "")).is_empty():
			continue
		if i == slot:
			var icon: Sprite2D = node.get("icon_sprite") as Sprite2D
			return [icon, float(node.get("sprite_forward_angle_deg"))] if icon else []
		i += 1
	return []


## Yeni bir kopya ekler (satın alma VEYA kayıtlı oyunu geri yükleme için) -
## get_max_owned_weapons() doluysa hiçbir şey yapmadan false döner. Her kopya
## kendi icon_sprite/fire_timer'ıyla tamamen bağımsız ateş eder ve diğer
## silahler gibi kafanın üstünde KENDİ ayrı ikonuyla durur (grup/rozet yok -
## bkz. _reposition_weapon_icons).
func buy_weapon_copy(key: String, level: int, allow_duplicate: bool = false) -> bool:
	if owned_weapon_nodes.size() >= get_max_owned_weapons():
		return false
	## Her silahtan en fazla 1 (2026-10-14). Talon Ayna Formu kopyaları allow_duplicate ile muaf; çağıranlar defteri (GameManager.owned_weapons)
	## bundan ÖNCE yazdığı için asıl kontrol onlarda (GameManager.owns_weapon) - bu sadece son savunma.
	if not allow_duplicate:
		var seen: int = 0
		for n in owned_weapon_nodes:
			if is_instance_valid(n) and str(n.get_meta("shop_key", "")) == key:
				seen += 1
		if seen > 0:
			return false
	var scene: PackedScene = WEAPON_SCENES_BY_KEY.get(key)
	if not scene:
		return false
	var w = scene.instantiate()
	add_child(w)
	owned_weapon_nodes.append(w)
	w.set_meta("shop_key", key)
	if in_limbo:
		w.visible = false ## pazardan ruh hâlinde alındı: menüden dönünce görünür (set_limbo)
	if key == "dagger":
		_configure_dagger_melee(w)
	elif key == "pence":
		_configure_pence_melee(w)
	elif key == "topuz":
		_configure_topuz_melee(w)
	elif key == "uzunkilic":
		_configure_uzunkilic_melee(w)
	elif key == "mizrak":
		_configure_mizrak_melee(w)
	elif key == "kalkan":
		_configure_kalkan_melee(w)
	if w.has_signal("fired"):
		w.fired.connect(_on_weapon_fired.bind(w)) ## ateş eden silah (kubbe halkasından mı çalıyor, bkz. _on_weapon_fired)
	_apply_weapon_bonuses_to(w)
	apply_owned_weapon_tier(w, key, level)
	## Efsun: kayıtlı oyun geri yükleme / aynı sıradaki kaydın efsunu (yeni alınan silahta boş - no-op).
	_apply_enchant_to_weapon(owned_weapon_nodes.size() - 1)
	_reposition_weapon_icons()
	## Kullanıcı bildirimi: "karakterin silahları içeride gözükmemeli" -
	## oyun artık ev içindeyken başlayıp (bkz. house_interior.gd _ready())
	## birkaç saniye sonra silah seçim kartı açtığı için, seçilen İLK silah
	## tam olarak is_indoors=true iken buradan yaratılıyor. house_interior.gd
	## _enter_house()'daki gizleme SADECE o an zaten var olan silahları
	## kapsıyor - buraya sonradan eklenen bir kopyayı da aynı görünmez/donuk
	## duruma sokmak için burada ayrıca kontrol ediliyor.
	## DÜZELTME (kullanıcı bildirimi: "Fişek tüfek ve bıçak market alanın
	## içinde saldırı yapmaya devam ediyor") - dükkan SADECE seyyar satıcının
	## güvenli bölgesinin içinden açılabildiği için (etkileşim yarıçapı 80 <
	## bölge yarıçapı 264.6, bkz. traveling_merchant.gd/game_manager.gd) yeni
	## satın alınan HER silah is_in_merchant_zone=true İKEN doğuyordu - ama
	## set_combat_active() sadece bölgeye GİRİŞ/ÇIKIŞ GEÇİŞİNDE çalıştığı
	## için (bkz. _process_merchant_zone_state), zaten bölgedeyken doğan bu
	## yeni node hiç devre dışı bırakılmıyordu. is_indoors ile AYNI kontrol.
	if is_indoors or is_in_merchant_zone:
		w.visible = false
		w.process_mode = Node.PROCESS_MODE_DISABLED
	return true


## Geliştirmeler sekmesindeki "sat" - owned_weapon_nodes[index]'i tamamen
## kaldırır. shop_panel.gd _on_sell_weapon zaten "son silahını satamazsın"
## kontrolünü yapıyor, burası saf bir kaldırma fonksiyonu.
func remove_owned_weapon(index: int) -> bool:
	if index < 0 or index >= owned_weapon_nodes.size():
		return false
	var w = owned_weapon_nodes[index]
	owned_weapon_nodes.remove_at(index)
	if is_instance_valid(w):
		w.queue_free()
	_reposition_weapon_icons()
	return true


## ---------- Eşyalar (Items) ----------
func get_max_item_slots() -> int:
	return max_item_slots


## Items.DEFS[key]["stats"] içindeki her girdiyi player.gd'nin ilgili stat'ına
## uygular - sign=+1 satın alırken, sign=-1 satarken (birebir simetrik geri
## alma). Birkaç stat (dodge_chance/knockback_stat/max_health) özel işlem
## gerektiriyor (cap/eşleşen ikinci alan), geri kalan HER ŞEY dinamik set/get
## ile genel olarak uygulanıyor - bkz. items.gd üstündeki yorum.
## power_mult: kullanıcı isteği "sandık eşyalarının tier'ı olacak, tier
## başına güç %50 fazla" (bkz. Items.ITEM_TIER_POWER) - sandıktan gelen bir
## eşya Tier 2/3/4 ise buraya 1.5/2.0/2.5 geçilir, dükkandan düz satın alınan
## eşyalerde varsayılan 1.0 (Tier 1) ile eskisiyle birebir aynı davranır.
func _apply_item_stats(key: String, stat_sign: float, power_mult: float = 1.0) -> void:
	var def: Dictionary = Items.get_def(key)
	var stats: Dictionary = def.get("stats", {})
	for stat_name in stats:
		var delta: float = float(stats[stat_name]) * stat_sign * power_mult
		match stat_name:
			"dodge_chance":
				## Eşyalar için taşma başka bir stat'a DÖNÜŞMEZ (kullanıcı
				## isteği: "Maksimum stat sınırlarını geçemezler") - basitçe
				## cap'te kırpılır, satarken de aynı şekilde kırpılı kalır.
				dodge_chance = clamp(dodge_chance + delta, 0.0, 1.0) ## sınır kullanımda (dodge_cap)
			"knockback_stat":
				knockback_stat += delta
				knockback_force += delta
			"max_health":
				max_health = max(1.0, max_health + delta)
				if delta > 0.0:
					health += delta ## satın alırken de kart gibi anında iyileştirir
				health = clamp(health, 0.0, max_health)
				health_changed.emit(health, max_health)
			"shield_pen_percent":
				shield_pen_percent = clamp(shield_pen_percent + delta, 0.0, 1.0)
			_:
				if stat_name in self:
					set(stat_name, get(stat_name) + delta)
	_recompute_shield_protection()
	refresh_shield_stats()
	_apply_weapon_bonuses()
	stats_changed.emit() ## 2026-10-02: eşya al/sat/tüket sonrası ÖZELLİKLER paneli de güncellensin (eskiden sadece kartta)


## (2026-10-02) Satın alma artık acquire_item() - tarifli, parça tüketen, kademe slotlu (bkz. dosya sonundaki EŞYA SİSTEMİ
## bloğu). buy_item() orada eski çağrılar için ince bir sarmalayıcı olarak duruyor.


## Envanterden bir eşya kopyasını satar - GameManager.owned_items[index]'in
## KENDİSİ shop_panel.gd/inventory_panel.gd tarafından kaldırılır, burası
## sadece o kopyanın statlarını geri alır (sign=-1).
## BUG'DAN KORUMA: kopyanın satın alındığı GÜÇ (tier) ile AYNI çarpanla geri
## alınmalı - entry'nin kendi "power" alanı okunuyor (bkz. GameManager.
## owned_items'a eklerken bu alanın nasıl yazıldığına dair chest_menu.gd/
## shop_panel.gd notları). Yoksa Tier 2+ bir sandık eşyası satıldığında
## sadece Tier 1 kadarı geri alınır, fazlası KALICI olarak oyuncuda kalırdı.
func remove_owned_item(index: int) -> bool:
	if index < 0 or index >= GameManager.owned_items.size():
		return false
	var entry: Dictionary = GameManager.owned_items[index]
	var key: String = entry.get("key", "")
	## Eski kayıtlarda (2026-10-02 öncesi sandık eşyaları) "power" alanı olabilir - yeni sistemde her zaman 1.0.
	var power_mult: float = float(entry.get("power", 1.0))
	_apply_item_stats(key, -1.0, power_mult)
	return true


## Geliştirmeler sekmesindeki "Seviye Atlat" - SADECE owned_weapon_nodes[index]
## kopyasının seviyesini günceller, aynı türden başka kopyalar (varsa) hiç
## etkilenmez - her kopya kendi bağımsız geliştirmesine sahip.
func set_owned_weapon_level(index: int, level: int) -> void:
	if index < 0 or index >= owned_weapon_nodes.size():
		return
	var w = owned_weapon_nodes[index]
	if not is_instance_valid(w):
		return
	var key: String = w.get_meta("shop_key", "")
	apply_owned_weapon_tier(w, key, level)


## Silahların SAF (oto-atak) hali - hem dükkandan/sandıktan alınan kopyalar (buy_weapon_copy/
## set_owned_weapon_level) HEM Matthew'in başlangıç Tüftüf'ü bunu kullanır.
## Kullanıcı isteği (2026-09-25, efsun sistemi öncesi temizlik): "silahların pasif özelliklerini silip saf
## hallerine dönüştür, sadece oto ataklı formu kalsın (yayın 3 vuruşta bir 2 ok atması, buz asasının
## dondurması gibi)". Kullanıcının seçimleri:
##   1) Seviye silaha HİÇBİR şey vermez - eski _apply_*_tier fonksiyonlarının düz hasar/ateş hızı büyümesi ve
##      30/50/70/100 dönüm noktaları (ekstra ok, delme, sıçrama, kritik, kalkan delme, yarıçap, hız, hasar
##      çarpanı...) silindi. level parametresi sadece çağıran yerlerle imza uyumu için duruyor.
##   2) "Daha da sade": sadece ATIŞ BİÇİMİ kalır - durum efektleri silahlardan kaldırıldı: Hançer kanaması,
##      Tüftüf zehri + kalıcı gerçek hasarı + zehir-öncelikli hedeflemesi (weapon_tuftuf.tscn), Tabanca yükü,
##      Ateş Asası yakması, Pençe can emmesi.
## DÜZELTME (kullanıcı bildirimi 2026-09-26: "sadece statlar kalacaktı, bazılarını unutmuşsun - Arcane asası ve
## yay"): parantezdeki örnekler SİLİNECEK pasiflerdi, ilk turda yanlışlıkla korunmuştu. Artık da silindi: Yay'ın her
## 3. atışta +1 oku, Buz Asası donması + donmamışa öncelik (sahne), Tüfek'in 1 ek delmesi (sahne), Yıldırım'ın 1
## sıçraması (weapon.gd chain_jump_count 0), Arcane Asası infaz + stack patlaması. Bunların hepsi efsunlarda var
## (Ok Yağmuru, Buzul Asa/Buz Mızrağı, Delici Mermi, Zincir Yıldırım). Kalan tek şey silahın temel ATIŞ ŞEKLİ:
## mermi/ışın/bumerang gidip dönme/Fişek-Ateş Asası patlayan mermisi/yakın dövüş savuruşu + statlar.
## weapon.gd/projectile.gd/enemy.gd'deki kanama/zehir/yük/yakma/can emme/kalkan delme/çoklu ok/donma ALTYAPISI
## bilerek duruyor (değer 0 = no-op) - efsun sistemi bu alanları doldurarak kullanır.
## Tüfek'in saldırı gücü oranı eskiden BURADA sahnedeki 0.9'un üstüne yazılıyordu (1.95). Kullanıcı isteği (2026-09-30):
## "tüfeğin saldırı gücü oranını %160'a düşür" - değer artık TEK kaynak olarak scenes/weapon_tufek.tscn'de (1.6): sahneyi
## doğrudan okuyan "Kopyanı Öldür" görev kopyası (mission_player_copy.gd) da gerçek oranı kullansın diye override kaldırıldı.
## Seviye (dükkan kapalı) silaha hiçbir şey vermiyor; fonksiyon çağıranlar için duruyor (bkz. buy_weapon_copy).
func apply_owned_weapon_tier(w, _key: String, _level: int) -> void:
	if not is_instance_valid(w):
		return


## ================================================================ EFSUN SİSTEMİ (2026-09-25)
## Tasarım belgesi: claude.ai/code/artifact/71096889-a741-4268-8db1-7a097bba9f2d. Bir silah kopyasının efsunu
## GameManager.owned_weapons[i]["enchant"] = {"id", "steps": [kart gücü...], "askin": float} içinde tutulur (kopya
## silinince/satılınca kaydıyla birlikte kayar - owned_weapon_nodes ile aynı sıra). Silah düğümü bunu set_enchant ile
## kendi davranış scriptine çevirir (weapon.gd). Kart ekranı: enchant_screen.gd, havuz: enchant_pool.gd.
const EnchantFxScript := preload("res://scripts/enchant_fx.gd")


func _apply_enchant_to_weapon(index: int) -> void:
	if index < 0 or index >= owned_weapon_nodes.size() or index >= GameManager.owned_weapons.size():
		return
	var w = owned_weapon_nodes[index]
	if not is_instance_valid(w) or not w.has_method("set_enchant"):
		return
	var entry: Dictionary = GameManager.owned_weapons[index]
	if str(entry.get("key", "")) != str(w.get_meta("shop_key", "")):
		return
	EnchantDefs.ensure_trait(entry) ## kalıcı özellik: silahı alan herkes doğuştan efsunla başlar (bkz. EnchantDefs.TRAITS)
	w.set_enchant(entry.get("enchant", {}))


## Efsun ekranında seçilen kart (bkz. EnchantPool.build) uygulanır. 2026-09-30 yeni set: kayıt {"id", "ups": [..], "final"} -
## geliştirmeler rastgele sırayla gelir (kart "up" indeksini taşır), nadirlik ve Aşkın yok (bkz. enchant_defs.gd dosya başı).
func apply_enchant_choice(choice: Dictionary) -> void:
	var kind: String = str(choice.get("type", ""))
	var slot: int = int(choice.get("slot", -1))
	var entry: Dictionary = GameManager.owned_weapons[slot] if slot >= 0 and slot < GameManager.owned_weapons.size() else {}
	match kind:
		"temel":
			entry["enchant"] = {"id": str(choice["id"]), "ups": [], "final": false}
		"step":
			var ups: Array = (entry["enchant"] as Dictionary).get("ups", [])
			if not ups.has(int(choice.get("up", 0))):
				ups.append(int(choice.get("up", 0)))
			entry["enchant"]["ups"] = ups
		"final":
			entry["enchant"]["final"] = true
		"plus":
			## Final sonrası sınırsız güçlendirme (demirci, weapon_shop_logic.gd buy_wplus): yalnız stat.
			entry["enchant"]["plus"] = EnchantDefs.plus_count(entry["enchant"]) + 1
		"general_rp":
			GameManager.enchant_reaction_power += EnchantDefs.GENERAL_REACTION_POWER
		"general_dmg":
			GameManager.enchant_damage_percent += EnchantDefs.GENERAL_DAMAGE_PERCENT
		"gold":
			## Altın kesesi kartı: elit sandığın yerinden sol üstteki altın paneline fışkırır (bkz. gold_reward_fx.gd, enchant_screen.gd).
			if choice.has("fx_from"):
				GoldRewardFx.give_from_screen(get_tree(), int(choice.get("gold", 10)), choice["fx_from"],
						StringName(str(choice.get("fx_source", ""))))
			else:
				GoldRewardFx.give(get_tree(), int(choice.get("gold", 10)), global_position, true)
		"shield_pick", "shield_up":
			## Kalkan efsunu (bkz. shield_enchant_defs.gd): Standart'ın yerine geçer / geliştirir. Tür değişimi görsele ve
			## ağa _owned_shield_type_key üzerinden kendiliğinden yansır (baloncuk rengi, main.gd "shield_type").
			ShieldEnchantDefs.apply(choice)
			refresh_shield_stats()
			var shield_col: Color = ShieldEnchantDefs.TYPES.get(_owned_shield_type_key(), {}).get("color", Color(0.6, 0.8, 1.0))
			EnchantFxScript.play(get_tree(), "ring", global_position, {"radius": 70.0, "color": shield_col, "duration": 0.6})
			EnchantFxScript.play(get_tree(), "burst", global_position, {"palette": "spark", "count": 16, "speed": 120.0, "life": 0.5})
	if slot >= 0 and kind in ["temel", "step", "final", "plus"]:
		_apply_enchant_to_weapon(slot)
		var col: Color = EnchantDefs.element_color(EnchantDefs.element_of(str(choice.get("id", "")), str(entry.get("key", ""))))
		EnchantFxScript.play(get_tree(), "ring", global_position, {"radius": 70.0, "color": col, "duration": 0.6})
		EnchantFxScript.play(get_tree(), "burst", global_position, {"palette": "spark", "count": 16, "speed": 120.0, "life": 0.5})


## Host'ta olan ve bu oyuncuya ait efsun olayı (bkz. enemy.gd _notify_enchant_owner, NetworkManager.enchant_event).
func on_enchant_event(event: String, data: Dictionary) -> void:
	match event:
		"heal":
			heal(float(data.get("amount", 0.0)))
		"gold":
			GameManager.gold += int(data.get("amount", 1))
		## Yetenek evrimi Assasin "Av Zinciri": Şahin Hamlesi / kunai ile işaretlenen yaratık öldü (enemy.gd "evo_kill" bayrağı).
		"assasin_dash_kill":
			_assasin_dash2_on_kill()
		_:
			for w in owned_weapon_nodes:
				if is_instance_valid(w) and w.has_method("on_enchant_event"):
					w.on_enchant_event(event, data)


## Yetenek kullanıldı (bkz. _play_cast_animation) - Fırtına Kovanı gibi "yetenek kullanınca" efsunları.
func _notify_enchants_skill_used() -> void:
	for w in owned_weapon_nodes:
		if is_instance_valid(w) and w.has_method("on_enchant_skill_used"):
			w.on_enchant_skill_used()


func _notify_enchants_dodge() -> void:
	for w in owned_weapon_nodes:
		if is_instance_valid(w) and w.has_method("enchant_on_dodge"):
			w.enchant_on_dodge()


## Efsun engelleme şansı (en yüksek silah) + her silahın hasar tepkisi. 0 dönerse vuruş engellendi.
const ENCHANT_BLOCK_CAP := 0.35

func _enchant_owner_damaged(amount: float, source: Node) -> float:
	var block: float = 0.0
	for w in owned_weapon_nodes:
		if is_instance_valid(w) and w.has_method("enchant_block_chance"):
			block = maxf(block, float(w.enchant_block_chance()))
	if block > 0.0 and randf() < minf(block, ENCHANT_BLOCK_CAP):
		for w in owned_weapon_nodes:
			if is_instance_valid(w) and w.has_method("enchant_on_blocked"):
				w.enchant_on_blocked(amount, source)
		_spawn_floating_text("ENGEL", Color(0.85, 0.9, 1.0))
		return 0.0
	var out: float = amount
	for w in owned_weapon_nodes:
		if is_instance_valid(w) and w.has_method("enchant_on_owner_damaged"):
			out = float(w.enchant_on_owner_damaged(out, source))
	return out


## Ölümcül darbe: bir efsun ölümü atlatıyorsa (Küllerinden Doğuş) true.
func _enchant_cheat_death() -> bool:
	for w in owned_weapon_nodes:
		if is_instance_valid(w) and w.has_method("enchant_cheat_death") and w.enchant_cheat_death():
			return true
	return false


## Öldürme bildirimi (host'ta bizzat ya da RPC ile) - Anka Kuşu sayacı, Kelle Avcısı...
func _notify_enchants_kill(is_boss_kill: bool, pos: Vector2) -> void:
	for w in owned_weapon_nodes:
		if is_instance_valid(w) and w.has_method("on_enchant_event"):
			w.on_enchant_event("kill", {"boss": is_boss_kill, "pos": pos})


## Oyuncu geneli efsun hızlanması (tüm silahlar) - Buz Tahtı, Napalm Fişeği V.
var _enchant_haste: float = 0.0
var _enchant_haste_until_msec: int = 0

func enchant_haste(pct: float, dur: float) -> void:
	var now: int = Time.get_ticks_msec()
	_enchant_haste = maxf(_enchant_haste if now < _enchant_haste_until_msec else 0.0, pct)
	_enchant_haste_until_msec = maxi(_enchant_haste_until_msec, now + int(dur * 1000.0))


func enchant_haste_value() -> float:
	## + Shaman "Savaş Ritmi" (shaman_e2) buff'ı: totem alanındaki oyuncular +%15 saldırı hızı (weapon.gd _effective_fire_wait okur).
	return (_enchant_haste if Time.get_ticks_msec() < _enchant_haste_until_msec else 0.0) + _evo_buff("atk_speed") + _meta_rage_haste() ## + Kızgınlık (madde 888)


## Efsun kalıcı kazançları (Ruh Hasadı: saldırı gücü, Kan Lordu: maksimum can) - Savaş Şevki ile aynı yol.
func enchant_add_attack_power(amount: float) -> void:
	if amount <= 0.0:
		return
	damage_bonus += amount
	_apply_weapon_bonuses()
	_spawn_floating_text(Loc.t("+%d saldırı gücü") % int(round(amount)), Color(0.8, 0.55, 1.0))


func enchant_add_max_health(amount: float) -> void:
	if amount <= 0.0:
		return
	max_health += amount
	health = minf(max_health, health + amount)
	health_changed.emit(health, max_health)


## Kısa efsun yenilmezliği (Hayvan Hücumu V: atılma sırasında hasar yok) - bkz. take_damage.
var _enchant_invuln_until_msec: int = 0

func enchant_invuln(dur: float) -> void:
	_enchant_invuln_until_msec = maxi(_enchant_invuln_until_msec, Time.get_ticks_msec() + int(dur * 1000.0))


## Efsun atılması (Pençe Hayvan Hücumu) - Talon Q'nun atılmasıyla aynı hareket kilidi/tween; yolundaki düşmanlara
## vuruş çağıranın işi (hits_fn: yol oranı 0..1 ile çağrılır).
func enchant_dash(target_pos: Vector2, duration: float, hits_fn: Callable = Callable()) -> void:
	if _talon_dashing or is_dead or is_downed:
		return
	var start_pos: Vector2 = global_position
	target_pos = IslandSafety.safe_dash_end(start_pos, target_pos)
	_talon_dashing = true
	_talon_dash_pose_dir = CharAnim.dir_from_vector(target_pos - start_pos)
	var tw := create_tween()
	tw.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.set_trans(Tween.TRANS_QUART)
	tw.set_ease(Tween.EASE_OUT)
	tw.tween_method(func(t: float) -> void:
		if not is_instance_valid(self):
			return
		global_position = start_pos.lerp(target_pos, t)
		if hits_fn.is_valid():
			hits_fn.call(t)
	, 0.0, 1.0, duration)
	await tw.finished
	_talon_dashing = false


## Efsunun kısa hız artışı - daha güçlü bir yetenek hızlanması sürüyorsa onu EZMEZ (apply_temp_speed_boost tek kanal).
func enchant_speed_buff(percent: float, duration: float) -> void:
	if _temp_speed_boost_timer > 0.0 and _temp_speed_boost_percent > percent:
		return
	apply_temp_speed_boost(percent, duration, false)


var _enchant_dr: float = 0.0
var _enchant_dr_until_msec: int = 0

## Kısa süreli hasar azaltma (Topuz Ağır Darbe V) - bkz. take_damage.
func enchant_damage_reduction(percent: float, duration: float) -> void:
	_enchant_dr = clampf(percent, 0.0, 0.9)
	_enchant_dr_until_msec = Time.get_ticks_msec() + int(duration * 1000.0)


func enchant_damage_taken_mult() -> float:
	if _enchant_dr > 0.0 and Time.get_ticks_msec() < _enchant_dr_until_msec:
		return 1.0 - _enchant_dr
	return 1.0


## All weapons currently equipped (başlangıç silahı DAHİL, hepsi
## owned_weapon_nodes'ta - ayrı bir "ana silah" yok), used so a single
## upgrade (e.g. "menzil") can apply to everything the player owns.
func _all_weapons() -> Array:
	return owned_weapon_nodes


## Kafanın üstünde silah ikonlarının duracağı sabit noktalar - kullanıcının
## çizdiği yıldız diyagramına göre birebir 5 nokta: owned_weapon_nodes[0]
## (başlangıç silahı) tam üstte en yüksekte, sonraki ikonlar sırayla sağ
## üst / sol üst / sağ / sol konumlara yerleşiyor. Toplam her zaman en fazla
## 5 = bu dizinin boyutu = get_max_owned_weapons() - taşma olmaz. Her kopya
## HER ZAMAN kendi ayrı ikonunda durur - grup/rozet/gizleme YOK, hepsi aynı
## muameleyi görür (hiçbiri "özel/ana" değil).
const WEAPON_ICON_SLOTS: Array[Vector2] = [
	Vector2(0, -125),   ## başlangıç silahı - tam üstte (can/kalkan barının biraz üzerinde dursun diye -95'ten -125'e çekildi)
	Vector2(62, -70),   ## sağ üst
	Vector2(-62, -70),  ## sol üst
	Vector2(92, -28),   ## sağ
	Vector2(-92, -28),  ## sol
]


## owned_weapon_nodes'taki HER kopya (sıra/index'e göre) kendi ayrı ikon
## slotunu alır (en fazla WEAPON_ICON_SLOTS.size() kadar, bire bir eşleşir -
## taşma olmaz, bkz. get_max_owned_weapons).
## Helper: find the index of a weapon in owned_weapon_nodes.
func _get_weapon_index(weapon: Node) -> int:
	return owned_weapon_nodes.find(weapon)


func _reposition_weapon_icons() -> void:
	var iconed: Array = []
	for w in owned_weapon_nodes:
		if not is_instance_valid(w):
			continue
		if w.has_method("set_icon_offset") and "icon_sprite" in w and w.icon_sprite != null:
			iconed.append(w)
	for i in range(iconed.size()):
		var slot: Vector2 = WEAPON_ICON_SLOTS[min(i, WEAPON_ICON_SLOTS.size() - 1)]
		var w = iconed[i]
		w.set_icon_offset(slot)
		if w.icon_sprite and not w.is_reloading:
			w.icon_sprite.visible = true


## Pushes every accumulated level-up bonus onto one weapon. Called for every
## weapon whenever a relevant card is picked, and once for a newly bought
## staff so it starts with whatever the player has already picked up.
func _apply_weapon_bonuses_to(w) -> void:
	if not is_instance_valid(w):
		return
	if w.has_method("set_range_bonus"):
		w.set_range_bonus(weapon_range_bonus)
	if w.has_method("set_pet_range_mult"):
		w.set_pet_range_mult(_pet_range_mult) ## Minik Cadı büyüsü sürerken alınan silah da +%15 menzille başlar (madde 509)
	if w.has_method("set_damage_bonus"):
		w.set_damage_bonus(damage_bonus)
	if w.has_method("set_fire_rate_mult"):
		## Eldiven/Kaos Kitabı: item_fire_rate_percent (additive %saldırı hızı
		## havuzu) - Elara pasifi gibi mult'u düşürerek uygulanıyor (düşük
		## mult = daha hızlı saldırı).
		## item_fire_rate_percent üst sınırı %90 - aşırı yığılma negatif çarpana yol açmasın.
		## Ruhani Yetenek "Adc": +%30 saldırı hızı aynı additive havuza girer (bkz. spirit_attack_speed).
		## Talon'un eski "canı azalınca saldırı hızı artışı" pasifi (bkz.
		## _talon_passive_fire_rate_mult, artık silindi) burada çarpılıyordu -
		## yeni pasif (bkz. _passive_talon) saldırı hızını DEĞİL, saldırı
		## gücünü/hasar azaltmayı etkiliyor, bu yüzden bu formülden çıkarıldı.
		w.set_fire_rate_mult(get_attack_interval_mult())
	if w.has_method("set_crit_chance_bonus"):
		w.set_crit_chance_bonus(crit_chance_bonus)
	if w.has_method("set_crit_damage_bonus"):
		w.set_crit_damage_bonus(crit_damage_bonus)


func _apply_weapon_bonuses() -> void:
	for w in _all_weapons():
		_apply_weapon_bonuses_to(w)


## Karakterler LPC generator'da tasarlanıp Characters.DEFS'e kaydediliyor
## (bkz. scripts/characters.gd). Kareler 64x64; standart boy iki kez %10
## küçültüldü (2.1 → 1.89 → 1.701) - DEFS'te ayrıca "scale" verilmeyen her
## karakter otomatik bu standartta yüklenir.
const DEFAULT_ANIM_SCALE := Vector2(1.27575, 1.27575)
const DEFAULT_ANIM_OFFSET := Vector2(0, -5)


## Artık herkes ortak "ana silah"la (bkz. Characters.MAIN_WEAPON) başlıyor -
## karakterin kendi eski oto-saldırısı (mermi/pençe/vs.) tamamen kapatıldı,
## sadece bu tek yakın dövüş silahı kullanılıyor. R tuşuyla çalışan karakter
## yeteneği (skill/ulti) bundan ayrı, hiç değişmedi. CombatTuning artık karaktere
## göre değil, bu tek paylaşılan silaha göre sabit bir id ile anahtarlanıyor.
const MAIN_WEAPON_TUNING_ID := 0


## Kullanıcı isteği (bkz. EntityScale): oynanabilir karakterin GÖVDE çemberini
## ve kalkan baloncuğunu %5 küçültür.
## Görselin (anim) ölçeği BURADA değil _load_character_frames()'te
## küçültülüyor, çünkü oradaki char_base_anim_scale "gerçek taban" olarak her
## yerde kullanılıyor (ateş sarsıntısı sonrası geri dönüş, canlanma, Talon'un
## Devleşme ultisi) - tabanı orada ölçeklemek hepsini tutarlı tutar.
func _apply_entity_size_scale() -> void:
	EntityScale.shrink_collision(get_node_or_null("CollisionShape2D"))
	## Kalkan baloncuğu karakterin etrafını saran bir görsel - karakter %5
	## küçülünce baloncuk da küçülmezse orantısız geniş kalırdı.
	var bubble: Node2D = get_node_or_null("ShieldVisual/BubbleSprite")
	if bubble:
		bubble.scale *= EntityScale.ATTACHED_SIZE ## kalkan gövdeyle birlikte küçülmez (bkz. EntityScale.ATTACHED_SIZE)


func _load_character_frames() -> void:
	var def: Dictionary = Characters.get_def(GameManager.selected_char_id)
	var path: String = def["frames"]
	if ResourceLoader.exists(path):
		var loaded_frames = load(path)
		if loaded_frames and anim:
			anim.sprite_frames = loaded_frames
	if anim:
		anim.modulate = Color(1, 1, 1, 1)
		base_modulate = anim.modulate
		## Kullanıcı isteği ("tüm oynanabilir karakterleri %5 küçült"): global
		## küçültme çarpanı anim.scale'e değil TABANA uygulanıyor - aşağıdaki
		## karakter tanımı ölçeği (Characters.DEFS "scale") her yerde bu
		## değişken üzerinden kullanılıyor.
		char_base_anim_scale = def.get("scale", DEFAULT_ANIM_SCALE) * EntityScale.SIZE
		anim.scale = char_base_anim_scale * _pet_size_mult
		anim.offset = def.get("offset", DEFAULT_ANIM_OFFSET)
		_hadime_base_offset = anim.offset ## Hadime Q'daki havaya süzülme bu tabana eklenir
		cadi_base_offset = anim.offset ## Cadı'nın süpürgesine binince (her karakter) yükselme bu tabana eklenir
	else:
		base_modulate = Color(1, 1, 1, 1)
		char_base_anim_scale = DEFAULT_ANIM_SCALE * EntityScale.SIZE
	_always_walk = def.get("always_walk", false)
	_run_anim_speed_ratio = float(def.get("run_speed_ratio", RUN_ANIM_SPEED_RATIO))
	## "read_<yön>" klibi olan karakterler dükkan/kart seçim ekranları açıkken okuma pozuna geçer - bunu
	## oyun duraklatılmışken de çalışan ayrı bir düğüm izler (bkz. ReadingUiWatcher).
	if anim and anim.sprite_frames and anim.sprite_frames.has_animation("read_down") and not has_node("ReadingUiWatcher"):
		var reading_watcher := ReadingUiWatcher.new()
		reading_watcher.name = "ReadingUiWatcher"
		add_child(reading_watcher)
	## Evcil hayvan (2026-10-12): menüde seçilen köpek / papağan (bkz. _setup_pet).
	_setup_pet()
	## Silah kurulumu artık burada YOK - hiçbir karakterin ayrı bir "ana
	## silahı" olmadığı için herkesin başlangıç silahı (bkz.
	## STARTING_WEAPON_BY_CHAR) tamamen standart yoldan, _ready()'deki
	## _grant_starting_weapon()/buy_weapon_copy() akışıyla kurulur - burada
	## karaktere özel hiçbir dallanma gerekmez. _melee her zaman true (bkz.
	## _on_weapon_fired - şu anki tüm karakterler için zaten hep öyleydi).
	_melee = true
	lifesteal_percent = def.get("lifesteal", 0.0)
	thorns_reflect_percent = def.get("thorns_reflect_percent", 0.0)
	low_hp_damage_reduction = def.get("low_hp_damage_reduction", 0.0)
	low_hp_threshold = def.get("low_hp_threshold", 0.0)
	## Generator'dan çıkan karakterlerin gölgesi karelerin içinde gömülü
	## geldiği için ayrı gölge blob'u kullanılmıyor - İSTİSNA: DEFS'te "ground_shadow" veren karakter (Vampir Çocuk: yeni
	## sprite sayfalarında gömülü gölge yok) piksel elips ayak gölgesi alır (bkz. ground_shadow.gd, remote_player.gd ile ortak).
	if shadow:
		if not GroundShadow.apply_to(shadow, def):
			shadow.visible = false


## Matthew artık kendi ana silahını elle kurmuyor - herkes gibi
## weapon_tuftuf.tscn'i STARTING_WEAPON_BY_CHAR üzerinden normal bir
## owned_weapons kopyası olarak alıyor (bkz. _ready()/_grant_starting_
## weapon/buy_weapon_copy), o sahnenin içindeki her şey (ikon/dart tier
## dizileri, zehir statları, ateş sesi) zaten hazır - elle kopyalamaya
## gerek yok.

## "dagger" (ortak bıçak): tek bir generic weapon.gd sahnesi
## (weapon_dagger.tscn) tüm karakterler için aynı, sadece Characters.
## MAIN_WEAPON konfigürasyonu runtime'da configure_melee() ile üstüne
## uygulanıyor - eskiden bu, sabit "$Weapon" node'unun karakter yüklenirken
## bir kere yapılandırılmasıydı, şimdi her "dagger" kopyası
## instantiate edildiğinde (buy_weapon_copy) aynı şekilde çalışıyor.
func _configure_dagger_melee(w) -> void:
	if not w.has_method("configure_melee"):
		return
	var mw: Dictionary = Characters.MAIN_WEAPON
	## CombatTuning (F9 debug paneli): kaydedilmiş ince ayarlar varsa
	## bıçağın varsayılanlarının üzerine geçer - karaktere göre değil, tek
	## paylaşılan silaha göre (MAIN_WEAPON_TUNING_ID) tutuluyor.
	var rot_deg: float = rad_to_deg(mw.get("slash_fx_rotation_offset", 0.0))
	rot_deg = CombatTuning.get_value(MAIN_WEAPON_TUNING_ID, "rotation_offset_deg", rot_deg)
	var scale_mult: float = CombatTuning.get_value(MAIN_WEAPON_TUNING_ID, "scale_mult", 1.0)
	w.configure_melee(
		mw.get("melee_range", 110.0),
		mw.get("melee_aoe_radius", 60.0),
		mw.get("melee_aoe_damage", 0.5),
		mw.get("attack_sounds", []),
		mw.get("slash_fx", ""),
		mw.get("slash_fx_offset", 95.0),
		deg_to_rad(rot_deg),
		mw.get("melee_hit_segments", 1),
		scale_mult,
		mw.get("attack_sound_volume_db", -12.0),
		mw.get("slash_fx_fixed_rotation", false),
		mw.get("slash_fx_mirror", false))


## Pençe: dagger'ın aksine karakter tanımına (Characters.MAIN_WEAPON) değil,
## sabit kendi değerlerine göre yakın dövüşe alınır - kısa menzil, hafif alan
## hasarı ve kendi savuruş efekti (bkz. Pençeler Özellikleri.txt, fx_pence_slash.tscn).
## Ses efekti sağlanmadığı için attack_sounds boş bırakıldı (sessiz savuruş).
func _configure_pence_melee(w) -> void:
	if not w.has_method("configure_melee"):
		return
	## slash_fx_offset = 18.0 (Dagger/MAIN_WEAPON ile birebir aynı, bkz.
	## Characters.MAIN_WEAPON yorumu). lunge_range_ratio ARTIK VERİLMİYOR
	## (varsayılan 0.0'a düştü, bkz. weapon.gd melee_lunge_range_ratio) -
	## eskiden 0.85 idi (attack_range'in sabit bir oranı kadar, hedefin gerçek
	## mesafesinden BAĞIMSIZ bir noktaya giderdi). Kullanıcı bunun net şekilde
	## YANLIŞ olduğunu bildirdi: "yaratıkların üstüne saldırmıyor... hedefin
	## üzerine gidip vurması gerekiyor" - yani ikon artık HER ZAMAN hedefin O
	## ANKİ gerçek konumuna gidiyor (Dagger'ın hep yaptığı gibi), sabit bir
	## atılım mesafesine değil.
	## hit_segments = 2 (eskiden 1) - Dagger'ın 3 parçalı savuruşuna benzer,
	## tek bir donuk lunge yerine iki hızlı pençe darbesi ("yeterli
	## animasyona/savurma hareketine sahip değil" şikayeti - bkz. Dagger'ın
	## Characters.MAIN_WEAPON'daki melee_hit_segments=3 referansı).
	## 2026-10-17 alan 60 -> 80 px (kullanıcı: "pençe çok güçsüz"; menzil en kısa + alan en küçüktü, Topuz 95).
	## 2026-11-14 denge turu: alan payı 0.5 -> 0.35 (Tırpan en yüksek yakın dövüş oranı + alan + kanamayı birlikte taşıyordu; sahne oranı 1.35 -> 1.25).
	w.configure_melee(110.0, 80.0, 0.35, ["res://assets/audio/claw_slash.mp3"], "res://scenes/fx_pence_slash.tscn", 8.0, 0.0, 2, 1.0, -12.0, false, false)


## Topuz: "yere daire şeklinde alan hasarı" (bkz. topuzun özellikleri.txt) -
## Şovalye Adam'ın gürz darbesiyle AYNI görsel yaklaşım: efekt saldırı yönüne
## göre DÖNMEZ (slash_fx_fixed_rotation=true), sadece hangi tarafta belireceği
## yöne göre aynalanır (slash_fx_mirror=true) - "yere çakılmış" gibi hep aynı
## açıda durur. Dagger'a göre daha geniş bir alan hasarı yarıçapı (95 vs 60)
## ile "daire şeklinde" vurgusu karşılanıyor. Savuruş sesi AttackSound'dan
## (weapon_topuz.tscn), darbe sesi fx_topuz_slash.tscn'in kendi "Sound"
## node'undan (fx_animation.gd otomatik çalar) geliyor - iki ayrı ses.
## slash_fx_offset = 18.0 (Dagger/MAIN_WEAPON ile aynı, bkz. _configure_pence_melee
## yorumu). lunge_range_ratio ARTIK VERİLMİYOR (bkz. aynı yorumdaki geri
## alma gerekçesi - sabit değil, hep gerçek hedefe gider). hit_segments YİNE
## 1 kalıyor (Pençe/Uzunkılıç'ın aksine) çünkü Topuz tek, ağır bir gürz
## darbesi - flurry değil, tek bir vuruş.
## 2026-10-20 denge turu (BALANCE_REV 94): alan payı %50 -> %35. Kayıtlarda Topuz en çok hasar yapan silah (bir koşuda toplamın %55'i): tek hedefte sıradan
## (%132 / 1,59 sn) ama 95 px alanın içindeki SINIRSIZ düşmana yarı hasar + 110 px Sismik Dalga; kalabalıkta toplam ~7,1 -> ~5,9 saldırı gücü/sn.
const TOPUZ_AOE_PERCENT := 0.35


func _configure_topuz_melee(w) -> void:
	if not w.has_method("configure_melee"):
		return
	w.configure_melee(120.0, 95.0, TOPUZ_AOE_PERCENT, [], "res://scenes/fx_topuz_slash.tscn", 8.0, 0.0, 1, 1.0, -12.0, true, true)


## Uzunkılıç (2026-09-26, "artık etrafımızda dönmesi yerine hedeflediği düşmana doğru savurulsun"): hedefe atılıp
## üstünden geniş bir yay çizen savuruş - görseli ve temas zamanı weapon.gd _start_sword_swing / scripts/
## sword_swing_math.gd'de (savuruş efekti sahnesi burada verilmiyor, kılıç kendi hilalini çizer). Tek, bölünmemiş vuruş
## (hit_segments 1); süpürülen alan (55 px) içindeki herkes TAM hasar alır (aoe_percent 1.0) - eski dönen kılıç da
## değdiği herkese tam hasar veriyordu, kılıcın "kalabalığa karşı" kimliği korunuyor. Ses: weapon_uzunkilic.tscn'nin
## kendi AttackSound'u (3 kılıç sesi).
## NERF (2026-10-10, "kılıç inanılmaz güçlü"): süpürülen alandaki ikincil hedefler artık 1,0 yerine bu oranda hasar alır (ana hedef tam hasar; Bıçak/Topuz/Pençe zaten %50).
## Saldırı gücü oranı weapon.gd SWORD_AP_RATIO'da.
const UZUNKILIC_AOE_PERCENT := 0.7


func _configure_uzunkilic_melee(w) -> void:
	if not w.has_method("configure_melee"):
		return
	w.configure_melee(115.0, 55.0, UZUNKILIC_AOE_PERCENT, [], "", 8.0, 0.0, 1, 1.0, -12.0, false, false)


## Mızrak (madde 305): düz saplama, hattaki herkese TAM hasar - hat ve zaman weapon.gd _mizrak_contact / scripts/mizrak_thrust_math.gd'de
## (alan hasarı yarıçapı burada kullanılmaz: 0). Tek, bölünmemiş vuruş. Ses: Uzunkılıç'ın savurma sesleri (hızlı hava yarma).
func _configure_mizrak_melee(w) -> void:
	if not w.has_method("configure_melee"):
		return
	w.configure_melee(150.0, 0.0, 0.0, ["res://assets/audio/uzunkilic_swing_1.wav", "res://assets/audio/uzunkilic_swing_2.wav",
		"res://assets/audio/uzunkilic_swing_3.wav"], "", 8.0, 0.0, 1, 1.0, -10.0, false, false)


## Kalkan (madde 338): geniş darbe, önündeki herkese TAM hasar + 45 px itme - alan ve zaman weapon.gd _kalkan_contact /
## scripts/kalkan_bash_math.gd'de (alan hasarı yarıçapı burada kullanılmaz: 0). Tek, bölünmemiş vuruş. Ses: sahnenin AttackSound'u
## (kalkan_isabet_1/2, random_sfx_player.gd; 2026-11-09 madde 505), çarpma ANINDA çalar (weapon.gd _kalkan_contact).
func _configure_kalkan_melee(w) -> void:
	if not w.has_method("configure_melee"):
		return
	w.configure_melee(110.0, 0.0, 0.0, [], "", 8.0, 0.0, 1, 1.0, -8.0, false, false)


## Fizik interpolasyonu: bu adımdan ÖNCEKİ konum - _process'te buna yapışan görseller
## (hasar sayıları, auralar) çizilen konumu bulsun diye (bkz. PhysicsInterp.visual_position).
var _interp_prev_pos: Vector2 = Vector2.ZERO
var _interp_prev_frame: int = -1


func _physics_process(delta: float) -> void:
	_interp_prev_pos = global_position ## bkz. PhysicsInterp.visual_position
	_interp_prev_frame = Engine.get_physics_frames()
	_refresh_ui_skill_block() ## dükkan/envanter açıkken yetenek tuşları kilitli (bkz. _skill_keys_blocked); erken dönüşlerden ÖNCE
	_refresh_korsan_gold_ap() ## Korsan pasifi: cüzdandaki her 30 altın = +1 saldırı gücü (yüzde payından ÖNCE, taban buna göre)
	_refresh_item_ap_percent() ## eşya saldırı gücü yüzdesi + Ahenk Bastiyonu (bkz. _refresh_item_ap_percent)
	_update_balance_windows() ## Shift ipucu "BU OYUNDA": güçlendirme açıkken verilen hasar
	## "efekt sistemi" (ölüm.png/diriltme.png/kalp.png): durum ne olursa
	## olsun HER karede reaktif olarak güncelleniyor - bkz. fonksiyonların
	## kendi üstündeki DÜZELTME notları.
	_update_death_status_fx()
	_update_revive_rewind_fx()
	## Vampir Çocuk (sadece o karakterde iş yapar): ölürken/düşerken formu ve yarasaları kapatır,
	## silah çekilme animasyonunu ilerletir. Aşağıdaki is_downed/is_dead erken dönüşlerinden ÖNCE
	## olmalı - yoksa ölen bir oyuncunun silahları hiç geri gelmezdi.
	_process_vampir(delta)
	## Suriyeli Hadime: süzülme/Karabasan/hayalet görünümü + ceset - ölü/düşmüşken de (hayalet tam o sırada) çalışmalı.
	_process_hadime_visuals(delta)
	## Cadı: şişe/süpürge görseli + süpürgeye binen HER karakterin yükselmesi; ölünce/düşünce süpürgeden iner (Hadime'den SONRA -
	## binen bir Hadime'nin ofsetini süpürge belirler).
	_process_cadi_visuals(delta)
	## Şovalye R: kollar açık klipte havada süzülme + titreme (Cadı süpürgesinden SONRA; ikisi aynı anda olmaz).
	_process_paladin_levitate(delta)
	## Shaman Elemental Golem (R): darbeler/Q-E bekleme sayaçları/silah çekilmesi - ölü/düşmüşken formu kapatıp silahları
	## geri çıkarabilsin diye erken dönüşlerden ÖNCE (Vampir'le aynı sebep).
	_process_shaman_golem(delta)
	## Matthew (2026-10-12 rework): ölürken/düşerken Elektrik Topu formunu kapatır, silah çekilmesini ilerletir - aynı sebeple burada.
	_process_matthew_form(delta)
	## Ruhani Yetenek (F, bkz. dosya sonundaki blok): Para pasifi, dokunulmazlık/aktif/bekleme süreleri, Dükkan odaklanması.
	_process_spirit(delta)
	## Adım sesleri burada da güncelleniyor: aşağıdaki erken dönüşler
	## _update_walk_sound'a hiç ulaşmadığı için, yürürken ölürsen/düşersen
	## adım planlaması durdurulmazdı (bkz. fonksiyonun "is_moving=false" dalı).
	_process_stun(delta) ## Minotaur savrulması: hurt -> sersemlik (downed pozu), ölünce/düşünce temizlenir
	_process_pvp_slow(delta)
	_process_wade_sink(delta) ## Kara Bataklık batma (bataklik_tehlike.gd): yerde / ölüyken sıfırlar
	_process_island_rescue(delta) ## denizde / dış adacıkta kalan karakter karaya döner (yerdeyken de: arkadaşı ulaşabilsin)
	if is_downed or is_dead:
		_hide_combat_visuals_while_dead()
		if not _hadime_ghost_active: ## hayalet Hadime kendi sayaçlarını _process_hadime_ghost'ta ilerletir (iki kez saymasın)
			_process_cooldowns_while_down(delta) ## madde 325: ölüyken yetenek beklemeleri dolar
	if is_downed:
		_update_walk_sound(false, delta)
		_process_downed(delta)
		## Suriyeli Hadime pasifi (Ruh Göçü): yerde yatmak yerine hayalet olarak dolaşıp SADECE yeteneklerini kullanır
		## (bkz. _process_hadime_ghost). _process_downed bu karede diriltip/kalıcı öldürmüş olabilir - tekrar bakılır.
		if is_downed and _hadime_ghost_active:
			_process_hadime_ghost(delta)
		return
	if is_dead:
		_update_walk_sound(false, delta)
		_process_permadeath_rise(delta) ## kalıcı ölü + yenilenen/kalan diriltme hakkı -> kurtarılabilir hale gel (aşağıda)
		return

	var input_direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	## Dükkan/kart ekranı AÇIKKEN yürünmez. Kullanıcı isteği (2026-09-26): "level atlama ekranından sonra karakter kitap
	## okuma animasyonundayken hareket etmeye devam edebilsin yerde sabit kalmasın" - ekran kapandıktan sonraki okuma
	## pozu (READ_AFTER_CLOSE_MSEC / READ_MIN_MSEC) artık yürümeyi KİLİTLEMEZ: hareket girdisi gelirse poz beklemeden biter.
	input_direction = _reading_filter_input(input_direction)
	## Süpürgeden inince girdi yokken cadının gittiği yöne koşarak başla; kendi hareket girdisi hemen devralır.
	if _cadi_autorun_left > 0.0:
		if input_direction.length() > 0.2 or cadi_ride_host_peer != 0 or is_dead or is_downed:
			_cadi_autorun_left = 0.0
		else:
			_cadi_autorun_left -= delta
			input_direction = _cadi_autorun_dir
	## Şovalye'nin Koruma Baloncuğu ultisi aktifken tamamen hareketsiz kalır
	## (bkz. _skill_paladin_ulti) - input okunmaya devam eder ki animasyon/
	## yön sistemi bozulmasın, sadece gerçek hareket engellenir.
	var effective_direction: Vector2 = input_direction
	## DÜZELTME (Assasin Çocuk'un Gölge Hücumu ultisi - bkz. _skill_assasin_
	## dash): dash sırasında global_position her 0.07sn'de bir doğrudan
	## hedef yaratığa ışınlanıyor - hareket girdisi/move_and_slide() bunu
	## engellemesin/üstüne binmesin diye Şovalye'nin Koruma Baloncuğu ile
	## AYNI desende oyuncudan hareket kontrolü
	## alınıyor (input yine okunuyor ki yön/animasyon bozulmasın, sadece
	## gerçek hareket engelleniyor).
	## Büyücü Kız'ın "Meteor Patlaması" varyasyonu (bkz. _skill_buyucu_meteor):
	## 5sn boyunca yerinde kalıp odaklanması gerekiyor - Assasin Çocuk'un
	## dash'iyle AYNI desende hareket kontrolü alınıyor.
	if _paladin_movement_locked or _menu_input_locked or is_assasin_dashing or _talon_dashing or _matthew_q_dashing or _evo_dash_lock or (is_buyucu_channeling and not BUYUCU_METEOR_CAN_MOVE) or _buyucu_nova_focus_timer > 0.0 or is_chat_typing \
			or _shaman_golem_jumping or _melek_ascending() or is_stunned:
		velocity = Vector2.ZERO
		effective_direction = Vector2.ZERO
		_ice_vel = Vector2.ZERO
		_ice_active = false
	else:
		## Deri Çizme/Kitelama Seti: item_speed_percent (additive %hareket
		## hızı havuzu). speed_card_percent: "Hız" level-up kartı, aynı
		## additive mantık. _current_temp_speed_boost(): Oakley'nin Çiçek
		## yeteneği alındığında verdiği azalarak kaybolan geçici hız bonusu.
		velocity = _apply_ice_slide(input_direction * get_effective_move_speed(), delta)

	## Cadı'nın süpürgesinde YOLCU (her karakter): konum cadıya göre kurulur, normal hareket/çarpışma atlanır (bkz. _cadi_passenger_follow).
	var cadi_passenger: bool = _cadi_passenger_follow(input_direction, delta)
	if cadi_passenger:
		velocity = Vector2.ZERO
		_knockback_velocity = Vector2.ZERO
		effective_direction = Vector2.ZERO
	else:
		velocity += _knockback_velocity
		var kb_used: Vector2 = _knockback_velocity
		_knockback_velocity = _knockback_velocity.move_toward(Vector2.ZERO, KNOCKBACK_DECAY * delta)

		_block_movement_into_enemies()
		_block_movement_into_blockers()
		_block_movement_into_players()
		_block_movement_into_terrain()
		## Buzda: engel (duvar/yaratık/oyuncu) kayma hızını da keser; kayma hızı engelden geçmiş hıza (geri itme çıkarılmış) eşitlenir.
		if _ice_active:
			_ice_vel = velocity - kb_used
		move_and_slide()
		## Engelin yanından dolanırken karakter yürüdüğü yana döner (girdi yönüne değil; wall_slide.gd resolve_detour).
		if effective_direction.length() > 0.1 and wall_detour_dir() != Vector2.ZERO:
			effective_direction = wall_detour_dir()
	_clamp_to_map_bounds()

	## Adım sesleri: animasyonun kullandığı AYNI "hareket ediyor mu" ölçütü
	## (bkz. hemen alttaki _update_animation çağrısı) - yani adımlar tam olarak
	## yürüme animasyonu oynarken duyulur. Kilitli/dash/kanal/sohbet
	## durumlarında yukarıda effective_direction sıfırlandığı için yeni adım
	## planlanmaz.
	_update_walk_sound(effective_direction.length() > 0.1, delta)

	_update_facing(effective_direction)
	_process_mining(delta) ## yüzü maden yönüne çevirebilir -> _update_animation'dan ÖNCE
	_update_animation(effective_direction.length() > 0.1 and not _paladin_movement_locked)
	## Güvenli alanda (satıcı bölgesi / demirci) zaman donar - madde 325: can/kalkan yenilenmesi + bekleme sayaçları `_rdelta`/`_cd_delta` ile 0 alır.
	_process_regen(_rdelta(delta))
	_process_enemy_burn(delta)
	_process_enemy_bleed(delta)
	_process_enemy_poison(delta) ## madde 682
	_process_skill(_cd_delta(skill_state, delta))
	_process_skill2(_cd_delta(skill2_state, delta))
	_process_item_shield(_rdelta(delta))
	_process_assasin_invis_shield_drain(_rdelta(delta))
	_process_item_passives(delta)
	_process_kalkan_yenileme(_rdelta(delta))
	_process_healer_heal_tick(_rdelta(delta))
	_process_temp_speed_boost(delta)
	_process_shield_regen_tick(_rdelta(delta))
	_process_paladin_ulti(delta)
	_process_elara_evasion(delta)
	_update_shield_bubble(delta)
	_process_spray(delta)
	_process_xp_streak(delta)
	_process_character_passive(delta)
	_process_korsan_bombs(delta)
	_process_pet(delta)
	_process_korsan_bombardment(delta)
	_process_talon_weapon_salvo(delta)
	_process_talon_mirror_form(delta)
	_process_assasin_dash2_charges(_rdelta(delta))
	_process_shaman_q_charges(_rdelta(delta))
	_process_necro_skeleton_cooldown(_rdelta(delta))
	_process_necro(delta)
	_process_matthew_speed_lines(delta)
	_process_buyucu(delta)
	_process_assasin_invis_focus(delta) ## Assasin E odağı (madde 533)
	_process_hadime(delta)
	_process_cadi(delta)
	_process_evo(delta) ## yetenek evrimlerinin süreli/sürekli etkileri (dosya sonundaki "YETENEK EVRİMLERİ" bloğu)
	_process_skill3(_cd_delta(skill3_state, delta))
	_process_oakley_bond(delta)
	_process_damage_redirect_range_check(delta)
	_process_paladin_barrier_roster(delta)
	_refresh_local_barrier_link_visual()
	_process_merchant_zone_state()
	_sync_safe_zone_icon()

	## DÜZELTME (kullanıcı bildirimi: "kalkanın içindeyken yetenek de
	## kullanılamamalı") - seyyar satıcının güvenli bölgesi (bkz.
	## is_in_merchant_zone/GameManager.merchant_zone_*) hem yaratıkların hem
	## artık oyuncunun kendi saldırganlığının devre dışı kaldığı KARŞILIKLI
	## bir ateşkes bölgesi olmalı - üç yetenek girişi de (ve aşağıdaki tüm
	## bypass dalları: Oakley Çiçek, Korsan bomba, Assasin hamle, Büyücü
	## varyasyonları, Necro yarasa sürüsü DAHİL) bölgedeyken tamamen engellenir.
	if Input.is_action_just_pressed("mana_shield") and not _skill_keys_blocked() and not _menu_input_locked:
		toggle_mana_shield() ## madde 842
	if Input.is_action_just_pressed("skill") and not _skill_keys_blocked() and not is_in_merchant_zone and _skill_slot_unlocked_or_warn("skill"):
		## DÜZELTME (kullanıcı isteği: "Oakleyin pasifi silinecek ve Q su
		## bundan sonra pasifi olacak") - Çiçek artık burada DEĞİL, tamamen
		## otomatik bir pasif (bkz. _process_oakley_passive). Oakley'nin Q'su
		## artık Arı Sürüsü (eskiden R) - standart skill_state makinesini
		## kullanır, burada özel bir bypass dalına ihtiyacı yok.
		## Necromancer Q (Kemik Savaşçısı, id 19, kit 2026-11-16): Korsan'ın bomba şarjıyla AYNI desen - ruh + kendi 3 sn'lik
		## bekleme sayacı (bkz. _skill_necro_summon_warrior), standart skill_state == "ready" makinesini BAŞTAN bypass ediyor.
		## Shaman Elemental Golem (R) formunda Q = Sarsıcı Darbe (kendi 3 sn'lik sayacı, totem makinesine dokunmaz).
		if _shaman_golem_active:
			_shaman_golem_try_q()
		## Shaman Q (Saldırı Totemi): 2 yük (kullanıcı isteği 2026-09-30) - standart "ready" kapısı yerine yük sayacı.
		elif get_skill_character_id() == SHAMAN_ATTACK_TOTEM_ID:
			_shaman_try_attack_totem()
		elif get_skill_character_id() == 19:
			_skill_necro_summon_warrior() ## Kemik Savaşçısı (kit 2026-11-16): kendi 3 sn sayacı

		## Suriyeli Hadime Q (Lanet Kitabı, id 46): AÇ/KAPA kanal (kullanıcı isteği 2026-09-25: "basınca açılıp tekrar
		## basınca kapansın, basılı tutmak zor oluyor") - standart _activate_skill() makinesi bypass edilir.
		elif get_skill_character_id() == HadimeMath.Q_SKILL_ID:
			_hadime_toggle_q()
		## Cadı Q (Zehirli Duman, id 51): AÇ/KAPA - Hadime Q'suyla aynı bypass (bkz. _cadi_toggle_q).
		elif get_skill_character_id() == CadiMath.Q_SKILL_ID:
			_cadi_toggle_q()
		## Assasin Çocuk Q = Gölge Adımı (id 30; dash yetenekleri 2026-11-12'den beri E'de) - standart makine. Evrim "Gölge Kopyası" (Q finali):
		## görünmezlik sürerken Q'ya tekrar basmak kopyaya ışınlar. Spam koruması: açılıştan sonraki 1 sn'lik basış yok sayılır
		## (bkz. TOGGLE_CLOSE_GUARD_MSEC - çift basış yeteneği açar açmaz geri ışınlamasın).
		elif get_skill_character_id() == 30 and skill_state == "active":
			if _assasin_clone_ready() and _toggle_close_allowed("skill"):
				_assasin_teleport_to_clone()
		elif skill_state == "ready":
			_activate_skill()
		## DÜZELTME (kullanıcı isteği #42: "şovalyenin kendini hareketsiz
		## bırakan yeteneği yeteneğe tekrar tıklanarak iptal edilebilsin") -
		## Şovalye'nin Koruma Baloncuğu (id 11, tam hareketsiz kalır) süresi
		## dolmadan erken iptal edilebilir; diğer karakterlerin yeteneklerine
		## dokunulmuyor.
		## (Koruma Baloncuğu'nun erken iptali 2026-09-25'ten beri R tuşunda - bkz. skill3 dalı.)
	if Input.is_action_just_pressed("skill2") and not _skill_keys_blocked() and not is_in_merchant_zone and _skill_slot_unlocked_or_warn("skill2"):
		var skill2_id_pressed: int = get_skill2_id()
		## Korsan (Saatli Bomba, id 17) bekleme süresi YERİNE şarj ile çalışır -
		## standart skill2_state == "ready" makinesini BAŞTAN devre dışı
		## bırakıp doğrudan kendi fonksiyonuna yönlendiriyoruz (bkz. o
		## fonksiyonun üstündeki yorum).
		## Shaman Elemental Golem (R) formunda E = Golem Sıçrayışı (kendi 8 sn'lik sayacı).
		if _shaman_golem_active:
			_shaman_golem_try_e()
		elif skill2_id_pressed == 17:
			_korsan_try_place_bomb()
		## Assasin Çocuk E = Şahin Hamlesi (id 5, 8 yönlü hamle; dash yetenekleri 2026-11-12'de Q'dan E'ye taşındı) - Korsan'ın bomba şarjıyla
		## AYNI desen, standart skill2 bekleme makinesi yerine kendi yük sayacını kullanır (bkz. ASSASIN_DASH2_*/_try_assasin_dash2).
		## _activate_skill2()'ye ASLA düşmemeli (orada id 5 için case yok).
		elif skill2_id_pressed == 5:
			_try_assasin_dash2()
		## Büyücü Kız'ın 4 varyasyonlu TEMEL'i - Korsan/Necromancer'la AYNI
		## desen, standart skill2_state == "ready" bekleme makinesi yerine
		## kendi bağımsız bekleme dizisini (bkz. _buyucu_variation_cooldowns)
		## kullanıyor.
		elif skill2_id_pressed in BUYUCU_VARIATION_SKILL2_IDS:
			_buyucu_try_activate_variation()
		## Kullanıcı isteği (2026-09-21): "Vampir çocuk E sine tekrar basarak normal formuna dönebilsin" -
		## form açıkken E, dönüşümü erken bitirir (silahlar geri çıkar, bekleme süresi başlar).
		elif skill2_id_pressed == 41 and _vampir_bat_form_active:
			if _toggle_close_allowed("skill2"): ## spam koruması - bkz. TOGGLE_CLOSE_GUARD_MSEC
				_vampir_cancel_bat_form()
		elif skill2_state == "ready" and skill2_id_pressed != 0:
			_activate_skill2()
	## Üçüncü aktif yetenek (R) - bkz. dosya başındaki SKILL3_TIMING notu.
	## skill3 alanı olmayan karakterlerde get_skill3_id() 0 döner, tuş
	## hiçbir şey yapmaz.
	## get_skill3_id() != 0 kilit uyarısından ÖNCE: R'si olmayan karakterde (Shaman, 2026-09-29) "SEVİYE 10'DA AÇILIR" yazmasın.
	if Input.is_action_just_pressed("skill3") and not _skill_keys_blocked() and not is_in_merchant_zone and get_skill3_id() != 0 and _skill_slot_unlocked_or_warn("skill3"):
		var skill3_id_pressed: int = get_skill3_id()
		## Büyücü Kız'ın R'si (bkz. BUYUCU_SET_R_VARIATIONS) - E'nin skill2
		## dalıyla (yukarıda, "elif skill2_id_pressed in BUYUCU_VARIATION_
		## SKILL2_IDS:") BİREBİR simetrik: standart skill3_state == "ready"
		## bekleme makinesini BAŞTAN devre dışı bırakıp kendi bağımsız
		## bekleme dizisine yönlendiriyoruz - _activate_skill3() Büyücü Kız
		## için HİÇ ÇAĞRILMAZ.
		if skill3_id_pressed in BUYUCU_VARIATION_SKILL2_IDS:
			_buyucu_try_activate_variation_r()
		## Necromancer'ın R'si (Lanetli Kafatası, id 44) standart skill3_state makinesini kullanır - özel dal yok.
		## Cadı R (İksir Çantası, id 53): YÜK tabanlı - standart skill3_state makinesi bypass edilir (bkz. _cadi_try_throw).
		elif skill3_id_pressed == CadiMath.R_SKILL_ID:
			_cadi_try_throw()
		elif skill3_state == "ready" and skill3_id_pressed != 0:
			_activate_skill3()
		## Şovalye'nin Koruma Baloncuğu (id 11, tam hareketsiz kalır) tuşa tekrar basılarak erken iptal edilebilir
		## (kullanıcı isteği #42) - 2026-09-25 slot değişimiyle Q'dan buraya.
		elif skill3_state == "active" and skill3_id_pressed == 11:
			if _toggle_close_allowed("skill3"): ## spam koruması - bkz. TOGGLE_CLOSE_GUARD_MSEC
				_cancel_paladin_ulti_early()
		## Matthew Plazma Yükü (id 9, madde 787): R'ye tekrar basmak ultiyi o anki şarjla HEMEN patlatır, bekleme başlar.
		elif skill3_state == "active" and skill3_id_pressed == MatthewLightning.R_SKILL_ID and matthew_dome_active:
			if _toggle_close_allowed("skill3"):
				_pop_matthew_dome(true)
	## Ruhani Yetenek (F) - karakterden bağımsız, kendi durum makinesi (bkz. dosya sonundaki "RUHANİ YETENEKLER" bloğu).
	if Input.is_action_just_pressed("skill4") and not _skill_keys_blocked() and not is_in_merchant_zone:
		_try_spirit_skill()


## Yetenek yuvası kilidi (kullanıcı isteği 2026-09-24: Q 1., E 5., R 10. seviyede açılır; Büyücü Kız'ın E'si 1.) -
## seviyeler characters.gd skill_unlock_level'da (HUD'un kilit görseliyle TEK kaynak). slot: "skill"/"skill2"/"skill3".
## Seviye takım seviyesidir (on_team_leveled_up), çok oyunculuda herkes aynı anda açar.
func get_skill_slot_unlock_level(slot: String) -> int:
	return Characters.skill_unlock_level(GameManager.selected_char_id, slot)


func is_skill_slot_unlocked(slot: String) -> bool:
	return level >= get_skill_slot_unlock_level(slot)


## Kilitliyse tuşa basınca kısa bir uyarı (üst üste basınca yazı yığılmasın diye en fazla saniyede bir).
var _skill_lock_warn_until: float = 0.0

## ---------- Aç/kapa yeteneklerde spam koruması ----------
## Kullanıcı isteği (2026-09-25): "bütün basınca açılıp basınca kapatılan yeteneklerin spamlama korumasına sahip olması
## lazım, yani basıp açınca 1 saniye içinde tekrar basmak yeteneği kapatmamalı" (ör. Kalkan Bağı, Şovalye'nin ultisi).
## Kapsam: Hadime Q (Lanet Kitabı), Vampir E (Yarasa Formu erken dönüş), Şovalye R (Koruma
## Baloncuğu erken iptal), Ruhani Kalkan Bağı ve Ruhani Dükkan odaklanması (F ile iptal). Açıldığı an yuvaya göre
## ("skill"/"skill2"/"skill3"/"spirit") kaydedilir; bu süre içindeki "kapat" basışı sessizce yok sayılır. SADECE oyuncunun
## tuşla kapatmasını etkiler - süre dolması, kalkan/can bitmesi, ölüm gibi otomatik kapanışlar aynen çalışır.
## YENİ bir aç/kapa yetenek eklerken: açılışta _toggle_mark_opened(yuva), tuşla kapatmadan önce _toggle_close_allowed(yuva).
const TOGGLE_CLOSE_GUARD_MSEC := 1000
var _toggle_opened_msec: Dictionary = {}


func _toggle_mark_opened(slot: String) -> void:
	_toggle_opened_msec[slot] = Time.get_ticks_msec()


func _toggle_close_allowed(slot: String) -> bool:
	return Time.get_ticks_msec() - int(_toggle_opened_msec.get(slot, -1000000)) >= TOGGLE_CLOSE_GUARD_MSEC


func _skill_slot_unlocked_or_warn(slot: String) -> bool:
	if is_skill_slot_unlocked(slot):
		return true
	var now_s: float = Time.get_ticks_msec() / 1000.0
	if now_s >= _skill_lock_warn_until:
		_skill_lock_warn_until = now_s + 1.0
		_spawn_floating_text(Loc.t("SEVİYE %d'DE AÇILIR") % get_skill_slot_unlock_level(slot), Color(1.0, 0.75, 0.4))
	return false


## Kullanıcı bildirimi: "yaratıklarla çarpıştığımda yaratıkların geriye
## itememem gerekiyor, yürüdüğüm yönde yaratık varsa onu geçememeliyim."
## Eskiden bu sınırı SADECE enemy.gd tutuyordu (min_separation) ve oyuncu
## onu ihlal ettiğinde yaratık geri İTİLİYORDU (bkz. enemy.gd
## _physics_process sonundaki "hard snap" - itme/knockback için bırakılan
## güvenlik ağı). Artık asıl engelleme burada: oyuncu bir yaratığın gövde
## yarıçapına (bkz. enemy.gd _body_radius) daha fazla yaklaştıracak hız
## bileşenini bu yönde iptal ediyor - yaratık yerinde kalıyor, oyuncu bir
## duvara çarpmış gibi duruyor. GameManager.BODY_BLOCK_SCALE ile aynı
## küçültme çarpanı kullanılıyor ki iki taraf hep aynı sınırda anlaşsın.
## DÜZELTME (kullanıcı isteği: "body blockları ufalt yoksa karakterler
## yaratıkların arasında sıkışıp ölüyor... bu kadar büyük olmasın") - 16'dan
## 12'ye küçültüldü (bkz. GameManager.BODY_BLOCK_SCALE'deki eş zamanlı
## düşüş). enemy.gd'deki KOPYASIYLA birebir aynı kalmalı.
## Kullanıcı isteği ("tüm oynanabilir karakterleri %5 küçült"): gövde çemberi
## de (bkz. EntityScale/_apply_entity_size_scale) %5 küçüldüğü için bu
## yarıçap da 12 -> 11.4 (12 x 0.95) oldu - enemy.gd'deki kopyası da AYNI
## değere çekildi, ikisi eşit kalmazsa iki taraf farklı sınırda anlaşır.
const PLAYER_BODY_RADIUS := 11.4 ## bkz. player.tscn CollisionShape2D radius, enemy.gd'nin PLAYER_BODY_RADIUS'uyla birebir aynı olmalı

var _knockback_velocity: Vector2 = Vector2.ZERO
const KNOCKBACK_DECAY := 800.0


func apply_knockback_force(dir: Vector2, force: float) -> void:
	if force <= 0.0 or in_limbo or _ghost_cover_timer > 0.0: ## evcil Hayalet örtüsü: dokunulmaz (madde 509)
		return
	var d: Vector2 = dir.normalized() if dir.length() > 0.001 else Vector2.RIGHT
	_knockback_velocity += d * force
	if _knockback_velocity.length() > 400.0:
		_knockback_velocity = _knockback_velocity.normalized() * 400.0


## MINOTAUR savrulması (kullanıcı isteği 2026-10-08: boynuz darbesi "etrafa savurur", kimse collision'ın içine giremez). Host, hasarı
## (take_special_damage kind "minotaur") ilettikten HEMEN sonra çağırır - yerelde doğrudan, uzak oyuncuda NetworkManager.
## forward_player_fling_to_peer RPC'siyle. Hasar gerçekten işlenmediyse (kaçınma / dokunulmazlık / ev içi) savrulma da yok.
## Mesafe, bu makinenin duvar haritasıyla (GameManager.is_position_blocked_by_walls) ÖNCEDEN kısaltılır: oyuncu hiçbir zaman
## engel hücresine girmez; ayrıca hareket kodundaki _block_movement_into_terrain yoklaması savrulma boyunca da çalışır.
## Hız tavanı: 60 Hz'de karede <= ~9,3 px - o yoklamanın 10 px'lik adımından küçük kalır (daha hızlısı bir hücreyi atlayabilirdi).
const MinotaurMathScript: GDScript = preload("res://scripts/minotaur_math.gd")
const BOSS_FLING_MAX_SPEED := 560.0
const BOSS_FLING_WINDOW_MSEC := 600
var _minotaur_hit_msec: int = -100000


func apply_boss_fling(dir: Vector2, distance: float) -> void:
	if is_dead or distance <= 0.0 or dir.length() < 0.001:
		return
	if Time.get_ticks_msec() - _minotaur_hit_msec > BOSS_FLING_WINDOW_MSEC:
		return
	_minotaur_hit_msec = -100000
	var d: Vector2 = dir.normalized()
	var allowed: float = MinotaurMathScript.clip_fling_distance(global_position, d, distance,
			func(p: Vector2) -> bool: return GameManager.is_position_blocked_by_walls(p))
	if allowed < 6.0:
		apply_stun(MinotaurMathScript.FLING_STUN_TIME) ## duvar dibinde savrulamasa da sersemler
		return
	## Mevcut itişin YERİNE geçer (birikmez): mesafe tam olarak `allowed` olsun (v^2 = 2 a d, sönüm KNOCKBACK_DECAY).
	_knockback_velocity = d * minf(MinotaurMathScript.fling_speed(allowed, KNOCKBACK_DECAY), BOSS_FLING_MAX_SPEED)
	_cc_flung = true
	apply_stun(MinotaurMathScript.FLING_STUN_TIME)


## ---------- Kitle kontrolü (KK) altındaki oyuncu: sersemleme + pozlar (2026-10-19) ----------
## Kullanıcı: "kitle kontrol etkisine maruz kalan oyuncular savrulunca v.s hurt animasyonunda görünsün. sersemlemişken de downed animasyonunda".
## Savrulurken (KK itişi CC_HURT_MIN_SPEED üstünde) hurt_<yön> son karesinde tutulur; sersemlik itiş bitince sayılmaya başlar ve
## o sürede downed_<yön> yatış pozu. Klip ADI durum senkronuyla gider (main.gd cur_anim) -> uzak kukla aynı pozu ek RPC'siz oynatır.
## Sersemken: yürüme yok (_physics_process kilit dalı), yetenek yok (_skill_keys_blocked), silah ateşi yok (weapon.gd is_stunned).
const CC_HURT_MIN_SPEED := 40.0
var is_stunned: bool = false
var _stun_left: float = 0.0
var _cc_flung: bool = false ## son itiş bir KK savrulması (sıradan gövde itişleri hurt pozu açmaz)


func apply_stun(duration: float) -> void:
	if is_dead or is_downed or duration <= 0.0 or in_limbo or _ghost_cover_timer > 0.0: ## evcil Hayalet örtüsü: dokunulmaz (madde 509)
		return
	_stun_left = maxf(_stun_left, duration)
	is_stunned = true


## 2v2 PvP YAVAŞLATMA (madde 617): rakip takımın yavaşlatma / kök / korku / buz etkileri (PvpNet `_rpc_cc` "slow") buradan işler. Yaratık yavaşlatması
## gibi (en güçlüsü kalır, süre yenilenir) ama oyuncuda en çok %60 (kök de %60: oyuncu tamamen kilitlenmez, yetenek kullanabilir). Ağ alanı yok:
## uzak ekran sahibinin gerçek hızını durum paketinden okur (extra["move_speed"]).
const PVP_SLOW_MAX := 0.6
var _pvp_slow_pct: float = 0.0
var _pvp_slow_left: float = 0.0


func apply_pvp_slow(pct: float, duration: float) -> void:
	if is_dead or is_downed or duration <= 0.0 or pct <= 0.0 or in_limbo or _ghost_cover_timer > 0.0:
		return
	_pvp_slow_pct = maxf(_pvp_slow_pct if _pvp_slow_left > 0.0 else 0.0, minf(pct, PVP_SLOW_MAX))
	_pvp_slow_left = maxf(_pvp_slow_left, duration)


func _pvp_slow_mult() -> float:
	return 1.0 - _pvp_slow_pct if _pvp_slow_left > 0.0 else 1.0


func _process_pvp_slow(delta: float) -> void:
	if _pvp_slow_left <= 0.0:
		return
	_pvp_slow_left -= delta
	if _pvp_slow_left <= 0.0 or is_dead or is_downed:
		_pvp_slow_left = 0.0
		_pvp_slow_pct = 0.0


func _process_stun(delta: float) -> void:
	if _cc_flung and _knockback_velocity.length() < CC_HURT_MIN_SPEED:
		_cc_flung = false
	if _stone_slow_left > 0.0:
		_stone_slow_left = maxf(0.0, _stone_slow_left - delta)
	if _petrify_left > 0.0:
		_petrify_left = maxf(0.0, _petrify_left - delta)
		if _petrify_left <= 0.0 or not is_stunned or is_dead or is_downed:
			_petrify_left = 0.0
			if is_instance_valid(anim):
				anim.speed_scale = 1.0 ## taş poz (duraklatılmış klip) çözülür
	if not is_stunned:
		return
	if is_dead or is_downed:
		_stun_left = 0.0
		is_stunned = false
		return
	if _cc_flung:
		return ## havadayken sayaç durur: sersemlik yere inince başlar
	_stun_left -= delta
	if _stun_left <= 0.0:
		_stun_left = 0.0
		is_stunned = false


## KK pozu oynadıysa true (_update_animation en başta çağırır). Klip yoksa (yarasa/golem formu, eski sayfa) normal akış sürer.
func _play_cc_anim() -> bool:
	if not (_cc_flung or is_stunned) or _vampir_bat_form_active or _shaman_golem_active or not is_instance_valid(anim) or anim.sprite_frames == null:
		return false
	if _petrify_left > 0.0 and not _cc_flung:
		## Medusa taşlaşması (madde 682): yatış pozu yerine AYAKTA donmuş heykel - bekleme klibinin ilk karesi, duraklatılmış.
		var stone: String = CharAnim.pick(anim.sprite_frames, ["idle_" + facing])
		if stone != "":
			if String(anim.animation) != stone:
				anim.play(stone)
				anim.frame = 0
			anim.speed_scale = 0.0
			return true
	var clip: String = CharAnim.pick(anim.sprite_frames, ["hurt_" + facing]) if _cc_flung \
			else CharAnim.pick(anim.sprite_frames, ["downed_" + facing, "hurt_" + facing])
	if clip == "":
		return false
	if String(anim.animation) != clip:
		anim.play(clip) ## loop=false: son karede durur (savrulma boyunca hurt, sersemken yatış)
	anim.speed_scale = 1.0
	return true


## DÜZELTME (kullanıcı isteği: "sadece karakterler yaratıklara doğru hareket
## edince onları gidiş hızına bağlı olarak azıcık itebilsin yoksa içlerinde
## sıkışır yine. (onlar bizi asla itemez unutma)") - eskiden oyuncu bir
## yaratığın gövdesine yaklaşan hız bileşenini SADECE iptal ediyordu
## (yaratık hiç kıpırdamıyordu, oyuncu duvara çarpmış gibi kalıyordu) - bu,
## birden fazla yaratık tarafından çevrelenince oyuncunun HİÇBİR yöne
## gidememesine (her biri kendi yönünü ayrı ayrı kilitlemesine) yol
## açıyordu. Artık oyuncu hâlâ o yönde ilerleyemiyor (velocity iptali
## AYNEN duruyor) ama üstüne, o an içine girmeye çalıştığı yaratığı
## YAKLAŞMA HIZIYLA orantılı, küçük bir kuvvetle iteliyor - yaratık biraz
## açılınca sıkışma kendiliğinden çözülüyor. Bu TEK YÖNLÜ: yaratıklar
## oyuncuyu asla bu şekilde itemez (bkz. enemy.gd _apply_mutual_bounce
## düzeltmesi - hasar teması artık sadece yaratığı sekiyor, oyuncuyu değil).
## 2026-09-25 ("yaratıkların aralarından geçmek zor oluyor"): 0.35 -> 0.55 - kalabalığa doğru yürüyünce yaratıklar
## daha kolay aralanır (hâlâ tek yönlü, onlar bizi itemez). Bkz. GameManager.BODY_BLOCK_SCALE'in aynı turdaki düşüşü.
const PLAYER_PUSH_ENEMY_RATIO := 0.55
## DÜZELTME (kullanıcı bildirimi: "yaratıklar bizi itince collision
## shapelerin içine sıkışıyoruz ve bir daha asla hareket edemiyoruz") -
## birden fazla yaratık oyuncuyu farklı açılardan çevreleyince aşağıdaki
## döngü HER birinin kendi yaklaşma bileşenini ayrı ayrı silmesi yüzünden
## TOPLAMDA velocity'yi tamamen sıfırlayabiliyordu (her yön bir yaratık
## tarafından bloklanıyordu) - oyuncu hiçbir yöne gidemez hale geliyordu.
## Hâlâ FİZİKSEL OLARAK içlerinde olduğumuz yaratıklara (still_overlapping)
## artık yaklaşma hızından bağımsız, sabit bir "acil açılma" kuvveti de
## uygulanıyor ki sıkışma kalıcı olmasın - "onlar bizi asla itemez" kuralı
## aynen duruyor, sadece BİZİM onları itme gücümüz sıkışma anında garantili
## hale getirildi.
const STUCK_ESCAPE_PUSH_FORCE := 220.0

## DÜZELTME (kullanıcı bildirimi: "düşmanlar bizi hala itip duvara
## sıkıştırıyor ve bir daha çıkamıyoruz duvarın içinden") - kök neden bu
## fonksiyonun İÇİNDE değil, player.tscn'in kendisindeydi: kök CharacterBody2D
## hâlâ collision_mask=4 taşıyordu (enemy.gd'nin collision_layer=4'üyle
## eşleşen FİZİKSEL bir çarpışma) - yani move_and_slide() motor seviyesinde
## oyuncuyu yaratık gövdelerinden fiziksel olarak İTİYORDU, bu fonksiyonun
## (ve enemy.gd _apply_mutual_bounce'ın) "onlar bizi asla itemez" için
## yaptığı TÜM elle yapılan iş bunun ÜSTÜNE binip çakışıyordu - oyuncu bir
## duvara yaslanmış birden fazla yaratık tarafından sıkıştırılınca motorun
## kendi çarpışma çözümü (depenetration) oyuncuyu duvarın İÇİNE itebiliyordu.
## collision_mask artık 0 (bkz. player.tscn) - yaratıklarla tüm etkileşim
## SADECE bu fonksiyondaki (ve enemy.gd'deki karşılığı) elle yazılan mesafe/
## hız mantığından geçiyor, motor seviyesinde hiçbir fiziksel itiş kalmadı.
## Görev nesneleri (ağaç gövdesi, konvoy arabası; 2026-10-10, kullanıcı: "ağaç ve konvoy collision shape içermeli"): "move_blockers" grubundaki düğümlerin
## block_center()/block_radius çemberine girmeye çalışan hız bileşeni iptal edilir (yaratıkların sert gövde kuralıyla aynı; içindeyse dışarı çıkabilir).
func _block_movement_into_blockers() -> void:
	if velocity.length() < 0.1:
		return
	## Cadı "Yüksek Uçuş" evrimi: görev nesnelerinin (ağaç gövdesi, konvoy) üstünden de uçar.
	if _cadi_broom_active and has_evo("cadi_e1"):
		return
	for b: Node in get_tree().get_nodes_in_group("move_blockers"):
		if not (b is Node2D) or not is_instance_valid(b) or not b.has_method("block_center"):
			continue
		var c: Vector2 = b.call("block_center")
		var r: float = float(b.get("block_radius")) + PLAYER_BODY_RADIUS
		var feet: Vector2 = global_position + Vector2(0.0, 12.75)
		var to_b: Vector2 = c - feet
		var dist: float = to_b.length()
		if dist <= 0.001 or dist >= r:
			continue
		var into_dir: Vector2 = to_b / dist
		var approach: float = velocity.dot(into_dir)
		if approach > 0.0:
			velocity -= into_dir * approach


func _block_movement_into_enemies() -> void:
	## Kullanıcı isteği: Assasin Çocuk'un yeni 3. yeteneği (Gölge Adımı,
	## skill3 id 30) görünmezken yaratıkların içinden geçebilmeli - bkz.
	## _skill_assasin_invisibility_r/_end_assasin_invisibility_r (collision_
	## mask'tan düşman katmanının da AYRICA çıkarılması gerekiyor, bu
	## fonksiyon SADECE manuel "yaklaşmayı engelle" itmesini iptal eder).
	if is_invisible or _ghost_cover_timer > 0.0: ## evcil Hayalet örtüsü de (madde 509)
		return
	## Vampir Çocuk'un Yarasa Formu (E): yaratıkların içinden geçer (kullanıcı isteği). Yaratık tarafındaki karşılığı
	## enemy.gd'nin sert yapıştırma bloğu (is_ghost_now).
	if _vampir_bat_form_active:
		return
	## Elara'nın Sıvışma'sı (Q, id 12): "yaratıkların içinden geçebilme" isteği SADECE collision_mask'tan
	## düşman katmanını çıkarmakla yetmez - bu fonksiyon AYRI bir manuel "yaklaşmayı engelle" itmesi, Assasin'in
	## Gölge Adımı/Vampir'in Yarasa Formu ile AYNI sebepten burada da atlanması gerekiyor.
	if _elara_evasion_timer > 0.0:
		return
	## Suriyeli Hadime Q (Lanet Kitabı): havaya süzülürken birimlerin içinden geçer (kullanıcı isteği 2026-09-25) -
	## yaratık tarafındaki karşılığı enemy.gd'nin sert yapıştırma bloğu (is_ghost_now).
	if _hadime_q_active:
		return
	## Ninja'nın El Kitabı (eşya): yaratıkların içinden geçer - yaratık tarafı is_ghost_now() ile.
	if has_item("ninjanin_el_kitabi"):
		return
	## Assasin pasifi "Bıçak Uzmanlığı" (madde 770): yetenekten sonraki 3 sn birimlerin içinden geçer - yaratık tarafı is_ghost_now() ile.
	if assasin_passive_active():
		return
	if velocity.length() < 0.1:
		return
	var still_overlapping: Array = []
	## Aday sorgusu: yeni yolda sadece yakındakiler (C++ ızgarası), eski yolda tüm grup - süzgeç aynen aşağıda.
	var block_reach: float = (EnemyQueryScript.BODY_PAD + PLAYER_BODY_RADIUS) * GameManager.BODY_BLOCK_SCALE + 1.0
	for e in EnemyQueryScript.candidates(get_tree(), global_position, block_reach):
		if not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		if e.get("no_body_block") == true:
			continue ## uçan boss: içinden geçilir
		var enemy_radius: float = e._body_radius if "_body_radius" in e else 20.0
		var required_sep: float = (enemy_radius + PLAYER_BODY_RADIUS) * GameManager.BODY_BLOCK_SCALE
		## SERT gövde (Yeraltı Canavarı'nın solucan uzuvları, bkz. worm_limb.gd hard_block_radius): yumuşak blok yerine bu yarıçap - oyuncu yaklaşamaz ve
		## uzvu itmez (yerinden oynamaz); uzuv SIRALARI böylece yolu gerçekten keser. İçine girmişse uzaklaşabilir (approach_speed <= 0 kuralı) - tuzak yok.
		var hard_radius: float = float(e.get("hard_block_radius")) if "hard_block_radius" in e else 0.0
		if hard_radius > 0.0:
			required_sep = maxf(required_sep, hard_radius + PLAYER_BODY_RADIUS)
		var to_enemy: Vector2 = e.global_position - global_position
		var dist: float = to_enemy.length()
		if dist <= 0.001 or dist >= required_sep:
			continue
		var into_dir: Vector2 = to_enemy / dist
		var approach_speed: float = velocity.dot(into_dir)
		if approach_speed > 0.0:
			velocity -= into_dir * approach_speed
			if hard_radius <= 0.0 and e.has_method("apply_knockback_force"):
				e.apply_knockback_force(into_dir, approach_speed * PLAYER_PUSH_ENEMY_RATIO)
		if hard_radius <= 0.0:
			still_overlapping.append([e, into_dir])
	for entry in still_overlapping:
		var stuck_enemy: Node = entry[0]
		if stuck_enemy.has_method("apply_knockback_force"):
			stuck_enemy.apply_knockback_force(entry[1], STUCK_ESCAPE_PUSH_FORCE)


## DÜZELTME (kullanıcı isteği: "oyundaki karakterler de birbirinin içinden
## geçemesin bundan sonra") - _block_movement_into_enemies() ile AYNI
## teknik (o an içine girmeye çalıştığı yöndeki hız bileşenini iptal etmek),
## ama "remote_players" (gerçek katılımcı kuklaları) grubuna karşı. Sadece
## KENDİ oyuncumuzu diğerlerinin içine girmekten alıkoyar - RemotePlayer
## kuklasını itmeye ÇALIŞMIYORUZ, çünkü o SADECE görsel bir kopya, gerçek
## konumu kendi (uzak) istemcisinde yetkili - burada bir itiş uygulasak bile
## bir sonraki konum paketiyle hemen ezilirdi. Her istemci bunu KENDİ
## oyuncusu için bağımsız uyguladığından iki taraf da diğerinin içine
## giremiyor gibi hissettiriyor, ekstra senkronizasyon gerekmiyor.
func _block_movement_into_players() -> void:
	if not NetworkManager.is_multiplayer_active or velocity.length() < 0.1:
		return
	## Suriyeli Hadime Q: havaya süzülürken arkadaşlarının da içinden geçer ("birimlerin içinden geçebilme").
	if _hadime_q_active:
		return
	## Assasin pasifi (madde 770): "birimlerin içinden geçebilsin" - arkadaşlar da birim.
	if assasin_passive_active():
		return
	## Cadı süpürgedeyken arkadaşlarına takılmaz: değdiği arkadaş süpürgeye biner, binenler zaten arkasında oturur.
	if _cadi_broom_active:
		return
	var required_sep: float = (PLAYER_BODY_RADIUS * 2.0) * GameManager.BODY_BLOCK_SCALE
	for rp in get_tree().get_nodes_in_group("remote_players"):
		if not is_instance_valid(rp) or rp.get("is_dead") == true:
			continue
		var to_other: Vector2 = rp.global_position - global_position
		var dist: float = to_other.length()
		if dist <= 0.001 or dist >= required_sep:
			continue
		var into_dir: Vector2 = to_other / dist
		var approach_speed: float = velocity.dot(into_dir)
		if approach_speed > 0.0:
			velocity -= into_dir * approach_speed


## Kullanıcı isteği: "haritamdaki 'su' ve 'ev' layerlarını collisionshape
## olarak atar mısın... hiç kimse giremez... içinden geçemez" - bkz.
## GameManager.is_position_blocked_by_terrain yorumundaki gerekçe (TileSet
## fiziği yerine karo sorgusu). Eksen eksen (X ve Y ayrı ayrı) gövde
## yarıçapı kadar ileriye "yoklama" yapılıyor; hedef karo su/ev ise SADECE
## o eksendeki hız bileşeni iptal ediliyor - bu da duvara çarpınca akıcı bir
## şekilde "kayma" hissi verir (dik açıyla yaklaşınca tam durur, çapraz
## yaklaşınca duvar boyunca kaymaya devam eder).
## DÜZELTME (kullanıcı bildirimi: "collision shapeler tam su layerının
## olduğu yerlerde değil, bazı yerlerde o layer yok ama yine de varmış gibi
## geçilmiyor, aşırı geniş olmuş") - yoklama mesafesi eskiden PLAYER_BODY_
## RADIUS'a bağlıydı; bu, oyuncunun/yaratığın gövdesi büyüdükçe suyun GERÇEK
## sınırından çok daha önce durmasına yol açıyordu (özellikle büyük gövdeli
## yaratıklarda, bkz. enemy.gd - orada 44px'e kadar çıkıyordu). Artık gövde
## boyutundan bağımsız, sabit ve küçük bir tampon kullanılıyor - blok alanı
## artık su/ev karolarının GERÇEK sınırına çok daha yakın (sadece bir
## karenin geçişini önlemeye yetecek kadar pay bırakılıyor).
## SU/EV İÇİN HÂLÂ KAPALI (kullanıcı isteği: "oyundaki collision
## shapeleri kaldır haritada istediğimiz yere hareket edebilelim sonra
## sıfırdan collision shape dizicem çünkü") - haritada gerçek CollisionShape2D
## hiç yok (bkz. yukarıdaki dosya başı notu), "collision shape" burada bu
## fonksiyonun karo-sorgusu anlamına geliyor. Yeniden dizme İLK ADIM: orman
## katmanı ("Orman parçaları/Orman parçaları", plato/uçurum duvarları) -
## kullanıcı isteği: "orman parçaları layerını collision shape ile kaplamanı
## istiyorum". Bu yüzden aşağıda is_position_blocked_by_TERRAIN (su+ev+orman)
## DEĞİL is_position_blocked_by_FOREST kullanılıyor: oyuncu su/ev karolarında
## hâlâ serbest, orman duvarından geçemiyor. Su/ev de yeniden açılacaksa
## aşağıdaki üç çağrıyı is_position_blocked_by_terrain'e çevirmek yeterli.
## Duvar (orman/uçurum) karolarının üstünden uçuyor mu. Vampir Çocuk'un Yarasa Formu (E): 2026-09-28'den beri SADECE "Gece Uçuşu" evrimiyle
## (kullanıcı: "duvarların üstünden uçabilme özelliğini kaldırıyoruz ... geliştirmeye eklenecek"); Cadı "Yüksek Uçuş" evrimi: süpürge engellerin
## (orman/uçurum/su karoları) üstünden uçar. Orman üst katmanı da buna bakar (forest_canopy.gd): uçan karakter orman parçaları 2'nin üstünde çizilir.
## remote_player.gd passes_walls() ile AYNI kural.
func passes_walls() -> bool:
	if in_dungeon != "":
		return false ## zindanda duvardan geçen uçuş yok (dışı boşluk)
	return (_vampir_bat_form_active and has_evo("vampir_e2")) or (_cadi_broom_active and has_evo("cadi_e1"))


func _block_movement_into_terrain() -> void:
	if velocity.length() < 0.1 or passes_walls():
		_wall_detour.clear()
		return
	## DÜZELTME (kullanıcı bildirimi: "düşmanlar bizi hala itip duvara
	## sıkıştırıyor ve bir daha çıkamıyoruz duvarın içinden oyun bitene
	## kadar") - bu güvenlik ağı, yukarıdaki collision_mask düzeltmesinden
	## (bkz. player.tscn) SONRA da işe yarasın diye eklendi: oyuncu HERHANGİ
	## bir sebeple (ör. boss knockback'i, gelecekte başka bir regresyon)
	## zaten bir duvar karosunun İÇİNDEYSE, aşağıdaki normal "ileri yönde
	## prob" mantığı deneyeceği HER yönü de "engelli" bulup onu SONSUZA DEK
	## içeride hapsedebiliyordu (prob her zaman mevcut konumdan 10px İLERİYE
	## bakıyor, zaten içerideyken bu her yönde yine karonun içine denk
	## gelebiliyor). Zaten içerideyse blok mantığı TAMAMEN atlanır, oyuncu
	## kısıtlanmadan hareket edip dışarı çıkabilir.
	if GameManager.is_position_blocked_by_walls(global_position):
		_wall_detour.clear()
		return
	## Köprü güvertesinde yanlardan (korkuluk) inilemez, sadece uçlardan (depth_occluders.gd deck_blocks).
	var occ: Node = get_tree().get_first_node_in_group("depth_occluders")
	_block_movement_into_deck(occ)
	## Engelli eksen sıfırlanır; karşıdan gidiyorsa köşe/basamak kenarına doğru kayılır (wall_slide.gd, kullanıcı isteği 2026-10-11).
	## Takıldıysa yanlarda istenen yöne açılan yol aranır ve o yana yürünür (resolve_detour, 2026-11-13); geri itilirken (knockback) aranmaz.
	if _knockback_velocity.length_squared() < 4.0:
		velocity = WallSlideScript.resolve_detour(global_position, velocity, GameManager.is_position_blocked_by_walls, _wall_detour)
	else:
		_wall_detour.clear()
		velocity = WallSlideScript.resolve(global_position, velocity, GameManager.is_position_blocked_by_walls)
	_block_movement_into_deck(occ) ## dolanma yönü korkuluktan inmesin


func _block_movement_into_deck(occ: Node) -> void:
	if occ == null or not occ.has_method("deck_blocks"):
		return
	var feet: Vector2 = global_position + Vector2(0.0, DepthOccludersFeet.FEET_OFFSET)
	if velocity.x != 0.0 and occ.deck_blocks(self, feet + Vector2(sign(velocity.x) * DepthOccludersFeet.DECK_PROBE, 0.0)):
		velocity.x = 0.0
	if velocity.y != 0.0 and occ.deck_blocks(self, feet + Vector2(0.0, sign(velocity.y) * DepthOccludersFeet.DECK_PROBE)):
		velocity.y = 0.0


## Takılınca yan yürüme (wall_slide.gd resolve_detour) durumu; doluyken "side" yürünen yandır -> yüz/animasyon o yana döner.
var _wall_detour: Dictionary = {}
## BUZ KAYMASI (madde 680, ice_slide_math.gd): buz hücresinde (GameManager.is_position_on_ice, ayak noktası) hız girdiye anında uymaz.
## _ice_vel = kayma hızı (buz dışında hedef hıza eşitlenir, buza girince kesintisiz devam eder), _ice_active = bu karede kayıyor.
var _ice_vel: Vector2 = Vector2.ZERO
var _ice_active: bool = false


## target = girdi x hız. Uçanlar (duvardan geçen yarasa/süpürge, hayalet, süpürge yolcusu) ve buz dışı zemin: aynen döner.
func _apply_ice_slide(target: Vector2, delta: float) -> Vector2:
	if passes_walls() or _hadime_ghost_active or _cadi_broom_active or cadi_ride_host_peer != 0 \
			or not GameManager.is_position_on_ice(global_position + Vector2(0.0, DepthOccludersFeet.FEET_OFFSET)):
		_ice_vel = target
		_ice_active = false
		return target
	_ice_active = true
	_ice_vel = IceSlideMath.step(_ice_vel, target, delta, get_effective_move_speed())
	return _ice_vel


func wall_detour_dir() -> Vector2:
	return _wall_detour.get("side", Vector2.ZERO)



func _process_item_shield(delta: float) -> void:
	## Baloncuğun "yenileniyor" sayılıp sayılmayacağı - bkz. _update_shield_bubble().
	## Sadece kalkan GERÇEKTEN yukarı tırmandığı karelerde true olur.
	_shield_regenerating = false

	if item_shield_ability_slow_timer > 0.0:
		item_shield_ability_slow_timer = max(0.0, item_shield_ability_slow_timer - delta)

	if item_shield_max <= 0:
		return

	## Yenilenme hızı artık aktif kalkan TÜRÜNE göre değişiyor (bkz.
	## shield_enchant_defs.gd/_active_shield_regen_rate) - eskiden tek bir GameManager.
	## shield_level'a bağlıydı, şimdi 4 türden hangisi aktifse onun kendi
	## taban+seviye formülü kullanılıyor.
	## Kalkan Yüzüğü: %4 daha hızlı yenilenme (bkz. item_shield_regen_percent).
	## 2026-10-02 eşya sistemi: + düz "Kalkan Yenilenmesi" (saniyede; Savaş Kalkanı sahipleri yarısından faydalanır -
	## kullanıcı kuralı), x İyileştirme ve Kalkan Gücü.
	## (hesap _shield_passive_regen_rate'te - HUD "+N" göstergesi de onu okur, madde 476)
	var base_regen_rate: float = _shield_passive_regen_rate()
	## Yetenek kullanımı sonrası %50 yavaşlama cezası (bkz. item_shield_
	## ability_slow_timer sınıf üstü yorumu) - hasar sonrası TAM durdurma
	## (item_shield_regen_delay) ile KARIŞTIRILMASIN, bu SADECE hızı düşürür.
	## 2026-10-12: Savaş Kalkanı (always_regen) savaşta da yenilenir ama SAVAS_COMBAT_REGEN_MULT hızında (son SAVAS_COMBAT_WINDOW sn
	## içinde hasar alındıysa). İkisi _shield_regen_live_mult'ta.

	_shield_combat_timer = maxf(0.0, _shield_combat_timer - delta)
	if item_shield_regen_delay > 0:
		item_shield_regen_delay -= delta
		return
	if assasin_shield_locked():
		return ## Assasin Gölge Adımı görünmezliği: kalkan yenilenmez (madde 774, _process_assasin_invis_shield_drain)

	if item_shield_hp < item_shield_max:
		_shield_regen_tick_pending += base_regen_rate * _shield_regen_live_mult() * delta
		_shield_regenerating = delta > 0.0 ## güvenli alanda donukken (delta 0) baloncuk "yenileniyor" görünmesin


## Kalkanın gerçek artışını "smooth" (her karede minik minik) değil, sabit
## aralıklarla (SHIELD_REGEN_TICK_INTERVAL) toplu halde uygular - kullanıcı
## isteği: "kalkan yenilenmelerinin saniye/tick olmasını istiyorum, anlık
## olarak smooth bir şekilde artmasını istemiyorum." _process_item_shield ve
## _process_kalkan_yenileme her kare hesapladıkları miktarı doğrudan
## item_shield_hp'ye değil, _shield_regen_tick_pending biriktiricisine
## yazıyor; toplam yenilenme hızı/miktarı birebir aynı kalıyor, sadece
## HUD'daki/kalkan barındaki artış görünümü düzenli sıçramalar (tik) halinde
## oluyor.
func _process_shield_regen_tick(delta: float) -> void:
	_shield_regen_tick_timer += delta
	if _shield_regen_tick_timer < SHIELD_REGEN_TICK_INTERVAL:
		return
	_shield_regen_tick_timer = 0.0
	if assasin_shield_locked():
		_shield_regen_tick_pending = 0.0 ## Gölge Adımı görünmezliği: Kalkan Yenileme vb. birikenler de dolduramaz (madde 774)
		return
	if _shield_regen_tick_pending <= 0.0:
		return
	var applied: float = min(_shield_regen_tick_pending, item_shield_max - item_shield_hp)
	_shield_regen_tick_pending = 0.0
	if applied > 0.0:
		item_shield_hp = min(item_shield_max, item_shield_hp + applied)
		item_shield_changed.emit(item_shield_hp, item_shield_max)
		## Kalkan Bağı (2026-10-10, kullanıcı: "kalkan bağı doğru çalışmıyor, hiç etkisini görmedim"): kalkanın ANA kaynağı olan doğal yenilenme
		## buradan geçiyor ama bağa hiç yansımıyordu (sadece heal_shield yansıyordu) -> bağ pratikte yalnız HASARI paylaşıyordu.
		_kalkan_bagi_mirror(applied)


## Eşyaların (bkz. scripts/items.gd) zamanla/koşula bağlı pasiflerini işler -
## sürekli statlar zaten _apply_item_stats() ile satın alma anında uygulanıyor,
## burada sadece "belirli bir koşulda aktif/pasif olan" ya da "sayaç isteyen"
## pasifler var: Deri Çizme (hareket halinde sıvışma), Vitamin (hasar sonrası
## regen penceresi geri sayımı). DÜZELTME (zırh kaldırıldı): Steroid'in
## "düşük canda fazladan zırh" pasifi burada dururdu, zırhla birlikte
## kaldırıldı (bkz. items.gd steroid tanımı).
func _process_item_passives(delta: float) -> void:
	## Deri Çizme: sadece hareket halindeyken aktif sıvışma bonusu (bkz.
	## take_damage() effective_dodge).
	if item_move_dodge_base > 0.0:
		var input_direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
		item_move_dodge_active = item_move_dodge_base if input_direction.length() > 0.1 else 0.0

	## Vitamin: hasar sonrası 5sn'lik regen penceresi geri sayımı (bkz.
	## take_damage() - pencere orada 5.0'a set edilir; gerçek regen
	## uygulaması _process_regen() içinde, timer > 0 olduğu sürece).
	if item_vitamin_regen_timer > 0.0:
		item_vitamin_regen_timer = max(0.0, item_vitamin_regen_timer - _rdelta(delta)) ## yenilenme penceresi güvenli alanda donar (madde 325)
	_process_new_item_passives(delta)


## Şovalye (Paladin)'in TEMEL yeteneği (skill2 id 10): saniye başına %5 +
## zırhının %500'ü kadar kalkan, HER KAREDE sürekli (Oakley aynı id'yi
## kullanır ama kendi ayrı tik tabanlı formülüne sahiptir - bkz. aşağıdaki
## karakter ayrımı ve _process_healer_shield_tick).
## DÜZELTME (kullanıcı isteği: "şovalye adamın kalkan yenilenme skilinin
## saldırı gücü oranını silip zırh oranının %500ü olarak değiştir yani 1
## zırhı varsa skill açıkken her saniye 5 kalkan yenilenecek") - eskiden
## ikinci terim saldırı gücüne (damage_bonus * 2.0), sonra ZIRHA (armor * 5.0)
## bağlıydı. DÜZELTME (kullanıcı isteği: "şovalye adamın E yeteneği artık
## Zırhının %500'üne göre yenilenmesi artmayacak, bundan sonra sadece
## Aktifken saniyede EKSİK kalkan miktarının %5'ini yenileyecek") - zırh
## terimi tamamen kaldırıldı, "max kalkanın %5'i" yerine "EKSİK kalkanın
## (item_shield_max - item_shield_hp) %5'i" formülüne geçildi (bkz. aşağıdaki
## regen_amount hesabı) - dolu kalkana yaklaştıkça yenilenme doğal olarak
## yavaşlıyor.
const KALKAN_YENILEME_PERCENT_PER_SEC := 0.05
## Kullanıcı isteği (2026-09-25): "Q yeteneğinin kalkan yenilenmesini her saniye %5 eksik kalkan ve %5 maksimum kalkan
## olarak yenilenir şekilde güncelle" - eksik kalkanın %5'ine EK olarak maksimum kalkanın %5'i (eksik miktarı aşamaz).
const KALKAN_YENILEME_MAX_PERCENT_PER_SEC := 0.05

## Oakley'nin TEMEL yeteneği (skill2 id 10) - kullanıcı isteğiyle yeniden
## tasarlandı: "6 saniye boyunca her saniye kendinin veya müttefiğinin %1
## maksimum kalkanı + Oakley'nin saldırı gücü oranının %200'ü kadar kalkan
## yenilesin. %'lik kalkan yenileme HEDEFİN KENDİSİNE özgüdür, saldırı gücü
## oranı ise Oakley'nin saldırı gücünden hesaplanır." Sonradan kullanıcı
## isteğiyle saldırı gücü oranı %200'den %60'a düşürüldü (kalkan yenileme
## çok güçlüydü).
const OAKLEY_E_TICK_PERCENT := 0.01 ## saniyede: hedefin kendi max kalkanının %1'i
const OAKLEY_E_TICK_ATTACK_RATIO := 0.6 ## saniyede: + Oakley'nin saldırı gücünün %60'ı
## DÜZELTME (kullanıcı isteği: "Melekin kalkan yeteneğinin saldırı gücü
## oranını %40'a düşür" + "oakley ve melek farklı karakterler, isim hatasına
## yol açan her neyi düzelt") - bu tik SADECE Oakley (roster 2) DEĞİL, Melek
## (roster 10) tarafından da kullanılıyor (bkz. _process_kalkan_yenileme),
## ama oranın TEK bir OAKLEY_* sabitinden okunması Melek'e özel bir ayar
## yapmayı Oakley'i de değiştirmeden imkansız kılıyordu. Artık Melek KENDİ
## oranını kullanıyor (bkz. _process_healer_shield_tick'teki seçim) - Oakley
## OAKLEY_E_TICK_ATTACK_RATIO'da (%60) AYNEN kalıyor.
const MELEK_E_TICK_ATTACK_RATIO := 0.4 ## saniyede: Melek'in saldırı gücünün %40'ı (Oakley'den AYRI, bkz. yukarıdaki not)
const OAKLEY_E_RANGE := 300.0
const OAKLEY_E_TICK_INTERVAL := 1.0
var _oakley_e_tick_timer: float = 0.0
var _oakley_e_ally_target: Node2D = null

func _process_kalkan_yenileme(delta: float) -> void:
	if not is_kalkan_yenileme_active:
		return
	## Oakley (roster id 2) VE Melek (roster id 10, Oakley'nin birebir klonu -
	## bkz. characters.gd DEFS[10] yorumu "Oakley'nin bütün yetenekleri Melek'e
	## olduğu gibi geçecek"): tik tabanlı, kendine+müttefiğe uygulanan versiyon.
	## DÜZELTME (kullanıcı bildirimi: "şovalye adamın kalkan yeteneği oakley
	## ve meleğin kalkan yeteneği gibi çalışıyor") - kök neden: bu kontrol
	## sadece "== 2" idi, Melek'in roster id'si (10) hiç eklenmemişti (yorum
	## bunun yapıldığını iddia ediyordu ama kod hiç güncellenmemişti). Sonuç:
	## Melek yanlışlıkla Şovalye'nin GENERİK (müttefiksiz, %5/sn) formülüne
	## düşüyordu - Şovalye/diğer skill2=10 sahipleri (sadece Şovalye) bundan
	## tamamen ayrı kalmaya devam ediyor.
	if GameManager.selected_char_id == 2 or GameManager.selected_char_id == 10:
		_process_healer_shield_tick(delta)
		return
	if item_shield_max <= 0:
		return
	var ability_slow_mult: float = ABILITY_SLOW_MULT if item_shield_ability_slow_timer > 0.0 else 1.0
	var missing_shield: float = item_shield_max - item_shield_hp
	## Evrim (Şovalye) "Güçlü Yenilenme": yenilenen kalkan %25 fazla.
	var evo_regen_mult: float = EVO_SOVALYE_Q_REGEN_MULT if has_evo("sovalye_q3") else 1.0
	var regen_amount: float = (missing_shield * KALKAN_YENILEME_PERCENT_PER_SEC + item_shield_max * KALKAN_YENILEME_MAX_PERCENT_PER_SEC) 			* delta * ability_slow_mult * evo_regen_mult * heal_power_mult() ## İyileştirme ve Kalkan Gücü (kalkan yenilenmesi)
	regen_amount = minf(regen_amount, missing_shield)
	if item_shield_hp < item_shield_max and delta > 0.0: ## delta 0 = güvenli alanda donuk (madde 325)
		## Gerçek artış anlık değil, _process_shield_regen_tick() ile
		## "tik"leniyor (bkz. _shield_regen_tick_pending sınıf üstü yorumu).
		_shield_regen_tick_pending += regen_amount
		_shield_regenerating = true
		BalanceLogScript.on_gain("s:sovalye_kiskirtma", 0.0, regen_amount) ## Şovalye Q yenilemesi (Shift ipucu "BU OYUNDA")


## Oakley'nin TEMEL yeteneği için saniyede bir tetiklenen tik - hem Oakley'yi
## hem de (hâlâ menzilde/geçerliyse) _skill_kalkan_yenileme()'de kilitlenen
## müttefiği aynı anda kalkan yönünden iyileştirir.
func _process_healer_shield_tick(delta: float) -> void:
	var ability_slow_mult: float = ABILITY_SLOW_MULT if item_shield_ability_slow_timer > 0.0 else 1.0
	_oakley_e_tick_timer -= delta
	if _oakley_e_tick_timer > 0.0:
		return
	_oakley_e_tick_timer += OAKLEY_E_TICK_INTERVAL

	## bkz. MELEK_E_TICK_ATTACK_RATIO üstündeki DÜZELTME notu - Melek (roster
	## 10) KENDİ oranını kullanır, Oakley (roster 2, aynı fonksiyonu paylaşan
	## tek diğer karakter) OAKLEY_E_TICK_ATTACK_RATIO'da değişmeden kalır.
	var attack_ratio: float = MELEK_E_TICK_ATTACK_RATIO if GameManager.selected_char_id == 10 else OAKLEY_E_TICK_ATTACK_RATIO
	var attack_power_bonus: float = damage_bonus * attack_ratio * ability_slow_mult
	## Melek'in kendi payı (madde 292): bu tikte bir dosta GERÇEKTEN kalkan gidiyorsa %50, kimseye gitmiyorsa (dost yok / menzil dışı /
	## kalkanı dolu) %100. SADECE self_tick'e uygulanır, ally_tick attack_power_bonus'u TAM kullanır. Bkz. _melek_self_amount_mult.
	var ally_in_range: bool = _melek_bond_holds(_oakley_e_ally_target, OAKLEY_E_RANGE, "melek_e4") \
			and "item_shield_max" in _oakley_e_ally_target and "item_shield_hp" in _oakley_e_ally_target
	var ally_gets_shield: bool = ally_in_range and float(_oakley_e_ally_target.item_shield_max) > 0.0 \
			and float(_oakley_e_ally_target.item_shield_hp) < float(_oakley_e_ally_target.item_shield_max)
	var self_amount_mult: float = _melek_self_amount_mult(ally_gets_shield)
	## Evrim "Güçlü Kalkan": verilen TÜM kalkan (kendisi + dost) %25 fazla.
	var evo_shield_mult: float = EVO_MELEK_SHIELD_MULT if has_evo("melek_e3") else 1.0

	## Kendisi: %1 kendi max kalkanı + saldırı gücünün %200'ü. Kullanıcı
	## isteği: "bütün yetenekler kritik vuruş yapabilir ... kalkan verme de
	## dahil" - her tik kendi kritik zarını atıyor.
	if item_shield_max > 0.0 and item_shield_hp < item_shield_max:
		var self_tick: float = _apply_ability_crit(((item_shield_max * OAKLEY_E_TICK_PERCENT * ability_slow_mult) + attack_power_bonus) * self_amount_mult * evo_shield_mult, _roll_ability_crit()) * heal_power_mult() ## kendi payı da İyileştirme Gücü ile büyür
		if self_tick > 0.0:
			_shield_regen_tick_pending += self_tick
			_shield_regenerating = true
			BalanceLogScript.on_gain("s:melek_kalkan", 0.0, minf(self_tick, item_shield_max - item_shield_hp))

	## Müttefik: %1 KENDİ max kalkanı + Oakley'nin saldırı gücünün %200'ü -
	## hedef hâlâ geçerli/canlı VE menzildeyse (multiplayer'da hareket
	## edebilir), kalkan alanları varsa (herkeste yok, ör. Matthew'in
	## yaratığı) uygulanır, yoksa sessizce atlanır.
	## Evrim "Sarsılmaz Bağ": bağ kurulduktan sonra menzil kontrol edilmez (ally_in_range yukarıda hesaplandı).
	## Evrimler "Kutsal Zırh" / "Kanatlı Adımlar": bağ sürerken bağlı dosta VE Melek'e süreli buff (her tikte tazelenir).
	_melek_refresh_e_buffs(ally_in_range)
	if ally_in_range:
		var ally_shield_max: float = _oakley_e_ally_target.item_shield_max
		var ally_shield_hp: float = _oakley_e_ally_target.item_shield_hp
		if ally_shield_max > 0.0 and ally_shield_hp < ally_shield_max:
			var ally_tick: float = _apply_ability_crit(((ally_shield_max * OAKLEY_E_TICK_PERCENT * ability_slow_mult) + attack_power_bonus) * evo_shield_mult, _roll_ability_crit())
			if ally_tick > 0.0:
				## bkz. _apply_shield_heal_to_ally üstündeki BUG DÜZELTMESİ notu -
				## hedef gerçek bir uzak oyuncuysa RPC ile kendi istemcisine
				## ulaştırılıyor, doğrudan kozmetik kuklaya yazılmıyor.
				_apply_shield_heal_to_ally(_oakley_e_ally_target, ally_tick, &"s:melek_kalkan")
				_spawn_wave_beam_to_ally(_oakley_e_ally_target, "shield")
	## Kullanıcı isteği ("efekt sistemi" - kalkan.png): "kalkan bağı kesilirse
	## efekt de kapanmalı" - bkz. heal tarafındaki AYNI geçiş-yakalama deseni.
	if ally_in_range and not _melek_shield_ally_aura_on:
		_set_ally_aura(_oakley_e_ally_target, "shield", true)
		_melek_shield_ally_aura_on = true
	elif not ally_in_range and _melek_shield_ally_aura_on:
		_set_ally_aura(_oakley_e_ally_target, "shield", false)
		_melek_shield_ally_aura_on = false


## Melek ULTİ - Kutsal Korku (skill3 id 32). 2026-10-11 REWORK (kullanıcı isteği): "Melek 2 saniyeliğine havalanıp (arkasından
## sarı beyaz parıltılı sihirli melek kanatları görünür ve bu esnada hareket edemez) ... sarı parıltılı ışıkla parlayarak
## etrafındaki tüm yaratıkları 5 saniye boyunca geriye itip korkutur (bossları ise sadece uzağa iterek %80 yavaşlatır) ...
## aktifleştiğinde etrafındaki müttefiklere ve kendine anında %100 saldırı gücü kadar can ve kalkan yeniler. (120 sn)".
## Eskiden 4 sn korku + bağlı dostların etrafında da merkez vardı; artık TEK merkez Melek'in kendisi.
## Havalanma: skill3 "active" süresi (MELEK_R_ASCEND_TIME) boyunca _physics_process hareketi kilitler (_melek_ascending);
## kanat/parlama/yükselme görseli fx_melek_ascend.gd (yerel + ağ, _play_and_broadcast_skill_fx).
const MELEK_FEAR_RADIUS := MelekHolyScript.RADIUS ## fx_melek_holy.gd sok halkasi ayni yaricapa kadar genisler (tek kaynak)
const MELEK_FEAR_DURATION := 5.0
const MELEK_R_ASCEND_TIME := MelekAscendScript.LIFE
const MELEK_R_PUSH_DISTANCE := 140.0 ## normal yaratıklar: anlık geri itme (sonra 5 sn kaçarlar)
const MELEK_R_BOSS_PUSH_DISTANCE := 400.0 ## bosslar "uzağa": enemy.gd SKILL_PUSH_BOSS_MULT (x0,4) sonrası ~160 px
const MELEK_R_BOSS_SLOW := 0.80
const MELEK_R_HEAL_SHIELD_RATIO := 1.0 ## saldırı gücünün %100'ü kadar can VE kalkan (kendine + yarıçaptaki dostlara)

func _melek_ascending() -> bool:
	return skill3_state == "active" and get_skill3_id() == 32


func _skill_melek_fear() -> void:
	var center: Vector2 = global_position
	for e in Enemy.get_enemies_near(get_tree(), center, MELEK_FEAR_RADIUS):
		if not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		if center.distance_to(e.global_position) > MELEK_FEAR_RADIUS:
			continue
		var dir: Vector2 = e.global_position - center
		if dir.length() < 1.0:
			dir = Vector2.from_angle(randf() * TAU)
		if e.get("is_boss") == true:
			if e.has_method("apply_skill_push"):
				e.apply_skill_push(dir, MELEK_R_BOSS_PUSH_DISTANCE, true) ## ulti: boss itilir
			if e.has_method("apply_slow"):
				BalanceLogScript.on_cc("s:melek_korku", "slow", e, MELEK_FEAR_DURATION)
				e.apply_slow(MELEK_R_BOSS_SLOW, MELEK_FEAR_DURATION, true)
		else:
			if e.has_method("apply_skill_push"):
				e.apply_skill_push(dir, MELEK_R_PUSH_DISTANCE, true)
			if e.has_method("apply_fear"):
				BalanceLogScript.on_cc("s:melek_korku", "fear", e, MELEK_FEAR_DURATION)
				e.apply_fear(center, MELEK_FEAR_DURATION)
	## Anında can + kalkan: kendine ve yarıçaptaki dostlara (gerçek oyuncular RPC ile kendi istemcilerinde, bkz.
	## _apply_heal_to_ally / _apply_shield_heal_to_ally - İyileştirme ve Kalkan Gücü VERENİN çarpanıyla).
	var is_crit: bool = _roll_ability_crit()
	var amount: float = _apply_ability_crit(damage_bonus * MELEK_R_HEAL_SHIELD_RATIO, is_crit)
	heal(amount, true, &"s:melek_korku")
	heal_shield(amount, true, true, &"s:melek_korku")
	for ally in get_tree().get_nodes_in_group("player_ally"):
		if ally == self or not is_instance_valid(ally) or _ally_is_down(ally) or not (ally is Node2D):
			continue
		if center.distance_to((ally as Node2D).global_position) > MELEK_FEAR_RADIUS:
			continue
		_apply_heal_to_ally(ally as Node2D, amount, &"s:melek_korku")
		_apply_shield_heal_to_ally(ally as Node2D, amount, &"s:melek_korku")
		_set_ally_aura(ally as Node2D, "holy", true)
	## "Yeniden Doğuş" (R finali): Q ve E beklemeleri sıfırlanır.
	if has_evo("melek_rf"):
		_evo_reset_cooldown("skill")
		_evo_reset_cooldown("skill2")
		_play_and_broadcast_skill_fx(FxEvoCooldownResetScene)
	## Görsel: anlık kutsal patlama (şok halkası korku yarıçapını gösterir) + 2 sn kanatlı havalanma (yerel + diğer oyuncular).
	_play_and_broadcast_skill_fx(FxMelekHolyScene)
	_play_and_broadcast_skill_fx(FxMelekAscendScene)
	_play_skill_sfx("melek_ulti")


## Oyun içinde TAB Godot'nun arayüz odağını gezdirmesin (odaklanan bir düğmeye sonra Boşluk basardı). Eylemin kendisi _physics_process'te
## okunur (Input tekili bundan etkilenmez); menü / sohbet / panel açıkken tuşa dokunulmaz.
func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.is_action("mana_shield") and not _skill_keys_blocked() and not _menu_input_locked:
		get_viewport().set_input_as_handled()


## MANA KALKANI AÇ/KAPA (madde 842). Açılışta baloncuk büyüyerek belirir ve kısa süre görünür (ShieldVisual.MANA_SHOW_TIME), kapanışta aynı
## büyüme animasyonu TERSTEN oynar (ShieldVisual.close). Uzak kukla aynı geçişi anlık görüntüdeki "mana_shield_on" değişiminden oynatır.
func toggle_mana_shield() -> void:
	## Madde 852: oyun başındaki "Mana" açılmaz (ShieldEnchantDefs.can_toggle) - yalnız karakterin üstünde uyarı ("MANA YETERSİZ" ile aynı
	## yüzen yazı). Basılı tutup arka arkaya basınca yazılar üst üste binmesin diye MANA_NONE_MSG_MSEC aralık.
	if not mana_shield_on and not ShieldEnchantDefs.can_toggle():
		var now_ms: int = Time.get_ticks_msec()
		if now_ms - _mana_none_msg_msec >= MANA_NONE_MSG_MSEC:
			_mana_none_msg_msec = now_ms
			_spawn_floating_text("MANA KALKANIN YOK", Color(0.4, 0.7, 1.0))
		return
	## Aç-kapa koruması (kullanıcı kuralı, TOGGLE_CLOSE_GUARD_MSEC): açtıktan hemen sonra ikinci basış kapatmaz.
	if mana_shield_on and not _toggle_close_allowed("mana"):
		return
	if mana_shield_on and _last_stand_timer > 0.0: ## Son Kalkan süresince kapatılamaz
		return
	set_mana_shield(not mana_shield_on)


const MANA_NONE_MSG_MSEC := 600
var _mana_none_msg_msec: int = -100000


func set_mana_shield(on: bool) -> void:
	if on == mana_shield_on or (on and (item_shield_max <= 0.0 or not ShieldEnchantDefs.can_toggle())):
		return
	mana_shield_on = on
	if overhead_bar != null:
		overhead_bar.set_mana_guard(on) ## can çerçevesinde koruma konturu (madde 869)
	if on:
		_toggle_mark_opened("mana")
	_mana_show_timer = ShieldVisualScript.MANA_SHOW_TIME if on else 0.0
	if shield_visual == null:
		return
	if on:
		_bubble_active = true
		shield_visual.set_shield_type(_owned_shield_type_key())
		shield_visual.open_mana()
	elif not is_shielded: ## Şovalye R kubbesi açıkken baloncuk onun: kapanış oynamaz
		_bubble_active = false
		_damage_flash_timer = 0.0
		if mana_fx:
			mana_fx.hide_all()
		shield_visual.close()


## Baloncuk iki ayrı kaynaktan görünür olabilir: Şovalye Adam'ın R-tuşu
## becerisi (is_shielded) VEYA dükkandan alınan kalıcı Sihirli Kalkan
## (item_shield_hp > 0). İkisinden biri true olduğu sürece baloncuk görünür;
## ikisi de kapanınca kaybolur. Edge-triggered: sadece durum gerçekten
## değiştiğinde tetiklenir.
##
## GÖRÜNME/KAYBOLMA ANİMASYONU seçimi artık NEDENE göre ayrılıyor (bkz.
## shield_visual.gd'nin appear/dismiss/show_instant/hide_instant ayrımı):
## grow SADECE gerçek bir yenilenme/aktifleşme başlangıcında, pop SADECE
## gerçek bir "kalkan kırıldı/skill bitti" anında oynar - salt hasar flaşı
## (kalkan dolu/sabit/azalıyor ama yenilenmiyor) grow/pop'u TETİKLEMEZ,
## doğrudan "loop" gösterip sessizce kaybolur. Eskiden HER hasar flaşında
## appear()/dismiss() çağrılıyordu; flaş süresi (0.6sn) grow animasyonunun
## kendi süresinden (0.83sn) bile kısa olduğu için baloncuk loop'a hiç
## ulaşamıyor, sürekli büyüme/patlama arasında kesiliyordu (bkz. kullanıcı
## bildirimi: "hasar alırken hep başlangıç ve son kısmını gösteriyor").
## BUG DÜZELTMESİ (kullanıcı bildirimi 2026-09-25: "ölüyken bazen kalkan efekti takılı kalıyor kalmamalı") - kök neden:
## _update_shield_bubble() _physics_process'te ölü/düşmüş erken dönüşlerinin SONRASINDA çağrılıyor. Baloncuk (hasar
## flaşı/yenilenme) görünürken ölen oyuncuda bir daha hiç çağrılmıyor, _bubble_active true kalıyor ve main.gd onu
## "shield_bubble_visible" olarak diğer oyunculara da göndermeye devam ediyordu (downed iken "dead" bayrağı false
## gittiği için uzak kopya da gizlemiyordu). Artık ölü/düşmüş her karede baloncuk sessizce kapanır; Şovalye'nin cesette
## kalabilecek R kubbesi ve E emilim efekti de aynı yerde kapanır.
func _hide_combat_visuals_while_dead() -> void:
	_bubble_active = false
	## Solma tween'i yerine anında gizle: ölüm ekranı ağacı duraklatırsa tween de durur ve baloncuk yine asılı kalırdı.
	if shield_visual and shield_visual.visible and shield_visual.has_method("_hide_now"):
		shield_visual.call("_kill_fade_tween")
		shield_visual.call("_hide_now")
	_damage_flash_timer = 0.0
	_mana_show_timer = 0.0
	if mana_fx:
		mana_fx.suppress()
	if paladin_zone_active and skill3_state == "active":
		_cancel_active_skill3_early()
	if paladin_guard_active:
		paladin_guard_active = false
		_sovalye_e_ap_revert()
		_refresh_paladin_guard_visual()


func _update_shield_bubble(delta: float) -> void:
	if _damage_flash_timer > 0.0:
		_damage_flash_timer = max(0.0, _damage_flash_timer - delta)
	_shaman_link_timer = maxf(0.0, _shaman_link_timer - delta)
	var shaman_linked: bool = _shaman_link_timer > 0.0

	var owned_type: String = _owned_shield_type_key()
	if shield_visual and shield_visual.has_method("set_shield_type"):
		shield_visual.set_shield_type(owned_type)
	if mana_fx:
		mana_fx.set_shield_type(owned_type)

	## Savaş Kalkanı (always_regen=true) neredeyse HER zaman "yenileniyor"
	## sayılır (delay yok, dolana kadar sürekli tırmanıyor) - bu yüzden
	## diğer 3 türden farklı olarak _shield_regenerating'i should_show'a HİÇ
	## katmıyoruz: kullanıcı isteği "savaş kalkanı daima yenilenen bir kalkan
	## olduğu için baloncuk efekti SADECE hasar alınca görünsün". is_shielded
	## (Şovalye Adam'ın R-tuşu becerisi) bundan bağımsız, her türde aynı
	## şekilde kalıcı gösterime devam eder.
	var is_combat_shield: bool = owned_type == "shield_savas"
	## is_shielded (Şovalye Adam'ın R-tuşu becerisi) hâlâ beceri süresince
	## kalıcı gösterir. Sihirli Kalkan (item shield) tarafı ise SADECE hasar
	## alırken (_damage_flash_timer) ve (Savaş Kalkanı DIŞINDA) gerçekten
	## yenilenirken (_shield_regenerating) görünür - dolu dururken baloncuk
	## göstermez.
	## 2026-10-14 (madde 151): baloncuk/yenilenme/kırılma eski haline döndü; Mana Kalkanının HASAR ALMA efekti
	## mana_shield_fx.gd'nin darbe mührü (baloncuk hasarda artık flaşlamaz, bkz. take_damage).
	## Madde 565: Melek E bağı bu oyuncunun kalkanına bağlıyken baloncuk (kalkan yenilenme efekti) bağ boyunca açık - Savaş Kalkanı
	## dahil (ip baloncuğa bağlanır). Karar burada: _bubble_active main.gd "shield_bubble_visible" ile herkese gider.
	var bond_bubble: bool = _melek_bond_holds_bubble()
	## Madde 842: Mana Kalkanı kapalıyken baloncuk (hasar/yenilenme/bağ) hiç görünmez; Şovalye R kubbesi (is_shielded) bir yetenek, ayrı.
	_mana_show_timer = maxf(0.0, _mana_show_timer - delta)
	var regen_show: bool = mana_shield_on and _shield_regenerating and not is_combat_shield
	bond_bubble = mana_shield_on and bond_bubble
	shaman_linked = mana_shield_on and shaman_linked
	var mana_show: bool = mana_shield_on and (_damage_flash_timer > 0.0 or _mana_show_timer > 0.0)
	var should_show: bool = is_shielded or mana_show or regen_show or bond_bubble or shaman_linked
	var shield_skill_just_ended: bool = _shield_active_prev_frame and not is_shielded

	if should_show and not _bubble_active:
		_bubble_active = true
		if shield_visual:
			if is_shielded or regen_show or bond_bubble or shaman_linked:
				shield_visual.appear() ## gerçek yenilenme/aktifleşme anı - grow
			else:
				shield_visual.show_instant() ## salt hasar flaşı - doğrudan loop
	elif not should_show and _bubble_active:
		_bubble_active = false
		if shield_visual:
			var truly_broke: bool = shield_skill_just_ended or (item_shield_max > 0 and item_shield_hp <= 0.0)
			if truly_broke:
				shield_visual.dismiss() ## gerçek "kalkan bitti" anı - pop
			else:
				shield_visual.hide_instant() ## salt flaş süresi doldu - sessiz solma

	_shield_active_prev_frame = is_shielded


func _process_spray(delta: float) -> void:
	if GameManager.spray_level <= 0:
		return
	spray_timer += delta
	if spray_timer >= 10.0:
		spray_timer = 0.0
		_do_repel()


func _do_repel() -> void:
	var radius: float = 150.0 + GameManager.spray_level * 10.0
	var push: float = 70.0 + GameManager.spray_level * 6.0
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e):
			continue
		var d: float = global_position.distance_to(e.global_position)
		if d < radius and d > 0.1:
			var dir: Vector2 = (e.global_position - global_position).normalized()
			if e.has_method("apply_knockback_force"):
				e.apply_knockback_force(dir, push)
			else:
				e.global_position += dir * push
	_spawn_ring(Color(0.55, 0.85, 1.0))


# ---------- Character passives (always-on, unlike the R-key ulti / E-key temel) ----------

const PetScene := preload("res://scenes/player_pet.tscn")
var _matthew_pet: Node2D = null
## bkz. _spawn_matthew_pet/_on_matthew_pet_died - broadcast_pet_spawn/despawn
## ve konum senkronu (broadcast_pet_state) için aynı benzersiz kimlik.
var _matthew_pet_instance_id: String = ""

## Tracked explicitly instead of only polling is_instance_valid(_matthew_pet) -
## that polling approach was fragile around queue_free()'s one-frame delay and
## ended up only ever respawning the pet once. _matthew_pet_alive is flipped
## precisely by the pet's own "died" signal (see _on_matthew_pet_died), so the
## respawn countdown always starts at the right moment no matter how the pet
## died (combat or Matthew's own sacrifice).
var _matthew_pet_alive: bool = false
var _matthew_respawn_timer: float = 0.0 ## starts at 0 so the pet spawns on the very first tick
const MATTHEW_RESPAWN_DELAY := 30.0

## DÜZELTME (kullanıcı isteği: "oakley ve melek farklı karakterler, bunları
## bağlayan veya isim hatasına yol açan her neyi düzelt - eskiden Oakley'nin
## yetenekleri Melek'e geçti diye kodlar hala Oakley'e ait sanıyor, Melek'in
## yeteneklerinin adı Melek'le alakalı olmalı") - bu pasif fonksiyon/sabitler
## PRATİKTE SADECE Melek'e ait (Oakley roster id 2 yukarıdaki dispatch'te
## AYRI _process_oakley_passive'e gidiyor, buraya hiç düşmüyor) ama hala
## "OAKLEY_" önekini taşıyorlardı - MELEK_ olarak yeniden adlandırıldı.
const MELEK_PASSIVE_RANGE := 300.0
## DÜZELTME (kullanıcı isteği: "Melek'in pasifi %0.5 can yerine saldırı
## gücünün %5'si olarak güncelle. Yani 100 saldırı gücü varsa 5 can
## yenileyecek yakınındaki herkes.") - eskiden HER hedefin KENDİ max canının
## %0.5'iydi (bkz. _passive_melek - herkese FARKLI, kendi canına göre bir
## miktar); artık Melek'in KENDİ saldırı gücünün (damage_bonus) sabit bir
## yüzdesi - TEK bir ortak miktar, hem Melek'in kendisine hem her müttefike
## AYNI şekilde uygulanıyor.
## DÜZELTME (kullanıcı isteği: "Melek'in pasifinin can yenilenmesi saldırı
## gücü oranını %5'ten %2'ye düşür") - %5 çok güçlü bulundu.
## 2026-10-14 (kullanıcı isteği: "melekin pasifini %50 güçlendir fakat can yerine kalkan versin"): buff geri alındı (%2 kaldı), sadece CAN yerine mana
## kalkanı (heal_shield / _apply_shield_heal_to_ally; kalkan sahibi olmayanda - kalkan yoksa - etkisiz, Melek R ile aynı kural).
const MELEK_PASSIVE_ATTACK_POWER_PERCENT := 0.02 ## saldırı gücünün %2'si/sn (kalkan)
const MELEK_PASSIVE_TICK_INTERVAL := 1.0
var _melek_passive_tick_timer: float = 0.0

## Talon: "her yetenek kullandığında yığılan güç" - kullanıcı isteği (YENİ
## KİT, eski "canı azalınca saldırı hızı artışı" pasifi TAMAMEN kaldırıldı):
## her yetenek (skill/skill2/skill3) kullanımında +1 yük (en fazla 5, bkz.
## _talon_add_passive_stack - _activate_skill/_activate_skill2/_activate_
## skill3'ün ÜÇÜNDE de çağrılıyor), her yük +%5 saldırı gücü (talon_damage_
## bonus üzerinden, weapon.gd zaten bunu okuyordu) ve +%4 hasar azaltma
## (take_damage()'taki _talon_passive_damage_taken_mult() üzerinden) verir.
## TALON_PASSIVE_GRACE_DURATION boyunca yeni bir yetenek kullanılmazsa
## yükler TALON_PASSIVE_DECAY_INTERVAL'de bir azalmaya başlar.
const TALON_PASSIVE_MAX_STACKS := 5
const TALON_PASSIVE_ATK_PER_STACK := 0.05 ## +%5 saldırı gücü / yük (BALANCE_REV 133: 0,06 -> 0,05, en fazla +%25)
const TALON_PASSIVE_DMG_REDUCTION_PER_STACK := 0.04 ## +%4 hasar azaltma / yük
const TALON_PASSIVE_GRACE_DURATION := 6.0 ## yeni kullanım olmadan yük azalmaya BAŞLAMADAN önceki süre
const TALON_PASSIVE_DECAY_INTERVAL := 2.0 ## bu süreden sonra HER 2sn'de bir yük azalır
var _talon_passive_stacks: int = 0
var _talon_passive_grace_timer: float = 0.0
var _talon_passive_decay_timer: float = 0.0


func _process_character_passive(delta: float) -> void:
	## Güvenli alanda (satıcı koruması / demirci) karakter pasifleri DURUR (madde 327, kullanıcı: "o esnada pasifler ve petler hala çalışıyor
	## çalışmamalıydı"): Melek iyileştirme tiki, Oakley çiçek sayacı, Matthew Yıldırım Hızı (momentum/iz), Talon yük azalması hiç ilerlemez,
	## çıkınca kaldıkları yerden devam eder (madde 325 "zaman donar" ile aynı kural).
	if is_safe_zone_frozen():
		_quiet_passives_in_safe_zone()
		return
	## DÜZELTME (kullanıcı isteği: "Oakleyin pasifi silinecek ve Q su bundan
	## sonra pasifi olacak") - eskiden Oakley'nin pasifi skill id 1'e (Q/ULTİ
	## yuvası) göre dallanıyordu, Melek'le PAYLAŞILAN bu id'ye bağlı olduğu
	## için _process_character_passive'in _process_oakley_passive'e giden
	## kısmı Oakley'nin "skill" alanı Arı Sürüsü'ne (id 33) taşınınca hiç
	## tetiklenmeyecekti - Necromancer'ın ruh toplama bug'ıyla (bkz. o
	## düzeltmenin notu) AYNI hata sınıfı. Artık Oakley roster id'sine (2)
	## göre DOĞRUDAN, en başta ayrılıyor - hangi yetenek Q/E/R'de olursa
	## olsun bozulmaz.
	if GameManager.selected_char_id == 2:
		_process_oakley_passive(delta)
		return
	## DÜZELTME (kullanıcı isteği 2026-09-22: "Matthew'in yeni skili... Q'ya
	## yerleştir") - Matthew'in pasifi (tilki çağırma/yeniden doğurma) eskiden
	## BURADAKİ match'te "skill" id'sine (9, Feda Kalkanı) göre dallanıyordu;
	## Feda Kalkanı R'ye taşınıp Q'ya yeni bir id (43) gelince bu dal ASLA
	## tetiklenmeyecekti - Oakley'nin YUKARIDAKİ AYNI hata sınıfına (bkz. o
	## notun açıklaması) düşerdi. Oakley'yle AYNI çözüm: roster id'sine (3)
	## göre DOĞRUDAN, en başta ayrılıyor - hangi yetenek Q/E/R'de olursa olsun
	## bozulmaz.
	if GameManager.selected_char_id == 3:
		_passive_matthew(delta)
		return
	## DÜZELTME (2026-11-16): Talon pasifi "38" (Q yetenek kimliği) ile dağıtılıyordu; madde 622'de dash E'ye geçince Q = 36 (Silah
	## Salvosu) oldu ve yük AZALMASI hiç çalışmadı (yükler sonsuza dek kalıyordu). Oakley/Matthew gibi roster kimliğiyle (1) ayrılır.
	if GameManager.selected_char_id == 1:
		_passive_talon(delta)
		return
	match get_skill_character_id():
		## Melek eski pasifini ("kendini+müttefikleri %0.5/sn yeniler",
		## _passive_melek) AYNEN koruyor - skill id 1 artık SADECE Melek'in.
		1: _passive_melek(delta)
		7: _passive_melek(delta) ## artık kullanılmıyor ama zararsız - eski/olası gelecek eşleme
		## DÜZELTME: bu dispatch ESKİDEN "8" idi (Talon'un ESKİ ulti id'si,
		## Devleşme/Yer Sarsıntısı takası öncesinden kalma) - Talon'un GERÇEK
		## ulti id'si uzun süredir 15'ti (şimdi 38, bkz. characters.gd), yani
		## bu pasif dispatch ZATEN hiç tetiklenmiyordu (get_skill_character_id()
		## asla 8 dönmüyordu). "Talon yeni skilleri" isteğiyle pasif de
		## TAMAMEN yenilendi (bkz. _passive_talon), dispatch artık DOĞRU id'de.


## Melek (bkz. dosya başı "1:" dispatch notu - Oakley'nin roster id 2 için
## AYRI bir pasifi var, bu fonksiyon artık pratikte SADECE Melek'e ait):
## "her saniye kendinin ve müttefiklerinin canını yeniler" - BUG DÜZELTMESİ:
## eskiden SADECE müttefikleri iyileştiriyordu, kendisi hiç yenilenmiyordu
## (bkz. kullanıcı bildirimi: "pasifi çalışmıyor ... kendinin ve
## müttefiklerinin canını yenilemesi gerekiyor ama yenilemiyor") - artık
## kendi canı da her karede yenileniyor, menzil sınırlaması yok (kendisi
## zaten her zaman "menzilde"). DÜZELTME (kullanıcı isteği: "Melek'in pasifi
## %0.5 can yerine saldırı gücünün %5'si olarak güncelle") - miktar artık
## hedefin KENDİ max canının %0.5'i DEĞİL, Melek'in KENDİ saldırı gücünün
## (damage_bonus) %5'i - bkz. MELEK_PASSIVE_ATTACK_POWER_PERCENT.
## DÜZELTME (kullanıcı isteği: "oakley ve melek farklı karakterler, isim
## hatasına yol açan her neyi düzelt") - fonksiyon _passive_oakley'den
## _passive_melek'e yeniden adlandırıldı (zaten SADECE Melek çağırıyordu).
func _passive_melek(delta: float) -> void:
	_melek_passive_tick_timer += delta
	if _melek_passive_tick_timer < MELEK_PASSIVE_TICK_INTERVAL:
		return
	_melek_passive_tick_timer -= MELEK_PASSIVE_TICK_INTERVAL

	## bkz. MELEK_PASSIVE_ATTACK_POWER_PERCENT üstündeki DÜZELTME notu - TEK
	## bir miktar, Melek'in KENDİ damage_bonus'undan hesaplanır, hem kendisine
	## hem her müttefike (aşağısı) AYNI şekilde uygulanır.
	var passive_heal: float = damage_bonus * MELEK_PASSIVE_ATTACK_POWER_PERCENT
	_melek_sparkle_count += 1
	var sparkle: bool = _melek_sparkle_count % MELEK_SPARKLE_EVERY_TICKS == 0
	var sparkle_peers: Array = []
	if sparkle:
		_spawn_melek_sparkle(self)
		sparkle_peers.append(multiplayer.get_unique_id() if NetworkManager.is_multiplayer_active else 1)
	heal_shield(passive_heal, true, true, &"s:melek_pasif")

	for ally: Node in get_tree().get_nodes_in_group("player_ally"):
		if not is_instance_valid(ally) or _ally_is_down(ally):
			continue
		if global_position.distance_to(ally.global_position) > MELEK_PASSIVE_RANGE:
			continue
		if not ally.has_method("heal_shield"):
			continue
		## Uzak oyuncuya RPC + iki tarafta da (mavi) sayı, pete doğrudan heal_shield() - bkz. _apply_shield_heal_to_ally.
		_apply_shield_heal_to_ally(ally as Node2D, passive_heal, &"s:melek_pasif")
		if sparkle and "peer_id" in ally and int(ally.get("peer_id")) > 0:
			_spawn_melek_sparkle(ally as Node2D)
			sparkle_peers.append(int(ally.get("peer_id")))
	if sparkle and NetworkManager.is_multiplayer_active and not sparkle_peers.is_empty():
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "melek_sparkle", global_position, {"peers": sparkle_peers})


## Melek pasifinin görsel işareti (2026-10-10, prototip A "Artı Işıltısı"): MELEK_SPARKLE_EVERY_TICKS iyileştirme tikinde bir (ara ara) Melek'in ve menzildeki
## oyuncu müttefiklerin başında. Diğer istemciler "melek_sparkle" ile AYNI sahneyi (fx_melek_heal_sparkle.gd) hedef peer'lerin düğümüne kurar.
const MELEK_SPARKLE_EVERY_TICKS := 3
const FxMelekSparkleScript := preload("res://scripts/fx_melek_heal_sparkle.gd")
var _melek_sparkle_count: int = 0


func _spawn_melek_sparkle(target: Node2D) -> void:
	if target == null or not is_instance_valid(target):
		return
	var fx: Node2D = FxMelekSparkleScript.new()
	target.add_child(fx)


## DÜZELTME (kullanıcı isteği: "Oakleyin pasifi silinecek ve Q su bundan sonra
## pasifi olacak, ve otomatik olarak yakınlarına çiçek bırakacak... 2 yük
## olayı falan yok bunda dolduğu anda oakleyin yakınında rasgele yerlere
## bıraksın") - eski düşük-can tetiklemeli kalkan/can pasifi TAMAMEN
## kaldırıldı. Çiçek artık oyuncunun BASTIĞI bir yetenek değil (bkz. eski
## _try_oakley_flower/OAKLEY_FLOWER_MAX_CHARGES - 2 yük sistemi silindi),
## SADECE bu zamanlayıcı üzerinden kendiliğinden düşüyor - eski yük
## yenilenme süresi (18sn) yeni tek/sabit aralık olarak korundu (dengeyi
## büyük ölçüde değiştirmesin diye).
const OAKLEY_FLOWER_AUTO_INTERVAL := 18.0
## "yakınında rasgele yerlere" - Oakley'nin TAM konumu yerine bu yarıçap
## içinde rastgele bir noktaya düşer (bkz. _spawn_buyucu_meteor_strike/
## _apply_korsan_bombardment_tick ile AYNI "rastgele açı + rastgele mesafe"
## deseni).
const OAKLEY_FLOWER_DROP_RADIUS := 70.0
var _oakley_flower_auto_timer: float = OAKLEY_FLOWER_AUTO_INTERVAL
var _oakley_flower_id_counter: int = 0

func _process_oakley_passive(delta: float) -> void:
	_oakley_flower_auto_timer -= delta
	if _oakley_flower_auto_timer > 0.0:
		return
	_oakley_flower_auto_timer = OAKLEY_FLOWER_AUTO_INTERVAL
	_spawn_oakley_flower_auto()


## bkz. _process_oakley_passive üstündeki DÜZELTME notu. Eski _try_oakley_
## flower() ile BİREBİR AYNI kurulum (çiçeğin kendisi/ağ yayını), sadece
## konum artık Oakley'nin TAM üstü değil rastgele yakın bir nokta, ve
## bırakma anında kısa bir "sihirli bağ" efekti eşlik ediyor (kullanıcı
## isteği: "çiçek bırakırken bıraktığı yere doğru... ince bir sihirli bağ
## efekti oluşacak anlık").
func _spawn_oakley_flower_auto() -> void:
	var drop_pos: Vector2 = oakley_flower_auto_drop_pos(global_position)
	## bkz. eski _try_oakley_flower() üstündeki AYNI yorum - uzak istemcide gerçek Oakley referansı olmadığı için gereken tüm veri
	## extra_data ile taşınıyor (kurulum + yayın _spawn_oakley_flower_at'te, Hayat Ağacı'nın çiçekleriyle ortak - madde 266).
	_spawn_oakley_flower_at(drop_pos, global_position)
	_spawn_burst(Color(1.0, 0.7, 0.85))


## Otomatik çiçek konumu (hata defteri 2026-11-14: çiçek suya / engelin içine düşüyordu). Yarıçap içinde rastgele nokta, hareket engeli
## (su / bina / ağaç gövdesi / orman duvarı; Kara Bataklık'ta su yürünür -> engel sayılmaz) ise yeniden dene; hepsi engelliyse Oakley'nin
## ayağı (oyuncu orada durabildiğine göre ulaşılabilir). Konum yalnız bırakan istemcide seçilip yayınlandığı için tek denetim yeter.
const OAKLEY_FLOWER_DROP_TRIES := 8
static func oakley_flower_auto_drop_pos(origin: Vector2) -> Vector2:
	for _i in OAKLEY_FLOWER_DROP_TRIES:
		var angle: float = randf() * TAU
		var dist: float = randf_range(0.0, OAKLEY_FLOWER_DROP_RADIUS)
		var p: Vector2 = origin + Vector2(cos(angle), sin(angle)) * dist
		if not GameManager.is_position_blocked_by_walls(p):
			return p
	return origin


## Herhangi bir yetenek (skill/skill2/skill3) BAŞARIYLA aktifleştiğinde
## _activate_skill()/_activate_skill2()/_activate_skill3()'ün ÜÇÜNDEN de
## çağrılır - SADECE Talon için (bkz. GameManager.selected_char_id == 1,
## roster id - get_skill_character_id()'nin AKSİNE ULTİ'ye göre DEĞİŞMEZ)
## bir yük ekler ve "çürüme" saatini sıfırlar. Diğer karakterlerde no-op.
func _talon_add_passive_stack() -> void:
	if GameManager.selected_char_id != 1:
		return
	_talon_passive_stacks = min(TALON_PASSIVE_MAX_STACKS, _talon_passive_stacks + 1)
	_talon_passive_grace_timer = TALON_PASSIVE_GRACE_DURATION
	_talon_passive_decay_timer = 0.0
	_talon_recompute_damage_bonus()


## _process_character_passive() (skill id 38, bkz. o fonksiyon) tarafından
## her karede çağrılır - sadece yük AZALMASINI işler (yük EKLENMESİ/saldırı
## gücü güncellemesi zaten anında _talon_add_passive_stack()'te olur).
func _passive_talon(delta: float) -> void:
	if _talon_passive_stacks <= 0:
		return
	if _talon_passive_grace_timer > 0.0:
		_talon_passive_grace_timer -= delta
		return
	_talon_passive_decay_timer += delta
	if _talon_passive_decay_timer >= TALON_PASSIVE_DECAY_INTERVAL:
		_talon_passive_decay_timer = 0.0
		_talon_passive_stacks -= 1
		_talon_recompute_damage_bonus()


## talon_damage_bonus'un TEK yazma noktası - İKİ AYRI kaynaktan besleniyor
## (pasif yükleri: +, Ayna Formu'nun kopya-başı cezası: -). Biri diğerini
## DOĞRUDAN atama (=) ile EZMESİN diye (ör. bir yük dolarken Ayna Formu da
## aktifse) ikisi HER ZAMAN birlikte, sıfırdan yeniden hesaplanıyor - bkz.
## _talon_add_passive_stack/_passive_talon/_skill_talon_mirror_form/_end_
## talon_mirror_form, hepsi doğrudan atama yerine BUNU çağırıyor.
func _talon_recompute_damage_bonus() -> void:
	var mirror_penalty: float = _talon_mirror_copies.size() * TALON_MIRROR_DMG_PENALTY_PER_COPY
	talon_damage_bonus = (_talon_passive_stacks * TALON_PASSIVE_ATK_PER_STACK) - mirror_penalty


## take_damage()'taki effective_damage hesabına çarpımsal olarak eklenir.
## damage_taken_mult'un AKSİNE (genel yetenek çarpanı,
## _end_skill_effects()'te KOŞULSUZ 1.0'a sıfırlanıyor) bu değer HER ZAMAN
## canlı yük sayısından taze hesaplanır - Talon'un KENDİ yeteneklerinden
## biri bitince (_end_skill_effects/_end_skill2_effects/_end_skill3_effects)
## YANLIŞLIKLA sıfırlanma riski yok.
func _talon_passive_damage_taken_mult() -> float:
	return 1.0 - (_talon_passive_stacks * TALON_PASSIVE_DMG_REDUCTION_PER_STACK)


## Kullanıcı isteği (2026-09-22): "buffların sağladığı etkiler, etkilerin kalan süresi ve stackle alakalı
## herşey... skill barın üstünde mini bir durum etkileri satırında olacak, tıpkı loldeki gibi. Bufflar solda
## debufflar sağda görünmeli." - hud.gd'nin StatusBar'ı bunu HER KAREDE okur (bkz. hud.gd _update_status_bar).
## Her giriş: {id (satırdaki node adı, benzersiz), kind (rozetin sembolü/rengi), is_buff, stacks (0 = yok),
## remaining (-1 = süresiz/kapanana kadar aktif), duration (-1 aynı anlamda, dolum çubuğu için)}.
## Yeni bir buff/debuff eklemek istersen: durumu tutan değişken zaten player.gd'de bir yerde vardır (bkz.
## CLAUDE.md "tek yerden okunan paylaşılan formül" ruhu) - buraya SADECE OKUYAN bir satır eklenir, ikinci bir
## kaynak açılmaz. Şimdilik TÜM karakterlerde ortak olan (kalkan yavaşlaması, hız/yenilmezlik buff'ları) ve
## kullanıcının açıkça istediği Talon pasifi kapsanıyor - başka bir yeteneğin de burada görünmesini istersen
## söylemen yeterli.
func get_status_effects() -> Array:
	var out: Array = []
	## Talon pasifi: yığılı güç - "remaining" bir sonraki yükün ne zaman düşeceği (grace bitmediyse grace
	## süresi, bittiyse decay sayacının tamamlanmasına kalan süre).
	if _talon_passive_stacks > 0:
		var remain: float = _talon_passive_grace_timer if _talon_passive_grace_timer > 0.0 else (TALON_PASSIVE_DECAY_INTERVAL - _talon_passive_decay_timer)
		## Kullanıcı (2026-11-16): yetenekten gelen rozet o yeteneğin KENDİ ikonunu gösterir -> Talon pasif ikonu.
		out.append({"id": "talon_stack", "kind": "talon_stack", "icon_path": str(Characters.get_def_raw(1).get("passive_icon", "")), "is_buff": true, "stacks": _talon_passive_stacks, "remaining": remain, "duration": TALON_PASSIVE_DECAY_INTERVAL})
	## Genel hız artışı (bkz. _temp_speed_boost_timer/apply_temp_speed_boost) - hangi karakter/kaynaktan
	## geldiği önemli değil, HER ZAMAN aynı rozet.
	if _temp_speed_boost_timer > 0.0:
		out.append({"id": "speed_boost", "kind": "speed", "is_buff": true, "stacks": 0, "remaining": _temp_speed_boost_timer, "duration": maxf(_temp_speed_boost_initial_duration, 0.01)})
	## Ruhani Yetenek "Kalkan" (F) - geçici yenilmezlik (bkz. _spirit_invuln_timer/_spirit_can).
	if _spirit_invuln_timer > 0.0:
		out.append({"id": "invuln", "kind": "invuln", "is_buff": true, "stacks": 0, "remaining": _spirit_invuln_timer, "duration": SpiritualSkillsScript.CAN_INVULN_TIME})
	## Evcil Minik Cadı büyüsü / Hayalet örtüsü (madde 509) - simgeler tools/gen_slime_pet.py / gen_hayalet_pet.py.
	if _slime_buff_timer > 0.0:
		out.append({"id": "slime_buyu", "kind": "slime_buyu", "icon_path": "res://assets/ui/status/slime_buyu.png", "is_buff": true, "stacks": 0,
			"remaining": _slime_buff_timer, "duration": PetCatalog.SLIME_BUFF_TIME})
	if _ghost_cover_timer > 0.0:
		out.append({"id": "hayalet_ortu", "kind": "hayalet_ortu", "icon_path": "res://assets/ui/status/hayalet_ortu.png", "is_buff": true, "stacks": 0,
			"remaining": _ghost_cover_timer, "duration": PetCatalog.HAYALET_COVER_TIME})
	## Vampir Çocuk'un yarasa formu (R, toggle - sabit bir süresi yok, kendi kapatana/canı bitene kadar sürer).
	if _vampir_bat_form_active:
		## Kullanıcı (2026-11-16): yetenekten gelen rozet o yeteneğin KENDİ ikonunu gösterir -> Nox (roster 13) E "Yarasa Formu" ikonu.
		out.append({"id": "bat_form", "kind": "bat", "icon_path": str(Characters.get_def_raw(13).get("skill2_icon", "")), "is_buff": true, "stacks": 0, "remaining": -1.0, "duration": -1.0})
	## Shaman Elemental Golem formu (R): %40 hasar azaltma + kalkansız yetenekler - kalan form süresiyle.
	if _shaman_golem_active:
		out.append({"id": "golem_form", "kind": "golem", "icon_path": str(Characters.get_def(ShamanGolemMath.CHAR_ID).get("skill3_icon", "")),
			"is_buff": true, "stacks": 0, "remaining": skill3_timer if skill3_state == "active" else -1.0, "duration": ShamanGolemMath.DURATION})
	## EVRENSEL debuff: herhangi bir TEMEL/ULTİ kullanımından sonra kalkan yenilenmesi kısa süreliğine %50
	## yavaşlar (bkz. item_shield_ability_slow_timer/_process_item_shield) - hangi karakter olursa olsun aynı.
	if _enemy_burn_timer > 0.0:
		out.append({"id": "enemy_burn", "kind": "burn", "is_buff": false, "stacks": 0, "remaining": _enemy_burn_timer, "duration": ENEMY_BURN_DURATION})
	if _enemy_bleed_timer > 0.0:
		out.append({"id": "enemy_bleed", "kind": "bleed", "is_buff": false, "stacks": 0, "remaining": _enemy_bleed_timer, "duration": ENEMY_BLEED_DURATION})
	if _enemy_poison_timer > 0.0: ## madde 682
		out.append({"id": "enemy_poison", "kind": "poison", "is_buff": false, "stacks": 0, "remaining": _enemy_poison_timer, "duration": ENEMY_POISON_DURATION})
	if _petrify_left > 0.0:
		out.append({"id": "petrify", "kind": "petrify", "is_buff": false, "stacks": 0, "remaining": _petrify_left, "duration": MEDUSA_PETRIFY_TIME})
	if _stone_slow_left > 0.0:
		out.append({"id": "stone_slow", "kind": "stone_slow", "is_buff": false, "stacks": 0, "remaining": _stone_slow_left, "duration": MEDUSA_SLOW_TIME})
	if item_shield_ability_slow_timer > 0.0:
		out.append({"id": "shield_slow", "kind": "shield_slow", "is_buff": false, "stacks": 0, "remaining": item_shield_ability_slow_timer, "duration": ABILITY_SLOW_DURATION})
	## Ruhani Yetenek "Savaş Şevki" - biriken yığın (kullanıcı isteği: "Biriken saldırı güçleri skillbarın
	## üstündeki buff göstergelerinde gösterilmeli, ikon olarak bu yeteneğin ikonu görünmeli") - "icon_path"
	## ile status_effect_badge.gd bu yeteneğin GERÇEK ikonunu kullanır (bkz. orada, kendi 5 harfli setinin
	## dışında bir istisna).
	if get_spirit_id() == SpiritualSkillsScript.SAVAS_SEVKI and _savas_sevki_stacks > 0:
		out.append({"id": "savas_sevki", "kind": "savas_sevki", "icon_path": str(SpiritualSkillsScript.get_def(SpiritualSkillsScript.SAVAS_SEVKI).get("icon", "")), "is_buff": true, "stacks": _savas_sevki_stacks, "remaining": -1.0, "duration": -1.0})
	## Ruhani Yetenek "Kalkan Bağı" - bağ kurulu olduğu sürece görünür (bkz. _kalkan_bagi_active).
	if _kalkan_bagi_active:
		out.append({"id": "kalkan_bagi", "kind": "kalkan_bagi", "icon_path": str(SpiritualSkillsScript.get_def(SpiritualSkillsScript.KALKAN_BAGI).get("icon", "")), "is_buff": true, "stacks": 0, "remaining": -1.0, "duration": -1.0})
	## Güvenli alan (satıcı koruması / demirci, madde 325/327): zaman donuk - yenilenme, bekleme, pasif ve evcil durur. Kullanıcı: "bu simge buff-nerf
	## kısmında da görünmeli, ne işe yaradığını fareyi götürerek anlasınlar" (bar üstü kum saati: overhead_bar.gd set_time_frozen).
	if is_safe_zone_frozen():
		out.append({"id": "time_frozen", "kind": "time_frozen", "is_buff": false, "stacks": 0, "remaining": -1.0, "duration": -1.0})
	## Ayaz Dağı üşüme / donma (madde 709): rozetin altında donmaya kalan sn; donarken süresiz.
	var cold_entry: Dictionary = KisSogukScript.status_entry(kis_cold)
	if not cold_entry.is_empty():
		out.append(cold_entry)
	## Altın Kumlar kum fırtınası (madde 718): fırtına sürdükçe süresiz rozet.
	var sand_entry: Dictionary = KumFirtinasiScript.status_entry(kum_firtinasi)
	if not sand_entry.is_empty():
		out.append(sand_entry)
	## Kara Bataklık batma (bataklik_tehlike.gd): gömülüyken / çekilirken süresiz rozet.
	var sink_entry: Dictionary = BataklikTehlike.status_entry(_sink_still, _sink_pull)
	if not sink_entry.is_empty():
		out.append(sink_entry)
	## Madde 725 (kullanıcı 2026-11-16: "Cozy_Status_Icons'tan oyundaki buff-debuff etkileri için yeni ikonlar al... çalıda saklanınca da"): rozeti hiç
	## olmayan etkiler. İkonlar Cozy paketinden (assets/ui/status/<kind>.png); açıklamalar status_effect_badge.gd INFO.
	## Sersemleme / yavaşlama: Taşlaşma ve Taş Ağırlığı bunları da çağırır ama kendi rozetini gösterir -> o sürede tekrar gösterilmez.
	if _stun_left > 0.0 and _petrify_left <= 0.0:
		out.append({"id": "stun", "kind": "stun", "is_buff": false, "stacks": 0, "remaining": _stun_left, "duration": _stun_left})
	if _pvp_slow_left > 0.0 and _stone_slow_left <= 0.0:
		out.append({"id": "slow", "kind": "slow", "is_buff": false, "stacks": 0, "remaining": _pvp_slow_left, "duration": _pvp_slow_left})
	if wade_slow_active:
		out.append({"id": "wade", "kind": "wade", "is_buff": false, "stacks": 0, "remaining": -1.0, "duration": -1.0})
	## Saklanma çalılığı (madde 283): kimse görmüyorsa buff, bir yaratık gördüyse debuff satırında.
	if brush_state == HideBrushScript.STATE_HIDDEN:
		out.append({"id": "brush_hidden", "kind": "brush_hidden", "is_buff": true, "stacks": 0, "remaining": -1.0, "duration": -1.0})
	elif brush_state == HideBrushScript.STATE_SPOTTED:
		out.append({"id": "brush_spotted", "kind": "brush_spotted", "is_buff": false, "stacks": 0, "remaining": -1.0, "duration": -1.0})
	## Eşya etkileri (sayılar ITEM_* sabitleri; değişirse INFO metinleri + 9 dil .po).
	if item_vitamin_regen_timer > 0.0 and item_vitamin_regen_bonus > 0.0:
		out.append({"id": "item_regen", "kind": "item_regen", "is_buff": true, "stacks": 0, "remaining": item_vitamin_regen_timer, "duration": ITEM_VITAMIN_WINDOW})
	if _item_gunes_heal_left > 0.0 and _item_gunes_heal_rate > 0.0:
		out.append({"id": "gunes", "kind": "gunes", "is_buff": true, "stacks": 0, "remaining": _item_gunes_heal_left / _item_gunes_heal_rate, "duration": ITEM_GUNES_HEAL_TIME})
	if _item_invuln_timer > 0.0:
		out.append({"id": "item_invuln", "kind": "item_invuln", "is_buff": true, "stacks": 0, "remaining": _item_invuln_timer, "duration": ITEM_ZAMAN_INVULN})
	if _light_guard_timer > 0.0:
		out.append({"id": "light_guard", "kind": "light_guard", "is_buff": true, "stacks": 0, "remaining": _light_guard_timer, "duration": ITEM_LIGHT_GUARD_TIME})
	if _item_urkek_timer > 0.0:
		out.append({"id": "urkek", "kind": "urkek", "is_buff": true, "stacks": 0, "remaining": _item_urkek_timer, "duration": ITEM_URKEK_TIME})
	if _item_kemik_charges > 0 and has_item("kemik_kolye"):
		out.append({"id": "kemik", "kind": "kemik", "is_buff": true, "stacks": _item_kemik_charges, "remaining": -1.0, "duration": -1.0})
	return out


## ---------- Korsan (roster 9, "skill": 18/"skill2": 17) ----------
## TEMEL (Saatli Bomba, E): şarj/yük tabanlı bir yetenek - standart
## skill2_state/bekleme makinesini KULLANMAZ (bkz. _physics_process'teki
## özel input dalı, get_skill2_id() == 17 kontrolü). ULTİ (Patlat, R) ise
## bırakılmış TÜM bombaları anında patlatır ve standart skill_state/bekleme
## makinesini (20sn, bkz. SKILL_TIMING[18]) kullanır. Pasif (öldürmede altın
## şansı) on_enemy_killed() üzerinden tetiklenir (bkz. enemy.gd die()).
## #39 DÜZELTME (kullanıcı bildirimi: "Korsan bomba/ulti düzenlemeleri"):
## bomba şarjı/hasarı genel olarak zayıf kalıyordu - şarj sayısı, yenilenme
## hızı ve hasar belirgin şekilde artırıldı (eski değerler: 2 şarj, 20sn
## yenilenme, 20 sabit + güç*1.5 hasar).
const KorsanBombScene := preload("res://scenes/korsan_bomb.tscn")
const KORSAN_MAX_BOMB_CHARGES := 3
## Kullanıcı isteği: "Korsanın bombasının... bekleme süresini 4 saniye
## kısalt" - eskiden 14.0.
const KORSAN_BOMB_RECHARGE_TIME := 7.0 ## kullanıcı isteği 2026-11-14: "daha sık bomba koyabilsin" (14 -> 10 -> 7)
const KORSAN_BOMB_DAMAGE_FLAT := 32.0
## Kullanıcı isteği: "Korsanın bombasının saldırı gücü oranını %100'e
## sabitle" - eskiden 2.2 (saldırı gücünün %220'si) idi, artık saldırı
## gücünün TAM %100'ü (damage_bonus ile birebir aynı miktar) bombanın
## hasarına ekleniyor.
const KORSAN_BOMB_DAMAGE_POWER_RATIO := 1.0
## (Eski pasif "öldürmede %10+ şansla 1 altın" 2026-09-26'da Papağan'a dönüştü - bkz. scripts/korsan_parrot.gd.)
var korsan_bomb_charges: int = KORSAN_MAX_BOMB_CHARGES
var _korsan_bomb_recharge_timer: float = 0.0
## Bırakılmış, henüz patlatılmamış GERÇEK bomba referansları (bkz.
## korsan_bomb.gd dosya başı notu - kozmetik uzak-oyuncu kopyaları bu
## diziye asla girmez).
var _korsan_bombs: Array = []
## Patlat (R) sadece Korsan'ın KENDİ görüş alanındaki bombaları patlatır (kullanıcı isteği 2026-10-12): menzil göstergesi
## (kesik çizgili elips, korsan_detonate_range.gd) yerde bomba varken görünür; menzil dışı bombalar sönük çizilir.
const KorsanDetonateRangeScript: GDScript = preload("res://scripts/korsan_detonate_range.gd")
const KORSAN_BOMB_OUT_OF_RANGE_ALPHA := 0.5
const KORSAN_RANGE_CHECK_INTERVAL := 0.1
var _korsan_range_fx: Node2D = null
var _korsan_range_timer: float = 0.0

## ---------- Necromancer (roster 11) - KİT YENİLENDİ 2026-11-16 (kullanıcı onayı) ----------
## Q = Kemik Savaşçısı (19, yakın dövüş), E = Kemik Okçusu (20, menzilli), R = Ölüler Ordusu (44, iskelet askerler + R2 Kemik Büyücüleri
## + final Kemik Komutanı; 2026-11-16 Q/E finallerinin yaratıkları R'ye taşındı).
## Birlik mantığı scripts/necro_unit.gd (tür sahneden: scenes/necro_warrior|archer|soldier|army_mage|commander.tscn), sayılar TEK tabloda
## scripts/necro_army_math.gd (oyuncuya görünen metinler characters.gd DEFS[11] / skill_evolutions.gd DEFS[11] onunla aynı kalmalı).
## Q kendi bekleme sayacıyla çalışır (standart skill_state'i bypass eder; HUD süpürmesi get_skill_progress'te), E/R standart makine.
## Pasif aynı: yakında ölen her düşman 1 ruh (boss 5). Eski kit (İskelet Çağır / Golem / Lanetli Kafatası) ve evrimleri kaldırıldı.
const NecroArmyMath := preload("res://scripts/necro_army_math.gd")
const NecroFxScript := preload("res://scripts/necro_fx.gd")
const NecroWarriorScene := preload("res://scenes/necro_warrior.tscn")
const NecroArcherScene := preload("res://scenes/necro_archer.tscn")
const NecroSoldierScene := preload("res://scenes/necro_soldier.tscn")
const NecroCommanderScene := preload("res://scenes/necro_commander.tscn")
const NecroArmyMageScene := preload("res://scenes/necro_army_mage.tscn")
const NECRO_SOUL_PER_KILL := 1
const NECRO_SOUL_PER_BOSS_KILL := 5
## Necromancer'ın pasif-biriktirdiği ruh sayısı - HUD'da pasif ikonunun üstünde gösterilir (bkz. characters.gd DEFS[11] passive metni).
var necro_souls: int = 0
## Hayatta olan Q savaşçıları + E okçuları (türü birliğin `kind`'ı). Ordu askerleri _necro_army'de, sınıra sayılmaz.
var _necro_active_pets: Array = []
var _necro_army: Array = []
var _necro_commander: Node2D = null
var _necro_army_timer: float = 0.0
## Öldürülen R ordusu askerlerinin kayıtları (R2 Kemik Büyücüleri diriltmesi): {"pos", "key", "t"}; en çok NECRO_FALLEN_MAX, TTL'den
## eskiler düşer, ordu dağılınca silinir.
var _necro_fallen: Array = []
const NECRO_FALLEN_MAX := 8
const NECRO_FALLEN_TTL := 20.0
## Q (savaşçı) bekleme sayacı - standart skill_state'i kullanmaz (Korsan bomba şarjı deseni).
var _necro_skeleton_cooldown_timer: float = 0.0


## Matthew: owns a following/attacking pet at all times, auto-respawning
## MATTHEW_RESPAWN_DELAY seconds after it dies (whether killed in combat or
## sacrificed for his active - see _skill_shield_dome()).
## 2026-10-12 REWORK (madde 98, kullanıcı: "Artık köpek yok ama dosyalarını silme onu ilerde kullanacağız"): pasif artık
## "Yıldırım Hızı" (_process_matthew_lightning). Köpeğin doğurma/ölüm kodu (_spawn_matthew_pet / _on_matthew_pet_died, player_pet.gd,
## assets/pets/dog) yerinde duruyor ama hiçbir yerden ÇAĞRILMIYOR.
func _passive_matthew(delta: float) -> void:
	_process_matthew_lightning(delta)


func _spawn_matthew_pet() -> void:
	var pet = PetScene.instantiate()
	get_tree().current_scene.add_child(pet)
	pet.global_position = global_position
	pet.add_to_group("player_ally")
	if pet.has_method("setup_from_player"):
		pet.setup_from_player(self)
	pet.connect("died", Callable(self, "_on_matthew_pet_died"))
	_matthew_pet = pet
	_matthew_pet_alive = true
	_spawn_burst(Color(0.4, 0.7, 1.0))
	## DÜZELTME (Matthew'in tilkisi multiplayer'da diğer oyunculara HİÇ
	## görünmüyordu): burası eskiden broadcast_player_vfx.rpc(...,
	## "pet_spawn", ...) çağırıyordu, ama o RPC'nin match bloğunda ARTIK
	## (Necromancer için eklenen ayrı instance_id'li broadcast_pet_spawn/
	## broadcast_pet_despawn sistemine geçilirken) "pet_spawn" diye bir dal
	## kalmamış - yani bu çağrı sessizce hiçbir şey yapmıyordu, tilki diğer
	## istemcilerde asla doğmuyordu. Artık Necromancer'ın yaratıklarıyla AYNI,
	## GERÇEKTEN dinlenen mekanizmayı kullanıyor.
	if NetworkManager.is_multiplayer_active:
		_matthew_pet_instance_id = str(pet.get_instance_id())
		if "network_instance_id" in pet:
			pet.network_instance_id = _matthew_pet_instance_id
		NetworkManager.broadcast_pet_spawn.rpc(multiplayer.get_unique_id(), "res://scenes/player_pet.tscn", _matthew_pet_instance_id)


func _on_matthew_pet_died() -> void:
	_matthew_pet_alive = false
	_matthew_respawn_timer = MATTHEW_RESPAWN_DELAY
	if NetworkManager.is_multiplayer_active and not _matthew_pet_instance_id.is_empty():
		NetworkManager.broadcast_pet_despawn.rpc(multiplayer.get_unique_id(), _matthew_pet_instance_id)
	_matthew_pet_instance_id = ""


## enemy.gd die() içinden ÇAĞRILIR - bir düşman öldüğünde, öldüren oyuncuya
## bildirim (bkz. on_damage_dealt ile AYNI desen, sadece "hasar" yerine
## "öldürme" olayı için). Pasifi olmayan karakterlerde no-op.
func on_enemy_killed(enemy: Node) -> void:
	GameManager.run_kills += 1 ## koşu sonu "Öldürme" istatistiği + rekor/başarım (bkz. GameManager.run_kills)
	_meta_tree_on_kill() ## Ruh Ağacı: Savaş Kalkanı / Kızgınlık (madde 888)
	var is_boss_kill: bool = is_instance_valid(enemy) and enemy.get("is_boss") == true
	_notify_enchants_kill(is_boss_kill, enemy.global_position if is_instance_valid(enemy) else global_position)
	_apply_kill_heal_item()
	_item_on_kill()
	_savas_sevki_on_kill(is_boss_kill)
	_korsan_gold_on_kill()
	## DÜZELTME (kullanıcı bildirimi: "Necromancer ölen düşmanlardan ruh
	## toplayamıyor") - kök neden: burada Necromancer id 20'ye (Golem Çağır'ın
	## SKILL id'si) göre dallanıyordu - bu SADECE Golem Q/skill slotundayken
	## doğruydu. "Necromancer in R sini golem çıkarma ile değiştir"
	## isteğiyle Golem R'ye taşınınca (artık Q'da İskelet, id 19) bu case bir
	## daha HİÇ eşleşmedi, ruh kazanımı tamamen durdu. get_skill_character_id()
	## (GameManager.selected_character, Q slotunun id'si) yerine roster
	## id'sine (GameManager.selected_char_id == 11) bakılıyor artık - hangi
	## yetenek hangi tuşta olursa olsun Necromancer'ın ruh kazanımı bundan
	## hiç etkilenmesin diye (bkz. Talon pasifinde daha önce yaşanmış AYNI
	## hata sınıfı).
	if GameManager.selected_char_id == 11:
		_necro_on_kill(is_boss_kill)
	_shaman_golem_on_kill()


## DÜZELTME (KRİTİK - multiplayer öldürme pasifleri): enemy.gd die() SADECE
## host'ta çalışır, bu yüzden asıl öldüren bir İSTEMCİYSE (host değilse) bu
## fonksiyon o istemcinin KENDİ Player node'unda, host'tan gelen
## notify_kill_passive RPC'si (bkz. network_manager.gd) üzerinden çağrılır.
## Gerçek Enemy node'una network_manager.gd üzerinden erişilemediği için
## (farklı peer, farklı sahne ağacı bağlamı) sadece is_boss_kill bilgisi
## taşınır - _korsan_on_kill/_necro_on_kill zaten enemy referansından başka
## bir şey kullanmıyordu. Büyücü Kız'ın pasifi ise ölüm KONUMUNA ihtiyaç
## duyduğu için (bkz. _buyucu_on_kill) bu RPC'ye ayrıca death_pos eklendi
## (bkz. network_manager.gd notify_kill_passive/enemy.gd die()).
func on_enemy_killed_remote(is_boss_kill: bool, death_pos: Vector2 = Vector2.ZERO) -> void:
	GameManager.run_kills += 1 ## bkz. on_enemy_killed - host'un öldürdüğü ama bu oyuncuya atfedilen öldürmeler
	_meta_tree_on_kill() ## Ruh Ağacı (madde 888)
	_notify_enchants_kill(is_boss_kill, death_pos)
	_apply_kill_heal_item()
	_item_on_kill()
	_savas_sevki_on_kill(is_boss_kill)
	_korsan_gold_on_kill()
	## bkz. on_enemy_killed() üstündeki AYNI düzeltme notu - roster id'sine
	## göre, artık hangi yetenek Q/E/R'de olursa olsun doğru çalışır.
	if GameManager.selected_char_id == 11:
		_necro_on_kill(is_boss_kill)
	_shaman_golem_on_kill()


## Vampir Dişi pasifi: karakterden bağımsız, item_kill_heal_amount > 0 ise
## (eşya sahipse) her öldürmede can yeniler. on_enemy_killed/_remote'un HER
## İKİ yolundan da (host'ta bizzat öldürme VE multiplayer'da RPC üzerinden
## bildirilen öldürme) çağrılır ki host olmayan bir oyuncu da pasifini alsın.
func _apply_kill_heal_item() -> void:
	if item_kill_heal_amount > 0.0:
		heal(item_kill_heal_amount)


## Korsan pasifi "Altın Avcısı" (kullanıcı isteği 2026-10-12): her öldürmede 1 altın + cüzdandaki her mevcut 30 altın için +1 saldırı gücü
## (GÜNCEL altından hesaplanır - altın harcanınca/düşünce saldırı gücü de geri düşer, kalıcı değil). on_enemy_killed/_remote'un HER İKİ
## yolundan çağrılır (host olmayan oyuncu da pasifini alsın). Eski Papağan pasifi bırakıldı, kodu duruyor (bkz. korsan_parrot.gd AUTO_ATTACH_TO_KORSAN).
const KORSAN_GOLD_PER_KILL := 1
const KORSAN_GOLD_PER_AP := 30 ## 2026-10-12: 10 -> 30 (kullanıcı: çok fazla oldu)
var _korsan_gold_ap_applied: float = 0.0

func _korsan_gold_on_kill() -> void:
	if GameManager.selected_char_id != KORSAN_CHAR_ID or is_safe_zone_frozen(): ## güvenli alanda pasifler çalışmaz (madde 327)
		return
	GameManager.gold += KORSAN_GOLD_PER_KILL
	BalanceLogScript.on_util("s:korsan_pasif", "gold", float(KORSAN_GOLD_PER_KILL)) ## Shift ipucu "BU OYUNDA"


## Saldırı gücü payı damage_bonus'un İÇİNE yazılır ve her karede yeniden hesaplanır (damage_bonus'u okuyan HER yer - silahlar,
## yetenekler, bombalar, ağ senkronu - etkin değeri görsün; bkz. _refresh_item_ap_percent ile AYNI desen: fark yazılır, taban korunur).
static func korsan_gold_ap(gold: int) -> float:
	return floorf(float(maxi(gold, 0)) / float(KORSAN_GOLD_PER_AP))


func _refresh_korsan_gold_ap() -> void:
	var want: float = korsan_gold_ap(GameManager.gold) if GameManager.selected_char_id == KORSAN_CHAR_ID else 0.0
	if is_equal_approx(want, _korsan_gold_ap_applied):
		return
	damage_bonus += want - _korsan_gold_ap_applied
	_korsan_gold_ap_applied = want
	_apply_weapon_bonuses()


## Ruhani Yetenek "Savaş Şevki" (pasif) - karakterden bağımsız, _apply_kill_heal_item() ile AYNI desen:
## on_enemy_killed/_remote'un HER İKİ yolundan da çağrılır ki host olmayan bir oyuncu da pasifini alsın.
## Kullanıcı isteği: "Her düşman katlettiğinde 1 savaş şevki kazanır (bosslar 25), 50 savaş şevki olduğunda
## kalıcı olarak 1 saldırı gücü kazanır (Karakterin üstünde +1 saldırı gücü diye yazmalı)."
var _savas_sevki_stacks: int = 0
var _savas_sevki_conversions: int = 0 ## kaç kez +1 saldırı gücüne dönüştü: bir sonraki eşik savas_sevki_threshold(bu) (2026-11-14 denge turu)

func _savas_sevki_on_kill(is_boss_kill: bool) -> void:
	_savas_sevki_add(SpiritualSkillsScript.SAVAS_SEVKI_BOSS_KILL_STACK if is_boss_kill else SpiritualSkillsScript.SAVAS_SEVKI_KILL_STACK)


func _savas_sevki_add(stacks: int) -> void:
	if get_spirit_id() != SpiritualSkillsScript.SAVAS_SEVKI or is_safe_zone_frozen(): ## güvenli alanda pasifler çalışmaz (madde 327)
		return
	_savas_sevki_stacks += stacks
	while _savas_sevki_stacks >= SpiritualSkillsScript.savas_sevki_threshold(_savas_sevki_conversions):
		_savas_sevki_stacks -= SpiritualSkillsScript.savas_sevki_threshold(_savas_sevki_conversions)
		_savas_sevki_conversions += 1
		damage_bonus += SpiritualSkillsScript.SAVAS_SEVKI_AP_PER_THRESHOLD
		BalanceLogScript.on_util("s:ruhani_savas_sevki", "ap", SpiritualSkillsScript.SAVAS_SEVKI_AP_PER_THRESHOLD) ## Shift ipucu "BU OYUNDA" (madde 531)
		_apply_weapon_bonuses()
		_spawn_floating_text(Loc.t("+%d saldırı gücü") % int(SpiritualSkillsScript.SAVAS_SEVKI_AP_PER_THRESHOLD), Color(1.0, 0.55, 0.2))


## Ruhani Yetenek "Savaş Şevki"nin infaz kısmı - enemy.gd _apply_damage() bu oyuncu bir düşmana isabet
## ettirdiğinde (last_attacker_peer_id eşleşince) çağırır. Kendi seçimimize (GameManager üzerinden) doğrudan
## bakıyoruz - bu fonksiyon SADECE "ben gerçekten bu vuruşu yapan mıyım" onaylandıktan SONRA çağrılır
## (bkz. enemy.gd _attacker_has_savas_sevki), yani her zaman DOĞRU oyuncunun seçimini okur.
func has_savas_sevki() -> bool:
	return get_spirit_id() == SpiritualSkillsScript.SAVAS_SEVKI


## ---------- EVCİL HAYVAN (kullanıcı isteği 2026-10-12: "petler karakter seçim ekranında silah seçer gibi seçilecek") ----------
## Seçim GameManager.selected_pet (menu_pet_picker.gd / pet_catalog.gd); hangi karakterle oynanırsa oynansın aynı. Boş = menüden geçilmedi
## (editörden doğrudan sahne, testler) -> hayvan yok (ruhani yetenekle aynı kural).
##  - köpek: eski Matthew köpeği (player_pet.gd, _spawn_matthew_pet) - yaratıklara saldırır, statları sahibinden (FOX_STAT_RATIO). Ölümsüz;
##    yine de yok olursa MATTHEW_RESPAWN_DELAY sonra yeniden doğar (_process_pet).
##  - papağan: eski Korsan papağanı (korsan_parrot.gd) - altın toplar/getirir, getiriş başına +1 altın; ayrıca PetCatalog.LUCK_BONUS şans.
##    Diğer oyuncuların ekranındaki kukla ilk olayında kurulur (remote_player.gd korsan_parrot_event).
##  - kelebek: Kelebek Ruhu (kelebek_ruhu.gd) - pet_attack_speed saldırı hızı + silahların vurduğu düşmana lazer atışı
##    (_kelebek_on_weapon_hit, evo_weapon_hit kancasından). Kuklası ilk olayında kurulur (remote_player.gd kelebek_ruhu_event).
##  - peri: Peri (peri_pet.gd) - can eksikken 6 sn'de bir heal() ile can basar; bütün mantık hayvanın kendi betiğinde.
##  - kirpi: Kirpi (kirpi_pet.gd) - hasar kuralları _kirpi_on_hit'te (take_damage kancası), betik sadece görsel (diken açık = sahibin görüşünde yaratık var).
const PetCatalog := preload("res://scripts/pet_catalog.gd")
var _pet_kind: String = ""

func _setup_pet() -> void:
	var kind: String = str(GameManager.selected_pet)
	if _pet_kind != "" or not PetCatalog.is_valid(kind):
		return
	_pet_kind = kind
	if kind == "papagan":
		luck += PetCatalog.LUCK_BONUS
		if anim and not has_node("KorsanParrot"):
			var parrot: Node2D = KorsanParrotScript.new()
			add_child(parrot)
			parrot.setup(self, anim, false)
	elif kind == "kelebek":
		pet_attack_speed = PetCatalog.KELEBEK_ATTACK_SPEED
		if anim and not has_node("KelebekRuhu"):
			var kelebek: Node2D = KelebekRuhuScript.new()
			add_child(kelebek)
			kelebek.setup(self, anim, false)
	elif kind == "peri":
		if anim and not has_node("Peri"):
			var peri: Node2D = PeriPetScript.new()
			add_child(peri)
			peri.setup(self, anim, false)
	elif kind == "kirpi":
		if anim and not has_node("Kirpi"):
			var kirpi: Node2D = KirpiPetScript.new()
			add_child(kirpi)
			kirpi.setup(self, anim, false)
	elif kind == "slime":
		if anim and not has_node("Slime"):
			var slime: Node2D = SlimePetScript.new()
			add_child(slime)
			slime.setup(self, anim, false)
	elif kind == "hayalet":
		dodge_chance = clampf(dodge_chance + PetCatalog.HAYALET_DODGE, 0.0, 1.0) ## stat sıvışma: dodge_cap sınırı kullanımda
		if anim and not has_node("Hayalet"):
			var ghost: Node2D = HayaletPetScript.new()
			add_child(ghost)
			ghost.setup(self, anim, false)


## Bekleme azaltma değişince (kart) çalışmakta olan yük dolum sayaçlarını yeni orana göre orantılı kısaltır (Q/E beklemesindeki "kalan süre orantılı" ile aynı).
func _rescale_charge_timers(cdr_before: float) -> void:
	var f: float = (1.0 - get_cooldown_reduction()) / maxf(0.01, 1.0 - cdr_before)
	if is_equal_approx(f, 1.0):
		return
	_korsan_bomb_recharge_timer *= f
	_assasin_dash2_recharge_timer *= f
	_shaman_q_recharge_timer *= f
	_shaman_q_recharge_total *= f
	_cadi_r_recharge_timer *= f
	_cadi_r_recharge_total *= f


## ---------- Minik Cadı (iyi slime) + Hayalet (madde 509) ----------
## Minik Cadı: kalıcı pet_ap_percent (+%5, _refresh_item_ap_percent havuzu). Sahip ULTİSİNİ kullanınca (_pet_on_ult_used, R'nin dört yolu)
## slime_pet.gd büyü yapar ve büyü çıkınca apply_slime_buff: SLIME_BUFF_TIME sn azami can (+ mevcut can aynı miktar), saldırı gücü (= hasar,
## pet_ap_percent'e eklenir), karakter boyu (_pet_size_mult: anim.scale yazan HER yer çarpar - form ölçeklerinin "taban kaydet/geri yükle"
## deseni bozulmasın diye char_base_anim_scale'e GİRMEZ; ağda extra "psz") ve silah menzili (weapon.gd set_pet_range_mult) +%15; menzil
## sahibin ekranında ince çizgi (slime_range_ring.gd). Süre aktif süre gibi akar (güvenli alanda donmaz; ruh hâlinde düğüm zaten durur).
## Hayalet: kalıcı +%5 stat sıvışma (_setup_pet). Can %25 altına düşünce hayalet_pet.gd start_ghost_cover: süre boyunca is_invisible_now
## (yaratık hedeflemesi + C++ köprüsü; ağda extra "is_invisible"), take_damage girmez, yaratıkların içinden geçer (is_ghost_now).
var pet_ap_percent: float = 0.0
## Minik Cadı (2026-11-15, kullanıcı): kalıcı saldırı gücü yerine ULTİ bekleme süresi -%SLIME_ULT_CDR. Ayrı çarpan: cooldown_reduction
## sınırına (COOLDOWN_REDUCTION_CAP) dahil DEĞİL, onunla çarpılır. Yalnız ulti (R) bekleme/yük dolumu.
func get_pet_ult_cd_mult() -> float:
	return 1.0 - PetCatalog.SLIME_ULT_CDR if _pet_kind == "slime" else 1.0
var _slime_buff_timer: float = 0.0
var _slime_hp_add: float = 0.0
var _pet_size_mult: float = 1.0
var _pet_range_mult: float = 1.0
var _slime_range_ring: Node2D = null
var _ghost_cover_timer: float = 0.0


## R kullanıldı (standart makine + Büyücü R çeşitlemesi + Vampir yarasa açılışı + Cadı iksir atışı): Minik Cadı büyüsünü tetikler.
func _pet_on_ult_used() -> void:
	if _pet_kind != "slime":
		return
	var slime: Node = get_node_or_null("Slime")
	if slime and slime.has_method("on_owner_ult"):
		slime.on_owner_ult()


func slime_buff_active() -> bool:
	return _slime_buff_timer > 0.0


## slime_pet.gd _release (büyü sahibine ulaştı). Açıkken tekrar gelirse yalnız süre tazelenir (statlar iki kez binmez).
func apply_slime_buff() -> void:
	BalanceLogScript.on_util("s:evcil_slime", "uses") ## evcil yuvası ipucu "BU OYUNDA": büyü sayısı (madde 531)
	var p: float = PetCatalog.SLIME_BUFF_PERCENT
	if _slime_buff_timer <= 0.0:
		_slime_hp_add = max_health * p
		max_health += _slime_hp_add
		health = minf(max_health, health + _slime_hp_add)
		health_changed.emit(health, max_health)
		pet_ap_percent = p
		_set_pet_range_mult(1.0 + p)
		_set_pet_size_mult(1.0 + p)
		if _slime_range_ring == null or not is_instance_valid(_slime_range_ring) or _slime_range_ring.is_ending():
			_slime_range_ring = SlimeRangeRingScript.new()
			_slime_range_ring.setup(self)
			add_child(_slime_range_ring)
	_slime_buff_timer = PetCatalog.SLIME_BUFF_TIME


func _end_slime_buff() -> void:
	_slime_buff_timer = 0.0
	if _slime_hp_add > 0.0:
		max_health = maxf(1.0, max_health - _slime_hp_add)
		health = minf(health, max_health)
		_slime_hp_add = 0.0
		health_changed.emit(health, max_health)
	pet_ap_percent = 0.0
	_set_pet_range_mult(1.0)
	_set_pet_size_mult(1.0)
	if _slime_range_ring != null and is_instance_valid(_slime_range_ring):
		_slime_range_ring.finish()
	_slime_range_ring = null


func _set_pet_range_mult(m: float) -> void:
	_pet_range_mult = m
	for w in owned_weapon_nodes:
		if is_instance_valid(w) and w.has_method("set_pet_range_mult"):
			w.set_pet_range_mult(m)


## Boy çarpanı: o anki anim.scale oranla değişir (form/yarasa ölçeği ne olursa olsun); sonraki anim.scale yazımları zaten çarpar.
func _set_pet_size_mult(m: float) -> void:
	if is_equal_approx(m, _pet_size_mult):
		return
	if anim and is_instance_valid(anim):
		anim.scale = anim.scale * (m / _pet_size_mult)
	_pet_size_mult = m


func get_pet_size_mult() -> float:
	return _pet_size_mult


func ghost_cover_active() -> bool:
	return _ghost_cover_timer > 0.0


## hayalet_pet.gd check_low_health: sahibini kaplar (görünmez + dokunulmaz).
func start_ghost_cover(duration: float) -> void:
	if _ghost_cover_timer <= 0.0:
		BalanceLogScript.on_util("s:evcil_hayalet", "uses") ## evcil yuvası ipucu "BU OYUNDA": örtü sayısı (madde 531)
	_ghost_cover_timer = maxf(_ghost_cover_timer, duration)


## Aktif süreler (_process_pet her karede).
func _process_pet_buffs(delta: float) -> void:
	if _slime_buff_timer > 0.0:
		_slime_buff_timer -= delta
		if _slime_buff_timer <= 0.0:
			_end_slime_buff()
	if _ghost_cover_timer > 0.0:
		_ghost_cover_timer = maxf(0.0, _ghost_cover_timer - delta)


## Kirpi (evcil hayvan, kullanıcı 2026-10-13): take_damage'den (sıvışma/efsun engellemesinden SONRA, kalkan emilimlerinden ÖNCE) çağrılır.
##  - Sana saldıran yaratık sahibin AZAMİ kalkanının KIRPI_REFLECT_RATIO'su (%12) kadar hasar alır (kalkan hasar emmiş olsun olmasın; kalkanı
##    olmayanda 0). Sadece "enemies" grubundaki canlı yaratığa; sürekli hasar (yanma/asit) saldırgan sayılmaz. Hasar istemcide host'a gider.
##  - Kalkan (item_shield_hp) VARKEN gelen hasar KIRPI_SHIELD_REDUCTION (%8) azalır (kalkan o vuruşla kırılsa da: vuruşun başındaki duruma bakılır).
## Döner: azaltılmış hasar.
func _kirpi_on_hit(amount: float, source: Node2D) -> float:
	if _pet_kind != "kirpi" or is_safe_zone_frozen(): ## güvenli alanda evcil hayvan çalışmaz (madde 327)
		return amount
	if item_shield_max > 0.0 and not _special_dmg_is_dot and source != null and is_instance_valid(source) 			and source.is_in_group("enemies") and source.get("is_dead") != true and source.has_method("take_damage"):
		BalanceLogScript.tag(&"s:evcil_kirpi")
		source.take_damage(item_shield_max * PetCatalog.KIRPI_REFLECT_RATIO, false, 0.0, false)
	if mana_shield_on and item_shield_hp > 0.0:
		BalanceLogScript.on_prevented("s:evcil_kirpi", amount * PetCatalog.KIRPI_SHIELD_REDUCTION) ## evcil yuvası ipucu: engellenen hasar
		amount *= 1.0 - PetCatalog.KIRPI_SHIELD_REDUCTION
	return amount


## Kelebek Ruhu: sahibin herhangi bir silahı (owned_weapon_nodes) canlı bir yaratığa isabet edince lazer atışı. Aynı yaratığa en sık
## KELEBEK_SHOT_INTERVAL aralıkla (bkz. _evo_hit_ready). Sahip yerdeyken/ölüyken atmaz (madde 104 kuralı).
func _kelebek_on_weapon_hit(weapon: Node, target: Node2D) -> void:
	if _pet_kind != "kelebek" or is_dead or is_safe_zone_frozen() or _get_weapon_index(weapon) < 0: ## güvenli alanda evcil hayvan çalışmaz (madde 327)
		return
	if not is_instance_valid(target) or target.get("is_dead") == true or not target.has_method("take_damage"):
		return
	if not _evo_hit_ready(target, "kelebek", PetCatalog.KELEBEK_BOSS_SHOT_INTERVAL if KelebekRuhuScript.is_big(target)
			else PetCatalog.KELEBEK_SHOT_INTERVAL):
		return
	var kelebek: Node = get_node_or_null("KelebekRuhu")
	if kelebek:
		kelebek.fire_at(target)


func _process_pet(delta: float) -> void:
	_process_pet_buffs(delta)
	if _pet_kind != "kopek" or _matthew_pet_alive or not is_inside_tree():
		return
	_matthew_respawn_timer -= _rdelta(delta) ## 0'dan başlar: ilk karede doğar; güvenli alanda yeniden doğuş sayacı donar (madde 327)
	if _matthew_respawn_timer <= 0.0:
		_spawn_matthew_pet()


## Korsan pasifi "Papağan" (2026-09-26): omzundaki papağan yakındaki altınları toplayıp getirir - mantık/görsel
## scripts/korsan_parrot.gd'de. İstemcide host'un "papağan şu altını aldı" cevabı buraya gelir (NetworkManager.
## parrot_gold_result) ve papağana iletilir.
func korsan_parrot_gold_result(drop_id: int, amount: int) -> void:
	var parrot: Node = get_node_or_null("KorsanParrot")
	if parrot and parrot.has_method("on_gold_result"):
		parrot.on_gold_result(drop_id, amount)


## Korsan'ın bomba şarjlarının zamanla yenilenmesi - _physics_process'ten
## her karede çağrılır, sadece Korsan seçiliyken bir işe yarar (no-op diğer
## karakterlerde). Ölü/geçersiz bomba referansları da burada temizlenir.
func _process_korsan_bombs(delta: float) -> void:
	if get_skill_character_id() != 18:
		return
	_korsan_bombs = _korsan_bombs.filter(func(b): return is_instance_valid(b))
	_tick_korsan_recharge(_rdelta(delta)) ## bomba yük dolumu güvenli alanda donar (madde 325)
	_update_korsan_range_indicator(delta)


## Korsan bomba yük dolumu (ölüyken de ilerler - bkz. _process_cooldowns_while_down).
func _tick_korsan_recharge(delta: float) -> void:
	if get_skill_character_id() != 18:
		return
	var max_charges: int = get_korsan_max_bomb_charges()
	if korsan_bomb_charges < max_charges:
		_korsan_bomb_recharge_timer -= delta
		if _korsan_bomb_recharge_timer <= 0.0:
			korsan_bomb_charges += 1
			_korsan_bomb_recharge_timer = _korsan_bomb_recharge_time() if korsan_bomb_charges < max_charges else 0.0


## Patlat menzil göstergesi + menzil dışı bombaların sönükleştirilmesi (0,1 sn'de bir, bomba yokken hiç iş yok).
func _update_korsan_range_indicator(delta: float) -> void:
	var show_range: bool = not _korsan_bombs.is_empty() and not is_dead
	if _korsan_range_fx == null or not is_instance_valid(_korsan_range_fx):
		if not show_range:
			return
		_korsan_range_fx = Node2D.new()
		_korsan_range_fx.set_script(KorsanDetonateRangeScript)
		add_child(_korsan_range_fx)
	if _korsan_range_fx.visible != show_range:
		_korsan_range_fx.visible = show_range
		if show_range:
			_korsan_range_fx.queue_redraw()
	if not show_range:
		return
	_korsan_range_timer -= delta
	if _korsan_range_timer > 0.0:
		return
	_korsan_range_timer = KORSAN_RANGE_CHECK_INTERVAL
	var in_range: Array = _korsan_bombs_in_vision()
	for b in _korsan_bombs:
		if is_instance_valid(b):
			(b as CanvasItem).modulate.a = 1.0 if in_range.has(b) else KORSAN_BOMB_OUT_OF_RANGE_ALPHA


## Korsan'ın KENDİ görüş alanındaki (takım görüşü sayılmaz, bkz. VisionFog.own_vision_contains) gerçek bombalar.
func _korsan_bombs_in_vision() -> Array:
	return _korsan_bombs.filter(func(b): return is_instance_valid(b) and b.has_method("detonate") \
			and VisionFogScript.own_vision_contains(get_tree(), global_position, (b as Node2D).global_position))


## Yük üst sınırı: taban 3, "Dolu Cephanelik" evrimiyle 5 (HUD'daki boncuklar da buradan - hud.gd).
func get_korsan_max_bomb_charges() -> int:
	return EVO_KORSAN_MAX_BOMB_CHARGES if has_evo("korsan_e1") else KORSAN_MAX_BOMB_CHARGES


## Yük yenilenme süresi: "Hızlı Dolum" evrimiyle %25 hızlı (süre / 1.25).
func _korsan_bomb_recharge_time() -> float:
	return maxf(0.05, KORSAN_BOMB_RECHARGE_TIME / (EVO_KORSAN_RECHARGE_SPEED_MULT if has_evo("korsan_e2") else 1.0) * (1.0 - get_cooldown_reduction())) ## bekleme azaltma da geçerli (2026-11-15)


## Kullanıcı isteği: "yük biriken yeteneği olan karakterlerde (assasin,
## korsan) yetenek birikirken kaç yük olduğunun yanında bir çember/sayaç
## olsun" - bkz. hud.gd/skill_icon.gd set_charge_progress. Şarjlar zaten
## maksimumdaysa 1.0 (● - hazır), aksi halde şu an dolmakta olan TEK şarjın
## oranı (◔/◑/◕ arası).
func get_korsan_bomb_charge_fraction() -> float:
	if korsan_bomb_charges >= get_korsan_max_bomb_charges():
		return 1.0
	var recharge: float = _korsan_bomb_recharge_time()
	if recharge <= 0.0:
		return 1.0
	return clamp(1.0 - (_korsan_bomb_recharge_timer / recharge), 0.0, 1.0)


## Korsan TEMEL (Saatli Bomba, skill2 id 17, E tuşu) - bkz. dosya başındaki
## "Korsan" bloğu üstündeki yorum. _physics_process'te skill2_id == 17 için
## standart _activate_skill2() yerine DOĞRUDAN bu fonksiyon çağrılır.
func _korsan_try_place_bomb() -> void:
	if korsan_bomb_charges <= 0:
		_spawn_floating_text("BOMBA YOK", Color(1.0, 0.4, 0.4))
		return
	## Kullanıcı isteği (2026-09-28, yetenek evrimleri): "normal haline 6 bomba sınırı ekleyelim" - yerde aynı anda en fazla
	## KORSAN_MAX_BOMBS_ON_GROUND bomba; "Barut Deposu" evrimi (E geliştirme 4) sınırı kaldırır. Yük harcanmaz.
	_korsan_bombs = _korsan_bombs.filter(func(b): return is_instance_valid(b))
	if not has_evo("korsan_e4") and _korsan_bombs.size() >= KORSAN_MAX_BOMBS_ON_GROUND:
		_spawn_floating_text(Loc.t("EN FAZLA %d BOMBA") % KORSAN_MAX_BOMBS_ON_GROUND, Color(1.0, 0.55, 0.3))
		return
	korsan_bomb_charges -= 1
	if _korsan_bomb_recharge_timer <= 0.0:
		_korsan_bomb_recharge_timer = _korsan_bomb_recharge_time()
	var bomb: Node2D = KorsanBombScene.instantiate() as Node2D
	get_tree().current_scene.add_child(bomb)
	bomb.global_position = global_position
	if "damage" in bomb:
		## Evrim "Kuvvetli Barut": saldırı gücü oranı +%20 (%100 -> %120).
		var power_ratio: float = KORSAN_BOMB_DAMAGE_POWER_RATIO + (EVO_KORSAN_BOMB_POWER_BONUS if has_evo("korsan_e3") else 0.0)
		bomb.damage = KORSAN_BOMB_DAMAGE_FLAT + damage_bonus * power_ratio
	## Kullanıcı isteği: "Korsanın bombasının patlama alanı menzile göre
	## büyüyebilsin (sadece onun için geçerli)" - bomba SADECE hasar
	## alıyordu (yukarıdaki satır), yarıçapı hep korsan_bomb.gd'deki sabit
	## varsayılanda (150.0) kalıyordu. weapon_range_bonus zaten HER silahın
	## menzilini birebir aynı piksel miktarınca büyüten stat (bkz.
	## "range" kartı/_apply_weapon_bonuses) - bomba da AYNI stat'tan (silah
	## olmadığı için _apply_weapon_bonuses'a girmiyor, o yüzden burada elle)
	## birebir aynı miktarda büyüyor. Diğer hiçbir yetenek menzil statından
	## bu şekilde etkilenmiyor - bilerek SADECE bu bomba için.
	if "radius" in bomb:
		bomb.radius *= (1.0 + weapon_range_bonus)
	## Kullanıcı isteği: "bütün yetenekler kritik vuruş yapabilir" - bomba
	## kendi kritik zarını atabilsin diye sahibine referans veriliyor (bkz.
	## korsan_bomb.gd detonate/_roll_ability_crit).
	if "owner_player" in bomb:
		bomb.owner_player = self
	_korsan_bombs.append(bomb)
	## Kullanıcı isteği: Korsan efektleri sıfırdan pixel-art - bomba bırakınca yerde pixel toz bulutu.
	_korsan_pixel_burst(global_position + Vector2(0, 8), "dust", 12, 95.0, 0.4)
	_play_skill_sfx("korsan_bomb_place")
	## DÜZELTME (görünmezlik): önceden _broadcast_skill_scene() kullanılıyordu
	## - o, kozmetik kopyayı atan oyuncunun RemotePlayer'ının ÇOCUĞU yapıp
	## (0,0) yerel konuma sabitliyordu, yani bomba dünyada bırakıldığı yerde
	## değil Korsan'ın üzerinde görünüyor, o hareket edince kayboluyordu
	## ("Korsan'ın bombaları görünmüyor" bildirimi). Artık genel dünya-
	## konumlu/kalıcı/id'li "drop" sistemini (bkz. network_manager.gd
	## broadcast_drop "korsan_bomb" dalı) kullanıyoruz - kozmetik kopya
	## GERÇEK bombanın bırakıldığı yerde sabit duruyor. id, patlatınca
	## (bkz. _skill_korsan_detonate_all) o kopyayı bulup kaldırmak için
	## gerçek bombanın meta'sında saklanıyor.
	if NetworkManager.is_multiplayer_active:
		var bomb_net_id: int = NetworkManager._gen_drop_id()
		bomb.set_meta("korsan_bomb_network_id", bomb_net_id)
		NetworkManager.broadcast_drop.rpc("korsan_bomb", global_position, 0, bomb_net_id)


## Korsan ULTİ (Patlat, skill id 18, R tuşu) - _activate_skill()'in match
## bloğundan çağrılır, standart skill_state/bekleme (20sn) makinesini
## kullanır. Bırakılmış TÜM gerçek bombaları patlatır. Bomba yokken hiç
## tetiklenmeyeceği için (bkz. _activate_skill() başındaki #39 kontrolü)
## aşağıdaki "any_detonated" kontrolü artık salt savunma amaçlı.
func _skill_korsan_detonate_all() -> void:
	## Kullanıcı isteği (2026-10-12): sadece KENDİ görüş alanındaki bombalar patlar; menzil dışındakiler yerinde kalır.
	var bombs_to_detonate: Array = _korsan_bombs_in_vision()
	_korsan_bombs = _korsan_bombs.filter(func(x): return is_instance_valid(x) and not bombs_to_detonate.has(x))
	## Kullanıcı isteği: Korsan efektleri sıfırdan pixel-art. Patlat: dedonatör kıvılcımı + bombalar KORSAN'A EN YAKINDAN
	## UZAĞA doğru, uzaklıkla orantılı gecikmeli bir dalga halinde patlar (bkz. KorsanFxMath.CHAIN_* / korsan_chain_delays
	## - çok sayıda bomba tek karede patlayıp FPS düşürmesin).
	var origin: Vector2 = global_position
	bombs_to_detonate.sort_custom(func(x, y): return origin.distance_squared_to(x.global_position) < origin.distance_squared_to(y.global_position))
	var dists: Array = bombs_to_detonate.map(func(x): return origin.distance_to(x.global_position))
	var delays: Array = korsan_chain_delays(dists)
	if not bombs_to_detonate.is_empty():
		_korsan_pixel_burst(global_position + Vector2(0, -6), "spark", 12, 150.0, 0.4)
	var any_detonated: bool = false
	var elapsed: float = 0.0
	var last_frame: int = -1
	for i in range(bombs_to_detonate.size()):
		var wait: float = float(delays[i]) - elapsed
		if wait > 0.0:
			await get_tree().create_timer(wait, false).timeout
			elapsed = float(delays[i])
		## Aynı karede ikinci bir patlama olmasın (zamanlayıcılar aynı kareye denk gelse bile).
		while Engine.get_process_frames() == last_frame and is_inside_tree():
			await get_tree().process_frame
		last_frame = Engine.get_process_frames()
		var b: Node = bombs_to_detonate[i]
		if not is_instance_valid(b) or not is_inside_tree():
			continue
		## Q evrimleri patlama anında bombaya yazılır (bomba bırakıldıktan sonra alınan evrim de geçerli olsun): "Büyük Barut"
		## yarıçap +%30, "Sersemleten Patlama" 1 sn sersemletme, "Ganimet" öldürülen yaratık başına 1 altın (bkz. korsan_bomb.gd).
		if has_evo("korsan_q1") and "radius" in b:
			b.radius *= EVO_KORSAN_BOMB_RADIUS_MULT
		if has_evo("korsan_q2") and "stun_time" in b:
			b.stun_time = EVO_KORSAN_BOMB_STUN_TIME
		if has_evo("korsan_q3") and "gold_on_kill" in b:
			b.gold_on_kill = true
		## DÜZELTME: gerçek bomba SADECE bırakan istemcide detonate() ediliyor; diğer katılımcılardaki kozmetik kopya
		## (broadcast_drop "korsan_bomb") kendi başına asla patlamaz/kaybolmaz. Konum/yarıçap detonate() (queue_free
		## çağırır) ÇAĞRILMADAN ÖNCE yakalanır: (1) patlama görseli genel dünya-konumlu VFX yayınıyla ("hitscan_impact")
		## herkesin ekranında oynar, (2) remove_drop ile kozmetik bomba kopyası kaldırılır.
		var bomb_pos: Vector2 = b.global_position
		var bomb_radius: float = float(b.radius) if "radius" in b else KorsanFxMath.BOMB_RADIUS
		var bomb_net_id: int = int(b.get_meta("korsan_bomb_network_id", 0))
		b.detonate()
		any_detonated = true
		BalanceLogScript.on_util("s:korsan_patlat", "bombs", 1.0) ## Shift ipucu "BU OYUNDA": patlatılan bomba
		_korsan_on_bomb_exploded(bomb_pos, bomb_radius)
		if NetworkManager.is_multiplayer_active:
			NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "hitscan_impact", bomb_pos, {
				"scene_path": "res://scenes/fx_korsan_explosion.tscn",
				"radius": bomb_radius,
				"color": Color(1.0, 0.6, 0.2),
			})
			if bomb_net_id > 0:
				NetworkManager.remove_drop.rpc(bomb_net_id)
	if not any_detonated:
		_spawn_floating_text("BOMBA YOK", Color(1.0, 0.4, 0.4))


## Korsan'a uzaklıklarına göre SIRALI (artan) bomba mesafelerinden her bombanın patlama anını (sn, ilki 0) hesaplar:
## uzaklıkla orantılı dalga (CHAIN_WAVE_SPEED) + ardışık iki patlama arasında en az bir aralık; toplam süre
## CHAIN_MAX_TOTAL'ı aşıyorsa aralık daraltılır (CHAIN_MIN_GAP_FLOOR'a kadar) ve dalga süreye sığacak şekilde sıkıştırılır.
static func korsan_chain_delays(sorted_dists: Array) -> Array:
	var n: int = sorted_dists.size()
	var out: Array = []
	if n == 0:
		return out
	var gap: float = KorsanFxMath.CHAIN_MIN_GAP
	if n > 1:
		gap = clampf(KorsanFxMath.CHAIN_MAX_TOTAL / float(n - 1), KorsanFxMath.CHAIN_MIN_GAP_FLOOR, KorsanFxMath.CHAIN_MIN_GAP)
	var d0: float = float(sorted_dists[0])
	var span: float = (float(sorted_dists[n - 1]) - d0) / KorsanFxMath.CHAIN_WAVE_SPEED
	var wave_scale: float = 1.0
	if span > KorsanFxMath.CHAIN_MAX_TOTAL:
		wave_scale = KorsanFxMath.CHAIN_MAX_TOTAL / span
	var t: float = 0.0
	for i in range(n):
		var wave_t: float = (float(sorted_dists[i]) - d0) / KorsanFxMath.CHAIN_WAVE_SPEED * wave_scale
		t = wave_t if i == 0 else maxf(wave_t, t + gap)
		out.append(t)
	return out


## Korsan'ın yeni 3. yeteneği (Bombardıman, skill3 id 34, R tuşu) - "etrafındaki
## büyük bir alana 8 saniye boyunca bombardımana alır, her saniye %150
## saldırı gücü kadar hasar verir." Standart skill3_state makinesi (bkz.
## SKILL3_TIMING[34]) sadece süre/bekleme UI'ını (ikon halkası) yönetiyor -
## gerçek 1sn'lik hasar tikleri Büyücü Kız'ın Meteor kanalıyla (bkz.
## _skill_buyucu_meteor/_process_buyucu_meteor) AYNI desende, KENDİ ayrı
## zamanlayıcısıyla yürütülüyor (_process()'te _process_korsan_bombardment
## çağrısı, bkz. dosyanın _physics_process bloğu).
const KORSAN_BOMBARDMENT_RADIUS := KorsanFxMath.BOMBARDMENT_RADIUS ## fx_korsan_zone.gd de aynı sayıyı buradan okur
const KORSAN_BOMBARDMENT_DURATION := KorsanFxMath.BOMBARDMENT_DURATION
const KORSAN_BOMBARDMENT_TICK_INTERVAL := 1.0
const KORSAN_BOMBARDMENT_DAMAGE_RATIO := 1.1 ## %110 saldırı gücü - 2026-09-24 denge turu: %150 -> %110 (characters.gd metniyle birlikte)

var _korsan_bombardment_active: bool = false
var _korsan_bombardment_channel_timer: float = 0.0
var _korsan_bombardment_tick_timer: float = 0.0
var _korsan_bombardment_center: Vector2 = Vector2.ZERO


func _skill_korsan_bombardment() -> void:
	_korsan_bombardment_active = true
	_korsan_bombardment_channel_timer = KORSAN_BOMBARDMENT_DURATION
	## Kullanıcı isteği (2026-09-28, yetenek evrimleri): "Patlama alanı artık sabit kalıyor oyuncuyu takip etmiyor ve patlama
	## alanı %30 azalacak" - alan kullanıldığı noktada kalır (Seyyar Bombardıman finali tekrar takip ettirir).
	_korsan_bombardment_center = global_position
	## İlk hasar tiki hemen değil 1sn sonra düşer (tıpkı meteor kanalı gibi) -
	## ama kanalın kendisi ANINDA görsel olarak belli olsun diye alan
	## yarıçapını gösteren bir halka hemen çiziliyor.
	_korsan_bombardment_tick_timer = KORSAN_BOMBARDMENT_TICK_INTERVAL
	## Kullanıcı isteği: Korsan efektleri sıfırdan pixel-art - kanal boyunca yarıçapı gösteren pixel uyarı çemberi
	## (fx_korsan_zone.gd, yerel + diğer oyuncular AYNI sahneyi doğurur) + başlangıçta koyu pixel duman.
	## Evrim bilgisi (yarıçap çarpanı, sabit mi, yavaşlatma rengi) sahneye props olarak verilir - uzak kopya AYNI props'la kurulur.
	_play_and_broadcast_skill_fx(FxKorsanZoneScene, {
		"radius_mult": _korsan_bombardment_radius() / KORSAN_BOMBARDMENT_RADIUS,
		"fixed": not has_evo("korsan_rf"),
		"slow_tint": has_evo("korsan_r2"),
	})
	_korsan_pixel_burst(global_position, "smoke", 16, 120.0, 0.6)


## Bombardıman yarıçapı: taban eskinin %70'i, "Geniş Bombardıman" evrimiyle %50 geniş (fx_korsan_zone.gd görseli props'la aynı oran).
func _korsan_bombardment_radius() -> float:
	return KORSAN_BOMBARDMENT_RADIUS * EVO_KORSAN_BOMBARD_BASE_MULT * (EVO_KORSAN_BOMBARD_WIDE_MULT if has_evo("korsan_r1") else 1.0)


## Alanın o anki merkezi: sabit (kullanıldığı nokta) ya da "Seyyar Bombardıman" finaliyle Korsan'ın kendisi.
func _korsan_bombardment_center_now() -> Vector2:
	return global_position if has_evo("korsan_rf") else _korsan_bombardment_center


## Kanal boyunca (bkz. yukarısı) her saniye Korsan'ın GÜNCEL konumu
## etrafındaki (hareket edebiliyor, sabit bir orijine kilitli DEĞİL) tüm
## yaratıklara hasar uygular ve bombardıman hissi için birkaç rastgele
## patlama efekti bırakır.
func _process_korsan_bombardment(delta: float) -> void:
	if not _korsan_bombardment_active:
		return
	_korsan_bombardment_channel_timer -= delta
	_korsan_bombardment_tick_timer -= delta
	if _korsan_bombardment_tick_timer <= 0.0:
		_korsan_bombardment_tick_timer += KORSAN_BOMBARDMENT_TICK_INTERVAL
		_apply_korsan_bombardment_tick()
	if _korsan_bombardment_channel_timer <= 0.0:
		_korsan_bombardment_active = false


func _apply_korsan_bombardment_tick() -> void:
	## Görsel: her tikte KorsanFxMath.STRIKES_PER_TICK mermi düşer - alandaki rastgele yaratıkların üstüne (yaratık yoksa
	## alanda rastgele noktaya). Hasar AYNI (tüm alan, %150 saldırı gücü) ama mermiler yere indiği anda uygulanır
	## (STRIKE_FALL_TIME sonra) - yaratık patlamadan önce ölmesin diye.
	var center: Vector2 = _korsan_bombardment_center_now()
	var radius: float = _korsan_bombardment_radius()
	var in_range: Array = []
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and e.get("is_dead") != true and center.distance_to(e.global_position) <= radius:
			in_range.append(e)
	in_range.shuffle()
	for i in range(KorsanFxMath.STRIKES_PER_TICK):
		var strike_pos: Vector2
		if i < in_range.size():
			strike_pos = in_range[i].global_position + Vector2(randf_range(-22.0, 22.0), randf_range(-22.0, 22.0))
		else:
			var angle: float = randf() * TAU
			var dist: float = randf_range(0.0, radius)
			strike_pos = center + Vector2(cos(angle), sin(angle)) * dist
		_spawn_korsan_bombardment_strike_fx(strike_pos)
	## Evrim "Ağır Ateş": alandaki yaratıklar %50 yavaşlar (her tikte tazelenir - alan bitince kısa sürede geçer).
	if has_evo("korsan_r2"):
		for e in in_range:
			if is_instance_valid(e) and e.has_method("apply_slow"):
				e.apply_slow(EVO_KORSAN_BOMBARD_SLOW, KORSAN_BOMBARDMENT_TICK_INTERVAL + 0.3)
	await get_tree().create_timer(KorsanFxMath.STRIKE_FALL_TIME).timeout
	if not is_instance_valid(self) or is_dead or not is_inside_tree():
		return
	## Gülleler iner inmez tek patlama sesi (tick başına 1 - vuruş başına 3 ses + 3 RPC kalabalık yapardı).
	_play_skill_sfx("korsan_bombardment_strike", randf_range(0.9, 1.1))
	## Kullanıcı isteği: "bütün yetenekler kritik vuruş yapabilir" - tek bir tik, tek bir kritik zarı.
	var is_crit: bool = _roll_ability_crit()
	var dmg: float = _apply_ability_crit(damage_bonus * KORSAN_BOMBARDMENT_DAMAGE_RATIO, is_crit)
	center = _korsan_bombardment_center_now()
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		if center.distance_to(e.global_position) > radius:
			continue
		if e.has_method("take_damage"):
			BalanceLogScript.tag(&"s:korsan_bombardiman")
			e.take_damage(dmg, is_crit, 0.0, true)


func _spawn_korsan_bombardment_strike_fx(pos: Vector2) -> void:
	if FxKorsanStrikeScene:
		var fx: Node2D = FxKorsanStrikeScene.instantiate() as Node2D
		get_tree().current_scene.add_child(fx)
		fx.global_position = pos
		if fx.has_method("setup"):
			fx.setup(KorsanFxMath.STRIKE_RADIUS, Color(1.0, 0.6, 0.2))
	if NetworkManager.is_multiplayer_active:
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "hitscan_impact", pos, {
			"scene_path": "res://scenes/fx_korsan_strike.tscn",
			"radius": KorsanFxMath.STRIKE_RADIUS,
			"color": Color(1.0, 0.6, 0.2),
		})


## Korsan pixel parçacık patlaması (yerel + diğer oyuncular): pixel_draw.gd spawn_burst + network_manager.gd "pixel_burst".
## Kullanıcı isteği (2026-09-24): Korsan'ın TÜM efektleri spritesheet - toz/kıvılcım/duman patlamaları artık
## pixel_draw.gd'nin kare-kare parçacıkları (fx_pixel_burst.gd) değil, tools/gen_korsan_fx_sprites.py'nin pişirdiği
## tek seferlik animasyonlar (scenes/fx_korsan_puff_*.tscn). count/speed/life parametreleri eski çağrı yerleri değişmesin
## diye duruyor; görünüm artık pişirilmiş sayfadan gelir. Diğer oyunculara konum-tabanlı "hitscan_impact" yayınıyla
## (AYNI sahne yolu) gider - tek referans: KORSAN_PUFF_SCENES.
const KORSAN_PUFF_SCENES := {
	"dust": "res://scenes/fx_korsan_puff_dust.tscn",
	"spark": "res://scenes/fx_korsan_puff_spark.tscn",
	"smoke": "res://scenes/fx_korsan_puff_smoke.tscn",
}

func _korsan_pixel_burst(pos: Vector2, palette: String, _count: int, _speed: float, _life: float) -> void:
	var path: String = String(KORSAN_PUFF_SCENES.get(palette, KORSAN_PUFF_SCENES["spark"]))
	var scene: PackedScene = load(path) as PackedScene
	if scene:
		var fx: Node2D = scene.instantiate() as Node2D
		get_tree().current_scene.add_child(fx)
		fx.global_position = pos
	if NetworkManager.is_multiplayer_active:
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "hitscan_impact", pos, {"scene_path": path})


## Necromancer pasifi: "Etrafta ölen her düşman 1 ruh biriktirir (bosslar 5
## ruh)." (bkz. characters.gd DEFS[11]).
func _necro_on_kill(is_boss_kill: bool) -> void:
	if is_safe_zone_frozen(): ## güvenli alanda ruh pasifi çalışmaz (madde 327)
		return
	var gained: int = NECRO_SOUL_PER_BOSS_KILL if is_boss_kill else NECRO_SOUL_PER_KILL
	necro_souls += gained
	BalanceLogScript.on_util("s:necro_ruh", "souls", float(gained)) ## Shift ipucu "BU OYUNDA"
	## 2026-10-18 (kullanıcı: "gereksiz yazıları tespit et oyunda savaşırken"): her öldürmede "+N Ruh" yazısı ÇIKMAZ - toplam zaten pasif
	## simgesinin üstündeki sayıda (hud.gd set_stack_count), yazı ise kalabalıkta öldürme başına ayrı bir FloatingText sahnesiydi.


## Q: Kemik Savaşçısı - kendi bekleme sayacı (bkz. _physics_process Q dalı, get_skill_progress). Ruh/sınır yetmezse bekleme başlamaz.
func _skill_necro_summon_warrior() -> void:
	if _necro_skeleton_cooldown_timer > 0.0:
		return
	if not _necro_can_summon("warrior"):
		return
	necro_souls -= necro_soul_cost("warrior")
	BalanceLogScript.on_util("s:necro_savasci", "summon", 1.0) ## Shift ipucu "BU OYUNDA": çağrılan savaşçı
	_necro_skeleton_cooldown_timer = NecroArmyMath.WARRIOR_COOLDOWN
	_spawn_necro_unit("warrior", global_position)


## E: Kemik Okçusu - standart skill2 makinesi; ruh/sınır ön kontrolü _activate_skill2 başında (_necro_can_summon("archer")).
func _skill_necro_summon_archer() -> void:
	necro_souls = maxi(0, necro_souls - necro_soul_cost("archer"))
	BalanceLogScript.on_util("s:necro_okcu", "summon", 1.0) ## Shift ipucu "BU OYUNDA": çağrılan okçu
	_spawn_necro_unit("archer", global_position)
	## Aktif süre 0 (SKILL2_TIMING[20]): standart makine "active"te sayaç 0 iken hiç ilerlemiyor -> E bir kez kullanılınca kilitleniyordu
	## (2026-11-16, kullanıcı: "bikere kullanınca bidaha kullanılamıyor"). Shaman totemiyle aynı: çağırınca doğrudan beklemeye.
	_enter_shaman_totem_cooldown(2)


## Ruh + tür sınırı (savaşçı ve okçu ayrı); yetmezse sebebi yazar, ruh harcanmaz.
func _necro_can_summon(kind: String) -> bool:
	var cost: int = necro_soul_cost(kind)
	if necro_souls < cost:
		_spawn_floating_text(Loc.t("RUH YETERSİZ (%d)") % cost, Color(0.6, 0.9, 0.5))
		return false
	var cap: int = necro_unit_cap(kind)
	if necro_unit_count(kind) >= cap:
		var msg: String = Loc.t("SAVAŞÇI SINIRI (%d)") if kind == "warrior" else Loc.t("OKÇU SINIRI (%d)")
		_spawn_floating_text(msg % cap, Color(0.9, 0.6, 0.3))
		return false
	return true


func necro_soul_cost(kind: String) -> int:
	if kind == "archer":
		return NecroArmyMath.EVO_ARCHER_COST if has_evo("necro_e2") else NecroArmyMath.ARCHER_SOUL_COST
	return NecroArmyMath.EVO_WARRIOR_COST if has_evo("necro_q2") else NecroArmyMath.WARRIOR_SOUL_COST


func necro_unit_cap(kind: String) -> int:
	if kind == "archer":
		return NecroArmyMath.EVO_ARCHER_MAX if has_evo("necro_e1") else NecroArmyMath.ARCHER_MAX
	return NecroArmyMath.EVO_WARRIOR_MAX if has_evo("necro_q1") else NecroArmyMath.WARRIOR_MAX


func necro_unit_count(kind: String) -> int:
	var n: int = 0
	for u in _necro_active_pets:
		if is_instance_valid(u) and u.get("is_dead") != true and str(u.get("kind")) == kind:
			n += 1
	return n


## Hayatta olan tüm birlikler (necro_unit.gd ağ yayınını bu sayıyla seyreltir: toplam ~50 RPC/sn).
func necro_unit_total() -> int:
	var n: int = _necro_active_pet_count()
	for u in _necro_army:
		if is_instance_valid(u):
			n += 1
	return n


## Rütbe: Q/E'de alınan evrim sayısı (final hariç) + final -> görünüm (necro_units.gd anahtarı). Ordunun görünümü sabit ("").
func necro_unit_key(kind: String) -> String:
	match kind:
		"warrior":
			return NecroArmyMath.warrior_unit(_necro_evo_count("necro_q"), has_evo("necro_qf"))
		"archer":
			return NecroArmyMath.archer_unit(_necro_evo_count("necro_e"), has_evo("necro_ef"))
	return ""


func _necro_evo_count(prefix: String) -> int:
	var n: int = 0
	for i in range(1, 5):
		if has_evo("%s%d" % [prefix, i]):
			n += 1
	return n


## Evrim çarpanları birliğe (çağırınca ve rütbe değişince - necro_unit.gd _poll_rank). Can/kalkan oranı korunur.
func necro_apply_mods(u: Node) -> void:
	if not is_instance_valid(u) or not u.has_method("apply_mods"):
		return
	match str(u.get("kind")):
		"warrior":
			var hp: float = NecroArmyMath.EVO_WARRIOR_HP_MULT if has_evo("necro_q3") else 1.0
			u.apply_mods(hp, 0.0, 1.0, 1.0, 0)
			u.set("riposte", has_evo("necro_qf")) ## Q finali Karşı Darbe
		"archer":
			var extra_as: float = NecroArmyMath.EVO_ARCHER_AS_PERCENT if has_evo("necro_e3") else 0.0
			var rng: float = NecroArmyMath.EVO_ARCHER_RANGE_MULT if has_evo("necro_e4") else 1.0
			var dmg: float = NecroArmyMath.EVO_ARCHER_DMG_MULT if has_evo("necro_e4") else 1.0
			var prc: int = NecroArmyMath.GHOST_ARCHER_PIERCE if str(u.get("unit_key")) == "ghost_archer" else 0
			u.apply_mods(1.0, extra_as, rng, dmg, prc)
			u.set("volley", has_evo("necro_ef")) ## E finali Üçlü Atış


## Çıplak doğurma (çağıran ruh/sınırı kontrol eder): Q ve E.
func _spawn_necro_unit(kind: String, at: Vector2) -> Node2D:
	var scene: PackedScene = NecroArcherScene if kind == "archer" else NecroWarriorScene
	var u: Node2D = scene.instantiate() as Node2D
	get_tree().current_scene.add_child(u)
	u.global_position = at
	var life: float = NecroArmyMath.ARCHER_LIFESPAN
	if kind == "warrior":
		life = NecroArmyMath.WARRIOR_LIFESPAN + (NecroArmyMath.EVO_WARRIOR_LIFE_ADD if has_evo("necro_q4") else 0.0)
	u.setup_from_owner(self, necro_unit_key(kind), life)
	necro_apply_mods(u)
	u.set("health", u.get("max_health"))
	u.set("shield", u.get("max_shield"))
	_register_necro_pet(u)
	_spawn_necro_summon_fx(u.global_position)
	_broadcast_necro_pet_spawn(u, scene.resource_path)
	u.play_rise()
	_play_skill_sfx("necro_skeleton")
	return u


## Öldürülen (ordu dağılmadan düşen, daha önce diriltilmemiş) R askeri: R2 Kemik Büyücüleri diriltsin diye konumu/rütbesi kaydedilir.
func _necro_army_unit_fell(u: Node2D) -> void:
	if not is_instance_valid(u) or bool(u.get("expired")) or bool(u.get("reborn_used")):
		return
	if str(u.get("kind")) != "soldier" or not has_evo("necro_r2") or _necro_army_timer <= 0.0:
		return
	_necro_fallen.append({"pos": u.global_position, "key": str(u.get("unit_key")), "t": Time.get_ticks_msec()})
	while _necro_fallen.size() > NECRO_FALLEN_MAX:
		_necro_fallen.pop_front()


## R2 Kemik Büyücüsü: `radius` içindeki en yeni kaydı alır (siler); ordu yoksa ya da kayıt yoksa boş sözlük.
func necro_take_fallen(from: Vector2, radius: float) -> Dictionary:
	if _necro_army_timer <= 0.0:
		return {}
	var now: int = Time.get_ticks_msec()
	for i in range(_necro_fallen.size() - 1, -1, -1):
		var rec: Dictionary = _necro_fallen[i]
		if now - int(rec["t"]) > int(NECRO_FALLEN_TTL * 1000.0):
			_necro_fallen.remove_at(i)
			continue
		if from.distance_to(Vector2(rec["pos"])) <= radius:
			_necro_fallen.remove_at(i)
			return rec
	return {}


## Diriltilen asker ordunun KALAN süresiyle gelir, ikinci kez diriltilmez (reborn_used).
func necro_reborn(rec: Dictionary) -> void:
	if is_dead or rec.is_empty() or _necro_army_timer <= 0.0:
		return
	var pos: Vector2 = Vector2(rec["pos"])
	BalanceLogScript.on_util("s:necro_ordu", "reborn", 1.0) ## Shift ipucu "BU OYUNDA": büyücünün dirilttiği asker
	var u: Node2D = _spawn_necro_army_unit(NecroSoldierScene, str(rec.get("key", "common")), pos, _necro_army_timer)
	u.set("reborn_used", true)
	_necro_army.append(u)
	NecroFxScript.spawn_reborn(get_tree(), pos)
	if NetworkManager.is_multiplayer_active:
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "necro_fx", pos, {"t": "reborn", "to": pos, "g": false})


## R: Ölüler Ordusu - standart skill3 makinesi (SKILL3_TIMING[44]). Askerler normal iskelet (2026-11-16, eskiden mavi hayalet), süreli, sınıra sayılmaz; süre sonu
## _process_necro_army'de (askerlerin ömrü biraz uzun tutulur ki hayatta kalanlar R finali ruhu için sayılabilsin).
func _skill_necro_army() -> void:
	_necro_end_army(false)
	## R1 Kalabalık Saflar: sayı + süre; R2 Kemik Büyücüleri; RF Kemik Komutanı (Kemik Şövalyesi).
	var count: int = NecroArmyMath.EVO_ARMY_SIZE if has_evo("necro_r1") else NecroArmyMath.ARMY_SIZE
	var dur: float = NecroArmyMath.EVO_ARMY_DURATION if has_evo("necro_r1") else NecroArmyMath.ARMY_DURATION
	_necro_army_timer = dur ## önce: doğarken ölen asker (_necro_army_unit_fell) ordunun sürdüğünü görsün
	var keys: Array[String] = NecroArmyMath.army_units(count)
	for i in keys.size():
		var at: Vector2 = global_position + NecroArmyMath.army_slot(i, keys.size())
		if GameManager.is_position_blocked_by_walls(at):
			at = global_position
		_necro_army.append(_spawn_necro_army_unit(NecroSoldierScene, keys[i], at, dur))
	if has_evo("necro_r2"):
		for i in NecroArmyMath.ARMY_MAGE_COUNT:
			var at: Vector2 = global_position + NecroArmyMath.army_mage_slot(i)
			if GameManager.is_position_blocked_by_walls(at):
				at = global_position
			_necro_army.append(_spawn_necro_army_unit(NecroArmyMageScene, "mage", at, dur))
	if has_evo("necro_rf"):
		_necro_commander = _spawn_necro_army_unit(NecroCommanderScene, "knight", global_position + Vector2(0.0, -26.0), dur)
		_necro_army.append(_necro_commander)
	## Aktif süre 0 (SKILL3_TIMING[44]; ordunun süresi _necro_army_timer'da): doğrudan beklemeye - yoksa R "active"te kilitli kalıyordu (bkz. E notu).
	_enter_shaman_totem_cooldown(3)
	BalanceLogScript.on_util("s:necro_ordu", "summon", float(_necro_army.size())) ## Shift ipucu "BU OYUNDA": çağrılan asker
	_play_skill_sfx("necro_skull")


func _spawn_necro_army_unit(scene: PackedScene, key: String, at: Vector2, dur: float) -> Node2D:
	var u: Node2D = scene.instantiate() as Node2D
	get_tree().current_scene.add_child(u)
	u.global_position = at
	u.setup_from_owner(self, key, dur + 1.0, true)
	if str(u.get("kind")) == "soldier" and u.has_signal("died"):
		u.died.connect(_necro_army_unit_fell.bind(u), CONNECT_ONE_SHOT)
	if is_indoors:
		u.visible = false
		u.process_mode = Node.PROCESS_MODE_DISABLED
	_broadcast_necro_pet_spawn(u, scene.resource_path)
	u.play_rise()
	return u


func _process_necro_army(delta: float) -> void:
	if _necro_army.is_empty():
		return
	_necro_army_timer -= delta
	if _necro_army_timer > 0.0:
		return
	_necro_end_army(true)


## Ordu dağılır; R finali: hayatta kalan her asker 1 ruh bırakır.
func _necro_end_army(refund: bool) -> void:
	var survivors: int = 0
	for u in _necro_army:
		if is_instance_valid(u) and u.get("is_dead") != true:
			if str(u.get("kind")) == "soldier":
				survivors += 1
			u.call("_expire")
	_necro_army.clear()
	_necro_fallen.clear()
	_necro_commander = null
	if refund and survivors > 0 and has_evo("necro_rf"):
		var gained: int = survivors * NecroArmyMath.EVO_COMMANDER_SOUL_PER_SURVIVOR
		necro_souls += gained
		BalanceLogScript.on_util("s:necro_ordu", "souls", float(gained))


## Kemik Komutanı (R finali) yaşıyor mu - askerlerin ve R2 büyücülerinin vuruşu %25 artar (necro_unit.gd _do_strike).
func necro_commander_alive() -> bool:
	return is_instance_valid(_necro_commander) and _necro_commander.get("is_dead") != true


## Q bekleme sayacı (Korsan bomba şarjı deseni).
func _process_necro_skeleton_cooldown(delta: float) -> void:
	if _necro_skeleton_cooldown_timer > 0.0:
		_necro_skeleton_cooldown_timer = max(0.0, _necro_skeleton_cooldown_timer - delta)


## Kullanıcı isteği (2026-09-24): "necromancerın yetenekleri için (yaratık spawnlandığında) özel efektler hazırla pixel
## tarzda" - önceden pişirilmiş çağırma efekti (yerde mor rün çemberi, karanlık havuz, uzanan kemik eller, yükselen turkuaz ruh
## alevleri - tools/gen_necro_fx.py "summon"). Dünya konumunda oynar, diğer oyunculara AYNI sahne yolu "hitscan_impact" ile gider.
const FxNecroSummonScene := preload("res://scenes/fx_necro_summon.tscn")
const NECRO_SUMMON_FX_OFFSET := Vector2(0, 10) ## yaratığın ayak hizası (efektin yer noktası)


func _spawn_necro_summon_fx(pet_pos: Vector2) -> void:
	var pos: Vector2 = pet_pos + NECRO_SUMMON_FX_OFFSET
	var fx: Node2D = FxNecroSummonScene.instantiate() as Node2D
	get_tree().current_scene.add_child(fx)
	fx.global_position = pos
	if NetworkManager.is_multiplayer_active:
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "hitscan_impact", pos, {
			"scene_path": FxNecroSummonScene.resource_path,
		})


## Necromancer'ın her karelik işleri (yalnız roster id 11): R ordusunun süresi.
func _process_necro(delta: float) -> void:
	if GameManager.selected_char_id != 11:
		return
	_process_necro_army(delta)


## Geçersiz (silinmiş) referansları temizleyip hayatta olan savaşçı + okçu sayısını döner.
func _necro_active_pet_count() -> int:
	_necro_active_pets = _necro_active_pets.filter(func(p): return is_instance_valid(p))
	return _necro_active_pets.size()

func _register_necro_pet(pet: Node2D) -> void:
	_necro_active_pets.append(pet)
	## bkz. buy_weapon_copy'deki AYNI koruma - normalde ev içindeyken yetenek
	## kullanılamıyor ama bu güvenlik payı, bir şekilde çağrılırsa yaratığın
	## ev içinde görünüp dolaşmasını engelliyor (bkz. house_interior.gd
	## _set_combat_visuals_hidden).
	if is_indoors:
		pet.visible = false
		pet.process_mode = Node.PROCESS_MODE_DISABLED
	if pet.has_signal("died"):
		pet.died.connect(func() -> void:
			_necro_active_pets.erase(pet)
		, CONNECT_ONE_SHOT)


## Necromancer aynı anda BİRDEN FAZLA yaratık (iskelet/hortlak) çağırabildiği
## için Matthew'in tekli "pet_spawn" mekanizması yetersiz - bkz.
## network_manager.gd broadcast_pet_spawn/broadcast_pet_despawn (instance_id
## ile birden fazla kopyayı ayrı ayrı takip eder).
func _broadcast_necro_pet_spawn(pet: Node2D, scene_path: String) -> void:
	if not NetworkManager.is_multiplayer_active:
		return
	var instance_id: String = str(pet.get_instance_id())
	## DÜZELTME (kullanıcı bildirimi: "necromancerin yaratıklarını ufacık ve
	## çok hızlı hareket ederken görüyorlar"): GERÇEK yaratık artık bu id ile
	## kendi konumunu periyodik olarak yayınlıyor (bkz. skeleton_pet.gd/
	## wraith_pet.gd _broadcast_network_state) - diğer istemcilerdeki kozmetik
	## kopya (remote_player.gd _pet_visuals[instance_id]) artık kendi başına
	## dolaşmak yerine BUNU takip ediyor.
	if "network_instance_id" in pet:
		pet.network_instance_id = instance_id
	NetworkManager.broadcast_pet_spawn.rpc(multiplayer.get_unique_id(), scene_path, instance_id)
	if pet.has_signal("died"):
		pet.died.connect(func() -> void:
			if NetworkManager.is_multiplayer_active:
				NetworkManager.broadcast_pet_despawn.rpc(multiplayer.get_unique_id(), instance_id)
		)


## ---------- Shaman (roster 12, "skill": 27 Saldırı Totemi / "skill2": 26 Kalkan Totemi / "skill3": henüz yok) ----------
## 2026-09-29: eski Alan Saldırı Totemi (R, id 28, totem_area.tscn) Saldırı Totemi'ne birleştirildi (bkz. totem_attack.gd).
## Totem yetenekleri - bkz. characters.gd DEFS[12] ve scripts/totem_base.gd
## dosya başı notu. Her totem cast edildiği konumda sabit kalan, golem_pet.gd
## ile AYNI reliable spawn/despawn RPC'sini (_broadcast_necro_pet_spawn,
## adı "necro" ama TAMAMEN genel - Necromancer'a özgü hiçbir şey içermiyor,
## bu yüzden burada da doğrudan yeniden kullanılıyor) paylaşan bağımsız bir
## Node2D. Totemler AYNI ANDA sahada olabilir (bağımsız bekleme süreleri).
const TotemShieldScene := preload("res://scenes/totem_shield.tscn")
const TotemAttackScene := preload("res://scenes/totem_attack.tscn")

## Q/E'de karakterin ÜSTÜNDE çıkan cast parlaması (fx_shaman_cast_*) 2026-11-11'de kullanıcı isteğiyle KALDIRILDI
## ("shaman Q ve E yeteneğini kullandığında kendi üzerinde bir efekt çıkıyor, çıkmasın"). Sahneler/baked sayfalar duruyor
## ama hiçbir yerden çağrılmıyor; totemin kendi dikilme tozu + rün parlaması totemin YERİNDE (totem_base.gd) oynamaya devam eder.


func _spawn_shaman_totem(scene: PackedScene, scene_path: String, skill_slot: int) -> void:
	if not scene:
		return
	var totem: Node2D = scene.instantiate() as Node2D
	get_tree().current_scene.add_child(totem)
	if totem.has_method("setup_from_player"):
		totem.setup_from_player(self)
	_broadcast_necro_pet_spawn(totem, scene_path)
	## BUG DÜZELTMESİ (kullanıcı bildirimi: "totemler yok olduktan sonra
	## hemen bekleme süresine girmiyor 3-4 saniye daha aktif görünüyor skill
	## barlarında") - kök neden: totemin GERÇEK ömrü (bkz. totem_base.gd
	## duration/SceneTreeTimer) ile HUD'daki skill_timer/skill2_timer/
	## skill3_timer BİRBİRİNDEN TAMAMEN BAĞIMSIZ iki ayrı saat; biri (ör.
	## oyuncu downed olduğunda - bkz. _physics_process'teki is_downed erken
	## dönüşü, _process_skill*'lar hiç çağrılmaz) donsa bile diğeri (totemin
	## kendi SceneTreeTimer'ı) akmaya devam ediyor, bu yüzden HUD totem
	## GERÇEKTEN yok olduktan SONRA bile bir süre "aktif" görünmeye devam
	## edebiliyordu. Artık totem GERÇEKTEN öldüğünde (bkz. totem_base.gd
	## _on_expire -> died sinyali), ilgili yetenek hâlâ "active" durumundaysa
	## hemen cooldown'a geçiriliyor - iki saat böylece senkron kalıyor.
	if totem.has_signal("died"):
		totem.died.connect(_enter_shaman_totem_cooldown.bind(skill_slot))


## bkz. _spawn_shaman_totem üstündeki BUG DÜZELTMESİ notu. skill_slot: 1 =
## Saldırı Totemi (Q/"skill" - 2026-09-30'dan beri yük sistemiyle 0 geçilir, bkz. _skill_shaman_attack_totem), 2 = Kalkan
## Totemi (E/"skill2"), 3 = R ("skill3", totem yok) - _process_skill/_process_skill2/_process_skill3'ün
## normal "active -> cooldown" geçişiyle BİREBİR AYNI adımlar.
## DÜZELTME (kullanıcı isteği: "totem bıraktığında yetenek aktifmiş gibi
## görünmesin, karakterden bağımsız oldukları için gerek yok, skiller direk
## bekleme süresine girsin attığında") - eskiden SADECE totem erken ölünce
## (died sinyali) çağrılıyordu. Artık ÜÇ totem yeteneğinin kendisinden
## (_skill_shaman_*_totem) de, totem atıldığı ANDA senkron olarak
## çağrılıyor - "active" durumu hiçbir karede HUD'a hiç yansımadan doğrudan
## cooldown'a geçiliyor. Totem GERÇEKTEN ölünce (died sinyali) bu fonksiyon
## TEKRAR çağrılır ama o noktada skill*_state zaten "cooldown" olduğu için
## "if skill_state == 'active'" korumaları sayesinde no-op olur - iki farklı
## TETİKLEYİCİden (atış anı + erken ölüm) çağrılsa da fonksiyonun kendisi
## hep aynı şeyi yapar: "bu totem slotu artık aktif değilse cooldown'a geçir".
## (Adına rağmen genel: aktif süresi 0 olan her anlık yetenek - Necro E/R de - bununla beklemeye geçer.)
func _enter_shaman_totem_cooldown(skill_slot: int) -> void:
	match skill_slot:
		1:
			if skill_state == "active":
				_end_skill_effects()
				skill_state = "cooldown"
				skill_timer = _skill_cooldown
		2:
			if skill2_state == "active":
				_end_skill2_effects()
				skill2_state = "cooldown"
				skill2_timer = _skill2_cooldown
		3:
			if skill3_state == "active":
				_end_skill3_effects()
				skill3_state = "cooldown"
				skill3_timer = _skill3_cooldown


func _skill_shaman_shield_totem() -> void:
	_spawn_shaman_totem(TotemShieldScene, "res://scenes/totem_shield.tscn", 2)
	## kullanıcı isteği: totem yerleştirme yetenekleri "active" fazından hiç
	## geçmesin, atıldığı anda doğrudan cooldown'a girsin (bkz.
	## _enter_shaman_totem_cooldown üstündeki not).
	_enter_shaman_totem_cooldown(2)


## Kullanıcı isteği (2026-09-30): "Q yeteneği artık 2 stack birikebilsin" - Assasin'in Şahin Hamlesi / Korsan'ın bombasıyla AYNI
## yük deseni: en fazla SHAMAN_ATTACK_TOTEM_MAX_CHARGES yük, her yük ayrı ayrı (sırayla) SKILL_TIMING[27] bekleme süresinde
## (bekleme süresi azaltma dahil) yenilenir. Kalkan bedeli/yetenek pozu/efsun tetikleri standart _activate_skill()'ten geçer
## (bedel yetmezse oraya hiç gelinmez, yük de harcanmaz). İki totem aynı anda sahada olabilir. Standart skill_state makinesi
## "hazır"da tutulur - asıl kısıt yükler (HUD: get_shaman_q_charge_state).
const SHAMAN_ATTACK_TOTEM_ID := 27
const SHAMAN_ATTACK_TOTEM_MAX_CHARGES := 2
var shaman_q_charges: int = SHAMAN_ATTACK_TOTEM_MAX_CHARGES
var _shaman_q_recharge_timer: float = 0.0
var _shaman_q_recharge_total: float = 0.0


func _shaman_try_attack_totem() -> void:
	if shaman_q_charges <= 0:
		_spawn_floating_text("YÜK YOK", Color(1.0, 0.55, 0.25))
		return
	_activate_skill()


func _skill_shaman_attack_totem() -> void:
	## Yuva 0: totem ölünce standart makineye dokunulmaz (yük sistemi - bkz. _enter_shaman_totem_cooldown).
	_spawn_shaman_totem(TotemAttackScene, "res://scenes/totem_attack.tscn", 0)
	shaman_q_charges -= 1
	if _shaman_q_recharge_timer <= 0.0:
		_shaman_start_q_recharge()
	skill_state = "ready"
	skill_timer = 0.0


func _shaman_q_recharge_time() -> float:
	return float(_skill_timing_for(SHAMAN_ATTACK_TOTEM_ID).get("cooldown", DEFAULT_SKILL_COOLDOWN)) * (1.0 - get_cooldown_reduction())


func _shaman_start_q_recharge() -> void:
	_shaman_q_recharge_total = maxf(0.01, _shaman_q_recharge_time())
	_shaman_q_recharge_timer = _shaman_q_recharge_total


## Evrim "Üçüncü Totem" (shaman_q1): yük tavanı 2 -> 3 (kart metni skill_evolutions.gd DEFS[12]).
const EVO_SHAMAN_Q_MAX_CHARGES := 3


func get_shaman_q_max_charges() -> int:
	return EVO_SHAMAN_Q_MAX_CHARGES if has_evo("shaman_q1") else SHAMAN_ATTACK_TOTEM_MAX_CHARGES


func _process_shaman_q_charges(delta: float) -> void:
	if get_skill_character_id() != SHAMAN_ATTACK_TOTEM_ID or shaman_q_charges >= get_shaman_q_max_charges():
		return
	_shaman_q_recharge_timer -= delta
	if _shaman_q_recharge_timer <= 0.0:
		shaman_q_charges += 1
		_shaman_q_recharge_timer = 0.0
		if shaman_q_charges < get_shaman_q_max_charges():
			_shaman_start_q_recharge()


## HUD (hud.gd): {} = bu karakterde yük sistemi yok. Aksi halde yük sayısı/tavanı, sıradaki yükün dolma oranı ve kalan süresi.
func get_shaman_q_charge_state() -> Dictionary:
	if get_skill_character_id() != SHAMAN_ATTACK_TOTEM_ID:
		return {}
	var full: bool = shaman_q_charges >= get_shaman_q_max_charges()
	var fraction: float = 1.0 if full or _shaman_q_recharge_total <= 0.0 \
		else clampf(1.0 - _shaman_q_recharge_timer / _shaman_q_recharge_total, 0.0, 1.0)
	return {
		"charges": shaman_q_charges,
		"max": get_shaman_q_max_charges(),
		"fraction": fraction,
		"remaining": 0.0 if full else _shaman_q_recharge_timer,
	}


## Kullanıcı isteği: pet ölümsüz olduğu için artık can/kalkan barına gerek
## yok - _attach_pet_bar() (eskiden overhead_bar.gd'yi pet'e takıyordu)
## tamamen kaldırıldı.


## Finds the nearest node in "player_ally" within max_range - used by Oakley's
## active to also hit whatever ally is closest (e.g. Matthew's pet, if that
## ever ends up being relevant across characters).
func _nearest_ally_in_range(max_range: float) -> Node2D:
	var nearest: Node2D = null
	var nearest_dist: float = max_range
	for ally in get_tree().get_nodes_in_group("player_ally"):
		if not is_instance_valid(ally) or _ally_is_down(ally):
			continue
		var d: float = global_position.distance_to(ally.global_position)
		if d <= nearest_dist:
			nearest_dist = d
			nearest = ally
	return nearest


## Oakley'nin Q/E yeteneklerinin hedef seçimi (kullanıcı isteği: "en düşük
## cana sahip müttefiği") - menzildeki müttefikler arasında can ORANI
## (health/max_health) EN DÜŞÜK olanı döner, hiçbiri menzilde değilse null.
## exclude: seçilmeyecek dostlar (Melek "İkiz Şifa" evrimi ikinci hedefi seçerken ilkini dışlar).
func _lowest_health_ally_in_range(max_range: float, exclude: Array = []) -> Node2D:
	var best: Node2D = null
	var best_ratio: float = 1.0
	for ally in get_tree().get_nodes_in_group("player_ally"):
		if not is_instance_valid(ally) or not ("max_health" in ally) or not ("health" in ally):
			continue
		if exclude.has(ally) or _ally_is_down(ally):
			continue
		if ally.get("max_health") <= 0.0:
			continue
		if global_position.distance_to(ally.global_position) > max_range:
			continue
		var ratio: float = float(ally.get("health")) / float(ally.get("max_health"))
		if best == null or ratio < best_ratio:
			best = ally
			best_ratio = ratio
	return best


## DÜZELTME (kullanıcı isteği #25: "Melek'in kalkan skili kalkanı en az olan
## dosta basmalı") - _skill_kalkan_yenileme() ESKİDEN yanlışlıkla
## _lowest_health_ally_in_range() kullanıyordu (can bazlı seçim), yani kalkan
## yenileme yeteneği aslında en düşük CANLI müttefiği hedefliyordu, kalkanı
## en az olanı değil. Bu, _lowest_health_ally_in_range() ile BİREBİR aynı
## mantık ama can yerine kalkan oranını (item_shield_hp/item_shield_max)
## kullanır. Maksimum kalkanı olmayan (henüz kalkan türü almamış) müttefikler
## hedef dışı bırakılır - onlara "kalkan yenilemek" anlamsız.
func _lowest_shield_ally_in_range(max_range: float) -> Node2D:
	var best: Node2D = null
	var best_ratio: float = 1.0
	for ally in get_tree().get_nodes_in_group("player_ally"):
		if not is_instance_valid(ally) or not ("item_shield_max" in ally) or not ("item_shield_hp" in ally) or _ally_is_down(ally):
			continue
		if ally.get("item_shield_max") <= 0.0:
			continue
		if global_position.distance_to(ally.global_position) > max_range:
			continue
		var ratio: float = float(ally.get("item_shield_hp")) / float(ally.get("item_shield_max"))
		if best == null or ratio < best_ratio:
			best = ally
			best_ratio = ratio
	return best


## Sahip olunan kalkan türünün anahtarı (shield_standart / seçilen kalkan efsunu) - hiç kalkan yoksa "".
## Görsel (shield_visual.set_shield_type) ve ağ anlık görüntüsü (main.gd "shield_type") da buradan okur.
func _owned_shield_type_key() -> String:
	return ShieldEnchantDefs.owned_type()


## Sahip olunan kalkanın taban + efsun geliştirmeleri toplamı (bkz. ShieldEnchantDefs.stats) - kalkan yoksa boş.
func _active_shield_type_data() -> Dictionary:
	return ShieldEnchantDefs.stats()


func _active_shield_regen_rate() -> float:
	return float(_active_shield_type_data().get("regen", 0.0))


## Kalkan hasar aldıktan sonra yenilenmenin duracağı süre - SHIELD_REGEN_DELAY_FLOOR'un (1.5sn) altına asla inmez.
## Savaş Kalkanı (always_regen=true) savaş sırasında da yenilendiği için hiç bekleme uygulamaz, her zaman 0.0 döner
## (bkz. _process_item_shield - 0, ">"0 kontrolünü hiç tetiklemez, yenilenme asla durmaz).
func _shield_hit_regen_delay() -> float:
	var t: Dictionary = _active_shield_type_data()
	if t.is_empty() or bool(t.get("always_regen", false)):
		return 0.0
	## Kalkan Yüzüğü: -0.1sn bekleme süresi (bkz. item_shield_delay_reduction).
	return max(SHIELD_REGEN_DELAY_FLOOR, float(t["delay"]) - item_shield_delay_reduction)


## Kartlardan (level_up_screen "shield_protection" perk'i) gelen birikimi
## (shield_protection_bonus) sahip olunan türün taban emilimiyle toplayıp
## gerçekte kullanılan shield_protection'ı üretir - kalkan satın alınınca/
## satılınca (bkz. refresh_shield_stats) ya da yeni bir perk alınınca
## yeniden çağrılır.
func _recompute_shield_protection() -> void:
	var t: Dictionary = _active_shield_type_data()
	var base_absorption: float = float(t.get("absorption", 0.0))
	shield_protection = clamp(base_absorption + shield_protection_bonus, 0.0, SHIELD_PROTECTION_CAP)


## Başlangıç kalkanı verildiğinde (bkz. main.gd _grant_starting_shield) ve kalkan statı değiştiğinde (kart/eşya)
## çağrılır - hangi türün sahip olunduğunu (_owned_shield_type_key) otomatik bulup gücünü/HP'sini yeniden hesaplar.
func refresh_shield_stats() -> void:
	var t: Dictionary = _active_shield_type_data()
	_recompute_shield_protection()
	if t.is_empty():
		item_shield_max = 0.0
		item_shield_hp = 0.0
		item_shield_changed.emit(0.0, 0.0)
		return
	var new_max: float = (float(t["power"]) + item_shield_power_flat) * (1.0 + shield_max_percent)
	if has_item("ahenk_bastiyonu"):
		new_max += max_health * ITEM_BASTION_HP_TO_SHIELD
		_bastion_last_max_hp = max_health
	if item_shield_max <= 0:
		## Kalkan İLK KEZ veriliyor (başlangıç Standart Kalkanı) - anında dolu
		## başlamıyor, 0'dan başlayıp kendi kendine yenileniyor (bkz.
		## _process_item_shield).
		item_shield_hp = 0.0
	else:
		## Maksimum değişti (kalkan efsunu seçildi/geliştirildi, kart, eşya) -
		## mevcut kalkan, maksimumdaki değişim kadar kayar.
		item_shield_hp += (new_max - item_shield_max)
	item_shield_hp = clamp(item_shield_hp, 0.0, new_max)
	item_shield_max = new_max
	item_shield_changed.emit(item_shield_hp, item_shield_max)


## STAT_REGEN_INTERVAL'de bir verilen stat yenilenmesi (İyileştirme Gücü hariç) - _process_regen ve HUD göstergesi (get_health_regen_per_sec) ortak.
func _stat_regen_amount() -> float:
	var stat_regen: float = heal_regen_card_bonus + item_health_regen
	## Yenilenme Özütü pasifi: hasar aldıktan sonraki 6 sn boyunca fazladan yenilenme (bkz. take_damage()).
	if item_vitamin_regen_timer > 0.0:
		stat_regen += item_vitamin_regen_bonus
	## Anka Kuşunun Kalbi: can %40'ın altındayken can yenilenmesi 2 katı.
	if has_item("anka_kusunun_kalbi") and health < max_health * ITEM_ANKA_HP:
		stat_regen *= 2.0
	return stat_regen


## Madde 475 (kullanıcı: "barın sağında hafif solgun şekilde mevcut can yenilenmesi ve kalkan yenilenmesi de gözüksün loldeki gibi"):
## HUD can çubuğunun sağındaki "+N" = şu anki saniyelik can yenilenmesi (stat yenilenmesi / STAT_REGEN_INTERVAL + yetenek kaynaklı
## heal_regen_bonus, ikisi de İyileştirme Gücü ile). Can doluyken de gösterilir (LoL gibi); güvenli alanda / ruh hâlinde zaman durduğu için 0.
func get_health_regen_per_sec() -> float:
	if is_safe_zone_frozen():
		return 0.0
	return (_stat_regen_amount() / STAT_REGEN_INTERVAL + heal_regen_bonus) * heal_power_mult()


## HUD kalkan çubuğunun sağındaki "+N": kalkanın kendi yenilenme hızı (tür + düz Kalkan Yenilenmesi, yüzde, İyileştirme Gücü, yetenek sonrası
## yavaşlama, Savaş Kalkanı savaş çarpanı) - _process_item_shield ile aynı hesap. Hasar sonrası bekleme süresi YAZIYA girmez (savaşta sürekli
## 0'a düşüp titremesin); kalkan yoksa -1 (yazı gizlenir), güvenli alanda 0.
func get_shield_regen_per_sec() -> float:
	if item_shield_max <= 0:
		return -1.0
	if is_safe_zone_frozen():
		return 0.0
	return _shield_passive_regen_rate() * _shield_regen_live_mult()


func _shield_passive_regen_rate() -> float:
	var flat_regen: float = item_shield_regen_flat * (0.5 if ShieldEnchantDefs.owned_type() == "shield_savas" else 1.0)
	return (_active_shield_regen_rate() + flat_regen) * (1.0 + item_shield_regen_percent) * heal_power_mult()


## Yetenek kullanımı sonrası %50 yavaşlama x Savaş Kalkanı'nın savaş çarpanı (son SAVAS_COMBAT_WINDOW sn içinde hasar alındıysa).
func _shield_regen_live_mult() -> float:
	var ability_slow_mult: float = ABILITY_SLOW_MULT if item_shield_ability_slow_timer > 0.0 else 1.0
	var combat_mult: float = SAVAS_COMBAT_REGEN_MULT if _shield_combat_timer > 0.0 and ShieldEnchantDefs.owned_type() == "shield_savas" else 1.0
	return ability_slow_mult * combat_mult * _meta_shield_regen_mult() ## Ruh Ağacı: Mana Zırhı / Sabırlı Kalkan (madde 888)


func _process_regen(delta: float) -> void:
	## Stat yenilenmesi: madde 476 (kullanıcı: "her saniye can yenilesin 5 saniyede 5 can yeniliyorsa saniyede 1 can yenileyeceği anlamına
	## geliyor") - eskiden STAT_REGEN_INTERVAL'de bir statın değeri kadar TOPLU can; artık aynı hız sürekli birikir (stat / STAT_REGEN_INTERVAL
	## / sn) ve aşağıdaki saniyelik tikte uygulanır. Stat birimi hâlâ "5 sn'de toplam can" (kart "+2" = saniyede 0,4).
	var stat_regen: float = _stat_regen_amount()
	## Ruh Ağacı "İkinci Nefes" (madde 888): eşik denetimi + süreli iyileşme aynı saniyelik tikten geçer.
	_meta_breath_check()
	if _meta_breath_left > 0.0:
		_meta_breath_left -= delta
		if health < max_health:
			_health_regen_tick_pending += _meta_breath_rate * delta
	if stat_regen > 0.0 and health < max_health:
		_health_regen_tick_pending += stat_regen / STAT_REGEN_INTERVAL * heal_power_mult() * delta
	## Yetenek kaynaklı süreli iyileştirme saniyede heal_regen_bonus.
	var total_regen: float = heal_regen_bonus * heal_power_mult()
	if total_regen > 0 and health < max_health:
		## Gerçek artış anlık değil, aşağıdaki tik döngüsüyle uygulanıyor -
		## bkz. _health_regen_tick_pending sınıf üstü yorumu.
		_health_regen_tick_pending += total_regen * delta

	_health_regen_tick_timer += delta
	if _health_regen_tick_timer < HEALTH_REGEN_TICK_INTERVAL:
		return
	_health_regen_tick_timer = 0.0
	if _health_regen_tick_pending <= 0.0:
		return
	var healed: float = min(_health_regen_tick_pending, max_health - health)
	_health_regen_tick_pending = 0.0
	if healed > 0.0:
		health += healed
		health_changed.emit(health, max_health)
		## Kullanıcı isteği 2026-11-08: can yenilenmesinden gelen can karakterin üstünde sayı olarak GÖRÜNMEZ.


func _process_skill(delta: float) -> void:
	if skill_state != "ready":
		skill_total_elapsed += delta
	## BUG DÜZELTMESİ (kullanıcı bildirimi 2026-09-24: "Korsan bombalarını patlatamıyor") - bekleme süresi 0 olan
	## bir yetenek (Korsan Patlat, SKILL_TIMING[18] cooldown 0.0) aktif süresi bitince "cooldown"a skill_timer = 0
	## ile giriyordu; aşağıdaki "timer <= 0 ise çık" erken dönüşü yüzünden "cooldown -> ready" geçişine HİÇ
	## ulaşılamıyor, Q ilk kullanımdan sonra sonsuza dek beklemede kalıyordu. Süresi dolmuş bekleme artık
	## doğrudan hazıra döner (aynı koruma skill2/skill3'te de var - %100 bekleme azaltması da 0'a indirebilir).
	if skill_state == "cooldown" and skill_timer <= 0.0:
		skill_timer = 0.01
	if skill_timer <= 0:
		return
	skill_timer -= delta
	if skill_timer > 0:
		return
	if skill_state == "active":
		_end_skill_effects()
		skill_state = "cooldown"
		## Bekleme süresi artık yeteneğin AKTİF olma süresiyle ÇAKIŞMIYOR -
		## süre bitip yetenek etkisi sona erdiğinde bekleme süresi baştan
		## (tam _skill_cooldown kadar) başlıyor, eskiden olduğu gibi
		## (_skill_cooldown - _skill_duration) değil (bkz. kullanıcı isteği:
		## "yeteneklerin bekleme süresi yeteneğin aktif olma süresi bitince
		## aktifleşecek" - tüm karakterler için geçerli).
		skill_timer = _skill_cooldown
	elif skill_state == "cooldown":
		skill_state = "ready"
		skill_timer = 0.0
		skill_total_elapsed = _skill_duration + _skill_cooldown


func get_skill_progress() -> float:
	## Morgana Q (Kemik Savaşçısı, id 19) standart makineyi bypass eder: kendi 3 sn sayacının süpürmesi.
	if _necro_skeleton_cooldown_timer > 0.0 and get_skill_character_id() == 19:
		return clampf(1.0 - _necro_skeleton_cooldown_timer / NecroArmyMath.WARRIOR_COOLDOWN, 0.0, 1.0)
	if skill_state == "ready":
		return 1.0
	## Payda artık sadece _skill_cooldown değil, tam döngü süresi (aktif +
	## bekleme) - yoksa ilerleme çubuğu bekleme süresi bitmeden "hazır"
	## gösterirdi (bkz. yukarıdaki bekleme süresi değişikliği).
	return clamp(skill_total_elapsed / (_skill_duration + _skill_cooldown), 0.0, 1.0)


func is_skill_active() -> bool:
	return skill_state == "active"


## HUD'daki yetenek ikonunun "aktiflik çerçevesi"nin kenarlarını kalan
## aktif süreye göre daraltmak için (bkz. skill_icon.gd) - 1.0 = yetenek
## yeni aktifleşti (tam süre kaldı), 0.0'a doğru azalır. Aktif değilken
## (bekleme/hazır) 0.0 döner - o durumda çerçeve zaten çizilmiyor.
func get_skill_active_fraction() -> float:
	if skill_state != "active" or _skill_duration <= 0.0:
		return 0.0
	return clamp(skill_timer / _skill_duration, 0.0, 1.0)


## HUD'daki pasif ikonunun üstünde biriken ruh sayısını göstermek için (bkz.
## skill_icon.gd set_stack_count, hud.gd _process). Diğer karakterlerde 0
## döner (zararsız - HUD zaten sadece Necromancer seçiliyken bu değeri okur).
func get_necro_souls() -> int:
	return necro_souls


func get_skill_character_id() -> int:
	if "selected_character" in GameManager:
		return GameManager.selected_character
	return 1


## İkinci (temel) yetenek - ana skill_state makinesinin birebir aynısı,
## sadece ayrı değişkenler/süreler üzerinde çalışıyor (bkz. SKILL2_TIMING).
func _process_skill2(delta: float) -> void:
	if skill2_state != "ready":
		skill2_total_elapsed += delta
	## bkz. _process_skill()'deki "0 bekleme süresinde cooldown'da takılma" düzeltmesi.
	if skill2_state == "cooldown" and skill2_timer <= 0.0:
		skill2_timer = 0.01
	if skill2_timer <= 0:
		return
	skill2_timer -= delta
	if skill2_timer > 0:
		return
	if skill2_state == "active":
		_end_skill2_effects()
		skill2_state = "cooldown"
		## bkz. _process_skill()'deki aynı değişiklik notu - bekleme süresi
		## artık aktif süreyle çakışmıyor, aktif süre bitince baştan başlıyor.
		skill2_timer = _skill2_cooldown
	elif skill2_state == "cooldown":
		skill2_state = "ready"
		skill2_timer = 0.0
		skill2_total_elapsed = _skill2_duration + _skill2_cooldown


## DÜZELTME (Büyücü Kız'ın 4 varyasyonlu TEMEL'i): standart skill2_state
## makinesini KULLANMIYOR (bkz. _buyucu_try_activate_variation), bu yüzden
## HUD ilerleme halkası burada o anki varyasyonun KENDİ bekleme sayacından
## (_buyucu_variation_cooldowns) hesaplanıyor.
func get_skill2_progress() -> float:
	if GameManager.selected_char_id == 4:
		var cd: float = float(_skill2_timing_for(get_skill2_id()).get("cooldown", DEFAULT_SKILL2_COOLDOWN))
		if cd <= 0.0:
			return 1.0
		return clamp(1.0 - (_buyucu_variation_cooldowns[buyucu_variation] / cd), 0.0, 1.0)
	## (Necromancer'ın E'si artık Golem Çağır - standart bekleme; eski Yarasa Sürüsü toggle'ının "hep hazır" dalı silindi.)
	if get_skill2_id() == 0:
		return 1.0
	if skill2_state == "ready":
		return 1.0
	return clamp(skill2_total_elapsed / (_skill2_duration + _skill2_cooldown), 0.0, 1.0)


func is_skill2_active() -> bool:
	if GameManager.selected_char_id == 4:
		## 2026-10-04: Hortum E'ye döndü - E'nin "aktif" görseli hortumlar dolaşırken (15 sn); Arcane Lanet neredeyse anlık, hiç aktif görünmez.
		## Yalnız E'deki varyasyon HORTUM ise (Set 2): faz değiştirince E butonu Arcane Lanet'i gösterirken hortumun "aktif" görseli
		## (beyaz nabız, bekleme örtüsü yok) butonda kalıp yeteneğin kullanılamıyormuş gibi görünmesini önler (2026-10-04 bildirimi).
		return BUYUCU_SET_E_VARIATIONS[buyucu_variation_set] == 2 and not _buyucu_active_tornadoes.is_empty()
	return skill2_state == "active"


## get_skill_active_fraction()'ın skill2 (TEMEL/E) karşılığı - bkz. o
## fonksiyonun üstündeki yorum.
func get_skill2_active_fraction() -> float:
	if GameManager.selected_char_id == 4:
		## bkz. is_skill2_active() üstündeki AYNI düzeltme notu - kanal görseli
		## artık get_skill3_active_fraction()'a taşındı.
		return 0.0
	if skill2_state != "active" or _skill2_duration <= 0.0:
		return 0.0
	return clamp(skill2_timer / _skill2_duration, 0.0, 1.0)


## Seçili karakterin ikinci yetenek kimliği ("skill2" alanı, bkz.
## characters.gd) - yoksa 0 döner, bu da skill2 sisteminin o karakter için
## tamamen devre dışı olduğu anlamına gelir (bkz. _physics_process, HUD).
## DÜZELTME (Büyücü Kız'ın 4 varyasyonlu TEMEL'i): characters.gd'deki
## statik "skill2" alanı SADECE HUD ikonunun görünür olması için var (bkz. o
## dosyadaki yorum) - gerçek/güncel varyasyon kimliği HER ZAMAN buradan,
## buyucu_variation'a göre dinamik olarak döner.
func get_skill2_id() -> int:
	if GameManager.selected_char_id == 4:
		return BUYUCU_VARIATION_SKILL2_IDS[BUYUCU_SET_E_VARIATIONS[buyucu_variation_set]]
	var def: Dictionary = Characters.get_def(GameManager.selected_char_id)
	return def.get("skill2", 0)


## Üçüncü yetenek (Q) - skill2'nin (temel/E) birebir aynısı, sadece
## karmaşık varyasyon durumu olmadan (bugün sadece Shaman kullanıyor,
## bkz. dosya başındaki SKILL3_TIMING notu).
func _process_skill3(delta: float) -> void:
	if skill3_state != "ready":
		skill3_total_elapsed += delta
	## bkz. _process_skill()'deki "0 bekleme süresinde cooldown'da takılma" düzeltmesi.
	if skill3_state == "cooldown" and skill3_timer <= 0.0:
		skill3_timer = 0.01
	if skill3_timer <= 0:
		return
	skill3_timer -= delta
	if skill3_timer > 0:
		return
	if skill3_state == "active":
		_end_skill3_effects()
		skill3_state = "cooldown"
		skill3_timer = _skill3_cooldown
	elif skill3_state == "cooldown":
		skill3_state = "ready"
		skill3_timer = 0.0
		skill3_total_elapsed = _skill3_duration + _skill3_cooldown


## DÜZELTME (Büyücü Kız rework): E'nin get_skill2_progress()'iyle AYNI desen
## - Büyücü Kız'ın R'si standart skill3_state makinesini KULLANMADIĞI için
## (bkz. _buyucu_try_activate_variation_r) ilerleme, o anki R varyasyonunun
## KENDİ bağımsız bekleme sayacından (_buyucu_variation_cooldowns) hesaplanır.
func get_skill3_progress() -> float:
	if GameManager.selected_char_id == 4:
		var cd: float = float(_skill2_timing_for(get_skill3_id()).get("cooldown", DEFAULT_SKILL2_COOLDOWN))
		if cd <= 0.0:
			return 1.0
		return clamp(1.0 - (_buyucu_variation_cooldowns[BUYUCU_SET_R_VARIATIONS[buyucu_variation_set]] / cd), 0.0, 1.0)
	## (Necromancer R = Lanetli Kafatası: standart ilerleme hesabı - eski Yarasa Sürüsü toggle dalı silindi.)
	if get_skill3_id() == 0:
		return 1.0
	if skill3_state == "ready":
		return 1.0
	return clamp(skill3_total_elapsed / (_skill3_duration + _skill3_cooldown), 0.0, 1.0)


func is_skill3_active() -> bool:
	if GameManager.selected_char_id == 4:
		## Hortum'un 15sn'lik dolaşma penceresi/Meteor'un 5sn'lik odaklanma
		## kanalı artık R'nin (skill3) sorumluluğunda - bkz. is_skill2_active()
		## üstündeki taşıma notu.
		## Yalnız R'deki varyasyon METEOR ise (Set 2) - faz değişince R butonu Don Nova'yı gösterirken kanalın aktif görseli kalmasın.
		return BUYUCU_SET_R_VARIATIONS[buyucu_variation_set] == 3 and _buyucu_meteor_channel_active ## (Hortum 2026-10-04'ten beri E'de: is_skill2_active; Don Nova anlık)
	return skill3_state == "active"


func get_skill3_active_fraction() -> float:
	if GameManager.selected_char_id == 4:
		if is_skill3_active() and BUYUCU_METEOR_CHANNEL_TIME > 0.0:
			return clamp(_buyucu_meteor_channel_timer / BUYUCU_METEOR_CHANNEL_TIME, 0.0, 1.0)
		return 0.0
	## DÜZELTME (2026-09-24, Lanetli Kafatası): burada Necromancer için "Yarasa Sürüsü açıksa tam dolu" dalı vardı - R artık
	## 10sn süreli kafatası (standart hesap), Yarasa Sürüsü de tamamen silindi.
	if skill3_state != "active" or _skill3_duration <= 0.0:
		return 0.0
	return clamp(skill3_timer / _skill3_duration, 0.0, 1.0)


## Seçili karakterin üçüncü yetenek kimliği ("skill3" alanı, bkz.
## characters.gd) - yoksa 0 döner (o karakter için R tuşu/HUD ikonu tamamen
## devre dışı kalır, bkz. hud.gd/game_manager.gd).
## DÜZELTME (Büyücü Kız rework): get_skill2_id()'nin AYNI deseni - Büyücü
## Kız'ın R'si de characters.gd'deki statik "skill3" alanını (sadece HUD
## ikonunun ilk karede görünmesi için bir yer tutucu, bkz. o dosyadaki
## yorum) DEĞİL, o anki setin R varyasyonunu (BUYUCU_SET_R_VARIATIONS)
## dinamik olarak döndürür.
func get_skill3_id() -> int:
	if GameManager.selected_char_id == 4:
		return BUYUCU_VARIATION_SKILL2_IDS[BUYUCU_SET_R_VARIATIONS[buyucu_variation_set]]
	var def: Dictionary = Characters.get_def(GameManager.selected_char_id)
	return def.get("skill3", 0)


func get_skill_display() -> String:
	match skill_state:
		"ready":
			return "Ulti: HAZIR (R)"
		"active":
			return Loc.t("Ulti AKTİF (%.0fs)") % skill_timer
		_:
			return Loc.t("Ulti bekleniyor (%.0fs)") % skill_timer


func get_skill2_display() -> String:
	match skill2_state:
		"ready":
			return "Temel: HAZIR (E)"
		"active":
			return Loc.t("Temel AKTİF (%.0fs)") % skill2_timer
		_:
			return Loc.t("Temel bekleniyor (%.0fs)") % skill2_timer


func _update_facing(input_direction: Vector2) -> void:
	if input_direction.length() < 0.1:
		return
	var ax: float = abs(input_direction.x)
	var ay: float = abs(input_direction.y)
	## Require one axis to clearly dominate before switching facing. Without
	## this, near-diagonal input (e.g. holding two movement keys at once)
	## flickers back and forth between two facings every frame - barely
	## noticeable on the old simple 32x32 sprites, but very visible on
	## detailed sprite packs where left/right and up/down look completely
	## different (reads as the character "spinning" or "suddenly turning").
	if ax > ay * 1.3:
		facing = "right" if input_direction.x > 0 else "left"
	elif ay > ax * 1.3:
		facing = "up" if input_direction.y < 0 else "down"


## Koşu animasyonuna geçiş eşiği: hareket hızı, oyun başındaki taban hızın
## bu katına çıkarsa (Rüzgar Hızı, Şimşek Hız Modu, hız kartları vb.)
## yürüme yerine koşma oynar.
const RUN_ANIM_SPEED_RATIO := 1.25
## Kullanıcı isteği: "hareket hızı azalınca/artınca yürüme animasyonunun
## sprite sheetleri de birazcık daha hızlı/yavaş gerçekleşsin, hızlı
## yürüdüğü görsel açıdan belli olsun" - koşma klibine GEÇMEDEN önce bile
## (RUN_ANIM_SPEED_RATIO eşiğinin altında), aynı "walk_" klibi hıza göre
## biraz daha hızlı/yavaş oynatılır. Üst sınır RUN_ANIM_SPEED_RATIO ile
## aynı: tam eşikte zaten run_ klibine geçildiği için ikisi arasında ani bir
## hız sıçraması olmaz. Alt sınır yavaşlatıcı etkilerde animasyonun aşırı
## ağırlaşmasını (neredeyse durmuş görünmesini) engeller.
const WALK_ANIM_SPEED_SCALE_MIN := 0.7
const WALK_ANIM_SPEED_SCALE_MAX := RUN_ANIM_SPEED_RATIO
var _anim_base_speed: float = 300.0
## Karakter tanımından gelir (Characters.DEFS "always_walk"): true ise hız ne
## olursa olsun koşma animasyonuna geçilmez (ör. Büyücü Kız hep yürür).
var _always_walk: bool = false
## Karakter tanımından gelir (Characters.DEFS "run_speed_ratio"): koşma klibine geçilen hız oranı eşiği;
## tanımda yoksa genel RUN_ANIM_SPEED_RATIO. Kullanıcı isteği (Vampir Çocuk): hareket hızı bonusu %20'yi
## geçince koşma -> 1.2.
var _run_anim_speed_ratio: float = RUN_ANIM_SPEED_RATIO
## Karakter tanımından gelir (Characters.DEFS "melee"): true ise temel silah
## pençe modundadır ve vuruşlarda slash animasyonu oynar.
var _melee: bool = false
## Karakter tanımından gelir (Characters.DEFS "lifesteal"): 0'dan büyükse
## yaratıklara verilen hasarın bu oranı kadar can yenilenir (kart/eşya/silah kaynaklı
## can çalma da buraya eklenir).
var lifesteal_percent: float = 0.0
## true iken on_damage_dealt (genel can çalma zarı) atılmaz - enchant_behavior.gd hit_no_lifesteal süreli hasar tikini (kanama) sarar,
## çünkü tik "isabet" değil (take_damage -> on_dealer_hit eşzamanlı çalıştığı için bayrak sadece o tiki kapsar).
var lifesteal_blocked: bool = false
## on_damage_dealt'taki genel can çalma şansı bu çarpanla çarpılır (1 = normal). Süreli hasarı ufak tiklere bölen yetenekler (Cadı dumanı,
## saniyede 3 tik) tiki sararken tik süresine ayarlar: tik sayısı artsa da saniyelik can çalma beklentisi değişmez. Bayrak gibi eşzamanlı çalışır.
var lifesteal_tick_mult: float = 1.0
## Karakter tanımından gelir (Characters.DEFS "thorns_reflect_percent"):
## 0'dan büyükse cana işleyen hasarın bu oranı saldırgana geri yansıtılır
## (Şovalye Adam pasifi - "Dikenli Zırh"). bkz. take_damage().
var thorns_reflect_percent: float = 0.0
## Karakter tanımından gelir (Characters.DEFS "low_hp_damage_reduction" / "low_hp_threshold"): can oranı eşiğin ALTINDAyken gelen hasar bu
## oranda azalır (Şovalye Adam pasifi "Dirençli Duruş", 2026-10-12: %40 altı -> %20 az hasar). bkz. take_damage().
var low_hp_damage_reduction: float = 0.0
var low_hp_threshold: float = 0.0


## Dirençli Duruş şu an aktif mi (uzak kopyadaki efekt de aynı koşulu kendi canından okur - bkz. remote_player.gd).
func _low_hp_passive_active() -> bool:
	return low_hp_damage_reduction > 0.0 and max_health > 0.0 and health / max_health < low_hp_threshold and not is_dead and not is_downed

## Şovalye Adam'ın Koruma Bariyeri (skill3, id 29) - bu oyuncu buflanmışsa
## aldığı hasarın bu oranı damage_redirect_peer_id'ye yansır (bkz. take_
## damage(), NetworkManager.sync_damage_redirect_buff/sync_redirected_
## damage). damage_redirect_timer, Şovalye'nin AÇIK "kaldır" RPC'si hiç
## ulaşmasa bile (bağlantı sorunu vs.) bu buff'ın kendi kendine sönmesini
## garanti eden yerel bir güvenlik sayacı.
var damage_redirect_percent: float = 0.0
var damage_redirect_peer_id: int = 0
var damage_redirect_timer: float = 0.0
## Bariyerin görsel olarak (bkz. fx_paladin_barrier_link.gd) HERKESİN
## ekranında (buflanan oyuncunun kendi ekranı DAHİL) doğru görünmesi için -
## main.gd "extra" senkron sözlüğüne eklenen bayrağın kaynağı.
func has_active_damage_redirect_barrier() -> bool:
	return damage_redirect_percent > 0.0 and damage_redirect_peer_id > 0


## Yerel oyuncu (bkz. remote_player.gd _refresh_barrier_link_visual - AYNI
## desen, uzak kopyalar için) - CLAUDE.md'nin "kaster görür, diğerleri
## görmez" hata sınıfına düşmemek için buflanan oyuncu KENDİ ekranında da
## bariyeri görmeli, sadece main.gd'nin extra dict'i ÜZERİNDEN DEĞİL.
var _local_barrier_link_fx: Node2D = null

func _refresh_local_barrier_link_visual() -> void:
	var active: bool = has_active_damage_redirect_barrier()
	if active:
		if not _local_barrier_link_fx or not is_instance_valid(_local_barrier_link_fx):
			_local_barrier_link_fx = Node2D.new()
			_local_barrier_link_fx.set_script(load("res://scripts/fx_paladin_barrier_link.gd"))
			add_child(_local_barrier_link_fx)
	elif _local_barrier_link_fx and is_instance_valid(_local_barrier_link_fx):
		## Kapanış kodda solarak (fx_paladin_barrier_link.gd dismiss, madde 581) - remote_player.gd ile AYNI yol.
		_local_barrier_link_fx.call("dismiss")
		_local_barrier_link_fx = null


## Şovalye'den (bkz. damage_redirect_peer_id) çok uzaklaşılırsa bariyer
## kaybolur - kullanıcı isteği. Her fizik karede çağrılır (bkz.
## _physics_process), Şovalye'nin GÜNCEL konumunu kendi RemotePlayer
## kuklasından (zaten yüksek frekansta senkron, main.gd _rpc_update_player_
## transform) okur, yeni bir RPC gerekmez.
const PALADIN_BARRIER_BREAK_RANGE := 400.0
## Dost tarafındaki güvenlik kopması: Şovalye (PALADIN_BARRIER_BREAK_RANGE'te) kaldırma RPC'sini zaten gönderir, ve dost menzile
## DÖNÜNCE Şovalye yeniden verir (_process_paladin_barrier_roster) - bu yüzden dost kendi başına ancak Şovalye'nin kaldırma
## RPC'sinin ulaşmadığı durumda (daha uzakta) keser; yoksa Şovalye'nin yeniden vermesine kadar buff yok olurdu.
const PALADIN_BARRIER_ALLY_SAFETY_RANGE := 550.0

func _process_damage_redirect_range_check(delta: float) -> void:
	if damage_redirect_peer_id <= 0:
		return
	damage_redirect_timer -= delta
	if damage_redirect_timer <= 0.0:
		damage_redirect_percent = 0.0
		damage_redirect_peer_id = 0
		return
	var source: Node2D = _damage_redirect_knight()
	if source == null or global_position.distance_to(source.global_position) > PALADIN_BARRIER_ALLY_SAFETY_RANGE:
		damage_redirect_percent = 0.0
		damage_redirect_peer_id = 0


## Bariyeri veren Şovalye'nin bu istemcideki kuklası (yoksa null).
func _damage_redirect_knight() -> Node2D:
	for rp in get_tree().get_nodes_in_group("remote_players"):
		if is_instance_valid(rp) and "peer_id" in rp and int(rp.peer_id) == damage_redirect_peer_id:
			return rp
	return null


## Şovalye E "Yankı Darbesi" (fx_sovalye_echo.gd; kullanıcı 2026-10-14 prototip D): aktarım anında dosttan Şovalye'ye anlık
## yay + aynı darbe Şovalye'de de patlar. Hasarı alan DOST üretir (take_damage aktarım dalı) ve herkese yayınlar; yanma vb.
## sık tikler görseli boğmasın diye en sık SOVALYE_ECHO_MIN_INTERVAL'de bir. hit_amount: aktarımdan önceki darbe.
const SOVALYE_ECHO_MIN_INTERVAL := 0.15
const SOVALYE_ECHO_BIG_RATIO := 0.12 ## azami canın %12'si ve üstü darbe = büyük yankı
const FxSovalyeEchoScript := preload("res://scripts/fx_sovalye_echo.gd")
var _sovalye_echo_next_msec: int = 0

func _sovalye_echo_fx(source: Node2D, hit_amount: float) -> void:
	var now: int = Time.get_ticks_msec()
	if now < _sovalye_echo_next_msec:
		return
	var knight: Node2D = _damage_redirect_knight()
	if knight == null:
		return
	_sovalye_echo_next_msec = now + int(SOVALYE_ECHO_MIN_INTERVAL * 1000.0)
	## Darbe yönü: saldırgan biliniyorsa ondan, yoksa (yanma tiki vb.) Şovalye'nin tersinden.
	var angle: float = (global_position - knight.global_position).angle()
	if source != null and is_instance_valid(source):
		angle = (source.global_position - global_position).angle()
	var big: bool = hit_amount >= max_health * SOVALYE_ECHO_BIG_RATIO
	var fx := FxSovalyeEchoScript.new()
	get_tree().current_scene.add_child(fx)
	fx.setup(self, knight, angle, big)
	var my_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	NetworkManager.send_player_vfx(my_id, "sovalye_echo", global_position, {"k": damage_redirect_peer_id, "a": angle, "b": big})


func _update_animation(is_moving: bool) -> void:
	## KK (savrulma = hurt, sersemlik = downed) her şeyin önünde - bkz. _play_cc_anim.
	if _play_cc_anim():
		return
	## Açılışta koltukta oturuyor (madde 313): hareket edene kadar oturuş pozu.
	if intro_seat_face != "":
		if is_moving or is_dead:
			intro_seat_face = ""
		else:
			var seat_anim: String = CharAnim.pick(anim.sprite_frames, [CadiMath.RIDE_ANIM_PREFIX + intro_seat_face, "idle_" + intro_seat_face])
			if seat_anim != "":
				if anim.animation != seat_anim:
					anim.play(seat_anim)
				anim.speed_scale = 1.0
				return
	## Cadı'nın süpürgesi (süren cadı VE yolcular): ride_<yön> oturuş klibi her şeyin önüne geçer. Klip ADI ağdan gittiği
	## için uzak kopya da aynısını oynatır (tools/add_ride_clips.py; oturma sayfası olmayan karakter - Oakley - bekleme pozunda kalır).
	if _cadi_broom_active or cadi_ride_host_peer != 0:
		var ride_anim: String = CharAnim.pick(anim.sprite_frames, [CadiMath.RIDE_ANIM_PREFIX + facing, "idle_" + facing])
		if ride_anim != "":
			if anim.animation != ride_anim:
				anim.play(ride_anim)
			anim.speed_scale = 1.0
			return
	## Şovalye R (Koruma Baloncuğu, izometrik kubbe 2026-10-14): kubbe boyunca kollar açık, mavi parlayan bariyer_<yön> klibi her şeyin
	## (yürüme/Yürüyen Kale dahil, yetenek, hasar) önüne geçer. Klip ADI ağdan gider; süzülme/titreme _process_paladin_levitate'te.
	if paladin_zone_active and not is_dead:
		var bariyer_anim: String = PaladinDome.ANIM_PREFIX + facing
		if anim.sprite_frames and anim.sprite_frames.has_animation(bariyer_anim):
			if anim.animation != bariyer_anim:
				anim.play(bariyer_anim)
			anim.speed_scale = 1.0
			return
	## Vampir Çocuk'un Yarasa Formu: bat_<yön> döngüsü her şeyin (idle/walk/spellcast) önüne geçer.
	## Anim ADI ağdan diğer istemcilere gittiği için (bkz. main.gd cur_anim) remote_player.gd de
	## aynı adı görüp hem klibi oynatır hem silahları gövdeye çeker (VampirMath.is_bat_anim).
	if _vampir_bat_form_active:
		var bat_anim: String = VampirMath.BAT_ANIM_PREFIX + facing
		if anim.sprite_frames and anim.sprite_frames.has_animation(bat_anim):
			if anim.animation != bat_anim:
				anim.play(bat_anim)
			anim.speed_scale = 1.0
			## Kullanıcı isteği: "yarasa formunun boyutunu %30 küçült" - kareler 96x112 olduğu için
			## tam karakter ölçeğinde devasa görünüyordu. Her karede yeniden kuruluyor (idempotent):
			## form sürerken başka bir yerin ölçek sıfırlaması (ör. _end_skill_effects'teki
			## "anim.scale = char_base_anim_scale" satırı) yarasayı eski boyutuna döndürmesin.
			anim.scale = char_base_anim_scale * VampirMath.BAT_FORM_SCALE_MULT * _pet_size_mult
			return
	## Shaman Elemental Golem (R): golem_* klipleri her şeyin önüne geçer; darbe/sıçrayış klibi bitene kadar ezilmez. Klip
	## ADI ağdan gider - diğer oyuncular da aynı golem karelerini görür (bkz. shaman_golem_math.gd).
	if _shaman_golem_active and _update_shaman_golem_animation(is_moving):
		return
	## Assasin Gölge Hücumu (R) - kullanıcı isteği 2026-10-16: "ulti esnasında sabit durmasın, koşarkenki atılmaya benzer
	## framelerden biri olsun gittiği yöne doğru". Sıçrayışlar boyunca dash_<yön> atılma pozu (CharAnim.DASH_POSE_*) cast/hasar
	## klibinin de önüne geçer; klip ADI ağdan gider, uzak kukla da aynı pozu oynatır.
	if is_assasin_dashing and _play_dash_pose(_assasin_dash_pose_dir):
		return
	## Talon Q atılışı (+ efsun atılması, aynı _talon_dashing kilidi) - kullanıcı isteği 2026-10-17: "tıpkı assasin çocuktaki gibi
	## koşma animasyonunun framelerinden birindeyken görünmeli". Aynı dash_<yön> pozu; klibi olmayan karakterde normal akış sürer.
	if _talon_dashing and _play_dash_pose(_talon_dash_pose_dir):
		return
	## Matthew Şimşek Hücumu (Q, madde 781): atılışta run_<yön> (x2), hedefte punch_<yön> - klip ADI ağdan gider.
	if _matthew_q_dashing and _play_matthew_q_pose():
		return
	## Saldırı, yetenek (spellcast/shrug), hasar (hurt) ve yemek (eat) animasyonları bitene kadar ezilmez
	## (ön ek listesi: bkz. CharAnim.ACTION_PREFIXES - remote_player.gd ile ortak kural).
	var current := String(anim.animation)
	if CharAnim.is_action_anim(current) and anim.is_playing():
		## Aşağıdaki WALK_ANIM_SPEED_SCALE mantığı yürüme dışında hiç
		## çalışmayacağı için, hızlı yürürkenki speed_scale'in buraya SIZIP
		## bu animasyonları da hızlandırmasını engellemek için burada da
		## sıfırlanıyor (anim.speed_scale sprite node'unun PAYLAŞILAN bir
		## özelliği, sadece walk_ klibine özel değil).
		anim.speed_scale = 1.0
		return
	## Suriyeli Hadime Q kanalı (Lanet Kitabı): kitabı okuyarak süzülür - yürürken de read_<yön> klibi kalır (yürüme adımı
	## yok). Klip adı ağdan gittiği için diğer oyuncular da aynısını görür; E'nin shrug klibi (yukarıdaki aksiyon
	## kontrolü) bitene kadar önce o oynar.
	if _hadime_q_active and _play_hadime_read_anim():
		return
	## Dükkan / kart seçim ekranı açıkken (bkz. ReadingUiWatcher) durup okuma pozunda kal; hareket edilirse
	## normal yürüme/koşma klibi oynar (dükkan oyunu duraklatmaz, oyuncu yürüyebilir).
	if _reading_ui_active and not is_moving and _play_reading_anim():
		return
	## Maden kazma (bkz. _process_mining): durup madene yakın olan oyuncu kazma klibini döngüde oynar (yürümeye başlayınca _process_mining kapatır).
	if _mining_active and _play_mining_anim():
		return
	var prefix := "idle_"
	var effective_speed: float = speed
	if is_moving:
		## Fiili hareket hızıyla (bkz. _physics_process velocity) AYNI çarpanlar - geçici hız bonusu (Çiçek,
		## Taktiksel ruhani yetenek) da koşma eşiğine sayılır ("skiller, statlar vb.").
		effective_speed = get_effective_move_speed()
		## DÜZELTME (kullanıcı isteği: "matthewin koşma animasyonu varsa bu
		## yetenek aktifken aktif olsun") - Vahşi Hız hareket hızını sadece
		## %15 arttırıyor (MATTHEW_HASTE_MOVE_SPEED_MULT), bu tek başına
		## aşağıdaki genel RUN_ANIM_SPEED_RATIO (1.25x) eşiğini AŞMIYOR, yani
		## koşma animasyonu normal şartlarda hiç tetiklenmiyordu. Yetenek
		## aktifken (ve karakterin gerçekten bir koşma karesi varsa) eşiğe
		## bakılmaksızın doğrudan koşma animasyonuna geçiliyor.
		var matthew_haste_running: bool = is_skill2_active() and get_skill2_id() == 21 \
			and anim.sprite_frames and anim.sprite_frames.has_animation("run_" + facing)
		if matthew_haste_running or (not _always_walk and effective_speed > _anim_base_speed * _run_anim_speed_ratio):
			prefix = "run_"
		else:
			prefix = "walk_"
		## Yürüme animasyonu olmayan eski/harici sprite setleri için güvence.
		if prefix == "walk_" and not (anim.sprite_frames and anim.sprite_frames.has_animation("walk_" + facing)):
			prefix = "run_"
	var target_anim := prefix + facing
	if anim.animation != target_anim:
		anim.play(target_anim)
	## bkz. WALK_ANIM_SPEED_SCALE_MIN/MAX üstündeki not - sadece walk_
	## klibindeyken uygulanır, idle_/run_'da her zaman normal (1.0) hızda.
	anim.speed_scale = clampf(effective_speed / _anim_base_speed, WALK_ANIM_SPEED_SCALE_MIN, WALK_ANIM_SPEED_SCALE_MAX) if prefix == "walk_" else 1.0


## ---------- Şovalye R: havada süzülme + titreme (2026-10-14, madde 160) ----------
## Kullanıcı: "şovalye adam bu esnada hadimenin Q sundaki gibi havalansın (baloncuğun içinde, baloncuğun konumu değişmeyecek), gözleri
## ve vücudu mavi tonlarında parıldasın, skill kullanma animasyonundaki kollar açık pozisyonda dursun ve titresin".
## Parıltı + poz klibin kendisinde (bariyer_<yön>, tools/gen_paladin_iso_dome_fx.py); burada sadece sprite ofseti (gölge ve kubbe
## yerde kalır). Klip adından türer -> uzak kopya (remote_player.gd) aynısını ağ alanı olmadan yapar.
var _paladin_lev_on: bool = false
var _paladin_lev_t: float = 0.0


func _process_paladin_levitate(delta: float) -> void:
	if not is_instance_valid(anim):
		return
	if PaladinDome.is_anim(String(anim.animation)):
		if not _paladin_lev_on:
			_paladin_lev_on = true
			_paladin_lev_t = 0.0
		_paladin_lev_t += delta
		anim.offset = cadi_base_offset + PaladinDome.levitate_offset(_paladin_lev_t)
	elif _paladin_lev_on:
		_paladin_lev_on = false
		anim.offset = cadi_base_offset


## ---------- MADEN KAZMA (kullanıcı isteği 2026-10-14) ----------
## "Oyunun sol ve sağ köşelerinde madenler var; yakınına gelen oyuncu otomatik maden toplama animasyonuyla toplamaya başlar, her vuruşta altın kazanır,
## gri madenler daha çok verir." Maden bulma/tür/ödül: mine_sites.gd. Burada: durum + kazma klibi (strike_<yön>) + darbe karesinde ödül.
## ÇOK OYUNCULU: ödül SADECE kazanan oyuncunun kendi cüzdanına (kişisel altın); diğer istemcilere klip ADI (strike_<yön>, zaten transform kanalında
## cur_anim olarak gider; remote_player.gd döngüde tutar) + kıvılcım efekti (`pixel_burst` RPC'si) gider - yeni RPC yok.
## Kazma başlar: ölü/düşük değil, hiçbir form/kanal/dash/ekran kilidi yok, GERÇEK hız ~0 (yürümüyor; madene doğru basılı tutup dayanmak da sayılır)
## ve MINE_START_DELAY sn boyunca madene MineSites.REACH içinde. Hareket başlayınca kesilir; hasar/yetenek klibi araya girerse onlar önceliklidir
## (_update_animation'da aksiyon klipleri önce), klip bitince kazma sürer.
const MINE_START_DELAY := 0.3
const MINE_STILL_SPEED := 12.0
const MINE_SOUND := preload("res://assets/audio/gold_pickup.mp3")
const MINE_SOUND_DB := -10.0
var _mining_active: bool = false
var _mine_still_time: float = 0.0
var _mine_site: Dictionary = {}
var _mine_point: Vector2 = Vector2.ZERO
var _mine_last_frame: int = -1


func _mining_possible() -> bool:
	if is_dead or is_downed or not is_instance_valid(anim) or anim.sprite_frames == null:
		return false
	if _cadi_broom_active or cadi_ride_host_peer != 0 or _vampir_bat_form_active or _shaman_golem_active or _matthew_ball_active:
		return false
	if _hadime_ghost_active or _hadime_q_active or _reading_ui_active or _paladin_movement_locked or _menu_input_locked or is_chat_typing:
		return false
	if is_assasin_dashing or _talon_dashing or _matthew_q_dashing or is_buyucu_channeling or _buyucu_nova_focus_timer > 0.0 or _melek_ascending() or _knockback_velocity.length() > 20.0:
		return false
	return anim.sprite_frames.has_animation(CharAnim.MINE_ANIM_PREFIX + facing)


func _process_mining(delta: float) -> void:
	var near: Dictionary = {}
	var feet: Vector2 = global_position + Vector2(0.0, DepthOccludersFeet.FEET_OFFSET)
	if _mining_possible() and get_real_velocity().length() < MINE_STILL_SPEED:
		near = MineSites.nearest(GameManager.get_forest_layer(), feet)
	if near.is_empty():
		_mine_still_time = 0.0
		_mining_active = false
		_mine_last_frame = -1
		return
	_mine_still_time += delta
	if _mine_still_time < MINE_START_DELAY:
		return
	_mine_site = near["site"]
	_mine_point = near["point"]
	## Yüzü madene çevir (kazma klibi yönlü): ayak madenin içindeyse (mesafe ~0) madenin ortasına bak.
	var to_ore: Vector2 = _mine_point - feet
	if to_ore.length() < 2.0:
		to_ore = (_mine_site["bounds"] as Rect2).get_center() - feet
	if absf(to_ore.x) > absf(to_ore.y) * 1.3:
		facing = "right" if to_ore.x > 0.0 else "left"
	elif absf(to_ore.y) > absf(to_ore.x) * 1.3:
		facing = "up" if to_ore.y < 0.0 else "down"
	_mining_active = true
	## Darbe: kazma klibi DARBE karesine (CharAnim.MINE_HIT_FRAME) yeni girdiğinde. Klip başka bir şeyle (hasar/yetenek) ezilmişse darbe sayılmaz.
	if String(anim.animation) == CharAnim.MINE_ANIM_PREFIX + facing:
		if anim.frame == CharAnim.MINE_HIT_FRAME and _mine_last_frame != CharAnim.MINE_HIT_FRAME:
			_mine_hit()
		_mine_last_frame = anim.frame
	else:
		_mine_last_frame = -1


func _play_mining_anim() -> bool:
	var clip: String = CharAnim.MINE_ANIM_PREFIX + facing
	if not (anim.sprite_frames and anim.sprite_frames.has_animation(clip)):
		return false
	if anim.animation != clip or not anim.is_playing():
		anim.play(clip)
	anim.speed_scale = CharAnim.MINE_ANIM_SPEED
	return true


func _mine_hit() -> void:
	var amount: int = MineSites.gold_per_hit(_mine_site)
	GameManager.gold += amount
	MineWorld.report_hit(get_tree(), int(_mine_site["index"])) ## dayanıklılık düşer, 0'da maden kırılır (bkz. mine_world.gd)
	## 2026-11-06: "+N altın" yazısı karakterin üstünde değil HUD altın çerçevesinin yanında çıkar (gold_gain_popup.gd).
	var palette: String = "ore_gray" if bool(_mine_site.get("gray", false)) else "ore_copper"
	PixelDrawScript.spawn_burst(get_tree().current_scene, _mine_point, palette, 7, 70.0, 0.35)
	if NetworkManager.is_multiplayer_active:
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "pixel_burst", _mine_point, {"palette": palette, "count": 7, "speed": 70.0, "life": 0.35})
	var sfx := AudioStreamPlayer2D.new()
	sfx.stream = MINE_SOUND
	sfx.volume_db = MINE_SOUND_DB
	sfx.pitch_scale = randf_range(0.95, 1.1)
	get_tree().current_scene.add_child(sfx)
	sfx.global_position = _mine_point
	sfx.finished.connect(sfx.queue_free)
	sfx.play()


## ---------- "Aksiyon" animasyonları: hasar (hurt), yemek (eat), yetenek (shrug/spellcast), okuma (read) ----------
## Hepsi klip ADI ile ağdan diğer istemcilere de gider (bkz. CharAnim üstündeki not) - karakterin SpriteFrames'inde
## ilgili klip yoksa sessizce hiçbir şey yapılmaz (eski LPC karakterlerde hurt_/eat_/read_/shrug_ yok).

## Kullanıcı talimatı (2026-09-22 güncel): hurt, karakter kalkansızken hasar alınca oynar ama SANİYEDE en fazla 1 kez (eskiden 2 sn).
const HURT_ANIM_MIN_INTERVAL_MSEC := 1000
var _last_hurt_anim_msec: int = -999999
## Dükkan / kart seçim ekranı açık mı (bkz. ReadingUiWatcher, set_reading_ui_active).
var _reading_ui_active: bool = false


func _play_action_anim(clip: String) -> void:
	## Golem formunda insan hâlinin aksiyon klipleri (hasar/yemek/yetenek pozu) oynamaz - form bitene kadar golem kalır.
	if _shaman_golem_active and not ShamanGolemMath.is_golem_anim(clip):
		return
	## anim.speed_scale sprite'ın PAYLAŞILAN özelliği: yürürken kalmış hız çarpanı süreleri (eat = 0.5 sn) bozmasın.
	anim.speed_scale = 1.0
	anim.play(clip)


func _cast_anim_name() -> String:
	if not is_instance_valid(anim):
		return ""
	return CharAnim.pick(anim.sprite_frames, CharAnim.cast_candidates(facing))


## Yetenek kullanımında oynayan klip (yeni setlerde shrug_<yön>, eskilerde spellcast_<yön> - bkz. CharAnim.
## CAST_PREFIXES). Odaklanarak kanal yapan yeteneklerde çağıran taraf bitince yeniden çağırarak döngüde tutar.
func _play_cast_animation() -> void:
	_notify_enchants_skill_used() ## efsun: "yetenek kullanınca" tetikleri (bkz. EFSUN SİSTEMİ bölümü)
	var clip: String = _cast_anim_name()
	if clip != "":
		_play_action_anim(clip)


func _play_hurt_animation() -> void:
	## Yarasa Formu'nda gövde zaten bat_* klibi: insan hasar pozu anlamsız (ve _update_animation hemen ezerdi).
	if _vampir_bat_form_active or not is_instance_valid(anim):
		return
	if is_stunned or _cc_flung: ## KK pozu (_play_cc_anim) sürüyor: tek seferlik hurt onu bir kare bölmesin
		return
	var now_msec: int = Time.get_ticks_msec()
	if now_msec - _last_hurt_anim_msec < HURT_ANIM_MIN_INTERVAL_MSEC:
		return
	var clip: String = CharAnim.pick(anim.sprite_frames, ["hurt_" + facing])
	if clip == "":
		return
	_last_hurt_anim_msec = now_msec
	_play_action_anim(clip)


## Yerden yemek alındığı AN (food_drop.gd, yerel oyuncu için) - eat_<yön> klibi (~0.5 sn) oynar.
func on_food_picked_up() -> void:
	if is_dead or is_downed or _vampir_bat_form_active or not is_instance_valid(anim):
		return
	var clip: String = CharAnim.pick(anim.sprite_frames, ["eat_" + facing])
	if clip != "":
		_play_action_anim(clip)


## Okuma pozunu oynatır; klip yoksa / karakter okuyamayacak durumdaysa false.
func _play_reading_anim() -> bool:
	## Golem formunda (Shaman R) okuma pozu yok - golem olduğu gibi kalır.
	if is_dead or is_downed or _vampir_bat_form_active or _shaman_golem_active or not is_instance_valid(anim):
		return false
	var read_name: String = "read_" + facing
	if not (anim.sprite_frames and anim.sprite_frames.has_animation(read_name)):
		return false
	if anim.animation != read_name or not anim.is_playing():
		anim.play(read_name)
	anim.speed_scale = 1.0
	return true


## Kullanıcı talimatı (2026-09-22): "read" en az 1 SANİYE görünmeli (ekran hemen kapansa bile pozun görülebilmesi için).
const READ_MIN_MSEC := 1000
## Kullanıcı isteği (2026-09-25): "kart seçim ekranı bittiğinde (animasyonlar vb dahil komple bittiğinde) karakter read
## animasyonunda 0.5 kalıp sonrasında normale dönerek hareket edebilsin" - ekran(lar) tamamen kapandıktan SONRA okuma pozu
## en az bu kadar daha sürer. READ_MIN_MSEC (kısa açılan dükkanlarda pozun görülebilmesi) hâlâ geçerli - ikisinden uzun
## olanı beklenir. 2026-09-26: bu kapanış sonrası süre yürümeyi artık ENGELLEMEZ (bkz. _reading_filter_input) - oyuncu
## dururken poz görünür, yürümeye başlarsa hemen biter.
const READ_AFTER_CLOSE_MSEC := 500
var _reading_started_msec: int = 0
var _reading_release_token: int = 0
## Okuma pozunu başlatan ekran(lar)dan en az biri hâlâ AÇIK mı. _reading_ui_active kapanış sonrası poz süresince de true
## kalır; yürüme kilidi yalnızca bu bayrağa bakar.
var _reading_screen_open: bool = false


## Hareket girdisini okuma pozuna göre süzer: ekran açıkken sıfır; ekran kapanmış ama poz sürüyorsa girdi olduğu gibi
## geçer ve yürüme başladığı an poz biter (yürüme/koşma klibi araya okuma klibi girmeden oynar).
func _reading_filter_input(input_direction: Vector2) -> Vector2:
	if not _reading_ui_active:
		return input_direction
	if _reading_screen_open:
		return Vector2.ZERO
	if input_direction.length() > 0.1:
		_reading_release_token += 1 ## bekleyen "bırak" zamanlayıcısı artık gereksiz
		_finish_reading()
	return input_direction


## ReadingUiWatcher'ın çağırdığı giriş: açık bir dükkan/kart seçim ekranı var (true) / hepsi kapandı (false).
## Kapanış istenince okuma pozu en az READ_MIN_MSEC boyunca sürer (duraklamada da çalışan bir zamanlayıcı bitirir).
func set_reading_ui_active(active: bool) -> void:
	_reading_screen_open = active
	if active:
		_reading_release_token += 1 ## bekleyen bir "bırak" varsa iptal (ekran art arda yeniden açıldı)
		if _reading_ui_active:
			return
		_reading_ui_active = true
		_reading_started_msec = Time.get_ticks_msec()
		if not is_instance_valid(anim) or not anim.sprite_frames:
			return
		## Level atlama/sandık/silah seçim ekranları get_tree().paused = true yapar: Player'ın _physics_process'i
		## (dolayısıyla _update_animation) çalışmaz VE AnimatedSprite2D duraklamada kare ilerletmez - klibi burada
		## doğrudan başlatıp sprite'ı duraklamadan muaf tutuyoruz ki ekran açık kaldığı sürece oynasın.
		if _play_reading_anim():
			anim.process_mode = Node.PROCESS_MODE_ALWAYS
		return
	if not _reading_ui_active:
		return
	var remaining_msec: int = maxi(READ_AFTER_CLOSE_MSEC, READ_MIN_MSEC - (Time.get_ticks_msec() - _reading_started_msec))
	if remaining_msec > 0 and is_inside_tree():
		_reading_release_token += 1
		var token: int = _reading_release_token
		get_tree().create_timer(float(remaining_msec) / 1000.0, true).timeout.connect(func() -> void:
			if is_instance_valid(self) and token == _reading_release_token:
				_finish_reading())
		return
	_finish_reading()


func _finish_reading() -> void:
	if not _reading_ui_active:
		return
	_reading_ui_active = false
	if not is_instance_valid(anim) or not anim.sprite_frames:
		return
	anim.process_mode = Node.PROCESS_MODE_INHERIT
	## Ekranlar kapandı ama duraklama sürüyor olabilir (çok oyunculuda diğerleri bekleniyor): bir sonraki
	## fizik karesi hemen gelmeyeceği için okuma klibi ekranda takılı kalmasın.
	if String(anim.animation).begins_with("read_"):
		var idle_name: String = "idle_" + facing
		if anim.sprite_frames.has_animation(idle_name):
			anim.play(idle_name)


## FireSound'un oyuncuya göre yerel konumu (ilk ateşte yakalanır) - kubbe halkasından ateşte silahın konumuna taşınıp sonra geri döner.
var _fire_sound_home: Vector2 = Vector2.INF


func _on_weapon_fired(_direction: Vector2, weapon: Node = null) -> void:
	if is_dead:
		return
	if _melee:
		## Yakın dövüş: karakter animasyonu oynatılmaz, ateş sesi de yok -
		## geri bildirim hedefteki savuruş efekti + pençe sesi (weapon.gd).
		return
	## Şovalye kubbesinde silah bariyerin DIŞ halkasından ateş eder (bkz. dome_weapon_ring.gd): ses de oradan çalar ki kubbenin
	## boğuk-ses halkasına (dome_sound_muffle.gd) düşüp içeridekilere boğuk gelsin.
	var rim_fire: bool = weapon != null and is_instance_valid(weapon) and weapon.has_method("is_on_dome_rim") and weapon.is_on_dome_rim()
	## Sürekli ışın (Yıldırım Asası) her tikte kendi vuruş sesini hedefte çalar ve yayınlar (fx_lightning_beam.gd, madde 294) - ortak ateş
	## sesi ne çalar ne yayınlanır (eskiden her tikte uğultunun altında duyulmayan fire.mp3 + ağa "weapon_sound").
	var beam_weapon: bool = weapon != null and is_instance_valid(weapon) and weapon.get("continuous_beam") == true
	if fire_sound and not beam_weapon:
		if _fire_sound_home == Vector2.INF:
			_fire_sound_home = fire_sound.position
		if rim_fire:
			fire_sound.global_position = (weapon as Node2D).global_position
		else:
			fire_sound.position = _fire_sound_home
		AudioBuses.route_rim_sound(fire_sound, rim_fire) ## halkadan ateş: kubbenin içindeki dinleyiciye sert boğuk (audio_buses.gd)
		fire_sound.pitch_scale = randf_range(0.92, 1.08)
		fire_sound.play()

	## Normal atışlarda animasyon oynatılmaz (büyü/savurma animasyonu yalnızca
	## F yeteneğinde) - sadece ufak bir ölçek zıplaması geri bildirimi.
	if anim:
		var tw := create_tween()
		tw.tween_property(anim, "scale", anim.scale * 1.12, 0.06)
		tw.tween_property(anim, "scale", char_base_anim_scale * _pet_size_mult, 0.08)
	
	# Broadcast fire sound to remote players
	if NetworkManager.is_multiplayer_active and not beam_weapon and fire_sound and fire_sound.stream and fire_sound.stream.resource_path != "":
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "weapon_sound", fire_sound.global_position if rim_fire else global_position, {
			"sound_path": fire_sound.stream.resource_path,
			"pitch": fire_sound.pitch_scale,
			"rim": rim_fire, ## alıcılar sesi bu konumda çalar (kubbe halkası, boğuk)
			## DÜZELTME: gerçek volume_db taşınmıyordu, katılımcılar bu silah
			## sesini her zaman 0dB (tam ses) duyuyordu (bkz. network_manager.gd
			## "weapon_sound" case'indeki yorum).
			"volume_db": fire_sound.volume_db,
		})


## SAKLANMA ÇALILIĞI durumu (0 değil / 1 saklı / 2 görülmüş; host belirler, bkz. hide_brush_manager.gd): sadece görsel - karakter sprite'ı soluklaşır.
## Hedeflemeyi C++ EnemyWorld.set_stealth yapar. `anim.self_modulate` kullanılır: modulate'ı vuruş/zehir/görünmezlik efektleri yazıyor.
var brush_state: int = 0
const BrushRingFxScript := preload("res://scripts/brush_ring_fx.gd")
var _brush_ring: Sprite2D = null


func set_brush_state(state: int) -> void:
	brush_state = state
	_apply_body_alpha() ## çalı saydamlığı x evcil Hayalet örtüsü solukluğu (madde 515)
	if overhead_bar != null:
		overhead_bar.set_brush_state(state) ## can barının üstünde saklı/görüldü simgesi (madde 275)
	## algı halkası (madde 283): sadece kendi ekranında, halkaya giren yaratık seni görür (brush_ring_fx.gd)
	if state != 0 and (_brush_ring == null or not is_instance_valid(_brush_ring)):
		_brush_ring = BrushRingFxScript.new()
		add_child(_brush_ring)
	if _brush_ring != null and is_instance_valid(_brush_ring):
		_brush_ring.show_state(state)


## Evcil Hayalet örtüsü (madde 515): karakter sprite'ı da soluklaşır. Çalı saydamlığıyla (brush_state) ÇARPILIR - ikisi aynı alana
## (anim.self_modulate.a) tek yerden yazılır, biri diğerini sıfırlamaz. Değeri hayalet sürer (hayalet_pet.gd: sahibin ekranında da kuklada da
## örtü görseliyle aynı anda yumuşak geçiş); Assasin görünmezliği kök modulate'te, vuruş/zehir anim.modulate'te - dokunulmaz.
var _pet_cover_fade: float = 1.0


func set_pet_cover_fade(f: float) -> void:
	_pet_cover_fade = clampf(f, 0.0, 1.0)
	_apply_body_alpha()


func get_pet_cover_fade() -> float:
	return _pet_cover_fade


func _apply_body_alpha() -> void:
	if anim != null:
		anim.self_modulate.a = HideBrushScript.alpha_for(brush_state) * _pet_cover_fade


## Büyücü "Yükseliş" (R1) havadayken de hedef alınamaz (yaratık hedeflemesi + C++ köprüsü bunu okur; uzak kukla extra["byc_fly"]).
## Kendi ekranının "görünmezken karartma" miktarı 0..1 (stealth_vision.gd her karede sorar, madde 533). Görünmezlik = Assasin E +
## Elara "Kaybolan Gölge" (is_invisible) + evcil Hayalet örtüsü; Büyücü "Yükseliş" havalanması (is_invisible_now kapsar) SAYILMAZ.
## Assasin odağında solmayla birlikte yavaşça açılır.
func stealth_vision_amount() -> float:
	if is_dead or is_downed:
		return 0.0
	if is_invisible or _ghost_cover_timer > 0.0:
		return 1.0
	return assasin_invis_focus_progress()


func is_invisible_now() -> bool:
	return is_invisible or is_buyucu_airborne() or _ghost_cover_timer > 0.0 ## evcil Hayalet örtüsü (madde 509)


## bkz. is_indoors üstündeki yorum - enemy.gd bunu is_invisible_now() ile AYNI
## desende okuyor.
func is_indoors_now() -> bool:
	return is_indoors


## Silahları (owned_weapon_nodes) VE Necromancer'ın aktif yaratıklarını
## (varsa) tamamen durdurup gizler/geri açar - "combat tamamen devre dışı"
## gerektiren her yerde (ev içi, seyyar satıcının güvenli bölgesi) ORTAK
## kullanılan tek nokta. Eskiden house_interior.gd'nin KENDİ private
## _set_combat_visuals_hidden() fonksiyonu vardı, buraya taşındı (aynı
## davranış, sadece paylaşılabilir hale getirildi - bkz. traveling_merchant.gd
## de bunu çağırıyor) ki iki ayrı yerde aynı döngü elle kopyalanıp biri
## güncellenirken diğeri unutulmasın. process_mode = DISABLED, o node'un
## (ve varsa alt Timer'larının) HİÇBİR şey yapmamasını (ateş etmeme, hareket
## etmeme, yaşam süresi tükenmeme) garantiler.
func set_combat_active(active: bool) -> void:
	var mode: ProcessMode = Node.PROCESS_MODE_INHERIT if active else Node.PROCESS_MODE_DISABLED
	for w in owned_weapon_nodes:
		if is_instance_valid(w):
			w.visible = active
			w.process_mode = mode
			## Kullanıcı bildirimi: "Yıldırım asasına sahipken market alanının
			## içine girince effekt çıkmaya devam ediyor ama hasar vermiyor" -
			## process_mode = DISABLED, weapon.gd'nin _process() döngüsünü
			## (ve içindeki _end_beam() çağrısını) tamamen durdurduğu için
			## zaten açık olan ışın FX'i (get_tree().current_scene altında,
			## bu node'dan bağımsız) sahipsiz kalıp sonsuza dek çalışmaya
			## devam ediyordu. Devre dışı bırakılan TEK ortak nokta burası
			## olduğundan ışını kapatmak da burada olmalı.
			if not active and w.get("continuous_beam") == true and w.has_method("_end_beam"):
				w._end_beam()
	if "_necro_active_pets" in self:
		for p in _necro_active_pets + _necro_army: ## Morgana savaşçı/okçuları + R ordusu
			if is_instance_valid(p):
				p.visible = active
				p.process_mode = mode


## Toplam can çalma şansı (kart + eşya + ruhani Adc + evrimler) - on_damage_dealt ve envanter/satıcı stat pencereleri AYNI değeri okur.
func get_total_lifesteal() -> float:
	return lifesteal_percent + spirit_lifesteal + _evo_lifesteal_bonus() + evo_hit_lifesteal + item_extra_lifesteal + _item_kan_damlasi_lifesteal()


## KALICI GELİŞTİRMELER (Ruh Mağazası, scripts/meta_upgrades.gd): her koşu başında bir kez, kart/eşya biriktiricilerine EKLENİR
## (kartlarla aynı alanlar - stat panelinde ve hesaplarda ayrıca bir şey gerekmez). Ücretsiz karıştırma, dükkan indirimi ve dirilme hakkı
## oyuncu dışında (GameManager/NetworkManager) uygulanır.
func _apply_meta_upgrades() -> void:
	if not MetaUpgrades.active():
		return
	pickup_range_percent += MetaUpgrades.bonus("pickup")
	damage_bonus += MetaUpgrades.bonus("attack")
	fire_rate_mult *= maxf(0.2, 1.0 - MetaUpgrades.bonus("atk_speed")) ## kartla aynı: aralık çarpanı
	heal_regen_card_bonus += MetaUpgrades.bonus("regen")
	max_health += MetaUpgrades.bonus("health")
	health = max_health
	health_changed.emit(health, max_health)
	lifesteal_percent += MetaUpgrades.bonus("lifesteal")
	speed_card_percent += MetaUpgrades.bonus("speed")
	shield_max_percent += MetaUpgrades.bonus("shield_amount")
	item_shield_regen_flat += MetaUpgrades.bonus("shield_regen")
	heal_shield_power += MetaUpgrades.bonus("heal_power")
	crit_chance_bonus = minf(1.0, crit_chance_bonus + MetaUpgrades.bonus("crit_chance"))
	crit_damage_bonus += MetaUpgrades.bonus("crit_damage")
	luck += MetaUpgrades.bonus("luck")
	shield_protection_bonus += MetaUpgrades.bonus("shield_protection") ## _recompute_shield_protection tavanda (%92) kırpar
	cooldown_reduction_percent += MetaUpgrades.bonus("cooldown") ## kullanımda COOLDOWN_REDUCTION_CAP'e kırpılır (get_cooldown_reduction)
	item_skill_shield_cost_reduction += MetaUpgrades.bonus("skill_cost")
	shield_pen_percent = minf(1.0, shield_pen_percent + MetaUpgrades.bonus("shield_pen"))
	## Ruh Ağacı'nın yeni statları (madde 888): kartla aynı alanlar (Sıvışma tavanı dodge_cap'te, XP tavanı GameManager.EXP_GAIN_CAP'te).
	dodge_chance += MetaUpgrades.bonus("dodge")
	weapon_range_bonus += MetaUpgrades.bonus("range")
	exp_gain_percent += MetaUpgrades.bonus("exp_gain")
	_apply_meta_tree_fx()


## ---------------------------------------------------------------- RUH AĞACI ÖZEL ETKİLERİ (madde 888)
## Değerler meta_upgrades.gd FX'ten (tek yer). Hepsi YEREL oyuncuda çalışır: hasar çarpanı + İlk Kan enemy.gd take_damage'da (vuran makine,
## ağ yönlendirmesinden önce) meta_tree_hit ile; öldürme etkileri on_enemy_killed + on_enemy_killed_remote'ta; kalkan / can etkileri
## take_damage / heal / yenilenme yollarında. Kalkan Patlaması'nın itme + sersemletmesi enemy API'siyle host'a kendiliğinden gider.
var _mt: Dictionary = {} ## alınmış özel etkiler (koşu başında bir kez okunur; her karede kayıt okunmasın)
var _meta_dmg_mult: float = 1.0 ## Ağır El / Seri El / Cam Top / Ruh Hasadı çarpımı
var _meta_rage_stacks: int = 0 ## Kızgınlık birikimi
var _meta_rage_until_msec: int = 0
var _meta_cheat_death_used: bool = false ## Ölümsüz İrade (koşu başına bir kez)
var _meta_shield_burst_ready_msec: int = 0 ## Kalkan Patlaması bekleme sonu
var _meta_breath_ready_msec: int = 0 ## İkinci Nefes bekleme sonu
var _meta_breath_left: float = 0.0 ## İkinci Nefes: kalan süre (sn)
var _meta_breath_rate: float = 0.0 ## İkinci Nefes: saniyede yenilenen can


func _mt_v(fx: String, key: String) -> float:
	return MetaUpgrades.fx_value(fx, key)


func _apply_meta_tree_fx() -> void:
	_mt.clear()
	for fx: String in MetaUpgrades.FX.keys():
		if MetaUpgrades.has_fx(fx):
			_mt[fx] = true
	if _mt.is_empty():
		return
	## Saldırı hızı (kalıcı): aralık çarpanı, kartla aynı alan
	if _mt.has("agir_el"):
		fire_rate_mult *= 1.0 + _mt_v("agir_el", "atk_speed")
	if _mt.has("seri_el"):
		fire_rate_mult *= maxf(0.2, 1.0 - _mt_v("seri_el", "atk_speed"))
	_meta_dmg_mult = 1.0
	if _mt.has("agir_el"):
		_meta_dmg_mult *= 1.0 + _mt_v("agir_el", "dmg")
	if _mt.has("seri_el"):
		_meta_dmg_mult *= 1.0 - _mt_v("seri_el", "dmg")
	if _mt.has("cam_top"):
		_meta_dmg_mult *= 1.0 + _mt_v("cam_top", "dmg")
	if _mt.has("ruh_hasadi"):
		_meta_dmg_mult *= 1.0 - _mt_v("ruh_hasadi", "dmg")
	## Koşu başı azami can (Dev artı / Cam Top eksi): sonraki kart/eşya canı düz eklenir
	var hp_mult: float = 1.0 + (_mt_v("dev", "hp") if _mt.has("dev") else 0.0) - (_mt_v("cam_top", "hp") if _mt.has("cam_top") else 0.0)
	if not is_equal_approx(hp_mult, 1.0):
		max_health = maxf(1.0, round(max_health * hp_mult))
		health = max_health
		health_changed.emit(health, max_health)
	if _mt.has("dev"):
		speed_card_percent -= _mt_v("dev", "speed")
	if _mt.has("kumarbaz"):
		luck += _mt_v("kumarbaz", "luck")
	if _mt.has("bilge"):
		exp_gain_percent += _mt_v("bilge", "exp")


## enemy.gd take_damage (vuran makine) çağırır: [yeni miktar, kritik mi]. target_full: hedefin canı tam mı (İlk Kan).
func meta_tree_hit(amount: float, is_crit: bool, target_full: bool) -> Array:
	if _mt.is_empty():
		return [amount, is_crit]
	var a: float = amount * _meta_dmg_mult
	if _mt.has("ruh_kilici") and item_shield_max > 0.0 and item_shield_hp >= item_shield_max * _mt_v("ruh_kilici", "shield"):
		a *= 1.0 + _mt_v("ruh_kilici", "dmg")
	if _mt.has("ilk_kan") and target_full and not is_crit:
		is_crit = true
		a *= ABILITY_BASE_CRIT_DAMAGE + crit_damage_bonus ## yeteneklerin kritik çarpanıyla aynı
	return [a, is_crit]


func _meta_tree_on_kill() -> void:
	if _mt.has("savas_kalkani") and item_shield_max > 0.0:
		item_shield_hp = minf(item_shield_max, item_shield_hp + _mt_v("savas_kalkani", "shield"))
		item_shield_changed.emit(item_shield_hp, item_shield_max)
	if _mt.has("kizginlik"):
		var now: int = Time.get_ticks_msec()
		if now >= _meta_rage_until_msec:
			_meta_rage_stacks = 0
		_meta_rage_stacks = mini(int(_mt_v("kizginlik", "stacks")), _meta_rage_stacks + 1)
		_meta_rage_until_msec = now + int(_mt_v("kizginlik", "time") * 1000.0)


## Kızgınlık: weapon.gd _effective_fire_wait her karede okur (enchant_haste_value içinden). Birikim yokken eksi.
func _meta_rage_haste() -> float:
	if not _mt.has("kizginlik"):
		return 0.0
	if Time.get_ticks_msec() >= _meta_rage_until_msec:
		return -_mt_v("kizginlik", "base")
	return float(_meta_rage_stacks) * _mt_v("kizginlik", "atk_speed")


## Mana Zırhı (-%40) ve Sabırlı Kalkan (3 sn hasarsız -> x2) kalkan yenilenme çarpanı.
func _meta_shield_regen_mult() -> float:
	var m: float = 1.0
	if _mt.has("mana_zirhi"):
		m *= 1.0 - _mt_v("mana_zirhi", "regen")
	if _mt.has("sabirli_kalkan") and float(Time.get_ticks_msec() - _last_damage_taken_at_msec) >= _mt_v("sabirli_kalkan", "delay") * 1000.0:
		m *= _mt_v("sabirli_kalkan", "mult")
	return m


## Hazine Avcısı: kill_gold.gd credit çağırır.
func meta_gold_mult() -> float:
	return 1.0 + _mt_v("hazine_avcisi", "gold") if _mt.has("hazine_avcisi") else 1.0


## Kana Susamış: can çalmayla gelen can çarpanı.
func _meta_lifesteal_mult() -> float:
	return _mt_v("kana_susamis", "mult") if _mt.has("kana_susamis") else 1.0


## Taşan Şifa: dolu cana gelen iyileşme kalkana (kalkan doluysa boşa gider).
func _meta_overheal(amount: float) -> void:
	if amount <= 0.0 or not _mt.has("tasan_sifa") or item_shield_max <= 0.0 or item_shield_hp >= item_shield_max:
		return
	item_shield_hp = minf(item_shield_max, item_shield_hp + amount)
	item_shield_changed.emit(item_shield_hp, item_shield_max)


## Kalkan Patlaması: kalkanı bitiren darbede yakındaki yaratıkları iter + sersemletir (enemy API istemciden host'a kendisi yönlendirir).
func _meta_shield_burst() -> void:
	if not _mt.has("kalkan_patlamasi") or Time.get_ticks_msec() < _meta_shield_burst_ready_msec:
		return
	_meta_shield_burst_ready_msec = Time.get_ticks_msec() + int(_mt_v("kalkan_patlamasi", "cd") * 1000.0)
	var r: float = _mt_v("kalkan_patlamasi", "radius")
	for e in Enemy.get_enemies_near(get_tree(), global_position, r):
		if not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		var dir: Vector2 = ((e as Node2D).global_position - global_position).normalized()
		if dir == Vector2.ZERO:
			dir = Vector2.RIGHT
		if e.has_method("apply_skill_push"):
			e.apply_skill_push(dir, _mt_v("kalkan_patlamasi", "push"))
		if e.has_method("apply_stun"):
			e.apply_stun(_mt_v("kalkan_patlamasi", "stun"))
	_spawn_floating_text(Loc.t("Kalkan Patlaması!"), Color(0.55, 0.75, 0.95), true)


## İkinci Nefes: can eşiğin altına inince süreli iyileşme başlar (_process_regen ilerletir).
func _meta_breath_check() -> void:
	if not _mt.has("ikinci_nefes") or is_dead or _meta_breath_left > 0.0 or Time.get_ticks_msec() < _meta_breath_ready_msec:
		return
	if health <= 0.0 or health >= max_health * _mt_v("ikinci_nefes", "hp"):
		return
	_meta_breath_ready_msec = Time.get_ticks_msec() + int(_mt_v("ikinci_nefes", "cd") * 1000.0)
	_meta_breath_left = _mt_v("ikinci_nefes", "time")
	_meta_breath_rate = max_health * _mt_v("ikinci_nefes", "heal") / maxf(0.1, _meta_breath_left)
	_spawn_floating_text(Loc.t("İkinci Nefes!"), Color(0.4, 0.9, 0.45), true)


## KARAKTERE ÖZEL BAŞLANGIÇ STATI (Characters.SIGNATURE_STATS, madde 677): Ruh Mağazası ile AYNI alanlara eklenir (stat paneli ve hesaplar
## kendiliğinden görür). MetaUpgrades.active()'e bağlı DEĞİL - karakterin parçası. discount / free_reroll / evo_reroll / revive GameManager'da.
func _apply_signature_stat() -> void:
	var sig: Dictionary = Characters.get_signature(GameManager.selected_char_id)
	if sig.is_empty():
		return
	var v: float = float(sig["value"])
	match str(sig["stat"]):
		"pickup":
			pickup_range_percent += v
		"atk_speed":
			fire_rate_mult *= maxf(0.2, 1.0 - v) ## kart / Ruh Mağazası ile aynı: aralık çarpanı
		"regen":
			heal_regen_card_bonus += v
		"lifesteal":
			lifesteal_percent += v
		"shield_amount":
			shield_max_percent += v
		"shield_regen":
			item_shield_regen_flat += v
		"heal_power":
			heal_shield_power += v
		"crit_chance":
			crit_chance_bonus = minf(1.0, crit_chance_bonus + v)
		"crit_damage":
			crit_damage_bonus += v
		"luck":
			luck += v
		"shield_protection":
			shield_protection_bonus += v
		"cooldown":
			cooldown_reduction_percent += v
		"skill_cost":
			item_skill_shield_cost_reduction += v
		"shield_pen":
			shield_pen_percent = minf(1.0, shield_pen_percent + v)


func get_pickup_range() -> float:
	## Hasat Çantası: +%10 toplama menzili (bkz. item_pickup_range_percent).
	return pickup_range * (1.0 + pickup_range_percent) * (1.0 + item_pickup_range_percent)


## XP küresi toplama menzili: Toplayıcı ruhanisi yalnız XP'ye +%40 (2v2'de +%20) ekler (madde 625, drop_attraction.gd _xp_ranges).
func get_xp_pickup_range() -> float:
	var r: float = get_pickup_range()
	if get_spirit_id() == SpiritualSkillsScript.TOPLAYICI and not is_safe_zone_frozen():
		r *= 1.0 + SpiritualSkillsScript.toplayici_range_bonus(GameModeScript.is_pvp())
	return r


## Genel can yenileme - player_pet.gd'nin heal()'i ile AYNI imza/desen
## (bkz. orada) - Öykü'nün Q/pasif yeteneklerinin "müttefik" hedefi ileride
## (multiplayer'da) BAŞKA BİR OYUNCU olursa (bugün sadece Matthew'in
## yaratığı "player_ally" grubunda) doğru çalışsın diye buraya da eklendi.
## quiet: yeşil sayı çıkmaz (kare kare akan iyileşme, ör. PvP takım üssü team_bases.gd - her karede sayı yağmasın).
func heal(amount: float, boost: bool = true, src: StringName = &"", quiet: bool = false) -> void:
	if is_dead or amount <= 0.0 or is_safe_zone_frozen(): ## güvenli alanda hiçbir kaynak can basmaz (madde 325)
		return
	## İyileştirme ve Kalkan Gücü (2026-10-02): bu oyuncunun kendi sağladığı can büyür; arkadaşın bastığı can
	## (NetworkManager.sync_ally_heal) zaten VERENİN gücüyle büyütülmüş gelir -> boost=false.
	if boost:
		amount *= heal_power_mult()
	## Can zaten doluyken (ör. Melek pasifinin her saniyelik tiki) boşuna sayı çıkmasın - kaster tarafı da
	## (remote_player.gd show_support_number) dolu hedefte göstermiyor, iki ekran tutarlı kalsın.
	var was_full: bool = health >= max_health
	var hp_before: float = health
	health = min(max_health, health + amount)
	health_changed.emit(health, max_health)
	_meta_overheal(hp_before + amount - max_health) ## Ruh Ağacı "Taşan Şifa": taşan can kalkana (madde 888)
	if src != &"": ## hasar istatistiği: yeteneğin gerçekten bastığı can (bkz. damage_stats.gd)
		BalanceLogScript.on_gain(String(src), health - hp_before, 0.0)
	if was_full or quiet or int(round(amount)) <= 0:
		return
	## DÜZELTME (kullanıcı bildirimi: "yerden yemek alınca verdiği can
	## görünmüyor üstümüzde") - remote_player.gd::heal() zaten can sayısını
	## floating text ile gösteriyordu, buradaki (yerel oyuncunun KENDİ) heal()
	## bunu hiç yapmıyordu. Multiplayer'da yemek alımı çoğunlukla bu fonksiyona
	## sync_food_heal RPC'siyle ulaşıyor (bkz. network_manager.gd), o RPC zaten
	## sadece iyileşen oyuncunun kendi client'ında çalıştığı için burada ek bir
	## ağ yayını gerekmiyor.
	_spawn_floating_text("%d" % int(round(amount)), Color(0.4, 0.9, 0.45), true)


## Genel kalkan yenileme - Öykü'nün TEMEL (E) yeteneğinin "müttefik" hedefi
## multiplayer'da başka bir oyuncu olursa diye (bkz. heal() üstündeki aynı
## gerekçe) - item_shield_max <= 0 ise (kalkan sahibi değilse) no-op.
## mirror: false SADECE Kalkan Bağı'nın kendi RPC'sinden gelen (zaten mirror'lanmış) bir artışı uygularken
## kullanılır (bkz. receive_kalkan_bagi_shield_delta) - aksi halde sonsuz "sen bana yansıt, ben sana yansıt"
## döngüsü olurdu. Her ZAMAN "true" olan normal çağrılarda (heal, pickup, regen vb.) bu artış Kalkan Bağı
## aktifse partnere de yansır (bkz. _kalkan_bagi_mirror).
func heal_shield(amount: float, mirror: bool = true, boost: bool = true, src: StringName = &"") -> void:
	if is_dead or amount <= 0.0 or item_shield_max <= 0.0 or is_safe_zone_frozen(): ## güvenli alanda hiçbir kaynak kalkan basmaz (madde 325)
		return
	if assasin_shield_locked():
		return ## Assasin Gölge Adımı görünmezliği: hiçbir kaynak (arkadaş, eşya, Kalkan Bağı) kalkanı dolduramaz (madde 774)
	## bkz. heal() - arkadaştan/Kalkan Bağı yansımasından gelen kalkan boost=false (verenin gücüyle gelir).
	if boost and mirror:
		amount *= heal_power_mult()
	var before: float = item_shield_hp
	item_shield_hp = min(item_shield_max, item_shield_hp + amount)
	item_shield_changed.emit(item_shield_hp, item_shield_max)
	if src != &"":
		BalanceLogScript.on_gain(String(src), 0.0, item_shield_hp - before)
	if mirror:
		_kalkan_bagi_mirror(item_shield_hp - before)


## Bir arkadaşın bize bastığı kalkanın mavi sayısı (bkz. network_manager.gd sync_ally_shield_heal) - heal_shield()'DEN
## ÖNCE çağrılır ki "zaten dolu" kontrolü doğru olsun. 1'in altındaki tikler birikir (remote_player.gd ile aynı kural).
var _received_shield_display_accum: float = 0.0

func show_received_shield_number(amount: float) -> void:
	if is_dead or amount <= 0.0 or item_shield_max <= 0.0 or item_shield_hp >= item_shield_max:
		return
	_received_shield_display_accum += amount
	if _received_shield_display_accum >= 1.0:
		var shown: int = int(_received_shield_display_accum)
		_received_shield_display_accum -= shown
		## Aynı anda gelen can sayısıyla (-30) üst üste binmesin diye biraz yukarıda.
		_spawn_floating_text("%d" % shown, Color(0.4, 0.7, 1.0), true, -46.0)


## Kullanıcı bildirimi: "Yaratıklara dokununca üst üste çok sayıda hasar
## alıyoruz bu hasar spamını düzelt" - kök neden: her yaratık KENDİ
## contact_interval'ını doğru uyguluyordu ama yaratıklar ARASINDA hiçbir
## ortak sınır yoktu, bu yüzden bir kalabalığın ortasında 3-4 farklı
## yaratıktan gelen hasar aynı 1-2 karede üst üste binip "spam" hissi
## veriyordu. Bu türdeki oyunlarda yaygın, standart bir "isabet sonrası
## kısa dokunulmazlık" penceresi - SADECE gerçekten işleyen (bloklanmamış)
## bir hasardan SONRA sayaç sıfırlanır, bloklanan denemeler pencereyi
## UZATMAZ (aksi halde sürekli dokunan bir kalabalık oyuncuyu kalıcı
## dokunulmaz yapardı - istenen bu değil, sadece aynı anlık patlamayı
## engellemek).
var _last_damage_taken_at_msec: int = -999999
const CONTACT_DAMAGE_IFRAME_MS := 150

const FxBloodSplatterScene := preload("res://scenes/fx_blood_splatter.tscn")

## ---------- Yaratık yeteneklerinin özel hasarı (kullanıcı isteği 2026-09-24, bkz. enemy_abilities.gd) ----------
## Host'taki yetkili lazer/diken/asit/ateş topu isabeti buraya gelir (uzak oyuncuya remote_player.gd ->
## NetworkManager.forward_special_damage_to_peer ile). Türe özel kurallar:
##   "laser"    - Röntgen: "kalkanlara normal hasarlarının 2 katı kadar hasar verir" (_special_dmg_shield_mult = 2)
##   "fireball" - İblis: normal hasar + isabet ettiyse (sıvışma/ev içi vb. değilse) 3 sn yanma (apply_enemy_burn)
##   "burn"     - yanma tiki: 150ms dokunulmazlık kilidine ve sıvışmaya TABİ DEĞİL (sürekli hasar)
##   "thorns"/"acid" - normal hasar kuralları.
const ENEMY_LASER_SHIELD_MULT := 2.0
const ENEMY_BURN_DURATION := 3.0
const DEMON_BURN_DPS := 50.0 ## x0,8 kesintisi iptal edildi (40 -> 50). ## Uçan Şeytan (FİNAL) ateş topu yanması: "yakarak her saniye 50 hasar"; 2026-10-11: x0,8 (kullanıcı: "tüm yaratıkların hasarını %20 azalt"), 50 -> 40
const ENEMY_BURN_DPS_RATIO := 0.25 ## saniyede ateş topu isabet hasarının %25'i (3 sn = isabetin %75'i kadar ek hasar)
const ENEMY_BURN_TICK := 0.5
const FxEnemyBurnScene := preload("res://scenes/fx_enemy_burn_status.tscn")
var _special_dmg_shield_mult: float = 1.0
var _special_dmg_is_dot: bool = false
var _special_dmg_kind: String = "" ## take_special_damage süresince yetenek türü (menzilli kalkan darbesi, madde 572)
## Üç Kardeş (kardes_boss.gd) durum etkileri: Büyü Kardeş buzu %40 / 2,5 sn yavaşlatır (apply_pvp_slow kanalı), yıldırım 0,35 sn sersemletir.
const KARDES_FROST_SLOW := 0.4
const KARDES_FROST_TIME := 2.5
const KARDES_SHOCK_STUN := 0.35
var _enemy_burn_timer: float = 0.0
var _enemy_burn_dps: float = 0.0
var _enemy_burn_tick_timer: float = 0.0
var _enemy_burn_fx: Node = null


func take_special_damage(amount: float, source: Node2D, kind: String) -> void:
	## Yetenek evrimi Talon "Kalkan Çemberi": salvo sürerken yaratıkların yetenek atışları (Röntgen lazeri, İblis ateş topu)
	## çemberde söner - ateş topu enemy_fireball.gd'de zaten çembere değince patlar, anlık lazer burada yok sayılır.
	if (kind == "laser" or kind == "fireball") and get_talon_ward_radius() > 0.0:
		return
	## Medusa (madde 682): bakış isabet ettiği AN ona doğru yürüyor muydun (taşlaşma) yoksa değil miydin (yavaşlama) - hasardan ÖNCE okunur.
	## Yılan Kırbacı / ısırığı taşlaşmış oyuncuya x2 ("taş kırılması").
	var gaze_toward: bool = kind == "medusa_gaze" and _moving_toward(source)
	if kind == "medusa_snake" and _petrify_left > 0.0:
		amount *= MEDUSA_SHATTER_MULT
	var before: float = health + item_shield_hp
	_special_dmg_shield_mult = ENEMY_LASER_SHIELD_MULT if kind == "laser" else 1.0
	## Asit gölü de SÜREKLİ hasar (bkz. enemy_acid_pool.gd TICK_INTERVAL notu): sıyrılma/temas kilidi tikleri yutmasın.
	_special_dmg_is_dot = kind == "burn" or kind == "acid" or kind == "bleed" or kind == "poison"
	BalanceLogScript.set_taken_kind(kind) ## balans kaydı: yaratık YETENEĞİ hasarı temastan ayrı sayılır ("agac:thorns", madde 422)
	_special_dmg_kind = kind
	take_damage(amount, source)
	_special_dmg_kind = ""
	BalanceLogScript.set_taken_kind("")
	_special_dmg_shield_mult = 1.0
	_special_dmg_is_dot = false
	if kind == "fireball" and not is_dead and health + item_shield_hp < before:
		apply_enemy_burn(amount * ENEMY_BURN_DPS_RATIO)
	if (kind == "firenova" or kind == "ember") and not is_dead and health + item_shield_hp < before:
		apply_enemy_burn(amount * ENEMY_BURN_DPS_RATIO) ## Ateş Pelte "Alev Halkası" (madde 575) + İblis 2 "Kor Yağmuru" (madde 597): ateş topu gibi 3 sn yanma
	if kind == "demonfire" and not is_dead and health + item_shield_hp < before:
		apply_enemy_burn(DEMON_BURN_DPS) ## Uçan Şeytan ateş topu: patlama hasarı + yakarak saniyede 50
	if kind == "bat_bite" and not is_dead and health + item_shield_hp < before:
		apply_enemy_bleed(ENEMY_BLEED_DPS)
	if kind == "minotaur" and not is_dead and health + item_shield_hp < before:
		_minotaur_hit_msec = Time.get_ticks_msec() ## hasar gerçekten işlendi: hemen ardından gelen savrulma (apply_boss_fling) geçerli
	## ÜÇ KARDEŞ (kardes_boss.gd): kılıç kanatır (Kasırga ayrıca savurur), buz yavaşlatır, yıldırım kısa sersemletir
	if (kind == "kardes_cut" or kind == "kardes_spin") and not is_dead and health + item_shield_hp < before:
		apply_enemy_bleed(ENEMY_BLEED_DPS)
		if kind == "kardes_spin":
			_minotaur_hit_msec = Time.get_ticks_msec() ## Kasırga savurması (kardes_zone.gd _fling -> apply_boss_fling) geçerli
	if kind == "kardes_frost" and not is_dead and health + item_shield_hp < before:
		apply_pvp_slow(KARDES_FROST_SLOW, KARDES_FROST_TIME)
	if kind == "kardes_shock" and not is_dead and health + item_shield_hp < before:
		apply_stun(KARDES_SHOCK_STUN)
	if ENEMY_POISON_BY_KIND.has(kind) and not is_dead and health + item_shield_hp < before:
		apply_enemy_poison(float(ENEMY_POISON_BY_KIND[kind])) ## Zehirli Gonca / Filiz / Medusa (madde 682)
	if kind == "medusa_gaze" and not is_dead and health + item_shield_hp < before:
		if gaze_toward:
			apply_petrify(MEDUSA_PETRIFY_TIME)
		else:
			apply_stone_slow(MEDUSA_SLOW_PCT, MEDUSA_SLOW_TIME)


## ---------- Yaratık zehri + Medusa'nın taşlaşması (madde 682, 2026-11-14) ----------
## ZEHİR: kanama gibi (süre tazelenir, hasar yığılmaz, en güçlüsü kalır) ENEMY_POISON_DURATION sn; kaynağına göre saniyede ENEMY_POISON_BY_KIND.
## Kullanıcı (Zehirli Gonca): "bitkiler yaklaşınca saldırıp ısırsın ve zehirlesin".
const ENEMY_POISON_DURATION := 4.0
const ENEMY_POISON_TICK := 0.5
const ENEMY_POISON_BY_KIND := {"gonca_bite": 10.0, "gonca_seed": 10.0, "gonca_ring": 14.0, "medusa_snake": 30.0}
var _enemy_poison_timer: float = 0.0
var _enemy_poison_dps: float = 0.0
var _enemy_poison_tick_timer: float = 0.0

## MEDUSA BAKIŞI (kullanıcı: "ona doğru yürürken isabet ederse 2 saniyeliğine taşlaşırsın ve hiçbirşey yapamazsın, ona doğru koşmuyorken isabet ederse
## 2 saniyeliğine %30 yavaşlarsın"). "Ona doğru" = hızın MEDUSA_MOVE_EPS'ten büyük ve yönü Medusa'ya MEDUSA_TOWARD_DOT'tan (~70°) yakın. Karar vurulan
## oyuncunun KENDİ makinesinde (hasar RPC'si buraya gelir, kendi hızını bilir). Taşlaşma = sersemlik (apply_stun: yürüme / yetenek / silah yok) +
## ayakta donmuş taş poz (_play_cc_anim) + gri taş kabuğu (fx_petrify, herkese yayın). Yavaşlama PvP yavaşlatma kanalından (_pvp_slow_mult).
const MEDUSA_PETRIFY_TIME := 2.0
const MEDUSA_SLOW_PCT := 0.3
const MEDUSA_SLOW_TIME := 2.0
const MEDUSA_TOWARD_DOT := 0.35
const MEDUSA_MOVE_EPS := 20.0
const MEDUSA_SHATTER_MULT := 2.0
const FxPetrifyScene := preload("res://scenes/fx_petrify.tscn")
var _petrify_left: float = 0.0
var _stone_slow_left: float = 0.0


func apply_enemy_poison(dps: float) -> void:
	if dps <= 0.0 or is_dead or in_limbo:
		return
	_enemy_poison_dps = maxf(_enemy_poison_dps if _enemy_poison_timer > 0.0 else 0.0, dps)
	_enemy_poison_timer = ENEMY_POISON_DURATION
	if _enemy_poison_tick_timer <= 0.0:
		_enemy_poison_tick_timer = ENEMY_POISON_TICK


func _process_enemy_poison(delta: float) -> void:
	if _enemy_poison_timer <= 0.0:
		return
	if is_dead:
		_enemy_poison_timer = 0.0
		return
	_enemy_poison_timer -= delta
	_enemy_poison_tick_timer -= delta
	if _enemy_poison_tick_timer <= 0.0:
		_enemy_poison_tick_timer += ENEMY_POISON_TICK
		take_special_damage(_enemy_poison_dps * ENEMY_POISON_TICK, null, "poison")
	if _enemy_poison_timer <= 0.0:
		_enemy_poison_dps = 0.0
		_enemy_poison_tick_timer = 0.0


## Oyuncu `source`a doğru yürüyor mu (Medusa bakışı)? Kaynak yoksa hayır (yavaşlama).
func _moving_toward(source: Node2D) -> bool:
	if source == null or not is_instance_valid(source):
		return false
	if velocity.length() <= MEDUSA_MOVE_EPS:
		return false
	var to_src: Vector2 = source.global_position - global_position
	if to_src.length() < 1.0:
		return true
	return velocity.normalized().dot(to_src.normalized()) >= MEDUSA_TOWARD_DOT


func apply_petrify(duration: float) -> void:
	if is_dead or is_downed or duration <= 0.0 or in_limbo or _ghost_cover_timer > 0.0:
		return
	apply_stun(duration)
	_petrify_left = maxf(_petrify_left, duration)
	_play_and_broadcast_skill_fx(FxPetrifyScene, {"duration": duration, "mode": 0})


func apply_stone_slow(pct: float, duration: float) -> void:
	if is_dead or is_downed or duration <= 0.0 or in_limbo or _ghost_cover_timer > 0.0:
		return
	apply_pvp_slow(pct, duration)
	_stone_slow_left = maxf(_stone_slow_left, duration)
	_play_and_broadcast_skill_fx(FxPetrifyScene, {"duration": duration, "mode": 1})


## KANAMA (2026-10-09, Balkabağı Kafa'nın yarasaları: "ısırınca kanama bırakarak her saniye 5 hasar verir"): ısırık isabet ettiyse ENEMY_BLEED_DURATION sn boyunca saniyede
## ENEMY_BLEED_DPS sürekli hasar (dokunulmazlık kilidine tabi değil, sıvışmaya bakmaz - yanma gibi). Yeniden ısırılınca süre tazelenir, hasar yığılmaz.
const ENEMY_BLEED_DURATION := 4.0
const ENEMY_BLEED_DPS := 10.0 ## x0,8 kesintisi iptal edildi (8 -> 10). ## 2026-10-11: x0,8 (kullanıcı: "tüm yaratıkların hasarını %20 azalt"), 10 -> 8. 2026-10-10: 5 -> 10 (kullanıcı: "balkabağı bossunun hasarını 2 kat arttır")
const ENEMY_BLEED_TICK := 0.5
var _enemy_bleed_timer: float = 0.0
var _enemy_bleed_dps: float = 0.0
var _enemy_bleed_tick_timer: float = 0.0


func apply_enemy_bleed(dps: float) -> void:
	if dps <= 0.0 or is_dead:
		return
	_enemy_bleed_dps = maxf(_enemy_bleed_dps if _enemy_bleed_timer > 0.0 else 0.0, dps)
	_enemy_bleed_timer = ENEMY_BLEED_DURATION
	if _enemy_bleed_tick_timer <= 0.0:
		_enemy_bleed_tick_timer = ENEMY_BLEED_TICK


func _process_enemy_bleed(delta: float) -> void:
	if _enemy_bleed_timer <= 0.0:
		return
	if is_dead:
		_enemy_bleed_timer = 0.0
		return
	_enemy_bleed_timer -= delta
	_enemy_bleed_tick_timer -= delta
	if _enemy_bleed_tick_timer <= 0.0:
		_enemy_bleed_tick_timer += ENEMY_BLEED_TICK
		take_special_damage(_enemy_bleed_dps * ENEMY_BLEED_TICK, null, "bleed")
	if _enemy_bleed_timer <= 0.0:
		_enemy_bleed_dps = 0.0
		_enemy_bleed_tick_timer = 0.0


func apply_enemy_burn(dps: float) -> void:
	if dps <= 0.0 or is_dead or in_limbo:
		return
	_enemy_burn_dps = maxf(_enemy_burn_dps if _enemy_burn_timer > 0.0 else 0.0, dps)
	_enemy_burn_timer = ENEMY_BURN_DURATION
	if _enemy_burn_tick_timer <= 0.0:
		_enemy_burn_tick_timer = ENEMY_BURN_TICK
	if is_instance_valid(_enemy_burn_fx):
		_enemy_burn_fx.call("refresh")
	else:
		_enemy_burn_fx = _play_and_broadcast_skill_fx(FxEnemyBurnScene)


func _process_enemy_burn(delta: float) -> void:
	if _enemy_burn_timer <= 0.0:
		return
	_enemy_burn_timer -= delta
	_enemy_burn_tick_timer -= delta
	if _enemy_burn_tick_timer <= 0.0:
		_enemy_burn_tick_timer += ENEMY_BURN_TICK
		if not is_dead:
			take_special_damage(_enemy_burn_dps * ENEMY_BURN_TICK, null, "burn")
	if _enemy_burn_timer <= 0.0:
		_enemy_burn_dps = 0.0
		_enemy_burn_tick_timer = 0.0
const FxOakleyLeafBarrierScene := preload("res://scenes/fx_oakley_leaf_barrier.tscn")
const FxOakleyWardCastScene := preload("res://scenes/fx_oakley_ward_cast.tscn")

## Koruma Bariyeri ile bir dosttan Şovalye'ye aktarılan hasar (network_manager.gd sync_redirected_damage): normal take_damage yolundan (kalkan,
## hasar azaltma) geçer AMA temas kilidine (CONTACT_DAMAGE_IFRAME_MS) ve sıyrılmaya takılmaz - eskiden kilit aynı anda gelen aktarımların çoğunu yutuyordu.
## Shift ipucu "BU OYUNDA" (damage_stats.gd): güçlendirme yetenekleri açıkken verilen hasar penceresi (BalanceLog.set_window).
func _update_balance_windows() -> void:
	BalanceLogScript.set_window("s:elara_gercek_hasar", elara_true_damage_active, true)
	BalanceLogScript.set_window("s:elara_cift_tetik", elara_double_fire_active, true)
	BalanceLogScript.set_window("s:talon_spin", _talon_weapon_salvo_active, true)
	BalanceLogScript.set_window("s:talon_ayna", _talon_mirror_form_active, true)
	BalanceLogScript.set_window("s:assasin_pasif", assasin_passive_active(), false)
	## madde 531: ruhani Adc (10 sn güçlenme), evcil Minik Cadı büyüsü, Hadime hayalet hâli = etki sürerken verilen hasar
	BalanceLogScript.set_window("s:ruhani_adc", spirit_state == "active" and get_spirit_id() == SpiritualSkillsScript.ADC, false)
	BalanceLogScript.set_window("s:evcil_slime", _slime_buff_timer > 0.0, false)
	BalanceLogScript.set_window("s:hadime_pasif", _hadime_ghost_active, false)


## Shift ipucu "BU OYUNDA": sıyrılan isabeti, yetenek kaynaklı sıvışma paylarına oranla o yeteneklere yazar (stat sıvışması sayılmaz).
func _note_skill_dodge(amount: float, stat_dodge: float) -> void:
	var parts := {"s:elara_sivisma": _current_elara_evasion_dodge(), "s:assasin_dash2": _assasin_evade_dodge(), "s:cadi_supurge": _cadi_ride_dodge()}
	var total: float = stat_dodge
	for k in parts:
		total += float(parts[k])
	if total <= 0.0:
		return
	for k in parts:
		if float(parts[k]) > 0.0:
			BalanceLogScript.on_prevented(k, amount * float(parts[k]) / total)


## Şovalye canı %25'in altındaysa dostlarından hasar emmez (kullanıcı 2026-11-14: E kendi kendini öldürüyordu).
const SOVALYE_E_MIN_HP_RATIO := 0.25


func take_redirected_damage(amount: float) -> void:
	if max_health > 0.0 and health / max_health < SOVALYE_E_MIN_HP_RATIO:
		return
	BalanceLogScript.on_util("s:sovalye_bariyer", "ally", amount) ## Shift ipucu "BU OYUNDA": dostlardan üstlenilen hasar
	var was_dot: bool = _special_dmg_is_dot
	_special_dmg_is_dot = true
	_skip_early_softening = true ## dostta zaten yumuşatıldı (madde 854)
	take_damage(amount, null)
	_skip_early_softening = false
	_special_dmg_is_dot = was_dot


var _skip_early_softening: bool = false


## PvPvE (Aşama 2, madde 615): rakip oyuncudan gelen hasar (PvpNet._rpc_hit doğruladı, tek vuruş tavanı uygulandı). Normal take_damage yolundan
## (kalkan, hasar azaltma, dokunulmazlıklar) geçer; temas kilidine (CONTACT_DAMAGE_IFRAME_MS) takılmaz - silah vuruşları 150 ms'den sık.
## Son vuran oyuncu (öldürme ödülü / bildirimi sonraki aşamada) burada saklanır.
const PvpRulesScript := preload("res://scripts/pvp/pvp_rules.gd")
const PvpNetScript := preload("res://scripts/pvp/pvp_net.gd")
const GameModeScript := preload("res://scripts/pvp/game_mode.gd")
const TeamsScript := preload("res://scripts/pvp/teams.gd")
var last_pvp_attacker_peer: int = 0
var last_pvp_hit_msec: int = -100000


func take_pvp_damage(amount: float, attacker_peer: int, _is_crit: bool = false) -> void:
	if amount <= 0.0:
		return
	last_pvp_attacker_peer = attacker_peer
	last_pvp_hit_msec = Time.get_ticks_msec()
	if _toplayici_pull_left > 0.0: ## Toplayıcı: çekiş sırasında rakipten hasar -> kristaller düştüğü yerde kalır (madde 625)
		_toplayici_pull_left = 0.0
		NetworkManager.toplayici_cancel_local()
	var was_dot: bool = _special_dmg_is_dot
	_special_dmg_is_dot = true
	_skip_early_softening = true ## rakip oyuncu hasarı yumuşatılmaz (madde 854)
	take_damage(amount, null)
	_skip_early_softening = false
	_special_dmg_is_dot = was_dot


func take_damage(amount: float, source: Node2D = null) -> void:
	if is_dead or in_limbo or GameManager.run_surrendered: ## ruh hâli: dokunulmaz (madde 438); teslimden sonra da (madde 540)
		return
	amount *= Enemy.damage_mult_of(source) ## Gökkuşağı Asası: zayıflatılmış boss/elit az vurur (madde 306; take_special_damage de buradan geçer)
	if not _skip_early_softening:
		amount *= GameManager.early_damage_mult() ## madde 854
	## Debug modu (bkz. GameManager.debug_immortal notu) - sadece BU istemcinin kendi oyuncusu.
	if GameManager.debug_immortal:
		return
	## Zaman Kıran (eşya): tetiklenince 1 sn ölümsüz.
	if _item_invuln_timer > 0.0:
		return
	## Ruhani Yetenek "Can": 3sn boyunca hasar görmez (bkz. apply_spirit_can_buff).
	if _spirit_invuln_timer > 0.0:
		return
	if Time.get_ticks_msec() < _enchant_invuln_until_msec:
		return
	## Yaratık yeteneklerinin sürekli hasarı (yanma tikleri, bkz. take_special_damage) bu kilide TABİ DEĞİL ve kilidi
	## de tazelemez - aksi halde her tik bir temas vuruşunu yutar ya da tersi olurdu.
	if not _special_dmg_is_dot:
		var _now_damage_msec: int = Time.get_ticks_msec()
		if _now_damage_msec - _last_damage_taken_at_msec < CONTACT_DAMAGE_IFRAME_MS:
			return
		_last_damage_taken_at_msec = _now_damage_msec
	## Ev içindeyken ek güvenlik: normalde yaratıklar zaten indoors oyuncuyu
	## hiç hedeflemiyor (bkz. enemy.gd), ama başka bir hasar kaynağı
	## (ör. çoktan atılmış bir mermi) yine de buraya ulaşırsa tamamen yok say.
	if is_indoors:
		return
	## bkz. is_indoors üstündeki AYNI güvenlik notu - seyyar satıcının güvenli
	## bölgesindeyken de (bkz. is_in_merchant_zone üstündeki yorum) hiçbir
	## hasar işlenmemeli.
	if is_in_merchant_zone:
		return
	## DÜZELTME (kullanıcı bildirimi: "assasin çocuk görünmez olunca
	## yaratıklar onu görebiliyor ve hasar verebiliyor hala") - enemy.gd
	## normalde görünmez oyuncuyu hiç HEDEFLEMİYOR (bkz. _find_closest_
	## target_player/_physics_process player_is_invisible kontrolü), ama
	## zaten fırlatılmış bir mermi/homing saldırı (bkz. enemy_projectile.gd
	## "asla ıskalamaz" notu) ya da hedefleme kararı hasar isabet etmeden
	## HEMEN ÖNCE görünmezliğe geçiş gibi bir yarış durumu yine de buraya
	## ulaşabiliyordu. is_indoors/is_in_merchant_zone ile AYNI güvenlik
	## deseni: hasar kaynağı ne olursa olsun (temas/mermi/yetenek fark
	## etmeksizin) görünmezken hiçbir hasar işlenmemeli.
	## Evcil Hayalet örtüsü (madde 509): görünmez + dokunulmaz - zaten atılmış mermi / sürekli hasar dahil hiçbir şey işlemez.
	if _ghost_cover_timer > 0.0:
		BalanceLogScript.on_prevented("s:evcil_hayalet", amount) ## evcil yuvası ipucu: engellenen hasar
		return
	if is_invisible:
		## Shift ipucu "BU OYUNDA" (damage_stats.gd): görünmezlikte gelen isabet = engellenen hasar (Assasin E / Elara Q finali).
		BalanceLogScript.on_prevented("s:elara_sivisma" if _evo_elara_invis_timer > 0.0 else "s:assasin_gorunmez", amount)
		return
	## Büyücü "Yükseliş" (R1): Meteor kanalı boyunca havada - zaten atılmış mermi/alan hasarı da işlenmez.
	if is_buyucu_airborne():
		BalanceLogScript.on_prevented("s:buyucu_meteor", amount)
		return
	if is_assasin_dashing:
		BalanceLogScript.on_prevented("s:assasin_dash", amount) ## Gölge Hücumu (R) boyunca dokunulmaz
		return
	## Matthew "Şimşek Hücumu" (Q, madde 781): atılış + dönüş boyunca dokunulmaz (kullanıcı seçimi).
	if _matthew_q_dashing:
		BalanceLogScript.on_prevented("s:matthew_simsek_hucumu", amount)
		return
	## Matthew "Elektrik Topu" (E): form boyunca dokunulmaz (sürekli hasar dahil hiçbir şey işlemez).
	if _matthew_ball_active:
		BalanceLogScript.on_prevented("s:matthew_elektrik_topu", amount)
		return
	if is_revive_invulnerable:
		return
	## Evrim "Hayalet Hamle" (Talon Q finali): hamle boyunca %100 sıvışma - sınırı aşar, sürekli hasar dahil hiçbir şey işlemez.
	if _evo_talon_ghost_dash:
		if not _special_dmg_is_dot:
			_spawn_floating_text("SIYRILDI", Color(0.7, 0.95, 1.0))
		BalanceLogScript.on_prevented("s:talon_dash", amount)
		return
	## Maç istatistik ekranı (bkz. E7/oyun sonu istatistik ekranı): burası
	## gerçekten "tanklanan" (kaçınılmayan/geçersiz sayılmayan) her isabetin
	## tek toplandığı yer - kalkan tamamen yutsa da (aşağıdaki is_shielded
	## dalı) bu bir gelen hasarı savuşturmaktır, takım adına "tanklamak"
	## sayılır.
	match_damage_taken += amount
	BalanceLogScript.on_taken(amount, source)
	## Kamera sarsıntısı (kullanıcı isteği 2026-10-05): maks canın %12'sini aşan ağır tek vuruş; sürekli hasar (yanma/asit) hariç.
	if not _special_dmg_is_dot and max_health > 0.0 and amount / max_health >= 0.12:
		CameraShakeScript.add_limited("hit_heavy", clampf(0.2 + amount / max_health * 0.8, 0.25, 0.55), 0.25)
	## Oakley'nin Koruyucu Büyü'sü (skill3 id 39, bkz. _skill_oakley_bond/
	## _apply_oakley_bond_to_target) - kullanıcı isteği: "kişi her hasar
	## aldığında oakley'in saldırı gücünün %10'u kadar can yeniler ve aynı
	## şekilde her hasar aldığında oakley'in saldırı gücünün %5'i kadar
	## kalkan yeniler ayrıca dost birey bu esnada %20 hasar azaltma
	## kazanır". "Her hasar aldığında" - is_shielded/kalkan havuzu bu isabeti
	## SONRADAN tamamen emse BİLE (yani cana hiç işlemese bile) yine de bir
	## "hasar alma" anı sayılır, bu yüzden burada, TÜM aşağıdaki emilim/
	## azaltma mantığından ÖNCE işleniyor - hem heal/kalkan proc'u hem de
	## %20 azaltma (ham "amount" üzerinden, aşağıdaki HER mitigasyon
	## katmanından önce) buradan geçer.
	## Vampir Çocuk'un Yarasa Formu: form aktifken gelen HER hasar %80 azalır (kalkan/dodge
	## katmanlarından ÖNCE, ham miktar üzerinden - Oakley'nin Koruyucu Büyü'sü ile aynı yer).
	## 2026-09-28: hasar azaltma temel formdan çıktı - SADECE "Gölge Kanatlar" evrimiyle (%70).
	if _vampir_bat_form_active and has_evo("vampir_e1"):
		BalanceLogScript.on_prevented("s:vampir_yarasa_temas", amount * (1.0 - EVO_VAMPIR_BAT_DAMAGE_TAKEN_MULT))
		amount *= EVO_VAMPIR_BAT_DAMAGE_TAKEN_MULT
	amount *= enchant_damage_taken_mult() ## efsun kısa hasar azaltma (Topuz Ağır Darbe V)
	if _low_hp_passive_active():
		BalanceLogScript.on_prevented("s:sovalye_pasif", amount * low_hp_damage_reduction) ## Shift ipucu "BU OYUNDA" (damage_stats.gd)
		amount *= 1.0 - low_hp_damage_reduction ## Şovalye pasifi: canı eşiğin altındayken %20 az hasar
	## Yetenek evrimlerinin hasar azaltmaları (Şovalye "Sağlam Duruş", Melek "Kutsal Zırh" dost buff'ı) - bkz. _evo_damage_taken_mult.
	amount *= _evo_damage_taken_mult()
	## Shaman Elemental Golem formu (R): %40 hasar azaltma (bkz. shaman_golem_math.gd DAMAGE_TAKEN_MULT).
	if _shaman_golem_active:
		var golem_mult: float = ShamanGolemMath.damage_taken_mult(has_evo("shaman_r1"))
		BalanceLogScript.on_prevented("s:shaman_golem_alan", amount * (1.0 - golem_mult))
		amount *= golem_mult
	if oakley_bond_active:
		## Kalkanı olan kişi her hasar aldığında üstünde yeşil parçalar çıkar (kullanıcı isteği, fx_oakley_leaf_barrier.gd).
		if is_instance_valid(_oakley_leaf_fx) and _oakley_leaf_fx.has_method("hit"):
			_oakley_leaf_fx.hit()
		amount *= (1.0 - oakley_bond_damage_reduction)
		if oakley_bond_heal_per_hit > 0.0 and health < max_health:
			health = min(max_health, health + oakley_bond_heal_per_hit)
			health_changed.emit(health, max_health)
		if oakley_bond_shield_per_hit > 0.0 and item_shield_max > 0.0:
			heal_shield(oakley_bond_shield_per_hit)
	if is_shielded:
		## Kalkan hasarı tamamen yuttu: baloncukta hasarın geldiği yönde
		## ekstra parlak bir parıltı çaktır (bkz. shield_visual.gd flash()).
		if shield_visual:
			var impact_angle: float = randf_range(0.0, TAU)
			if source and is_instance_valid(source):
				impact_angle = (source.global_position - global_position).angle()
			shield_visual.flash(impact_angle)
			## #57 DÜZELTME: network_manager.gd broadcast_player_vfx()'in
			## "shield_hit_flash" dalı ZATEN vardı (bkz. orada) ama bunu
			## tetikleyen bir GÖNDEREN hiç yoktu - bu parıltı da (paladin
			## baloncuğu gibi) sadece kalkan sahibinin kendi ekranında
			## görünüyordu.
			if NetworkManager.is_multiplayer_active:
				NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "shield_hit_flash", global_position, {
					"angle": impact_angle
				})
		return

	## Deri Çizme pasifi: hareket halindeyken fazladan sıvışma (bkz.
	## item_move_dodge_active, _process_item_passives).
	## DÜZELTME (kullanıcı isteği 2026-09-24 denge turu: "kart veya stat farketmeksizin maksimum %60 olabilsin. Elara'nın
	## Q'su gibi yetenekler sınırı aşabilir istediği gibi ancak sınır aşma stat dönüştürmesine sahip olamaz") - eskiden
	## Deri Çizme'nin hareket bonusu DODGE_CHANCE_CAP'in DIŞINDA kalıp toplamı %95'e kadar
	## çıkarabiliyordu. Artık TÜM stat kaynakları (kart + eşya + hareket pasifi) birlikte DODGE_CHANCE_CAP'te
	## kırpılır (taşma boşa gider, hiçbir stata dönüşmez); SADECE yetenek kaynaklı sıvışma (Elara'nın Q'su,
	## _current_elara_evasion_dodge) bu sınırın üstüne biner.
	var stat_dodge: float = minf(dodge_cap(), dodge_chance + item_move_dodge_active)
	## Assasin "Rüzgar Gibi" evrimi (hamleden sonra 0,75 sn %100) de yetenek kaynaklı - sınırın üstüne biner.
	## Cadı "Kıvrak Süpürge" evrimi (süpürgedeyken %25 - cadı ve yolcular) de yetenek kaynaklı.
	var effective_dodge: float = clamp(stat_dodge + _current_elara_evasion_dodge() + _assasin_evade_dodge() + _cadi_ride_dodge(), 0.0, 1.0)
	if not _special_dmg_is_dot and effective_dodge > 0.0 and randf() < effective_dodge:
		_note_skill_dodge(amount, stat_dodge)
		_spawn_floating_text("SIYRILDI", Color(0.7, 0.95, 1.0))
		_notify_enchants_dodge() ## efsun: Gölge Dansı / Kılıç Ustası sıyrılma tetikleri
		return
	## Efsun engellemesi (Uzunkılıç Karşı Saldırı) - sıvışmadan ayrı, kendi tavanıyla; engellenen vuruş da bir "hasar alma"
	## anı sayılır (karşılık penceresi başlar). Diğer efsun tepkileri (yansıtma, karşılık) enchant_on_owner_damaged'de.
	if not _special_dmg_is_dot:
		amount = _enchant_owner_damaged(amount, source)
		if amount <= 0.0:
			return

	amount = _kirpi_on_hit(amount, source) ## evcil hayvan Kirpi (bkz. _kirpi_on_hit)
	## Ruhani Yetenek "Tank": alınan hasarın %200'ü (TANK_REFLECT) hasarı verene yansır + eksik kalkanın %3'ü yenilenir.
	_spirit_tank_on_hit(amount, source)
	_item_on_hit_taken() ## Kırılmaz İrade (eşya): her isabette kalkan
	## Yetenek evrimleri: Şovalye "İntikam Patlaması" (E sürerken alınan tüm hasar - azaltmalardan sonra, kalkana gitse de -
	## birikir).
	if _sovalye_retribution_active:
		_sovalye_retribution_accum += amount
	## Şovalye Adam'ın Koruma Bariyeri (E, id 29; bkz. _skill_paladin_barrier/_apply_damage_redirect_to_ally): buflanmış dostun aldığı hasarın
	## damage_redirect_percent'i Şovalye'ye gider. DÜZELTME (2026-10-10, kullanıcı: "Şovalye'nin E'si arkadaşlarının hasarını emmiyor, etkisini görmedim"):
	## aktarım eskiden dostun KALKANI hasarı emdikten SONRA, sadece cana giden kısımdan yapılıyordu (kalkanı olan dosta hiç işlemiyordu) - artık
	## kalkandan ÖNCE, gelen hasarın tamamından. Şovalye tarafı take_redirected_damage (temas kilidine/sıyrılmaya takılmaz).
	## Şovalye ruh hâlindeyse (madde 438) bariyeri donuk: hasar ona gitmez (gitse dokunulmazlıkta kaybolurdu - bedava koruma).
	if damage_redirect_percent > 0.0 and damage_redirect_peer_id > 0 and NetworkManager.is_multiplayer_active 			and not LimboScript.is_peer(damage_redirect_peer_id):
		var redirected_amount: float = amount * damage_redirect_percent
		if redirected_amount > 0.0:
			_sovalye_echo_fx(source, amount)
			amount -= redirected_amount
			NetworkManager.sync_redirected_damage.rpc(damage_redirect_peer_id, redirected_amount)

	var remaining: float = amount
	_shield_combat_timer = SAVAS_COMBAT_WINDOW ## Savaş Kalkanı: hasar aldıktan sonra yenilenme yavaşlar (bkz. _process_item_shield)
	## Kullanıcı isteği: "kalkansız hasar alma ... ses kalkan yokken karakter
	## hasar alırsa çıkacak." - aşağıdaki eşya-kalkanı dalı bu bayrağı
	## işaretler; cana hasar işlerken (bu fonksiyonun sonu) hiçbir kalkan bu
	## isabeti EMMEMİŞSE "kalkansız hasar" sesi çalınır. (is_shielded ve Feda
	## Kalkanı kubbesi yukarıda erken return ettiği için buraya yalnızca
	## emilmeyen/kalkansız hasar ulaşır.)
	var shield_absorbed_hit: bool = false
	## Şovalye ultisi aktifken kalkanın hasar emilim oranı (cana giden hasarı
	## azaltma oranı) 10 puan düşer - kalkan HAVUZU çok daha dayanıklı olduğu
	## için (bkz. aşağıdaki shield_cost_mult) bu bir denge bedeli.
	var paladin_absorption_penalty: float = 0.10 if paladin_zone_active else 0.0
	## Ruhani Yetenek "Kalkan Bağı" (F): aktifken +%10 kalkan hasar soğurması (bkz. spiritual_skills.gd
	## KALKAN_BAGI_ABSORPTION_BONUS) - diğer bonus/penaltı katmanlarıyla AYNI havuza girer.
	var kalkan_bagi_bonus: float = SpiritualSkillsScript.KALKAN_BAGI_ABSORPTION_BONUS if _kalkan_bagi_active else 0.0
	var protection_sum: float = shield_protection - paladin_absorption_penalty + kalkan_bagi_bonus + _evo_absorb_bonus()
	var effective_protection: float = clamp(protection_sum, 0.0, SHIELD_PROTECTION_CAP)
	## Evrim "Demir İrade" (Şovalye Q): kalkan soğurma sınırını AŞABİLİR - tavandan SONRA eklenir (en fazla %100).
	var evo_over_cap: float = _evo_absorb_over_cap()
	effective_protection = minf(1.0, effective_protection + evo_over_cap)
	## Son Kalkan (can %10 altı): +%25 soğurma 3 sn, eşiği aşan darbede pay ağırlıklı (bkz. _last_stand_protection).
	effective_protection = _last_stand_protection(amount, effective_protection,
		minf(1.0, clampf(protection_sum + LAST_STAND_ABSORB, 0.0, SHIELD_PROTECTION_CAP) + evo_over_cap))
	if _mt.has("mana_zirhi"): ## Ruh Ağacı "Mana Zırhı" (madde 888): kalkan hasarın tamamını emer (tavanı aşar)
		effective_protection = 1.0
	## Kalkan Bağı: kalkanı biten oyuncu bağlı partnerinin kalkanını kullanır (bkz. _kalkan_bagi_borrow_absorb).
	if mana_shield_on and item_shield_hp <= 0.0 and _kalkan_bagi_active:
		var borrowed: float = _kalkan_bagi_borrow_absorb(amount, effective_protection)
		if borrowed > 0.0:
			remaining -= borrowed
			shield_absorbed_hit = true
			_spawn_floating_text("%d" % int(round(borrowed)), Color(0.6, 0.85, 1.0))
	if mana_shield_on and item_shield_hp > 0 and effective_protection > 0.0: ## kapalı mana kalkanı hasar emmez (madde 842)
		# Shield only ever eats its protection share of the hit - the rest
		# always reaches health, even with a full shield.
		## Röntgen lazeri (bkz. take_special_damage "laser"): kalkana normal hasarın _special_dmg_shield_mult katı -
		## kalkan havuzundan absorbed x çarpan düşülür, koruduğu miktar (remaining'den düşülen) aynı kalır.
		var absorbed: float = min(item_shield_hp / maxf(_special_dmg_shield_mult, 0.01), amount * effective_protection)
		## Şovalye ultisi aktifken kalkan HAVUZU çok daha az yıpranır ama
		## sağladığı koruma (remaining'den düşülen miktar) AYNI kalır - yani
		## oyuncu normalde ne kadar hasardan korunuyorsa yine o kadar korunur,
		## sadece kalkanın kendisi bunun için %92 daha az "harcanır" (bkz.
		## PALADIN_ULTI_SHIELD_COST_MULT).
		var shield_cost_mult: float = PALADIN_ULTI_SHIELD_COST_MULT if paladin_zone_active else 1.0
		item_shield_hp = maxf(0.0, item_shield_hp - absorbed * shield_cost_mult * _special_dmg_shield_mult)
		if paladin_zone_active: ## ultinin kalkandan esirgediği kısım (Shift ipucu "BU OYUNDA")
			BalanceLogScript.on_prevented("s:sovalye_kubbe", absorbed * (1.0 - shield_cost_mult) * _special_dmg_shield_mult)
		if paladin_zone_active and item_shield_hp <= 0.0:
			_paladin_shield_broke = true ## bkz. _process_paladin_ulti (her zaman yenilenen kalkanda da kırılsın)
		## Kullanıcı isteği (Kalkan Bağı): "alınan hasarlar... kalkanlarına yansıtılır".
		_kalkan_bagi_mirror(-(absorbed * shield_cost_mult * _special_dmg_shield_mult))
		remaining -= absorbed
		shield_absorbed_hit = true ## bkz. yukarıdaki "kalkansız hasar" sesi notu
		item_shield_regen_delay = _shield_hit_regen_delay()
		item_shield_changed.emit(item_shield_hp, item_shield_max)
		_spawn_floating_text("%d" % int(round(absorbed)), Color(1.0, 1.0, 1.0))
		var impact_angle: float = randf_range(0.0, TAU)
		if source and is_instance_valid(source):
			impact_angle = (source.global_position - global_position).angle()
		## Hasar alma efekti (madde 572): darbe baloncuğa dışarıdan vurur - vurulan yerde baloncuk yaması (mana_shield_fx.gd
		## hit_only; eski dönen mühür kalktı). Gerisi (baloncuk, kırılma, yenilenme, sesler) eski kalkan.
		## MENZİLLİ atış (yaratık mermisi/kemik/ateş topu...) baloncuğun kenarında sönerken efektini HER makine kendi mermi
		## kopyasıyla zaten oynattı (shield_bubble_hit.gd impact): burada ikinci kez oynatılmaz ve yayınlanmaz; bu makinede
		## kopya baloncuğa değmediyse (kalkan durumu ağda bir an farklı / alan patlaması) kaynağın yönünde gösterilir.
		var shield_broke: bool = item_shield_hp <= 0.0 ## kalkanı bitiren darbede efekt çıkmaz
		if shield_broke:
			_meta_shield_burst() ## Ruh Ağacı "Kalkan Patlaması" (madde 888; kendi bekleme süresi var)
		var ranged_hit: bool = ShieldBubbleHitScript.is_ranged_kind(_special_dmg_kind)
		if ranged_hit:
			if mana_fx and not shield_broke:
				mana_fx.ranged_hit_if_missing(impact_angle)
		elif mana_fx:
			mana_fx.hit(impact_angle, shield_broke)
		if overhead_bar != null:
			overhead_bar.guard_hit() ## koruma konturu parlar (madde 869; uzakta "shield_hit_flash" / shield_bubble_hit.impact)
		## Uzak oyunculara da (network_manager.gd "shield_hit_flash": with_ring = mana kalkanı darbesi, broke = efekt yok).
		if NetworkManager.is_multiplayer_active and not ranged_hit:
			NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "shield_hit_flash", global_position, {
				"angle": impact_angle,
				"with_ring": true,
				"broke": shield_broke
			})
		shield_hit_sound.pitch_scale = randf_range(0.95, 1.08)
		shield_hit_sound.play()

		if remaining <= 0:
			return

	## DÜZELTME (kullanıcı isteği: "zırh statını ve zırhla ilgili herşeyi
	## oyundan kaldır") - eskiden burada "remaining - armor" düz zırh
	## indirimi vardı, artık zırh yok, tam remaining hasarı işleniyor (yine de
	## en az 1 hasar garanti edilir).
	## Talon pasifi (bkz. _talon_passive_damage_taken_mult) - damage_taken_mult
	## ile ÇARPIMSAL olarak birleşir, ikisi ayrı kaynaklardan (genel
	## çarpan / Talon yükleri) geldiği için birbirini EZMEZ.
	var talon_mult: float = _talon_passive_damage_taken_mult()
	if _mt.has("kalin_deri"): ## Ruh Ağacı "Kalın Deri" (madde 888): cana gelen vuruş düz azalır, en az 1
		remaining = maxf(1.0, remaining - _mt_v("kalin_deri", "flat"))
	var effective_damage: float = max(remaining, 1.0) * damage_taken_mult * talon_mult
	if talon_mult < 1.0:
		BalanceLogScript.on_prevented("s:talon_pasif", max(remaining, 1.0) * damage_taken_mult * (1.0 - talon_mult))
	## Şovalye Adam'ın Koruma Bariyeri (skill3 id 29, bkz. _skill_paladin_
	## barrier/_apply_damage_redirect_to_ally) - bu oyuncu buflanmışsa
	## hasarın bir kısmı Şovalye'ye yansır. AYRILAN pay Şovalye'nin KENDİ
	## take_damage()'ından geçecek (RPC alıcı tarafta local_player.take_
	## damage() çağırır, bkz. network_manager.gd sync_redirected_damage) -
	## kalkanı normal işler, bypass YOK.
	## (Koruma Bariyeri aktarımı artık kalkandan ÖNCE yapılıyor - bkz. remaining'in hemen üstü.)
	health -= effective_damage
	health_changed.emit(health, max_health)
	_spawn_floating_text("%d" % int(round(effective_damage)), Color(1.0, 1.0, 1.0))
	MobileUIScript.vibrate_hit(effective_damage / maxf(max_health, 1.0)) ## telefon titreşimi (ayar; masaüstünde no-op)
	## Kullanıcı isteği: "kalkansız hasar alma adında bir ses ekledim bu ses
	## kalkan yokken karakter hasar alırsa çıkacak." (bkz. shield_absorbed_hit
	## üstündeki not) - kalkan YOKKEN gerçekten cana işleyen her isabette
	## çalınır; üst üste gelen isabetlerde tekdüze olmaması için küçük bir
	## pitch sapması eklenir.
	if not shield_absorbed_hit:
		no_shield_damage_sound.pitch_scale = randf_range(0.95, 1.05)
		no_shield_damage_sound.play()
		## Kullanıcı isteği (animasyon talimatı): hurt animasyonu karakter kalkansızken hasar aldığında
		## oynar, en fazla 2 saniyede bir - ses/kan efektiyle AYNI koşul (bkz. _play_hurt_animation).
		_play_hurt_animation()
		## Kullanıcı isteği ("efekt sistemi" - kan.png): "karakter kalkansızken
		## hasar aldığında bedeninin rasgele kısımlarından" kan efekti çıkar -
		## no_shield_damage_sound ile BİREBİR AYNI koşulu paylaşıyor.
		_play_and_broadcast_skill_fx(FxBloodSplatterScene)
	## Dikenli Zırh (Şovalye Adam pasifi - bkz. characters.gd
	## thorns_reflect_percent): cana işleyen hasarın bir kısmı saldırgana
	## geri yansır - kaynak doğrudan cana işleyen effective_damage.
	if thorns_reflect_percent > 0.0 and source and is_instance_valid(source) and source.has_method("take_damage"):
		var thorns_reflect_amount: float = effective_damage * thorns_reflect_percent
		if thorns_reflect_amount > 0.0:
			BalanceLogScript.tag(&"s:esya_diken")
			source.take_damage(thorns_reflect_amount)
	## Eşya pasifleri (Yenilenme Özütü penceresi, Zaman Kıran / Ölüm Eşiği / Güneşin İradesi) - ölüm kontrolünden ÖNCE
	## (Zaman Kıran bu isabetten sağ çıkarır).
	_item_after_health_damage()
	if health <= 0:
		die()


## die() host'tan diriltme hakkı yanıtını beklerken (await) true. Eskiden is_downed/is_dead ancak yanıt gelince (istemcide bir RTT sonra)
## kuruluyordu: bu aralıktaki her ölümcül darbe die()'ı yeniden çağırıyor, her çağrı host'tan AYRI bir diriltme hakkı tüketip ayrı
## _go_down() yapıyordu (madde 422: 150 ms gecikmeli Elara'da 0,1 sn arayla iki düşme kaydı = iki hak harcandı).
var _die_pending: bool = false


func die() -> void:
	if is_downed or is_dead or _die_pending:
		return
	## Efsun: Küllerinden Doğuş (Ateş Asası Anka Kuşu finali) ölümcül darbeyi bir kez atlatır.
	if _enchant_cheat_death():
		return
	## Ruh Ağacı "Ölümsüz İrade" (madde 888): koşu başına bir kez 1 canla kalır + kısa dokunulmazlık (Zaman Kıran deseni).
	if _mt.has("olumsuz_irade") and not _meta_cheat_death_used:
		_meta_cheat_death_used = true
		health = 1.0
		_item_invuln_timer = maxf(_item_invuln_timer, _mt_v("olumsuz_irade", "invuln"))
		health_changed.emit(health, max_health)
		_spawn_floating_text(Loc.t("Ölümsüz İrade!"), Color(0.94, 0.75, 0.44), true)
		return
	CameraShakeScript.add(0.7) ## kamera sarsıntısı: kendi ölümün (bkz. camera_shake.gd)
	_pvp_report_death() ## 2v2 PvP: ölümü + öldüreni host'a bildir (madde 617); co-op'ta hiçbir şey yapmaz
	## Kullanıcı isteği: "multiplayerda dirilme olayı ölür ölmez olmamalı.
	## öldükten sonra arkadaşının 3 saniye boyunca yakınında durması gereksin
	## seni diriltebilmek için" - eskiden GameManager.revives_remaining > 0
	## olduğu sürece ölüm ANINDA otomatik/koşulsuz canlandırılıyordu, hiçbir
	## müttefik çabası gerekmiyordu.
	## DÜZELTME (kullanıcı bildirimi: "herkes anında diriliyor başkasının
	## diriltmesini beklemek gerekmiyor" + "diriltmek için üstlerinde
	## beklediğimizde diriltildiklerinde yok oluyorlar") - iki kök neden:
	## 1) Burada eskiden AYRICA _has_living_teammate() şartı vardı - o
	## fonksiyon "remote_players" grubunu tarıyor, bu grup (bağlantı/spawn
	## zamanlaması yüzünden) geçici olarak boş görünürse downed süreci
	## TAMAMEN atlanıp direkt aşağıdaki "anında canlan" dalına düşülüyordu,
	## GERÇEKTE hayatta müttefik varken bile. Artık multiplayer'da tek şart
	## hakkın (revives_remaining) olması - kimse gelip kurtarmazsa zaten
	## kalıcı ölüme düşülüyor (bkz. _process_downed; artık süre sınırı yok,
	## SADECE hayatta diriltebilecek kimse kalmayınca), _has_living_teammate()
	## gereksizdi.
	## 2) Hak eskiden SADECE burada "var mı" diye KONTROL ediliyor, gerçek
	## tüketim 3 saniye SONRA _complete_revive()'da yapılıyordu. Bu pencerede
	## başka bir oyuncu da aynı hakkı "boş" görüp downed'a girebiliyordu;
	## kanal ikisinde de dolunca SADECE biri host'tan hakkı kazanıyor, diğeri
	## "diriltildi" gibi görünüp (kanal doldu, ilerleme çubuğu tam) aslında
	## _finalize_death() ile SİLİNİYORDU. Artık hak burada, downed'a girerken
	## HEMEN rezerve ediliyor - downed'a giren biri artık KESİN olarak
	## dirilme hakkına sahip, _complete_revive() bir daha host'a sormuyor.
	## DÜZELTME (kullanıcı isteği: "multiplayerda canların takım canı değil
	## kişisel olmasını istiyorum") - paylaşılan GameManager.revives_remaining
	## YERİNE bu oyuncunun KENDİ peer_revives hakkı kontrol ediliyor (bkz.
	## network_manager.gd _consume_revive_authoritative) - aksi halde bu
	## kontrol hiç azalmayan eski paylaşılan alanı okuyup HERKESİ sonsuza
	## kadar "hakkı var" sanardı.
	_die_pending = true ## aşağıdaki await boyunca die() yeniden girmesin (bkz. _die_pending)
	if NetworkManager.is_multiplayer_active and GameManager.get_peer_revives(multiplayer.get_unique_id()) > 0:
		var granted_mp: bool = await NetworkManager.try_use_revive()
		_die_pending = false
		if granted_mp:
			_go_down()
			return
		_finalize_death()
		return
	## bkz. network_manager.gd try_use_revive() üstündeki DÜZELTME notu - artık
	## host'a sorup yanıt bekleyebildiği için `await` ile çağrılıyor (host/
	## tekli oyuncuda anında, aynı karede sonuçlanır, davranış değişmez).
	## Buraya artık SADECE tek oyunculu (multiplayer olmayan) akış düşer.
	## DÜZELTME (kullanıcı isteği: "efekt sistemi" - diriltme.png/ölüm.png/
	## kalp.png singleplayerda da çalışsın): "singleplayerda artık oyuncu
	## ölünce hemen dirilmeyecek, 3 saniye yerde ölü kalıp bu animasyon
	## çalışıp 3 saniye sonra dirilecek. diriltme süreleri genel olarak 3
	## saniye olacak (REVIVE_CHANNEL_TIME zaten 3.0)." - eskiden burada
	## ANINDA/koşulsuz tam canlanma vardı (downed süreci "anlamsız"
	## sayılıyordu, çünkü kurtaracak müttefik yok). Artık multiplayer'daki
	## AYNI downed/diriltme kanalı (_go_down/_process_downed) kullanılıyor -
	## _process_downed tek oyunculuda "rescuer" aramadan HER ZAMAN ilerler
	## (bkz. oradaki DÜZELTME notu), yani kanal koşulsuz tam 3 saniyede
	## dolup _complete_revive()'a düşer. Bu sayede ölüm/diriltme-tersten-
	## oynatma/diriltme-sonrası-kalp efektleri (hepsi is_dead/is_downed/
	## get_revive_progress_ratio'ya reaktif, bkz. _update_death_status_fx/
	## _update_revive_rewind_fx) EK bir değişiklik gerekmeden singleplayer'da
	## da otomatik çalışıyor.
	var granted: bool = await NetworkManager.try_use_revive()
	_die_pending = false
	if granted:
		_go_down()
		return

	_finalize_death()


## Yerde yatan oyuncuyu diriltebilecek durumda (ölü DEĞİL, yerde DEĞİL) en az bir
## gerçek müttefik var mı - _process_downed'ın "kalıcı ölüm" kararının tek girdisi.
## NOT: yerdeki bir katılımcı ağa is_dead=false olarak bildirilir (bkz. main.gd
## state_snapshot), yani is_dead tek başına yetmez, is_downed da bakılmalı -
## _has_living_teammate() bunu ayırt etmiyordu.
func _has_living_rescuer() -> bool:
	for rp: Node in get_tree().get_nodes_in_group("remote_players"):
		if not is_instance_valid(rp):
			continue
		if rp.get("is_dead") == true or rp.get("is_downed") == true:
			continue
		return true
	return false


## En az bir RemotePlayer (gerçek uzak katılımcı) hayatta mı - "downed"
## durumuna girmenin anlamlı olması için en az birinin gelip kurtarabilecek
## durumda olması gerekir (bkz. die()).
func _has_living_teammate() -> bool:
	for rp: Node in get_tree().get_nodes_in_group("remote_players"):
		if is_instance_valid(rp) and rp.get("is_dead") != true:
			return true
	return false


## REVIVE_RANGE içindeki en yakın HAYATTA (ne ölü ne de kendisi downed)
## RemotePlayer'ı döner - _process_downed()'ın kanal ilerleme kontrolü için.
func _nearest_living_ally_for_revive(max_range: float) -> Node2D:
	var nearest: Node2D = null
	var nearest_dist: float = max_range
	for rp: Node in get_tree().get_nodes_in_group("remote_players"):
		if not is_instance_valid(rp):
			continue
		if rp.get("is_dead") == true or rp.get("is_downed") == true:
			continue
		## Hadime hayaletken ruhu dolaşır - diriltmek için arkadaşın CESEDİN yanında durması gerekir.
		var d: float = _revive_anchor_position().distance_to((rp as Node2D).global_position)
		if d <= nearest_dist:
			nearest_dist = d
			nearest = rp as Node2D
	return nearest


## Ölüm anında ANINDA canlanmak yerine yere düşer - is_dead de true olur
## (hareket/saldırı/tekrar hasar alma _physics_process/take_damage'daki
## mevcut "if is_dead: return" korumalarıyla otomatik bloklanır, ayrıca bir
## kontrol eklemeye gerek yok) ama died sinyali HENÜZ yayılmaz (main.gd
## "ölüm ekranı" sadece gerçek/kalıcı ölümde açılmalı). main.gd, "dead"
## alanını ağa YAYARKEN is_downed true olduğu sürece false gönderir (bkz.
## main.gd state_snapshot) - yoksa remote_player.gd _play_death_animation()
## bu oyuncunun kuklasını hemen queue_free() ederdi, canlanma imkansız
## olurdu. is_downed alanı ise ayrıca senkronize edilip (aynı yerde)
## remote_player.gd'de griye boyanma + enemy.gd'de hedef dışı bırakma için
## kullanılıyor.
## Kullanıcı isteği ("efekt sistemi" - ölüm.png/diriltme.png/kalp.png): bkz.
## _update_death_status_fx/_update_revive_rewind_fx üstündeki DÜZELTME
## notları. _physics_process'in en başında HER karede (durum ne olursa
## olsun) çağrılıyor - hangi fonksiyonun is_dead/is_downed'ı değiştirdiğini
## tek tek izlemek yerine mevcut durumu reaktif olarak yansıtıyor.
const FxDeathScene := preload("res://scenes/fx_death.tscn")
const FxReviveRewindScene := preload("res://scenes/fx_revive_rewind.tscn")
const FxReviveHeartScene := preload("res://scenes/fx_revive_heart.tscn")
var _death_status_fx: Node = null
var _revive_rewind_fx: Node = null
var _was_downed_for_heart_fx: bool = false

## "karakter öldüğünde üstünde yavaşça çıkacak... son 5 frame karakter ölü
## olduğu sürece looplu... Karakter dirilince bu efekt kalkar." is_dead HEM
## downed (bkz. _go_down) HEM kalıcı ölümde (bkz. _finalize_death) true
## olduğu için, ikisini de tek bir reaktif kontrolle kapsıyor.
func _update_death_status_fx() -> void:
	## Altında yavaşça büyüyen kan + bedende hırpalanma shader'ı (bkz. death_blood.gd - remote_player.gd aynı çağrı).
	DeathBlood.sync(self, is_dead)
	if is_dead:
		if not _death_status_fx or not is_instance_valid(_death_status_fx):
			_death_status_fx = FxDeathScene.instantiate()
			_death_fx_parent().add_child(_death_status_fx) ## Hadime hayaletken: cesedin üstü
	elif _death_status_fx and is_instance_valid(_death_status_fx):
		_death_status_fx.queue_free()
		_death_status_fx = null


## "diritme süresi boyunca ölen karakterin üstünde tersten başa doğru
## oynatılacak... müttefik diriltilince efektteki spritesheetler de bitmiş
## olmalı, yarıda kesilirse... bar ileri doğru sarılıp sona gelerek barla
## beraber kapanır." SADECE gerçek bir diriltme kanalı ilerliyorken (ratio>0)
## görünür - is_downed olup kimse gelmediği sürece (ratio hep 0) hiç
## belirmez, o zaten ölüm efektinin/gri tonun işi.
func _update_revive_rewind_fx() -> void:
	var ratio: float = get_revive_progress_ratio() if is_downed else 0.0
	if is_downed and ratio > 0.0:
		if not _revive_rewind_fx or not is_instance_valid(_revive_rewind_fx):
			_revive_rewind_fx = FxReviveRewindScene.instantiate()
			_death_fx_parent().add_child(_revive_rewind_fx) ## Hadime hayaletken: cesedin üstü
		if _revive_rewind_fx.has_method("set_progress"):
			_revive_rewind_fx.set_progress(ratio)
	elif _revive_rewind_fx and is_instance_valid(_revive_rewind_fx):
		_revive_rewind_fx.queue_free()
		_revive_rewind_fx = null

	## "bir karakter diğerini dirilttikten SONRA diriltilen kişinin nickinin
	## üzerinde 3 saniye boyunca aktif olacak" - is_downed'ın true'dan
	## false'a geçişini burada yakalıyoruz (_complete_revive tam olarak bunu
	## yapıyor), _finalize_death'te is_downed zaten false'a düşürülüp is_dead
	## true kaldığı için (kalıcı ölüm) yanlışlıkla tetiklenmez.
	## 2026-10-10 (kullanıcı: "doğan kişinin üstünde minik kalpler çıkması için spritesheet yüklemiştik ama o oynatılmıyor"): bayrak eskiden SADECE
	## is_downed'ı izliyordu -> kalıcı ölümden dönüş (dükkandan diriltme, ölüden kalkış) hiç kalp göstermiyordu. Artık ölü YA DA yerde yatan -> canlı geçişi.
	if _was_downed_for_heart_fx and not is_downed and not is_dead:
		var heart := FxReviveHeartScene.instantiate()
		add_child(heart)
	_was_downed_for_heart_fx = is_downed or is_dead


## Üstümüzde (ve diğer oyuncularda) 3 sn dönen kalp efekti: diriltme, Anka Mührü ve arkadaştan altın hediyesi (network_manager.gd receive_gold_gift).
## Uzak ekranlarda kalp isim yazısının üstünde (remote_player.gd REMOTE_HEART_Y).
func play_heart_fx() -> void:
	add_child(FxReviveHeartScene.instantiate())
	if NetworkManager.is_multiplayer_active and not FxReviveHeartScene.resource_path.is_empty():
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "skill_scene", global_position,
			{"scene_path": FxReviveHeartScene.resource_path, "position": Vector2(0.0, -142.0)})


## ---------------------------------------------------------------- 2v2 PvP ÖLÜM / DOĞUŞ (madde 617, plan 2.1)
## Co-op'un yerde yatma + arkadaşın diriltmesi akışı PvP'de KAPALI (ceset başında kamp kurulmasın): ölen oyuncu `_go_down` ile cesette yatar
## (kalp o anda harcanmıştır), "ölüm süresi" (10 sn + kademe x 2 sn) boyunca arkadaşlarını izler, süre bitince kendi takımının ÜSSÜNDE tam can +
## kalkanla doğar. Kalbi yoksa kalıcı ölür; kalp yenilenince (ya da dükkandan diriltme) cesette değil üste kalkar. Öldürme kaydı host'ta.
var _pvp_death_left: float = 0.0


## Ölümü host'a bildirir: öldüren = son 8 sn içinde bana oyuncu hasarı vuran rakip (0 = yaratık / çevre). Yalnız PvP'de.
func _pvp_report_death() -> void:
	if not GameModeScript.is_pvp():
		return
	var killer: int = 0
	if last_pvp_attacker_peer > 0 and Time.get_ticks_msec() - last_pvp_hit_msec <= PvpRulesScript.KILL_CREDIT_MSEC:
		killer = last_pvp_attacker_peer
	last_pvp_attacker_peer = 0
	var net: Node = PvpNetScript.instance()
	if net != null:
		net.report_death(killer)


func _process_pvp_downed(delta: float) -> void:
	_downed_time += delta
	_pvp_death_left = maxf(0.0, _pvp_death_left - delta)
	if overhead_bar:
		overhead_bar.visible = false
	if downed_timer_label:
		downed_timer_label.set_remaining_seconds(_pvp_death_left)
	if _pvp_death_left <= 0.0:
		_pvp_respawn()


## Kendi üssünde doğuş (ölüm süresi bitti / kalp yenilendi): tam can + kalkan, hayalet / kontrol durumları temiz, 3 sn dokunulmazlık + üsten çıkış koruması.
func _pvp_respawn() -> void:
	_hadime_end_ghost(false)
	EventSfx.play(get_tree(), &"revive")
	is_downed = false
	is_dead = false
	_downed_time = 0.0
	_no_rescuer_time = 0.0
	_revive_progress = 0.0
	_pvp_death_left = 0.0
	if downed_timer_label:
		downed_timer_label.set_remaining_seconds(0.0)
	if overhead_bar:
		overhead_bar.visible = true
	var col: CollisionShape2D = get_node_or_null("CollisionShape2D")
	if col:
		col.set_deferred("disabled", false)
	_stun_left = 0.0
	is_stunned = false
	_pvp_slow_left = 0.0
	_pvp_slow_pct = 0.0
	_knockback_velocity = Vector2.ZERO
	health = max_health
	if item_shield_max > 0.0:
		item_shield_hp = item_shield_max
	health_changed.emit(health, max_health)
	item_shield_changed.emit(item_shield_hp, item_shield_max)
	_pvp_teleport_home()
	_spawn_floating_text("DOĞDUN!", Color(1.0, 0.8, 0.2))
	_spawn_burst(Color(0.2, 1.0, 0.4))
	grant_revive_invulnerability()
	PvpRulesScript.begin_respawn_protection()
	if NetworkManager.is_multiplayer_active:
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "skill_burst", global_position, {
			"radius": 100.0,
			"color": Color(0.2, 1.0, 0.4)
		})


## Kendi takımının üssündeki başlangıç noktasına ışınlar (Main'deki TeamBases bulur; üs kurulmamışsa yerinde bırakır).
func _pvp_teleport_home() -> void:
	var scene: Node = get_tree().current_scene
	var tb: Node = scene.get_node_or_null("TeamBases") if scene != null else null
	if tb == null or not tb.has_method("respawn_spot"):
		return
	var spot: Variant = tb.call("respawn_spot")
	if spot is Vector2 and spot != Vector2.INF:
		global_position = spot
		if has_method("reset_physics_interpolation"):
			reset_physics_interpolation()


func _go_down() -> void:
	## Suriyeli Hadime: Q kanalı / Karabasan formu kapanır (bkz. _hadime_on_go_down) - diğer karakterlerde no-op.
	_hadime_on_go_down()
	## Shaman: golem formu yere düşmeden ÖNCE biter (yerde yatma klibi insan formunda oynasın).
	_shaman_golem_on_go_down()
	EventSfx.play(get_tree(), &"self_down")
	BalanceLogScript.note_down(false)
	is_downed = true
	is_dead = true
	health = 0
	_downed_time = 0.0
	_no_rescuer_time = 0.0
	_revive_progress = 0.0
	_pvp_death_left = PvpRulesScript.death_seconds(GameManager.run_max_tier) if GameModeScript.is_pvp() else 0.0
	_spawn_floating_text("DÜŞTÜN!", Color(1.0, 0.3, 0.3))
	## Kullanıcı isteği (2026-09-25): "can ve kalkan barı ölünce gizlensin" (diriltme sayacı onun yerinde çıkar, bkz.
	## downed_timer_label.gd). Diriltme ilerlemesi zaten karakterin üstündeki geri sarma efektinde (fx_revive_rewind).
	if overhead_bar:
		overhead_bar.visible = false
	if anim:
		## Kullanıcı isteği (2026-09-25): "karakterler öldüğünde death animasyonunu kullansın downed yerine" - yere
		## düşerken de ölüm klibi (death_<yön> yeni setler / yönsüz "death" eski atlas); son karede donup yatar.
		## Klip yoksa eski yerde-yatma pozları yedek. Uzak ekranlar klip ADINI state senkronundan alır (bkz.
		## remote_player.gd update_position_and_anim_from_net) - ek RPC gerekmez.
		var downed_clip: String = CharAnim.pick(anim.sprite_frames, ["death_" + facing, "death", "downed_" + facing, "hurt"])
		if downed_clip != "":
			_play_action_anim(downed_clip)
		## Kullanıcı bildirimi (2026-09-25): "karakterler ölünce koyu görünüyor bu bizle alakalı bişey mi" - evet, burada
		## sprite %50 griye boyanıyordu (main.gd bunu "modulate" olarak diğer oyunculara da yolluyordu). Ölüm klibi artık
		## durumu zaten anlatıyor; karakter kendi renginde kalır.
		anim.modulate = Color.WHITE
	if NetworkManager.is_multiplayer_active:
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "skill_ring", global_position, {
			"radius": 70.0,
			"color": Color(0.6, 0.15, 0.15)
		})


## "downed" iken _physics_process'in normal dalı yerine HER karede çağrılır
## (bkz. oradaki dallanma) - kanalı ilerletir/geriletir. Süre sınırı YOK (bkz.
## is_downed üstündeki DÜZELTME notu); multiplayer'da diriltebilecek hayatta
## kimse kalmadıysa DOWNED_NO_RESCUER_GRACE sonunda kalıcı ölüme düşer.
func _process_downed(delta: float) -> void:
	if GameModeScript.is_pvp():
		_process_pvp_downed(delta) ## 2v2: diriltme yok, ölüm süresi sonunda kendi üssünde doğuş (madde 617)
		return
	_downed_time += delta
	## Suriyeli Hadime pasifi (Ruh Göçü): düştükten 2 sn sonra ruhu hayalet olarak kalkar, beden yerde kalır.
	if not _hadime_ghost_active and _is_hadime() and _downed_time >= HadimeMath.GHOST_RISE_DELAY:
		_hadime_rise_ghost()
	if NetworkManager.is_multiplayer_active:
		if _has_living_rescuer():
			_no_rescuer_time = 0.0
		else:
			_no_rescuer_time += delta
			if _no_rescuer_time >= DOWNED_NO_RESCUER_GRACE:
				_finalize_death()
				return
	## DÜZELTME (kullanıcı isteği: "efekt sistemi" - singleplayerda da 3
	## saniyelik diriltme süreci) - tek oyunculuda gerçek bir müttefik/
	## rescuer hiç yok ("remote_players" grubu hep boş), bu yüzden kanal
	## HER ZAMAN ilerliyormuş gibi davranılır - koşulsuz tam REVIVE_CHANNEL_
	## TIME (3sn) sonunda _complete_revive() tetiklenir. Multiplayer'daki
	## "gerçek bir müttefik yakında durmalı" davranışı AYNEN korunuyor.
	var rescuer: Node2D = _nearest_living_ally_for_revive(REVIVE_RANGE) if NetworkManager.is_multiplayer_active else null
	## Tek oyunculuda Hadime'nin hayaleti önce GHOST_SP_TIME sn savaşır, kanal ancak son 3 sn'de dolar (bkz.
	## _hadime_sp_revive_allowed) - diğer karakterlerde her zaman true.
	if rescuer or (not NetworkManager.is_multiplayer_active and _hadime_sp_revive_allowed()):
		_revive_progress = min(REVIVE_CHANNEL_TIME, _revive_progress + delta)
	else:
		## Müttefik menzilden ayrılırsa kanal anlık sıfırlanmaz, iki katı
		## hızda geriler - "yakınında durması gereksin" isteğine göre kalıcı
		## bir varlık gerektiriyor ama kısa bir kopmayı da affediyor.
		_revive_progress = max(0.0, _revive_progress - delta * 2.0)
	if overhead_bar:
		overhead_bar.visible = false
	if downed_timer_label:
		downed_timer_label.set_remaining_seconds(get_downed_remaining_seconds())
	if _revive_progress >= REVIVE_CHANNEL_TIME:
		_complete_revive()


## bkz. main.gd state_snapshot - downed iken hp/max_hp alanları gerçek can
## yerine bu oranı taşır, böylece müttefikler kurtarma kanalının ilerlemesini
## downed oyuncunun ÜSTÜNDEKİ can çubuğunda (bkz. remote_player.gd
## overhead_bar.set_health) gerçek zamanlı görebilir.
func get_revive_progress_ratio() -> float:
	if not is_downed or REVIVE_CHANNEL_TIME <= 0.0:
		return 0.0
	return clamp(_revive_progress / REVIVE_CHANNEL_TIME, 0.0, 1.0)


## Kullanıcı isteği: "birisi düştüğünde diğerleri onu canlandırmak için bir
## süre var ama o süre görünmüyor" - kalıcı ölüme kadar kalan saniye. Artık
## yerde kalma süresi SINIRSIZ olduğu için (bkz. is_downed üstündeki DÜZELTME
## notu) bu değer SADECE diriltebilecek kimse kalmadığında (bkz.
## DOWNED_NO_RESCUER_GRACE) sayar, diğer zamanlarda 0 döner (etiket gizlenir). bkz. main.gd state_snapshot "extra" torbası ve
## downed_timer_label.gd - hem bu oyuncunun kendi ekranında (player.gd
## _process_downed) hem müttefiklerin ekranında (remote_player.gd, ağdan
## gelen extra.downed_remaining ile) AYNI değeri göstermek için kullanılıyor.
func get_downed_remaining_seconds() -> float:
	if not is_downed:
		return 0.0
	if GameModeScript.is_pvp():
		return _pvp_death_left
	if _no_rescuer_time <= 0.0:
		return 0.0
	return max(0.0, DOWNED_NO_RESCUER_GRACE - _no_rescuer_time)


## Dirilen oyuncunun canı ve kalkanı azaminin bu oranıyla başlar (2026-10-10, kullanıcı: "bundan sonra bir oyuncu dirildiğinde %100 değil %50 can
## ve kalkanla dirilecek") - arkadaş diriltmesi (_complete_revive) ve dükkan/kalıcı ölümden diriltme (revive_from_permadeath) ikisi de.
const REVIVE_RESTORE_RATIO := 0.5


func _complete_revive() -> void:
	CameraShakeScript.add(0.25) ## dirilme anı hafif titreme (bkz. camera_shake.gd)
	## DÜZELTME (bkz. die() üstündeki DÜZELTME notu): revive hakkı artık
	## downed'a girerken ZATEN rezerve edildi - burada TEKRAR host'a
	## sorulmuyor. Eskiden burada ikinci bir try_use_revive() çağrısı vardı;
	## eğer bu arada hak başka bir oyuncu tarafından tüketilmişse (mümkündü,
	## çünkü hak henüz rezerve edilmemişti) kanal dolmuş/başarılı görünen bu
	## oyuncu aslında _finalize_death() ile SİLİNİYORDU ("diriltildi ama yok
	## oldu" şikayeti). Artık kanalı dolduran biri KESİN dirilir.
	## Suriyeli Hadime: arkadaşları cesedi diriltti -> ruh bedenine döner (karakter cesedin yerine ışınlanır).
	_hadime_end_ghost(false)
	EventSfx.play(get_tree(), &"revive")
	if overhead_bar:
		overhead_bar.visible = true ## bkz. _go_down - ölüyken gizlenmişti
	is_downed = false
	is_dead = false
	_downed_time = 0.0
	_no_rescuer_time = 0.0
	_revive_progress = 0.0
	if downed_timer_label:
		downed_timer_label.set_remaining_seconds(0.0)
	health = max_health * REVIVE_RESTORE_RATIO
	if item_shield_max > 0.0:
		item_shield_hp = item_shield_max * REVIVE_RESTORE_RATIO
	health_changed.emit(health, max_health)
	item_shield_changed.emit(item_shield_hp, item_shield_max)
	_spawn_floating_text("CANLANDIN!", Color(1.0, 0.8, 0.2))
	_spawn_burst(Color(0.2, 1.0, 0.4))

	var tw_rev := create_tween()
	anim.modulate = Color(1.0, 1.0, 1.0, 0.4)
	tw_rev.tween_property(anim, "modulate:a", 1.0, 0.8)

	if NetworkManager.is_multiplayer_active:
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "skill_burst", global_position, {
			"radius": 100.0,
			"color": Color(0.2, 1.0, 0.4)
		})

	## Kullanıcı isteği: "birini diriltince 3 saniye boyunca ölümsüzlük veren
	## bir buff olmalı dirilten ve diriltilen kişide" - diriltilen (kendisi,
	## yerel) burada doğrudan; dirilten (rescuer) muhtemelen BAŞKA bir peer
	## olduğu için ağ üzerinden (bkz. network_manager.gd
	## grant_revive_invulnerability).
	grant_revive_invulnerability()
	var rescuer: Node2D = _nearest_living_ally_for_revive(REVIVE_RANGE)
	if rescuer and is_instance_valid(rescuer) and "peer_id" in rescuer:
		var rescuer_pid: int = int(rescuer.get("peer_id"))
		if rescuer_pid > 0 and NetworkManager.is_multiplayer_active:
			NetworkManager.grant_revive_invulnerability.rpc_id(rescuer_pid, REVIVE_INVULNERABILITY_TIME)


## bkz. _complete_revive() üstündeki kullanıcı isteği notu. anim üstünde
## hafif bir yarı-şeffaflık/parıltı bırakır ki oyuncu dokunulmaz olduğunu
## görebilsin - is_assasin_dashing'in take_damage()'ta zaten kullandığı AYNI
## "geçici dokunulmazlık bayrağı" deseni.
func grant_revive_invulnerability(duration: float = REVIVE_INVULNERABILITY_TIME) -> void:
	is_revive_invulnerable = true
	if anim:
		anim.modulate = Color(1.0, 1.0, 1.0, 0.55)
	get_tree().create_timer(duration).timeout.connect(func() -> void:
		is_revive_invulnerable = false
		if anim and is_instance_valid(anim):
			anim.modulate = Color(1.0, 1.0, 1.0, 1.0)
	)


## Kalıcı ölüm - eskiden die()'ın alt kısmıydı (revive hakkı yoksa ya da
## downed kanalı/bleedout süresi başarısız olursa buraya düşülür).
func _finalize_death() -> void:
	BalanceLogScript.note_down(true)
	## Yerde yatarken ölüyorsa düşme sesi zaten _go_down'da çaldı; diriltme hakkı yokken doğrudan ölümde burada çalar.
	if not is_downed:
		EventSfx.play(get_tree(), &"self_down")
	## Suriyeli Hadime: hayaletken kalıcı ölüm (diriltecek kimse kalmadı) -> ruh bedenine döner, ceset olarak kalır.
	_hadime_end_ghost(true)
	is_downed = false
	is_dead = true
	health = 0
	_no_rescuer_time = 0.0
	if downed_timer_label:
		downed_timer_label.set_remaining_seconds(0.0)
	## Kullanıcı isteği: "öldüğü konum ve body si yerinde durmalı" - ceset
	## artık kalıcı olarak sahnede kaldığı için (bkz. aşağıdaki #47/#44
	## düzeltmesi) fiziksel çarpışması da kapatılıyor ki kimse cesede takılıp
	## kalmasın (remote_player.gd _play_death_animation'daki AYNI düzeltme).
	var col: CollisionShape2D = get_node_or_null("CollisionShape2D")
	if col:
		col.set_deferred("disabled", true)
	died.emit()
	## DÜZELTME (kullanıcı bildirimi: "öldüğümüz zaman mapin sol üst kısmına
	## geliyor kamera ve orda sabit kalıyor"): bu fonksiyonun sonunda TÜM
	## Player node'u (Camera2D DAHİL - bkz. player.tscn, kamera onun ÇOCUĞU)
	## queue_free() ediliyordu. Kamera da yok olunca sahnede AKTİF hiçbir
	## Camera2D kalmıyor, viewport varsayılan (0,0) merkezli görünüme
	## düşüyor - haritanın sol üst köşesine "yapışmış" gibi görünen tam
	## olarak budur. Artık ölüm anında kamera Player'dan KOPARILIP sahnenin
	## köküne taşınıyor ve "current" yapılıyor - görünüm oyuncunun öldüğü
	## yerde SABİT kalıyor (rastgele bir köşeye atlamıyor). Bir süre sonra
	## (oyun bitene/sahneden çıkılana kadar asılı kalmasın diye) o da
	## temizleniyor.
	## #47/#44 DÜZELTME (kullanıcı bildirimi: "Biri ölünce bazen oyun donup
	## crashleniyor" / genel crash sorunu): kök neden bulundu - die() menzilli
	## bir düşman mermisinin (bkz. enemy_projectile.gd _on_body_entered, bir
	## Area2D "body_entered" SİNYALİ, yani fizik sorgu işleme SIRASINDA
	## çalışan bir callback) doğrudan take_damage() çağırmasıyla SENKRON
	## tetiklenebiliyordu. Aşağıdaki remove_child()/add_child() (kamera
	## koparma) da SENKRON çalışıyordu - tıpkı xp_orb.gd/gold_drop.gd/
	## food_drop.gd'de daha önce bulunan "Can't change this state while
	## flushing queries" çökme kalıbıyla (bkz. o dosyalardaki aynı düzeltme)
	## AYNI kök neden: bir fizik sorgu taşması SIRASINDA sahne ağacını
	## SENKRON değiştirmek arada bir (rastgele zamanlamaya bağlı - "bazen")
	## oyunu dondurup çökertiyordu. call_deferred ile güvenli bir ana
	## ertelenerek çözüldü.
	if death_camera and is_instance_valid(death_camera):
		call_deferred("_detach_death_camera")


## bkz. die() üstündeki #47/#44 düzeltmesi - kamera koparma/yeniden ebeveynleme
## işlemi buraya taşındı ki call_deferred ile güvenli bir ana ertelenebilsin.
func _detach_death_camera() -> void:
	if not death_camera or not is_instance_valid(death_camera):
		return
	var cam_global_pos: Vector2 = death_camera.global_position
	var cam_zoom: Vector2 = death_camera.zoom
	## Yerdeyken arkadaş izleyen kamera top_level'dı (downed_spectate.gd) - sahne köküne taşınmadan önce sıfırla (konum yukarıda alındı,
	## aşağıda global_position yeniden verilir; top_level kalırsa dükkandan diriltmede _reattach_death_camera kamerayı (0,0)'a atardı).
	death_camera.top_level = false
	if death_camera.get_parent() == self:
		remove_child(death_camera)
	if not is_instance_valid(get_tree().current_scene):
		return
	get_tree().current_scene.add_child(death_camera)
	death_camera.global_position = cam_global_pos
	death_camera.zoom = cam_zoom
	death_camera.make_current()
	## #54 DÜZELTME (kullanıcı isteği: "Ölüm ekranında seçilebilir müttefik
	## takip kamerası"): eskiden bu kamera 20sn sonra OTOMATİK siliniyordu -
	## takım hâlâ hayattaysa (multiplayer'da "İzleyicisin" durumu çok daha
	## uzun sürebilir) 20sn dolunca görünüm yine sahnenin (0,0) köşesine
	## "yapışmış" gibi görünen o ESKİ hataya geri dönüyordu. Artık kamerayı
	## main.gd (bkz. _begin_spectate_mode/_process) devralıp seçilen bir
	## müttefiği takip ettiriyor ve ömrünü kendisi yönetiyor - burada süreli
	## bir otomatik silme YOK.
	## Ölme animasyonu (LPC hurt satırı: yere yığılma, 6 kare ~0.75sn).
	## Yeni setlerde death_<yön> (Vampir Çocuk), eski atlas karakterlerde yönsüz "death".
	var death_clip: String = CharAnim.pick(anim.sprite_frames, ["death_" + facing, "death"])
	## Yere düşerken (_go_down) ölüm klibi zaten oynayıp son karede donduysa tekrar play() onu baştan başlatırdı -
	## ceset ikinci kez "ölürdü".
	if death_clip != "" and anim.animation != StringName(death_clip):
		_play_action_anim(death_clip)
	## DÜZELTME (kullanıcı bildirimi: "Ölen oyuncu multiplayerda bir süre
	## sonra tamamen yok oluyor öldüğü konum ve body si yerinde durmalı") -
	## burada eskiden anim.modulate:a 0.0'a soluklaştırılıyordu, yani Player
	## node'u (bkz. hemen altındaki düzeltme) sahnede kalsa BİLE tamamen
	## görünmez oluyordu - "ceset" hiçbir zaman görünür değildi. Artık hiç
	## soluklaştırılmıyor, ölüm animasyonunun son karesinde donuk kalıp
	## öldüğü konumda görünür bir ceset gibi duruyor. revive_from_permadeath()
	## zaten kendi modulate'ini koşulsuz sıfırlayıp yeniden fade-in yapıyor
	## (bkz. orası), bu yüzden burada hiç soluklaştırmamak canlanmayı bozmaz.
	## BUG DÜZELTMESİ (kullanıcı bildirimi: "1-2 dakika diriltmediğimizde
	## oyuncu yok oluyor ve bir daha diriltilemiyor") - kök neden: buradaki
	## `tween_callback(queue_free)` niyet olarak kamerayı (death_camera)
	## hedeflemesi gerekirken, bu fonksiyon Player script'inin İÇİNDE
	## olduğu için parametresiz "queue_free" bare referansı self'e (Player'ın
	## KENDİSİNE) bağlanıyordu - yani ölümden ~1-1.4sn sonra PLAYER NODE'UN
	## TAMAMI sahneden siliniyordu (üstteki yorumun "burada süreli bir
	## otomatik silme YOK" ifadesiyle doğrudan çelişerek). Bu, kullanıcının
	## tam olarak tarif ettiği "oyuncu yok oluyor" - artık hiçbir şey
	## silinmiyor, Player node'u kalıcı ölümden sonra da sahnede kalıyor
	## (dükkandan diriltme satın alınabilmesi de bkz. revive_from_permadeath
	## BUNA bağımlı).


## Kullanıcı isteği: "dükkandan diriltme satın alınabilmeli, ölü oyuncular
## diriltme satın alarak canlanabilmeli" - _complete_revive() (bkz. yukarısı)
## SADECE "downed" durumundan (kamera hiç Player'dan kopmamışken) çağrılmak
## üzere tasarlanmıştı. Kalıcı ölümden (is_dead, downed DEĞİL - bkz.
## _finalize_death/_detach_death_camera) sonra kamera zaten sahnenin köküne
## taşınmış ve main.gd'nin "izleyici modu" (_begin_spectate_mode) onu
## devralmış oluyor - bu yüzden burada AYRICA kamerayı geri Player'a takıyoruz.
## main.gd'nin kendi tarafındaki temizliği (izleyici modundan çıkma, ölüm
## ekranını kapatma) çağıran taraf (bkz. main.gd _revive_local_player)
## yapıyor - bu fonksiyon sadece Player'ın KENDİ durumundan sorumlu.
func revive_from_permadeath() -> void:
	if not is_dead or is_downed:
		return
	EventSfx.play(get_tree(), &"revive")
	is_downed = false
	is_dead = false
	if overhead_bar:
		overhead_bar.visible = true
	_downed_time = 0.0
	_revive_progress = 0.0
	## bkz. _finalize_death() üstündeki AYNI düzeltme - ceset olurken kapatılan
	## çarpışma canlanınca geri açılmalı.
	var col: CollisionShape2D = get_node_or_null("CollisionShape2D")
	if col:
		col.set_deferred("disabled", false)
	health = max_health * REVIVE_RESTORE_RATIO
	if item_shield_max > 0.0:
		item_shield_hp = item_shield_max * REVIVE_RESTORE_RATIO
	health_changed.emit(health, max_health)
	item_shield_changed.emit(item_shield_hp, item_shield_max)
	_spawn_floating_text("CANLANDIN!", Color(1.0, 0.8, 0.2))
	_spawn_burst(Color(0.2, 1.0, 0.4))

	_reattach_death_camera()
	if GameModeScript.is_pvp():
		_pvp_teleport_home() ## dükkandan diriltme de üste doğurur (plan 2.1)
		PvpRulesScript.begin_respawn_protection()

	if anim:
		anim.modulate = Color(1.0, 1.0, 1.0, 0.4)
		var tw_rev := create_tween()
		tw_rev.tween_property(anim, "modulate:a", 1.0, 0.8)

	grant_revive_invulnerability()

	if NetworkManager.is_multiplayer_active:
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "skill_burst", global_position, {
			"radius": 100.0,
			"color": Color(0.2, 1.0, 0.4)
		})


## Kalıcı ölümde sahne köküne taşınan (bkz. _detach_death_camera) kamerayı oyuncuya geri takar - dükkandan diriltme ve
## yerde yatan duruma dönüş (_rise_from_permadeath_to_downed) ortak kullanır.
func _reattach_death_camera() -> void:
	if death_camera and is_instance_valid(death_camera):
		if death_camera.get_parent() != self:
			var old_parent: Node = death_camera.get_parent()
			if old_parent:
				old_parent.remove_child(death_camera)
			add_child(death_camera)
			death_camera.position = Vector2.ZERO
		death_camera.make_current()


## 2026-10-07 KULLANICI BİLDİRİMİ: "Revive hakkı biten oyuncunun revive hakkı yenileniyor fakat yenilendikten sonra ölen oyuncuyu
## kaldıramıyoruz". Kök neden: kalıcı ölü oyuncu (is_dead, is_downed DEĞİL) hiçbir müttefikin kurtarma kanalına girmiyor - kanal
## SADECE yerde yatan (is_downed) oyuncuda işler (bkz. _process_downed). Hak yenilenmesi (GameManager._process_revive_regen)
## sadece sayıyı 1 yapıyordu ("sonraki ölüm için hazır bekler", dükkandan diriltme dışında kullanılamıyordu), yani hakkı geri
## gelmiş cesedin başında beklemek hiçbir şey yapmıyordu. Artık kalıcı ölü oyuncunun diriltme hakkı varsa (yenilendi ya da
## yerde yatarken kalıcı ölüme düşmüştü ve hâlâ hakkı var) VE yakında hayatta bir müttefik (kurtarıcı) varsa o hak harcanıp oyuncu
## yeniden "yerde yatan" (kurtarılabilir) duruma geçer: izleyici modu/ölüm ekranı kalkar, kamera geri takılır, host "kalıcı ölü"
## kaydını siler (main.gd _on_player_rose_from_permadeath). Kurtarma kanalı normal yerde yatma ile birebir aynı (3 sn, 90 px).
signal rose_from_permadeath
const PERMADEATH_RISE_CHECK_INTERVAL := 0.5
var _permadeath_rise_timer: float = 0.0
var _permadeath_rise_pending: bool = false


## Kalıcı ölü oyuncu için _physics_process'in is_dead dalından çağrılır (yerde yatan değil - o _process_downed'da).
func _process_permadeath_rise(delta: float) -> void:
	if _permadeath_rise_pending or is_downed or not NetworkManager.is_multiplayer_active or GameManager.is_game_over:
		return
	_permadeath_rise_timer -= delta
	if _permadeath_rise_timer > 0.0:
		return
	_permadeath_rise_timer = PERMADEATH_RISE_CHECK_INTERVAL
	if not multiplayer.has_multiplayer_peer() or GameManager.get_peer_revives(multiplayer.get_unique_id()) <= 0:
		return
	if not GameModeScript.is_pvp() and not _has_living_rescuer():
		return ## kurtaracak kimse yok: hak boşa harcanıp 10 sn sonra yine kalıcı ölüme düşülmesin (PvP'de kurtarıcı gerekmez: kalp yenilenince üste doğar)
	_rise_from_permadeath_to_downed()


func _rise_from_permadeath_to_downed() -> void:
	_permadeath_rise_pending = true
	## Hak host'ta yetkili harcanır (die() ile aynı yol); yanıt gelene kadar beklenir.
	var granted: bool = await NetworkManager.try_use_revive()
	_permadeath_rise_pending = false
	if not granted or not is_inside_tree():
		return
	if not is_dead or is_downed or GameManager.is_game_over:
		return ## bu arada başka bir yoldan diriltildi / oyun bitti
	var col: CollisionShape2D = get_node_or_null("CollisionShape2D")
	if col:
		col.set_deferred("disabled", false) ## _finalize_death ceset çarpışmasını kapatmıştı
	_reattach_death_camera()
	if GameModeScript.is_pvp():
		rose_from_permadeath.emit() ## host "kalıcı ölü" kaydını siler, izleyici ekranı kalkar
		_pvp_respawn() ## kalp yenilenmesi: cesette değil KENDİ ÜSSÜNDE doğar (plan 2.1)
		return
	_go_down()
	rose_from_permadeath.emit()



## Can çalma pasifi: düşmanlar yedikleri gerçek hasarı buraya bildirir
## (enemy.take_damage). lifesteal_percent 0 olan karakterlerde hiçbir şey
## yapmaz.
## DÜZELTME (kullanıcı isteği: "can çalma sistemi komple değişiyor, artık
## verilen hasarın %'liğini yenilemiyor - %X can çalma = %X ihtimalle
## isabet halinde 1 can yeniler") - eskiden lifesteal_percent, hasarın
## GameManager.LIFESTEAL_EFFECTIVENESS ile ölçeklenmiş bir KATINI can olarak
## geri veren bir ÇARPANDI. Artık hasar MİKTARINDAN tamamen BAĞIMSIZ: her
## gerçek isabette (amount>0) sabit 1 can yenileme İHTİMALİ.
## LIFESTEAL_EFFECTIVENESS eski formüle özgüydü, burada artık kullanılmıyor.
func on_damage_dealt(amount: float, is_area: bool = false) -> void:
	## Ruhani Yetenek "Adc": aktifken +%2 can emme eklenir (bkz. spirit_lifesteal). Yetenek evrimi Elara "Kan Oku": Gerçek
	## Hasar (E) aktifken +%10 can çalma (oyunun can çalma kuralıyla: isabet başına o ihtimalle +1 can).
	var total_lifesteal: float = get_total_lifesteal()
	if is_dead or lifesteal_blocked or total_lifesteal <= 0.0 or amount <= 0.0:
		return
	## Kan Ağlayan: can doluyken can çalma kalkana yazılır (aynı şans kuralı).
	if health >= max_health:
		if has_item("kan_aglayan"):
			var chance_full: float = total_lifesteal * (GameManager.LIFESTEAL_EFFECTIVENESS if is_area else 1.0) * lifesteal_tick_mult
			if randf() < chance_full:
				_item_lifesteal_overflow(GameManager.LIFESTEAL_HEAL * heal_power_mult())
		elif _mt.has("tasan_sifa"): ## Ruh Ağacı "Taşan Şifa": dolu canda can çalma kalkana (madde 888)
			if randf() < total_lifesteal * (GameManager.LIFESTEAL_EFFECTIVENESS if is_area else 1.0) * lifesteal_tick_mult:
				_meta_overheal(GameManager.LIFESTEAL_HEAL * heal_power_mult() * _meta_lifesteal_mult())
		return
	## KULLANICI İSTEĞİ (2026-09-21): "Can emme bundan sonra alan hasarı vuran skillerde ve silahlarda sadece %33 geçerli
	## olmalı" - alan hasarı isabetlerinde şans, LIFESTEAL_EFFECTIVENESS ile çarpılır (tek hedefli isabetlerde tam).
	var chance: float = total_lifesteal * (GameManager.LIFESTEAL_EFFECTIVENESS if is_area else 1.0) * lifesteal_tick_mult
	if randf() < chance:
		var ls_heal: float = GameManager.LIFESTEAL_HEAL * heal_power_mult() * _meta_lifesteal_mult()
		_meta_overheal(health + ls_heal - max_health)
		health = min(max_health, health + ls_heal)
		health_changed.emit(health, max_health)


## Kullanıcı isteği: "herkes kimin exp topladığından bağımsız olarak AYNI
## ANDA level atlamalı." EXP zaten paylaşılıyordu (share_xp RPC) ama SENKRON
## DEĞİLDİ: eskiden ham (bonussuz) miktar yayınlanıyor, HER oyuncu bunu
## KENDİ exp_gain_percent'iyle (Deneyim Defteri gibi kart yükseltmeleri -
## her oyuncu farklı kartlar seçebilir) tekrar çarpıyordu. Yani toplayanın
## bonusu bir kez, alıcının bonusu bir kez daha uygulanıyor, zamanla can
## sayıları birbirinden kayıyordu (bkz. kullanıcı bildirimi: "bir karakter
## level atlayınca diğeri atlamış sayılmıyor"). Artık NİHAİ (bonus dahil)
## miktar TOPLAYANIN bonusuyla BİR KEZ hesaplanıp olduğu gibi (bkz.
## _apply_xp_raw - başka çarpım YOK) herkese yayılıyor - böylece xp/level
## durumu her zaman bit bir eş kalır.
## Yerel oyuncu XP orbu topladığında ses ve Hasat Çantası tetiklemesi
func on_xp_collected() -> void:
	if is_dead:
		return
	_play_xp_pickup_sound()
	_xp_orb_item_effects()


## Küre başına tetiklenen eşya etkileri (ses hariç): Ruhların Akışı yığını + XP can şansı.
func _xp_orb_item_effects() -> void:
	_item_on_xp_orb()
	if item_xp_heal_chance > 0.0 and health < max_health and randf() < item_xp_heal_chance:
		health = min(max_health, health + 1.0)
		health_changed.emit(health, max_health)


## Birleşen XP küresi (bkz. drop_merge.gd) tek toplamada birden çok küre yerine geçer: ilk küre on_xp_collected ile (ses dahil),
## kalanlar buradan - birleştirme küre sayısına bağlı eşyaları zayıflatmasın. Ses tek kalır (aynı anda onlarca ses olmasın).
func on_xp_collected_extra(extra: int) -> void:
	if is_dead:
		return
	for i in mini(extra, 32):
		_xp_orb_item_effects()


## Ortak takım seviyesi atlandığında GameManager tarafından tetiklenir - her
## çağrı TAM OLARAK +1 seviye demektir (bkz. game_manager.gd _level_up_team/
## set_team_xp_state - toplu "yakalama" senkronunda bile seviye başına AYRI
## AYRI emit ediliyor), bu yüzden burada eklenen saldırı gücü/can hiç
## atlanmadan/katlanmadan her seviyede bir kez uygulanır (kullanıcı isteği:
## "level başına herkes fazladan 1 saldırı gücü ve 1 can kazanacak" - bu,
## level-up ekranındaki kart seçimine EK, kart neyse ondan bağımsız).
## DÜZELTME (kullanıcı isteği: "Level başına karakterlere verilen saldırı
## gücü miktarını 2 ye çıkarıp kazanılan can miktarını da 5'e çıkar.") - +1/+1
## yerine artık +2 saldırı gücü/+5 can her seviyede.
## SONRAKİ TUR (kullanıcı isteği: "Level başına gelen can oranını 10 dan 20 ye
## yükseltip level başına artan saldırı gücü oranını da 1 den 2 ye yükselt"):
## hedef değerler +20 can / +2 saldırı gücü. Kod bu turdan ÖNCE +5 can / +2
## saldırı gücü idi (kullanıcının andığı 10/1 değerleri kodda hiç yoktu) - yani
## saldırı gücü zaten hedefteydi, sadece can 5 -> 20 oldu. İki değer de tek
## yerde, sabit olarak burada duruyor (başka kopyası yok).
## Kullanıcı isteği (2026-09-24 denge turu): geç oyunda AP'nin yarısı bu bedava artıştan geliyordu - 10. seviyeden
## SONRAKİ her seviye (11+) yarısını verir (LATE_*). Seviye 2-10 (Kademe 1-2 civarı) birebir aynı kaldı.
## 2026-10-14 (kullanıcı: "15 yap", "11 seviyeden sonrası da öyle olsun"): her seviye +15 can (LATE de 15).
## 2026-11-19 (kullanıcı): KARAKTER BAŞINA seviye artışı - yukarıdaki sabitler (LEVEL_UP_* ortak 15/2 ve 11+ dilimi) KALDIRILDI; Can / Saldırı Gücü /
## Can Yenilenmesi artık Characters.LEVEL_GAINS tablosundan, her seviyede aynı miktar (docs/balans/level_basi_stat_ince_ayar.html, madde 789).
func on_team_leveled_up(new_level: int) -> void:
	level = new_level
	max_item_slots = level
	var gains: Dictionary = Characters.get_level_gains(GameManager.selected_char_id)
	var health_gain: float = float(gains["hp"])
	max_health += health_gain
	health += health_gain
	health_changed.emit(health, max_health)
	damage_bonus += float(gains["ap"])
	heal_regen_card_bonus += float(gains["regen"]) ## 5 sn'de +N stat yenilenmesi (kart/eşya/Ruh Mağazası ile aynı birikim)
	_apply_weapon_bonuses()


func _process_xp_streak(delta: float) -> void:
	if xp_streak_timer <= 0.0:
		return
	xp_streak_timer -= delta
	if xp_streak_timer <= 0.0:
		xp_pickup_streak = 0


func _play_xp_pickup_sound() -> void:
	xp_pickup_streak = min(xp_pickup_streak + 1, XP_STREAK_MAX)
	xp_streak_timer = XP_STREAK_RESET_TIME
	var pitch: float = 1.0 + xp_pickup_streak * XP_STREAK_PITCH_STEP
	var delay: float = _xp_sound_queue_count * XP_SOUND_STAGGER_DELAY
	_xp_sound_queue_count += 1
	if delay <= 0.0:
		_fire_xp_sound(pitch)
	else:
		get_tree().create_timer(delay).timeout.connect(_fire_xp_sound.bind(pitch))


## _play_xp_pickup_sound() tarafından, aralarına minicik bir gecikme konularak
## sırayla çağrılır - $XPPickupSound'un kendisini DEĞİL, onun stream/volume/
## menzil ayarlarını kopyalayan geçici bir çalıcı kullanır, böylece birden
## fazlası gerçekten aynı anda/üst üste (hafif kaymalı) çalabilir.
func _fire_xp_sound(pitch: float) -> void:
	if not is_instance_valid(self):
		return
	_xp_sound_queue_count = max(0, _xp_sound_queue_count - 1)
	if not xp_pickup_sound or not xp_pickup_sound.stream:
		return
	var s := AudioStreamPlayer2D.new()
	s.stream = xp_pickup_sound.stream
	s.volume_db = xp_pickup_sound.volume_db
	s.max_distance = xp_pickup_sound.max_distance
	s.pitch_scale = pitch
	add_child(s)
	s.play()
	s.finished.connect(s.queue_free)


## Kullanıcı isteği (bkz. yukarıdaki "4 yürüme sesi" notu): karakter GERÇEKTEN
## hareket ederken, belli bir ARALIKLA (WALK_STEP_INTERVAL) rastgele bir adım
## sesi çalar - yani "yürüme sesi" artık kesintisiz bir döngü değil, adım adım
## gelen tek seferlik sesler.
##
## Hız eşlemesi karakterin O ANKİ GERÇEK hareket hızından yapılıyor: velocity
## (bkz. _physics_process'te üretildiği satır, knockback hariç) taban hıza
## bölünür ve çıkan oran hem adım aralığını böler hem pitch'i çarpar. Formülü
## elle tekrarlamak yerine velocity okunduğu için girdi miktarı, hız kartı,
## Deri Çizme/Kitelama Seti, Rüzgar Hızı, Şimşek Hız Modu, Oakley'nin geçici
## hız buff'ı ve yavaşlatıcı etkilerin HEPSİ kendiliğinden yansır (sınırlar:
## bkz. WALK_SPEED_RATIO_MIN/MAX - yavaşlatıcı etkilerde aşırı seyrek/kalın,
## aşırı hızda ise tiz cıvıltıya dönmesini engeller).
func _update_walk_sound(is_moving: bool, delta: float) -> void:
	if _walk_sounds.is_empty():
		return
	if not is_moving:
		## Adımlar tek seferlik sesler: durunca sadece YENİ adım planlamayı
		## bırakıyoruz (çalmakta olan adım kendi kendine biter - kesmek sesi
		## bozuk/tık diye duyururdu). Sayaç sıfırlandığı için tekrar hareket
		## etmeye başlanır başlanmaz ilk adım GECİKMESİZ duyulur.
		_walk_step_timer = 0.0
		return
	## Karakterin O ANKİ GERÇEK hareket hızı: velocity doğrudan kullanıldığı için
	## girdi miktarı, hız kartları/yetenekleri ve yavaşlatıcı etkilerin HEPSİ
	## kendiliğinden orana yansır (bkz. _physics_process'te velocity'nin
	## üretildiği satır). _knockback_velocity ÇIKARILIYOR çünkü o karakterin
	## kendi yürüyüşü değil, dışarıdan itilmedir - çıkarılmazsa geri itilirken
	## pitch/aralık oranı fırlayıp bir anda onlarca adım sesi çalardı.
	var own_velocity: Vector2 = velocity - _knockback_velocity
	var speed_ratio: float = clampf(own_velocity.length() / maxf(speed, 1.0), WALK_SPEED_RATIO_MIN, WALK_SPEED_RATIO_MAX)
	_walk_step_timer -= delta
	if _walk_step_timer > 0.0:
		return
	## Hız arttıkça aralık kısalır - karakter hızlandıkça adımlar sıklaşır -
	## ama bkz. WALK_STEP_INTERVAL_SPEED_INFLUENCE üstündeki not: aralık
	## speed_ratio'nun SÖNÜMLENMİŞ (1.0'a yaklaştırılmış) haline bölünüyor,
	## yoksa yüksek hızlarda adımlar "spamlanıyor" gibi geliyordu. Pitch
	## (_play_walk_step) hâlâ tam speed_ratio'yu kullanıyor.
	var interval_speed_ratio: float = 1.0 + (speed_ratio - 1.0) * WALK_STEP_INTERVAL_SPEED_INFLUENCE
	_walk_step_timer = WALK_STEP_INTERVAL / interval_speed_ratio
	_play_walk_step(speed_ratio)


## Adım seslerinden RASTGELE, o an ÇALMAYAN birini seçip çalar.
##
## "O an çalmayan" seçimi küçük bir çalıcı HAVUZU görevi görür: hızlı yürürken
## aralık 0.2sn'ye kadar inerken sesler ~0.3sn sürdüğü için adımlar üst üste
## biner - tek bir AudioStreamPlayer2D olsaydı her yeni adım .play() ile
## bir önceki adımın sesini KESERDİ (bkz. _fire_xp_sound'daki aynı sorun).
## Dördü de çalıyorsa bu adım atlanır (pratikte olmaz: en fazla 2 tanesi
## aynı anda çalar).
func _play_walk_step(speed_ratio: float) -> void:
	var available: Array[AudioStreamPlayer2D] = []
	for step_sound in _walk_sounds:
		if not step_sound.playing:
			available.append(step_sound)
	if available.is_empty():
		return
	var chosen: AudioStreamPlayer2D = available.pick_random()
	## Çok küçük rastgele sapma HER adımda yeniden hesaplanır (kullanıcı
	## isteği) - sesin hep aynı kayıt olduğu belli olmasın diye.
	chosen.pitch_scale = speed_ratio * randf_range(1.0 - WALK_SOUND_PITCH_JITTER, 1.0 + WALK_SOUND_PITCH_JITTER)
	chosen.play()


## Adım sesi olarak kullanılacak TÜM çalıcıları toplar. Sahnede elle liste
## tutmak yerine player.tscn'in çocukları taranıyor: yeni bir adım sesi eklemek
## için sahneye "WalkSound5" adında (ya da "walk_sounds" grubunda) yeni bir
## AudioStreamPlayer2D koymak yeterli - script değişikliği gerekmez.
func _collect_walk_sounds() -> Array[AudioStreamPlayer2D]:
	var out: Array[AudioStreamPlayer2D] = []
	for child in get_children():
		if child is AudioStreamPlayer2D and (String(child.name).begins_with("WalkSound") or child.is_in_group("walk_sounds")):
			out.append(child)
	return out


## Level atlama kartlarının verdiği bonuslar - level atlama kolaylaştırıldığı
## için (bkz. level_up()'taki 1.2->1.12 değişikliği) daha sık kart seçileceği
## için her kartın tek başına verdiği bonus yarı yarıya düşürüldü (eski
## değerlerin yorumlarda görülebilir) - toplamda dengeyi korumak için.
##
## Kullanıcı isteği: "seviye atlarken verilen statlar %30 artsın (stat
## miktarları 2.3 3.7 tarzı olmasın, yuvarlayarak tamamla - 2.3 yerine 2.5,
## 3.7 yerine 4 gibi)". Aşağıdaki tüm kart bonusları eski değerin ×1.3'ü
## alınıp _nice_up() ile YUKARI (asla aşağı değil, kart zayıf hissettirmesin
## diye) en yakın "güzel" adıma yuvarlanarak hesaplandı - mutlak puan
## statlar (hız, zırh, hasar, menzil vb.) 0.5'in katına, yüzdesel statlar
## (kritik şans, sıyrılma, kalkan emilimi vb.) %0.5'in (0.005) katına.
func _nice_up(value: float, step: float = 0.5) -> float:
	return ceil(value / step) * step


## Kullanıcı isteği: "level atlama kartlarının tier'ı olucak, 4 tier olucak...
## ilk tierın bir kat fazla hali olarak verecek her tierda" - tier level_up_
## screen.gd'de kart başına rastgele seçilir (üst tierlar daha nadir, bkz. o
## dosyadaki TIER_WEIGHTS/_roll_tier) ve buraya iletilir. Tier N, Tier 1'in
## verdiği bonusun TAM N KATINI verir (tier=1 -> ×1, eskisiyle birebir aynı
## davranış - varsayılan parametre de bu yüzden 1).
func apply_upgrade(id: String, tier: int = 1) -> void:
	upgrade_counts[id] = upgrade_counts.get(id, 0) + 1
	upgrade_log.append([id, tier]) ## geri katılım için kart günlüğü (bkz. get_rejoin_snapshot)
	## DÜZELTME (kullanıcı isteği: "level atlama kartlarının her tier başına
	## artışını %30 yapalım") - bkz. level_up_screen.gd _scaled_desc_value()
	## içindeki BİREBİR AYNI formül - ikisi de tier1=×1.0, tier2=×1.3,
	## tier3=×1.6, tier4=×1.9 versin diye asla sapamaz (kart NE YAZIYORSA
	## GERÇEKTE de o kadar uygulanmalı).
	var tier_mult: float = 1.0 + float(tier - 1) * 0.3
	match id:
		"speed":
			## Kullanıcı isteği: flat sayı yerine yüzdesel, kart başına +%4.
			speed_card_percent += 0.04 * tier_mult
		"max_health":
			## Kullanıcı isteği (2026-09-25): tier 1..4 = 20 / 35 / 50 / 70 (2026-10-14; eskiden 15 / 24 / 30 / 38) - elle verilen merdiven, tier_mult eğrisi
			## KULLANILMAZ (bkz. TierSystem.health_card_for_tier - kartta gösterilen sayıyla TEK kaynak). BUG DÜZELTMESİ:
			## eskiden burada _nice_up(10*1.3) = 13 uygulanıyordu ama kart "+10" yazıyordu (kart ile gerçek değer sapmıştı).
			var health_bonus: float = TierSystem.health_card_for_tier(tier)
			max_health += health_bonus
			health += health_bonus
			health_changed.emit(health, max_health)
		"damage":
			## Kullanıcı isteği: kart başına saldırı gücü bonusu 2.5 -> 6.
			damage_bonus += 6.0 * tier_mult
			_apply_weapon_bonuses()
		"fire_rate":
			## Kullanıcı isteği: kart başına ateş hızı bonusu %5 -> %6.
			var fire_rate_bonus: float = 0.06 * tier_mult
			fire_rate_mult *= (1.0 - fire_rate_bonus)
			_apply_weapon_bonuses()
		"health_regen":
			## Kullanıcı isteği: level up kartlarına "can yenilenmesi" eklendi.
			## heal_regen_bonus (Öykü'nün beceri-tabanlı, GEÇİCİ regen'i) YERİNE
			## bilerek ayrı bir kalıcı biriktiriciye (heal_regen_card_bonus)
			## yazıyor - bkz. o değişkenin üstündeki not, aksi halde beceri
			## bitince bu kartın bonusu da silinirdi. _process_regen() ikisini
			## toplayıp tik başına düz can olarak uyguluyor.
			## Kullanıcı isteği: "level atlama kartlarındaki can yenilenmesi
			## oranını 0.75'den 0.50'ye düşür" - eskiden _nice_up(1.3)*0.5=0.75,
			## şimdi doğrudan 0.5.
			heal_regen_card_bonus += TierSystem.regen_card_for_tier(tier) ## 2026-10-10: kademe 1-4 = 2/4/6/8 (kullanıcı); eskiden HEALTH_REGEN_CARD_PER_TIER x paylaşılan eğri
		"shield_protection":
			## DÜZELTME (kullanıcı isteği: "kalkan emilimi statının adını
			## kalkan soğurma olarak değiştir ve level atlama kartlarına
			## kalkan soğurma statlarını ekle (level başına %4). Kalkan
			## soğurma en fazla %92 olsun, fazladan kalkan soğurma maksimum
			## kalkan olarak statlara eklenecek.") - bu kart daha önce
			## level_up_screen.gd'nin UPGRADES havuzundan çıkarılmıştı, artık
			## "Kalkan Soğurma" adıyla YENİDEN eklendi (bkz. o dosya). Kart
			## başına +%4, cooldown_reduction ile AYNI şekilde bilinçli
			## olarak +%30 kart-güçlendirme çarpanına TABİ DEĞİL. Ham emilim
			## (taban+kart) en fazla %92 (SHIELD_PROTECTION_CAP) - bu kart
			## bunu AŞARSA taşan kısım doğrudan maksimum kalkana
			## (shield_max_percent) 1:1 dönüşür (kullanıcı isteği: "%1 hasar
			## emilimi %1 ekstra kalkan"), hiç kaybolmaz.
			var protection_bonus: float = 0.04 * tier_mult
			var base_absorption: float = float(_active_shield_type_data().get("absorption", 0.0))
			var uncapped_total: float = base_absorption + shield_protection_bonus + protection_bonus
			if uncapped_total > SHIELD_PROTECTION_CAP:
				var overflow: float = uncapped_total - SHIELD_PROTECTION_CAP
				shield_protection_bonus = SHIELD_PROTECTION_CAP - base_absorption
				shield_max_percent += overflow
				refresh_shield_stats() ## shield_max_percent değişti, tavanı etkiler
			else:
				shield_protection_bonus += protection_bonus
			_recompute_shield_protection()
		"crit_chance":
			var crit_chance_gain: float = _nice_up(0.025 * 1.3, 0.005) * tier_mult ## eskiden 0.025 (ondan önce 0.05), +%30 -> 0.035
			crit_chance_bonus = min(1.0, crit_chance_bonus + crit_chance_gain)
			_apply_weapon_bonuses()
		"crit_damage":
			## Kullanıcı isteği (2026-09-25): "kritik hasar tier 1: %6 ile başlasın, diğer tierlarda ona göre artsın, şu anki
			## hali çok güçlü" - eskiden %16.5 (0.165). Paylaşılan tier eğrisi aynen: %6 / %7.8 / %9.6 / %11.4. Kartta yazan
			## sayı level_up_screen.gd UPGRADES "crit_damage" desc'inden (+%6) - ikisi birlikte değişmeli.
			crit_damage_bonus += CRIT_DAMAGE_CARD_BASE * tier_mult
			_apply_weapon_bonuses()
		"pickup_range":
			## Kart artık yüzdesel (bkz. pickup_range_percent): tier 1 = +%30 (eskiden düz +20 ≈ taban 60'ın %33'ü), tier başına x1.3 aynı eğri.
			pickup_range_percent += 0.30 * tier_mult
		## DÜZELTME (kullanıcı isteği: "zırh delme olmadığından yerini kalkan
		## delme alacak") - eskiden bu kart armor_pen_percent'i arttırıyordu,
		## artık AYNI id/miktar shield_pen_percent'e uygulanıyor (bkz.
		## level_up_screen.gd UPGRADES listesindeki AYNI id'nin "Kalkan Delme"
		## olarak yeniden adlandırılması).
		"shield_pen_percent":
			var shield_pen_gain: float = _nice_up(0.05 * 1.3, 0.005) * tier_mult ## eskiden 0.05 (ondan önce 0.1), +%30 -> 0.065
			shield_pen_percent = min(1.0, shield_pen_percent + shield_pen_gain)
		"exp_gain":
			## Kullanıcı isteği (2026-09-24 denge turu): stat artık GERÇEKTEN uygulanıyor (bkz. xp_orb.gd xp_gain_mult_for) -
			## değeri yarıya indirildi: 0.10 -> 0.05 (kartta yazan "+%5" ile birebir; eskiden kart +%7.5 yazıp +%10 veriyordu).
			exp_gain_percent += 0.05 * tier_mult
		"luck":
			## Her 1 şans puanı yaratıkların birşey düşürme ihtimalini +%1
			## arttırır (bkz. enemy.gd _drop_gold/_drop_food, düz toplama).
			## Kullanıcı isteğiyle kart artık düz puan veriyor (eskiden 0.075,
			## çarpımsal bir yüzde idi).
			## 2026-11-11: 1,5 x tier_mult -> 3 / 3,9 / 4,8 / 5,7 (TierSystem.luck_card_for_tier, kartta gösterilen sayıyla TEK kaynak).
			luck += TierSystem.luck_card_for_tier(tier)
		"range":
			## Kart artık yüzdesel (bkz. weapon_range_bonus): tier 1 = +%12 (eskiden düz +39 ≈ tipik ~325 menzilin %12'si), tier başına x1.3.
			weapon_range_bonus += 0.12 * tier_mult
			_apply_weapon_bonuses()
		"dodge":
			## DÜZELTME (zırh kaldırıldı) - ham sıyrılma en fazla %60
			## (DODGE_CHANCE_CAP); bunu AŞAN kart puanları eskiden zırha
			## dönüşürdü, artık zırh olmadığı için basitçe cap'te duruyor
			## (taşma kaybolur).
			var dodge_gain: float = _nice_up(0.025 * 1.3, 0.005) * tier_mult ## eskiden 0.025 (ondan önce 0.05), +%30 -> 0.035
			dodge_chance = min(1.0, dodge_chance + dodge_gain) ## sınır kullanımda (dodge_cap)
		"knockback":
			## BUG DÜZELTMESİ (kullanıcı bildirimi: "geri tepme yaratıkları geri
			## itmiyor") - kod yolu (weapon.gd _apply_knockback/projectile.gd
			## _apply_knockback -> enemy.gd apply_knockback_force) aslında
			## ÇALIŞIYORDU, sorun büyüklüktü: enemy.gd'nin itiş sönümlemesi
			## (KNOCKBACK_DECAY=1400 px/sn²) öyle hızlı ki eski 19.5'lik bonus
			## saniyenin ~%1'inde sönüp göz ile fark edilmeyen (<1px) bir itiş
			## üretiyordu - oyundaki DİĞER tüm itiş kaynakları (ör. İtici Sprey
			## eşyası _do_repel(), taban itiş 70) zaten kat kat daha büyük
			## değerler kullanıyor. Artık kart başına bonus, o zaten çalışan
			## itiş kaynaklarıyla AYNI mertebede (70) - tek kartla bile
			## gerçekten hissedilir bir itiş oluyor, birkaç kartla üst sınıra
			## (400, bkz. weapon.gd/projectile.gd min(...,400.0)) yaklaşılabilir.
			var knockback_bonus: float = 70.0 * tier_mult
			knockback_stat += knockback_bonus
			## Efektif değere de aynı miktarı ekle: öfke penceresi içinde
			## alınsa bile geçici bonus korunur, pencere dışında birebir.
			knockback_force += knockback_bonus
		"lifesteal":
			## Kullanıcı isteği: "kart seçimlerine can çalma statını ekle" -
			## lifesteal_percent zaten tam çalışan bir mekanizma (bkz.
			## on_damage_dealt),
			## sadece kartla büyütülebilen bir yolu yoktu. Diğer küçük yüzdesel
			## kartlarla (crit_chance +%2.5, dodge +%2.5) kıyasla lifesteal daha
			## güçlü bir stat olduğu için +%1 seçildi.
			## DÜZELTME (kullanıcı isteği: "Can çalma veren tüm statları %70
			## azalt (Kurt Adam ve Pençe hariç)") - +%1 -> +%0.3 (Pençe'nin
			## silah-içi can çalması bu genel karttan bağımsız, DOKUNULMADI).
			## SONRAKİ DÜZELTME (kullanıcı isteği: "Can çalmanı statların 1.
			## kademede 0.3 kademe başına 0.3 arttırarak tekrar düzenle") -
			## diğer TÜM statların kullandığı paylaşılan tier_mult (1.0/1.3/
			## 1.6/1.9, bkz. fonksiyon başı) yerine BİLEREK ham kademe sayısıyla
			## (tier) çarpılıyor - 1.=0.3, 2.=0.6, 3.=0.9, 4.=1.2 düz artış.
			## level_up_screen.gd _scaled_desc_value()'daki "lifesteal" özel
			## dalı bu formülle BİREBİR AYNI kalmalı (bkz. orada).
			## SONRAKİ DÜZELTME (kullanıcı isteği: "can çalma tier 1: %1, tier 2:
			## %1.5, tier 3: %2, tier 4: %2.5") - artık TierSystem.lifesteal_
			## percent_for_tier() (kartta gösterilen sayıyla TEK kaynak).
			lifesteal_percent += TierSystem.lifesteal_percent_for_tier(tier)
		"shield_amount":
			shield_max_percent += _nice_up(0.05 * 1.3, 0.005) * tier_mult ## eskiden 0.05 (ondan önce 0.10), +%30 -> 0.065
			refresh_shield_stats()
		"shield_regen":
			## Madde 380: saniyede yenilenen mana kalkanı (eşya/Ruh Mağazası ile AYNI birikim, bkz. _process_item_shield flat_regen); merdiven TierSystem'de.
			item_shield_regen_flat += TierSystem.shield_regen_card_for_tier(tier)
		"heal_power":
			## Madde 380: sağladığın TÜM can/kalkan büyür (eşya/Ruh Mağazası ile AYNI birikim, bkz. heal_power_mult); merdiven TierSystem'de.
			heal_shield_power += TierSystem.heal_power_card_for_tier(tier)
		"cooldown_reduction":
			## Yeni stat: "Bekleme Süresi Azaltma" - kart başına +%4, üst
			## sınır %60 (bkz. COOLDOWN_REDUCTION_CAP, _activate_skill/
			## _activate_skill2). Bilinçli olarak +%30 kart-güçlendirme
			## çarpanına TABİ DEĞİL - kullanıcı bu statı şimdi tanımlarken
			## değerini doğrudan %4 olarak belirtti.
			var _cdr_before: float = get_cooldown_reduction()
			if cooldown_reduction_percent < COOLDOWN_REDUCTION_CAP: ## sınırdaysa eşya taşmasını ezme (eşya satılırsa ham değer simetrik kalsın)
				cooldown_reduction_percent = min(COOLDOWN_REDUCTION_CAP, cooldown_reduction_percent + 0.04 * tier_mult)
			## DÜZELTME (kullanıcı bildirimi #46: "bekleme süresinde azalma
			## aldığında skillerin bekleme süresi kısalmıyor") - eskiden yeni
			## oran SADECE _activate_skill/_activate_skill2 bir SONRAKİ kez
			## çağrıldığında (yani yetenek bir dahaki kullanımında) devreye
			## giriyordu; o an ZATEN bekleme süresindeyse (skill_state/
			## skill2_state == "cooldown") kalan süre eski (indirimsiz) tam
			## bekleme süresine göre saymaya devam ediyordu - ultiler gibi uzun
			## bekleme süreli yeteneklerde bu, kartın etkisini neredeyse hiç
			## hissettirmiyordu. Artık halihazırda BEKLEMEDEYSE kalan süre de
			## anında yeni orana göre ORANTILI olarak kısaltılıyor.
			if skill_state == "cooldown":
				var raw_cd: float = _skill_timing_for(get_skill_character_id()).get("cooldown", DEFAULT_SKILL_COOLDOWN)
				var new_cd: float = raw_cd * (1.0 - get_cooldown_reduction())
				if _skill_cooldown > 0.0:
					skill_timer *= new_cd / _skill_cooldown
				_skill_cooldown = new_cd
			if skill2_state == "cooldown":
				var raw_cd2: float = _skill2_timing_for(get_skill2_id()).get("cooldown", DEFAULT_SKILL2_COOLDOWN)
				var new_cd2: float = raw_cd2 * (1.0 - get_cooldown_reduction())
				if _skill2_cooldown > 0.0:
					skill2_timer *= new_cd2 / _skill2_cooldown
				_skill2_cooldown = new_cd2
			_rescale_charge_timers(_cdr_before) ## yük dolumları (Korsan E, Assasin E, Şaman Q, Hazel R)
		_:
			if LevelSpecialCardsScript.is_trade(id):
				_apply_trade_card(id, tier)
	## Madde 379: PLAIN_COSTS'ta bedeli olan düz stat kartı da BEDEL öder (takaslar kendi yolunda ödedi); aynı zemin kuralı (_trade_apply_stat).
	if LevelSpecialCardsScript.has_cost(id) and not LevelSpecialCardsScript.is_trade(id):
		_trade_apply_stat(LevelSpecialCardsScript.cost_stat(id), LevelSpecialCardsScript.cost_value(id, tier), false)
		_apply_weapon_bonuses() ## saldırı hızı bedeli silahların bekleme süresini etkiler
	stats_changed.emit()


## TAKAS kartı (madde 367): kazanç + bedel TEK yerden (level_special_cards.gd DEFS) okunur. Bedel zeminlere (MIN_*) saygı duyar; zemindeki
## stat için bedelli takas zaten teklif edilmez (LevelSpecialCards.can_pay), bu yalnız kademe 4 bedelinin son adımını yutar.
func _apply_trade_card(id: String, tier: int) -> void:
	_trade_apply_stat(LevelSpecialCardsScript.gain_stat(id), LevelSpecialCardsScript.gain_value(id, tier), true)
	_trade_apply_stat(LevelSpecialCardsScript.cost_stat(id), LevelSpecialCardsScript.cost_value(id, tier), false)
	_apply_weapon_bonuses()


func _trade_apply_stat(stat: String, amount: float, gain: bool) -> void:
	if stat == "" or amount <= 0.0:
		return
	match stat:
		"damage":
			damage_bonus = maxf(0.0, damage_bonus + (amount if gain else -amount))
		"max_health":
			var new_max: float = max_health + amount if gain else maxf(LevelSpecialCardsScript.MIN_MAX_HEALTH, max_health - amount)
			var applied: float = new_max - max_health
			max_health = new_max
			## Kazançta düz Can kartı gibi mevcut cana da eklenir; bedelde mevcut can yeni tavana çekilir.
			health = clampf(health + maxf(applied, 0.0), 1.0, max_health)
			health_changed.emit(health, max_health)
		"speed":
			speed_card_percent = speed_card_percent + amount if gain else maxf(LevelSpecialCardsScript.MIN_SPEED_CARD, speed_card_percent - amount)
		"fire_rate":
			## Düz kartla aynı: kazanç aralık çarpanını düşürür; bedel tersine 1/(1-x) ile uzatır (yüzde tam -%x saldırı hızı olur).
			var f: float = maxf(0.2, 1.0 - amount)
			fire_rate_mult = fire_rate_mult * f if gain else minf(LevelSpecialCardsScript.MAX_INTERVAL_MULT, fire_rate_mult / f)
		"lifesteal":
			lifesteal_percent = maxf(0.0, lifesteal_percent + (amount if gain else -amount))
		"shield":
			shield_max_percent = shield_max_percent + amount if gain else maxf(LevelSpecialCardsScript.MIN_SHIELD_PERCENT, shield_max_percent - amount)
			refresh_shield_stats()
		## Madde 401: yeni takas kartlarının kazanç statları - düz kartlarla AYNI birikimler (crit_chance_bonus / crit_damage_bonus / dodge_chance);
		## sınırlar kullanımda uygulanır (dodge_cap, kritik şansı 1,0'da kırpılır), yeni değer silahlara _apply_trade_card sonunda itilir.
		"crit_chance":
			crit_chance_bonus = clampf(crit_chance_bonus + (amount if gain else -amount), 0.0, 1.0)
		"crit_damage":
			crit_damage_bonus = maxf(0.0, crit_damage_bonus + (amount if gain else -amount))
		"dodge":
			dodge_chance = clampf(dodge_chance + (amount if gain else -amount), 0.0, 1.0)


# ---------- Skills ----------

## DÜZELTME (kullanıcı isteği: "Melek karakterinin Q yeteneğinin bekleme
## süresini %30 arttır") - skill id 1 (Can Basma) Oakley'yle PAYLAŞILIYOR
## (bkz. characters.gd DEFS[10]/DEFS[2] "skill":1 notu, _skill2_timing_for
## id 10'daki AYNI paylaşım deseni) - SKILL_TIMING[1]'i doğrudan değiştirmek
## Oakley'yi de etkilerdi, bu yüzden Melek için ayrı bir bekleme süresi
## döndürülüyor, Oakley (ve varsayılan) SKILL_TIMING[1]'deki 20sn'de kalıyor.
const MELEK_CAN_BASMA_COOLDOWN := 26.0 ## 20sn * 1.3

## Üç zamanlama fonksiyonu da yetenek evrimlerinin süre/bekleme değişikliklerini (_evo_timing) uygular - yeteneğin kendi
## akışı, HUD halkası ve ipucu AYNI değeri görür.
func _skill_timing_for(char_id: int) -> Dictionary:
	if char_id == 1 and GameManager.selected_char_id == 10:
		var base: Dictionary = SKILL_TIMING.get(1, {"duration": DEFAULT_SKILL_DURATION, "cooldown": DEFAULT_SKILL_COOLDOWN})
		return _evo_timing(char_id, {"duration": base.get("duration", DEFAULT_SKILL_DURATION), "cooldown": MELEK_CAN_BASMA_COOLDOWN})
	return _evo_timing(char_id, SKILL_TIMING.get(char_id, {"duration": DEFAULT_SKILL_DURATION, "cooldown": DEFAULT_SKILL_COOLDOWN}))


## DÜZELTME: skill2 id 10 ÜÇ karakter arasında PAYLAŞILIYOR - Şovalye (roster
## id 7, Kalkan Yenileme - kullanıcı isteği: "bekleme süresi 50 saniye
## olacak"), Melek (roster id 10, kendi asıl Kalkan Yenileme'si, paylaşılan
## tablodaki varsayılan bekleme ile) VE Oakley (roster id 2, kullanıcı
## isteği "Oakley yeni yetenekleri" ile Kalkan Yenileme'nin YERİNİ ALAN
## Sarmaşıklar - "16sn bekleme", SADECE Oakley - bkz. "Oakley ve Melek aynı
## karakter değil, Melek'e dokunma" düzeltmesi). SKILL2_TIMING[10]'u
## doğrudan değiştirmek Şovalye/Melek'i de etkilerdi, bu yüzden Şovalye ve
## Oakley için ayrı bekleme süresi döndürülüyor - "duration" (6sn, hepsinde
## aynı) paylaşılan tablodan geliyor.
const SOVALYE_KALKAN_YENILEME_COOLDOWN := 22.5 ## kullanıcı isteği (2026-09-24): "Şovalye adamın E yeteneğinin bekleme süresini 25 saniyeye düşür" (eskiden 50); 2026-10-10: %10 daha kısa (25 -> 22,5)
const OAKLEY_VINES_COOLDOWN := 16.0
## DÜZELTME (kullanıcı isteği: "Melek karakterinin E yeteneğinin bekleme
## süresini %15 arttır") - üstteki Şovalye/Oakley ayrımıyla AYNI desen,
## Melek'in kendi Kalkan Yenileme'si (id 10, paylaşılan varsayılan 15sn).
const MELEK_KALKAN_YENILEME_COOLDOWN := 17.25 ## 15sn * 1.15

func _skill2_timing_for(skill2_id: int) -> Dictionary:
	if skill2_id == 10:
		var base: Dictionary = SKILL2_TIMING.get(10, {"duration": DEFAULT_SKILL2_DURATION})
		if GameManager.selected_char_id == 7:
			return {"duration": base.get("duration", DEFAULT_SKILL2_DURATION), "cooldown": SOVALYE_KALKAN_YENILEME_COOLDOWN}
		if GameManager.selected_char_id == 2:
			return _evo_timing(skill2_id, {"duration": base.get("duration", DEFAULT_SKILL2_DURATION), "cooldown": OAKLEY_VINES_COOLDOWN})
		if GameManager.selected_char_id == 10:
			return _evo_timing(skill2_id, {"duration": base.get("duration", DEFAULT_SKILL2_DURATION), "cooldown": MELEK_KALKAN_YENILEME_COOLDOWN})
	return _evo_timing(skill2_id, SKILL2_TIMING.get(skill2_id, {"duration": DEFAULT_SKILL2_DURATION, "cooldown": DEFAULT_SKILL2_COOLDOWN}))


func _skill3_timing_for(skill3_id: int) -> Dictionary:
	return _evo_timing(skill3_id, SKILL3_TIMING.get(skill3_id, {"duration": DEFAULT_SKILL2_DURATION, "cooldown": DEFAULT_SKILL2_COOLDOWN}))


## Kullanıcı isteği: "Tüm karakterlerin Temel yetenekleri artık mevcut
## kalkanı kullanmayacak. Temel yetenekler %4 maksimum kalkan ve 20 kalkan
## eksiltecek, ultiler ise %8 maksimum kalkan ve 40 kalkan eksiltecek." -
## eski "mevcut kalkanın X%'i" formülü tamamen kaldırıldı, artık HER ZAMAN
## maksimum kalkana göre sabit bir maliyet (yüzde + düz miktar) hesaplanıyor.
## DÜZELTME (kullanıcı isteği, 2. tur: "yetenekler kullanım bedeli için
## gereken kalkan olmazsa çalışmayacak") - eskiden kalkan yetersizse (ya da
## item_shield_max=0) yetenek YİNE DE tetikleniyordu (best-effort harcama).
## Artık öyle DEĞİL - bkz. hemen aşağıdaki _has_enough_ability_shield ve
## çağıran yerlerdeki ön kontrol.
const SKILL2_SHIELD_COST_PERCENT_OF_MAX := 0.04
const SKILL2_SHIELD_COST_FLAT := 20.0
const SKILL_SHIELD_COST_PERCENT_OF_MAX := 0.08
const SKILL_SHIELD_COST_FLAT := 40.0

## DÜZELTME (kullanıcı isteği: "bundan sonra yetenekler kullanım bedeli için
## gereken kalkan olmazsa çalışmayacak") - eskiden maliyet HER ZAMAN "elde
## ne kadar kalkan varsa o kadarı harcanıp 0'da dur" şeklinde best-effort
## uygulanıyordu (bkz. altındaki yorumun eski hali), yetenek kalkan yetersiz
## olsa BİLE tetikleniyordu. Artık her karakter oyuna standart kalkanla
## başladığı için (bkz. game_manager.gd shield_standart_level) bu maliyet
## GERÇEK bir kısıt haline getirildi - bkz. _has_enough_ability_shield,
## çağıran yerlerdeki (skill/skill2/büyücü varyasyonu) ön kontrol.
## BUG DÜZELTMESİ (kullanıcı bildirimi 2026-09-25: "kalkan bağında en son kalkanı biten kişi kalkanı olan bağ kurduğu
## kişinin kalkanıyla skill kullanamıyordu"): hasar emiliminde partnerin kalkanı zaten ödünç alınıyordu (bkz.
## _kalkan_bagi_borrow_absorb) ama yetenek bedeli kontrolü SADECE kendi kalkanına bakıyordu. Artık Kalkan Bağı açıkken
## kendi kalkanı yetmeyen oyuncu eksik kısmı partnerinin kalkanından karşılar (bkz. _kalkan_bagi_borrow_cost). Bütün
## yetenek bedelleri (Q/E/R, Büyücü varyasyonları, Hadime Q'nun saniyelik bedeli) bu iki fonksiyondan geçer - tek yer.
func _has_enough_ability_shield(cost: float) -> bool:
	if _mt.has("kan_buyusu"): ## Ruh Ağacı "Kan Büyüsü" (madde 888): bedel candan, 1 canın altına inmez -> hep yeter
		return true
	return cost <= 0.0 or item_shield_hp + _kalkan_bagi_borrowable_shield() >= cost


func _spend_ability_shield_cost(amount: float) -> void:
	if amount <= 0.0:
		return
	if _mt.has("kan_buyusu"):
		health = maxf(minf(health, 1.0), health - amount * _mt_v("kan_buyusu", "hp_rate"))
		health_changed.emit(health, max_health)
		return
	var from_own: float = minf(item_shield_hp, amount)
	if from_own > 0.0:
		var before: float = item_shield_hp
		item_shield_hp = max(0.0, item_shield_hp - from_own)
		item_shield_changed.emit(item_shield_hp, item_shield_max)
		## Kullanıcı isteği (Kalkan Bağı): "yetenek bedellerinden giden kalkanlar... yansıtılır".
		_kalkan_bagi_mirror(item_shield_hp - before)
	if amount - from_own > 0.0:
		_kalkan_bagi_borrow_cost(amount - from_own)


func _activate_skill2() -> void:
	var skill2_id: int = get_skill2_id()
	if skill2_id == 0:
		return
	## Necromancer E (Kemik Okçusu, id 20): ruh / okçu sınırı yetmiyorsa kalkan ödemeden ve beklemeye girmeden çık.
	if skill2_id == 20 and not _necro_can_summon("archer"):
		return
	## Kalkanla İLGİLİ yetenekler bu maliyetten muaf - kullanıcı isteği:
	## "kalkan yenileyen veya kalkanla ilgili yetenekler harcamasın." Kalkan
	## Yenileme (id 10, Şovalye'nin TEMEL/E yeteneği) kalkanı zaten
	## YENİLEDİĞİ için önce onu harcamak anlamsız/kendiyle çelişkili olurdu.
	## DÜZELTME (kullanıcı isteği: "Oakley yeni yetenekleri") - id 10 artık
	## Oakley'de FARKLI bir yetenek (Sarmaşıklar, kalkanla İLGİSİZ bir
	## hasar/sabitleme yeteneği) - SADECE Oakley için muafiyetin ARTIK bir
	## anlamı yok (Melek ve Şovalye hâlâ gerçek Kalkan Yenileme kullanıyor,
	## dolayısıyla hâlâ muaf) - bu yüzden muafiyet id YERİNE karaktere göre
	## kontrol ediliyor.
	## Yetenek Kitabı: bkz. item_skill_shield_cost_reduction üstündeki yorum.
	var skill2_shield_cost: float = (item_shield_max * SKILL2_SHIELD_COST_PERCENT_OF_MAX + SKILL2_SHIELD_COST_FLAT) * (1.0 - item_skill_shield_cost_reduction)
	## Shaman Kalkan Totemi (id 26, 2026-09-29'da Q'dan E'ye) kalkan VEREN bir yetenek - Q'daki eski muafiyetini korur.
	## Büyücü Arcane Lanet (22): 2026-10-10 buff ile kalkan HARCAMAZ (4 sn beklemeyle dakikada ~15 kullanım kalkanı eritiyordu).
	## DASH yetenekleri E'de (2026-11-12): Talon Hamle Vuruşu (38, "hiç kalkan harcamaz" - kullanıcı isteği) + Elara Sıvışma (12, "Kalkan harcamaz")
	## Q'daki eski muafiyetlerini (char_id != 38 / != 12) buraya taşıdı.
	var is_shield_related_skill2: bool = (skill2_id == 10 and GameManager.selected_char_id != 2) or skill2_id == 26 or skill2_id == 22 or skill2_id == 38 or skill2_id == 12 or _evo_skill_free("skill2")
	## Vampir Çocuk TEMEL'i (Yarasa Formu, id 41) kalkan YERİNE maksimum canın %4'ünü harcar - can
	## yetmiyorsa hiç tetiklenmez (bkz. _vampir_try_pay_health), kalkan bedeli ödenmez.
	if skill2_id == 41:
		if not _vampir_try_pay_health(_vampir_skill_health_cost(VAMPIR_SKILL_COST_PERCENT), true):
			return
	elif not is_shield_related_skill2:
		## Kullanıcı isteği: "yetenekler kullanım bedeli için gereken kalkan
		## olmazsa çalışmayacak" - yetersizse bekleme süresine HİÇ girmeden
		## (Necromancer'ın ruh/korsan'ın bomba kontrolleriyle AYNI desen)
		## tetiklenmeden çıkılıyor.
		if not _has_enough_ability_shield(skill2_shield_cost):
			_spawn_floating_text("MANA YETERSİZ", Color(0.4, 0.7, 1.0))
			return
		_spend_ability_shield_cost(skill2_shield_cost)
	## Kullanıcı isteği: "yetenek kullanıldıktan sonra kalkan yenilenme hızı,
	## kalkan yenilenme bekleme süresi kadar boyunca %50 daha yavaş
	## yenilenecek" - kalkan harcansın harcanmasın HER TEMEL yetenek
	## kullanımında tetiklenir (bkz. item_shield_ability_slow_timer/
	## _process_item_shield).
	item_shield_ability_slow_timer = ABILITY_SLOW_DURATION
	var timing: Dictionary = _skill2_timing_for(skill2_id)
	_skill2_duration = timing["duration"]
	## (Assasin Gölge Adımı'nın odak süresi - madde 533 - 2026-11-12'den beri Q'da: _activate_skill() id 30'da _skill_duration'a ekler.)
	## Bekleme Süresi Azaltma statı (level kartı, bkz. apply_upgrade
	## "cooldown_reduction") - üst sınır COOLDOWN_REDUCTION_CAP.
	_skill2_cooldown = timing["cooldown"] * (1.0 - get_cooldown_reduction())
	skill2_state = "active"
	skill2_timer = _skill2_duration
	skill2_total_elapsed = 0.0
	_talon_add_passive_stack()
	_assasin_passive_on_skill_used()
	## DÜZELTME (kullanıcı bildirimi: "neredeyse hiçbir karakter yetenek
	## kullanımında spellcast animasyonunu kullanmıyor kullanması gerekiyor")
	## - _activate_skill() (ULTİ) bunu zaten yapıyordu, TEMEL (E) için AYNI
	## tetikleme burada eksikti (Büyücü Kız'ın kendi bypass yolu -
	## _buyucu_try_activate_variation - hariç, o zaten kendi spellcast'ini
	## çalıyor, buraya hiç ulaşmıyor). Vampir'in Yarasa Formu (id 41) hariç: dönüşüm kendi
	## "bat_*" animasyonunu oynatır (bkz. _skill_vampir_bat_form).
	## Matthew'in Elektrik Topu (id 50) de: karakter sprite'ı gizlenip top döngüsü oynar (bkz. _skill_matthew_ball).
	## Cadı'nın Uçan Süpürgesi (id 52) de: oturuş klibi (ride_*) oynar (bkz. _update_animation).
	if skill2_id != 41 and skill2_id != 50 and skill2_id != CadiMath.E_SKILL_ID:
		_play_cast_animation()
	match skill2_id:
		## Assasin Çocuk E = Gölge Adımı (id 30) - 2026-09-30 Q/E değişimiyle _activate_skill()'ten buraya. (Şahin Hamlesi, id 5,
		## artık Q'da ve yük tabanlı - buraya da _activate_skill()'e de hiç ulaşmaz.)
		## DASH yetenekleri E'de (2026-11-12, kullanıcı kararı, KALICI): Talon Hamle Vuruşu (38) + Elara Sıvışma (12). Assasin Şahin Hamlesi (id 5)
		## yük tabanlı - _physics_process'in "skill2" dalından _try_assasin_dash2'ye gider, buraya HİÇ ulaşmaz.
		## (Silah Salvosu 36 / Gerçek Hasar 11 / Gölge Adımı 30 artık Q'da - bkz. _activate_skill.)
		38: _skill_talon_dash()
		12: _skill_elara_evasion()
		10: _skill_kalkan_yenileme()
		## Şovalye Adam YENİ E (Koruma Bariyeri, id 29) - 2026-09-25 slot değişimi ("R si de E olacak").
		29: _skill_paladin_barrier()
		21: _skill_matthew_haste() ## artık hiçbir karakterde yok (Matthew E 2026-10-12'de Elektrik Topu oldu)
		## Matthew YENİ E (Elektrik Topu, id 50 = MatthewLightning.E_SKILL_ID) - 2026-10-12 rework, madde 98.
		50: _skill_matthew_ball()
		## Shaman E (Kalkan Totemi) - 2026-09-29 slot değişimiyle Q'dan buraya, bkz. characters.gd DEFS[12].
		26: _skill_shaman_shield_totem()
		## Vampir Çocuk TEMEL (Yarasa Formu) - bkz. characters.gd DEFS[13].
		41: _skill_vampir_bat_form()
		## Necromancer TEMEL (Golem Çağır) - kullanıcı isteği 2026-09-24: "iskelet Q golem E kafatası da R".
		20: _skill_necro_summon_archer()
		## Suriyeli Hadime TEMEL (Kara Delik) - bkz. characters.gd DEFS[14], dosya sonundaki Hadime bloğu.
		47: _skill_hadime_black_hole()
		## Cadı TEMEL (Uçan Süpürge, id 52 = CadiMath.E_SKILL_ID) - bkz. dosya sonundaki Cadı bloğu.
		52: _skill_cadi_broom()


func _end_skill2_effects() -> void:
	## Cadı'nın süpürgesi süresi dolunca iner (bkz. _end_cadi_broom).
	if _cadi_broom_active:
		_end_cadi_broom()
	## Vampir Çocuk'un Yarasa Formu süresi dolunca insan formuna döner (bkz. _end_vampir_bat_form).
	if _vampir_bat_form_active:
		_end_vampir_bat_form()
	## Matthew'in Elektrik Topu süresi dolunca insan formuna döner (bkz. _end_matthew_ball).
	if _matthew_ball_active:
		_end_matthew_ball()
	## (Talon Silah Salvosu 2026-11-12'den beri Q'da - bitişi _end_skill_effects()'te.)
	## Şovalye'nin Kalkan Yenileme'si 2026-09-25'ten beri Q'da (id 45) - E biterken onun yenilemesini kesme.
	if not (skill_state == "active" and get_skill_character_id() == 45):
		is_kalkan_yenileme_active = false
	## Şovalye E (Koruma Bariyeri, id 29) süresi doldu: dostların bariyeri + Şovalye'nin emilim efekti kapanır.
	if get_skill2_id() == 29:
		_end_paladin_barrier()
	## Oakley TEMEL'inin (Kalkan Yenileme) tik zamanlayıcısı/müttefik hedefi.
	_oakley_e_tick_timer = 0.0
	## Kullanıcı isteği ("efekt sistemi" - kalkan.png): bkz. _end_skill_
	## effects()'teki AYNI heal temizliği notu.
	if _melek_shield_ally_aura_on and is_instance_valid(_oakley_e_ally_target):
		_set_ally_aura(_oakley_e_ally_target, "shield", false)
	_melek_shield_ally_aura_on = false
	stop_self_aura_fx("shield")
	_oakley_e_ally_target = null
	## (Assasin Gölge Adımı 2026-11-12'den beri Q'da - saldırı gücü ("Pusu"), parıltı, gölge kopyası temizliği _end_skill_effects()'te.)
	## DÜZELTME (kullanıcı bildirimi: "assasin çocuğun görünmezlik yeteneği
	## kullanıldıktan sonra görünmezliğin süresi bitince görünmezliği
	## kaybolmuyor hala görünmez kalıyor") - kök neden: Görünmezlik artık
	## TEMEL (E, skill2 id 5) yeteneği ama sıfırlaması yanlışlıkla SADECE
	## ULTİ'nin (R, skill/skill_state) bitiş fonksiyonunda (_end_skill_
	## effects) vardı - o tamamen ayrı bir zamanlayıcı/durum makinesi olduğu
	## için görünmezlik hiç kapanmıyordu. Artık gerçekten biten yerde (skill2
	## süresi dolunca çağrılan burada) kapatılıyor, saydamlık da geri alınıyor.
	is_invisible = false
	modulate.a = 1.0
	## (Elara Gerçek Hasar 2026-11-12'den beri Q'da - 6 sn dolunca kapanışı _end_skill_effects()'te, bkz. SKILL_TIMING[11].)
	## Matthew TEMEL (Vahşi Hız, id 21) biterken kendi hareket/saldırı hızı
	## çarpanlarını geri alır (bkz. _skill_matthew_haste) - tilki tarafı
	## zaten kendi başına is_skill2_active()'e bakıp otomatik kapanıyor.
	if get_skill2_id() == 21:
		skill2_speed_multiplier = 1.0
		for w in owned_weapon_nodes:
			if not is_instance_valid(w):
				continue
			if "fire_rate_multiplier" in w:
				w.fire_rate_multiplier = 1.0


## Üçüncü yetenek (R) - _activate_skill2()'nin birebir aynısı, kalkan bedeli
## de AYNI "temel seviyesi" tarifeyi (SKILL2_SHIELD_COST_*) kullanıyor -
## Shaman'ın totemleri kalkanla ilgili olmadığı için hiçbir muafiyet YOK.
## Kullanıcı isteği: Elara'nın yeni 3. yeteneği (id 31, Kalkan Sıçraması)
## kalkan VEREN bir yetenek olduğu için (kullanıcı isteği: "bu yetenek
## kalkan harcamaz") - _activate_skill()'in Paladin/Matthew/Büyücü
## Kız muafiyet listesiyle AYNI desen.
func _activate_skill3() -> void:
	var skill3_id: int = get_skill3_id()
	if skill3_id == 0:
		return
	## Kullanıcı isteği: "şovalye adamın koruma baloncuğunu aktifleştirebilmek için en az %20 kalkan değeri olmalı
	## (kalkan harcamıcak sadece en az %20 kalkanının olması gerek)" - Koruma Baloncuğu (id 11) 2026-09-25'te Q'dan
	## R'ye taşındı, bu eşik de onunla birlikte _activate_skill()'ten buraya geldi.
	if skill3_id == 11:
		var paladin_shield_ratio: float = (item_shield_hp / item_shield_max) if item_shield_max > 0.0 else 0.0
		if paladin_shield_ratio < 0.20:
			_spawn_floating_text("MANA YETERSİZ (%20)", Color(0.4, 0.7, 1.0))
			return
	## (Necromancer E'nin (Kemik Okçusu, id 20) ruh/sınır ön kontrolü _activate_skill2'de - bkz. _necro_can_summon.)
	## DÜZELTME (bkz. _activate_skill()'teki eşleşen not) - Talon'un Ayna
	## Formu (R, id 37) burada ARTIK TEMEL tarifesini DEĞİL, genel ULTİ
	## tarifesini (SKILL_SHIELD_COST_*) ödüyor: 120sn bekleme süreli,
	## gerçekten ulti hissi veren yetenek bu, ağır bedeli hak ediyor -
	## Hamle Vuruşu (Q, id 38) ise artık BURADAKİ hafif tarifeyi ödüyor.
	## DÜZELTME (kullanıcı isteği: "Elaranın R ile Q yeteneğinin yerini
	## değiştir") - eskiden burada "skill3_id != 31" muafiyetiyle Kalkan
	## Sıçraması bedelsizdi; o artık Q'da (bkz. _activate_skill()'teki yeni
	## "char_id != 12" muafiyeti), id 31 şimdi Çift Tetik'in yeni evi ve
	## Ayna Formu gibi genel ULTİ tarifesini ödüyor - muafiyet tamamen
	## kaldırıldı.
	## SONRAKİ DÜZELTME (kullanıcı isteği: "Assasin çocuğun R si ile Q
	## skillinin yerini değiştir") - Gölge Hücumu (id 16) Q'dan R'ye taşındı,
	## eskiden Q'nun varsayılan AĞIR tarifesini ödüyordu (herhangi bir
	## istisnaya girmiyordu) - burada (R'nin varsayılanı HAFİF) aynı ağır/
	## ULTİ tarifeyi korumak için Ayna Formu/Çift Tetik ile AYNI listeye
	## eklendi.
	## SONRAKİ DÜZELTME (kullanıcı isteği: "Necromancer in R sini golem
	## çıkarma ile değiştir") - Golem Çağır (id 20) da AYNI sebeple
	## (eskiden Q'nun varsayılan AĞIR tarifesini ödüyordu) eklendi.
	## Oakley'nin yeni R'si (Koruyucu Büyü, id 39) de AYNI listeye eklendi -
	## eski R (Arı Sürüsü) hafif tarifedeydi ama bu yeni yetenek gerçek bir
	## ULTİ hissi veriyor (60sn bekleme, güçlü koruma) - diğer karakterlerin
	## R'deki gerçek ultileriyle (Ayna Formu/Çift Tetik/Gölge Hücumu/Golem
	## Çağır) AYNI tarife.
	## Kullanıcı isteği (2026-09-25): "oyunda bazı q lar ulti bazı r ler temel yetenek olarak algılanıyo. oyundaki TÜM R LER
	## ulti olmalı" - eskiden R'nin varsayılanı HAFİF (temel) tarifeydi, sadece listedeki R'ler (37/31/16/39/44) ulti
	## tarifesi ödüyordu; Shaman Alan Totemi (28), Melek Korku (32) ve Korsan Bombardıman (34) temel sayılıyordu. Artık
	## İSTİSNASIZ her R ulti tarifesini öder (bedelsizler - Feda Kalkanı 9, Koruma Baloncuğu 11 - aşağıda yine muaf).
	var use_ulti_tier: bool = true
	var skill3_shield_cost: float = (item_shield_max * (SKILL_SHIELD_COST_PERCENT_OF_MAX if use_ulti_tier else SKILL2_SHIELD_COST_PERCENT_OF_MAX) + (SKILL_SHIELD_COST_FLAT if use_ulti_tier else SKILL2_SHIELD_COST_FLAT)) * (1.0 - item_skill_shield_cost_reduction)
	## DÜZELTME (kullanıcı isteği 2026-09-22: "Matthew'in yeni skili... kalkan yeteneğini R'ye yerleştir") -
	## Feda Kalkanı (id 9) Q'dan buraya taşındı, kalkan VEREN bir yetenek olduğu için (bkz. _activate_skill()
	## üstündeki AYNI gerekçe, kullanıcı isteği #31) tamamen muaf kalmalı - eskiden Q'da hiç ödemiyordu.
	## Koruma Baloncuğu (id 11) de kalkan harcamaz (eski Q muafiyeti, 2026-09-25 slot değişimiyle buraya).
	## Yetenek evrimi (2026-09-28): Elara "Kalkan Tetiği" (Çift Tetik kalkan harcamaz) - bkz. _evo_skill_free.
	## Vampir Çocuk R (Kan Yarasaları, id 42) bedelsiz (madde 858: can da kalkan da harcamaz). İçeride açılmaz
	## (_process_vampir hemen bitirip 90 sn beklemeyi boşa harcatırdı).
	if skill3_id == 42:
		if is_indoors:
			return
	elif skill3_id != 9 and skill3_id != 11 and not _evo_skill_free("skill3"):
		if not _has_enough_ability_shield(skill3_shield_cost):
			_spawn_floating_text("MANA YETERSİZ", Color(0.4, 0.7, 1.0))
			return
		_spend_ability_shield_cost(skill3_shield_cost)
	if skill3_id != 42: ## bedelsiz Vampir ultisi kalkan yenilenmesini yavaşlatmaz
		item_shield_ability_slow_timer = ABILITY_SLOW_DURATION
	var timing: Dictionary = _skill3_timing_for(skill3_id)
	_skill3_duration = timing["duration"]
	_skill3_cooldown = timing["cooldown"] * (1.0 - get_cooldown_reduction()) * get_pet_ult_cd_mult()
	skill3_state = "active"
	skill3_timer = _skill3_duration
	skill3_total_elapsed = 0.0
	_talon_add_passive_stack()
	_assasin_passive_on_skill_used()
	_pet_on_ult_used() ## evcil Minik Cadı büyüsü (madde 509)
	## bkz. _activate_skill2() üstündeki AYNI düzeltme notu.
	_play_cast_animation()
	match skill3_id:
		## Shaman R - Elemental Golem (2026-09-30).
		49: _skill_shaman_golem()
		## DÜZELTME (kullanıcı isteği: "Elaranın R ile Q yeteneğinin yerini
		## değiştir") - Çift Tetik (eskiden Q/skill id 12) artık R'de, bkz.
		## _activate_skill()'teki eşleşen düzeltme (Kalkan Sıçraması artık
		## orada).
		31: _skill_elara_double_fire()
		## Vampir Çocuk ULTİ - Kan Yarasaları.
		42: _vampir_start_bats()
		## DÜZELTME (kullanıcı isteği: "Assasin çocuğun R si ile Q skillinin
		## yerini değiştir") - Gölge Adımı (id 30) artık Q'da (bkz.
		## _activate_skill()), Gölge Hücumu (id 16) buraya taşındı.
		16: _skill_assasin_dash()
		32: _skill_melek_fear()
		## Şovalye Adam YENİ R - Koruma Baloncuğu (id 11), 2026-09-25 slot değişimiyle Q'dan buraya. (Koruma Bariyeri,
		## id 29, artık E'de - bkz. _activate_skill2().)
		11: _skill_paladin_ulti()
		## DÜZELTME (kullanıcı isteği: "Oakleyin R yeteneği artık boşta kalan Q
		## yeteneği olacak") - Arı Sürüsü (id 33) Q'ya taşındı (bkz.
		## _activate_skill()'teki eşleşen düzeltme), yeni R (Koruyucu Büyü,
		## id 39) buraya geldi. 2026-10-18: id 39 = Hayat Ağacı (madde 266, Koruyucu Büyü bağlı değil).
		39: _skill_oakley_tree()
		34: _skill_korsan_bombardment()
		## Talon'un yeni 3. yeteneği (Ayna Formu, id 37) - kullanıcı isteği: "R
		## ile Q'nun yerini değiştir" - eskiden R'de Hamle Vuruşu vardı.
		37: _skill_talon_mirror_form()
		## Necromancer YENİ ULTİ - Lanetli Kafatası (id 44), Golem Çağır'ın yerine (kullanıcı isteği 2026-09-24).
		44: _skill_necro_army()
		## Suriyeli Hadime ULTİ - Karabasan (id 48), bkz. dosya sonundaki Hadime bloğu.
		48: _skill_hadime_nightmare()
		## DÜZELTME (kullanıcı isteği: "Matthew'in yeni skili... kalkan yeteneğini R'ye yerleştir") -
		## Feda Kalkanı (id 9) artık burada, eskiden Q/skill'deydi (bkz. _activate_skill()'teki eşleşen
		## düzeltme - Tilki Hücumu id 43 onun yerine Q'ya geldi).
		9: _skill_shield_dome()


func _end_skill3_effects() -> void:
	match get_skill3_id():
		## DÜZELTME (kullanıcı isteği: "Assasin çocuğun R si ile Q skillinin
		## yerini değiştir") - Gölge Adımı'nın (id 30) temizliği artık Q'da
		## (bkz. _end_skill_effects()). Gölge Hücumu'nun (id 16) BURADA hiç
		## temizliği YOKTU - yanlışlıkla "tek seferlik bir sıçrayış, temizliğe
		## gerek yok" sanılmıştı, oysa is_assasin_dashing/_assasin_dash_fx/
		## modulate sıfırlaması eskiden Q'nun genel _end_skill_effects()'i
		## İÇİNDE koşulsuz yaşıyordu (dash o zaman Q'daydı). Taşıma sonrası
		## KULLANICI BİLDİRİMİ ("Assasin çocuğun q ve r si görünmezlik
		## veriyor" - aslında R "görünmez" değil, dash'in başında set edilen
		## koyu/%60 saydam modulate hiç sıfırlanmadığı için KARAKTER KALICI
		## OLARAK yarı saydam/koyu kalıyordu, görünmezlikle karıştırılmıştı):
		## kök neden buydu, artık burada da AYNI temizlik yapılıyor.
		16:
			is_assasin_dashing = false
			if _assasin_dash_fx and is_instance_valid(_assasin_dash_fx):
				_stop_and_broadcast_skill_fx(_assasin_dash_fx)
				_assasin_dash_fx = null
			## bkz. _end_skill_effects()'teki AYNI çapraz-slot koruması - Q'nun
			## Gölge Adımı'sı (id 30) HÂLÂ aktifken (kendi modulate.a=0.35
			## saydamlığını kullanıyor) buraya girilirse onu ZAMANINDAN ÖNCE
			## sıfırlamayalım.
			## (2026-09-30: Gölge Adımı Q'dan E'ye taşındı - koruma da E'ye bakar.)
			## (2026-11-12: Gölge Adımı yine Q'da - koruma Q'ya bakar.)
			if not (skill_state == "active" and get_skill_character_id() == 30):
				modulate = Color(1, 1, 1, 1)
		## Şovalye Koruma Baloncuğu (id 11, 2026-09-25'ten beri R) - kalkan bitince/erken iptalde/süre tavanında.
		## BUG DÜZELTMESİ (kullanıcı bildirimi 2026-09-25: "Şovalye adamın ultisi kalkan bitince patlamıyor"): kırılma
		## patlaması (_paladin_barrier_break - cam parçaları + itme + ses, diğer oyunculara da gider) artık baloncuk HANGİ
		## yoldan biterse bitsin burada, tek yerde oynar: kalkan tükenince, 60sn güvenlik tavanı dolunca (eskiden sessizce
		## kayboluyordu), tuşa tekrar basınca ya da ölünce.
		11:
			if paladin_zone_active:
				_paladin_barrier_break()
				_end_paladin_ulti()
		## DÜZELTME (kullanıcı isteği: "Elaranın R ile Q yeteneğinin yerini
		## değiştir") - Çift Tetik'in temizliği eskiden _end_skill_effects()
		## (Q/skill_state) tarafında koşulsuzdu, artık R/skill3_state'te bitiyor.
		31:
			if elara_double_fire_active:
				_end_elara_double_fire()
		## Talon'un Ayna Formu (kullanıcı isteği: "R ile Q'nun yerini değiştir"
		## sonrası artık skill3/R'de) - bkz. _skill_talon_mirror_form.
		37:
			if _talon_mirror_form_active:
				_end_talon_mirror_form()
		## DÜZELTME (kullanıcı isteği 2026-09-22: "Matthew'in yeni skili... kalkan yeteneğini R'ye yerleştir") -
		## Feda Kalkanı'nın (dome) temizliği eskiden _end_skill_effects()'teydi (Q/skill_state), artık burada:
		## Madde 356: 15 sn kendiliğinden dolunca da PATLAR (eskiden sessizce kapanıyordu - kullanıcı: "ultisi patlamıyor gibi").
		## Ölü/yerdeyken patlamaz.
		9:
			if matthew_dome_active:
				_pop_matthew_dome(not is_dead and not is_downed, true)
		## Suriyeli Hadime Karabasan (id 48) 15 sn dolunca / erken iptalde normal forma döner.
		48:
			if _hadime_nightmare_active:
				_end_hadime_nightmare()
		## Vampir Kan Yarasaları (id 42): 20 sn dolunca / erken bitişte sürü dağılır.
		42:
			if _vampir_bats_active:
				_vampir_stop_bats()
		## Shaman Elemental Golem (id 49) 20 sn dolunca / erken iptalde insan formuna döner.
		49:
			if _shaman_golem_active:
				_end_shaman_golem()


func _activate_skill() -> void:
	var char_id: int = get_skill_character_id()
	## Necromancer Q (Kemik Savaşçısı, id 19) buraya gelmez: kendi ruh/sınır/bekleme kontrolünü _skill_necro_summon_warrior yapar.
	## Kullanıcı isteği: "şovalye adamın koruma baloncuğunu aktifleştirebilmek
	## için en az %20 kalkan değeri olmalı (kalkan harcamıcak sadece en az
	## %20 kalkanının olması gerek)" - Koruma Baloncuğu (id 11) kalkanı
	## TÜKETMİYOR, burada sadece bir eşik/ön koşul olarak kontrol ediliyor.
	## (2026-09-25: Koruma Baloncuğu R'ye taşındı - bu %20 eşik kontrolü artık _activate_skill3()'te.)
	## #39 DÜZELTME (kullanıcı bildirimi: "Korsan bomba/ulti düzenlemeleri") -
	## Korsan'ın ULTİ'si (Patlat, id 18) bırakılmış hiç bombası yokken de
	## tetiklenebiliyordu ve standart 30sn'lik TAM bekleme süresini boşa
	## başlatıyordu (kalkan bile harcanıyordu). Necromancer'ın ruh/yaratık
	## sınırı kontrolleriyle AYNI desen: bomba yoksa yetenek hiç tetiklenmez,
	## bekleme süresine girmez, kalkan harcanmaz.
	if char_id == 18 and _korsan_bombs.is_empty():
		_spawn_floating_text("BOMBA YOK", Color(1.0, 0.4, 0.4))
		return
	## Kullanıcı isteği (2026-10-12): Patlat sadece KENDİ görüş alanındaki bombaları patlatır - hiçbiri görüşte değilse tetiklenmez.
	if char_id == 18 and _korsan_bombs_in_vision().is_empty():
		_spawn_floating_text("BOMBA MENZİLDE DEĞİL", Color(1.0, 0.4, 0.4))
		return
	## Vampir Çocuk Q'su (Kan Emme, id 40): hedef yoksa hiç tetiklenmez, bekleme süresine girmez (Korsan'ın "BOMBA YOK" deseni).
	## Kullanıcı isteği (2026-10-01): "vampir çocuğun Q su candan değil diğer karakterlerdeki gibi kalkandan harcasın" - o tarihte
	## maksimum canın %4'ü yerine standart Q (temel) kalkan tarifesine geçti; 2026-10-06: "Q sunun kalkan bedelini kaldır" - artık
	## hiçbir bedel yok (aşağıdaki kalkan bedeli bloğunda id 40 muaf). E (Yarasa Formu) can harcamaya devam eder (R 2026-11-30'dan beri bedelsiz, madde 858).
	if char_id == 40 and _vampir_q_targets().is_empty():
		_spawn_floating_text("HEDEF YOK", Color(1.0, 0.4, 0.4))
		return
	## (Matthew Q, id 43: 2026-10-12 rework'ünden beri köpek gerektirmez - eski "YARATIK YOK" kontrolü kalktı, madde 98.)
	## Paladin'in ULTİ'si (id 11, Koruma Baloncuğu / kalkan yenilenmesi) kalkanla İLGİLİ/kalkan VEREN
	## bir yetenek olduğu için muaf - bkz. _activate_skill2() üstündeki aynı gerekçe (kullanıcı
	## isteği #31: "kalkan veren yetenekler kalkan harcamamalı").
	## DÜZELTME (kullanıcı isteği 2026-09-22: "Matthew'in yeni skili... kalkan yeteneğini R'ye yerleştir") -
	## Feda Kalkanı (id 9) BURADAN (Q/skill) tamamen ayrıldı, artık R/skill3'te KENDİ muafiyetini taşıyor
	## (bkz. _activate_skill3() - "skill3_id != 9" kontrolü) - o yüzden aşağıdaki listede artık YOK. Yeni
	## Q'su (Tilki Hücumu, id 43) kalkanla ilgisiz bir hasar/itme yeteneği, muaf DEĞİL - normal ULTİ
	## tarifesini (aşağıdaki varsayılan dal) ödüyor.
	## Büyücü Kız'ın ULTİ'si (id 3, _skill_buyucu_switch_variation) de bu
	## bedelden muaf - kullanıcı bildirimi: "büyücü kızın Q yeteneği kalkan
	## harcıyor ama E yeteneği harcamıyor, tam tersi olmalı." Q sadece hangi
	## TEMEL varyasyonunun aktif olduğunu değiştiren bedelsiz bir aksiyon;
	## gerçek bedel artık E'de/TEMEL'de uygulanıyor (bkz.
	## _buyucu_try_activate_variation() üstündeki güncellenen yorum).
	## DÜZELTME (kullanıcı bildirimi: "talonun q su ulti olarak algılandığı için
	## çok fazla kalkan harcıyor, ultisinin R tuşu olması gerek") - Talon'un
	## Hamle Vuruşu'nu (Q/"skill" alanı, id 38) BURADAKİ genel ULTİ tarifesi
	## (SKILL_SHIELD_COST_*, 4sn'lik bekleme süresine göre ÇOK ağır) yerine
	## Ayna Formu (R/skill3, id 37 - bkz. _activate_skill3()'teki eşleşen
	## düzeltme) ile birebir aynı, hafif TEMEL tarifesi (SKILL2_SHIELD_COST_*)
	## ödüyor artık - gerçek "ulti" (uzun bekleme süreli, ağır) davranışı
	## SADECE R'ye ait olsun diye ikisi kasıtlı olarak yer değiştirdi.
	## DÜZELTME (kullanıcı bildirimi: "Melek yeteneğinin Q yeteneğinin mana
	## bedeli ulti mana bedeli olarak algılanıyor, o temel yeteneklerden biri
	## sadece") - Can Basma (id 1) Oakley'yle PAYLAŞILAN bir id olduğu için
	## (bkz. _skill_timing_for üstündeki AYNI paylaşım notu) SADECE Melek
	## (selected_char_id 10) için hafif/TEMEL tarifeye düşürülüyor - Oakley'nin
	## KENDİ Can Basma kullanımı (id 1, roster id 2) ağır/ULTİ tarifesinde
	## değişmeden kalıyor.
	## DÜZELTME (kullanıcı isteği: "Assasin çocuğun R si ile Q skillinin
	## yerini değiştir") - Gölge Adımı (id 30) R'den Q'ya taşındı, eskiden
	## R'nin varsayılan hafif tarifesini (SKILL2_SHIELD_COST_*) ödüyordu
	## (bkz. _activate_skill3()'teki use_ulti_tier - 30 orada YOKTU), burada
	## (Q'nun varsayılanı AĞIR) aynı hafif tarifeyi korumak için id 38 ile
	## AYNI istisnaya eklendi.
	## DÜZELTME (kullanıcı isteği: "Oakleyin R yeteneği artık boşta kalan Q
	## yeteneği olacak") - Arı Sürüsü (id 33) R'den Q'ya taşındı, eskiden
	## R'nin varsayılan hafif tarifesini ödüyordu (33, _activate_skill3()'teki
	## use_ulti_tier listesinde hiç YOKTU), aynı hafif tarifeyi korumak için
	## buraya eklendi.
	## BUG DÜZELTMESİ (kullanıcı bildirimi 2026-09-23: "matthewin Q su temel yetenek gibi değil ultiymiş gibi
	## kalkan harcıyor temel yeteneklerde harcandığı kadar kalkan harcamalı") - Tilki Hücumu (id 43) Matthew'in
	## YENİ Q'su, ama Q/"skill" alanının BURADAKİ varsayılanı hâlâ eski "gerçek ulti" tarifesi (SKILL_SHIELD_
	## COST_*, id 38/30/33 ile AYNI kök neden - bu alana yeni taşınan bir yetenek istisna listesine EKLENMEDEN
	## otomatik olarak ağır tarifeyi miras alıyor). Diğerleriyle AYNI istisna deseni.
	## Yetenek Kitabı: bkz. item_skill_shield_cost_reduction üstündeki yorum.
	## Kullanıcı isteği (2026-09-25): "bazı q lar ulti olarak algılanıyo ... TÜM R LER ulti olmalı" - Q hiçbir karakterde
	## ulti DEĞİL: eskiden Q'nun varsayılanı AĞIR (ulti) tarifeydi ve her Q'ya taşınan yetenek yukarıdaki istisna listesine
	## (38/Melek/30/33/43) tek tek eklenmek zorundaydı (unutulunca "Q ulti gibi kalkan harcıyor" hataları, bkz. Matthew/
	## Talon notları). Artık Q İSTİSNASIZ temel tarifeyi öder (yukarıdaki notlar geçmiş istisnaların kaydı).
	var skill_shield_cost: float = (item_shield_max * SKILL2_SHIELD_COST_PERCENT_OF_MAX + SKILL2_SHIELD_COST_FLAT) * (1.0 - item_skill_shield_cost_reduction)
	## DÜZELTME (kullanıcı isteği: "Shamanın kalkan yeteneği kalkan
	## harcamamalı") - Kalkan Totemi (ULTİ, id 26) da kalkan VEREN bir yetenek
	## (bkz. totem_shield.gd) - üstteki "Shaman'ın totemleri kalkanla ilgili
	## olmadığı için hiçbir muafiyet YOK" notu SADECE _activate_skill3()'teki
	## Alan Totemi (id 28) için geçerliydi, Kalkan Totemi bambaşka bir
	## dispatch (_activate_skill) üzerinden çalışıyor ve o zamana kadar
	## muafiyet listesine hiç eklenmemişti.
	## DÜZELTME (kullanıcı isteği: "talonun Q yeteneğinin mana bedelini
	## kaldır") - Hamle Vuruşu (id 38) artık Koruma Baloncuğu/Feda Kalkanı/
	## Büyü Değişimi/Kalkan Totemi (11/9/3/26) ile AYNI
	## şekilde bu bedelden tamamen muaf - eskiden sadece HAFİF (ulti değil
	## temel) tarifeye düşürülmüştü (bkz. yukarıdaki skill_shield_cost
	## hesabı), artık hiç kalkan harcamıyor.
	## DÜZELTME (kullanıcı isteği: "Elaranın R ile Q yeteneğinin yerini
	## değiştir") - Kalkan Sıçraması (id 12) "Kalkan harcamaz" - eskiden R/
	## skill3'teyken _activate_skill3()'ün "skill3_id != 31" muafiyetiyle
	## bedelsizdi, şimdi Q'ya taşındığı için AYNI muafiyet burada.
	## (Vampir Çocuk Q'su id 40: 2026-10-01'den beri standart kalkan tarifesini öder; 2026-10-06'da "kalkan bedelini kaldır" ile muaf
	## yapılmıştı; kullanıcı isteği 2026-10-08: "Q su kalkan harcasın" - bedel GERİ GELDİ, karşılığında Kan Kalkanı evrimi 2x güçlendi ve
	## Q 3 yerine 4 yaratığın kanını emiyor. Muaf listesinde id 40 YOK; yetersiz kalkanda "MANA YETERSİZ" ile hiç tetiklenmez.)
	## DÜZELTME (kullanıcı isteği 2026-09-22: "Korsanın Q'sunun... mana bedelini de kaldır") - Patlat (id 18)
	## artık hiç kalkan harcamıyor (bekleme süresi de kaldırıldı, bkz. SKILL_TIMING[18]).
	## Şovalye'nin yeni Q'su (Kalkan Yenileme + Kışkırtma, id 45) eski E'deki muafiyetini korur: kalkan YENİLEYEN bir
	## yetenek (bkz. _activate_skill2 is_shield_related_skill2 - eski yeri).
	## Yetenek evrimleri (2026-09-28): Matthew "Bedava Av", Hadime "Bedelsiz Kabus" (Karabasan'dayken) - bkz. _evo_skill_free.
	## Kalkan Totemi (26) 2026-09-29'da E'ye taşındı - muafiyeti de onunla _activate_skill2'ye (is_shield_related_skill2) gitti;
	## Q'daki Saldırı Totemi (27) eski E'deki gibi temel tarifeyi öder.
	## 2026-11-12 DASH yetenekleri E'ye taşındı: Q'dan Talon Hamle Vuruşu (38) + Elara Sıvışma (12) muafiyeti _activate_skill2'ye gitti; Elara Q artık
	## Gerçek Hasar (id 11 - Şovalye'nin eski R id'siyle AYNI sayı, ama R başka makine: burada MUAF DEĞİL, temel tarifeyi öder).
	if char_id != 3 and char_id != 18 and char_id != 45 \
			and not _evo_skill_free("skill"):
		## Kullanıcı isteği: "yetenekler kullanım bedeli için gereken kalkan
		## olmazsa çalışmayacak" - yetersizse bekleme süresine hiç girmeden
		## tetiklenmeden çıkılıyor (yukarıdaki ruh/bomba kontrolleriyle AYNI
		## desen).
		if not _has_enough_ability_shield(skill_shield_cost):
			_spawn_floating_text("MANA YETERSİZ", Color(0.4, 0.7, 1.0))
			return
		_spend_ability_shield_cost(skill_shield_cost)
	## bkz. _activate_skill2() üstündeki aynı yorum - ulti kullanımı da
	## (kalkanla ilgili olsa bile) kalkan yenilenmesini kısa süreliğine
	## yavaşlatır.
	item_shield_ability_slow_timer = ABILITY_SLOW_DURATION
	var timing: Dictionary = _skill_timing_for(char_id)
	_skill_duration = timing["duration"]
	## Assasin Gölge Adımı (id 30, Q; madde 533): önce ASSASIN_INVIS_FOCUS_TIME sn odak, görünmezlik ondan sonra tam süresince.
	if char_id == 30:
		_skill_duration += ASSASIN_INVIS_FOCUS_TIME
	_skill_cooldown = timing["cooldown"] * (1.0 - get_cooldown_reduction())
	skill_state = "active"
	skill_timer = _skill_duration
	skill_total_elapsed = 0.0
	_talon_add_passive_stack()
	_assasin_passive_on_skill_used()
	## Yetenek kullanımında büyü animasyonu (varsa, baktığı yöne göre).
	_play_cast_animation()
	## DÜZELTME: Büyücü Kız'ın ultisi artık "Hızlı Ateş" (10sn'lik buff) değil,
	## anlık bir varyasyon değiştirme aksiyonu (bkz. _skill_buyucu_switch_
	## variation) - buyucu_ulti_sound (buyucu_ulti.wav) ~10 saniyelik uzun/
	## dramatik bir ses klibi, 1sn'lik kısa bekleme süresiyle spam'lenebilen
	## bu yeni aksiyonda üst üste binip kakofoniye yol açardı. Kısa bir
	## "değişim" sesi artık doğrudan _skill_buyucu_switch_variation()
	## içinde çalınıyor, bu genel ses artık HİÇ tetiklenmiyor (node/preload
	## kaldırılmadı - zararsız, ileride başka bir amaçla kullanılabilir).
	match char_id:
		1: _skill_heal()
		3: _skill_buyucu_switch_variation()
		4: _skill_shield()
		## eski Talon ULTİ'si (Devleşme, id 15) - "Talon yeni skilleri" isteğiyle
		## Hamle Vuruşu'nun (id 38) yerine geçti (kullanıcı isteği: "R ile Q'nun
		## yerini değiştir" - Ayna Formu R'ye, Hamle Vuruşu Q'ya taşındı).
		## Q yetenekleri (2026-11-12 DASH yetenekleri E'ye taşındı): Talon Silah Salvosu (36), Elara Gerçek Hasar (11), Assasin Gölge Adımı (30).
		## Dash'ler (Talon Hamle Vuruşu 38, Elara Sıvışma 12, Assasin Şahin Hamlesi 5) artık E'de - bkz. _activate_skill2 / _physics_process.
		36: _skill_talon_weapon_salvo()
		11: _skill_elara_true_damage()
		30: _skill_assasin_invisibility_r()
		## DÜZELTME (kullanıcı bildirimi: "assasin çocuğun Q'su oakleyin Q su
		## gibi çalışıyor") - kök neden: characters.gd'de Assasin Çocuk'un
		## ULTİ'si (Gölge Hücumu) id 5'ten 16'ya taşınmıştı ama bu eşleme
		## tablosu hâlâ eski id 5'i dinliyordu - id 16 hiçbir case'e denk
		## gelmediği için en alttaki "_: _skill_heal()" varsayılanına
		## düşüyordu, yani Assasin'in Q'su GERÇEKTEN Oakley'nin Can Basma'sını
		## (id 1) çalıştırıyordu. Artık doğru id (16) dinleniyor.
		## SONRAKİ DÜZELTME (kullanıcı isteği: "Assasin çocuğun R si ile Q
		## skillinin yerini değiştir") - Gölge Hücumu (id 16) artık R'de
		## (bkz. _activate_skill3()), Gölge Adımı (id 30) buraya taşındı.
		## 2026-09-30 ("E yeteneği artık Q, Q yeteneği de artık E olsun"): Gölge Adımı (30) _activate_skill2()'ye taşındı; Q
		## artık Şahin Hamlesi (id 5) ve _physics_process'teki yük dalından çağrılıyor - burada case'i YOK.
		## Shaman Q (Saldırı Totemi, eski E + eski R'nin alan hasarı) - 2026-09-29, bkz. characters.gd DEFS[12].
		## (Bu match'in "_" varsayılanı _skill_heal - Q'ya taşınan her id burada OLMALI.)
		27: _skill_shaman_attack_totem()
		6: _skill_haste()
		7: _skill_heal_aura()
		## #56 DÜZELTME: _skill_berserk() (Talon'un Yer Sarsıntısı'sı) BURADA
		## (ULTİ tablosu) YANLIŞ yerdeydi - hiçbir karakterin "skill" (ulti)
		## id'si 8 olmadığı için bu case zaten hiç tetiklenmiyordu. Yer
		## Sarsıntısı Talon'un TEMEL'i (skill2 id 8) - artık _activate_skill2()
		## tablosunda çağrılıyor (bkz. o fonksiyon).
		## DÜZELTME (kullanıcı isteği: "Matthew'in yeni skili... kalkan yeteneğini
		## R'ye yerleştir") - Feda Kalkanı (id 9) buradan R/skill3'e taşındı (bkz.
		## _activate_skill3()'teki eşleşen düzeltme), Q'ya yeni Tilki Hücumu geldi.
		43: _skill_matthew_lightning_strike() ## 2026-10-12 rework: köpek atılışı yerine şimşek (eski: _skill_matthew_fox_strike)
		## Şovalye Adam YENİ Q (Kalkan Yenileme + Kışkırtma, id 45) - 2026-09-25 slot değişimi; Koruma Baloncuğu (id 11)
		## buradan R/skill3'e taşındı (bkz. _activate_skill3()).
		45: _skill_sovalye_taunt()
		## DÜZELTME (kullanıcı bildirimi: "Elaranın skilleri bozuldu Q artık
		## çalışmıyor dash atması lazımdı Q ile çünkü yerlerini değiştirmiştik
		## R ile") - bu case YANLIŞLIKLA _activate_skill2()'ye eklenmişti
		## (id 12 hiçbir zaman bir skill2_id DEĞİL - Q burada, gerçek "skill"
		## dispatch'i), asıl BURAYA (Q/skill tablosu) hiç eklenmemişti, bu
		## yüzden Q hâlâ eski Çift Tetik'i çağırıyordu. Kalkan Sıçraması
		## (eskiden R/skill3 id 31) artık Q'da, bkz. _activate_skill3()'teki
		## eşleşen düzeltme (Çift Tetik artık orada).
		18: _skill_korsan_detonate_all()
		## DÜZELTME (kullanıcı isteği: "Oakleyin R yeteneği artık boşta kalan Q
		## yeteneği olacak") - Arı Sürüsü (id 33) artık burada, eskiden R/
		## skill3'teydi (bkz. _activate_skill3()'teki eşleşen düzeltme).
		33: _skill_oakley_bee_swarm()
		## Vampir Çocuk Q'su (Kan Emme) - bkz. characters.gd DEFS[13].
		40: _skill_vampir_blood_drain()
		## DÜZELTME (kullanıcı isteği: "Necromancer in R sini golem çıkarma ile
		## değiştir") - Golem Çağır (id 20) artık R/skill3'te (bkz.
		## _activate_skill3()), İskelet Çağır (id 19) Q'ya taşındı ama kendi
		## bypass dalından çağrıldığı için (bkz. _physics_process) burada bir
		## case'e hiç ihtiyacı yok.
		_: _skill_heal()


func _end_skill_effects() -> void:
	for w in owned_weapon_nodes:
		if not is_instance_valid(w):
			continue
		if "rage_multiplier" in w:
			w.rage_multiplier = 1.0
		if "fire_rate_multiplier" in w:
			w.fire_rate_multiplier = 1.0
		if "aoe_radius_multiplier" in w:
			w.aoe_radius_multiplier = 1.0
	## DÜZELTME (kullanıcı isteği: "Assasin çocuğun R si ile Q skillinin
	## yerini değiştir") - Gölge Adımı'nın (id 30) temizliği eskiden
	## _end_skill3_effects()'teydi (R/skill3_state), şimdi id buraya (Q/
	## skill_state) taşındığı için temizliği de burada.
	## 2026-09-30 Q/E değişimi: Gölge Adımı E'de - temizliği artık _end_skill2_effects()'te.
	## eski Talon ULTİ (Devleşme) temizliği burada YAŞIYORDU - "Talon yeni
	## skilleri" isteğiyle yerini Hamle Vuruşu (id 38, bkz. _skill_talon_dash)
	## aldı, o da tek seferlik bir hamle olduğu için burada özel bir temizliğe
	## gerek yok. Ayna Formu'nun temizliği artık R'ye taşındığı için (kullanıcı
	## isteği: "R ile Q'nun yerini değiştir") _end_skill3_effects()'te.
	is_shielded = false
	## Baloncuğun kaybolup kaybolmayacağına artık _update_shield_bubble() karar
	## verir - Sihirli Kalkan zaten sadece hasar/yenilenme sırasında kısaca
	## görünüyor, o yüzden beceri bitince genelde hemen "pop" ile kaybolur.
	## DÜZELTME (kullanıcı isteği: Assasin Çocuk'un yeni 3. yeteneği Gölge
	## Adımı, skill3 id 30, is_invisible'ı 6sn boyunca AÇIK tutar) - bu satır
	## eskiden koşulsuzdu; oyuncu ULTİ'yi (bu fonksiyonun ait olduğu skill/
	## skill_state) skill3-görünmezlik HÂLÂ aktifken kullanıp bitirirse,
	## burası görünmezliği ZAMANINDAN ÖNCE (kendi 6sn'lik skill3 süresi
	## dolmadan) kapatıyordu - collision_mask ise skill3 kendi süresini
	## dolduruncaya kadar hâlâ düşman katmanını dışlıyor, yani oyuncu
	## görünür ama yaratıkların içinden geçebilir garip bir ara duruma
	## düşüyordu. Artık skill3'ün KENDİ görünmezliği aktifken bu satır
	## atlanır - gerçek kapatma _end_skill3_effects()'te (skill3 kendi
	## süresi dolunca) olur.
	## 2026-11-12: Gölge Adımı (id 30) yine Q'da (dash yetenekleri E'ye taşındı) - bu fonksiyon onun bitişi: görünmezlik kapanır. Elara'nın "Kaybolan
	## Gölge" evrimi (E'den 1,5 sn görünmezlik, kendi sayacı var) Q'nun (Gerçek Hasar) bitişiyle erken kapanmasın.
	if _evo_elara_invis_timer <= 0.0:
		is_invisible = false
	is_assasin_dashing = false
	if _assasin_dash_fx and is_instance_valid(_assasin_dash_fx):
		_stop_and_broadcast_skill_fx(_assasin_dash_fx)
		_assasin_dash_fx = null
	skill_speed_multiplier = 1.0
	heal_regen_bonus = 0.0
	## Oakley ULTİ'sinin (Can Basma) tik zamanlayıcısı/müttefik hedefi - beceri
	## erken/geç biterse bile bir sonraki kullanıma temiz başlasın diye.
	_oakley_q_tick_timer = 0.0
	## Kullanıcı isteği ("efekt sistemi" - iyileşme.png): yetenek süresi
	## dolduğunda (bağ kopmasa BİLE) hem müttefikteki hem kendi üzerindeki
	## aura kapanmalı - _process_healer_heal_tick artık skill_state!="active"
	## olunca hiç çağrılmayacağı için o geçişi kendi başına yakalayamaz,
	## temizlik burada garanti ediliyor.
	if _melek_heal_ally_aura_on and is_instance_valid(_oakley_q_ally_target):
		_set_ally_aura(_oakley_q_ally_target, "heal", false)
	_melek_heal_ally_aura_on = false
	if _melek_heal_ally2_aura_on and is_instance_valid(_melek_q_ally_target2):
		_set_ally_aura(_melek_q_ally_target2, "heal", false)
	_melek_heal_ally2_aura_on = false
	_melek_q_ally_target2 = null
	stop_self_aura_fx("heal")
	_oakley_q_ally_target = null
	## DÜZELTME (bkz. _skill_talon_mirror_form()'daki kırmızı ton notu): bu
	## fonksiyon Q/ULTİ slotu (skill_state) bitince çalışır - Talon'un Q'su
	## (Hamle Vuruşu) sadece 0.16sn sürdüğü için SIK SIK tetiklenir. Ayna
	## Formu (R, skill3 id 37) HÂLÂ aktifken buraya girilirse (çok olağan bir
	## durum, R 15sn sürüyor) bu satır kızıl tonu ZAMANINDAN ÖNCE
	## sıfırlardı - is_invisible'ın aşağıdaki AYNI korumasıyla (skill3 id 30
	## için) BİREBİR aynı desen. Gölge Hücumu (id 16, dash'in koyu/%60 saydam
	## tonu - bkz. _skill_assasin_dash/_end_skill3_effects) da AYNI sebeple
	## eklendi.
	if not (skill3_state == "active" and (get_skill3_id() == 37 or get_skill3_id() == 16)):
		modulate = Color(1, 1, 1, 1)
	knockback_force = knockback_stat ## öfke bonusu düşer, kalıcı stat kalır
	damage_taken_mult = 1.0
	anim.scale = char_base_anim_scale * _pet_size_mult
	_talon_ulti_active = false
	## DÜZELTME (kullanıcı isteği 2026-09-22: "Matthew'in yeni skili... kalkan yeteneğini R'ye yerleştir") -
	## Feda Kalkanı'nın (dome) temizliği artık R'ye taşındığı için _end_skill3_effects()'te (bkz. orada).
	## Şovalye Q (id 45): kalkan yenileme süresi doldu. (Koruma Baloncuğu'nun temizliği 2026-09-25'ten beri R'de - bkz.
	## _end_skill3_effects; burada KALMAMALI: Q biterken R'deki baloncuğu zamanından önce kapatırdı.)
	if get_skill_character_id() == 45:
		is_kalkan_yenileme_active = false
	## Çift Tetik'in temizliği artık R'ye taşındığı için (kullanıcı isteği:
	## "Elaranın R ile Q yeteneğinin yerini değiştir") _end_skill3_effects()'te.
	## Q yeteneklerinin bitiş temizliği (2026-11-12 DASH yetenekleri E'ye taşındı): Talon Silah Salvosu (36) silah ikonlarını normal konumuna
	## döndürür; Elara Gerçek Hasar (11) bayrağı kapanır; Assasin Gölge Adımı (30) saldırı gücü ("Pusu"), parıltı, gölge kopyası temizliği.
	if _talon_weapon_salvo_active:
		_end_talon_weapon_salvo()
	if GameManager.selected_char_id == 8:
		elara_true_damage_active = false
	if GameManager.selected_char_id == 5:
		_end_assasin_invisibility_r()


## DÜZELTME (kullanıcı isteği #42) - _process_paladin_ulti()'nin kalkan
## bitince yaptığı "erken bitiş"iyle AYNI akış (bkz. _end_skill_effects,
## skill_state/skill_timer sıfırlaması), sadece tetikleyici burada oyuncunun
## yetenek tuşuna TEKRAR basması. _end_skill_effects() zaten Şovalye'nin
## (paladin_zone_active) kendine özgü temizliğini kapsıyor.
func _cancel_active_skill_early() -> void:
	_end_skill_effects()
	skill_state = "cooldown"
	skill_timer = _skill_cooldown


## Şovalye'nin Koruma Baloncuğu (R, id 11) tuşa tekrar basılarak erken iptal (kullanıcı isteği #42) - 2026-09-25 slot
## değişiminden beri R'de: kırılma efekti + R'nin normal "active -> cooldown" geçişi.
func _cancel_paladin_ulti_early() -> void:
	_cancel_active_skill3_early() ## kırılma patlaması _end_skill3_effects'te (tek yer)


## _cancel_active_skill_early()'nin R (skill3) slotu karşılığı: yetenek süresi dolmadan
## (Gölge Hücumu zinciri bitince) R'yi _process_skill3'ün "active -> cooldown" geçişiyle
## AYNI şekilde bitirir (temizlik + bekleme süresi). Sadece R hâlâ aktifse çalışır: süre
## zaten dolup _process_skill3 geçişi yaptıysa bekleme sayacı yeniden sıfırlanmasın.
func _cancel_active_skill3_early() -> void:
	if skill3_state != "active":
		return
	_end_skill3_effects()
	skill3_state = "cooldown"
	skill3_timer = _skill3_cooldown


## Oakley ULTİ (Can Basma, id 1) - kullanıcı isteği ile yeniden tasarlandı:
## "kendini ve yakınındaki en düşük cana sahip müttefiği maks canın %15'ini
## anında yenilesin, sonraki 6 saniye boyunca her saniye kendinin veya
## müttefiğinin %1 canı + Oakley'nin %60 saldırı gücü olacak şekilde can
## yenilemesi versin. %'lik can yenileme HEDEFİN KENDİSİNE özgüdür, saldırı
## gücü oranı ise Oakley'nin saldırı gücünden hesaplanır." Multiplayer'da
## doğru çalışması için hedef (ally) referansı saklanıp her tikte canlılığı/
## menzili yeniden kontrol ediliyor (bkz. _process_healer_heal_tick).
const OAKLEY_Q_INSTANT_PERCENT := 0.15 ## anında: hedefin kendi max canının %15'i
const OAKLEY_Q_TICK_PERCENT := 0.01 ## saniyede: hedefin kendi max canının %1'i
const OAKLEY_Q_TICK_ATTACK_RATIO := 0.60 ## saniyede: + Oakley'nin saldırı gücünün %60'ı
## DÜZELTME (kullanıcı isteği: "Melek'in can verme yeteneğinin (Q) saldırı
## gücü oranını %30'a düşür" + "oakley ve melek farklı karakterler, isim
## hatasına yol açan her neyi düzelt") - bkz. MELEK_E_TICK_ATTACK_RATIO
## üstündeki AYNI not: bu tik de Oakley VE Melek arasında paylaşılıyor, Melek
## artık KENDİ oranını kullanıyor (bkz. _process_healer_heal_tick'teki
## seçim), Oakley OAKLEY_Q_TICK_ATTACK_RATIO'da (%60) AYNEN kalıyor.
const MELEK_Q_TICK_ATTACK_RATIO := 0.30 ## saniyede: Melek'in saldırı gücünün %30'u (Oakley'den AYRI)
const OAKLEY_Q_RANGE := 300.0
const OAKLEY_Q_TICK_INTERVAL := 1.0
var _oakley_q_tick_timer: float = 0.0
var _oakley_q_ally_target: Node2D = null

## --- Melek Can Basma/Kalkan Yenileme aura efektleri ("efekt sistemi") ---
## bkz. fx_recovery_aura.gd dosya başı notu. _ally_aura_fx bu OYUNCUNUN
## KENDİ üzerinde gösterilen aura'ları tutar (aura_type -> Node) - hem Melek
## kendi kendine çağırdığında (kendi client'ında) HEM DE ağ üzerinden başka
## bir oyuncunun bize kalkan/can gönderdiği bildirimi geldiğinde
## (broadcast_ally_aura_start/stop, bkz. network_manager.gd) aynı iki
## fonksiyon kullanılıyor - "ally" burada HER ZAMAN "self" demek (bu Node'un
## ÜZERİNDE gösterilen aura), kimin başlattığı önemli değil.
## DÜZELTME (kullanıcı isteği: CraftPix Life/Mana Recovery efektleri): eski
## intro/loop/outro'lu iyileşme.png/kalkan.png aura'sı yerine tam döngülü
## pixel-art büyü çemberleri (bkz. fx_recovery_aura.gd) - Can Basma = Life
## (yeşil), Kalkan Yenileme = Mana (mavi).
## 2026-10-17 (madde 212, kullanıcı A "Işık İpi" bağını seçti): Melek Q/E artık SİHİRLİ BAĞ + DALGA - dostta bağ + bel halkası
## (melek_bond_fx.gd, start_ally_aura_fx("heal"/"shield", kaster)), Melek'in kendisinde bağ renginde hale (fx_melek_halo.tscn,
## props aura_type). CraftPix Life/Mana aura'ları Melek'ten kalktı (Oakley çiçeğinde de 2026-10-19'dan beri Yaprak Halkası, madde 285).
const FxMelekHaloScene := preload("res://scenes/fx_melek_halo.tscn")
const MelekBondScript := preload("res://scripts/melek_bond_fx.gd")
## Melek R (Kutsal Korku) sari pixel parilti - bkz. fx_melek_holy.gd. "holy" aura tipi start_ally_aura_fx ile ally uzerinde de cikar.
const FxMelekHolyScene := preload("res://scenes/fx_melek_holy.tscn")
const MelekHolyScript := preload("res://scripts/fx_melek_holy.gd")
const FxMelekAscendScene := preload("res://scenes/fx_melek_ascend.tscn")
const MelekAscendScript := preload("res://scripts/fx_melek_ascend.gd")
var _ally_aura_fx: Dictionary = {}
## _process_healer_heal_tick/_process_healer_shield_tick'teki "bağ hâlâ
## menzilde mi" geçişlerini izlemek için - aura start/stop'u sadece GERÇEK
## bir değişiklikte tetikler, her saniyelik tik'te tekrar tetiklemez.
var _melek_heal_ally_aura_on: bool = false
var _melek_shield_ally_aura_on: bool = false

## caster: bağı kuran Melek (yerel Player ya da kukla) - "heal"/"shield" bağının ipi onun halesinden çıkar (null = sadece halka).
func start_ally_aura_fx(aura_type: String, caster: Node2D = null) -> void:
	if _ally_aura_fx.has(aura_type) and is_instance_valid(_ally_aura_fx[aura_type]):
		return
	var fx: Node = null
	if aura_type == "heal" or aura_type == "shield":
		fx = MelekBondScript.new()
		fx.setup(aura_type, caster)
	elif aura_type == "holy":
		fx = FxMelekHolyScene.instantiate()
	if fx == null:
		return
	add_child(fx)
	_ally_aura_fx[aura_type] = fx


func stop_ally_aura_fx(aura_type: String) -> void:
	if not _ally_aura_fx.has(aura_type):
		return
	var fx = _ally_aura_fx[aura_type]
	if is_instance_valid(fx) and fx.has_method("stop_aura"):
		fx.call("stop_aura")
	_ally_aura_fx.erase(aura_type)


## Madde 565: bu oyuncudaki Melek E bağı kalkan baloncuğunu açık tutuyor mu (melek_bond_fx.gd holds_bubble). Melek'in KENDİ
## "shield" kaydı hale efektidir (holds_bubble yok) -> false. remote_player.gd _melek_bond_holds_bubble ile aynı.
func _melek_bond_holds_bubble() -> bool:
	var b: Variant = _ally_aura_fx.get("shield")
	if b == null or not is_instance_valid(b) or not (b as Object).has_method("holds_bubble"):
		return false
	return bool((b as Object).call("holds_bubble"))


## BUG DÜZELTMESİ (çok oyunculu genel kontrol sırasında bulundu): Melek'in
## KENDİ üzerindeki aura'sı (self-case) _play_and_broadcast_skill_fx ile
## başlatılıyor (yerel + RPC tek çağrıda), AMA erken bitişte (yetenek süresi
## dolmadan _cancel_active_skill_early() ile iptal edilirse) SADECE yerel
## stop_ally_aura_fx() çağrılıyordu - diğer istemcilerdeki kozmetik kopya
## bundan HİÇ haberdar olmuyor, varsayılan 6sn'lik kendi zaman aşımına kadar
## oynamaya devam ediyordu (CLAUDE.md'nin tam olarak uyardığı "kastın
## ekranında doğru/kapandı, diğerinde eski efekt kalıyor" hatası). Bu
## fonksiyon yerel durdurmayla AYNI anda kendi peer id'mize de bir "durdur"
## bildirimi yayınlıyor - _resolve_aura_target (bkz. network_manager.gd)
## alıcı tarafta "bu benim kendi id'm mi" kontrolüyle doğru RemotePlayer
## kuklasını buluyor.
func stop_self_aura_fx(aura_type: String) -> void:
	stop_ally_aura_fx(aura_type)
	if NetworkManager.is_multiplayer_active:
		NetworkManager.broadcast_ally_aura_stop.rpc(multiplayer.get_unique_id(), aura_type)


## ally'nin (RemotePlayer/yerel Player) ÜZERİNDE aura başlatır/durdurur - hem
## bu client'ta DOĞRUDAN (ally o an ekrandaki hangi node ise) hem de ağdaki
## diğer istemcilere (ally'nin KENDİ ekranı + üçüncü izleyiciler) broadcast
## eder. Pet gibi peer_id'si olmayan hedefler (bkz. _apply_heal_to_ally'deki
## AYNI "peer_id" in kontrolü) sadece yerelde gösterilir, ağ gerekmez.
func _set_ally_aura(ally: Node2D, aura_type: String, on: bool) -> void:
	if not is_instance_valid(ally):
		return
	if ally.has_method("start_ally_aura_fx") and on:
		ally.start_ally_aura_fx(aura_type, self)
	elif ally.has_method("stop_ally_aura_fx") and not on:
		ally.stop_ally_aura_fx(aura_type)
	if NetworkManager.is_multiplayer_active and ("peer_id" in ally):
		var target_peer_id: int = int(ally.peer_id)
		if target_peer_id > 0:
			if on:
				NetworkManager.broadcast_ally_aura_start.rpc(multiplayer.get_unique_id(), target_peer_id, aura_type)
			else:
				NetworkManager.broadcast_ally_aura_stop.rpc(target_peer_id, aura_type)


func _skill_heal() -> void:
	## Kullanıcı isteği: "bütün yetenekler kritik vuruş yapabilir ... can ve
	## kalkan verme de dahil bunlar pozitif olarak artacak" - iyileştirme
	## yeteneklerinde kritik, verilen canı artırıyor.
	var is_crit: bool = _roll_ability_crit()
	## DÜZELTME (kullanıcı isteği: "Melek'in Q ve E can ve kalkan yetenekleri
	## kendisine %50 daha az basmalı, dostlarına bastığı kalkan ve can
	## değişmeyecek") - SADECE Melek'in (roster id 10) kendisine giden anlık
	## can miktarı yarıya iniyor, aşağıdaki müttefik miktarı (ally_heal)
	## bundan HİÇ etkilenmiyor. Bu fonksiyon Oakley için de teorik olarak
	## erişilebilir (bkz. dosya başı "1: _skill_heal()" varsayılan dispatch)
	## ama pratikte Oakley'nin Q'su _try_oakley_flower() ile bypass edildiği
	## için buraya hiç ulaşmıyor - yine de değişiklik bilerek SADECE Melek'e
	## (== 10) scope'landı, Oakley'nin davranışına dokunulmadı.
	## GÜNCELLEME (madde 292, kullanıcı: "melek kimseye can basmıyorsa sadece kendine basıyorsa %100 faydalansın"): %50 yalnız canı
	## eksik bir dosta GERÇEKTEN can gidiyorsa geçerli; kimseye gitmiyorsa (menzilde dost yok / hepsinin canı dolu) Melek %100 alır.
	## Bu yüzden hedefler self-heal'dan ÖNCE seçilir.
	## Evrim "Kopmaz Bağ": can verme menzili %50 fazla (bağ kurulduktan sonra menzil hiç kontrol edilmez - tik'e bkz.).
	var q_range: float = OAKLEY_Q_RANGE * (EVO_MELEK_RANGE_MULT if has_evo("melek_q3") else 1.0)
	_oakley_q_ally_target = _lowest_health_ally_in_range(q_range)
	_melek_q_ally_target2 = null
	if has_evo("melek_qf"):
		_melek_q_ally_target2 = _lowest_health_ally_in_range(q_range, [_oakley_q_ally_target])
	var ally_gets_heal: bool = _ally_has_missing_health(_oakley_q_ally_target) or _ally_has_missing_health(_melek_q_ally_target2)
	var self_amount_mult: float = _melek_self_amount_mult(ally_gets_heal)
	## Evrim "Bereket": Can Basma'nın TÜM iyileştirmesi (anlık + tikler, kendisi + dostlar) %20 fazla.
	var evo_heal_mult: float = EVO_MELEK_HEAL_MULT if has_evo("melek_q4") else 1.0
	## İyileştirme ve Kalkan Gücü Melek'in KENDİ payına da işler (eskiden yalnız dosta giden kısım çarpılıyordu - _apply_heal_to_ally).
	var heal_amount: float = _apply_ability_crit(max_health * OAKLEY_Q_INSTANT_PERCENT * self_amount_mult * evo_heal_mult, is_crit) * heal_power_mult()
	var q_hp_before: float = health
	health = min(max_health, health + heal_amount)
	health_changed.emit(health, max_health)
	BalanceLogScript.on_gain("s:melek_can", health - q_hp_before, 0.0) ## hasar istatistiği (damage_stats.gd)
	_spawn_floating_text("%d" % int(round(heal_amount)), Color(0.4, 0.9, 0.45), true)

	_melek_heal_ally_aura_on = false
	if _oakley_q_ally_target and is_instance_valid(_oakley_q_ally_target) and "max_health" in _oakley_q_ally_target:
		var ally_heal: float = _apply_ability_crit(_oakley_q_ally_target.max_health * OAKLEY_Q_INSTANT_PERCENT * evo_heal_mult, _roll_ability_crit())
		_apply_heal_to_ally(_oakley_q_ally_target, ally_heal, &"s:melek_can")
		## Bağ (madde 212): kuruluşun kendisi haleden dosta koşan parlak baş - ayrıca dalga paketi yollanmaz (tiklerde yollanır).
		_set_ally_aura(_oakley_q_ally_target, "heal", true)
		_melek_heal_ally_aura_on = true
	## Evrim "İkiz Şifa" (Q finali): canı en az İKİNCİ dosta da bağ kurar - bu yeteneğin sağladığının %50'si.
	_melek_heal_ally2_aura_on = false
	if has_evo("melek_qf"):
		if _melek_q_ally_target2 and is_instance_valid(_melek_q_ally_target2) and "max_health" in _melek_q_ally_target2:
			var ally2_heal: float = _apply_ability_crit(_melek_q_ally_target2.max_health * OAKLEY_Q_INSTANT_PERCENT * evo_heal_mult * EVO_MELEK_SECOND_TARGET_RATIO, _roll_ability_crit())
			_apply_heal_to_ally(_melek_q_ally_target2, ally2_heal, &"s:melek_can")
			_set_ally_aura(_melek_q_ally_target2, "heal", true)
			_melek_heal_ally2_aura_on = true
	## Evrim "İtici Işık": bağ sürerken bağlı dostun VE Melek'in saldırıları geri iter - ilk buff hemen (tiklerde tazelenir).
	_melek_refresh_q_buffs()

	## "...ayrıca meleğin üzerindede aynı şekilde gerçekleşecek" - SADECE
	## Melek'te (Oakley bu koda pratikte hiç ulaşmıyor, bkz. yukarıdaki
	## DÜZELTME notu, ama yine de tutarlı olsun diye scope'landı).
	## _play_and_broadcast_skill_fx: CLAUDE.md'nin önerdiği standart yardımcı
	## (hem yerel instantiate hem de RPC yayını tek çağrıda).
	_oakley_q_tick_timer = OAKLEY_Q_TICK_INTERVAL
	## Madde 212: Melek'in halesi bağ renginde (sesi + anlık can artısı fx_melek_halo'da); eski yıldız/parçacık efektleri sadece
	## Melek olmayan (pratikte hiç ulaşmayan) yol için kaldı.
	if GameManager.selected_char_id == 10:
		stop_self_aura_fx("heal") ## önceki kullanımdan kalmış olabilir
		_ally_aura_fx["heal"] = _play_and_broadcast_skill_fx(FxMelekHaloScene, {"aura_type": "heal"})
		return
	_spawn_burst(Color(0.3, 1.0, 0.4))
	if FxOykuHealScene:
		var fx := FxOykuHealScene.instantiate() as Node2D
		add_child(fx)
	_broadcast_skill_scene("res://scenes/fx_oyku_heal.tscn")


## Oakley'nin müttefike can verdiği HER yerde (ULTİ anlık heal + tik) kullanılan
## ortak yardımcı. Hedef bir RemotePlayer ise (yani gerçek bir ağ oyuncusu),
## doğrudan RemotePlayer.heal() çağırmak SADECE Oakley'nin ekranındaki
## kozmetik kuklayı değiştirir - o oyuncunun GERÇEK (yetkili) canı kendi
## istemcisindeki Player node'unda tutulur ve main.gd _process_multiplayer_sync
## her ~50ms'de bir Oakley'nin ekranındaki kuklayı o gerçek değerle EZER, yani
## can hiç artmamış gibi görünür/titrer. Bu yüzden hedefin "peer_id"si varsa
## NetworkManager.sync_ally_heal ile doğrudan o oyuncunun kendi istemcisine
## RPC gönderilir (bkz. _passive_melek'teki aynı desen) - gerçek can orada
## değişir ve normal senkronizasyonla herkese yayılır. peer_id'si olmayan
## yerel müttefikler (ör. Matthew'in yaratığı) eskisi gibi doğrudan .heal()
## alır.
## 2026-10-12: ölü / yerde yatan (kukla yere düşünce is_dead false gelir, is_downed true) dosta can/kalkan basılmaz.
func _ally_is_down(ally: Variant) -> bool:
	return ally != null and is_instance_valid(ally) and (ally.get("is_dead") == true or ally.get("is_downed") == true)


func _apply_heal_to_ally(ally: Node2D, amount: float, src: StringName = &"") -> void:
	if amount <= 0.0 or not is_instance_valid(ally) or _ally_is_down(ally):
		return
	amount *= heal_power_mult() ## İyileştirme ve Kalkan Gücü (veren taraf)
	_item_light_guard_on_support(ally)
	if src != &"": ## hasar istatistiği: dostun EKSİK canını aşan kısım sayılmaz
		var room: float = (float(ally.get("max_health")) - float(ally.get("health"))) if ally.get("max_health") != null and ally.get("health") != null else amount
		BalanceLogScript.on_gain(String(src), minf(amount, maxf(room, 0.0)), 0.0)
	if "peer_id" in ally:
		var target_peer_id: int = int(ally.peer_id)
		## Kendi sunucumuzda host da geçerli bir peer id'ye (1) sahip olabilir.
		if target_peer_id > 0 and NetworkManager.is_multiplayer_active:
			## Kullanıcı isteği (2026-09-25): bastığımız can hem BİZDE (kuklanın üstünde, burada) hem ONDA
			## (kendi Player.heal'i, sync_ally_heal) görünür; üçüncü oyuncular görmez.
			if ally.has_method("show_support_number"):
				ally.show_support_number(amount, false)
			NetworkManager.sync_ally_heal.rpc(target_peer_id, amount)
			NetworkManager.report_support(target_peer_id) ## destek sayacı (balans kaydı, NetworkManager.report_support)
			return
	if ally.has_method("heal"):
		ally.heal(amount)


## BUG DÜZELTMESİ (kullanıcı bildirimi: "oakley ve meleğin kalkan yenileme
## yeteneği takım arkadaşlarına kalkan vermiyor") - _apply_heal_to_ally
## (can) ile BİREBİR AYNI desen, sadece kalkan için (bkz. network_manager.gd
## sync_ally_shield_heal). _process_healer_shield_tick() eskiden müttefik
## hedefine DOĞRUDAN .heal_shield() çağırıyordu - RemotePlayer hedeflerde bu
## sadece kozmetik kuklayı etkiliyordu.
func _apply_shield_heal_to_ally(ally: Node2D, amount: float, src: StringName = &"") -> void:
	if amount <= 0.0 or not is_instance_valid(ally) or _ally_is_down(ally):
		return
	amount *= heal_power_mult() ## İyileştirme ve Kalkan Gücü (veren taraf)
	_item_light_guard_on_support(ally)
	if src != &"":
		var room: float = (float(ally.get("item_shield_max")) - float(ally.get("item_shield_hp"))) if ally.get("item_shield_max") != null and ally.get("item_shield_hp") != null else amount
		BalanceLogScript.on_gain(String(src), 0.0, minf(amount, maxf(room, 0.0)))
	if "peer_id" in ally:
		var target_peer_id: int = int(ally.peer_id)
		if target_peer_id > 0 and NetworkManager.is_multiplayer_active:
			## bkz. _apply_heal_to_ally'deki aynı not (kalkan = mavi sayı).
			if ally.has_method("show_support_number"):
				ally.show_support_number(amount, true)
			NetworkManager.sync_ally_shield_heal.rpc(target_peer_id, amount)
			NetworkManager.report_support(target_peer_id) ## destek sayacı (balans kaydı, NetworkManager.report_support)
			return
	if ally.has_method("heal_shield"):
		ally.heal_shield(amount)


## Dalga/ışın FX'i artık Oakley'yi (caster) her karede TAKİP eder (bkz.
## fx_wave_beam.gd start_pos güncellemesi) - eskiden başlangıç noktası
## SADECE çağrıldığı anki konumda sabit kalıyordu, Oakley hareket ederse
## ışın havada asılı kalmış gibi görünüyordu (kullanıcı bildirimi: "efekt
## oakleyi takip etmiyor sadece takım arkadaşına doğru gidiyor").
func _spawn_wave_beam_to_ally(target: Node2D, wave_type: String) -> void:
	if not is_instance_valid(target):
		return
	if wave_type == "heal" or wave_type == "shield":
		## Melek Q/E bağı (madde 212, A "Işık İpi"): her tikte dostun bağının üstünden haleden dosta DALGA PAKETİ koşar
		## (melek_bond_fx.gd pulse). Eskiden Q dalga ışını (fx_wave_beam), E uçan kırıntılardı (fx_shard_stream). Ağ yolu aynı
		## (broadcast_wave_fx -> alıcıda aynı pulse_on).
		MelekBondScript.pulse_on(target, wave_type)
	elif FxWaveBeamScene:
		var wave: Node2D = FxWaveBeamScene.instantiate() as Node2D
		get_tree().current_scene.add_child(wave)
		if wave.has_method("setup"):
			wave.setup(global_position, target, wave_type, self)
	if NetworkManager.is_multiplayer_active:
		var target_path: String = String(target.get_path())
		var target_peer_id: int = int(target.peer_id) if "peer_id" in target else 0
		NetworkManager.broadcast_wave_fx.rpc(global_position, target_path, wave_type, multiplayer.get_unique_id(), target_peer_id)




## 6 saniyelik aktif pencere boyunca saniyede bir tetiklenir (bkz.
## OAKLEY_Q_TICK_INTERVAL) - hem Oakley'yi hem de (hâlâ menzilde/canlıysa)
## _skill_heal()'de kilitlenen müttefiği aynı anda iyileştirir. Sadece
## Oakley'nin ULTİ'si aktifken çalışır (bkz. get_skill_character_id()==1).
func _process_healer_heal_tick(delta: float) -> void:
	if skill_state != "active" or get_skill_character_id() != 1:
		return
	_oakley_q_tick_timer -= delta
	if _oakley_q_tick_timer > 0.0:
		return
	_oakley_q_tick_timer += OAKLEY_Q_TICK_INTERVAL

	## bkz. MELEK_Q_TICK_ATTACK_RATIO üstündeki DÜZELTME notu - Melek (roster
	## 10) KENDİ oranını kullanır, Oakley OAKLEY_Q_TICK_ATTACK_RATIO'da
	## değişmeden kalır.
	var attack_ratio: float = MELEK_Q_TICK_ATTACK_RATIO if GameManager.selected_char_id == 10 else OAKLEY_Q_TICK_ATTACK_RATIO
	## Evrim "Bereket": tikler de %20 fazla.
	var evo_heal_mult: float = EVO_MELEK_HEAL_MULT if has_evo("melek_q4") else 1.0
	var attack_power_bonus: float = damage_bonus * attack_ratio
	## bkz. _skill_heal()'deki AYNI Melek kuralı (madde 292) - SADECE self_tick'e uygulanıyor, ally_tick (aşağısı)
	## attack_power_bonus'u TAM olarak kullanır. Bu tikte canı eksik bir dosta gerçekten can gidiyorsa %50, yoksa %100.
	var ally_in_range: bool = _melek_bond_holds(_oakley_q_ally_target, OAKLEY_Q_RANGE, "melek_q3") \
			and "max_health" in _oakley_q_ally_target
	var ally2_in_range: bool = _melek_bond_holds(_melek_q_ally_target2, OAKLEY_Q_RANGE, "melek_q3") \
			and "max_health" in _melek_q_ally_target2
	var ally_gets_heal: bool = (ally_in_range and _ally_has_missing_health(_oakley_q_ally_target)) \
			or (ally2_in_range and _ally_has_missing_health(_melek_q_ally_target2))
	var self_amount_mult: float = _melek_self_amount_mult(ally_gets_heal)

	## Kendisi: %1 kendi max canı + saldırı gücünün %60'ı. Kullanıcı isteği:
	## "bütün yetenekler kritik vuruş yapabilir" - her tik kendi kritik zarını
	## atıyor.
	var self_tick: float = _apply_ability_crit((max_health * OAKLEY_Q_TICK_PERCENT + attack_power_bonus) * self_amount_mult * evo_heal_mult, _roll_ability_crit()) * heal_power_mult() ## kendi payı da İyileştirme Gücü ile büyür
	if self_tick > 0.0 and health < max_health:
		var tick_hp_before: float = health
		health = min(max_health, health + self_tick)
		health_changed.emit(health, max_health)
		BalanceLogScript.on_gain("s:melek_can", health - tick_hp_before, 0.0)

	## Müttefik: %1 KENDİ max canı + Oakley'nin saldırı gücünün %60'ı - hedef
	## hâlâ geçerli/canlı VE menzildeyse (multiplayer'da hareket edebilir).
	## Evrim "Kopmaz Bağ": bağ kurulduktan sonra menzil kontrol edilmez (ally_in_range yukarıda hesaplandı).
	if ally_in_range:
		var ally_tick: float = _apply_ability_crit((_oakley_q_ally_target.max_health * OAKLEY_Q_TICK_PERCENT + attack_power_bonus) * evo_heal_mult, _roll_ability_crit())
		if ally_tick > 0.0:
			_apply_heal_to_ally(_oakley_q_ally_target, ally_tick, &"s:melek_can")
			_spawn_wave_beam_to_ally(_oakley_q_ally_target, "heal")
	## Evrim "İkiz Şifa": ikinci dost aynı tikin %50'si.
	if ally2_in_range:
		var ally2_tick: float = _apply_ability_crit((_melek_q_ally_target2.max_health * OAKLEY_Q_TICK_PERCENT + attack_power_bonus) * evo_heal_mult * EVO_MELEK_SECOND_TARGET_RATIO, _roll_ability_crit())
		if ally2_tick > 0.0:
			_apply_heal_to_ally(_melek_q_ally_target2, ally2_tick, &"s:melek_can")
			_spawn_wave_beam_to_ally(_melek_q_ally_target2, "heal")
	if ally2_in_range and not _melek_heal_ally2_aura_on:
		_set_ally_aura(_melek_q_ally_target2, "heal", true)
		_melek_heal_ally2_aura_on = true
	elif not ally2_in_range and _melek_heal_ally2_aura_on:
		_set_ally_aura(_melek_q_ally_target2, "heal", false)
		_melek_heal_ally2_aura_on = false
	_melek_refresh_q_buffs()
	## Kullanıcı isteği ("efekt sistemi" - iyileşme.png): "iyileşme bağı
	## kesilirse efekt de kapanmalı" - ally_in_range HER tik'te (saniyede
	## bir) tazelendiği için, geçiş anları (bağlandı/koptu) burada yakalanıp
	## sadece o anda start/stop tetiklenir, her tik'te tekrar tetiklenmez.
	if ally_in_range and not _melek_heal_ally_aura_on:
		_set_ally_aura(_oakley_q_ally_target, "heal", true)
		_melek_heal_ally_aura_on = true
	elif not ally_in_range and _melek_heal_ally_aura_on:
		_set_ally_aura(_oakley_q_ally_target, "heal", false)
		_melek_heal_ally_aura_on = false



## ---------- Büyücü Kız (roster 4, "skill": 3, TEMEL: 4 varyasyon) ----------
## Kullanıcı isteği ile eklenen yeni kit:
##   Pasif: "Büyü Dalgası" (2026-10-04) - her yetenekte silahlar ileri fırlayıp hemen +%30 ateş eder (BUYUCU_PASSIVE_SHOT_MULT,
##     _buyucu_on_skill_used). Eski "Kadim Patlama" (öldürülen yaratık patlayıp çevresine alan hasarı verirdi) 2026-09-23'te
##     silinmişti; onun mühür görseli "Arcane Patlama" evriminde kullanılıyordu, 2026-11-11 (madde 563) "Yıldız Tozu" (fx_arcane_blast) oldu.
##   TEMEL (E): 4 farklı varyasyon, her birinin KENDİ bekleme süresi ayrı ayrı
##     işler (bkz. _buyucu_variation_cooldowns, _buyucu_try_activate_variation) -
##     standart skill2_state makinesini KULLANMAZ, Korsan/Necromancer'ın
##     şarj-tabanlı TEMEL'leriyle AYNI mimari desen.
##   ULTİ (R): SADECE hangi varyasyonun aktif olduğunu değiştirir (bkz.
##     _skill_buyucu_switch_variation) - eski "Hızlı Ateş" (10sn saldırı hızı
##     buff'ı) TAMAMEN kaldırıldı.
const BUYUCU_VARIATION_COUNT := 4
## skill2 kimlik uzayında Büyücü'ye ayrılmış 4 sabit id (bkz. SKILL2_TIMING) -
## characters.gd'nin statik "skill2" alanı SADECE HUD ikonunun ilk karede
## görünür olması için var, gerçek/güncel id HER ZAMAN get_skill2_id()'nin
## buyucu_variation'a göre dinamik döndürdüğü değer.
const BUYUCU_VARIATION_SKILL2_IDS: Array[int] = [22, 23, 24, 25]
const BUYUCU_VARIATION_NAMES: Array[String] = [
	"Arcane Lanet", "Don Nova", "Hortum", "Meteor Patlaması",
]

## Varyasyon 1: Arcane Lanet - yaratıklar arasında sırayla sekip her sekişte
## hasar veren bir lanet (bkz. weapon.gd'nin Şimşek Asası zincir sıçraması
## _apply_chain_jumps ile AYNI aday seçim mantığı, tek fark burada TEK bir
## lanet SIRAYLA (kısa gecikmelerle) sekiyor - Assasin Çocuk'un Gölge
## Hücumu'ndaki "çok hızlı, hiçbir şey anlaşılmıyor" bildiriminden ders).
const BUYUCU_ARCANE_BOUNCE_COUNT := 4
## Kullanıcı isteği: "büyücü kızın arcane lanetinin ... saldırı gücü oranını
## %30 dan %80e yükselt" - açıklama metni (bkz. aşağıdaki dinamik açıklama
## bloğu) bu sabiti otomatik okuyup yüzdeyi gösterdiği için ayrıca elle
## güncellemeye gerek yok.
const BUYUCU_ARCANE_BOUNCE_RATIO := 0.80
const BUYUCU_ARCANE_BOUNCE_RANGE := 280.0
## 2026-11-11 (madde 563, kullanıcı: "bu yeteneğin biraz daha yavaş sıçramasını istiyorum"): hasar artık lanet gözü hedefe VARINCA
## (eskiden göz kalkarken vuruyordu - patlama gözden 0,2-0,4 sn önce görünüyordu, sonraki göz 0,14 sn sonra kalkıyordu, aynı anda
## 2-3 göz uçuyordu). Uçuş süresi = mesafe / FxArcaneSkullBounce.SPEED (750 -> 600 dünya/sn), varıştan sonra bu kadar bekleyip seker.
const BUYUCU_ARCANE_BOUNCE_DELAY := 0.10

## Varyasyon 2: Don Nova - etraftaki TÜM yaratıkları yavaşlatır + anlık hasar.
## Kullanıcı isteği (2026-10-04): "büyücü kızın don novası artık düşmanları dondurmak yerine 6 saniyeliğine %80 yavaşlatıyor çünkü
## donma olayı geliştirmelere eklenecek" - eskiden enemy.gd apply_freeze_full ile 6 sn tam donma. Artık enemy.gd apply_frost_slow
## (mavimsi ton + buz kristalleri); donma R finali "Ateş ve Buz"da (EVO_BUYUCU_NOVA_FREEZE_TIME).
const BUYUCU_NOVA_RADIUS := 320.0
const BUYUCU_NOVA_SLOW_PERCENT := 0.8
const BUYUCU_NOVA_SLOW_DURATION := 6.0
const BUYUCU_NOVA_DAMAGE_RATIO := 2.0 ## 2026-10-10 Büyücü buff: %100 -> %200

## PASİF "Büyü Dalgası" (kullanıcı isteği 2026-10-04): "Büyücü kız her yetenek kullandığında silahları aniden sertçe ileri itilip
## aynı anda atış yaparak verdikleri sonraki atışın hasarını %30 arttırır. (saldırı hızı bekleme süresi sıfırlanır ve aniden ateş
## ederler)". Q (set değişimi) pasifi TETİKLEMEZ (kullanıcı isteği 2026-10-04: "Q yeteneğiyle etkinleşmesini istemiyorum"). Silah
## tarafı weapon.gd arcane_surge (bekleme sıfırlama + güçlendirilmiş atış; silah ikonunda animasyon YOK - 2026-11-11, kullanıcı isteği).
const BUYUCU_PASSIVE_SHOT_MULT := 1.6 ## 2026-10-10 Büyücü buff: +%30 -> +%60

## Varyasyon 3: Hortum - bkz. fx_buyucu_tornado.gd (bağımsız, dolaşan bir
## varlık olarak ayrı bir script dosyasında implemente edildi).
const BUYUCU_TORNADO_COUNT := 3
const BUYUCU_TORNADO_DURATION := 15.0
const BUYUCU_TORNADO_HIT_RATIO := 0.90 ## 2026-09-24 denge turu: %120 -> %90 (açıklama metni bu sabitten üretiliyor)
const BUYUCU_TORNADO_HIT_INTERVAL := 1.0
const BUYUCU_TORNADO_RADIUS := 380.0
const BUYUCU_TORNADO_TOUCH_RADIUS := 46.0

## Varyasyon 4: Meteor Patlaması - 5sn hareketsiz kalıp odaklanır (bkz.
## is_buyucu_channeling/_physics_process hareket kilidi), bu süre boyunca
## etrafa telegraph edilen (kısa bir uyarı halkasıyla önceden gösterilen)
## meteorlar düşer.
## 2026-10-10 BÜYÜCÜ BUFF (kullanıcı: "büyücü çok güçsüz diye kimse oynamıyor" -> analiz önerilerinin hepsi onaylandı): meteor kanalı 5 -> 3 sn, kanal boyunca YÜRÜNEBİLİR
## (BUYUCU_METEOR_CAN_MOVE; meteorlar oyuncunun O ANKİ konumunun çevresine düşer), meteorlar artık YARATIKLARIN üstüne düşer (BUYUCU_METEOR_AIM_CHANCE; eskiden 420 px
## dairede rastgele noktaya düşüp bir yaratığa ortalama ~0,3 meteor isabet ediyordu), bekleme 120 -> 75 sn (SKILL2_TIMING[25]).
const BUYUCU_METEOR_CAN_MOVE := true
const BUYUCU_METEOR_AIM_CHANCE := 0.8 ## meteorun bu olasılıkla menzildeki rastgele bir yaratığın (+-18 px) üstüne düşmesi; yoksa rastgele nokta
const BUYUCU_METEOR_CHANNEL_TIME := 3.0
const BUYUCU_METEOR_RADIUS := 420.0
const BUYUCU_METEOR_HIT_RATIO := 1.20
const BUYUCU_METEOR_IMPACT_RADIUS := 70.0
const BUYUCU_METEOR_INTERVAL := 0.4
const BUYUCU_METEOR_TELEGRAPH_TIME := 0.5

const FxKorsanExplosionScene := preload("res://scenes/fx_korsan_explosion.tscn")
const FxLightningChainScene := preload("res://scenes/fx_lightning_chain.tscn")
const FxSkillRingScene := preload("res://scenes/fx_skill_ring.tscn")
## DÜZELTME (kullanıcı bildirimi: "büyücü kızın bazı skill efektleri
## görünmüyor ve görünenlerin de eski efektleri görünüyor, yeni efektler
## yaptırılmıştı ziva agent tarafından"): bu üç sahne (ve fx_arcane_impact.gd,
## FxArcaneSkullBounce'ın kendi içinden doğrudan preload ettiği, ayrı bir
## sahneye ihtiyacı yok) zaten scripts/ klasöründe tam çalışır halde
## duruyordu ama HİÇBİR ability fonksiyonundan çağrılmıyordu - Meteor hâlâ
## Korsan'ın bomba patlamasını (FxKorsanExplosionScene), Arcane Lanet hâlâ
## genel şimşek zinciri efektini (FxLightningChainScene) kullanıyordu.
const FxArcaneSkullBounceScene := preload("res://scenes/fx_arcane_skull_bounce.tscn")
const FxFrostNovaBurstScene := preload("res://scenes/fx_frost_nova_burst.tscn")
const FxFrostNovaBurstScript := preload("res://scripts/fx_frost_nova_burst.gd") ## DEFAULT_DURATION / front_ratio (madde 533)
const FxMeteorStrikeScene := preload("res://scenes/fx_meteor_strike.tscn")
const FxBuyucuMeteorChannelScene := preload("res://scenes/fx_buyucu_meteor_channel.tscn") ## Meteor kanal çemberi + korlar (madde 188)
const FxBuyucuTornadoScript := preload("res://scripts/fx_buyucu_tornado.gd")
## Hortum dökümü: ayak altında açılan rüzgâr girdabı (madde 188; eski renkli _spawn_burst yerine).
const FxBuyucuTornadoCastScene := preload("res://scenes/fx_buyucu_tornado_cast.tscn")

## DÜZELTME (kullanıcı isteği: "3 skill sistemine geçtiğimiz için büyücü
## kızın ultisi diğer 2 skilin varyasyonunu değiştirecek, E ve R'nin kendi
## sabit 2'şerli setleri olacak") - eskiden ULTİ 4 varyasyon arasında TEK
## TEK döngüsel geçiş yapıyordu (buyucu_variation 0->1->2->3->0) ve HEM
## E HEM R (o zaman R yoktu) bu TEK değişkeni okuyordu. Artık E ve R SABİT
## birer ikili set: Set 1 = {E: Arcane Lanet(0), R: Hortum(2)}, Set 2 =
## {E: Don Nova(1), R: Meteor Patlaması(3)} - ULTİ sadece "hangi set aktif"
## (buyucu_variation_set, 0/1) bayrağını değiştirir, İKİ slot da AYNI ANDA
## öteki sete geçer. buyucu_variation ve _buyucu_variation_cooldowns (4
## elemanlı, varyasyon id'sine göre indeksli) ALTTA YATAN depolama olarak
## AYNEN kalıyor - buyucu_variation artık "ULTİ ile döngüsel değişen" değil,
## "E ve R'nin BUYUCU_SET_*_VARIATIONS üzerinden TÜRETTİĞİ" bir değer;
## bkz. get_skill2_id/get_skill3_id/_skill_buyucu_switch_variation.
var buyucu_variation: int = 0
var buyucu_variation_set: int = 0 ## 0 veya 1 - ULTİ (Q) ile değişir
## Kullanıcı isteği (2026-10-04): "hortum yeteneğini Q2'ye (E) taşıyıp Q2'deki don nova'yı da boş kalan R kısmına taşı" - Hortum ile
## Don Nova yer değiştirdi: Set 1 = {E: Arcane Lanet, R: Don Nova}, Set 2 = {E: Hortum, R: Meteor Patlaması}. Değerler VARYASYON id'leri
## (0 Arcane, 1 Don Nova, 2 Hortum, 3 Meteor); karakter ikonları characters.gd skill2/skill3_variation_icons SET sırasındadır.
## Slot değişince bedel/açılış seviyesi de slotu izler: Hortum artık TEMEL bedelini öder ve 1. seviyede açık, Don Nova ULTİ bedelini öder ve 10. seviyede açılır.
const BUYUCU_SET_E_VARIATIONS: Array[int] = [0, 2] ## E: Arcane Lanet, Hortum
const BUYUCU_SET_R_VARIATIONS: Array[int] = [1, 3] ## R: Don Nova, Meteor Patlaması
var _buyucu_variation_cooldowns: Array[float] = [0.0, 0.0, 0.0, 0.0]
var is_buyucu_channeling: bool = false ## Meteor odaklanma kanalı - hareket kilidi
var _buyucu_meteor_channel_active: bool = false
var _buyucu_meteor_channel_timer: float = 0.0
var _buyucu_meteor_origin: Vector2 = Vector2.ZERO
var _buyucu_meteor_spawn_timer: float = 0.0
var _buyucu_meteor_power: float = 1.0 ## bu kanalın meteorlarının boyut/hasar çarpanı (Efsunlu Büyü)
var _buyucu_active_tornadoes: Array = []
## Evrim "Yükseliş" (R1) görseli - yerel oyuncu ve uzak kukla aynı script (bkz. is_buyucu_airborne).
const BuyucuLevitateScript := preload("res://scripts/buyucu_levitate.gd")


## Ana _physics_process döngüsünden her karede çağrılır (bkz. o fonksiyondaki
## _process_korsan_bombs/_process_matthew_speed_lines ile AYNI desen) -
## Büyücü Kız SEÇİLİ DEĞİLKEN tamamen no-op, başka karakterlere hiçbir
## etkisi yok.
func _process_buyucu(delta: float) -> void:
	if GameManager.selected_char_id != 4:
		return
	_tick_buyucu_cooldowns(_rdelta(delta)) ## varyasyon beklemeleri güvenli alanda donar (madde 325)
	_buyucu_active_tornadoes = _buyucu_active_tornadoes.filter(func(t): return is_instance_valid(t))
	_process_buyucu_meteor(delta)
	_process_buyucu_nova(delta) ## Don Nova odağı + yayılan dalga (madde 533)


## Büyücü E/R varyasyon bekleme sayaçları (ölüyken de ilerler - bkz. _process_cooldowns_while_down).
func _tick_buyucu_cooldowns(delta: float) -> void:
	if GameManager.selected_char_id != 4:
		return
	for i in range(BUYUCU_VARIATION_COUNT):
		if _buyucu_variation_cooldowns[i] > 0.0:
			_buyucu_variation_cooldowns[i] = max(0.0, _buyucu_variation_cooldowns[i] - delta)


func get_buyucu_variation_name() -> String:
	return BUYUCU_VARIATION_NAMES[buyucu_variation]


## R slotu (skill3) için AYNI isim - artık E ve R BAĞIMSIZ birer sabit
## varyasyon gösterdiği için (bkz. BUYUCU_SET_E_VARIATIONS/BUYUCU_SET_R_
## VARIATIONS üstündeki yorum) hud.gd'nin skill3_icon'u da kendi setini
## okuyabilsin diye eklendi.
func get_buyucu_variation_name_r() -> String:
	return BUYUCU_VARIATION_NAMES[BUYUCU_SET_R_VARIATIONS[buyucu_variation_set]]


## DÜZELTME (Büyücü Kız rework): açıklama metni artık HERHANGİ bir varyasyon
## index'i için üretilebilsin diye parametreli hale getirildi -
## get_buyucu_variation_desc() (E slotu, eski davranış AYNEN) ve
## get_buyucu_variation_desc_r() (R slotu) İKİSİ DE bu tek fonksiyonu
## çağırıyor, metin/oran/bekleme süresi formülleri TEK YERDE kalıyor.
func _buyucu_variation_desc_for(variation: int, kind: String) -> String:
	## kind: yuvanın türü ("TEMEL" = E, "ULTİ" = R) - varyasyon yuva değiştirebildiği için (2026-10-04 Hortum<->Don Nova) önek
	## varyasyonun değil o anki YUVANIN türünü göstermeli; aşağıdaki metinlerin ön eki bununla değiştirilir.
	var text: String = _buyucu_variation_text(variation)
	var paren: int = text.find(" (")
	return kind + text.substr(paren) if paren > 0 else text


func _buyucu_variation_text(variation: int) -> String:
	## Sayı/oranlar evrimlerle güncel (Büyü Fırtınası 7 sekme / 5 hortum, Güçlü Büyü x1,3) - ipucu gerçekte olanı söylesin.
	match variation:
		0:
			return Loc.t("TEMEL (Arcane Lanet): mana kalkanı harcamaz; yaratıklar arasında %d kez sekip her sekişte saldırı gücünün %%%d'ü kadar hasar verir. (%.0fsn bekleme)") % [
				_buyucu_arcane_bounce_count(), int(round(_buyucu_arcane_ratio() * 100.0)), float(SKILL2_TIMING[22]["cooldown"])]
		1:
			return Loc.t("TEMEL (Don Nova): 0.5sn durup odaklanır, sonra yavaşça yayılan buz dalgası değdiği yaratıkları %.0fsn boyunca %%%d yavaşlatır ve saldırı gücünün %%%d'ü kadar hasar verir. (%.0fsn bekleme)") % [
				BUYUCU_NOVA_SLOW_DURATION, int(BUYUCU_NOVA_SLOW_PERCENT * 100.0), int(BUYUCU_NOVA_DAMAGE_RATIO * 100.0), float(SKILL2_TIMING[23]["cooldown"])]
		2:
			return Loc.t("ULTİ (Hortum): %.0fsn boyunca dolaşan %d hortum çıkarır, her biri değdiği yaratığa saniyede en fazla 1 kez saldırı gücünün %%%d'ü kadar hasar verir. (%.0fsn bekleme)") % [
				BUYUCU_TORNADO_DURATION, _buyucu_tornado_count(), int(round(_buyucu_tornado_ratio() * 100.0)), float(SKILL2_TIMING[24]["cooldown"])]
		3:
			return Loc.t("ULTİ (Meteor Patlaması): %.0fsn odaklanıp (yürüyebilirsin) çevrendeki yaratıkların üstüne saldırı gücünün %%%d'ü kadar hasar veren meteorlar yağdırır. (%.0fsn bekleme)") % [
				BUYUCU_METEOR_CHANNEL_TIME, int(BUYUCU_METEOR_HIT_RATIO * 100.0), float(SKILL2_TIMING[25]["cooldown"])]
		_:
			return ""


## Kısa ipucu metni (madde 756; Shift'siz HUD ipucu). Uzun metinle aynı sayılar; kalıp seçili dilde çevrilmemişse uzun metne düşer.
func _buyucu_variation_short_for(variation: int, kind: String) -> String:
	var fmt: String = ""
	var args: Array = []
	match variation:
		0:
			fmt = Loc.t_short("TEMEL (Arcane Lanet): %d kez seken büyü, her sekişte saldırı gücünün %%%d'ü kadar hasar.")
			args = [_buyucu_arcane_bounce_count(), int(round(_buyucu_arcane_ratio() * 100.0))]
		1:
			fmt = Loc.t_short("TEMEL (Don Nova): buz dalgası %.0fsn %%%d yavaşlatır, saldırı gücünün %%%d'ü kadar hasar verir.")
			args = [BUYUCU_NOVA_SLOW_DURATION, int(BUYUCU_NOVA_SLOW_PERCENT * 100.0), int(BUYUCU_NOVA_DAMAGE_RATIO * 100.0)]
		2:
			fmt = Loc.t_short("ULTİ (Hortum): %.0fsn dolaşan %d hortum, değdiğine saldırı gücünün %%%d'ü kadar hasar.")
			args = [BUYUCU_TORNADO_DURATION, _buyucu_tornado_count(), int(round(_buyucu_tornado_ratio() * 100.0))]
		3:
			fmt = Loc.t_short("ULTİ (Meteor Patlaması): %.0fsn odaklanıp çevreye saldırı gücünün %%%d'ü kadar hasar veren meteorlar yağdırır.")
			args = [BUYUCU_METEOR_CHANNEL_TIME, int(BUYUCU_METEOR_HIT_RATIO * 100.0)]
	if fmt == "":
		return _buyucu_variation_desc_for(variation, kind)
	var text: String = fmt % args
	var paren: int = text.find(" (")
	return kind + text.substr(paren) if paren > 0 else text


func get_buyucu_variation_short() -> String:
	return _buyucu_variation_short_for(BUYUCU_SET_E_VARIATIONS[buyucu_variation_set], "TEMEL")


func get_buyucu_variation_short_r() -> String:
	return _buyucu_variation_short_for(BUYUCU_SET_R_VARIATIONS[buyucu_variation_set], "ULTİ")


func get_buyucu_variation_desc() -> String:
	return _buyucu_variation_desc_for(BUYUCU_SET_E_VARIATIONS[buyucu_variation_set], "TEMEL")


func get_buyucu_variation_desc_r() -> String:
	return _buyucu_variation_desc_for(BUYUCU_SET_R_VARIATIONS[buyucu_variation_set], "ULTİ")


func get_buyucu_variation_cooldown_remaining() -> float:
	return _buyucu_variation_cooldowns[buyucu_variation]


func get_buyucu_variation_cooldown_remaining_r() -> float:
	return _buyucu_variation_cooldowns[BUYUCU_SET_R_VARIATIONS[buyucu_variation_set]]


## ULTİ (Q) - artık aktif bir efekt DEĞİL, SADECE E ve R'nin hangi SABİT
## sette olduğunu (Set 1: E=Arcane Lanet/R=Hortum, Set 2: E=Don Nova/
## R=Meteor Patlaması) İKİSİNİ BİRDEN değiştirir (bkz. buyucu_variation_set/
## BUYUCU_SET_E_VARIATIONS/BUYUCU_SET_R_VARIATIONS üstündeki yorum).
## buyucu_variation, E slotunun o anki varyasyonunu YANSITAN bir "yansıma"
## değişkeni olarak burada senkron tutuluyor - get_buyucu_variation_name/
## desc/cooldown_remaining (E'nin HUD gösterimi) DEĞİŞMEDEN çalışmaya devam
## etsin diye.
const FxMageSwapScene := preload("res://scenes/fx_mage_swap.tscn")

func _skill_buyucu_switch_variation() -> void:
	buyucu_variation_set = 1 - buyucu_variation_set
	buyucu_variation = BUYUCU_SET_E_VARIATIONS[buyucu_variation_set]
	_spawn_floating_text(BUYUCU_VARIATION_NAMES[buyucu_variation], Color(0.75, 0.45, 1.0))
	## Kullanıcı isteği ("efekt sistemi"): "bu efekt büyücü kız her Q ile
	## yeteneklerini değiştirdiğinde üstünde gösterilecek" - _play_and_
	## broadcast_skill_fx TEK çağrıda hem yerel instantiate'ı hem de diğer
	## istemcilere RPC yayınını yapıyor (bkz. CLAUDE.md - iki ayrı yer asla
	## sapamaz). 2026-10-16 (madde 188): büyü kitabı + set zerreleri; renk yeni sete göre (props uzak kopyaya da gider). Eski
	## _spawn_burst (renkli patlama) kaldırıldı - kitabın parlaması onun yerini tuttu.
	_play_and_broadcast_skill_fx(FxMageSwapScene, {"target_set": buyucu_variation_set})
	## Kısa/tiz bir "büyü değişimi" sesi - eski buyucu_ulti_sound (10sn'lik
	## dramatik klip) artık burada KULLANILMIYOR (bkz. _activate_skill()
	## üstündeki yorum), bu aksiyon anlık ve sık tetiklenebilir olduğu için.
	## DÜZELTME (derin multiplayer denetimi): elle AudioStreamPlayer2D
	## kurmak yerine _play_networked_sound kullanılıyor artık - eski hali
	## sesi sadece yerelde çalıyordu, uzak oyuncular büyü değişimini hiç
	## duymuyordu.
	_play_networked_sound("res://assets/audio/arcane_attack.mp3", randf_range(1.35, 1.55), -4.0)
	## Evrim "Kalkan Akışı" (Q1): set değişiminde maks. kalkanın %10'u - 10 sn'de en fazla bir kez.
	if has_evo("buyucu_q1") and item_shield_max > 0.0 and Time.get_ticks_msec() >= _evo_buyucu_q1_ready_msec:
		_evo_buyucu_q1_ready_msec = Time.get_ticks_msec() + int(EVO_BUYUCU_Q1_COOLDOWN * 1000.0)
		heal_shield(item_shield_max * EVO_BUYUCU_Q1_SHIELD_RATIO, true, true, &"s:buyucu_degisim")
		_play_and_broadcast_skill_fx(FxEvoShieldRefillScene)
	## Q (set değişimi) pasifi TETİKLEMEZ (kullanıcı isteği 2026-10-04) - sadece E ve R (_buyucu_cast_variation).


## TEMEL (E) - Korsan'ın Saatli Bomba'sı/Necromancer'ın İskelet Çağır'ıyla
## AYNI mimari desen: standart skill2_state == "ready" bekleme makinesini
## KULLANMAZ, her varyasyonun KENDİ bekleme süresini (_buyucu_variation_
## cooldowns) doğrudan kontrol eder - bir varyasyonu kullanıp ULTİ ile başka
## birine geçmek O VARYASYONUN bekleme süresini atlatmaz, her biri bağımsız
## ilerler.
func _buyucu_try_activate_variation() -> void:
	## DÜZELTME (Büyücü Kız rework): buyucu_variation, _skill_buyucu_switch_
	## variation()'da HER SET DEĞİŞİMİNDE zaten BUYUCU_SET_E_VARIATIONS[
	## buyucu_variation_set]'e senkronlanıyor - burada AYRICA senkronlayıp
	## olası bir gelecekteki sapmayı (iki yerin farklı şey söylemesi,
	## CLAUDE.md'nin tam da uyardığı hata sınıfı) baştan engelliyoruz.
	buyucu_variation = BUYUCU_SET_E_VARIATIONS[buyucu_variation_set]
	if _buyucu_variation_cooldowns[buyucu_variation] > 0.0:
		return
	## DÜZELTME (kullanıcı bildirimi: "büyücü kızın Q yeteneği kalkan harcıyor
	## ama E yeteneği harcamıyor, tam tersi olmalı") - eskiden burada (TEMEL/E)
	## hiç kalkan bedeli alınmıyordu, ULTİ (Q, _skill_buyucu_switch_variation)
	## ise _activate_skill()'in standart ULTİ bedelini ödüyordu - istenenin TAM
	## TERSİYDİ. Artık diğer karakterlerin TEMEL'leriyle (_activate_skill2())
	## AYNI standart kalkan bedeli burada uygulanıyor; Q ise _activate_skill()
	## içindeki ayrı muafiyetle (char_id != 3) bedelsiz kalıyor.
	## Yetenek Kitabı: bkz. item_skill_shield_cost_reduction üstündeki yorum. Evrim "Tutumlu Büyü": x0,75 (_buyucu_shield_cost_mult).
	var skill2_shield_cost: float = (item_shield_max * SKILL2_SHIELD_COST_PERCENT_OF_MAX + SKILL2_SHIELD_COST_FLAT) * (1.0 - item_skill_shield_cost_reduction) \
			* _buyucu_shield_cost_mult(buyucu_variation)
	if not _has_enough_ability_shield(skill2_shield_cost):
		_spawn_floating_text("MANA YETERSİZ", Color(0.4, 0.7, 1.0))
		return
	_spend_ability_shield_cost(skill2_shield_cost)
	item_shield_ability_slow_timer = ABILITY_SLOW_DURATION
	var timing: Dictionary = _skill2_timing_for(BUYUCU_VARIATION_SKILL2_IDS[buyucu_variation])
	_buyucu_variation_cooldowns[buyucu_variation] = float(timing["cooldown"]) * (1.0 - get_cooldown_reduction())
	_play_cast_animation()
	_buyucu_cast_variation(buyucu_variation, "skill2")


## R YETENEĞİ (skill3) - _buyucu_try_activate_variation()'ın (E/TEMEL)
## BİREBİR yapısal kopyası, tek fark BUYUCU_SET_E_VARIATIONS yerine
## BUYUCU_SET_R_VARIATIONS okuması. Standart skill3_state == "ready" bekleme
## makinesini KULLANMAZ (Şovalye'nin totemleri/Shaman'ın skill3'ü gibi
## DEĞİL) - E'yle AYNI şekilde _buyucu_variation_cooldowns'daki KENDİ
## bağımsız bekleme sayacını doğrudan kontrol eder. player.gd'nin
## _activate_skill3() dispatch'i BUYUCU_VARIATION_SKILL2_IDS için bu
## fonksiyona yönlendiriyor (bkz. _physics_process skill3 input dalı) -
## _activate_skill3() Büyücü Kız'ın R'si için HİÇ ÇAĞRILMAZ.
func _buyucu_try_activate_variation_r() -> void:
	var variation: int = BUYUCU_SET_R_VARIATIONS[buyucu_variation_set]
	if _buyucu_variation_cooldowns[variation] > 0.0:
		return
	## bkz. _buyucu_try_activate_variation() üstündeki AYNI kalkan bedeli notu. 2026-09-25: "TÜM R LER ulti olmalı" - R
	## varyasyonları (Hortum/Meteor) artık diğer karakterlerin R'leri gibi ULTİ tarifesini öder (eskiden temel).
	## Evrimler: "Tutumlu Büyü" x0,75, "Meteor Sağanağı" Don Nova'yı bedelsiz yapar (_buyucu_shield_cost_mult -> 0).
	var skill3_shield_cost: float = (item_shield_max * SKILL_SHIELD_COST_PERCENT_OF_MAX + SKILL_SHIELD_COST_FLAT) * (1.0 - item_skill_shield_cost_reduction) \
			* _buyucu_shield_cost_mult(variation)
	if skill3_shield_cost > 0.0:
		if not _has_enough_ability_shield(skill3_shield_cost):
			_spawn_floating_text("MANA YETERSİZ", Color(0.4, 0.7, 1.0))
			return
		_spend_ability_shield_cost(skill3_shield_cost)
	item_shield_ability_slow_timer = ABILITY_SLOW_DURATION ## bedelsiz yeteneklerde de (Q'nun _activate_skill'deki notu)
	var timing: Dictionary = _skill2_timing_for(BUYUCU_VARIATION_SKILL2_IDS[variation])
	_buyucu_variation_cooldowns[variation] = float(timing["cooldown"]) * (1.0 - get_cooldown_reduction()) * get_pet_ult_cd_mult()
	_play_cast_animation()
	_buyucu_cast_variation(variation, "skill3")
	_pet_on_ult_used() ## evcil Minik Cadı büyüsü (madde 509)


## Sabit bir DÜNYA konumunda (oyuncunun güncel konumu değil - öldürülen
## yaratık oyuncudan uzakta olabilir) patlama görseli+sesi oluşturur ve
## multiplayer'da senkronize eder. "melee_hit" broadcast'i (bkz.
## network_manager.gd) global_position = pos atadığı için tam olarak bunun
## için uygun - Assasin Çocuk'un Gölge Hücumu'ndaki _spawn_assasin_dash_
## hit_fx ile AYNI desen. fx_korsan_explosion.tscn kendi patlama sesini
## zaten içeriyor, ayrıca sound_path taşımaya gerek yok.

## fx_scale (Büyücü "Arcane Patlama" evrimi): patlama yarıçapı / FxArcaneBlast.DRAWN_RADIUS - uzak kopyaya "hitscan_impact" fx_scale ile.
## Madde 563: görsel "Yıldız Tozu" (fx_arcane_blast.tscn; eski mühür fx_mage_passive_burst silindi), uzak kopya aynı sahne.
func _spawn_world_explosion_fx(pos: Vector2, fx_scale: float = 1.0) -> void:
	var fx: Node2D = FxArcaneBlastScene.instantiate() as Node2D
	fx.scale = Vector2.ONE * fx_scale
	get_tree().current_scene.add_child(fx)
	fx.global_position = pos
	if NetworkManager.is_multiplayer_active:
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "hitscan_impact", pos, {
			"scene_path": FxArcaneBlastScene.resource_path,
			"fx_scale": fx_scale,
		})


## Verilen dünya konumundan başlayarak menzil içindeki en yakın yaratığı
## (exclude listesindekiler hariç) döner - weapon.gd'nin Şimşek Asası zincir
## sıçramasındaki aday seçimiyle AYNI mantık.
func _find_closest_enemy_in_range(origin: Vector2, max_range: float, exclude: Array = []) -> Node2D:
	var closest: Node2D = null
	var min_d: float = max_range
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		if e in exclude:
			continue
		if not VisionFogScript.can_target(e):
			continue
		var d: float = origin.distance_to(e.global_position)
		if d <= min_d:
			min_d = d
			closest = e
	return closest


## Oyuncu merkezli, İSTENEN yarıçapta bir halka efekti - _spawn_ring()'in
## (her zaman 120px sabit) genelleştirilmiş hâli, AOE'nin gerçek boyutunu
## doğru yansıtması gereken yetenekler için (Don Nova/Hortum/Meteor kanalı).
## "skill_ring" broadcast'i uzak oyuncularda rp'nin KENDİ güncel konumuna
## göre çiziliyor (bkz. remote_player.gd _spawn_ring_vfx) - bu üç yetenek de
## zaten döken oyuncunun ÜZERİNDE/etrafında olduğu için doğru.
func _spawn_ring_sized(radius: float, color: Color) -> void:
	if not FxSkillRingScene:
		return
	var ring: Node2D = FxSkillRingScene.instantiate() as Node2D
	get_tree().current_scene.add_child(ring)
	ring.global_position = global_position
	if ring.has_method("setup"):
		ring.setup(radius, color)
	if NetworkManager.is_multiplayer_active:
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "skill_ring", global_position, {
			"radius": radius,
			"color": color,
		})


## Meteor telegraph halkaları İÇİN - oyuncudan uzak, rastgele bir dünya
## konumunda çizilir. Bilerek SADECE yerel (broadcast edilmiyor): "skill_ring"
## mekanizması uzak oyuncularda her zaman rp'nin kendi konumuna göre çizildiği
## için (bkz. yukarısı) merkez-dışı bir telegraph'ı doğru gösteremezdi -
## asıl önemli/paylaşılan kısım olan patlama görseli zaten _spawn_world_
## explosion_fx ile doğru dünya konumunda senkronize ediliyor.
## DÜZELTME (kullanıcı bildirimi: "büyücü kızın bazı skill efektleri
## görünmüyor"): bu uyarı halkası (Meteor'un "buraya düşecek" telegraph'ı)
## eskiden SADECE bu istemcide (adın "_local" olması bilerek/isteyerek
## değildi, unutulmuş bir eksiklikti) çiziliyordu, diğer oyunculara HİÇ
## yayınlanmıyordu - onlar telegraph'ı hiç görmeden aniden patlamayı
## görüyordu. Artık "hitscan_impact" ile (bkz. network_manager.gd, artık
## radius/color de taşıyor) diğer istemcilere de yayınlanıyor.
func _spawn_local_telegraph_ring(pos: Vector2, radius: float, color: Color) -> void:
	if not FxSkillRingScene:
		return
	var ring: Node2D = FxSkillRingScene.instantiate() as Node2D
	get_tree().current_scene.add_child(ring)
	ring.global_position = pos
	if ring.has_method("setup"):
		ring.setup(radius, color)
	if NetworkManager.is_multiplayer_active:
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "hitscan_impact", pos, {
			"scene_path": "res://scenes/fx_skill_ring.tscn",
			"radius": radius,
			"color": color,
		})


## Bir sesi hem yerel olarak hem de (varsa) multiplayer'da broadcast eder -
## "weapon_sound" mekanizması (bkz. network_manager.gd) zaten genel amaçlı,
## rp'ye eklenip çalınıyor.
func _play_networked_sound(path: String, pitch: float, volume_db: float = 0.0) -> void:
	var stream: AudioStream = load(path) as AudioStream
	if not stream:
		return
	var asp := AudioStreamPlayer2D.new()
	get_tree().current_scene.add_child(asp)
	asp.global_position = global_position
	asp.stream = stream
	asp.pitch_scale = pitch
	asp.volume_db = volume_db
	asp.max_distance = 1500.0
	asp.finished.connect(asp.queue_free)
	asp.play()
	if NetworkManager.is_multiplayer_active:
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "weapon_sound", global_position, {
			"sound_path": path,
			"pitch": pitch,
			"volume_db": volume_db,
		})


## Kullanıcı isteği (2026-09-25): "bazı karakterlerin bazı yeteneklerinin ses efekti yok skillerine uygun ses efekti
## hazırlar mısın" - HİÇ ses çalmayan yeteneklerin sesleri (tools/gen_skill_sounds.py -> assets/audio/skills/<anahtar>.wav).
## Anahtar -> çalma seviyesi (dB) TEK yerde; mevcut yetenek sesleriyle (matthew_haste vb., oynatma sonrası ~-20 dB RMS)
## dengelendi, sık tekrarlananlar (Arcane sekmesi 4x, bombardıman saniyede 1) daha kısık. _play_skill_sfx yerel çalar VE
## _play_networked_sound üzerinden diğer oyunculara da yayar (bkz. CLAUDE.md: kasterde duyulup uzak ekranda sessiz kalmasın).
const SKILL_SFX := {
	"talon_dash": -1.5, "talon_salvo": -1.0, "talon_mirror": -4.0,
	"oakley_vines": -3.0, "oakley_bond": -4.5,
	"buyucu_arcane_bounce": -13.0,
	"sovalye_taunt": -2.5, "sovalye_barrier": -4.5,
	"elara_evasion": -1.0,
	"korsan_bomb_place": -2.0, "korsan_bombardment_strike": -10.0,
	## Melek R (Kutsal Korku): kullanıcının "melek ulti" sesi (madde 533; eski melek_fear.wav dosyası duruyor, çalınmıyor).
	"melek_ulti": -1.5,
	"necro_skeleton": -2.0, "necro_golem": -5.0, "necro_skull": -3.5,
	"vampir_drain": -4.0, "vampir_bat_form": -3.0, "vampir_bats": -1.0,
	## Suriyeli Hadime (2026-09-25, tools/gen_skill_sounds.py --only hadime): lanet düşüşü saniyede 1 kez çaldığı için kısık.
	"hadime_q": -4.0, "hadime_q_spell": -4.0, "hadime_curse": -9.0, "hadime_blackhole": -3.0, "hadime_nightmare": -4.5, "hadime_ghost": -3.0,
	## Shaman Elemental Golem (2026-09-30, tools/gen_skill_sounds.py --only shaman): otomatik darbe saniyede ~1 kez - kısık.
	## 2026-11-09 (madde 533): otomatik darbe / Q / E inişi kullanıcının sesleri (tools/hazir_ses/gen_hazir_ses.py; seviye eski
	## shaman_golem_slam/quake/leap'in oyun içi gürlüğü - o dosyalar duruyor, çalınmıyor). E sesi artık havalanmada değil İNİŞTE.
	"shaman_golem_form": -3.0, "shaman_golem_oto": -12.4, "shaman_golem_q": -0.9, "shaman_golem_e": -0.5,
}


func _play_skill_sfx(key: String, pitch: float = 1.0) -> void:
	if not SKILL_SFX.has(key):
		return
	_play_networked_sound("res://assets/audio/skills/%s.wav" % key, pitch * randf_range(0.97, 1.03), float(SKILL_SFX[key]))


## Varyasyon 1: Arcane Lanet - en yakın yaratıktan başlayıp sırayla en fazla
## BUYUCU_ARCANE_BOUNCE_COUNT farklı yaratığa sekip her sekişte saldırı
## gücünün %30'u kadar hasar verir.
## Dönüş: lanet bir hedefe çıktı mı (hedefsizse Efsunlu Büyü harcanmaz - bkz. _buyucu_cast_variation).
func _skill_buyucu_arcane_curse() -> bool:
	var start: Node2D = _find_closest_enemy_in_range(global_position, BUYUCU_ARCANE_BOUNCE_RANGE)
	if not start:
		_spawn_floating_text("HEDEF YOK", Color(0.7, 0.5, 1.0))
		return false
	## (eski _spawn_burst renkli patlaması kalktı - 2026-10-16 madde 188: ilk sekme kalkış noktasında lanet mührü çizer)
	_run_buyucu_arcane_bounce(start, _buyucu_cast_power)
	return true


## await ile SIRAYLA sekiyor (aynı anda değil) - kullanıcının Assasin
## Çocuk'un Gölge Hücumu için verdiği "çok hızlı, hiçbir şey anlaşılmıyor"
## geri bildiriminden ders: her sekme net görülebilsin diye aralarında kısa
## bir gecikme var (bkz. BUYUCU_ARCANE_BOUNCE_DELAY). _skill_assasin_dash()
## ile AYNI "fire and forget" await deseni - çağıran taraf beklemiyor.
## power: Efsunlu Büyü (Q finali) boyut/hasar çarpanı - kafatası ve patlama büyür, hasar artar (efsunsuz 1.0).
## Madde 563: her sekmede önce göz kalkar, uçuş süresi (_buyucu_arcane_flight_time) bekleniyor, VARINCA hasar + patlama + ses
## (göz ve isabet aynı anda; uzak kopyalar gözü aynı hızla uçurur, patlama yayını da varışta gider). Uçuş sırasında ölen hedefte
## hasar yok, zincir son konumundan sürer.
func _run_buyucu_arcane_bounce(first_target: Node2D, power: float = 1.0) -> void:
	var dmg: float = damage_bonus * _buyucu_arcane_ratio() * power
	var bounce_count: int = _buyucu_arcane_bounce_count()
	var visited: Array = []
	var from_pos: Vector2 = global_position
	var current_target: Node2D = first_target
	for i in range(bounce_count):
		if not is_instance_valid(current_target) or current_target.get("is_dead") == true:
			break
		visited.append(current_target)
		var launch_to: Vector2 = current_target.global_position
		_spawn_arcane_bounce_fx(from_pos, current_target, power, i)
		await get_tree().create_timer(_buyucu_arcane_flight_time(from_pos, launch_to)).timeout
		if not is_instance_valid(self) or not is_inside_tree():
			return
		var alive: bool = is_instance_valid(current_target) and current_target.get("is_dead") != true
		var hit_pos: Vector2 = current_target.global_position if is_instance_valid(current_target) else launch_to
		if alive and current_target.has_method("take_damage"):
			## Kullanıcı isteği: "bütün yetenekler kritik vuruş yapabilir" -
			## her sekiş kendi başına ayrı bir kritik zarı atıyor.
			var is_crit: bool = _roll_ability_crit()
			var hit_dmg: float = _apply_ability_crit(dmg, is_crit)
			BalanceLogScript.tag(&"s:buyucu_sekme")
			current_target.take_damage(hit_dmg, is_crit)
			## Evrim "Arcane Patlama" (E1): isabet noktasında patlar, çevredekilere bu isabetin %75'i (hedefin kendisi hariç).
			if has_evo("buyucu_e1"):
				_buyucu_arcane_explode(hit_pos, hit_dmg * EVO_BUYUCU_ARCANE_BLAST_RATIO, is_crit, current_target, power)
		## Evrim "Savuran Büyü" (E4): kafatasının geldiği yönde geri itilir.
		if alive and has_evo("buyucu_e4") and is_instance_valid(current_target) and current_target.has_method("apply_skill_push"):
			current_target.apply_skill_push(hit_pos - from_pos, EVO_BUYUCU_ARCANE_PUSH)
		_play_skill_sfx("buyucu_arcane_bounce", 1.0 + 0.08 * float(mini(i, 4))) ## her sekme bir öncekinden biraz tiz
		from_pos = hit_pos
		if i < bounce_count - 1:
			await get_tree().create_timer(BUYUCU_ARCANE_BOUNCE_DELAY).timeout
			if not is_instance_valid(self) or not is_inside_tree():
				return
			## Bekleme sırasında hedef serbest kalmış olabilir (patlama/sekme öldürdü) - son bilinen noktadan aranır.
			if is_instance_valid(current_target):
				from_pos = current_target.global_position
			var next_target: Node2D = _find_closest_enemy_in_range(from_pos, BUYUCU_ARCANE_BOUNCE_RANGE, visited)
			if not next_target:
				break
			current_target = next_target


## Lanet gözünün from -> to uçuş süresi (fx_arcane_skull_bounce.gd ile aynı hız; hasar bu süre sonunda). Çok yakında bile bir an uçar.
static func _buyucu_arcane_flight_time(from: Vector2, to: Vector2) -> float:
	return clampf(from.distance_to(to) / FxArcaneSkullBounce.SPEED, 0.05, 0.6)


## DÜZELTME (kullanıcı bildirimi: "yeni efektler yaptırılmıştı ziva agent
## tarafından ama görünmüyor/eskisi görünüyor"): eskiden weapon.gd'nin genel
## şimşek zinciri efektini (fx_lightning_chain.tscn/"chain_lightning") ödünç
## alıyordu - "arcane temalı bir sıçrama" olarak makul ama Büyücü Kız'a özel
## üretilmiş mor piksel kafatası efekti (fx_arcane_skull_bounce.gd - hedeften
## hedefe uçan kafatası + iz + çarpma patlaması) zaten vardı, hiç
## kullanılmıyordu. Artık o kullanılıyor - "chain_lightning" broadcast'iyle
## AYNI iskelet üzerinden kendi vfx_type'ı ("arcane_skull_bounce", bkz.
## network_manager.gd) ile yayınlanıyor.
## fx_scale: Efsunlu Büyü (Q finali) kafatası %25 büyük - uzak kopya aynı ölçeği "fx_scale" ile alır.
## hop: kaçıncı sekme (lanet gözü her sekmede %12 büyür, ilk sekme kalkış mührü çizer) - uzak kopyaya "hop" ile gider (madde 188).
func _spawn_arcane_bounce_fx(from_pos: Vector2, to_node: Node2D, fx_scale: float = 1.0, hop: int = 0) -> void:
	if not is_instance_valid(to_node):
		return
	if FxArcaneSkullBounceScene:
		var fx: Node2D = FxArcaneSkullBounceScene.instantiate() as Node2D
		fx.scale = Vector2.ONE * fx_scale
		fx.set("hop", hop)
		fx.set("blast", has_evo("buyucu_e1")) ## E1 varken varışta küçük lanet_burst çizilmez - patlama Yıldız Tozu (madde 563)
		get_tree().current_scene.add_child(fx)
		if fx.has_method("setup"):
			fx.setup(from_pos, to_node)
	if NetworkManager.is_multiplayer_active and not NetworkManager.should_throttle("buyucu_chain_%d" % multiplayer.get_unique_id(), 0.05):
		var data: Dictionary = {"from_pos": from_pos}
		if fx_scale != 1.0:
			data["fx_scale"] = fx_scale
		if hop > 0:
			data["hop"] = hop
		if has_evo("buyucu_e1"):
			data["blast"] = true
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "arcane_skull_bounce", to_node.global_position, data)


## Varyasyon 2: Don Nova - etraftaki tüm yaratıklara saldırı gücünün %200'ü + 6 sn %80 yavaşlatma (2026-10-04'e kadar 6 sn
## donmaydı - bkz. BUYUCU_NOVA_SLOW_* üstündeki not). Evrimler: "Yükseliş" (R1) yaratıkları alanın dışına iter, "Ateş ve Buz" (RF)
## ilk 3 sn dondurur. İkisi birlikteyken donma itme bitince başlar (C++ dünyası donuk yaratığa itiş uygulamaz - enemy_world.cpp
## "donukken uygulanmaz"), bitişi yine etkinin 3. saniyesi.
## 2026-11-09 (madde 533, kullanıcı: "büyücü kızın dondurma skili bundan sonra odaklanma gerektiren bir yetenek, 1 saniye sabit
## durup odaklandıktan sonra (bu esnada yetenek kullanma animasyonunda olacak) sonra bu efekt sesinin bitişiyle senkronize olacak
## şekilde dondurma efekti daha yavaş ilerleyecek"): R'ye basınca BUYUCU_NOVA_FOCUS_TIME sn hareket kilitli odaklanma (cast klibi
## döngüde; kullanıcının sesi o anda başlar - _play_networked_sound ile herkeste), sonra buz dalgası BUYUCU_NOVA_WAVE_TIME sn'de
## alanın kenarına yayılır ve her yaratık dalganın CEPHESİ ona ulaşınca vurulur (hasar + yavaşlatma + evrimler; tek kritik zarı
## bütün dalgaya). Ses dosyası bu zamanlamaya göre kırpıldı (patlama odağın bitişinde, sesin sonu dalganın sonunda -
## tools/hazir_ses/gen_hazir_ses.py); süreleri değiştirirsen sesi de birlikte ayarla. Görsel fx_frost_nova_burst.gd (süre ve cephe
## eğrisi oradan - uzak oyuncuların kopyası aynı varsayılan süreyle kurulur). Bekleme/bedel basışta ödenir; odak sırasında ölen /
## yere düşen Büyücü'nün novası iptal olur.
const BUYUCU_NOVA_FOCUS_TIME := 0.5 ## 2026-11-09: 1,0 -> 0,5 sn (ses başı gen_hazir_ses.py'de buna göre kırpılı)
const BUYUCU_NOVA_WAVE_TIME: float = FxFrostNovaBurstScript.DEFAULT_DURATION
const BUYUCU_NOVA_SOUND := "res://assets/audio/skills/buyucu_don_nova.wav"
const BUYUCU_NOVA_SOUND_DB := -13.3 ## oyun içi ~-21 dB (eski buz_asasi_freeze -22)
var _buyucu_nova_focus_timer: float = 0.0 ## > 0: Don Nova odaklanması sürüyor (hareket kilidi)
var _buyucu_nova_power: float = 1.0 ## basıldığı andaki Efsunlu Büyü çarpanı (_buyucu_cast_power dökümden sonra sıfırlanır)
var _buyucu_nova_wave: Dictionary = {} ## yayılan dalga (boş = yok): o merkez, t geçen, r yarıçap, dmg, crit, push, freeze, hit


func _skill_buyucu_frost_nova() -> void:
	_buyucu_nova_power = _buyucu_cast_power
	_buyucu_nova_focus_timer = BUYUCU_NOVA_FOCUS_TIME
	## Perde HEP 1.0: sesin patlaması/sonu odak + dalga süresine oturtuldu.
	_play_networked_sound(BUYUCU_NOVA_SOUND, 1.0, BUYUCU_NOVA_SOUND_DB)


func is_buyucu_nova_focusing() -> bool:
	return _buyucu_nova_focus_timer > 0.0


## _process_buyucu'dan her kare: odak sayacı (cast klibi döngüde) -> dalga.
func _process_buyucu_nova(delta: float) -> void:
	if _buyucu_nova_focus_timer > 0.0:
		if is_dead or is_downed:
			_buyucu_nova_focus_timer = 0.0
		else:
			## Klip bitince yeniden (meteor kanalıyla aynı; _play_cast_animation efsun tetiklerini her döngüde yeniden çağırırdı - doğrudan klip).
			if is_instance_valid(anim) and not anim.is_playing():
				var clip: String = _cast_anim_name()
				if clip != "":
					_play_action_anim(clip)
			_buyucu_nova_focus_timer -= delta
			if _buyucu_nova_focus_timer <= 0.0:
				_buyucu_nova_focus_timer = 0.0
				_buyucu_nova_release()
	if not _buyucu_nova_wave.is_empty():
		_process_buyucu_nova_wave(delta)


## Odak bitti: dalga başlar (görsel + ağ kopyası + ton), isabetler _process_buyucu_nova_wave'de cephe ilerledikçe.
func _buyucu_nova_release() -> void:
	var power: float = _buyucu_nova_power
	var radius: float = BUYUCU_NOVA_RADIUS * power
	## Kullanıcı isteği: "bütün yetenekler kritik vuruş yapabilir" - Don Nova'nın tüm alan hasarı TEK bir kritik zarına bağlı
	## (dalganın vurduğu herkese aynı sonuç, Meteor'un tek patlamasıyla AYNI mantık).
	_buyucu_nova_wave = {
		"o": global_position,
		"t": 0.0,
		"r": radius,
		"dmg": damage_bonus * BUYUCU_NOVA_DAMAGE_RATIO * power,
		"crit": _roll_ability_crit(),
		"push": has_evo("buyucu_r1"),
		"freeze": has_evo("buyucu_rf"),
		"hit": {},
	}
	## DÜZELTME (kullanıcı bildirimi: "büyücü kızın don nova yeteneği sanırım görünmüyor"): fx_frost_nova_burst.gd (radial buz şoku
	## halkası + donuk rüzgar parçacıkları + animasyonlu buz patlaması). max_radius varsayılanı (320) BUYUCU_NOVA_RADIUS ile aynı.
	modulate = Color(0.55, 0.85, 1.0, 1.0)
	get_tree().create_timer(0.3).timeout.connect(func() -> void:
		if is_instance_valid(self):
			modulate = Color(1.0, 1.0, 1.0, 1.0)
	)
	if FxFrostNovaBurstScene:
		var nova_fx: Node2D = FxFrostNovaBurstScene.instantiate() as Node2D
		nova_fx.scale = Vector2.ONE * power ## Efsunlu Büyü: halka gerçek alanla birlikte büyür (max_radius 320 x ölçek)
		get_tree().current_scene.add_child(nova_fx)
		nova_fx.global_position = global_position
	if NetworkManager.is_multiplayer_active:
		var nova_data: Dictionary = {"scene_path": "res://scenes/fx_frost_nova_burst.tscn"}
		if power != 1.0:
			nova_data["fx_scale"] = power
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "hitscan_impact", global_position, nova_data)
	## İtici Don Nova: alanın kenarına kadar genişleyen şok dalgası (Şovalye "Sarsıcı Patlama" sayfası - zaten buz mavisi/beyaz).
	if bool(_buyucu_nova_wave["push"]):
		_evo_world_fx(FxEvoShockwaveScene, global_position, radius)
	var any_target: bool = false
	for e in Enemy.get_enemies_near(get_tree(), global_position, radius):
		if is_instance_valid(e) and e.get("is_dead") != true and global_position.distance_to(e.global_position) <= radius:
			any_target = true
			break
	if not any_target:
		_spawn_floating_text("HEDEF YOK", Color(0.6, 0.85, 1.0))


## Dalga cephesi (FxFrostNovaBurstScript.front_ratio - görselle aynı eğri) her karede büyür; cephenin içine ilk kez giren yaratık vurulur.
func _process_buyucu_nova_wave(delta: float) -> void:
	if is_dead or is_downed or not is_inside_tree():
		_buyucu_nova_wave = {}
		return
	var w: Dictionary = _buyucu_nova_wave
	w["t"] = float(w["t"]) + delta
	var prog: float = clampf(float(w["t"]) / BUYUCU_NOVA_WAVE_TIME, 0.0, 1.0)
	var front: float = float(w["r"]) * FxFrostNovaBurstScript.front_ratio(prog)
	var origin: Vector2 = w["o"]
	var hit: Dictionary = w["hit"]
	for e in Enemy.get_enemies_near(get_tree(), origin, front):
		if not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		var id: int = e.get_instance_id()
		if hit.has(id):
			continue
		var d: float = origin.distance_to(e.global_position)
		if d > front:
			continue
		hit[id] = true
		_buyucu_nova_hit(e, d, w)
	if prog >= 1.0:
		_buyucu_nova_wave = {}


func _buyucu_nova_hit(e: Node, d: float, w: Dictionary) -> void:
	var is_crit: bool = bool(w["crit"])
	var radius: float = float(w["r"])
	var origin: Vector2 = w["o"]
	if e.has_method("take_damage"):
		BalanceLogScript.tag(&"s:buyucu_buz_nova")
		e.take_damage(_apply_ability_crit(float(w["dmg"]), is_crit), is_crit, 0.0, true)
	if not is_instance_valid(e) or e.get("is_dead") == true:
		return
	if e.has_method("apply_frost_slow"):
		BalanceLogScript.on_cc("s:buyucu_buz_nova", "slow", e, BUYUCU_NOVA_SLOW_DURATION)
		e.apply_frost_slow(BUYUCU_NOVA_SLOW_PERCENT, BUYUCU_NOVA_SLOW_DURATION)
	var push_time: float = 0.0
	if bool(w["push"]) and e.has_method("apply_skill_push"):
		## Alanın kenarının biraz dışına: merkezdeki en uzağa, kenardaki az (en az EVO_BUYUCU_NOVA_PUSH_MIN).
		var dist: float = maxf(EVO_BUYUCU_NOVA_PUSH_MIN, radius + EVO_BUYUCU_NOVA_PUSH_MARGIN - d)
		var dir: Vector2 = (e as Node2D).global_position - origin
		if dir.length() < 1.0:
			dir = Vector2.from_angle(randf() * TAU)
		e.apply_skill_push(dir, dist)
		## enemy.gd/C++ apply_skill_push: v0 = sqrt(2 x sönüm x mesafe) -> durma süresi v0 / sönüm.
		push_time = sqrt(2.0 * dist / Enemy.KNOCKBACK_DECAY)
	if bool(w["freeze"]):
		var delay: float = minf(push_time, EVO_BUYUCU_NOVA_FREEZE_MAX_DELAY)
		_buyucu_nova_freeze([e], delay, EVO_BUYUCU_NOVA_FREEZE_TIME - delay)


## "Ateş ve Buz" (R finali): Don Nova'nın vurduğu yaratıklar delay sn sonra (itilme bittiğinde) duration sn tam donar (bosslar
## bağışık - enemy.gd apply_freeze_full). Oyun duraklarsa (kart ekranı) zamanlayıcı da durur.
func _buyucu_nova_freeze(targets: Array, delay: float, duration: float) -> void:
	if delay > 0.0:
		await get_tree().create_timer(delay, false).timeout
		if not is_instance_valid(self) or not is_inside_tree():
			return
	for e in targets:
		if is_instance_valid(e) and e.get("is_dead") != true and e.has_method("apply_freeze_full"):
			BalanceLogScript.on_cc("s:buyucu_buz_nova", "freeze", e, duration)
			e.apply_freeze_full(maxf(0.1, duration))


## Varyasyon 3: Hortum - "etrafına 3 adet hortum gönderir, 15 saniye
## boyunca rasgele konumlarda yaratıklara doğru hareket ederek her temas
## ettiğinde (saniyede en fazla 1 kez) hasar verir." Gerçek hareket/hasar
## mantığı fx_buyucu_tornado.gd'de (bkz. o dosyanın kapsam notu).
## DÜZELTME (kullanıcı bildirimi: "bazı karakterler ve yetenekleri
## multiplayerda çalışmıyor ve görünmüyor"): hortumların GÖRSEL kopyası
## eskiden hiç diğer istemcilere yayınlanmıyordu (hasar zaten host-yetkili
## take_damage() ile senkronize oluyordu, ama efektin kendisi sadece döken
## oyuncunun ekranında vardı). Artık Necromancer'ın iskelet/golem'leriyle
## AYNI broadcast_pet_spawn/despawn/state deseni kullanılıyor (bkz.
## fx_buyucu_tornado.gd'deki AYNI düzeltme notu).

func _skill_buyucu_tornado() -> void:
	## Evrimler: "Güçlü Büyü" oran x1,3, "Büyü Fırtınası" 5 hortum, Efsunlu Büyü boyut/hasar x1,25 (temas yarıçapı da büyür).
	## Temas anı etkileri (Arcane Patlama hasar artışı, Savuran Büyü sersemletmesi): buyucu_tornado_touch.
	var power: float = _buyucu_cast_power
	var dmg: float = damage_bonus * _buyucu_tornado_ratio() * power
	for i in range(_buyucu_tornado_count()):
		if not FxBuyucuTornadoScene:
			continue
		var t := FxBuyucuTornadoScene.instantiate() as Node2D
		get_tree().current_scene.add_child(t)
		t.setup(self, global_position, BUYUCU_TORNADO_RADIUS, dmg, BUYUCU_TORNADO_HIT_INTERVAL, BUYUCU_TORNADO_DURATION, BUYUCU_TORNADO_TOUCH_RADIUS * power)
		t.set_size_mult(power)
		_buyucu_active_tornadoes.append(t)
		if NetworkManager.is_multiplayer_active:
			var instance_id: String = str(t.get_instance_id())
			t.network_instance_id = instance_id
			NetworkManager.broadcast_pet_spawn.rpc(multiplayer.get_unique_id(), "res://scenes/fx_buyucu_tornado.tscn", instance_id)
			## Hortum kendi ömrü bitince (bkz. fx_buyucu_tornado.gd _process
			## lifetime kontrolü) kendi kendine queue_free() çağırıyor - bu
			## dinleyici o anı yakalayıp kozmetik kopyayı da diğer
			## istemcilerde kaldırıyor (Necromancer pet'lerinde despawn
			## AYRI bir "died" sinyaliyle tetiklenir, ama bu efektin öyle bir
			## sinyali yok - tree_exiting en güvenilir/genel yakalama noktası).
			## 2026-10-16 (madde 188): ömür bitince hortum önce 0,8 sn çözülür (begin_out -> "ending") - despawn o anda gider ki uzak
			## kopya da AYNI anda çözülsün; tree_exiting yedek (ör. sahne kapanırken). İkisi de gelirse tek yayın.
			var send_despawn := func() -> void:
				if NetworkManager.is_multiplayer_active and is_instance_valid(t) and not t.has_meta("despawn_sent"):
					t.set_meta("despawn_sent", true)
					NetworkManager.broadcast_pet_despawn.rpc(multiplayer.get_unique_id(), instance_id)
			t.connect("ending", send_despawn)
			t.tree_exiting.connect(send_despawn)
	_spawn_ring_sized(BUYUCU_TORNADO_RADIUS, Color(0.7, 0.85, 0.95))
	_play_and_broadcast_skill_fx(FxBuyucuTornadoCastScene)
	_play_networked_sound("res://assets/audio/boomerang_spin.mp3", 0.85, -6.0)


## Varyasyon 4: Meteor Patlaması - "5 saniye boyunca hareketsiz kalıp
## odaklanır ve etrafında geniş bir alana rasgele meteorlar düşürür."
## Kanal boyunca is_buyucu_channeling ile hareket kilitlenir (bkz.
## _physics_process), gerçek meteor yağmuru _process_buyucu_meteor() +
## _spawn_buyucu_meteor_strike() tarafından yürütülür.
func _skill_buyucu_meteor() -> void:
	_buyucu_meteor_channel_active = true
	is_buyucu_channeling = true
	_buyucu_meteor_channel_timer = BUYUCU_METEOR_CHANNEL_TIME
	_buyucu_meteor_origin = global_position
	_buyucu_meteor_spawn_timer = 0.0
	## Efsunlu Büyü (Q finali) bu kanalın TÜM meteorlarını büyütür (patlama alanı, görsel, hasar, krater).
	_buyucu_meteor_power = _buyucu_cast_power
	## 2026-10-17 (madde 188, kullanıcı: "yeni hazırladığın meteorlar iyiydi onlar kalsın"): ayak altında rün çemberi + kanal ilerleme yayı +
	## şapkadan korlar (uzak kopyaya aynı sahne). Eski turuncu modulate kanal göstergesi kalktı; "Yükseliş" (R1) havalanması ESKİ hâlinde.
	_play_and_broadcast_skill_fx(FxBuyucuMeteorChannelScene, {"duration": BUYUCU_METEOR_CHANNEL_TIME})
	_spawn_ring_sized(BUYUCU_METEOR_RADIUS, Color(1.0, 0.5, 0.2))
	_play_networked_sound("res://assets/audio/buyucu_ulti.wav", 1.0, -4.0)
	## Evrim "Yükseliş" (R1): kanal boyunca havada (is_buyucu_airborne) - yükselme görseli buyucu_levitate.gd.
	if has_evo("buyucu_r1"):
		BuyucuLevitateScript.ensure(self, anim, shadow)


func _process_buyucu_meteor(delta: float) -> void:
	if not _buyucu_meteor_channel_active:
		return
	## Kanal boyunca odaklanma (shrug/spellcast - bkz. _play_cast_animation)
	## animasyonunu sürekli döngüde tutar - _update_animation() zaten yetenek
	## klibini (CharAnim.ACTION_PREFIXES) anim.is_playing() true iken EZMİYOR
	## (bkz. o fonksiyonun en başı), bu yüzden sadece bittiğinde yeniden
	## başlatmak yeterli.
	if is_instance_valid(anim) and not anim.is_playing():
		_play_cast_animation()
	_buyucu_meteor_channel_timer -= delta
	_buyucu_meteor_spawn_timer -= delta
	if _buyucu_meteor_spawn_timer <= 0.0:
		## Evrim "Meteor Sağanağı" (R2): sıklık %30 artar = aralık / 1,3.
		_buyucu_meteor_spawn_timer = BUYUCU_METEOR_INTERVAL / (EVO_BUYUCU_METEOR_RATE_MULT if has_evo("buyucu_r2") else 1.0)
		_spawn_buyucu_meteor_strike()
	if _buyucu_meteor_channel_timer <= 0.0:
		_buyucu_meteor_channel_active = false
		is_buyucu_channeling = false
		modulate = Color(1.0, 1.0, 1.0, 1.0)


## Tek bir meteor: rastgele bir konumda kısa bir uyarı halkası belirir,
## BUYUCU_METEOR_TELEGRAPH_TIME kadar sonra o noktaya hasar verip patlar -
## "gökten meteor düşme" hissi için okunabilir bir gecikme (Assasin Çocuk'un
## Gölge Hücumu düzeltmelerinden aynı ders: ani/anlaşılmaz yerine telegraph'lı).
func _spawn_buyucu_meteor_strike() -> void:
	var power: float = _buyucu_meteor_power
	var impact_radius: float = BUYUCU_METEOR_IMPACT_RADIUS * power
	var origin: Vector2 = global_position if BUYUCU_METEOR_CAN_MOVE else _buyucu_meteor_origin
	var strike_pos: Vector2 = Vector2.INF
	if randf() < BUYUCU_METEOR_AIM_CHANCE:
		var pool: Array = []
		for e in EnemyQueryScript.candidates(get_tree(), origin, BUYUCU_METEOR_RADIUS):
			if is_instance_valid(e) and e.get("is_dead") != true and VisionFogScript.can_target(e) 					and origin.distance_to((e as Node2D).global_position) <= BUYUCU_METEOR_RADIUS:
				pool.append(e)
		if not pool.is_empty():
			strike_pos = (pool[randi() % pool.size()] as Node2D).global_position + Vector2(randf_range(-18.0, 18.0), randf_range(-18.0, 18.0))
	if strike_pos == Vector2.INF:
		var angle: float = randf() * TAU
		strike_pos = origin + Vector2(cos(angle), sin(angle)) * randf_range(0.0, BUYUCU_METEOR_RADIUS)
	## (eski fx_skill_ring telgraf halkası kalktı - fx_meteor_strike düşüş boyunca kendi uyarı gölgesini/halkasını çizer, madde 188)
	## DÜZELTME (kullanıcı bildirimi: "yeni efektler yaptırılmıştı ziva agent
	## tarafından" ama görünmüyorlardı): gökten düşen taş + toz izi + patlama
	## (fx_meteor_strike.gd) BUYUCU_METEOR_TELEGRAPH_TIME'a çok yakın (0.45sn)
	## kendi düşüş süresinde oynuyor - halka ile AYNI anda başlatılıp "işte
	## buraya düşüyor" hissi tamamlanıyor, gerçek hasar aşağıdaki bekleme
	## sonunda (düşüş bitişiyle eşzamanlı) uygulanıyor. Eskiden bu görsel hiç
	## yoktu, sadece hasar anında Korsan'ın bomba patlaması (FxKorsanExplosionScene)
	## kullanılıyordu - tamamen alakasız bir efekt "eski efekt" olarak kalmıştı.
	if FxMeteorStrikeScene:
		var meteor_fx: Node2D = FxMeteorStrikeScene.instantiate() as Node2D
		meteor_fx.scale = Vector2.ONE * power
		get_tree().current_scene.add_child(meteor_fx)
		if meteor_fx.has_method("setup"):
			meteor_fx.setup(strike_pos)
	if NetworkManager.is_multiplayer_active:
		var strike_data: Dictionary = {"scene_path": "res://scenes/fx_meteor_strike.tscn", "setup_pos": true}
		if power != 1.0:
			strike_data["fx_scale"] = power
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "hitscan_impact", strike_pos, strike_data)
	await get_tree().create_timer(BUYUCU_METEOR_TELEGRAPH_TIME).timeout
	if not is_instance_valid(self) or not is_inside_tree():
		return
	var dmg: float = damage_bonus * BUYUCU_METEOR_HIT_RATIO * power
	## Kullanıcı isteği: "bütün yetenekler kritik vuruş yapabilir".
	var is_crit: bool = _roll_ability_crit()
	for e in Enemy.get_enemies_near(get_tree(), strike_pos, impact_radius):
		if not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		if strike_pos.distance_to(e.global_position) > impact_radius:
			continue
		if e.has_method("take_damage"):
			BalanceLogScript.tag(&"s:buyucu_meteor")
			e.take_damage(_apply_ability_crit(dmg, is_crit), is_crit, 0.0, true)
	## Evrim "Ateş ve Buz" (R finali): düştüğü yerde yanan krater (evo_area.gd "buyucu_crater" - üstüne basan yaratık 3 sn,
	## saniyede saldırı gücünün %30'u yanar; diğer oyuncular aynı krateri görür).
	if has_evo("buyucu_rf"):
		EvoAreaScript.spawn(get_tree(), "buyucu_crater", strike_pos, {
			"radius": impact_radius * EVO_BUYUCU_CRATER_RADIUS_RATIO,
			"duration": EVO_BUYUCU_CRATER_TIME,
			"dps": damage_bonus * EVO_BUYUCU_CRATER_DPS_RATIO,
			"burn_time": EVO_BUYUCU_CRATER_BURN_TIME,
			"peer": multiplayer.get_unique_id() if NetworkManager.is_multiplayer_active else 0,
		}, true)


func _skill_shield() -> void:
	is_shielded = true
	## Baloncuğun görünmesi artık _update_shield_bubble() tarafından tetiklenir
	## (bir sonraki fizik karesinde is_shielded true olduğunu görüp appear() çağırır).
	_spawn_burst(Color(0.3, 0.6, 1.0))
	
	if FxShieldActiveScene:
		var fx := FxShieldActiveScene.instantiate() as Node2D
		add_child(fx)
		_broadcast_skill_scene("res://scenes/fx_shield_active.tscn")


## Şovalye (Paladin) ULTİ - Koruma Baloncuğu: is_shielded'ın aksine tam
## bağışıklık VERMEZ - bunun yerine kalkanın (item_shield_hp) aldığı hasarı
## %92 azaltır (bkz. take_damage, PALADIN_ULTI_SHIELD_COST_MULT), etrafında
## yaratık/menzilli saldırı giremeyen 280px'lik bir alan açar (bkz. enemy.gd,
## enemy_projectile.gd - paladin_zone_active/paladin_zone_radius'u okuyorlar),
## menzili %30 arttırır ama kendisi tamamen hareketsiz kalır. Sabit bir süresi
## yok - kalkanı bitene kadar sürer (bkz. _process_paladin_ulti).
var _paladin_shield_broke: bool = false

func _skill_paladin_ulti() -> void:
	_toggle_mark_opened("skill3") ## R'ye tekrar basınca erken iptal - spam koruması (bkz. TOGGLE_CLOSE_GUARD_MSEC)
	_paladin_shield_broke = false
	paladin_zone_active = true
	paladin_zone_radius = PALADIN_ULTI_ZONE_RADIUS
	## Evrim "Yürüyen Kale" (R finali): hareketsiz kalmaz, hareket hızının %30'uyla kalkanla birlikte yürür (alan merkezi
	## zaten karakter - enemy.gd/enemy_projectile.gd her karede oyuncunun konumuna bakar, uzak kukla da konumla taşınır).
	_paladin_movement_locked = not has_evo("sovalye_rf")
	velocity = Vector2.ZERO
	for w in owned_weapon_nodes:
		if not is_instance_valid(w):
			continue
		if w.has_method("set_temp_range_mult"):
			w.set_temp_range_mult(PALADIN_ULTI_RANGE_MULT)
	if _paladin_barrier_instance == null or not is_instance_valid(_paladin_barrier_instance):
		_paladin_barrier_instance = Node2D.new()
		_paladin_barrier_instance.set_script(load("res://scripts/fx_paladin_barrier.gd"))
		## z_index kendi _ready()'sinde absolute olarak ayarlanıyor (bkz.
		## fx_paladin_barrier.gd) - zeminin üstünde kalıcı görünür olsun diye.
		add_child(_paladin_barrier_instance)
	_paladin_barrier_instance.radius = PALADIN_ULTI_ZONE_RADIUS
	_paladin_barrier_instance.active = true
	_spawn_burst(Color(0.35, 0.75, 1.0))
	
	if FxPaladinCastScene:
		var fx := FxPaladinCastScene.instantiate() as Node2D
		add_child(fx)
		_broadcast_skill_scene("res://scenes/fx_paladin_cast.tscn")


## _end_skill_effects() her beceri bitiminde (süre dolunca VEYA burada
## olduğu gibi kalkan tükenince erken) çağrılır - paladin'e özel temizlik
## buraya ayrıldı ki genel fonksiyon şişmesin (bkz. matthew_dome_active'in
## aynı deseni kullanması).
func _end_paladin_ulti() -> void:
	paladin_zone_active = false
	paladin_zone_radius = 0.0
	_paladin_movement_locked = false
	for w in owned_weapon_nodes:
		if not is_instance_valid(w):
			continue
		if w.has_method("set_temp_range_mult"):
			w.set_temp_range_mult(1.0)
	if _paladin_barrier_instance and is_instance_valid(_paladin_barrier_instance):
		_paladin_barrier_instance.active = false
	_paladin_barrier_instance = null


## Kullanıcı isteği: Şovalye Adam'ın yeni 3. yeteneği (Koruma Bariyeri, id
## 29) - yakındaki dostların (bkz. "player_ally" grubu - totem_shield.gd
## _tick() ile AYNI tarama, SADECE gerçek uzak müttefikler, kendisi hiçbir
## zaman bu grupta olmadığı için ayrıca hariç tutmaya gerek yok) etrafında
## 15sn boyunca dönen bir bariyer oluşturur, aldıkları hasarın %30'unu
## Şovalye'ye yansıtır. Menzil dışına çıkan dostun bariyeri kendi
## client'ında _process_damage_redirect_range_check ile ayrıca kapanır.
const PALADIN_BARRIER_CAST_RADIUS := 280.0
const PALADIN_BARRIER_REDIRECT_PERCENT := 0.30
const PALADIN_BARRIER_DAMAGE_REDUCTION := 0.30 ## E aktifken Şovalye'nin aldığı tüm hasar (emdikleri dahil) %30 az
const PALADIN_BARRIER_DURATION := 15.0

var _barrier_buffed_allies: Array = []
var _barrier_end_msec: int = 0
var _barrier_roster_timer: float = 0.0
const PALADIN_BARRIER_ROSTER_INTERVAL := 0.25

## E açıkken dostları SÜREKLİ tarar (kullanıcı 2026-10-15: uzaklaşan dostun koruması düşer ama yakınlaşınca geri gelmeli, E
## aktifleştikten sonra yaklaşan dostlar da faydalanmalı): menzile (CAST_RADIUS) girene buff'ı kalan süreyle verir, buflu dost
## BREAK_RANGE'i aşınca kaldırır; tekrar yaklaşınca yeniden verir.
func _process_paladin_barrier_roster(delta: float) -> void:
	if not paladin_guard_active:
		return
	_barrier_roster_timer -= delta
	if _barrier_roster_timer > 0.0:
		return
	_barrier_roster_timer = PALADIN_BARRIER_ROSTER_INTERVAL
	var remaining: float = float(_barrier_end_msec - Time.get_ticks_msec()) / 1000.0
	if remaining <= 0.2:
		return
	var redirect: float = EVO_SOVALYE_E_REDIRECT if has_evo("sovalye_e2") else PALADIN_BARRIER_REDIRECT_PERCENT
	for ally in get_tree().get_nodes_in_group("player_ally"):
		if not is_instance_valid(ally):
			continue
		var buffed: bool = _barrier_buffed_allies.has(ally)
		var dist: float = global_position.distance_to(ally.global_position)
		if buffed:
			if dist > PALADIN_BARRIER_BREAK_RANGE or ally.get("is_dead") == true:
				_apply_damage_redirect_to_ally(ally, 0.0, 0.0)
				_barrier_buffed_allies.erase(ally)
		elif dist <= PALADIN_BARRIER_CAST_RADIUS and ally.get("is_dead") != true:
			_apply_damage_redirect_to_ally(ally, redirect, remaining)
			_barrier_buffed_allies.append(ally)
	## Kaybolan (çıkan/boşalan) dost kuklaları listeden düşsün.
	for i in range(_barrier_buffed_allies.size() - 1, -1, -1):
		if not is_instance_valid(_barrier_buffed_allies[i]):
			_barrier_buffed_allies.remove_at(i)


func _skill_paladin_barrier() -> void:
	_barrier_buffed_allies.clear()
	_barrier_roster_timer = PALADIN_BARRIER_ROSTER_INTERVAL
	## Evrim "Büyük Fedakarlık": dostların hasarını emme oranı %30 -> %50. Bariyer süresi E'nin aktif süresiyle aynı kaynaktan.
	var redirect: float = EVO_SOVALYE_E_REDIRECT if has_evo("sovalye_e2") else PALADIN_BARRIER_REDIRECT_PERCENT
	var barrier_duration: float = float(_skill2_timing_for(29).get("duration", PALADIN_BARRIER_DURATION))
	_barrier_end_msec = Time.get_ticks_msec() + int(barrier_duration * 1000.0)
	for ally in get_tree().get_nodes_in_group("player_ally"):
		if not is_instance_valid(ally) or ally.get("is_dead") == true:
			continue
		if global_position.distance_to(ally.global_position) > PALADIN_BARRIER_CAST_RADIUS:
			continue
		_apply_damage_redirect_to_ally(ally, redirect, barrier_duration)
		_barrier_buffed_allies.append(ally)
	## Evrim "Öfkeli Siper": aktifken +%20 saldırı gücü (silah + yetenek hasarı). Eklenen miktar tutulur, bitişte aynısı geri alınır.
	_sovalye_e_ap_revert()
	if has_evo("sovalye_e3"):
		_sovalye_e_ap_bonus = damage_bonus * EVO_SOVALYE_E_DAMAGE_BONUS
		damage_bonus += _sovalye_e_ap_bonus
		_apply_weapon_bonuses()
	## Evrim "Koruyucu Adım": aktifken +%20 hareket hızı (bitişte _end_paladin_barrier sıfırlar).
	if has_evo("sovalye_e4"):
		skill2_speed_multiplier = EVO_SOVALYE_E_MOVE_MULT
	## Evrim "İntikam Patlaması" (E finali): aktifken alınan TÜM hasar birikir (take_damage), bitişte patlar.
	_sovalye_retribution_active = has_evo("sovalye_ef")
	_sovalye_retribution_accum = 0.0
	## Kullanıcı isteği 2026-09-25: "bu efekt açıkken şovalye adamda da hasarı üstüne çekiyormuş gibi görünecek bir
	## efekt" - eski sarı patlama/halka yerine E boyunca kalan mor-mavi emilim efekti (bkz. fx_sovalye_guard.gd).
	paladin_guard_active = true
	_refresh_paladin_guard_visual()
	_play_skill_sfx("sovalye_barrier")


var _sovalye_e_ap_bonus: float = 0.0


func _sovalye_e_ap_revert() -> void:
	if _sovalye_e_ap_bonus != 0.0:
		damage_bonus -= _sovalye_e_ap_bonus
		_sovalye_e_ap_bonus = 0.0
		_apply_weapon_bonuses()


func _end_paladin_barrier() -> void:
	for ally in _barrier_buffed_allies:
		if is_instance_valid(ally):
			_apply_damage_redirect_to_ally(ally, 0.0, 0.0)
	_barrier_buffed_allies.clear()
	paladin_guard_active = false
	_sovalye_e_ap_revert()
	_refresh_paladin_guard_visual()
	if has_evo("sovalye_e4"):
		skill2_speed_multiplier = 1.0
	if _sovalye_retribution_active:
		_sovalye_retribution_active = false
		_sovalye_retribution_explode()


## E (Koruma Bariyeri) açık mı - main.gd extra "paladin_guard" bayrağının kaynağı; diğer oyuncular AYNI sahneyi
## (fx_sovalye_guard.tscn) remote_player.gd _refresh_paladin_guard_visual ile kurar.
var paladin_guard_active: bool = false
var _paladin_guard_fx: Node = null

func _refresh_paladin_guard_visual() -> void:
	if paladin_guard_active and not is_dead:
		if _paladin_guard_fx == null or not is_instance_valid(_paladin_guard_fx):
			_paladin_guard_fx = FxSovalyeGuardScene.instantiate()
			add_child(_paladin_guard_fx)
	elif _paladin_guard_fx != null and is_instance_valid(_paladin_guard_fx):
		_paladin_guard_fx.queue_free()
		_paladin_guard_fx = null


## bkz. sınıf üstü damage_redirect_* notu (player.gd üst kısmı) -
## _apply_shield_heal_to_ally ile AYNI "hedefin peer_id'sine RPC" deseni,
## sadece bir sayı yerine bir YÜZDE+SÜRE+kaynak peer id taşıyor. percent<=0
## göndermek buff'ı KALDIRIR (bkz. _end_paladin_barrier/_process_damage_
## redirect_range_check).
func _apply_damage_redirect_to_ally(ally: Node2D, percent: float, duration: float) -> void:
	if not is_instance_valid(ally) or not ("peer_id" in ally):
		return
	var target_peer_id: int = int(ally.peer_id)
	if target_peer_id <= 0 or not NetworkManager.is_multiplayer_active:
		return
	var my_peer_id: int = multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0
	NetworkManager.note_redirect_bond(target_peer_id, percent, duration) ## yalnız bağlı dost hasar aktarabilir (hile koruması, madde 613)
	NetworkManager.sync_damage_redirect_buff.rpc(target_peer_id, my_peer_id, percent, duration)


## enemy.gd'nin "kalkana saldırma" bloğu her isabette bunu çağırır - kalkanın
## gerçekten hasar aldığını göstermek için baloncukta kısa bir parlama tetikler.
## #57 DÜZELTME (kullanıcı bildirimi: "şovalye adamın kalkan baloncuğunun
## çatlama parçalama efektleri v.s diğer oyunculara gösterilmiyor, şovalye
## adam nasıl görüyorsa öyle olmalı"): network_manager.gd broadcast_player_
## vfx()'in "paladin_barrier_flash" dalı ZATEN vardı (bkz. orada ve fx_
## paladin_barrier.gd flash_from_angle() üstündeki eski yorum, "artık
## düzeltildi" diyordu) - ama GÖNDEREN taraf (bu fonksiyon) hiçbir zaman
## broadcast_player_vfx.rpc() ÇAĞIRMIYORDU, alıcı taraf hazırdı fakat hiç
## tetiklenmiyordu. Artık açı TEK bir yerde hesaplanıp hem yerel flash_from_
## angle()'a hem uzak oyunculara AYNI şekilde gönderiliyor - "oyuncu ne
## görüyorsa diğerleri de görmeli" isteğinin karşılığı (fx_paladin_barrier.gd
## eski flash(attacker)'daki nearest-enemy fallback mantığı burada korundu).
func flash_paladin_barrier(attacker: Node2D = null) -> void:
	if not (_paladin_barrier_instance and is_instance_valid(_paladin_barrier_instance)):
		return
	var angle: float = 0.0
	if attacker and is_instance_valid(attacker):
		angle = (attacker.global_position - global_position).angle()
	else:
		var closest_enemy: Node2D = null
		var min_dist: float = 99999.0
		for e in get_tree().get_nodes_in_group("enemies"):
			if is_instance_valid(e) and e.get("is_dead") != true:
				var d: float = global_position.distance_to(e.global_position)
				if d < min_dist:
					min_dist = d
					closest_enemy = e
		if closest_enemy:
			angle = (closest_enemy.global_position - global_position).angle()
		else:
			angle = randf_range(0.0, TAU)
	if _paladin_barrier_instance.has_method("flash_from_angle"):
		_paladin_barrier_instance.flash_from_angle(angle)
	if NetworkManager.is_multiplayer_active:
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "paladin_barrier_flash", global_position, {
			"angle": angle
		})


## Şovalye ultisi aktifken dış koruma alanına (baloncuk) isabet eden HER
## vuruş buraya gelir - bilerek normal take_damage()'dan AYRI: o akış
## shield_protection stat'ına bağlı çalışıyor (hiç kalkan item'ı/bonusu
## yoksa effective_protection sıfır oluyor ve hasar dümdüz cana gidiyordu -
## bkz. kullanıcı bildirimi "kalkana hasar veremiyorlar direk candan
## gidiyor"). Burada oran sabit ve stat'tan bağımsız: dış kalkana X hasar
## gelirse gerçek kalkana (item_shield_hp) SADECE %10'u işler
## (PALADIN_ULTI_SHIELD_COST_MULT), cana hiç dokunmaz - "biri dış kalkana
## 100 vurursa normal kalkana 10 yansıyacak" isteğinin karşılığı.
func take_paladin_barrier_damage(amount: float, attacker: Node2D = null) -> void:
	if is_dead or not paladin_zone_active:
		return
	## Sahip level/pazar/sandık menüsündeyken (ruh hâli, player düğümü DISABLED: _process_paladin_ulti çalışmaz, kalkan yenilenmez) kubbe
	## yine de hasar alır ve kalkan tükenince KIRILIR (2026-12-02: eskiden hasarsızdı -> Şovalye menüde bekleyerek kubbeyi sonsuza kadar tutardı).
	## Yalnız kalkana işler; pasif/yansıtma/ses kancaları atlanır (sahip donuk).
	if in_limbo:
		## Kubbenin içinde menüde OLMAYAN (canlı) kimse yoksa koruyacak kimse de yok: kubbe duvar olarak durur ama hasar almaz
		## (kullanıcı 2026-12-02: içerdekiler de level ekranındaysa kalkana agro/hasar gelmesin). İçeride bir dost oynuyorsa normal hasar.
		if not _paladin_dome_has_active_occupant():
			return
		amount *= Enemy.damage_mult_of(attacker)
		item_shield_hp = max(0.0, item_shield_hp - amount * PALADIN_ULTI_SHIELD_COST_MULT)
		item_shield_changed.emit(item_shield_hp, item_shield_max)
		if item_shield_hp <= 0.0:
			_cancel_paladin_ulti_early() ## kırılma patlaması + bekleme süresi (normal kırılmayla aynı yol)
		return
	amount *= Enemy.damage_mult_of(attacker)
	## Evrim "Yansıtan Kubbe": kalkana vuran yaratık Şovalye'nin AZAMİ kalkanının %10'u kadar hasar alır (2026-10-10; eskiden vurduğu hasarın %50'si).
	## İstemcide take_damage host'a gider.
	if has_evo("sovalye_r2") and attacker != null and is_instance_valid(attacker) and attacker.get("is_dead") != true \
			and attacker.has_method("take_damage") and attacker.is_in_group("enemies"):
		BalanceLogScript.tag(&"s:sovalye_yansitma")
		attacker.take_damage(item_shield_max * EVO_SOVALYE_R_REFLECT, false, 0.0, false)
		_evo_world_fx(FxEvoReflectSparkScene, attacker.global_position, 0.0, (attacker.global_position - global_position).angle(), "sovalye_reflect", 0.12)
	_shield_combat_timer = SAVAS_COMBAT_WINDOW
	## Baloncuğa vuran her yaratık bir "hasar alma" anıdır (take_damage'deki aynı kancalar): istatistik/balans kaydı, Ruhani "Tank"
	## (yansıtma + eksik kalkan yenilenmesi), Kırılmaz İrade. Kullanıcı bildirimi 2026-10-13: ulti açıkken kalkan hasar alınca bunlar işlemiyordu.
	match_damage_taken += amount
	BalanceLogScript.on_taken(amount, attacker)
	_spirit_tank_on_hit(amount, attacker)
	_item_on_hit_taken()
	var shield_damage: float = amount * PALADIN_ULTI_SHIELD_COST_MULT
	BalanceLogScript.on_prevented("s:sovalye_kubbe", amount - shield_damage) ## Shift ipucu "BU OYUNDA"
	item_shield_hp = max(0.0, item_shield_hp - shield_damage)
	if item_shield_hp <= 0.0:
		_paladin_shield_broke = true
	item_shield_regen_delay = _shield_hit_regen_delay()
	item_shield_changed.emit(item_shield_hp, item_shield_max)
	## Küçük darbeler tek başına 1'in altında kalıp "0" olarak görünmesin diye
	## biriktirilip SADECE 1'e ulaşınca gösteriliyor (bkz. sınıf üstü yorum).
	_paladin_barrier_dmg_display_accum += shield_damage
	if _paladin_barrier_dmg_display_accum >= 1.0:
		var shown: int = int(_paladin_barrier_dmg_display_accum)
		_spawn_floating_text("%d" % shown, Color(1.0, 1.0, 1.0))
		_paladin_barrier_dmg_display_accum -= shown
	_play_paladin_barrier_hit_sound()
	flash_paladin_barrier(attacker)


## Kubbenin (elips) içinde, menüde (ruh hâli) olmayan, canlı ve yaralı-yatmayan başka bir oyuncu var mı? (yerel + uzak kuklalar; sahip hariç)
func _paladin_dome_has_active_occupant() -> bool:
	var tree := get_tree()
	if tree == null:
		return false
	for n in tree.get_nodes_in_group("player") + tree.get_nodes_in_group("remote_players"):
		if n == self or not (n is Node2D) or not is_instance_valid(n):
			continue
		if n.get("is_dead") == true or n.get("is_downed") == true or n.get("in_limbo") == true:
			continue
		if PaladinDome.contains(global_position, paladin_zone_radius, (n as Node2D).global_position):
			return true
	return false


## Şovalye R bariyerine her vuruşta 5 boğuk/derin sesten (kullanıcı dosyası "şovalye adam ulti hasar alma", 8 sn'lik
## kaynaklar ilk 1,4 sn'ye kırpıldı + alçak geçiren filtre + bas) RASTGELE biri çalar (2026-11-14). Eskiden normal kalkan sesi çalıyordu.
const PALADIN_BARRIER_HIT_SOUNDS: Array[AudioStream] = [
	preload("res://assets/audio/sovalye_bariyer_hasar_1.wav"),
	preload("res://assets/audio/sovalye_bariyer_hasar_2.wav"),
	preload("res://assets/audio/sovalye_bariyer_hasar_3.wav"),
	preload("res://assets/audio/sovalye_bariyer_hasar_4.wav"),
	preload("res://assets/audio/sovalye_bariyer_hasar_5.wav"),
]
var _paladin_barrier_hit_player: AudioStreamPlayer2D = null
var _paladin_barrier_hit_last: int = -1


func _play_paladin_barrier_hit_sound() -> void:
	if _paladin_barrier_hit_player == null:
		_paladin_barrier_hit_player = AudioStreamPlayer2D.new()
		_paladin_barrier_hit_player.volume_db = -9.0
		_paladin_barrier_hit_player.max_distance = 1500.0
		add_child(_paladin_barrier_hit_player)
	## Üst üste aynı ses gelmesin (5 seçenek, art arda tekrar "rastgele" hissini bozar).
	var idx: int = randi() % PALADIN_BARRIER_HIT_SOUNDS.size()
	if idx == _paladin_barrier_hit_last:
		idx = (idx + 1 + randi() % (PALADIN_BARRIER_HIT_SOUNDS.size() - 1)) % PALADIN_BARRIER_HIT_SOUNDS.size()
	_paladin_barrier_hit_last = idx
	_paladin_barrier_hit_player.stream = PALADIN_BARRIER_HIT_SOUNDS[idx]
	_paladin_barrier_hit_player.pitch_scale = randf_range(0.95, 1.05)
	_paladin_barrier_hit_player.play()


## Kalkan (item_shield_hp) sıfıra inince ulti'yi ERKEN bitirir - normal
## _process_skill() sadece skill_timer'ın sıfırlanmasını bekler ama bu
## becerinin süresi sabit değil (SKILL_TIMING[11].duration sadece 9999sn'lik
## bir güvenlik tavanı), o yüzden gerçek bitiş koşulu burada elle kontrol
## ediliyor. Bittiğinde tam bekleme süresi (180sn) baştan başlar - süre
## sabit olmadığı için "_skill_cooldown - _skill_duration" hesabı (normal
## akışta kullanılan) burada anlamsız.
func _process_paladin_ulti(_delta: float) -> void:
	if not paladin_zone_active:
		return
	## DÜZELTME (kullanıcı bildirimi: "uzun süre aktif kalan skillerde sürekli
	## kullanması gerekiyor animasyonu") - Koruma Baloncuğu boyunca karakter
	## tamamen hareketsiz kalıyor (bkz. _paladin_movement_locked), yani kendi
	## yürüme/saldırı animasyonu hiç devreye girmiyor - _process_buyucu_meteor
	##'daki AYNI desen: _update_animation() zaten yetenek klibini (shrug/
	## spellcast, bkz. CharAnim.ACTION_PREFIXES) anim.is_playing() true iken
	## EZMİYOR, bu yüzden sadece bittiğinde yeniden başlatmak yeterli.
	## ("Yürüyen Kale" evrimiyle yürürken yürüme klibi oynasın - odak pozu sadece dururken.)
	if is_instance_valid(anim) and not anim.is_playing() and velocity.length() < 5.0:
		_play_cast_animation()
	## BUG DÜZELTMESİ (2026-09-25): her zaman yenilenen kalkanlarda (Savaş Kalkanı, bekleme süresi yok) kalkan 0'a düştüğü
	## karede _process_item_shield (bu fonksiyondan ÖNCE çalışır) onu hemen biraz doldurduğu için "item_shield_hp <= 0"
	## kontrolü hiç tutmuyor, baloncuk hiç kırılmıyordu. Tükenme artık hasarın geldiği anda take_paladin_barrier_damage'da
	## bir bayrakla yakalanır. 2026-09-25: Koruma Baloncuğu R/skill3'te (eskiden Q/skill_state); patlama _end_skill3_effects'te.
	if item_shield_hp <= 0.0 or _paladin_shield_broke:
		_cancel_active_skill3_early()


func _paladin_barrier_break() -> void:
	if FxPaladinShatterScene:
		var fx := FxPaladinShatterScene.instantiate() as Node2D
		fx.global_position = global_position
		get_tree().current_scene.add_child(fx)
		if NetworkManager.is_multiplayer_active:
			NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "hitscan_impact", global_position, {
				"scene_path": "res://scenes/fx_paladin_shatter.tscn"
			})
		
	## DÜZELTME (kullanıcı isteği #51: "şovalyenin kalkan baloncuğu patlayınca
	## yaratıkları daha uzağa itmeli") - REPEL_FORCE 140 -> 240 (dosyadaki
	## benzer bir alan-itme becerisinin (bkz. aşağıdaki KNOCKBACK := 260.0)
	## gücüne yakın, belirgin şekilde daha güçlü bir itiş).
	const REPEL_RADIUS := 180.0
	const REPEL_FORCE := 240.0
	## Evrim "Sarsıcı Patlama": patlama yaratıkları ÇOK uzağa iter - hız yerine kesin mesafe (enemy.gd apply_skill_push) ve
	## daha geniş bir halkada + dışa doğru şok dalgası efekti.
	var far_push: bool = has_evo("sovalye_r1")
	var repel_radius: float = EVO_SOVALYE_R_PUSH_RADIUS if far_push else REPEL_RADIUS
	if far_push:
		_evo_world_fx(FxEvoShockwaveScene, global_position, repel_radius)
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and e.get("is_dead") != true:
			var d := global_position.distance_to(e.global_position)
			if d <= repel_radius:
				var dir: Vector2 = (e.global_position - global_position).normalized()
				if d < 0.1:
					dir = Vector2.UP
				if far_push and e.has_method("apply_skill_push"):
					e.apply_skill_push(dir, EVO_SOVALYE_R_PUSH_DISTANCE, true) ## ulti (Şovalye R kırılması)
				elif e.has_method("apply_knockback_force"):
					e.apply_knockback_force(dir, REPEL_FORCE)
				else:
					e.global_position += dir * REPEL_FORCE


## Şovalye (Paladin) TEMEL - Kışkırtma: menzildeki tüm yaratıkları (bkz.
## PALADIN_TAUNT_RADIUS) PALADIN_TAUNT_DURATION boyunca kışkırtır: bu süre
## boyunca hedef seçimi Şovalye'ye KİLİTLENİR (yakınlarındaki başka bir oyuncu
## ne kadar yakın olursa olsun agro Şovalye'de kalır) ve is_ranged yaratıklar
## bile normalde koruduğu "uzak dur" mesafesini bırakıp doğrudan üstüne yürür
## (bkz. enemy.gd apply_taunt/_taunt_timer/_taunt_target).
## DÜZELTME (kullanıcı isteği: "E yeteneğini aktifleştirdiğinde etrafındaki
## yaratıkların agrosunu 5 saniye boyunca kendine çekmelidir"): bu fonksiyon
## eskiden HİÇBİR yerden çağrılmıyordu (E artık Kalkan Yenileme, kışkırtma
## sonradan sahipsiz kalmıştı) ve apply_taunt de hedef seçimini değiştirmiyordu,
## sadece menzilli davranışını - artık _skill_kalkan_yenileme() Şovalye için
## bunu çağırıyor.
func _skill_paladin_taunt() -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		if global_position.distance_to(e.global_position) <= PALADIN_TAUNT_RADIUS:
			if e.has_method("apply_taunt"):
				e.apply_taunt(PALADIN_TAUNT_DURATION, self)
			## Evrim "Meydan Okuma": kışkırtıldıkları süre boyunca %10 fazla hasar alırlar (enemy.gd "vuln" - host'a gider).
			if has_evo("sovalye_q1") and e.has_method("apply_element"):
				e.apply_element("vuln", {"pct": EVO_SOVALYE_TAUNT_VULN, "dur": PALADIN_TAUNT_DURATION})


## Şovalye Adam Q - Kalkan Yenileme + Kışkırtma (id 45). Kullanıcı isteği 2026-09-25: "E si yeni Q olacak" + "Q için tüm
## yaratıkların dikkatini üstüne çekiyormuş gibi görünecek açık kırmızı tonlarda bir efekt ... yaratıkların üstünde de
## kışkırtma durum efekti". Mekanik eski E ile AYNI: 6sn eksik kalkanın saniyede %5'i (bkz. _process_kalkan_yenileme,
## is_kalkan_yenileme_active - Q bitince _end_skill_effects kapatır) + menzildeki yaratıkları 5sn kışkırtma. Görsel:
## fx_sovalye_taunt.tscn (tek referans - _play_and_broadcast_skill_fx diğer oyunculara da yollar); yaratıkların üstündeki
## öfke damarı enemy.gd apply_taunt'ta (host yayınlar).
## Kullanıcı isteği (2026-09-28, yetenek evrimleri): "Q yeteneği artık düşmanları kışkırtmıyor çünkü geliştirmelere
## eklenecek" - temel Q sadece kalkan yeniler (mavi kalkan yenileme efekti); kışkırtma + kışkırtılanların %10 fazla hasar
## alması "Meydan Okuma" evrimiyle (eski kırmızı kışkırtma efekti de onunla). "Anında Kalkan" (Q finali): +%15 maks. kalkan.
## Görsel (madde 740, kullanıcı seçimi "A Kalkan Darbesi"): iki dalda da AYNI sahne fx_sovalye_taunt.tscn - Q süresince
## (Uzun Nöbet dahil) mavi kalkan yenileme efekti, Meydan Okuma'da üstüne kırmızı katman. Props uzak kopyaya da gider.
func _skill_sovalye_taunt() -> void:
	is_kalkan_yenileme_active = true
	var taunt: bool = has_evo("sovalye_q1")
	if taunt:
		_skill_paladin_taunt()
		_play_skill_sfx("sovalye_taunt")
	else:
		_play_skill_sfx("sovalye_barrier", 1.15)
	_play_and_broadcast_skill_fx(FxSovalyeTauntScene, {"duration": float(_skill_timing_for(45).get("duration", 6.0)), "taunt": taunt})
	if has_evo("sovalye_qf") and item_shield_max > 0.0:
		heal_shield(item_shield_max * EVO_SOVALYE_Q_INSTANT_SHIELD, true, true, &"s:sovalye_kiskirtma")
		_play_and_broadcast_skill_fx(FxEvoShieldRefillScene)


## ---------- Elara: Yay + Gerçek Hasar (Q) + Sıvışma (E, dash) + Çift Tetik (R) - 2026-11-12'de Q/E takas edildi (dash'ler E'de) ----------
## Pasif: seviye başına %1 saldırı hızı, en fazla %40 (40. seviyede sınır; bkz. _elara_passive_
## fire_rate_mult - _apply_weapon_bonuses_to içinde fire_rate_mult'a çarpan
## olarak uygulanıyor, ayrıca her level_up()'ta tazeleniyor).
const ELARA_PASSIVE_ATK_SPEED_PER_LEVEL := 0.01
const ELARA_PASSIVE_ATK_SPEED_CAP := 0.4

## R - Çift Tetik: 25sn boyunca tüm silahlar saldırı başına 2 kez ateşleniyor
## ama her atış sadece %60 hasar veriyor (bkz. weapon.gd _player_flag ile
## okunan elara_double_fire_active - _on_fire_timer_timeout ve yayın draw-
## ready dalı bu bayrağa bakıp ikinci bir _fire_at() daha çağırıyor,
## ELARA_DOUBLE_FIRE_DAMAGE_MULT ise _fire_at/_deal_beam_tick içinde hasara
## çarpan olarak uygulanıyor).
var elara_double_fire_active: bool = false

## E - Gerçek Hasar. Kullanıcı isteği (2026-09-25): 6 saniye boyunca (eskiden silah başına 6 saldırı) tüm silahlar
## kalkanı yok sayan gerçek hasar vurur ve o anki TOPLAM saldırı hızı %30 artar; bonus hasar (+%50) kaldırıldı,
## bekleme 25 sn. Silahlar bu bayrağı okur (bkz. weapon.gd TRUE_DAMAGE_ATTACK_SPEED_BONUS) - süreyi/bitişi skill2
## makinesi yönetir (SKILL2_TIMING[11], _end_skill2_effects).
var elara_true_damage_active: bool = false


func _elara_passive_fire_rate_mult() -> float:
	if GameManager.selected_char_id != 8: ## Elara (roster 8) - Q = Gerçek Hasar (11), E = Sıvışma (12)
		return 1.0
	## 2026-10-12 denge (kullanıcı: "Elara neden bu kadar bozuk"): eskiden bonus 1.0'dan ÇIKARILIYORDU (%50 -> 0.5 çarpan = 2 KAT hız, +%100) ve
	## metin "%50" diyordu; üstüne sınır aşımı -> saldırı gücü dönüşümünü iki katlıyordu. Artık gerçekten +%bonus hız: aralık = 1 / (1 + bonus).
	return 1.0 / (1.0 + min(level * ELARA_PASSIVE_ATK_SPEED_PER_LEVEL, ELARA_PASSIVE_ATK_SPEED_CAP))


func _skill_elara_double_fire() -> void:
	elara_double_fire_active = true
	## Görsel (2026-10-16, madde 178): çapraz ikiz ok + yerde halka + belde dönen iki rüzgâr oku + her silahın turkuaz ikizi - hepsi
	## ElaraFx Driver'ı bayraktan (elara_double_fire_active / uzakta extra "elara_double") kendisi başlatır. Eski fx_elara_double sahnesi
	## (altın kanat) kaldırıldı; sesi (yay_fire_2) korunuyor.
	ElaraFx.ensure_driver(self)
	_play_networked_sound("res://assets/audio/yay_fire_2.mp3", randf_range(0.95, 1.05))
	## Evrim "Güçlü Tetik": aktifken +%20 saldırı gücü (eklenen miktar tutulur, bitince aynısı geri alınır - arada level
	## atlanırsa kazanılan güç kaybolmasın).
	if has_evo("elara_r2"):
		_evo_elara_r_ap_bonus = damage_bonus * EVO_ELARA_R_AP_BONUS
		damage_bonus += _evo_elara_r_ap_bonus
		_apply_weapon_bonuses()
	## Evrim "Kalkan Tetiği" (R finali): kalkan bedeli yok (bkz. _evo_skill_free) + kalkan anında tamamen dolar.
	if has_evo("elara_rf") and item_shield_max > 0.0:
		heal_shield(item_shield_max - item_shield_hp, true, true, &"s:elara_cift_tetik")
		_play_and_broadcast_skill_fx(FxEvoShieldRefillScene)
	_elara_ready_weapons()


## Kullanıcı isteği (2026-11-30, madde 773): Q (Gerçek Hasar) / R (Çift Tetik) basılınca şarjörler anında dolar ve saldırı
## bekleme süresi sıfırlanır - silahlar hemen ateşler. Bayrak / bonuslar ÖNCEDEN yazılmış olmalı (sıfırlama güncel aralığı okur).
func _elara_ready_weapons() -> void:
	for w in owned_weapon_nodes:
		if not is_instance_valid(w):
			continue
		if w.has_method("refill_magazine"):
			w.call("refill_magazine") ## önce dolum: reset_attack_cooldown doldururken hiçbir şey yapmaz
		if w.has_method("reset_attack_cooldown"):
			w.call("reset_attack_cooldown")


func _end_elara_double_fire() -> void:
	elara_double_fire_active = false
	if _evo_elara_r_ap_bonus != 0.0:
		damage_bonus -= _evo_elara_r_ap_bonus
		_evo_elara_r_ap_bonus = 0.0
		_apply_weapon_bonuses()


func _skill_elara_true_damage() -> void:
	elara_true_damage_active = true
	## Görsel (2026-10-16, madde 178): Elara'ya ve her silaha kehribar nişangâh kilidi, ayak altında dönen halka, omuzlardan hız okları,
	## silahlarda parıltı + mermilerde kehribar iz - ElaraFx Driver'ı bayraktan (uzakta extra "elara_focus") kendisi yönetir. Eski
	## fx_elara_true sahnesi (vektör nişangâh + lazerler) kaldırıldı; sesi (yay_fire_1) korunuyor.
	ElaraFx.ensure_driver(self)
	_play_networked_sound("res://assets/audio/yay_fire_1.mp3", randf_range(1.05, 1.18))
	_elara_ready_weapons()


## Kullanıcı isteği (2026-09-22): "Elaranın Q yeteneği artık dash atmak yerine azalarak kaybolacak şekilde 3
## saniye boyunca %60 hareket hızı %50 sıvışma ve birimlerin içinden geçebilme yeteneği kazandırır (sıvışma
## sınırını aşabilir) (10 saniye bekleme süresi)." Eski dash/kalkan yenileme (_skill_elara_dash_refill)
## TAMAMEN kaldırıldı, id 12 AYNI kaldı (hâlâ Q). Üç parça:
##   1) Hız: apply_temp_speed_boost() - zaten "azalarak kaybolan geçici hız" için var olan genel yardımcı
##      (Oakley'nin Çiçeği de bunu kullanıyor, bkz. o fonksiyonun üstündeki not) - AYRI bir azalma sistemi
##      yazmaya gerek yok, hazır lineer decay'i kullanıyor.
##   2) Sıvışma: _elara_evasion_timer/_elara_evasion_duration ile AYNI lineer decay, ama dodge_chance'in
##      KENDİ sınırından (DODGE_CHANCE_CAP, bkz. o sabitin üstündeki not) SONRA, effective_dodge
##      hesabına item_move_dodge_active ile AYNI şekilde EKLENİYOR - "sıvışma
##      sınırını aşabilir" isteği bu yüzden BEDAVA sağlanıyor (bkz. take_damage()'teki effective_dodge).
##   3) Birimlerin içinden geçebilme: Assasin Çocuk'un Gölge Adımı'ndaki (bkz. _skill_assasin_invisibility_r)
##      "collision_mask'tan düşman katmanını çıkar" satırı BURADA KASITLI OLARAK KOPYALANMADI - player.tscn'de
##      collision_mask ZATEN 0 (bkz. _block_movement_into_enemies() üstündeki DÜZELTME notu: motor seviyesinde
##      yaratıklarla fiziksel çarpışma TAMAMEN kaldırılmış, tüm etkileşim SADECE o fonksiyondaki elle yazılan
##      mesafe mantığından geçiyor) - yani "collision_mask &= ~4" zaten 0 olan bir bit'i tekrar sıfırlayan
##      NO-OP, ama "collision_mask |= 4" (süre bitince "geri ekle") bunu YANLIŞLIKLA 4'e YÜKSELTİP kalıcı
##      olarak AÇARDI - Assasin'in Gölge Adımı bu şekilde KULLANILDIKTAN SONRA player'da fiziksel yaratık
##      çarpışmasını sessizce GERİ AÇAN bir hataya sahip (bkz. ayrı bir görev olarak bildirildi, burada
##      DOKUNULMADI). Elara'nın "içinden geçebilme"si TAMAMEN _block_movement_into_enemies()'teki
##      "_elara_evasion_timer > 0.0" erken çıkışından geliyor (bkz. orada) - collision_mask'a hiç dokunmuyoruz.
const ELARA_EVASION_DURATION := 3.0
## Kullanıcı isteği (2026-09-24): azalarak kaybolan hız bonusu %60 -> %100. Kullanıcı isteği (2026-09-25): "hareket
## hızı bonusunu %50'ye düşürüp azalarak kaybolacak şekilde olmasını kaldır" - %100 -> %50, 3 sn boyunca SABİT
## (apply_temp_speed_boost decays=false). Sıvışma (ELARA_EVASION_DODGE_PERCENT) istek dışı - hâlâ azalarak.
## Kullanıcı isteği (2026-09-28, yetenek evrimleri): "sıvışma bonusunu kaldırıyoruz ve hareket hızı miktarını %30a
## indiriyoruz çünkü geliştirmeye eklenecek" - taban %30 hız, sıvışma YOK; "Rüzgar Adımı" evrimi aktifken sabit %50
## sıvışma (sınırı aşar), "Rüzgar Koşusu" %60 hız. Birimlerin içinden geçme temelde kaldı.
const ELARA_EVASION_SPEED_PERCENT := 0.3
const EVO_ELARA_EVASION_FAST_SPEED_PERCENT := 0.6
const ELARA_EVASION_DODGE_PERCENT := 0.50
var _elara_evasion_timer: float = 0.0
var _elara_evasion_duration: float = 0.0
## 2026-10-16 (madde 178): eski hız çizgileri (Matthew'in Vahşi Hız sahnesi) + renkli patlama kaldırıldı -> ElaraFx Driver: yere yatık
## rüzgâr girdabı + tüyler, koşarken turkuaz ardıl görüntüler + bacak rüzgâr çizgileri, yaratığın içinden geçerken rüzgâr kabuğu, bitiş esintisi.


func _skill_elara_evasion() -> void:
	_elara_evasion_timer = ELARA_EVASION_DURATION
	_elara_evasion_duration = ELARA_EVASION_DURATION
	var speed_pct: float = EVO_ELARA_EVASION_FAST_SPEED_PERCENT if has_evo("elara_e2") else ELARA_EVASION_SPEED_PERCENT
	apply_temp_speed_boost(speed_pct, ELARA_EVASION_DURATION, false)
	ElaraFx.ensure_driver(self)
	_play_skill_sfx("elara_evasion")
	## Evrim "Atılım": kullanınca baktığı/yürüdüğü yöne kısa bir atılış (orman duvarında durur).
	if has_evo("elara_e4"):
		_elara_evo_dash()
	## Evrim "Kaybolan Gölge" (Q finali): 1,5 sn görünmez (Assasin'in görünmezliğiyle AYNI bayrak: yaratıklar hedef almaz,
	## hasar işlemez, diğer oyuncular extra["is_invisible"] + modulate ile saydam görür).
	if has_evo("elara_ef"):
		_evo_elara_invis_timer = EVO_ELARA_INVIS_TIME
		is_invisible = true
		modulate.a = 0.35
		_play_and_broadcast_skill_fx(FxEvoVanishScene)


## Şu an kazanılan ek sıvışma (sınırı aşar). 2026-09-28: temel yetenekte YOK; "Rüzgar Adımı" evrimiyle aktifken SABİT %50.
func _current_elara_evasion_dodge() -> float:
	if _elara_evasion_timer <= 0.0 or not has_evo("elara_e1"):
		return 0.0
	return ELARA_EVASION_DODGE_PERCENT


func _process_elara_evasion(delta: float) -> void:
	if _elara_evasion_timer <= 0.0:
		return
	_elara_evasion_timer = max(0.0, _elara_evasion_timer - delta)
	## Görseller (ardıl görüntü, rüzgâr çizgileri, bitiş esintisi) ElaraFx Driver'ında - bu sayaçtan okur.


func _skill_invisibility() -> void:
	is_invisible = true
	modulate.a = SKILL_INVIS_ALPHA
	_spawn_burst(Color(0.7, 0.5, 1.0))

	if FxAssasinStealthScene:
		var fx := FxAssasinStealthScene.instantiate() as Node2D
		add_child(fx)
		# Broadcast stealth scene to remote players
		if NetworkManager.is_multiplayer_active:
			NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "skill_scene", global_position, {
				"scene_path": "res://scenes/fx_assasin_stealth.tscn",
				"position": Vector2.ZERO
			})


## Kullanıcı isteği: Assasin Çocuk'un yeni 3. yeteneği (Gölge Adımı, skill3
## id 30) - eskiden ölü kod olan _skill_invisibility()'i (is_invisible zaten
## TAM multiplayer-senkron bir bayrak, bkz. main.gd extra dict/remote_
## player.gd/enemy.gd hedef seçimi) yeniden kullanır, üstüne +%30 saldırı
## gücü (Talon'un Devleşme'sindeki AYNI "verilen miktarı sakla, bitince
## AYNI miktarı geri çıkar" deseni, bkz. _talon_devasa_armor_bonus) ve
## "yaratıkların içinden geçebilir" (collision_mask'tan düşman katmanını
## geçici olarak çıkarma) ekler.
## 2026-09-30 (yetenek evrimleri): "görünmezlik artık saldırı gücünü arttırmıyor çünkü geliştirmelere eklenecek" - temel +%30
## kaldırıldı; saldırı gücü artık SADECE "Pusu" evrimiyle (+%25, EVO_ASSASIN_Q_AP_BONUS). Diğer evrimleri (süre, kalkan
## yenilenmesi, hız, gölge kopyası) dosya sonundaki EVRİMLER bloğunda (_assasin_on_invisibility_started).
## BUG DÜZELTMESİ (aynı gün): buradaki "collision_mask &= ~4" / bitişteki "collision_mask |= 4" satırları kaldırıldı - player.tscn'de
## collision_mask zaten 0 (bkz. _block_movement_into_enemies üstündeki not), yani bitişteki "|= 4" Gölge Adımı'nın İLK
## kullanımından sonra oyuncuyu yaratıklarla motor seviyesinde KALICI olarak çarpıştırıyordu (duvara sıkışma hatasının geri
## dönmesi). İçinden geçme zaten _block_movement_into_enemies'in is_invisible erken çıkışından geliyor.
var _assasin_invis_damage_bonus_add: float = 0.0

## 2026-11-09 (madde 533, kullanıcı: "assasin çocuğun görünmezlik yeteneği bundan sonra 2 saniye odaklandıktan sonra olacak ...
## odaklanırken bir animasyonda olmasına gerek yok sadece yavaşça görünmez oluyormuş gibi bir efekt olmalı"): E'ye basınca
## ASSASIN_INVIS_FOCUS_TIME sn ODAK - yürüyebilir/saldırabilir (LoL Twitch Pusu'su gibi, hareket kilidi yok), karakter bu sürede kök
## modulate alfasıyla 1 -> SKILL_INVIS_ALPHA'ya yavaşça soluklaşır (alfa ağda extra "modulate" ile zaten gider - uzak oyuncu da
## yavaş solmayı görür) ve kendi ekranı kararmaya başlar (stealth_vision.gd). Odak bitince gerçek görünmezlik (eski davranış:
## yaratıklar hedef almaz, hasar işlemez, duman pufu + evrimler). skill2 "active" süresi odak kadar uzatılır (_activate_skill2) -
## görünmezlik yine tam SKILL2_TIMING[30] (+ "Uzun Gölge") kadar sürer. Ses: ASSASIN_INVIS_SOUND (kullanıcının dosyası, gen_hazir_ses.py) ~2,01 sn yükselir ve görünmez olunan anda keskin biter.
const ASSASIN_INVIS_FOCUS_TIME := 2.0
const SKILL_INVIS_ALPHA := 0.35 ## görünmezken kök modulate alfası (_skill_invisibility ile aynı)
const ASSASIN_INVIS_SOUND := "res://assets/audio/skills/assasin_gorunmezlik.wav"
const ASSASIN_INVIS_SOUND_DB := -5.3
var _assasin_invis_focus_timer: float = 0.0 ## > 0: odak sürüyor (henüz görünmez değil)


func _skill_assasin_invisibility_r() -> void:
	_assasin_invis_focus_timer = ASSASIN_INVIS_FOCUS_TIME
	_play_networked_sound(ASSASIN_INVIS_SOUND, 1.0, ASSASIN_INVIS_SOUND_DB) ## perde sabit: odakla senkron


## Odak ilerlemesi 0..1 (odak yoksa 0) - stealth_vision.gd karartmayı bununla açar.
func assasin_invis_focus_progress() -> float:
	if _assasin_invis_focus_timer <= 0.0:
		return 0.0
	return clampf(1.0 - _assasin_invis_focus_timer / ASSASIN_INVIS_FOCUS_TIME, 0.0, 1.0)


## Her kare (_physics_process): odak sırasında yavaş solma, bitince görünmezlik. Ölünce / yetenek başka yoldan bitince odak iptal.
func _process_assasin_invis_focus(delta: float) -> void:
	if _assasin_invis_focus_timer <= 0.0:
		return
	if is_dead or is_downed or not (skill_state == "active" and get_skill_character_id() == 30):
		_assasin_invis_focus_timer = 0.0
		modulate.a = 1.0
		return
	_assasin_invis_focus_timer -= delta
	if _assasin_invis_focus_timer > 0.0:
		modulate.a = lerpf(1.0, SKILL_INVIS_ALPHA, smoothstep(0.0, 1.0, assasin_invis_focus_progress()))
		return
	_assasin_invis_focus_timer = 0.0
	_skill_invisibility()
	_assasin_invis_damage_bonus_add = 0.0
	if has_evo("assasin_q2"):
		_assasin_invis_damage_bonus_add = damage_bonus * EVO_ASSASIN_Q_AP_BONUS
		damage_bonus += _assasin_invis_damage_bonus_add
		_apply_weapon_bonuses()
	_assasin_on_invisibility_started()


func _end_assasin_invisibility_r() -> void:
	_assasin_invis_focus_timer = 0.0
	is_invisible = false
	modulate.a = 1.0
	if _assasin_invis_damage_bonus_add > 0.0:
		damage_bonus -= _assasin_invis_damage_bonus_add
		_assasin_invis_damage_bonus_add = 0.0
		_apply_weapon_bonuses()
	_assasin_on_invisibility_ended()


## Gölge Hücumu ultisinin ayar sabitleri - bkz. _skill_assasin_dash içindeki
## ilgili düzeltme notları (kullanıcı bildirimi: "çok hızlı ışınlanır gibi
## vuruyor hiçbirşey anlaşılmıyor" + "haritadaki her yaratığa vuruyor sadece
## çevresindekilere vurmasını istiyorum").
## Kullanıcı isteği (2026-10-16): eski 600 birimlik yarıçap (ASSASIN_DASH_RADIUS) yerine SADECE Assasin'in KENDİ görüş alanı
## (cast noktasından sis elipsi + duvar/ağaç ışını, takım arkadaşlarının görüşü SAYILMAZ - bkz. _assasin_dash_pick_target) ve
## ulti başına en fazla 20 çarpış. 2026-11-06 (kullanıcı isteği): 20 -> 15.
const ASSASIN_DASH_MAX_HITS := 15
const ASSASIN_DASH_LUNGE_TIME := 0.09 ## anlık ışınlanma yerine kısa, görünür bir sıçrayış
const ASSASIN_DASH_HIT_INTERVAL := 0.2 ## (artık kullanılmıyor - bkz. ASSASIN_DASH_BASE_ATTACK_INTERVAL)
## Kullanıcı isteği (2026-09-24 denge turu): "yetenek aktifken 10 saniye boyunca silahlarının hasarını değil her vuruşta
## kendi saldırı gücünün %150'si kadar hasar versin ve bu vuruşların hızı saldırı hızının 3 katı hızda hesaplansın.
## ayrıca ... tek bir yaratık varsa o yaratığa birden fazla saldırabilsin". Süre SKILL3_TIMING[16] (10sn).
## Vuruş aralığı = TABAN_ARALIK x get_attack_interval_mult() / ASSASIN_DASH_ATTACK_SPEED_MULT (sıçrayış süresi dahil; ilk hali 3) - kartsız 1sn/3 = ~0.33sn
## (eskiden 0.09 sıçrayış + 0.2 bekleme = 0.29sn, yani taban tempo neredeyse aynı), saldırı hızı kartlarıyla hızlanır.
## Kullanıcı isteği (2026-09-30): "assasin çocuğun ultisinin darbe başına saldırı gücü oranını 2 kat arttır" - %150 -> %300
## (characters.gd skill3_desc metniyle birlikte).
## Kullanıcı isteği (2026-11-06): "hasarını %50 arttır" - %300 -> %450.
const ASSASIN_DASH_DAMAGE_RATIO := 4.5
const ASSASIN_DASH_BASE_ATTACK_INTERVAL := 1.0
## Kullanıcı isteği (2026-09-25): "assasin çocuğun R sinin saldırı hızına bağlı olarak hızlanmasının şuanki oranını %50
## arttır" - 3.0 -> 4.5 (kartsız ~0.33 sn -> ~0.22 sn'de bir çarpış; ASSASIN_DASH_MIN_INTERVAL 0.1 tabanı aynı).
## 2026-09-30 (yetenek evrimleri): "R artık saldırı hızına göre artmıyor çünkü geliştirmelere eklenecek" - temel tempo SABİT
## (1 / 4.5 = ~0.22 sn, eski kartsız tempo); saldırı hızı çarpanı SADECE "Hızlanan Hücum" evrimiyle (bkz. _assasin_dash_hit_interval).
const ASSASIN_DASH_ATTACK_SPEED_MULT := 4.5
const ASSASIN_DASH_MIN_INTERVAL := 0.1 ## çok yüksek saldırı hızında bile sıçrayışlar okunabilir kalsın


## Gölge Hücumu'nun iki çarpış arası süresi (sıçrayış dahil).
func _assasin_dash_hit_interval() -> float:
	var speed_mult: float = get_attack_interval_mult() if has_evo("assasin_r1") else 1.0
	return maxf(ASSASIN_DASH_MIN_INTERVAL, ASSASIN_DASH_BASE_ATTACK_INTERVAL * speed_mult / ASSASIN_DASH_ATTACK_SPEED_MULT)
## Şahin Hamlesi (Q) vuruş sesleri (_spawn_assasin_dash_hit_fx). Ultinin kesik sesleri assasin_ult_fx.gd HIT_SOUNDS'ta (aynı dosyalar).
const ASSASIN_DASH_HIT_SOUNDS: Array[String] = [
	"res://assets/audio/assasin_swing1.mp3",
	"res://assets/audio/assasin_swing2.mp3",
	"res://assets/audio/assasin_swing3.mp3",
]


## ---------- Assasin Çocuk TEMEL (yeni, id 5): 8 Yönlü Hamle ----------
## Kullanıcı isteği: "yürüdüğü yöne doğru ileriye hızla dash atar (8 direction)
## ve içinden geçtiği düşmanlara saldırı gücünün %150'si kadar hasar verir.
## Bu yeteneğin 3 yükü bulunur. Her yük 12 saniye bekleme süresine sahiptir
## (yüklerin yenilenmesi bekleme süresindeyken yeteneği tekrar kullanmak
## bekleme süresini sıfırlamaz olduğu gibi yenilenmeye devam eder yükler)."
## Eski Görünmezlik'in (bkz. yukarıdaki SKILL2_TIMING[5] notu) yerine geldi -
## Korsan'ın bomba şarj sistemiyle (_process_korsan_bombs/_korsan_try_place_
## bomb) BİREBİR AYNI mimari: "bir yük dolarken tekrar kullanmak süreyi
## sıfırlamaz" davranışı buradaki `if _assasin_dash2_recharge_timer <= 0.0`
## koruması sayesinde otomatik sağlanıyor.
## Kullanıcı isteği (2026-09-30, yetenek evrimleri): "artık 3 yük yerine 2 yüke sahip çünkü geliştirmelere eklenecek" - 3 -> 2;
## "Üçüncü Hamle" evrimi 3'e geri çıkarır (EVO_ASSASIN_E_MAX_CHARGES). Yük sayısını okuyan HER yer (HUD dahil)
## get_assasin_dash2_max_charges()'ı kullanmalı, bu sabiti değil.
const ASSASIN_DASH2_MAX_CHARGES := 2
## Kullanıcı isteği (2026-09-30): "dash yeteneğinin bekleme süresini de 10 saniyeye düşür" - yük başına 12 -> 10 sn.
const ASSASIN_DASH2_RECHARGE_TIME := 8.0 ## kullanıcı isteği 2026-10-08: "Q sunun bekleme süresini (yük başına) 8 saniyeye düşür" (12 -> 10 -> 8)
## DÜZELTME (kullanıcı isteği: "Assasin çocuğun dash skilini %40 kısalt ve
## %50 yavaşlat") - mesafe 260 -> 156 (-%40), süre 0.12 -> 0.24 (iki katı =
## %50 yavaş).
## Kullanıcı isteği (2026-09-21): "Talonun ve assasin çocuğun dash skilinin mesafesini %20 kısalt" - 156 -> 124.8 (x0.8).
const ASSASIN_DASH2_DISTANCE := 124.8 ## dash mesafesi (piksel)
const ASSASIN_DASH2_HIT_WIDTH := 48.0 ## dash çizgisine bu mesafedeki düşmanlar isabet alır
const ASSASIN_DASH2_DASH_TIME := 0.24 ## görünür ama hızlı bir sıçrayış (ultinin LUNGE_TIME'ıyla aynı ruh)
const ASSASIN_DASH2_DAMAGE_MULT := 1.5 ## saldırı gücünün %150'si
var assasin_dash2_charges: int = ASSASIN_DASH2_MAX_CHARGES
var _assasin_dash2_recharge_timer: float = 0.0
var _assasin_dash2_fx: Node2D = null
## Hamle tween'inin bitiş anı (ms) - "Gölge Kopyası" ışınlanması hamlenin ortasında konumu ezmesin (tween bir sonraki karede
## geri alırdı). Bayrak değil zaman: 3 yükle üst üste atılan hamlelerde ilkinin bitişi ikincisini "bitti" saymasın.
var _assasin_dash2_moving_until_msec: int = 0


## Şahin Hamlesi'nin yük tavanı: 2, "Üçüncü Hamle" evrimiyle 3 (bkz. ASSASIN_DASH2_MAX_CHARGES üstündeki not).
## Yük dolum süresi: bekleme azaltma statı geçerli (2026-11-15, kullanıcı: dolumlu yetenekler azaltmadan etkilenmiyor).
func _assasin_dash2_recharge_time() -> float:
	return maxf(0.05, ASSASIN_DASH2_RECHARGE_TIME * (1.0 - get_cooldown_reduction()))


func get_assasin_dash2_max_charges() -> int:
	return EVO_ASSASIN_E_MAX_CHARGES if has_evo("assasin_e1") else ASSASIN_DASH2_MAX_CHARGES


## ASSASIN PASİFİ "Bıçak Uzmanlığı" (kullanıcı bildirimi 2026-10-08: "assasin çocuğun pasifi çalışmıyor"): "yetenek kullanımından sonraki 3 saniye
## boyunca garantili kritik vurur". KÖK NEDEN: pasif sadece characters.gd'de açıklama metniydi, hiçbir yerde uygulanmamıştı (garantili kritik yoktu).
## E (Şahin Hamlesi, _try_assasin_dash2), Q (Gölge Adımı, _activate_skill) ve R (Gölge Hücumu, _activate_skill3) kullanılınca sayaç 3 sn'ye kurulur
## (her kullanım yeniler); sayaç oyun süresiyle (delta) azalır, duraklatmada akmaz. Süre boyunca silah vuruşları (weapon.gd _passive_guaranteed_crit)
## ve yetenek vuruşları (_roll_ability_crit) kesin kritik olur. Tamamen yerel: vuruşu atan taraf kritiği kendi hesaplıyor (silah/yetenek sahibi).
## REWORK (kullanıcı isteği 2026-11-16, madde 770): "her skill kullandığında %30 kritik şansı %15 hareket hızı kazansın ve birimlerin içinden
## geçebilsin" - garantili kritik KALKTI. Süre boyunca: silah (weapon.gd _passive_crit_bonus) + yetenek (_roll_ability_crit) kritik şansına +%30
## (toplanır), hareket hızına +%15 (get_effective_move_speed toplamı), yaratıkların VE arkadaşların içinden geçer (_block_movement_into_enemies /
## _block_movement_into_players erken çıkış + is_ghost_now -> host'un yaratıkları itmesin; uzak kukla main.gd extra["asa_gh"]). Süre 3 sn AYNI
## (kullanıcı süre söylemedi). Tetikleyiciler değişmedi (E/Q/R, her kullanım yeniler).
const ASSASIN_PASSIVE_DURATION := 3.0
const ASSASIN_PASSIVE_CRIT_CHANCE := 0.30
const ASSASIN_PASSIVE_MOVE_SPEED := 0.15
var _assasin_passive_timer: float = 0.0


func _assasin_passive_on_skill_used() -> void:
	if GameManager.selected_char_id == 5: ## Assasin (roster 5) - kimlik yetenek id'sinden değil roster'dan (yuvalar değişince id yuvası da değişir)
		_assasin_passive_timer = ASSASIN_PASSIVE_DURATION
		## Görsel "Gölge Yankısı" (madde 770; eski kırmızı dış hat madde 183): gövdenin iki yanında titreşen kırmızı gölge kopyaları
		## (assasin_passive_fx.gd); diğer oyunculara "assasin_passive" (güvenilir) ile AYNI süre gider.
		_assasin_passive_fx_for(ASSASIN_PASSIVE_DURATION)


## Pasif görselini en az `duration` sn açık tut (kısaltmaz - assasin_passive_fx.gd refresh) + diğer oyunculara aynı süre.
## cap=true: görseli EN FAZLA `duration` sn'ye indir (görünmezlik erken bitince - "Kesintisiz Uzmanlık").
func _assasin_passive_fx_for(duration: float, cap: bool = false) -> void:
	if cap:
		AssasinUltFxScript.cap_passive(self, duration)
	else:
		AssasinUltFxScript.trigger_passive(self, duration)
	if NetworkManager.is_multiplayer_active:
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "assasin_passive", global_position, {"t": duration, "cap": cap})


func assasin_passive_active() -> bool:
	if GameManager.selected_char_id != 5:
		return false
	## "Kesintisiz Uzmanlık" (assasin_q3, madde 775): görünmez olduğun sürece pasif hep açık (kritik / hız / birimlerden geçme).
	return _assasin_passive_timer > 0.0 or (has_evo("assasin_q3") and _assasin_invis_active())


func assasin_passive_crit_bonus() -> float:
	return ASSASIN_PASSIVE_CRIT_CHANCE if assasin_passive_active() else 0.0


func _assasin_passive_speed_bonus() -> float:
	return ASSASIN_PASSIVE_MOVE_SPEED if assasin_passive_active() else 0.0


func _process_assasin_dash2_charges(delta: float) -> void:
	if _assasin_passive_timer > 0.0:
		_assasin_passive_timer = maxf(0.0, _assasin_passive_timer - delta)
	## 2026-11-12: dash yetenekleri E'ye taşındı - Şahin Hamlesi (id 5) E'de ("dash2" adları eski E yuvasından kalma, 09-30'da Q'ya gitmişti).
	if GameManager.selected_char_id != 5:
		return
	var max_charges: int = get_assasin_dash2_max_charges()
	if assasin_dash2_charges < max_charges:
		_assasin_dash2_recharge_timer -= delta
		if _assasin_dash2_recharge_timer <= 0.0:
			assasin_dash2_charges += 1
			_assasin_dash2_recharge_timer = _assasin_dash2_recharge_time() if assasin_dash2_charges < max_charges else 0.0


## HUD'un E ikonu (hud.gd - Shaman Q'nun get_shaman_q_charge_state'iyle AYNI sözlük): 2026-11-12'den beri hamle E'de. Yük varken
## ikon hazır, yoksa sıradaki yükün dolumu; boncuklar yük sayısı. Assasin değilse boş.
func get_assasin_dash_charge_state() -> Dictionary:
	if GameManager.selected_char_id != 5:
		return {}
	var max_charges: int = get_assasin_dash2_max_charges()
	return {
		"charges": assasin_dash2_charges,
		"max": max_charges,
		"fraction": get_assasin_dash2_charge_fraction(),
		"remaining": 0.0 if assasin_dash2_charges >= max_charges else maxf(0.0, _assasin_dash2_recharge_timer),
	}


## bkz. get_korsan_bomb_charge_fraction üstündeki AYNI kullanıcı isteği notu
## - Assasin'in Şahin Hamlesi şarjları için birebir aynı hesap.
func get_assasin_dash2_charge_fraction() -> float:
	if assasin_dash2_charges >= get_assasin_dash2_max_charges():
		return 1.0
	return clamp(1.0 - (_assasin_dash2_recharge_timer / _assasin_dash2_recharge_time()), 0.0, 1.0)


func _try_assasin_dash2() -> void:
	if is_dead or is_downed:
		return
	if assasin_dash2_charges <= 0:
		_spawn_floating_text("HAMLE YOK", Color(1.0, 0.4, 0.4))
		return
	assasin_dash2_charges -= 1
	_assasin_passive_on_skill_used()
	## bkz. dosya başı yorumu - bir yük ZATEN yenilenmekteyken bu ikinci
	## kullanım o sayaçı SIFIRLAMAZ, sadece henüz başlamamışsa başlatır.
	if _assasin_dash2_recharge_timer <= 0.0:
		_assasin_dash2_recharge_timer = _assasin_dash2_recharge_time()
	_assasin_dash2_execute()


## up/down/left/right facing string'ini birim vektöre çevirir - _update_facing()'in
## tersi, girdi yokken (oyuncu duruyorken) son baktığı yöne dash atması için.
func _facing_to_vector(f: String) -> Vector2:
	match f:
		"up": return Vector2.UP
		"down": return Vector2.DOWN
		"left": return Vector2.LEFT
		"right": return Vector2.RIGHT
	return Vector2.DOWN


func _assasin_dash2_execute() -> void:
	## "Yürüdüğü yöne doğru" - o anki hareket girdisi varsa onu, yoksa (durgun
	## haldeyken) son bakılan yönü (facing) kullanır; ikisi de en yakın 8
	## yöne (45°'lik dilimlere) yuvarlanır.
	var input_dir: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var raw_dir: Vector2 = input_dir if input_dir.length() > 0.1 else _facing_to_vector(facing)
	var snapped_angle: float = round(raw_dir.angle() / (PI / 4.0)) * (PI / 4.0)
	var dash_dir: Vector2 = Vector2(cos(snapped_angle), sin(snapped_angle))

	var start_pos: Vector2 = global_position
	var end_pos: Vector2 = IslandSafety.safe_dash_end(start_pos, start_pos + dash_dir * ASSASIN_DASH2_DISTANCE)

	var total_damage: float = 0.0
	for w: Node in owned_weapon_nodes:
		if is_instance_valid(w) and "damage" in w:
			total_damage += float(w.get("damage"))
	if total_damage <= 0.0:
		total_damage = 10.0
	var hit_damage: float = total_damage * ASSASIN_DASH2_DAMAGE_MULT
	## Evrim "Keskin Pençe": hasar oranı %30 artar (x1.3).
	if has_evo("assasin_e3"):
		hit_damage *= EVO_ASSASIN_E_DAMAGE_MULT
	## Evrim "Rüzgar Gibi": hamle anından itibaren 0,75 sn %100 sıvışma (sınırı aşar - take_damage effective_dodge).
	if has_evo("assasin_e4"):
		_evo_assasin_evade_until_msec = Time.get_ticks_msec() + int(EVO_ASSASIN_EVADE_TIME * 1000.0)
		_play_and_broadcast_skill_fx(FxEvoAssasinEvadeScene)

	## İçinden geçtiği düşmanlar: dash çizgisine (start_pos -> end_pos)
	## ASSASIN_DASH2_HIT_WIDTH mesafesinden yakın olan TÜM canlı yaratıklar -
	## ultinin nokta-tabanlı "en yakın hedef" taramasından FARKLI, burada
	## çizgi/segment mesafesi kullanılıyor (bkz. Geometry2D.get_closest_
	## point_to_segment).
	var hit_enemies: Array = []
	for e: Node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		if not (e is Node2D):
			continue
		var epos: Vector2 = (e as Node2D).global_position
		var closest: Vector2 = Geometry2D.get_closest_point_to_segment(epos, start_pos, end_pos)
		if epos.distance_to(closest) <= ASSASIN_DASH2_HIT_WIDTH:
			hit_enemies.append(e)

	_spawn_burst(Color(0.1, 0.05, 0.25))
	## BUG DÜZELTMESİ (kullanıcı bildirimi: "assasin çocuk temel yeteğiyle
	## dash attığında 3 saniye siyah gölgeli kalmaya devam ediyor") - kök
	## neden: _assasin_dash2_fx TEK bir paylaşılan referans; oyuncunun 3
	## yükü olduğu için bu fonksiyon üst üste (bir önceki çağrının "await
	## dash_tween.finished" askıda dururken) tekrar çağrılabiliyor. İkinci
	## çağrı bu referansı YENİ fx ile değiştirince, İLK çağrının coroutine'i
	## sonunda uyanıp _assasin_dash2_fx.stop() çağırdığında artık YANLIŞ
	## (ikinci) fx'i durduruyordu - İLK fx'in referansı hiç stop() almadan
	## kayboluyor, kendi SAFETY_DURATION (6sn, bkz. fx_assasin_dash.gd)
	## güvenlik tavanına kadar koyu mor "gölge" görüntüsü üretmeye devam
	## ediyordu. Artık yeni bir dash başlarken, hâlâ durdurulmamış eski bir
	## fx varsa ÖNCE o durduruluyor.
	if _assasin_dash2_fx and is_instance_valid(_assasin_dash2_fx) and _assasin_dash2_fx.has_method("stop"):
		_stop_and_broadcast_skill_fx(_assasin_dash2_fx)
	_assasin_dash2_fx = _play_and_broadcast_skill_fx(preload("res://scenes/fx_assasin_dash.tscn"))

	var dash_tween := create_tween()
	dash_tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	dash_tween.tween_method(func(p: Vector2): global_position = p, start_pos, end_pos, ASSASIN_DASH2_DASH_TIME)
	_assasin_dash2_moving_until_msec = Time.get_ticks_msec() + int(ASSASIN_DASH2_DASH_TIME * 1000.0) + 20
	await dash_tween.finished

	if _assasin_dash2_fx and is_instance_valid(_assasin_dash2_fx) and _assasin_dash2_fx.has_method("stop"):
		_stop_and_broadcast_skill_fx(_assasin_dash2_fx)
	_assasin_dash2_fx = null

	## Kullanıcı isteği: "bütün yetenekler kritik vuruş yapabilir" - her
	## isabet kendi kritik zarını atar (ultinin _skill_assasin_dash'iyle AYNI
	## desen).
	for e in hit_enemies:
		if not is_instance_valid(e) or e.get("is_dead") == true or not is_inside_tree():
			continue
		if e.has_method("take_damage"):
			_assasin_mark_dash_kill(e) ## evrim "Av Zinciri" - hasardan ÖNCE (bkz. o fonksiyon)
			var is_crit: bool = _roll_ability_crit()
			BalanceLogScript.tag(&"s:assasin_dash2")
			e.call("take_damage", _apply_ability_crit(hit_damage, is_crit), is_crit, 0.0, true)
			_spawn_assasin_dash_hit_fx((e as Node2D).global_position, dash_dir)
	## Evrim "Kunai Yağmuru" (Q finali - hamle 2026-09-30'dan beri Q'da): hamle bittiği noktadan çevreye 6 kunai (biri hamle yönünde).
	if has_evo("assasin_ef") and is_inside_tree() and not is_dead:
		_assasin_throw_kunai(dash_dir)


## Her isabette gerçek bıçak kesme efektini (dagger'ın normal savuruşuyla
## AYNI sahne, fx_assasin_slash.tscn) ve rastgele bir kesme sesini hedefin
## konumunda oynatır - kullanıcı isteği: "her bir yaratığa vurduğunda vuruş
## ses efekti ve bıçak kesme efekti çıksın". Diğer tüm kozmetik efektler
## gibi (bkz. dosya geneli "melee_hit" broadcast deseni) katılımcılara da
## aynı şekilde yayınlanıyor - host'un gördüğü/duyduğu her isabet
## katılımcılarda da birebir görünür/duyulur olsun diye.
## Şahin Hamlesi (Q) isabeti: gölge hançer çapraz hilali (fx_assasin_shadow_hit.tscn) + bıçak sesi, "melee_hit" ile yayın.
## (2026-10-16'ya kadar ultinin isabeti de buydu - artık ulti _spawn_assasin_ult_cut_fx kullanır.)
func _spawn_assasin_dash_hit_fx(pos: Vector2, dir: Vector2) -> void:
	var facing_dir: Vector2 = dir.normalized() if dir.length() > 0.1 else Vector2.DOWN
	var sound_path: String = ASSASIN_DASH_HIT_SOUNDS[randi() % ASSASIN_DASH_HIT_SOUNDS.size()]
	var slash_scene: PackedScene = preload("res://scenes/fx_assasin_shadow_hit.tscn")
	if slash_scene and get_tree().current_scene:
		var slash: Node2D = slash_scene.instantiate() as Node2D
		if slash:
			get_tree().current_scene.add_child(slash)
			slash.global_position = pos
			## Yeni pixel-art sprite sheet efekti kendi içinde hamle yönüne (+x) bakıyor - diğer oyunculara giden
			## "rotation" ile AYNI açı (eskiden burada +45° vardı, uzak kopyada yoktu; bkz. fx_assasin_shadow_hit.gd).
			slash.rotation = facing_dir.angle()
	if ResourceLoader.exists(sound_path):
		var stream: AudioStream = load(sound_path) as AudioStream
		if stream:
			var asp := AudioStreamPlayer2D.new()
			get_tree().current_scene.add_child(asp)
			asp.global_position = pos
			asp.stream = stream
			asp.pitch_scale = randf_range(0.92, 1.1)
			asp.max_distance = 1200.0
			asp.finished.connect(asp.queue_free)
			asp.play()
	if NetworkManager.is_multiplayer_active:
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "melee_hit", pos, {
			"scene_path": "res://scenes/fx_assasin_shadow_hit.tscn",
			"rotation": facing_dir.angle(),
			"sound_path": sound_path,
		})


## Gölge Hücumu (R) isabeti - 2026-10-16 (kullanıcı: "şuanki efektler çok gösterişsiz ve o suikastçı hızını hissettirmiyor"):
## eski çapraz hilal yerine assasin_ult_fx.gd'nin uzun ince kesiği; aynası ve sesi kasterde seçilip diğer oyunculara AYNI
## değerlerle gider (eski "melee_hit" kopyası gibi güvenilmez kanal - sık, kaybı fark edilmez).
func _spawn_assasin_ult_cut_fx(pos: Vector2, dir: Vector2) -> void:
	var facing_dir: Vector2 = dir.normalized() if dir.length() > 0.1 else Vector2.DOWN
	var flip: bool = randf() < 0.5
	var sound_idx: int = randi() % AssasinUltFxScript.HIT_SOUNDS.size()
	AssasinUltFxScript.spawn_cut(get_tree().current_scene, pos, facing_dir.angle(), flip, sound_idx, false)
	if NetworkManager.is_multiplayer_active:
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "assasin_fx", pos, {
			"kind": "cut", "rot": facing_dir.angle(), "flip": flip, "snd": sound_idx,
		})


## Gölge Hücumu atılma pozunun yönü - her sıçrayışta (dönüş dahil) sıçrayış vektöründen kurulur. `facing`'den AYRI: ulti sırasında
## basılı tutulan hareket tuşu (_update_facing girdiyi okumaya devam eder) pozu gidiş yönünden çevirmesin.
var _assasin_dash_pose_dir: String = "down"


## Talon atılışının poz yönü - atılış vektöründen bir kez kurulur (atılış boyunca girdi kilitli, yön değişmez).
var _talon_dash_pose_dir: String = "down"


## dash_<yön> atılma pozu (Assasin Gölge Hücumu + Talon atılışı); karakterin SpriteFrames'inde klip yoksa false.
func _play_dash_pose(dir: String) -> bool:
	var pose: String = CharAnim.DASH_POSE_PREFIX + dir
	if anim.sprite_frames == null or not anim.sprite_frames.has_animation(pose):
		return false
	if anim.animation != pose:
		anim.play(pose)
	anim.speed_scale = 1.0
	return true


## Bir Gölge Hücumu sıçrayışının yolu (ışık çizgisi + silüet hayaletler) - yerelde ve diğer oyuncularda AYNI yardımcı.
## Sıçrayış yönündeki atılma pozunu da kurar (hayaletler aynı kareden çizilir).
func _spawn_assasin_dash_step_fx(from: Vector2, to: Vector2, sweep_time: float) -> void:
	if from.distance_to(to) > 1.0:
		_assasin_dash_pose_dir = CharAnim.dir_from_vector(to - from)
		facing = _assasin_dash_pose_dir
	AssasinUltFxScript.spawn_step(get_tree().current_scene, self, from, to, sweep_time)
	if NetworkManager.is_multiplayer_active:
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "assasin_fx", from, {
			"kind": "step", "to": to, "t": sweep_time,
		})


## Cast (vanish) / dönüş (appear) gölge patlaması - seyrek, güvenilir kanal ("assasin_blink", RELIABLE_PLAYER_VFX).
func _spawn_assasin_dash_blink_fx(pos: Vector2, vanish: bool) -> void:
	AssasinUltFxScript.spawn_blink(get_tree().current_scene, pos, vanish)
	if NetworkManager.is_multiplayer_active:
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "assasin_blink", pos, {"vanish": vanish})


func _skill_assasin_dash() -> void:
	is_assasin_dashing = true
	assasin_dash_hits = 0
	_assasin_dash_pose_dir = facing
	modulate = Color(0.1, 0.05, 0.25, 0.6)
	## DÜZELTME (kullanıcı bildirimi: "assasin çocuğun ultisinin dash efekti
	## diğer oyunculara farklı kendine farklı görünüyor, diğer oyunculara
	## daha güzel görünüyor onlarınki gibi görünmeli") - fx'in kendisi
	## local/remote'ta birebir aynı (bkz. network_manager.gd "skill_scene"
	## yayını); asıl fark kamerada: aşağıdaki lunge_tween karakterin
	## konumunu SERT adımlarla değiştiriyor, kamera Player'ın çocuğu olduğu
	## için (bkz. death_camera) bunu birebir/sarsıntılı yansıtıyordu. Diğer
	## oyuncuların ekranında ise bu hareket remote_player.gd'nin lerp'iyle
	## (üstel yumuşama eğrisi) göründüğü için akıcıydı. Godot'un yerleşik
	## kamera yumuşatmasını SADECE dash süresince açarak local görünümü
	## remote ile eşleştiriyoruz - normal oynanışta kamera davranışı
	## değişmez.
	## DÜZELTME: normal oynanışta kamera artık HER ZAMAN yumuşatılıyor (bkz.
	## player.tscn Camera2D position_smoothing_enabled/speed - piksel-art +
	## pixel-snap ile titreşimsiz görünmesi için) - bu yüzden sadece "enabled"
	## kaydedip geri almak yetmiyor, dash'in kendi (daha yavaş, 10.0) hızı
	## kalıcı kalıp normal hızın (20.0) yerine geçerdi. Artık SPEED de
	## kaydedilip geri alınıyor.
	var _dash_cam_was_smoothing: bool = false
	var _dash_cam_prev_speed: float = 20.0
	if death_camera and is_instance_valid(death_camera):
		_dash_cam_was_smoothing = death_camera.position_smoothing_enabled
		_dash_cam_prev_speed = death_camera.position_smoothing_speed
		death_camera.position_smoothing_enabled = true
		death_camera.position_smoothing_speed = 10.0

	## 2026-10-16 (kullanıcı: "suikastçı hızını hissettirmiyor"): eski sürekli arka iz sahnesi (fx_assasin_dash.tscn - Q'da
	## duruyor) yerine cast noktasında gölge patlaması; her sıçrayışın kendi çizgisi + hayaletleri var (_spawn_assasin_dash_step_fx).
	_spawn_assasin_dash_blink_fx(global_position, true)
	
	## DÜZELTME (kullanıcı isteği: "haritadaki her yaratığa vuruyor ben sadece
	## çevresindekilere vurmasını istiyorum") - eskiden her sıçrayıştan SONRA
	## bir sonraki hedef YENİ (ışınlanılan) konumdan aranıyordu, yani
	## yaratıklar birbirine ASSASIN_DASH_RADIUS'tan yakın olduğu sürece ulti
	## zincirleme şekilde haritanın bir ucundan öbürüne sıçrayabiliyordu.
	## Artık arama HER ZAMAN ultinin cast edildiği BAŞLANGIÇ konumundan
	## (origin_pos) ölçülüyor - sadece o anki gerçek çevresindeki yaratıklar
	## hedeflenir, karakter kendisi ışınlandıkça arama alanı KAYMAZ.
	var origin_pos: Vector2 = global_position

	## En fazla ASSASIN_DASH_MAX_HITS (20) çarpış, 10sn'lik pencere (SKILL3_TIMING[16]) güvenlik tavanı - eskiden en fazla 25
	## hedef/her hedefe bir kez, sonra 10 sn sınırsız idi. Vurulmamış yaratıklar önceliklidir; hepsi vurulduysa liste
	## sıfırlanır ve aynı yaratıklara (tek yaratık olsa bile) tekrar saldırılır. KENDİ görüş alanında hiç yaratık yoksa
	## zincir erken biter (eskisi gibi).
	var hit_enemies: Array[Node] = []
	while true:
		# Check if player is dead or game ended or skill is no longer active
		## DÜZELTME (kullanıcı bildirimi: "assasin çocuğun ultisi yine çalışmıyor, R'ye basınca
		## karakter siyaha dönüyor ama saldırmıyor"): Gölge Hücumu "Q ile R'nin yerini değiştir"
		## isteğiyle R'ye (skill3, id 16) taşınmıştı ama bu döngü hâlâ Q'nun durumuna
		## (skill_state) bakıyordu - Q aktif OLMADIĞI için döngü İLK turda "break" edip hiç
		## saldırmıyor, karakter de dash'in başında set edilen koyu tonda ve hareket kilidinde
		## (is_assasin_dashing) R'nin 15 sn'lik süresi dolana kadar takılı kalıyordu; üstelik sonda
		## Q'yu (Gölge Adımı) yanlışlıkla bekleme süresine sokuyordu (bkz. aşağıdaki
		## _cancel_active_skill3_early). Artık R'nin kendi durumu (skill3_state) kullanılıyor.
		if not is_inside_tree() or skill3_state != "active" or is_dead:
			break
		## Kullanıcı isteği (2026-10-16): ulti başına en fazla ASSASIN_DASH_MAX_HITS (2026-11-06: 15) çarpış.
		if assasin_dash_hits >= ASSASIN_DASH_MAX_HITS:
			break

		## Her vuruş: saldırı gücünün %450'si (ASSASIN_DASH_DAMAGE_RATIO; eskiden tüm silahların toplam hasarı).
		var total_damage: float = maxf(1.0, damage_bonus * ASSASIN_DASH_DAMAGE_RATIO)
		var hit_interval: float = _assasin_dash_hit_interval()

		# Find nearest un-hit, alive enemy in the caster's OWN vision from origin_pos (bkz. _assasin_dash_pick_target)
		## DÜZELTME (kullanıcı bildirimi: "assasin çocuk hala düzgün çalışmıyor
		## ultisi"): enemy.gd yaratıkları "enemies" (ÇOĞUL) grubuna ekliyor
		## (bkz. enemy.gd _ready -> add_to_group("enemies")) - burada YANLIŞLIKLA
		## "enemy" (TEKİL, hiç var olmayan bir grup) taranıyordu. Sonuç: bu
		## dizi HER ZAMAN boş geliyordu, target_enemy hiç bulunamıyor, ULTİ
		## daha İLK adımda sessizce "break" edip hiçbir şey yapmadan bitiyordu
		## (sadece savuruş efekti/flaş görünüp tek bir düşmana bile
		## çarpmıyordu) - kullanıcının "hala çalışmıyor" bildirdiği tam olarak
		## buydu.
		var target_enemy: Node2D = _assasin_dash_pick_target(origin_pos, hit_enemies)
		if not target_enemy and not hit_enemies.is_empty():
			## Herkes bu turda vuruldu - tur baştan, aynı yaratıklara tekrar saldırılabilir.
			hit_enemies.clear()
			target_enemy = _assasin_dash_pick_target(origin_pos, hit_enemies)

		# No more reachable enemies — stop early
		if not target_enemy:
			break

		## DÜZELTME (kullanıcı bildirimi: "çok hızlı ışınlanır gibi vuruyor
		## hiçbirşey anlaşılmıyor") - anında ışınlanmak (tek karede pozisyon
		## atlaması) yerine hedefe kısa bir sıçrayış tween'iyle gidiliyor, göz
		## takip edebilsin ve her vuruş ayrı ayrı okunabilsin diye.
		var start_pos: Vector2 = global_position
		var target_pos: Vector2 = target_enemy.global_position
		var dash_dir: Vector2 = target_pos - start_pos
		var lunge_tween := create_tween()
		lunge_tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		var lunge_time: float = minf(ASSASIN_DASH_LUNGE_TIME, hit_interval * 0.5)
		lunge_tween.tween_method(func(p: Vector2): global_position = p, start_pos, target_pos, lunge_time)
		_spawn_assasin_dash_step_fx(start_pos, target_pos, lunge_time)
		## Evrim "Gölge İzi" (R finali): bu sıçrayışın yolunda 1 sn kalan hasar veren gölge şeridi.
		_assasin_spawn_shadow_trail(start_pos, target_pos)
		await lunge_tween.finished

		# Hedef bu kısa sıçrayış sırasında öldüyse/geçersiz olduysa hasar verme
		if not is_instance_valid(target_enemy) or target_enemy.get("is_dead") == true:
			hit_enemies.append(target_enemy)
			continue

		# Deal damage
		## DÜZELTME: enemy.gd'nin take_damage() imzası
		## (amount: float, is_crit: bool = false, ...) - ikinci parametre
		## KESİNLİKLE bool. Burada yanlışlıkla "self" (Player node'unun
		## kendisi) veriliyordu; tip uyuşmazlığı yüzünden çağrı hata verip
		## hasar HİÇ işlenmiyordu (bkz. yukarıdaki "enemies" grup adı
		## düzeltmesiyle AYNI ultinin "hiçbir şey yapmıyormuş gibi görünme"
		## bildirimine katkıda bulunan ikinci kök neden).
		## Kullanıcı isteği: "bütün yetenekler kritik vuruş yapabilir" - her
		## sıçrayış/vuruş kendi kritik zarını atıyor.
		if target_enemy.has_method("take_damage"):
			var is_crit: bool = _roll_ability_crit()
			BalanceLogScript.tag(&"s:assasin_dash")
			target_enemy.call("take_damage", _apply_ability_crit(total_damage, is_crit), is_crit)

		hit_enemies.append(target_enemy)
		assasin_dash_hits += 1

		## DÜZELTME (kullanıcı isteği: "her bir yaratığa vurduğunda vuruş ses
		## efekti ve bıçak kesme efekti çıksın") - eskiden sadece mor bir
		## piksel patlaması (hit_flash) vardı, gerçek bir bıçak kesme
		## sprite'ı ve ses hiç yoktu. Artık bıçağın normal savuruş efektiyle
		## (fx_assasin_slash.tscn) AYNI sahne + rastgele bir kesme sesi her
		## isabette çalınıyor, katılımcılara da broadcast ediliyor.
		_spawn_assasin_ult_cut_fx(target_pos, dash_dir)

		# Vuruşlar arası bekleme: saldırı hızının 3 katı tempo (sıçrayış süresi düşülerek).
		await get_tree().create_timer(maxf(0.01, hit_interval - lunge_time)).timeout

	## DÜZELTME (kullanıcı bildirimi: "1 kere bi yaratığa doğru saldırdı sonra
	## yerinde hareketsiz bir gölge şeklinde kaldı"): burada eskiden sadece
	## "skill_timer = 0.0" yapılıyordu - ama _process_skill()'in en başındaki
	## "if skill_timer <= 0: return" kontrolü YÜZÜNDEN bu değer tam sıfıra
	## eşitlenince bir daha ASLA işlenmiyordu (fonksiyon her karede hemen en
	## başta çıkıyordu, "active" -> "cooldown" geçişini yapan ve
	## _end_skill_effects()'i çağıran koda hiç ulaşamıyordu). Sonuç: skill_
	## state sonsuza dek "active" + skill_timer sonsuza dek 0 olarak KİLİTLİ
	## kalıyordu - is_assasin_dashing hiç false'a dönmediği için karakter
	## hareketsiz kalıyor (bkz. _physics_process hareket kilidi), modulate de
	## hiç sıfırlanmadığı için karanlık "gölge" tonunda takılı kalıyordu.
	## Artık _cancel_active_skill_early() (Şovalye'nin kendini
	## erken iptal etmesiyle AYNI, doğrulanmış yardımcı fonksiyon) çağrılıyor -
	## bu doğrudan _end_skill_effects()'i (modulate/is_assasin_dashing/dash FX
	## sıfırlaması dahil) çalıştırıp state'i "cooldown"a alıyor, yarış
	## koşuluna hiç düşmüyor.
	##
	## DÜZELTME (kullanıcı isteği: "ultisini kullanıp yaratıklara vurduktan
	## sonra kullandığı konuma geri dönsün") - vuruş zinciri karakteri
	## haritada rastgele bir yere sürüklüyordu, ulti bitince oyuncu orada
	## kalıyordu. Zincir bitince (düşman bulunamadı/max_hits/ölüm) cast
	## noktasına (origin_pos) aynı lunge-tween ile kısa bir dönüş yapılır -
	## ölmüşse veya sahneden ayrıldıysa bu adım atlanır.
	if is_inside_tree() and not is_dead and global_position != origin_pos:
		var return_tween := create_tween()
		return_tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		_assasin_spawn_shadow_trail(global_position, origin_pos) ## dönüş sıçrayışı da hücumun parçası - izi olur
		_spawn_assasin_dash_step_fx(global_position, origin_pos, ASSASIN_DASH_LUNGE_TIME)
		return_tween.tween_method(func(p: Vector2): global_position = p, global_position, origin_pos, ASSASIN_DASH_LUNGE_TIME)
		await return_tween.finished
		if is_inside_tree() and not is_dead:
			_spawn_assasin_dash_blink_fx(global_position, false)
	if death_camera and is_instance_valid(death_camera):
		death_camera.position_smoothing_enabled = _dash_cam_was_smoothing
		death_camera.position_smoothing_speed = _dash_cam_prev_speed
	_cancel_active_skill3_early()


## Gölge Hücumu hedef seçimi: Assasin'in cast noktasındaki (origin_pos) KENDİ görüş alanında (sis elipsi + duvar/ağaç ışını;
## takım arkadaşlarının görüşü SAYILMAZ - kullanıcı isteği 2026-10-16), canlı ve bu turda henüz vurulmamış en yakın yaratık.
## Kaynak cast noktası, karakterin o anki konumu DEĞİL: sıçradıkça görüş kaysaydı zincir haritada yürürdü (eski "haritadaki her
## yaratığa vuruyor" hatası). Görünmez hayalet ("untargetable", can_target ile AYNI kural) hedef alınmaz.
func _assasin_dash_pick_target(origin_pos: Vector2, hit_enemies: Array[Node]) -> Node2D:
	var target_enemy: Node2D = null
	var min_dist: float = INF
	var tree: SceneTree = get_tree()
	var reach: float = VisionFogScript.current_radius(tree) * VisionFogScript.VISION_WIDTH_SCALE
	for e: Node in EnemyQueryScript.candidates(tree, origin_pos, reach):
		if not is_instance_valid(e) or not (e is Node2D):
			continue
		if e in hit_enemies:
			continue
		if e.get("is_dead") == true:
			continue
		if e.has_meta(&"untargetable"):
			continue
		if not VisionFogScript.own_vision_contains(tree, origin_pos, (e as Node2D).global_position):
			continue
		var dist: float = origin_pos.distance_to((e as Node2D).global_position)
		if dist < min_dist:
			min_dist = dist
			target_enemy = e as Node2D
	return target_enemy


func _skill_haste() -> void:
	skill_speed_multiplier = 1.7
	modulate = Color(0.6, 0.9, 1.0, 1.0)
	_spawn_burst(Color(0.4, 0.9, 1.0))
	
	if FxBuyucuFastfireScene:
		var fx := FxBuyucuFastfireScene.instantiate() as Node2D
		add_child(fx)
	_broadcast_skill_scene("res://scenes/fx_buyucu_fastfire.tscn")


const OAKLEY_HEAL_INSTANT_PERCENT := 0.15
const OAKLEY_HEAL_TAIL_PERCENT := 0.05 ## per second, for _skill_duration (6s) via heal_regen_bonus
const OAKLEY_HEAL_RANGE := 300.0


## Oakley: instant heal to self + nearest ally in range, then both keep healing
## %5/sec of their OWN max health for the rest of the 6s active window (see
## SKILL_TIMING) - heal_regen_bonus expiring is handled generically by
## _end_skill_effects(), same mechanism Şifacı's heal already uses.
func _skill_heal_aura() -> void:
	## Kullanıcı isteği: "bütün yetenekler kritik vuruş yapabilir ... can ve
	## kalkan verme de dahil bunlar pozitif olarak artacak".
	var heal_amount: float = _apply_ability_crit(max_health * OAKLEY_HEAL_INSTANT_PERCENT, _roll_ability_crit())
	health = min(max_health, health + heal_amount)
	health_changed.emit(health, max_health)
	_spawn_floating_text("%d" % int(round(heal_amount)), Color(0.4, 0.9, 0.45), true)
	heal_regen_bonus = max_health * OAKLEY_HEAL_TAIL_PERCENT

	var ally: Node2D = _nearest_ally_in_range(OAKLEY_HEAL_RANGE)
	if ally and is_instance_valid(ally) and "max_health" in ally:
		var ally_heal: float = _apply_ability_crit(ally.max_health * OAKLEY_HEAL_INSTANT_PERCENT, _roll_ability_crit())
		## Eskiden doğrudan ally.heal(): uzak oyuncuda SADECE kozmetik kuklayı iyileştiriyordu - bkz. _apply_heal_to_ally.
		_apply_heal_to_ally(ally, ally_heal)
		if ally.has_method("set_temp_heal_regen"):
			ally.set_temp_heal_regen(ally.max_health * OAKLEY_HEAL_TAIL_PERCENT, _skill_duration, self, OAKLEY_HEAL_RANGE)

	_spawn_burst(Color(0.3, 1.0, 0.5))
	
	if FxOykuHealScene:
		var fx := FxOykuHealScene.instantiate() as Node2D
		add_child(fx)
	_broadcast_skill_scene("res://scenes/fx_oyku_heal.tscn")


## DÜZELTME (kullanıcı isteği: "Oakleyin pasifi silinecek ve Q su bundan sonra
## pasifi olacak") - Çiçek artık bir Q/skill yeteneği DEĞİL, tamamen otomatik
## bir pasif (bkz. _process_oakley_passive/_spawn_oakley_flower_auto,
## yukarıda) - eski 2-yük/18sn şarj sistemi (OAKLEY_FLOWER_MAX_CHARGES/
## oakley_flower_charges/_try_oakley_flower) ve Q girdisi tamamen kaldırıldı.
## Oakley: Sarmaşıklar yeteneği (TEMEL/E, skill2 id 10 - _skill_kalkan_
## yenileme() tarafından yönlendiriliyor, bkz. o fonksiyonun üstündeki not).
## 3 sarmaşık oluşturur - HER biri kendi hedefini yakındaki yaratıklardan
## RASTGELE seçer (bkz. oakley_vine.gd _pick_new_target), 3'ü de en yakın
## AYNI yaratığa kilitlenip "sıraya girmez". DÜZELTME (kullanıcı isteği:
## "senkronize et, diğer oyuncular da öyle görmeli") - necro pet'lerle
## BİREBİR AYNI görev ayrımı (bkz. _broadcast_necro_pet_spawn): burada SADECE
## spawn/despawn yayınlanır, sarmaşığın KENDİSİ konum/hedef durumunu kendi
## _process'inde periyodik olarak yayınlar (bkz. oakley_vine.gd
## _broadcast_network_state).
const OAKLEY_VINES_COUNT := 3
var _oakley_vine_id_counter: int = 0

func _skill_oakley_vines() -> void:
	## Yetenek evrimleri (madde 348): sayı / hasar / sabitleme / yavaşlatma / zayıflık sarmaşığa setup ile gider (sadece gerçek kopya kullanır).
	var vine_count: int = OAKLEY_VINES_COUNT
	var vine_evo: Dictionary = {}
	if not skill_evolutions.is_empty():
		if has_evo("oakley_e3"):
			vine_count = EVO_OAKLEY_E_VINE_COUNT
		if has_evo("oakley_e2"):
			vine_evo["damage_ratio"] = EVO_OAKLEY_E_DAMAGE_RATIO
		if has_evo("oakley_e4"):
			vine_evo["root_duration"] = EVO_OAKLEY_E_ROOT_DURATION
			vine_evo["boss_slow"] = EVO_OAKLEY_E_BOSS_SLOW
		if has_evo("oakley_ef"):
			vine_evo["vuln"] = EVO_OAKLEY_E_VULN
	var vine_damaged: Dictionary = {} ## madde 861: bu kullanımın sarmaşıkları paylaşır, hedef başına tek hasar
	for i in range(vine_count):
		var vine := Node2D.new()
		vine.set_script(preload("res://scripts/oakley_vine.gd"))
		## Üç sarmaşık farklı noktalardan (120 derece arayla) çıkar - aynı noktada üst üste görünmesinler (bkz. oakley_vine.gd _pick_new_target).
		## DÜZELTME (2026-09-25, test_oakley_three_vines_pick_three_different_targets ile bulundu): konum add_child'dan
		## ÖNCE atanır - sarmaşığın _ready'si ilk hedefini seçiyor; eskiden o an konum henüz (0,0) = DÜNYA MERKEZİ idi,
		## harita merkezine yakın bir yaratık varsa sarmaşık Oakley'nin yanındakine değil ona kilitleniyordu.
		## (current_scene kökü dönüşümsüz: ağaca girmeden verilen konum = dünya konumu.)
		LimboScript.own(vine, LimboScript.local_peer()) ## ruh hâli (madde 438): sahibi menüdeyken donsun (limbo.gd)
		vine.position = global_position + preload("res://scripts/oakley_vine.gd").CASTER_FEET_OFFSET 				+ Vector2.RIGHT.rotated(float(i) * TAU / float(vine_count) + 0.5) * 16.0
		get_tree().current_scene.add_child(vine)
		vine.call("setup", damage_bonus, vine_evo, vine_damaged)
		if NetworkManager.is_multiplayer_active:
			_oakley_vine_id_counter += 1
			var vine_id: String = "%d_%d" % [multiplayer.get_unique_id(), _oakley_vine_id_counter]
			vine.network_instance_id = vine_id
			NetworkManager.broadcast_oakley_vine_spawn.rpc(multiplayer.get_unique_id(), vine_id)
			vine.tree_exiting.connect(func() -> void:
				if NetworkManager.is_multiplayer_active:
					NetworkManager.broadcast_oakley_vine_despawn.rpc(multiplayer.get_unique_id(), vine_id)
			)
	## Genel yeşil CPUParticles patlaması (_spawn_burst) kaldırıldı: üç sarmaşığın ayak dibinden fışkırması (vine_emerge,
	## oakley_vine.gd) zaten kullanım anını gösteriyor ve pixel dilinde (kullanıcı isteği 2026-09-25).
	_play_skill_sfx("oakley_vines")


## Oakley: Arı Sürüsü (Q, skill id 33). İKİNCİ TASARIM (kullanıcı isteği 2026-09-25): sabit alan yerine Oakley'yi takip eden
## minik arılar yaklaşan yaratıkları sokup zehirler ve geri iter - bütün mantık/görsel fx_oakley_bee_guard.gd'de. Sahne
## _play_and_broadcast_skill_fx ile hem burada hem diğer oyunculardaki kuklada kurulur; hedef/hasar sadece bu (kaster)
## kopyada (yaratık üstünde sokma efekti yok).
const FxOakleyBeeGuardScene := preload("res://scenes/fx_oakley_bee_guard.tscn")

func _skill_oakley_bee_swarm() -> void:
	for c in get_children():
		if c is OakleyBeeGuard and not c.is_queued_for_deletion():
			c.queue_free() ## (bekleme süresi 20 > süre 10 - normalde olmaz, yine de iki sürü üst üste binmesin)
	## Yetenek evrimleri (madde 348): props kasterde ve uzak kuklada aynı (halka/süre görseli); evrimsiz oyuncuda boş -> eski sabitler.
	var props: Dictionary = {}
	if not skill_evolutions.is_empty():
		props = {
			"duration": float(_skill_timing_for(33).get("duration", OakleyBeeGuard.DURATION)),
			"range_mult": EVO_OAKLEY_Q_RANGE_MULT if has_evo("oakley_q3") else 1.0,
			"sting_interval": EVO_OAKLEY_Q_STING_INTERVAL if has_evo("oakley_q2") else OakleyBeeGuard.STING_INTERVAL,
			"flower_dust": has_evo("oakley_q4"),
			"plague": has_evo("oakley_qf"),
		}
	_play_and_broadcast_skill_fx(FxOakleyBeeGuardScene, props)


## ---------- Oakley R: HAYAT AĞACI (skill3 id 39, madde 266) ----------
## Kullanıcı: "oakleyin ultisini komple değiştirmeyi düşünüyorum" -> madde 265 prototipleri -> "ağacın sarmaşık efekti C olsun.
## ağaç ve aurası %30 büyüsün... ağaç olarak da C olsun". Bütün mantık/görsel oakley_tree.gd'de (gerçek kopya burada, diğer
## oyuncularda "oakley_tree" yayınıyla kozmetik kopya). Oakley eğilip (pickup_<yön> klibi, CharAnim.ACTION_PREFIXES) tohumu
## önüne eker: sağ/sol/yukarı bakarken o yönde, aşağı bakarken sağ yanına (aşağıya ekilen ağacın tacı Oakley'yi örterdi).
const OAKLEY_TREE_PLANT_OFFSET := {
	"right": Vector2(34.0, -14.0), "left": Vector2(-34.0, -14.0), "up": Vector2(0.0, -36.0), "down": Vector2(34.0, -14.0),
}

func _skill_oakley_tree() -> void:
	var feet: Vector2 = global_position + Vector2(0.0, OakleyTree.PLAYER_FEET_OFFSET)
	var plant: Vector2 = feet + Vector2(OAKLEY_TREE_PLANT_OFFSET.get(facing, Vector2(34.0, -14.0)))
	if GameManager.is_position_blocked_by_walls(plant):
		plant = feet
	## Yetenek evrimleri (madde 348): süre/alan/meyve/çiçek/diriliş gerçek kopyaya, süre + alan (görsel) kozmetik kopyalara da gider.
	var tree_evo: Dictionary = {}
	var tree_vfx: Dictionary = {}
	if not skill_evolutions.is_empty():
		tree_evo["dur"] = float(_skill3_timing_for(39).get("duration", OakleyTree.DURATION))
		if has_evo("oakley_r1"):
			tree_evo["zone"] = EVO_OAKLEY_R_ZONE_MULT
		if has_evo("oakley_r2"):
			tree_evo["fruit"] = EVO_OAKLEY_R_FRUIT_MULT
			tree_evo["flowers"] = EVO_OAKLEY_R_FLOWER_COUNT
		if has_evo("oakley_rf"):
			tree_evo["revive"] = true
		tree_vfx = {"dur": tree_evo["dur"], "zone": float(tree_evo.get("zone", 1.0))}
	OakleyTree.spawn(get_tree().current_scene, plant, self, tree_evo)
	if NetworkManager.is_multiplayer_active:
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "oakley_tree", plant, tree_vfx)
	if is_instance_valid(anim):
		var clip: String = CharAnim.pick(anim.sprite_frames, ["pickup_" + facing])
		if clip != "":
			_play_action_anim(clip)
	_play_skill_sfx("oakley_bond")


## Kadim Diriliş (Oakley R finali, madde 348): Hayat Ağacı'nın gölgesindeki yere düşmüş (is_downed) DOST anında kalkar. Ağaç kasterin
## istemcisinde çalışır, dost kendi istemcisinde yatar -> güvenilir "oakley_revive" yayını; alıcı receive_oakley_revive ile _complete_revive()
## (kurtarıcı kanalı beklemeden, %50 can; diriltme hakkı zaten düşerken rezerve edilmişti). Gönderilirse true.
func oakley_tree_revive_ally(ally: Node2D) -> bool:
	if not NetworkManager.is_multiplayer_active or not is_instance_valid(ally) or ally.get("is_downed") != true:
		return false
	var pid: int = int(ally.get("peer_id"))
	if pid <= 0:
		return false
	NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "oakley_revive", ally.global_position, {"target": pid})
	return true


## "oakley_revive" yayınının hedefi bu makinenin oyuncusuysa (network_manager.gd): yerde yatıyorsa anında kalkar.
func receive_oakley_revive() -> void:
	if is_downed:
		_complete_revive()


## Oakley çiçeğini verilen noktaya bırakır (pasifin zamanlayıcısı + Hayat Ağacı solarken 3 çiçek). bond_from: kısa "sihirli
## bağ" efektinin çıktığı nokta. Ağ yayını ("oakley_flower_spawn"/"oakley_flower_bond") aynı.
func _spawn_oakley_flower_at(drop_pos: Vector2, bond_from: Vector2) -> void:
	_oakley_flower_id_counter += 1
	var flower_id: String = "%d_%d" % [multiplayer.get_unique_id() if multiplayer.has_multiplayer_peer() else 0, _oakley_flower_id_counter]
	var flower := Node2D.new()
	flower.set_script(preload("res://scripts/oakley_flower.gd"))
	LimboScript.own(flower, LimboScript.local_peer()) ## ruh hâli (madde 438): sahibi menüdeyken donsun (limbo.gd)
	get_tree().current_scene.add_child(flower)
	flower.global_position = drop_pos
	flower.call("setup", damage_bonus, flower_id, heal_power_mult())
	var bond := Node2D.new()
	bond.set_script(preload("res://scripts/fx_oakley_flower_bond.gd"))
	get_tree().current_scene.add_child(bond)
	bond.call("setup", bond_from, drop_pos)
	if NetworkManager.is_multiplayer_active:
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "oakley_flower_spawn", drop_pos, {
			"caster_damage_bonus": damage_bonus,
			"caster_heal_mult": heal_power_mult(),
			"flower_id": flower_id
		})
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "oakley_flower_bond", bond_from, {
			"end_pos": drop_pos
		})


## ---------- ESKİ Oakley R: Koruyucu Büyü (id 39'du; 2026-10-18'den beri R'ye BAĞLI DEĞİL, Hayat Ağacı geldi - madde 266) ----------
## Kod/ağ yolu (sync_oakley_bond_buff, yaprak bariyeri görseli, testleri) olduğu gibi duruyor, sadece hiçbir tuşa bağlı değil.
## Kullanıcı isteği: "Yeni R yeteneği ise canı en az olan arkadaşına koruyucu
## bir büyü yapar bu büyü 8 saniye boyunca aktif kalır ve kişi her hasar
## aldığında oakley'in saldırı gücünün %10'u kadar can yeniler ve aynı
## şekilde her hasar aldığında oakley'in saldırı gücünün %5'i kadar kalkan
## yeniler ayrıca dost birey bu esnada %20 hasar azaltma kazanır. Eğer canı
## en az olan kişi oakleyse bu büyüyü kendisine yapar. Canı en az olan
## önceliklidir. (60 saniye bekleme süresi)"
## GÜNCEL DEĞERLER (sonraki kullanıcı düzeltmeleri): süre 8 -> 10 saniye ("10 saniye
## sürmesi gerek, 8'i ilk istekte ben yazmıştım", 2026-09-20); can/kalkan oranları 2 kat
## (0.20 / 0.10). Hasar azaltma %20 ve 60sn bekleme değişmedi.
##
## ÇALIŞMA MANTIĞI (tek kayıt - açıklama metni characters.gd DEFS[2] "skill3_desc",
## testi tests/test_oakley_abilities.gd):
##  1. R'ye basınca ULTİ tarifesiyle kalkan bedeli ödenir (bkz. _activate_skill3 use_ulti_tier),
##     60sn bekleme başlar (skill3_state "active" süresi = buff süresi, bkz. SKILL3_TIMING[39]).
##  2. Hedef: OAKLEY_BOND_RANGE (400) içindeki gerçek oyuncular (peer_id'liler; evcil hayvan/
##     yaratık DEĞİL) + kendisi arasında health/max_health ORANI en düşük olan; ölü/yere
##     düşmüş olanlar hariç. Eşitlikte/kimse yoksa Oakley kendisidir.
##  3. Buff süresi boyunca HEDEF her hasar aldığında (kalkan hasarı tamamen yutsa bile),
##     take_damage() içinde ham hasardan ÖNCE: hasar %20 azalır, hedef Oakley'nin (cast
##     anındaki) saldırı gücünün %20'si kadar can (maks canı aşmadan) ve %10'u kadar
##     kalkan (sadece kalkan kapasitesi varsa) yeniler.
##  4. Buff hedefin KENDİ istemcisinde işler (bkz. network_manager.gd sync_oakley_bond_buff);
##     süre dolunca (oakley_bond_timer) tüm alanlar sıfırlanır. Oakley ölse/skill3 bitse de
##     buff kendi süresini tamamlar (skill3'ten bağımsız zamanlayıcı).
##
## Heal/kalkan miktarları CAST ANINDA Oakley'nin o anki saldırı gücünden
## SABİTLENİR (flower/arı sürüsünün "caster_damage_bonus" anlık görüntüsüyle
## AYNI desen) - böylece hedef başka bir peer'sa bile her isabet için
## Oakley'nin GÜNCEL statlarına ağ üzerinden erişmeye gerek kalmaz, hedef
## kendi take_damage()'ında tamamen yerel olarak uygular (bkz. aşağıdaki
## oakley_bond_* alanları/take_damage() içindeki kullanım).
const OAKLEY_BOND_RANGE := 400.0 ## bkz. PALADIN_BARRIER_BREAK_RANGE ile aynı mertebe
## Buff süresi (sn) - SKILL3_TIMING[39]["duration"] da bu sabiti kullanır, açıklama metni "10sn".
const OAKLEY_BOND_DURATION := 10.0
## Kullanıcı isteği: "oakleyin ultisinin saldırı gücü oranlarını 2 kat arttır" - can 0.10 ->
## 0.20, kalkan 0.05 -> 0.10 (hasar azaltma bir saldırı gücü oranı DEĞİL, aşağıda aynen %20).
## Metin karşılığı: characters.gd DEFS[2] "skill3_desc" (ikisi birlikte güncellenmeli).
const OAKLEY_BOND_HEAL_RATIO := 0.20
const OAKLEY_BOND_SHIELD_RATIO := 0.10
const OAKLEY_BOND_DAMAGE_REDUCTION := 0.20

## Bu oyuncu ŞU AN birinin Koruyucu Büyü hedefiyse (kendi büyüsü de dahil)
## dolu olan alanlar - take_damage() bunları okur, _process_oakley_bond
## süresini işler.
var oakley_bond_active: bool = false
var oakley_bond_heal_per_hit: float = 0.0
var oakley_bond_shield_per_hit: float = 0.0
var oakley_bond_damage_reduction: float = 0.0
var oakley_bond_timer: float = 0.0


func _skill_oakley_bond() -> void:
	var target: Node2D = _oakley_lowest_hp_bond_target(OAKLEY_BOND_RANGE)
	if not target:
		return
	var heal_per_hit: float = damage_bonus * OAKLEY_BOND_HEAL_RATIO
	var shield_per_hit: float = damage_bonus * OAKLEY_BOND_SHIELD_RATIO
	_apply_oakley_bond_to_target(target, heal_per_hit, shield_per_hit, OAKLEY_BOND_DAMAGE_REDUCTION, OAKLEY_BOND_DURATION)
	## Kullanım anı: Oakley'nin ayak altında altın mühür + yükselen yaprak girdabı (kullanıcı isteği 2026-09-25, pixel
	## yeniden tasarım). Eskiden Melek'le paylaşılan dalga ışını + genel yeşil parçacık patlaması vardı; büyünün KİME
	## gittiği hedefin üstünde açılan yaprak mührüyle (fx_oakley_leaf_barrier.gd "open") zaten görünüyor.
	_play_and_broadcast_skill_fx(FxOakleyWardCastScene)
	_play_skill_sfx("oakley_bond")


## "Canı en az olan önceliklidir" - kendisi DAHİL (bkz. kullanıcı isteği:
## "Eğer canı en az olan kişi oakleyse bu büyüyü kendisine yapar"), oran
## bazlı (health/max_health), downed/dead olanlar hariç (downed iken health/
## max_health GERÇEK can yerine diriltme oranını taşır - bkz. get_revive_
## progress_ratio üstündeki yorum, bu yüzden burada anlamsız/yanıltıcı
## olurdu). Sadece gerçek oyuncular (peer_id'si olanlar) hedeflenir, evcil
## hayvanlar/yaratıklar DEĞİL - _apply_oakley_bond_to_target zaten sadece
## self ya da peer_id'li bir hedefle çalışabiliyor.
func _oakley_lowest_hp_bond_target(max_range: float) -> Node2D:
	var best: Node2D = null
	var best_ratio: float = INF
	if not is_dead and not is_downed and max_health > 0.0:
		best = self
		best_ratio = health / max_health
	for ally in get_tree().get_nodes_in_group("player_ally"):
		if not is_instance_valid(ally) or not ("max_health" in ally) or not ("health" in ally):
			continue
		if not ("peer_id" in ally):
			continue
		if ally.get("is_dead") == true or ally.get("is_downed") == true:
			continue
		if float(ally.get("max_health")) <= 0.0:
			continue
		if global_position.distance_to(ally.global_position) > max_range:
			continue
		var ratio: float = float(ally.get("health")) / float(ally.get("max_health"))
		if ratio < best_ratio:
			best = ally
			best_ratio = ratio
	return best


## Hedef kendisiyse doğrudan yerel alanlara yazar; başka bir peer'sa (bkz.
## _apply_damage_redirect_to_ally ile AYNI desen, network_manager.gd
## sync_damage_redirect_buff) hedefin KENDİ istemcisine RPC ile iletir - o
## istemci kendi take_damage()'ında tamamen yerel olarak uygular.
func _apply_oakley_bond_to_target(target: Node2D, heal_per_hit: float, shield_per_hit: float, reduction: float, duration: float) -> void:
	if target == self:
		oakley_bond_active = true
		oakley_bond_heal_per_hit = heal_per_hit
		oakley_bond_shield_per_hit = shield_per_hit
		oakley_bond_damage_reduction = reduction
		oakley_bond_timer = duration
		ensure_oakley_leaf_barrier()
		return
	if not is_instance_valid(target) or not ("peer_id" in target):
		return
	var target_peer_id: int = int(target.get("peer_id"))
	if target_peer_id <= 0 or not NetworkManager.is_multiplayer_active:
		return
	NetworkManager.sync_oakley_bond_buff.rpc(target_peer_id, heal_per_hit, shield_per_hit, reduction, duration)
	NetworkManager.report_support(target_peer_id, duration) ## destek sayacı (balans kaydı, NetworkManager.report_support)


## Büyüyü ALAN kişinin (bu oyuncu) etrafında yeşil yaprak bariyeri görseli (kullanıcı isteği, bkz. fx_oakley_leaf_barrier.gd) - Oakley
## kendine yaptıysa _apply_oakley_bond_to_target'ten, başka bir oyuncu hedefse network_manager.gd sync_oakley_bond_buff'tan çağrılır.
## Diğer oyuncular bu kişinin bayrağını main.gd extra["oakley_bond"] ile görür (remote_player.gd aynı sahneyi doğurur).
var _oakley_leaf_fx: Node = null

func ensure_oakley_leaf_barrier() -> void:
	if is_instance_valid(_oakley_leaf_fx):
		return
	_oakley_leaf_fx = FxOakleyLeafBarrierScene.instantiate()
	add_child(_oakley_leaf_fx)


func _process_oakley_bond(delta: float) -> void:
	if not oakley_bond_active:
		return
	oakley_bond_timer -= delta
	if oakley_bond_timer <= 0.0:
		oakley_bond_active = false
		oakley_bond_heal_per_hit = 0.0
		oakley_bond_shield_per_hit = 0.0
		oakley_bond_damage_reduction = 0.0


## Çiçek alındığında 2sn boyunca azalarak kaybolan geçici hareket hızı
## bonusu (bkz. oakley_flower.gd _pick_up -> apply_temp_speed_boost). Genel/
## karaktersiz bir yardımcı - şu an SADECE Çiçek kullanıyor ama isim/kapsam
## başka bir gelecek yetenek için de kullanılabilir bırakıldı.
var _temp_speed_boost_percent: float = 0.0
var _temp_speed_boost_timer: float = 0.0
var _temp_speed_boost_initial_duration: float = 0.0
## false = süre boyunca SABİT (Elara Q, 2026-09-25), true = lineer azalarak (Oakley Çiçeği).
var _temp_speed_boost_decays: bool = true

func apply_temp_speed_boost(percent: float, duration: float, decays: bool = true) -> void:
	_temp_speed_boost_percent = percent
	_temp_speed_boost_timer = duration
	_temp_speed_boost_initial_duration = duration
	_temp_speed_boost_decays = decays


func _current_temp_speed_boost() -> float:
	## Ruhani Yetenek "Taktiksel": ışınlanmadan sonra 3sn sabit +%30 hareket hızı (bkz. spirit_speed_bonus).
	if _temp_speed_boost_timer <= 0.0 or _temp_speed_boost_initial_duration <= 0.0:
		return spirit_speed_bonus
	if not _temp_speed_boost_decays:
		return spirit_speed_bonus + _temp_speed_boost_percent
	## Kullanıcı isteği: "2 saniyeliğine alan kişiye azalarak kaybolacak
	## şekilde %25 hareket hızı kazandırır" - lineer olarak sıfıra iniyor.
	return spirit_speed_bonus + _temp_speed_boost_percent * (_temp_speed_boost_timer / _temp_speed_boost_initial_duration)


func _process_temp_speed_boost(delta: float) -> void:
	if _temp_speed_boost_timer > 0.0:
		_temp_speed_boost_timer = max(0.0, _temp_speed_boost_timer - delta)


## Şovalye Adam VE Melek: TEMEL yetenek (skill2 id 10) - 6 saniye boyunca az
## miktarda kalkan yeniler, gerçek regen miktarı _process_kalkan_yenileme()'de
## tikle hesaplanır (bkz. skill2_duration = 6.0, SKILL2_TIMING). İkisi de
## GERÇEK Kalkan Yenileme kullanıyor, sadece bekleme süreleri farklı (bkz.
## _skill2_timing_for).
## DÜZELTME (kullanıcı isteği: "Oakley yeni yetenekleri", sonra "Oakley ve
## Melek aynı karakter değil, Melek'e dokunma") - Oakley AYNI id'yi (10)
## paylaşıyor ama onun TEMEL'i artık Sarmaşıklar (bkz. _skill_oakley_vines) -
## bu fonksiyona hâlâ Oakley için de girilir (match skill2_id: 10:
## _skill_kalkan_yenileme() hiç değişmedi), o yüzden en başta ayrılıp asıl
## Kalkan Yenileme mantığı (aşağısı) Şovalye VE Melek'te çalışıyor, SADECE
## Oakley'de Sarmaşıklar'a yönleniyor.
func _skill_kalkan_yenileme() -> void:
	if GameManager.selected_char_id == 2:
		_skill_oakley_vines()
		return
	## (Şovalye Adam'ın Kalkan Yenileme + Kışkırtma'sı 2026-09-25'ten beri kendi Q'su - bkz. _skill_sovalye_taunt.)
	is_kalkan_yenileme_active = true
	_oakley_e_tick_timer = 0.0
	## DÜZELTME (#25): eskiden yanlışlıkla _lowest_health_ally_in_range()
	## kullanıyordu (can bazlı) - bu bir KALKAN yenileme yeteneği, hedefi
	## kalkanı en az olan (bkz. _lowest_shield_ally_in_range) müttefik olmalı.
	## Evrim "Sarsılmaz Bağ": kalkan verme menzili %50 fazla (bağ kurulunca menzil hiç kontrol edilmez - tik'e bkz.).
	_oakley_e_ally_target = _lowest_shield_ally_in_range(OAKLEY_E_RANGE * (EVO_MELEK_RANGE_MULT if has_evo("melek_e4") else 1.0))
	_melek_shield_ally_aura_on = false
	if _oakley_e_ally_target and is_instance_valid(_oakley_e_ally_target):
		## Bağ (madde 212): kuruluşun kendisi haleden dosta koşan parlak baş; dalga paketleri tiklerde.
		_set_ally_aura(_oakley_e_ally_target, "shield", true)
		_melek_shield_ally_aura_on = true
	## Madde 212: Melek'in halesi bağ renginde (sesi + ilk tikin kristali fx_melek_halo'da); eski parçacık/sahne sadece Melek
	## olmayan (pratikte hiç ulaşmayan) yol için kaldı.
	if GameManager.selected_char_id == 10:
		stop_self_aura_fx("shield") ## önceki kullanımdan kalmış olabilir
		_ally_aura_fx["shield"] = _play_and_broadcast_skill_fx(FxMelekHaloScene, {"aura_type": "shield"})
		return
	_spawn_burst(Color(0.3, 0.6, 1.0))
	if FxKalkanYenilemeScene:
		var fx := FxKalkanYenilemeScene.instantiate() as Node2D
		add_child(fx)
	_broadcast_skill_scene("res://scenes/fx_kalkan_yenileme.tscn")



## Matthew TEMEL (Vahşi Hız, skill2 id 21) - "kendine ve tilkisine 10 saniye
## boyunca %40 saldırı hızı ve %15 hareket hızı kazandırır." DÜZELTME
## (kullanıcı bildirimi: "matthewin E yeteneği kendinde işlemiyor ve onda
## efektler çalışmıyor") - kök neden: characters.gd'de tanımlanan bu yetenek
## (id 21) _activate_skill2()'nin eşleme tablosunda HİÇ yoktu, yani E'ye
## basılınca sadece skill2_state/timer makinesi çalışıyor ama gerçekte HİÇBİR
## fonksiyon tetiklenmiyordu. Tilki (player_pet.gd _get_speed_mult/
## _get_attack_speed_mult) zaten is_skill2_active()+get_skill2_id()==21'i
## KENDİ BAŞINA dinlediği için hiç etkilenmemişti - eksik olan SADECE
## Matthew'in kendi silahlarına/hareketine uygulanan kısımdı.
const MATTHEW_HASTE_ATTACK_SPEED_MULT := 1.4 ## %40 daha hızlı saldırı
const MATTHEW_HASTE_MOVE_SPEED_MULT := 1.15 ## %15 daha hızlı hareket


## Vahşi Hız bonusu (0.15 = %15): kind "move"/"attack". Evrim "Vahşi Koşu" %30/%50 yapar. for_fox: tilkinin payı - "Tilki
## Ruhu" evrimiyle 2 katı (player_pet.gd _get_speed_mult/_get_attack_speed_mult buradan okur - iki taraf aynı sayıyı kullanır).
func matthew_haste_bonus(kind: String, for_fox: bool = false) -> float:
	var fast: bool = has_evo("matthew_e1")
	var bonus: float
	if kind == "move":
		bonus = EVO_MATTHEW_HASTE_MOVE if fast else MATTHEW_HASTE_MOVE_SPEED_MULT - 1.0
	else:
		bonus = EVO_MATTHEW_HASTE_ATTACK if fast else MATTHEW_HASTE_ATTACK_SPEED_MULT - 1.0
	if for_fox and has_evo("matthew_e3"):
		bonus *= 2.0
	return bonus


## Evrim "Sersemleten Isırık": Vahşi Hız aktifken tilkinin saldırıları (normal + Tilki Hücumu) 1 sn sersemletir.
func matthew_fox_stun_time() -> float:
	if has_evo("matthew_e4") and is_skill2_active() and get_skill2_id() == 21:
		return EVO_MATTHEW_FOX_STUN_TIME
	return 0.0

func _skill_matthew_haste() -> void:
	skill2_speed_multiplier = 1.0 + matthew_haste_bonus("move")
	for w in owned_weapon_nodes:
		if not is_instance_valid(w):
			continue
		if "fire_rate_multiplier" in w:
			w.fire_rate_multiplier = 1.0 / (1.0 + matthew_haste_bonus("attack"))
	_spawn_burst(Color(1.0, 0.75, 0.15))
	## Kullanıcı isteği (2026-09-23): "ses efekti de ekle matthewin skilleri için tüm" - Vahşi Hız'ın hiç
	## aktivasyon sesi yoktu (bkz. tools/gen_matthew_sounds.py snd_matthew_haste).
	_play_networked_sound("res://assets/audio/matthew_haste.wav", randf_range(0.97, 1.05), -6.0)


## Matthew YENİ Q (Tilki Hücumu, skill id 43, kullanıcı isteği 2026-09-22): "tilkisini anında dashlı bir
## şekilde yakınına ışınlayıp Matthew'in yakınındaki en fazla 6 düşmana dash saldırısı atarak %110 saldırı
## gücü kadar hasar verip onları Matthewdan uzağa iter." Eski Feda Kalkanı (id 9) Q'nun yerini bıraktı, R'ye
## taşındı (bkz. _skill_shield_dome/_activate_skill3()); Vahşi Hız (id 21) E'de DEĞİŞMEDEN kaldı. Tilki yoksa
## _activate_skill() başındaki "YARATIK YOK" kontrolü yetenek hiç tetiklenmeden çıkar (bkz. orada).
## BUG DÜZELTMESİ (kullanıcı bildirimi 2026-09-23: "tilkisinin hızlı bir şekilde 6 düşmana dash atıp onlara
## vurarak geriye itmesini sağlamıyor") - eski sürüm tilkiyi SADECE Matthew'in yanına ışınlıyordu, gerçek
## hasar/itme Matthew'in KENDİ konumu merkezli anlık bir alan etkisiydi - tilki hiçbir düşmana GÖRÜNÜR
## şekilde dash ATMIYORDU, sadece bir patlama FX'i oynuyordu. Artık _matthew_fox_dash_sequence() tilkiyi
## SIRAYLA her hedefin yanına hızla ışınlayıp (gerçek "dash" hareketi) orada vurup itiyor - aşağıya bkz.
const MATTHEW_FOX_STRIKE_DAMAGE_RATIO := 1.10 ## %110 saldırı gücü
const MATTHEW_FOX_STRIKE_RADIUS := 150.0 ## "yakınındaki" - Melek'in Kutsal Korku'suyla (fear) aynı büyüklük mertebesi
const MATTHEW_FOX_STRIKE_MAX_TARGETS := 6
## Kullanıcı bildirimi (2026-09-27): "yaratıkları matthewdan uzağa itmiyor iyi oranda uzağa itmesi gerekiyordu" - eskiden
## 260 HIZ (apply_knockback_force, sönümle ~24 px). Artık MESAFE (px, enemy.gd apply_skill_push): Matthew'dan dışa doğru.
const MATTHEW_FOX_STRIKE_PUSH_DISTANCE := 120.0
## Dash'in kendisi (hareket süresi) player_pet.gd DASH_HOP_TIME'da - hem gerçek tilki hem kozmetik kopya
## AYNI değeri kullansın diye TEK yerde. Bu, her isabetten sonra tilkinin hedefin dibinde kısacık durduğu an:
## vuruşun "oturması" için (hepsi art arda akıp gitseydi isabetler hissedilmiyordu). 6 hedef * (0.09 + 0.07)
## ≈ en fazla ~1sn.
const MATTHEW_FOX_HIT_PAUSE := 0.07
const PlayerPetScript := preload("res://scripts/player_pet.gd")
const FxMatthewFoxStrikeScene := preload("res://scenes/fx_matthew_fox_strike.tscn")
const FxMatthewClawSlashScene := preload("res://scenes/fx_matthew_claw_slash.tscn")


func _skill_matthew_fox_strike() -> void:
	if not (_matthew_pet_alive and _matthew_pet and is_instance_valid(_matthew_pet)):
		return ## _activate_skill() zaten "YARATIK YOK" ile burayı hiç çağırmaz - çift güvenlik.
	## DÜZELTME (kullanıcı bildirimi 2026-09-23: "hala çok iğrenç") - kök neden: burada AYRICA
	## _spawn_burst() çağrılıyordu, o genel amaçlı bir yardımcı (bkz. tanımı) - Godot'un düz CPUParticles2D'si
	## (pixel ızgarasına oturmayan, rastgele boyutlu/pozisyonlu kare parçacıklar) + iki tane draw_arc() tabanlı
	## YUMUŞAK/anti-aliased halka (fx_ring.gd) çiziyor. Bu, TAM O ANDA aynı yerde oynayan GERÇEKTEN pixel-art
	## fx_matthew_fox_strike.gd (PixelDraw tabanlı pençe izi+toz+parlama) ile ÜST ÜSTE biniyordu - ekranda iki
	## farklı görsel dilin (biri pixel, biri pürüzsüz parçacık/halka) çakışması "iğrenç" görünümün asıl
	## kaynağıydı. _spawn_burst çok karakter/yetenek tarafından paylaşılan genel bir yardımcı olduğu için
	## KENDİSİ değiştirilmedi - Matthew'in Q'su için çağrısı kaldırıldı, fx_matthew_fox_strike.gd zaten
	## kendi başına yeterli/tutarlı bir aktivasyon efekti.
	_play_and_broadcast_skill_fx(FxMatthewFoxStrikeScene)
	## Hedefler artık TEK SEFERDE değil, sekansın her adımında _matthew_fox_next_target() ile seçiliyor -
	## bkz. oradaki not. Menzilde düşman yoksa da sekans çalışır, tilki sadece Matthew'in yanına atılır.
	_matthew_fox_dash_sequence()


## Tilki Hücumu'nun hedef uygunluğu - BUG DÜZELTMESİ (kullanıcı bildirimi 2026-09-23: "matthewin Q su görüş
## alanında olduğu sürece yaratıklara ulaşabilmeli, yakınımda kimse yoksa vurmuyor"): eskiden Matthew'e ya da
## tilkiye MATTHEW_FOX_STRIKE_RADIUS (150px) içindeki düşmanlar sayılıyordu - görüş alanı (vision_fog.gd
## VISION_RADIUS 250 x VISION_WIDTH_SCALE 1.4 elips) bundan çok daha geniş olduğu için ekranda net görünen
## düşmanlar "yakında kimse yok" sayılıyordu. Artık ölçü Matthew'in KENDİ görüş elipsi (sisle AYNI formül,
## normalized_distance) + VisionFog.can_target (duvar arkası/sisteki düşman seçilmez - diğer hedef seçen
## yeteneklerle aynı kural). Tilkiye yakınlık da hâlâ yeterli (eski düzeltme korunuyor).
func _matthew_fox_target_ok(e: Node) -> bool:
	if not is_instance_valid(e) or e.get("is_dead") == true or not (e is Node2D) or not e.has_method("take_damage"):
		return false
	if not VisionFogScript.can_target(e):
		return false
	var ep: Vector2 = (e as Node2D).global_position
	## Gece görüş elipsi daralıyor (bkz. vision_fog.gd current_radius / atmosphere_math.gd) - sisle AYNI yarıçap.
	if VisionFogScript.normalized_distance(ep - global_position, VisionFogScript.current_radius(get_tree()), VisionFogScript.VISION_WIDTH_SCALE) <= 1.0:
		return true
	return is_instance_valid(_matthew_pet) and _matthew_pet.global_position.distance_to(ep) <= MATTHEW_FOX_STRIKE_RADIUS


## Sıradaki hedef: henüz vurulmamış uygun düşmanlardan MATTHEW'E o an en yakını (kullanıcı isteği 2026-09-27: "matthewa
## güncel olarak en yakın yaratıklarda odaklanması gerekiyor bu vuruşların" - eskiden tilkinin o anki konumuna en yakını
## seçiliyordu, tilki itilen yaratığın peşinden uzaklaşıp Matthew'i saran yaratıkları atlıyordu). BUG DÜZELTMESİ
## ("6 kişiye kadar vurmalı ama vurmuyor bazen"): eskiden 6 hedef en başta bir kez seçiliyordu - biri dash
## sırasında ölürse (başka oyuncu/silah öldürdü) ya da önceki vuruşun itmesiyle uzaklaşırsa o vuruş hakkı
## sessizce boşa gidiyordu. Artık her adımda yeniden seçiliyor, ölen hedefin yerine bir sonraki geçiyor.
func _matthew_fox_next_target(already_hit: Dictionary) -> Node2D:
	var from: Vector2 = global_position
	var best: Node2D = null
	var best_d: float = INF
	for e: Node in get_tree().get_nodes_in_group("enemies"):
		if already_hit.has(e.get_instance_id()) or not _matthew_fox_target_ok(e):
			continue
		var d: float = from.distance_squared_to((e as Node2D).global_position)
		if d < best_d:
			best_d = d
			best = e as Node2D
	return best


## Tilki Hücumu'nun asıl sekansı (bkz. yukarıdaki BUG DÜZELTMESİ notu). _skill_matthew_fox_strike() bunu
## await'lemeden düz bir ifade olarak çağırır - GDScript'te bu, _activate_skill()'in geri kalanını
## BLOKLAMADAN arka planda devam eden bir coroutine başlatmak için güvenlidir.
## Kullanıcı isteği (2026-09-23): "tilki dash atarken arkasında dash çizgisi olmalı ve tilkinin arkasında
## kendi görüntüsü gibi parça parça izler olmalı. vurduğu anda da gerçekten hasar verdiği hissedilmeli" -
## önceki sürüm tilkiyi hedefler arasında IŞINLIYORDU (görünür hareket yoktu, izler ışınlanma anında hepsi
## birden statik olarak beliriyordu). Artık ritim: tilki hedefe GERÇEKTEN atılır (player_pet.gd dash_to -
## hareket + arkasında hız çizgileri + yol boyunca kendi karesinin sönen kopyaları) -> VARDIĞI anda vuruş
## (hasar/itme + darbe patlaması + darbe sesi) -> hedefin dibinde kısacık durur -> sıradakine atılır.
func _matthew_fox_dash_sequence() -> void:
	if not _matthew_fox_can_dash():
		return
	## Tilkinin KENDİ normal takip/savaş yapay zekası bu sekansla ÇAKIŞMASIN diye askıya alınır (bkz.
	## player_pet.gd begin_dash_strike - _matthew_shield_form ile AYNI "askıya al" deseni).
	_matthew_pet.call("begin_dash_strike")
	## Evrimler: "Keskin Dişler" hasar +%30, "Sürü Avı" (Q finali) 6 -> 10 hedef.
	var hit_damage: float = damage_bonus * MATTHEW_FOX_STRIKE_DAMAGE_RATIO * (EVO_MATTHEW_Q_DAMAGE_MULT if has_evo("matthew_q3") else 1.0)
	var max_targets: int = EVO_MATTHEW_Q_TARGETS if has_evo("matthew_qf") else MATTHEW_FOX_STRIKE_MAX_TARGETS
	var already_hit: Dictionary = {} ## instance_id -> true (hem vurulanlar hem dash sırasında kaybedilenler)
	var hits: int = 0
	## Sonsuz döngü koruması: her deneme ya bir vuruş sayar ya da bir hedefi already_hit'e ekler, yine de bir tavan.
	var attempts: int = 0
	while hits < max_targets and attempts < max_targets * 3:
		attempts += 1
		if not _matthew_fox_can_dash():
			_matthew_fox_end_dash() ## Sekans ortasında tilki kaybolursa/feda edilirse sessizce dur.
			return
		var e: Node2D = _matthew_fox_next_target(already_hit)
		if e == null:
			break
		already_hit[e.get_instance_id()] = true
		## Hedefin tilkiye bakan tarafına, yakın dövüş mesafesine atılır.
		var approach_dir: Vector2 = _matthew_pet.global_position - e.global_position
		if approach_dir.length() < 1.0:
			approach_dir = -_facing_to_vector(facing)
		approach_dir = approach_dir.normalized()
		_matthew_pet.call("dash_to", e.global_position + approach_dir * 26.0)
		await get_tree().create_timer(PlayerPetScript.DASH_HOP_TIME).timeout
		if not _matthew_fox_can_dash():
			_matthew_fox_end_dash()
			return
		if not is_instance_valid(e) or e.get("is_dead") == true or not e.has_method("take_damage"):
			continue
		var is_crit: bool = _roll_ability_crit()
		BalanceLogScript.tag(&"s:matthew_tilki_hucumu")
		e.call("take_damage", _apply_ability_crit(hit_damage, is_crit), is_crit, 0.0, true)
		hits += 1
		## Kullanıcı isteği (2026-09-28, yetenek evrimleri): "artık düşmanları geri itmiyor" - itme "Savuran Pençe" evrimiyle.
		if has_evo("matthew_q1") and e.has_method("apply_skill_push"):
			var away_dir: Vector2 = e.global_position - global_position
			if away_dir.length() < 1.0:
				away_dir = -approach_dir if approach_dir != Vector2.ZERO else _facing_to_vector(facing)
			e.call("apply_skill_push", away_dir.normalized(), MATTHEW_FOX_STRIKE_PUSH_DISTANCE)
		var fox_stun: float = matthew_fox_stun_time()
		if fox_stun > 0.0 and e.has_method("apply_stun"):
			e.call("apply_stun", fox_stun)
		_spawn_matthew_claw_hit_fx(e.global_position, -approach_dir)
		## Her isabetin kendi kısa/darbeli sesi (bkz. tools/gen_matthew_sounds.py snd_matthew_fox_impact).
		_play_networked_sound("res://assets/audio/matthew_fox_impact.wav", randf_range(0.92, 1.12), -3.0)
		await get_tree().create_timer(MATTHEW_FOX_HIT_PAUSE).timeout
	## Son olarak (hedef hiç yoksa doğrudan) Matthew'in yanına geri atılır, sonra normal yapay zekaya döner.
	if not _matthew_fox_can_dash():
		_matthew_fox_end_dash()
		return
	_matthew_pet.call("dash_to", global_position + _facing_to_vector(facing) * 26.0)
	await get_tree().create_timer(PlayerPetScript.DASH_HOP_TIME).timeout
	_matthew_fox_end_dash()


func _matthew_fox_can_dash() -> bool:
	return _matthew_pet_alive and _matthew_pet != null and is_instance_valid(_matthew_pet) \
		and _matthew_pet.get("_matthew_shield_form") != true and _matthew_pet.get("is_dead") != true


## Sekans erken bitse bile (tilki feda edildi vb.) askıdaki yapay zeka MUTLAKA geri açılmalı - yoksa feda
## formu bitince tilki _dash_strike_active'te sonsuza dek donuk kalırdı. Feda formu sırasında çağrılması
## zararsız (_physics_process önce _matthew_shield_form'a bakıyor).
func _matthew_fox_end_dash() -> void:
	if _matthew_pet and is_instance_valid(_matthew_pet) and _matthew_pet.has_method("end_dash_strike"):
		_matthew_pet.call("end_dash_strike")


## Q'nun her dash isabetinde dünya konumunda pençe FX'i - player_pet.gd _spawn_slash_fx'in kullandığı AYNI
## fx_matthew_claw_slash.tscn/"muzzle_flash" broadcast deseni (bkz. _spawn_world_explosion_fx ile AYNI
## dünya-konumlu tek seferlik FX yayını) - _play_and_broadcast_skill_fx KULLANILAMAZ çünkü o kasterin
## (Matthew'in) konumuna sabit, buradaki her isabet FARKLI bir dünya konumunda (hedefin yanında) oluyor.
func _spawn_matthew_claw_hit_fx(pos: Vector2, dir: Vector2) -> void:
	var fx: Node2D = FxMatthewClawSlashScene.instantiate() as Node2D
	get_tree().current_scene.add_child(fx)
	fx.global_position = pos
	fx.rotation = dir.angle()
	if NetworkManager.is_multiplayer_active:
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "muzzle_flash", pos, {
			"scene_path": FxMatthewClawSlashScene.resource_path,
			"rotation": fx.rotation,
		})


## ============================================================== MATTHEW REWORK: ŞİMŞEK KİTİ (2026-10-12, madde 98)
## Kullanıcı: "Q bundan sonra köpeğiyle değil kendi şimşek gücüyle alakalı ... Artık köpek yok ama dosyalarını silme ... yeni pasif ...
## yeni E ... yeni ulti: şuanki ile aynı fakat Q'nun ve pasifin çalışmasını önlemeyecek, kalkan yıldırım temalı". Sayılar, formüller
## ve sprite sayfaları scripts/matthew_lightning.gd'de (remote_player.gd ile PAYLAŞILIR). Yukarıdaki köpek sekansı
## (_skill_matthew_fox_strike / _matthew_fox_dash_sequence) ve Vahşi Hız (_skill_matthew_haste) artık çağrılmıyor - köpek geri
## gelirse diye yerinde bırakıldı.
## Ağ (MP iki-yer kuralı): şimşek / isabet / dönüşüm / patlama = _evo_world_fx ("hitscan_impact", sahne yolu); kalkan çağırma
## şimşeği = _play_and_broadcast_skill_fx; SÜREKLİ durumlar (top formu, güçlenmiş iz, kalkan parıltısı) = main.gd extra["mt"]
## (matthew_net_state) -> remote_player.gd _apply_matthew_net_state aynı sahneleri/betikleri kurar.
const FxMatthewBoltScene := preload("res://scenes/fx_matthew_bolt.tscn")
const FxMatthewSparkScene := preload("res://scenes/fx_matthew_spark.tscn")
const FxMatthewSparkRingScene := preload("res://scenes/fx_matthew_spark_ring.tscn")
const FxMatthewFormBurstScene := preload("res://scenes/fx_matthew_form_burst.tscn")
const FxMatthewShieldCastScene := preload("res://scenes/fx_matthew_shield_cast.tscn")
const FxMatthewNovaScene := preload("res://scenes/fx_matthew_nova.tscn")
const FxMatthewBallScene := preload("res://scenes/fx_matthew_ball.tscn")
const MatthewTrailScript := preload("res://scripts/fx_matthew_trail.gd")
const MATTHEW_HIT_SOUND := "res://assets/audio/matthew_fox_impact.wav"

var _matthew_momentum: float = 0.0 ## pasif hız birikimi (0..MOMENTUM_MAX): hareket hızına canlı, saldırı hızına tam yüzdeyle işler
var _matthew_move_percent: int = 0 ## TOPLAM hareket hızı bonusu (%, tam sayı; tüm kaynaklar) - saldırı hızına her %1 = %0,5 (her değişimde _apply_weapon_bonuses)
var _matthew_trail: Node = null
var _matthew_trail_scan_timer: float = 0.0
var _matthew_ball_active: bool = false
var _matthew_ball_fx: Node2D = null
var _matthew_ball_cooldowns: Dictionary = {} ## yaratık instance_id -> yeniden vurulabilmesine kalan sn
var _matthew_ball_speed_stacks: Array = [] ## madde 787 2. tur: topun her isabetinin hız yığını (kalan sn; bkz. MatthewLightning.add_ball_speed_stack)
var _matthew_hit_sfx_msec: int = 0
var _matthew_burst_until_msec: int = 0 ## patlama parıltısının bittiği an (Time.get_ticks_msec)
var _matthew_ult_charge: float = 0.0 ## madde 787: R açıkken gidilen yoldan biriken patlama payı (SG oranı, TAVANSIZ; 1,0 = +%100)
var _matthew_ult_last_pos: Vector2 = Vector2.ZERO ## şarj için önceki karenin konumu - patlamanın SG payını büyütür


func _is_matthew() -> bool:
	return GameManager.selected_char_id == MatthewLightning.CHAR_ID


## Saldırı aralığı çarpanına pasifin payı (bkz. _attack_interval_mult_uncapped): TOPLAM hareket hızı bonusunun her %1'i = %0,5 saldırı hızı.
func _matthew_momentum_fire_mult() -> float:
	return MatthewLightning.fire_interval_mult(_matthew_move_percent)


## Toplam hareket hızı bonusu (%): etkin hız / taban hız - 1, her kaynaktan (pasif birikimi, kart, eşya, ruhani, evrim, yetenek çarpanları); negatif olamaz.
func get_move_speed_bonus_percent() -> float:
	return maxf(0.0, (get_effective_move_speed() / maxf(speed, 1.0) - 1.0) * 100.0)


## Her karede (Matthew): toplam hareket hızı bonusunun tam yüzdesi değiştiyse silahlara yeniden uygula (yalnız tam yüzde değişince - _apply_weapon_bonuses ağır).
func _matthew_refresh_move_percent() -> void:
	var pct: int = int(floor(get_move_speed_bonus_percent() + 0.0001))
	if pct == _matthew_move_percent:
		return
	_matthew_move_percent = pct
	_apply_weapon_bonuses()


func _matthew_enemy_ok(e: Node) -> bool:
	return is_instance_valid(e) and e is Node2D and e.get("is_dead") != true and e.has_method("take_damage") and VisionFogScript.can_target(e)


func _matthew_enemy_radius(e: Node) -> float:
	return float(e._body_radius) if "_body_radius" in e else 20.0


## Çok yaratığa aynı karede değince ses yığılmasın (yerelde ve yayında aynı kapı).
func _matthew_hit_sound(pitch: float, volume_db: float) -> void:
	var now: int = Time.get_ticks_msec()
	if now - _matthew_hit_sfx_msec < 70:
		return
	_matthew_hit_sfx_msec = now
	_play_networked_sound(MATTHEW_HIT_SOUND, pitch, volume_db)


## Her fizik karesinde, is_downed/is_dead erken dönüşlerinden ÖNCE (Vampir/Shaman ile aynı sebep): ölürken/düşerken top formunu
## kapatır, izi keser, silah çekilme animasyonunu ilerletir.
func _process_matthew_form(delta: float) -> void:
	if not _is_matthew():
		return
	if is_dead or is_downed:
		if _matthew_ball_active:
			if skill2_state == "active" and get_skill2_id() == MatthewLightning.E_SKILL_ID:
				_end_skill2_effects()
				skill2_state = "cooldown"
				skill2_timer = _skill2_cooldown
				skill2_total_elapsed = _skill2_duration
			else:
				_end_matthew_ball()
		_matthew_momentum = MatthewLightning.step_momentum(_matthew_momentum, false, delta)
		_matthew_refresh_move_percent()
		if is_instance_valid(_matthew_trail):
			_matthew_trail.set("level", 0)
		_matthew_update_glow()
	_process_vampir_weapon_pull(delta)


## ---------- Pasif: Yıldırım Hızı (hayattayken her fizik karesi - bkz. _passive_matthew) ----------
func _process_matthew_lightning(delta: float) -> void:
	## Q atılışı (tween, velocity 0) da hareket sayılır: birikim sürer, hayalet izi açık kalır (madde 781).
	var moving: bool = velocity.length() > MatthewLightning.MOVING_SPEED or _matthew_q_dashing
	_matthew_momentum = MatthewLightning.step_momentum(_matthew_momentum, moving, delta)
	## R şarjı (madde 787, 2. tur): ulti (Plazma Yükü) açıkken GİDİLEN YOL tavansız birikir - gerçek yer değiştirmeden (Q atılışı tween'i
	## ve E topu da sayılır; ışınlanma ve Cadı süpürgesinde yolcu olarak taşınmak sayılmaz). r1 "Yüksek Gerilim" x1,5.
	if matthew_dome_active and cadi_ride_host_peer == 0:
		_matthew_ult_charge += MatthewLightning.charge_gain(global_position.distance_to(_matthew_ult_last_pos), has_evo("matthew_r1"))
	_matthew_ult_last_pos = global_position
	_matthew_refresh_move_percent()
	if not is_instance_valid(_matthew_trail):
		_matthew_trail = Node2D.new()
		_matthew_trail.set_script(MatthewTrailScript)
		add_child(_matthew_trail)
	_matthew_trail.set("level", MatthewLightning.trail_level(_matthew_momentum, moving))
	_matthew_trail.set("intensity", _matthew_momentum / MatthewLightning.MOMENTUM_MAX)
	_matthew_trail_scan(delta)
	_process_matthew_ball(delta)
	_matthew_update_glow()


## Güçlenmiş iz (tam hız): HAYALET İZİNE (kopyaların gövde ortaları, madde 781 - kullanıcı seçimi) değen yaratık 1 sn sersemler + %80 AP,
## aynı yaratık 3 sn'de bir. Kare başı değil, 0,1 sn'de bir;
## izin sınır kutusu için tek EnemyQuery sorgusu (her karede "enemies" taraması yok).
func _matthew_trail_scan(delta: float) -> void:
	_matthew_trail_scan_timer -= delta
	if _matthew_trail_scan_timer > 0.0 or not is_instance_valid(_matthew_trail):
		return
	_matthew_trail_scan_timer = MatthewLightning.TRAIL_SCAN_INTERVAL
	var pts: PackedVector2Array = _matthew_trail.call("live_points")
	if pts.is_empty():
		return
	var lo: Vector2 = pts[0]
	var hi: Vector2 = pts[0]
	for p: Vector2 in pts:
		lo = lo.min(p)
		hi = hi.max(p)
	var center: Vector2 = (lo + hi) * 0.5
	for e: Node in EnemyQueryScript.candidates(get_tree(), center, center.distance_to(hi) + MatthewLightning.TRAIL_HIT_RADIUS + 48.0):
		if not _matthew_enemy_ok(e):
			continue
		var ep: Vector2 = (e as Node2D).global_position
		var reach: float = _matthew_enemy_radius(e) + MatthewLightning.TRAIL_HIT_RADIUS
		var touching: bool = false
		for p: Vector2 in pts:
			if p.distance_squared_to(ep) <= reach * reach:
				touching = true
				break
		if not touching or not _evo_hit_ready(e, "mtrail", MatthewLightning.TRAIL_HIT_INTERVAL):
			continue
		var is_crit: bool = _roll_ability_crit()
		BalanceLogScript.tag(&"s:matthew_yildirim_izi")
		e.call("take_damage", _apply_ability_crit(damage_bonus * MatthewLightning.TRAIL_DAMAGE_RATIO, is_crit), is_crit, 0.0, true)
		if e.has_method("apply_stun"):
			BalanceLogScript.on_cc("s:matthew_yildirim_izi", "stun", e, MatthewLightning.TRAIL_STUN)
			e.call("apply_stun", MatthewLightning.TRAIL_STUN) ## bosslar sersemlemez (enemy.gd apply_stun), sadece hasar alır
		_evo_world_fx(FxMatthewSparkScene, ep + Vector2(0.0, -8.0), 0.0, 0.0, "mt_trail_fx", 0.08)
		_matthew_hit_sound(randf_range(1.3, 1.5), -9.0)


## ---------- Q: Şimşek Hücumu (id 43) ----------
## madde 781 (kullanıcı 2026-11-17: "matthew Q yeteneğini kullandığında elektrik atmak yerine kendisi hızlı bir şekilde giderek vurup ana
## konumuna geri dönmeli. bu esnada pasifinin hız çizgileri de görünmeli" + seçimler: "sırayla hepsine, sonra dön", "atılırken hasar almasın").
## Hedef kuralı eskisi gibi (görüşteki en yakın 6 yaratık, Fırtına Zinciri ile 10; her adımda yeniden seçilir; %110 AP; q1 itme, q3 hasar).
## Fark: Matthew her hedefin yanına Q_DASH_SPEED ile ATILIR (run_<yön> pozu), punch_<yön> klibiyle (kullanıcının yumruk sayfası,
## assets/characters/matthew/sheets/punch.png - strike_ KAZMA sallama klibi, ona dokunulmadı) vurur, son hedeften sonra cast noktasına
## döner. Arama HER ZAMAN cast noktasından (origin) ölçülür - Assasin Gölge Hücumu'ndaki "zincir haritada yürür" hatası olmasın.
## Atılış boyunca: dokunulmaz (take_damage), hareket girdisi + yetenek tuşları kilitli, pasif "hareket ediyor" sayılır (hayalet izi
## ölçülen hızdan uzar - fx_matthew_trail.gd). Ağ: konum durum paketiyle, klip ADI cur_anim ile gider; isabet kıvılcımı _evo_world_fx.
var _matthew_q_dashing: bool = false
var _matthew_q_pose: String = "" ## o an zorlanan klip ("run_<yön>" atılış / "punch_<yön>" vuruş)
var _matthew_q_cam: Array = [] ## [yumuşatma açık mıydı, eski hız] - atılış boyunca kamera yumuşar (Assasin R ile aynı neden)
var _matthew_q_glow_end_msec: int = 0 ## atılış bitince sarı parıltının söndüğü an (bkz. _matthew_glow_level)


func _skill_matthew_lightning_strike() -> void:
	if _matthew_q_dashing:
		return
	_matthew_dash_sequence()


func is_matthew_q_dashing() -> bool:
	return _matthew_q_dashing


## Sıradaki hedef: cast noktasındaki (origin) KENDİ görüş elipsinde (sisle aynı formül + VisionFog.can_target), henüz vurulmamış,
## origin'e en yakın yaratık.
func _matthew_q_next_target(origin: Vector2, already_hit: Dictionary) -> Node2D:
	var r: float = VisionFogScript.current_radius(get_tree())
	var best: Node2D = null
	var best_d: float = INF
	for e: Node in get_tree().get_nodes_in_group("enemies"):
		if already_hit.has(e.get_instance_id()) or not _matthew_enemy_ok(e):
			continue
		var ep: Vector2 = (e as Node2D).global_position
		if VisionFogScript.normalized_distance(ep - origin, r, VisionFogScript.VISION_WIDTH_SCALE) > 1.0:
			continue
		var d: float = origin.distance_squared_to(ep)
		if d < best_d:
			best_d = d
			best = e as Node2D
	return best


func _matthew_q_alive() -> bool:
	return is_inside_tree() and not is_dead and not is_downed


func _matthew_dash_sequence() -> void:
	var hit_damage: float = damage_bonus * MATTHEW_FOX_STRIKE_DAMAGE_RATIO * (EVO_MATTHEW_Q_DAMAGE_MULT if has_evo("matthew_q3") else 1.0)
	var max_targets: int = EVO_MATTHEW_Q_TARGETS if has_evo("matthew_qf") else MATTHEW_FOX_STRIKE_MAX_TARGETS
	var origin: Vector2 = global_position
	var already_hit: Dictionary = {}
	var e: Node2D = _matthew_q_next_target(origin, already_hit)
	if e == null:
		_spawn_floating_text("HEDEF YOK", Color(1.0, 0.9, 0.4))
		return
	_matthew_q_begin()
	var hits: int = 0
	while e != null and hits < max_targets and _matthew_q_alive():
		already_hit[e.get_instance_id()] = true
		await _matthew_q_move_to(_matthew_q_stop_point(e))
		if not _matthew_q_alive():
			break
		if is_instance_valid(e) and e.get("is_dead") != true:
			_matthew_q_strike(e, hit_damage)
			hits += 1
			await get_tree().create_timer(MatthewLightning.Q_STRIKE_TIME).timeout
			if not _matthew_q_alive():
				break
		e = _matthew_q_next_target(origin, already_hit) if hits < max_targets else null
	if _matthew_q_alive() and global_position.distance_to(origin) > 1.0:
		await _matthew_q_move_to(origin)
	_matthew_q_end()


func _matthew_q_begin() -> void:
	_matthew_q_dashing = true
	_matthew_update_glow() ## sarı parıltı hemen (fizik karesini beklemeden)
	_matthew_q_pose = ""
	_matthew_q_cam = []
	if death_camera and is_instance_valid(death_camera):
		_matthew_q_cam = [death_camera.position_smoothing_enabled, death_camera.position_smoothing_speed]
		death_camera.position_smoothing_enabled = true
		death_camera.position_smoothing_speed = 10.0


func _matthew_q_end() -> void:
	_matthew_q_dashing = false
	_matthew_q_pose = ""
	_matthew_q_glow_end_msec = Time.get_ticks_msec() + MatthewLightning.Q_GLOW_FADE_MSEC
	if is_instance_valid(anim):
		anim.speed_scale = 1.0
	if _matthew_q_cam.size() == 2 and death_camera and is_instance_valid(death_camera):
		death_camera.position_smoothing_enabled = bool(_matthew_q_cam[0])
		death_camera.position_smoothing_speed = float(_matthew_q_cam[1])
	_matthew_q_cam = []


## Hedefin Matthew'e bakan yüzünde duruş noktası (gövde yarıçapı + pay); zaten yanındaysa yerinde kalır.
func _matthew_q_stop_point(e: Node2D) -> Vector2:
	var to_e: Vector2 = e.global_position - global_position
	var keep: float = _matthew_enemy_radius(e) + MatthewLightning.Q_STOP_GAP
	if to_e.length() <= keep:
		return global_position
	return e.global_position - to_e.normalized() * keep


## Yol duvara çarparsa (GameManager.is_position_blocked_by_walls) son serbest noktada durur.
func _matthew_q_clip(from: Vector2, to: Vector2) -> Vector2:
	var dist: float = from.distance_to(to)
	var steps: int = int(ceilf(dist / 6.0))
	var last: Vector2 = from
	for i in range(1, steps + 1):
		var p: Vector2 = from.lerp(to, float(i) / float(steps))
		if GameManager.is_position_blocked_by_walls(p):
			return last
		last = p
	return to


func _matthew_q_move_to(target: Vector2) -> void:
	var from: Vector2 = global_position
	var to: Vector2 = _matthew_q_clip(from, target)
	var dist: float = from.distance_to(to)
	if dist < 1.0:
		return
	var dir_name: String = CharAnim.dir_from_vector(to - from)
	facing = dir_name
	_matthew_q_pose = "run_" + dir_name
	var t: float = clampf(dist / MatthewLightning.Q_DASH_SPEED, MatthewLightning.Q_DASH_MIN_TIME, MatthewLightning.Q_DASH_MAX_TIME)
	var tw := create_tween()
	tw.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.set_trans(Tween.TRANS_QUAD)
	tw.set_ease(Tween.EASE_OUT)
	tw.tween_method(func(p: Vector2) -> void:
		if is_instance_valid(self):
			global_position = p
	, from, to, t)
	await tw.finished


func _matthew_q_strike(e: Node2D, hit_damage: float) -> void:
	var to_e: Vector2 = e.global_position - global_position
	var dir_name: String = CharAnim.dir_from_vector(to_e) if to_e.length() > 0.5 else facing
	facing = dir_name
	_matthew_q_pose = "punch_" + dir_name
	if is_instance_valid(anim) and anim.sprite_frames != null and anim.sprite_frames.has_animation(_matthew_q_pose):
		anim.play(_matthew_q_pose)
		anim.frame = 0
		anim.speed_scale = MatthewLightning.Q_STRIKE_ANIM_SPEED
	var is_crit: bool = _roll_ability_crit()
	BalanceLogScript.tag(&"s:matthew_simsek_hucumu")
	e.call("take_damage", _apply_ability_crit(hit_damage, is_crit), is_crit, 0.0, true)
	## Evrim q1: vurulan yaratık Matthew'dan uzağa itilir.
	if has_evo("matthew_q1") and e.has_method("apply_skill_push"):
		e.call("apply_skill_push", to_e.normalized() if to_e.length() > 1.0 else _facing_to_vector(facing), MATTHEW_FOX_STRIKE_PUSH_DISTANCE)
	_evo_world_fx(FxMatthewSparkScene, e.global_position + Vector2(0.0, -8.0))
	_play_networked_sound(MATTHEW_HIT_SOUND, randf_range(1.15, 1.4), -5.0)


## Animasyon güncellemesinden: atılış/vuruş klibi her şeyin önüne geçer.
func _play_matthew_q_pose() -> bool:
	if not _matthew_q_dashing or _matthew_q_pose == "" or anim.sprite_frames == null or not anim.sprite_frames.has_animation(_matthew_q_pose):
		return false
	var striking: bool = _matthew_q_pose.begins_with("punch_")
	if anim.animation != _matthew_q_pose:
		anim.play(_matthew_q_pose)
	anim.speed_scale = MatthewLightning.Q_STRIKE_ANIM_SPEED if striking else 2.0
	return true


## ---------- E: Elektrik Topu (id 50) ----------
func _skill_matthew_ball() -> void:
	_matthew_ball_active = true
	## Madde 787 2. tur: sabit %20 hız kalktı - hız yalnız çarptıkça gelir (_matthew_ball_speed_stacks).
	_matthew_ball_speed_stacks.clear()
	skill2_speed_multiplier = 1.0
	_matthew_ball_cooldowns.clear()
	## Silahlar Vampir yarasa formunun mekanizmasıyla içe çekilir ve susar (bkz. _vampir_weapons_absorbed); form bitince
	## _process_vampir_weapon_pull onları geri çıkarıp yeniden açar.
	_vampir_capture_weapon_offsets()
	_vampir_set_weapons_processing(false)
	if is_instance_valid(anim):
		anim.visible = false
	if is_instance_valid(_matthew_ball_fx):
		_matthew_ball_fx.queue_free()
	_matthew_ball_fx = FxMatthewBallScene.instantiate() as Node2D
	_matthew_ball_fx.set("big", has_evo("matthew_ef"))
	add_child(_matthew_ball_fx)
	## Dönüşüm patlaması karaktere bağlı (top sayfasıyla aynı piksel boyu) - diğer oyunculara da gider.
	_play_and_broadcast_skill_fx(FxMatthewFormBurstScene, {"position": MatthewLightning.BODY_CENTER})


func _end_matthew_ball() -> void:
	if not _matthew_ball_active:
		return
	_matthew_ball_active = false
	skill2_speed_multiplier = 1.0
	_matthew_ball_speed_stacks.clear()
	_matthew_ball_cooldowns.clear()
	if is_instance_valid(_matthew_ball_fx):
		_matthew_ball_fx.queue_free()
	_matthew_ball_fx = null
	if is_instance_valid(anim):
		anim.visible = true
	if not is_dead and is_inside_tree():
		_play_and_broadcast_skill_fx(FxMatthewFormBurstScene, {"position": MatthewLightning.BODY_CENTER})


## Gövde ortasının DÜNYA konumu (BODY_CENTER yerel koordinat - oyuncu kökü sahnede 0,5 ölçekli).
func _matthew_body_center() -> Vector2:
	return global_position + MatthewLightning.BODY_CENTER * global_scale


func _matthew_ball_radius() -> float:
	return MatthewLightning.BALL_REACH * (MatthewLightning.BALL_BIG_MULT if has_evo("matthew_ef") else 1.0)


## Temas: topun değdiği her yaratık %200 AP alıp fırlar (aynı yaratığa BALL_REHIT_INTERVAL'de bir).
func _process_matthew_ball(delta: float) -> void:
	if not _matthew_ball_active:
		return
	for id: int in _matthew_ball_cooldowns.keys():
		_matthew_ball_cooldowns[id] -= delta
		if _matthew_ball_cooldowns[id] <= 0.0:
			_matthew_ball_cooldowns.erase(id)
	## Çarpma hız yığınları (madde 787 2. tur): her isabet 1 sn +%5, süresi bitince düşer.
	MatthewLightning.step_ball_speed_stacks(_matthew_ball_speed_stacks, delta)
	skill2_speed_multiplier = MatthewLightning.ball_speed_mult(_matthew_ball_speed_stacks.size())
	if is_in_merchant_zone:
		return
	var center: Vector2 = _matthew_body_center()
	var ball_r: float = _matthew_ball_radius()
	var near: Array = EnemyQueryScript.candidates(get_tree(), center, ball_r + MatthewLightning.BALL_FLING_DISTANCE + 80.0)
	for e: Node in near:
		if not _matthew_enemy_ok(e):
			continue
		var reach: float = _matthew_enemy_radius(e) + ball_r
		if center.distance_squared_to((e as Node2D).global_position) > reach * reach:
			continue
		var id: int = e.get_instance_id()
		if _matthew_ball_cooldowns.has(id):
			continue
		_matthew_ball_cooldowns[id] = MatthewLightning.BALL_REHIT_INTERVAL
		_matthew_ball_hit(e as Node2D, near, center, ball_r)


## Topun (ve bilardoda çarpılan ikinci yaratığın) hasarı: %200 AP; e1 her 10 hareket hızı için +%1; e3 verilen hasarın %5'i can.
func _matthew_ball_damage(e: Node) -> void:
	var is_crit: bool = _roll_ability_crit()
	var dmg: float = _apply_ability_crit(damage_bonus * MatthewLightning.BALL_DAMAGE_RATIO
			* MatthewLightning.ball_damage_mult(get_effective_move_speed(), has_evo("matthew_e1")), is_crit)
	BalanceLogScript.tag(&"s:matthew_elektrik_topu")
	e.call("take_damage", dmg, is_crit, 0.0, true)
	if has_evo("matthew_e3"):
		heal(dmg * MatthewLightning.EVO_BALL_HEAL_RATIO, true, &"s:matthew_elektrik_topu")
	## Çarptıkça hızlanır (madde 787 2. tur): her isabet bir hız yığını (en çok 5 = %25; e4 "Aşırı Yük" 8 = %40). Bilardoda çarpılan
	## yaratık da sayılır; form bittiyse (gecikmeli zincir) eklenmez.
	if _matthew_ball_active:
		MatthewLightning.add_ball_speed_stack(_matthew_ball_speed_stacks,
				MatthewLightning.EVO_BALL_HIT_SPEED_MAX_STACKS if has_evo("matthew_e4") else MatthewLightning.BALL_HIT_SPEED_MAX_STACKS)
		skill2_speed_multiplier = MatthewLightning.ball_speed_mult(_matthew_ball_speed_stacks.size())


func _matthew_ball_hit(en: Node2D, near: Array, center: Vector2, ball_r: float) -> void:
	_matthew_ball_damage(en)
	var to_e: Vector2 = en.global_position - center
	var out_dir: Vector2 = to_e.normalized() if to_e.length() > 0.1 else _facing_to_vector(facing)
	## Fırlama yönü: topun gidiş yönü ağırlıklı, merkezden dışa doğru biraz açılır (tam öndeki ileri, sıyrılan yana gider).
	var dir: Vector2 = out_dir
	if velocity.length() > MatthewLightning.MOVING_SPEED:
		dir = (velocity.normalized() * 0.65 + out_dir * 0.35).normalized()
	_evo_world_fx(FxMatthewSparkRingScene, center + out_dir * ball_r, 0.0, 0.0, "mt_ball_fx", 0.05)
	_matthew_hit_sound(randf_range(0.8, 0.95), -4.0)
	if not en.has_method("apply_skill_push"):
		return
	## Bilardo (kullanıcı seçimi: "çarpan fırlar, çarptığı da yanar"): fırlayanın yolundaki İLK yaratık bulunur; fırlayan ona
	## vardığı anda (enemy.gd itme kinematiğiyle aynı süre) o da %200 AP alır ve itilir. Tek seviye - zincir uzamaz.
	var fling: float = MatthewLightning.BALL_FLING_DISTANCE * (0.4 if en.get("is_boss") == true else 1.0) ## enemy.gd SKILL_PUSH_BOSS_MULT
	var others: Array = []
	for o: Node in near:
		if o != en and _matthew_enemy_ok(o):
			others.append([(o as Node2D).global_position, _matthew_enemy_radius(o), o])
	var found: Array = MatthewLightning.first_on_path(en.global_position, dir, fling, _matthew_enemy_radius(en), others)
	en.call("apply_skill_push", dir, MatthewLightning.BALL_FLING_DISTANCE)
	if not found.is_empty():
		_matthew_ball_chain_hit(found[0] as Node2D, dir, MatthewLightning.push_travel_time(fling, float(found[1])))


func _matthew_ball_chain_hit(victim: Node2D, dir: Vector2, delay: float) -> void:
	if delay > 0.02:
		await get_tree().create_timer(delay).timeout
	if not is_inside_tree() or not is_instance_valid(victim) or victim.get("is_dead") == true:
		return
	## Çarpılan yaratık hemen ardından topa da değerse aynı anda iki kez yanmasın.
	if not _matthew_ball_cooldowns.has(victim.get_instance_id()):
		_matthew_ball_cooldowns[victim.get_instance_id()] = MatthewLightning.BALL_REHIT_INTERVAL
	_matthew_ball_damage(victim)
	if victim.has_method("apply_skill_push"):
		victim.call("apply_skill_push", dir, MatthewLightning.BALL_CHAIN_PUSH)
	_evo_world_fx(FxMatthewSparkRingScene, victim.global_position + Vector2(0.0, -8.0), 0.0, 0.0, "mt_ball_fx2", 0.05)
	_matthew_hit_sound(randf_range(0.95, 1.1), -5.0)


## ---------- R: Plazma Yükü (id 9) - madde 787: ulti açıkken sarı gözler + şimşekli gövde, şarjla plazma ----------
## Görünümün gücü = şarj (patlama şarjla büyür: "patlama hasarı yükseldikçe matthew daha da parıltılı").
func _matthew_update_glow() -> void:
	MatthewLightning.apply_glow(anim, _matthew_glow_level(), MatthewLightning.ult_visual(_matthew_ult_charge) if matthew_dome_active else -1.0)


## Q atılışı ya da patlama sonrası "aşırı yük" sarı parıltısı (madde 356/781) - hangisi büyükse. Ulti açıkken gövdeyi ulti görünümü
## (shader "ult"/"charge") çizer; bu seviye o sırada yalnız ağda/parametrede taşınır.
func _matthew_glow_level() -> float:
	var level: float = 0.0
	## Q atılışı boyunca sarı parıltı, bitince Q_GLOW_FADE_MSEC'te söner (madde 781 ek).
	if _matthew_q_dashing:
		level = maxf(level, MatthewLightning.Q_GLOW_LEVEL)
	elif _matthew_q_glow_end_msec > 0:
		var q_left: int = _matthew_q_glow_end_msec - Time.get_ticks_msec()
		if q_left <= 0:
			_matthew_q_glow_end_msec = 0
		else:
			level = maxf(level, MatthewLightning.Q_GLOW_LEVEL * float(q_left) / float(MatthewLightning.Q_GLOW_FADE_MSEC))
	if _matthew_burst_until_msec > 0:
		var left: int = _matthew_burst_until_msec - Time.get_ticks_msec()
		if left <= 0:
			_matthew_burst_until_msec = 0
		else:
			level = maxf(level, MatthewLightning.burst_glow_level(left))
	return level


## main.gd extra["mt"]: diğer oyunculardaki kuklanın kuracağı sürekli durumlar (bkz. matthew_lightning.gd pack_state).
func matthew_net_state() -> Array:
	var ball: int = 0
	if _matthew_ball_active:
		ball = 2 if has_evo("matthew_ef") else 1
	var glow: int = MatthewLightning.glow_step(_matthew_glow_level())
	var ult: int = MatthewLightning.ult_step(matthew_dome_active, MatthewLightning.ult_visual(_matthew_ult_charge))
	return MatthewLightning.pack_state(ball, MatthewLightning.is_empowered(_matthew_momentum) and not is_dead and not is_downed and not is_safe_zone_frozen(), glow, ult)


## player_pet.gd _physics_process'teki tilki hız çizgisi kontrolüyle BİREBİR
## AYNI desen (bkz. FxSpeedLineScene notu) - sadece Matthew'in KENDİ hızına/
## konumuna uygulanıyor. Kullanıcı bildirimi: "tilkisinde çıkıyor ama
## kendisine çıkmıyor".
func _process_matthew_speed_lines(delta: float) -> void:
	if not (is_skill2_active() and get_skill2_id() == 21):
		return
	if velocity.length() <= 20.0:
		return
	_matthew_speed_line_timer -= delta
	if _matthew_speed_line_timer <= 0.0:
		_matthew_speed_line_timer = 0.05
		_spawn_matthew_speed_line(velocity)


## DÜZELTME (kullanıcı bildirimi: "bazı karakterler ve yetenekleri
## multiplayerda çalışmıyor ve görünmüyor"): bu efekt eskiden SADECE
## Matthew'i oynayan istemcinin kendi ekranında görünüyordu - diğer
## istemcilere hiç yayınlanmıyordu (network_manager.gd'ye yeni "speed_line"
## vfx_type'ı eklendi, bkz. orada).
func _spawn_matthew_speed_line(dir: Vector2) -> void:
	_spawn_speed_line(dir, Color(1.0, 0.75, 0.15, 0.75))


## Kullanıcı isteği (2026-09-22, Elara'nın Sıvışma'sı: "arkasında hız çizgileri olsun") - Matthew'in hız
## çizgisiyle AYNI sahne/deseni PAYLAŞAN genel yardımcı, sadece renk parametreli (ikinci bir kopya YOK, bkz.
## CLAUDE.md "her istemci kendi kopyasını AYNI formülle hesaplar" ruhu - burada asıl paylaşılan şey konum/ağ
## yayını mantığı, renk her karakterin kendi FX'ine göre değişiyor).
func _spawn_speed_line(dir: Vector2, color: Color) -> void:
	if not FxSpeedLineScene:
		return
	var fx := FxSpeedLineScene.instantiate() as Node2D
	get_tree().current_scene.add_child(fx)
	var offset := Vector2(randf_range(-4.0, 4.0), randf_range(-6.0, 6.0))
	var spawn_pos: Vector2 = global_position + offset
	fx.global_position = spawn_pos
	fx.setup(dir, color)
	if NetworkManager.is_multiplayer_active:
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "speed_line", spawn_pos, {
			"scene_path": "res://scenes/fx_speed_line.tscn",
			"direction": dir,
			"color": color,
		})


const TALON_SLAM_STUN_DURATION := 3.0
const TALON_SLAM_RADIUS := 260.0

## #56 DÜZELTME (kullanıcı bildirimi: "talonun yetenekleri yanlış ziva
## yüzünden yetenekleri bozulmuş - asıl yetenekleri ultisi kendisini
## devleştiren birşeydi temel skili de yere vurup sersemletmeydi"):
## characters.gd Talon'u ULTİ (skill id 15, Devleşme) + TEMEL (skill2 id 8,
## Yer Sarsıntısı - tam olarak aşağıdaki _skill_berserk()) olarak
## TANIMLIYORDU, ama:
##   1) _activate_skill()'in eşleme tablosunda id 15 için HİÇ case yoktu -
##      Talon'un ultisi sessizce en alttaki varsayılana (_skill_heal(),
##      Oakley'nin Can Basma'sı) düşüyordu.
##   2) _skill_berserk() (Yer Sarsıntısı'nın GERÇEK kodu) yanlışlıkla
##      _activate_skill()'in (ULTİ) eşleme tablosunda "8:" olarak duruyordu -
##      ama Talon'un ULTİ id'si 15, TEMEL id'si 8 (characters.gd'ye bkz.) -
##      hiçbir karakterin "skill" (ulti) id'si 8 olmadığı için bu case zaten
##      hiç tetiklenmiyordu, ve gerçek TEMEL (_activate_skill2) tablosunda id
##      8 için hiçbir case YOKTU - yani E tuşuna basınca hiçbir şey olmuyordu.
## Artık _skill_berserk() _activate_skill2()'ye taşındı (bkz. o fonksiyon),
## SKILL_TIMING/SKILL2_TIMING de doğru id'lere göre düzeltildi.
## DÜZELTME (zırh kaldırıldı): eskiden zırh VE can %30 artardı, artık sadece
## can artıyor.
const TALON_DEVASA_STAT_BONUS_PERCENT := 0.30 ## can %30 artar
const TALON_DEVASA_SCALE_MULT := 2.0 ## boyut 2 katına çıkar
const TALON_DEVASA_AOE_MULT := 2.0 ## vuruş alanı (menzil DEĞİL) 2 katına çıkar
var _talon_devasa_health_bonus: float = 0.0
## main.gd extra["talon_giant"] bunu okuyup remote_player.gd'ye yayınlıyor ki
## Talon'un devleşme (2x boyut) görseli DİĞER oyunculara da yansısın (bkz.
## remote_player.gd update_extra_state_from_net -> _talon_giant_active).
var _talon_ulti_active: bool = false
var _talon_aura_sprite: Sprite2D = null
var _talon_aura_tween: Tween = null


## Talon ULTİ (Devleşme, skill id 15): "15sn boyunca boyutu ve saldırılarının
## vuruş alanı (menzil değil) 2 katına çıkar, canı da %30 artar." Geri alma
## _end_skill_effects()'te yapılır (anim.scale zaten oradaki genel
## sıfırlamayla, can ise _talon_devasa_health_bonus üzerinden).
func _skill_talon_devasa() -> void:
	_talon_ulti_active = true
	anim.scale = char_base_anim_scale * TALON_DEVASA_SCALE_MULT * _pet_size_mult
	for w in owned_weapon_nodes:
		if not is_instance_valid(w):
			continue
		if "aoe_radius_multiplier" in w:
			w.aoe_radius_multiplier = TALON_DEVASA_AOE_MULT
	_talon_devasa_health_bonus = max_health * TALON_DEVASA_STAT_BONUS_PERCENT
	max_health += _talon_devasa_health_bonus
	health += _talon_devasa_health_bonus
	health_changed.emit(health, max_health)
	
	# Talon devasa iken tıpkı Goku'nun Kaio-ken'i gibi kırmızıya döner
	anim.modulate = Color(1.0, 0.4, 0.4, 1.0)
	
	if not _talon_aura_sprite:
		_talon_aura_sprite = Sprite2D.new()
		_talon_aura_sprite.texture = preload("res://assets/generated/talon_kaioken_aura_base_frame_0.png")
		_talon_aura_sprite.z_index = -1
		# Karakterin ayaklarına/merkezine doğru oturması için pozisyon ayarı
		_talon_aura_sprite.position = Vector2(0, 5)
		anim.add_child(_talon_aura_sprite)
		
	_talon_aura_sprite.show()
	_talon_aura_sprite.scale = Vector2(1.8, 1.8) # Aura, Talon devasa iken daha geniş görünür
	_talon_aura_sprite.modulate = Color(1, 1, 1, 0.6)
	
	if _talon_aura_tween:
		_talon_aura_tween.kill()
	_talon_aura_tween = create_tween().set_loops()
	_talon_aura_tween.tween_property(_talon_aura_sprite, "modulate:a", 0.4, 0.4)
	_talon_aura_tween.parallel().tween_property(_talon_aura_sprite, "scale", Vector2(1.9, 1.9), 0.4)
	_talon_aura_tween.tween_property(_talon_aura_sprite, "modulate:a", 0.8, 0.4)
	_talon_aura_tween.parallel().tween_property(_talon_aura_sprite, "scale", Vector2(1.7, 1.7), 0.4)
	
	_spawn_burst(Color(1.0, 0.2, 0.2)) # Burst rengini de kırmızı yaptık
	## DÜZELTME (derin multiplayer görsel denetimi): bu fonksiyon her zaman
	## fx_talha_rage.tscn'i YAYINLIYORDU ama kendi ekranında hiç
	## instantiate ETMİYORDU (bkz. _skill_talon_slam'daki eşleşen yerel
	## instantiate) - caster sadece aura+kırmızı ton+burst görüyordu, uzak
	## oyuncular ise ayrıca tam bir yer-sarsıntısı efekti görüyordu.
	if FxTalhaRageScene:
		var devasa_fx := FxTalhaRageScene.instantiate() as Node2D
		add_child(devasa_fx)
	_broadcast_skill_scene("res://scenes/fx_talha_rage.tscn")


## ================= Talon YENİ KİT (kullanıcı isteği: "Talon yeni
## skilleri") =================
## Üç yetenek de silah TEMALI: Silah Salvosu (TEMEL/E, id 36) ve Ayna Formu
## (3. yetenek/R, id 37 - kullanıcı isteği: "R ile Q'nun yerini değiştir"
## sonrası) ikisi de owned_weapon_nodes'u karakterin etrafında dairesel
## dizen TEK ortak yardımcıyı (_talon_set_weapons_circular) kullanıyor -
## CLAUDE.md'nin uyardığı "iki ayrı yer" hatasına düşmemek için
## formül TEK yerde.
##
## MİMARİ NOT: weapon.gd'nin ateş mantığı hedef-node tabanlı (_get_target_enemy() → _fire_at(target: Node2D)).
## Silah Salvosu silahların GERÇEK ateşini kullanır: fire_in_facing_direction ile her silah namlusunun baktığı
## yöne ateş eder (mermi kendi çarpışmasıyla vurur, yakın dövüş ışın üstündeki gerçek yaratığa vurur - bkz. weapon.gd
## _make_facing_direction_target). Bağımsız/ek bir hasar kaynağı YOKTUR (eskiden vardı, kullanıcı bildirimiyle
## kaldırıldı - bkz. TALON_SALVO_FIRE_RATE_MULT altındaki not). Ayna Formu ise GERÇEK, bağımsız ateş eden
## kopyalar için mevcut buy_weapon_copy() silah-oluşturma yolunu kullanır (get_max_owned_weapons()'daki geçici
## sınır gevşetmesiyle).

## Silahları (owned_weapon_nodes) merkez (karakter) etrafında EŞİT açılarla
## dairesel konumlandırır - hem Silah Salvosu'nun dönen tek turu hem Ayna
## Formu'nun sabit dizilimi tarafından kullanılan TEK ortak yardımcı.
## Konumlandırmanın kullandığı TEK ortak silah listesi (sadece ikonu olan silahlar).
func _talon_iconed_weapons() -> Array:
	var iconed: Array = []
	for w in owned_weapon_nodes:
		if is_instance_valid(w) and w.has_method("set_icon_offset"):
			iconed.append(w)
	return iconed


## face_outward = true (Silah Salvosu/E): namlular dışa DÜZ bakar, silahın kendi hedefe-dönme mantığı kapalı.
## face_outward = false (Ayna Formu/R tek başına): SADECE konum çembere dizilir, namlular normal şekilde
## en yakın yaratığa döner (kullanıcı isteği: "sabit duruş sadece E ile kombine ettiğinde olmalı, E yokken
## namlu hedeflenen yaratığa dönük olmalı") - rotasyona/aynalamaya hiç dokunulmaz, weapon.gd _update_aim yönetir.
func _talon_set_weapons_circular(radius: float, angle_offset: float, face_outward: bool = true) -> void:
	var iconed: Array = _talon_iconed_weapons()
	if iconed.is_empty():
		return
	var count: int = iconed.size()
	for i in range(count):
		var w = iconed[i]
		## bkz. talon_formation_math.gd dosya başı notu - remote_player.gd
		## (kozmetik kopya) BİREBİR AYNI formülü _update_talon_formation'da
		## çağırıyor, TEK kaynak burada.
		var slot: Dictionary = TalonFormationMath.compute_slot(i, count, radius, angle_offset)
		## Salvoda yakın dövüş vuruş animasyonu (weapon.gd salvo_strike_pose, SalvoStrikeMath): zincir ucundaki yuvaya göre konum + dönüş
		## ofseti - yuva döndükçe vuruş de döner. Kukla remote_player.gd _update_talon_formation'da AYNI örnekleyiciyi ekler.
		var strike: Dictionary = {}
		if face_outward and w.has_method("salvo_strike_pose"):
			strike = w.salvo_strike_pose(slot["angle"])
		w.set_icon_offset(slot["offset"] + (strike.get("pos", Vector2.ZERO) as Vector2))
		if not face_outward:
			if "icon_faces_target" in w:
				w.icon_faces_target = true
			continue
		## Namlu/ucu dışa doğru baksın (kullanıcı isteği) - silahın kendi
		## hedefe-dönme mantığını (_update_aim) geçici olarak devre dışı
		## bırakıp rotasyonu burada elle veriyoruz (bkz. weapon.gd
		## icon_faces_target - _talon_restore_weapon_aim() sonunda geri açar).
		## DÜZELTME (kullanıcı bildirimi: "namlu uçları içe doğru bakıyor
		## dışarı doğru bakması gerekiyor") - "slot.angle - forward" _update_
		## aim()'deki (hedefe dönük bakma) formülüyle AYNIYDI ama namlunun
		## kendi ucu sprite'ta merkeze doğru çizilmiş olduğu için sonuç ters
		## (içe dönük) çıkıyordu - +PI ile 180° çevrilip dışa dönük hale
		## getirildi (bkz. remote_player.gd _update_talon_formation - AYNI
		## düzeltme orada da uygulandı, formül iki dosyada asla sapamaz).
		if "icon_faces_target" in w:
			w.icon_faces_target = false
		if w.icon_sprite:
			## DÜZELTME (kullanıcı bildirimi: "silahların dışa bakması
			## gerekirken içe bakıyorlar") - slot["angle"] compute_slot'ta
			## zaten merkezden dışa bakan açı (offset de aynı açıyla
			## hesaplanıyor, bkz. talon_formation_math.gd), _update_aim'deki
			## genel "rotation = hedef_açısı - forward" kuralıyla AYNI
			## formül kullanılmalı. Eski +PI fazladan 180° ekleyip namluları
			## içe (karaktere doğru) çeviriyordu - remote_player.gd
			## _update_talon_formation'daki AYNI düzeltme.
			## DÜZELTME (kullanıcı bildirimi: "Talonun E yeteneğinin animasyonları
			## yine bozuldu, ... namlu uçları içe doğru dönük") - aynalanan
			## silahlar (tabanca/tüfek) için flip_h da slot açısına göre
			## belirlenmeli, bkz. TalonFormationMath.compute_icon_pose.
			var mirrors: bool = "mirror_icon_when_aiming_left" in w and bool(w.mirror_icon_when_aiming_left)
			var pose: Dictionary = TalonFormationMath.compute_icon_pose(slot["angle"], deg_to_rad(float(w.sprite_forward_angle_deg)), mirrors)
			w.icon_sprite.rotation = float(pose["rotation"]) + float(strike.get("rot", 0.0))
			if mirrors:
				w.icon_sprite.flip_h = pose["flip_h"]
				## weapon.gd _update_aim() dizilim bitince kaldığı yerden devam
				## ederken kendi aynalama takibiyle (_icon_flipped) tutarlı olsun.
				w._icon_flipped = pose["flip_h"]


## Yukarıdaki fonksiyonun icon_faces_target=false yaptığı TÜM silahlarda
## normal hedefe-dönme davranışını geri açar - hem Silah Salvosu hem Ayna
## Formu bitişinde çağrılır.
func _talon_restore_weapon_aim() -> void:
	for w in owned_weapon_nodes:
		if is_instance_valid(w) and "icon_faces_target" in w:
			w.icon_faces_target = true


## ---------- Silah Salvosu (TEMEL/E, skill2 id 36) ----------
## "Tüm silahlarını paralel bir şekilde yan yana aynı yönde tutar ve onlarla
## saldırı salvosu başlatır ... namluları/uçları dışa doğru bakarak
## karakterin etrafında 2 tur atar ... silahlar %200 saldırı hızı kazanır,
## tüm bu olanlar 3 saniye sürer." - bkz. dosya başı "MİMARİ NOT": hasarı silahların
## kendi gerçek atışları verir.
const TALON_SALVO_DURATION := TalonFormationMath.SALVO_DURATION
const TALON_SALVO_ROTATIONS := TalonFormationMath.SALVO_ROTATIONS
const TALON_SALVO_RADIUS := TalonFormationMath.SALVO_RADIUS ## (eski dönen kılıçla aynı yarıçaptı - o 2026-09-26da savrulan kılıca dönüştü; bkz. weapon_orbit_math.gd)
## Kullanıcı isteği (2026-09-28, yetenek evrimleri): "Bu yetenek aktifkenki %200 saldırı bonusunu %150ye düşürüyoruz çünkü
## geliştirmeye eklenecek" - taban +%150 (2.5 kat = 1/2.5 bekleme); "Ateş Seli" evrimi eski +%200'ü (1/3) geri verir.
## Kullanıcı isteği (2026-10-04): "E aktifkenki saldırı hızı bonusunu %400 seviyesine yükseltip bu esnada verdiği hasar %40 azalsın.
## Geliştirmelerden gelen saldırı hızı bonusu da ekstra %100 olsun" - taban +%400 (5 kat), "Ateş Seli" +%100 daha (+%500 = 6 kat);
## salvo boyunca silahların hasarı %40 düşük (bkz. talon_salvo_damage_penalty, weapon.gd _fire_at/_deal_beam_tick).
## 2026-10-17: ceza kaldırıldı; 2026-11-09 (BALANCE_REV 133): %25 olarak geri geldi (TalonFormationMath.SALVO_DAMAGE_PENALTY).
const TALON_SALVO_FIRE_RATE_MULT := 1.0 / (1.0 + TalonFormationMath.SALVO_FIRE_BONUS) ## +%400 saldırı hızı = 5 kat hızlı
const EVO_TALON_SALVO_FIRE_RATE_MULT := 1.0 / (1.0 + TalonFormationMath.EVO_SALVO_FIRE_BONUS) ## +%500
const TALON_SALVO_DAMAGE_PENALTY := TalonFormationMath.SALVO_DAMAGE_PENALTY ## salvo sürerken silah hasarı -%25
## DÜZELTME (kullanıcı bildirimi: "Talonun E si açıkken tüm silahlar alan hasarı veriyor, skillin tek yaptığı
## silahı karakterin etrafında düz bir şekilde hızlıca ateş ettirmek ve isabet ettiği yaratığa normal vuruşu
## kadar vurdurmak, ama tabanca bile ateş asası gibi alan hasarı veriyor") - eskiden BURADA silahların gerçek
## ateşine EK olarak "salvo damage tick" adlı bağımsız bir çizgi-alan hasarı tik'i vardı (her silahın
## hasarının %40'ı, is_area=true ile alan hasarı sayılıyor, en yakın hedefe gitmeyen/isabet etmeyen silahlar
## için bile). Bu tik TAMAMEN kaldırıldı: hasarı artık YALNIZCA silahların KENDİ gerçek atışları veriyor
## (weapon.gd fire_in_facing_direction - mermi kendi çarpışmasıyla, yakın dövüş ışın üstündeki gerçek hedefle,
## bkz. weapon.gd _make_facing_direction_target) - yani bir silah ne kadar vuruyorsa o kadar.
var _talon_weapon_salvo_active: bool = false
## Salvo sürerken TALON_SALVO_DAMAGE_PENALTY, değilken 0 - weapon.gd `_player_stat("talon_salvo_damage_penalty")` ile okuyup
## final_damage'i (1 - ceza) ile çarpar. Çarpımsal (talon_damage_bonus'un toplamsal yığınlarından bağımsız).
var talon_salvo_damage_penalty: float = 0.0
var _talon_salvo_elapsed: float = 0.0
var _talon_salvo_angle_offset: float = 0.0
## Şovalye kubbesinde E = KUBBE GİRDABI (talon_formation_math.gd DOME_SPIN_*): dome_weapon_ring.gd her fizik karesinde, bu oyuncu bir
## kubbenin halkasını döndürüyorsa true yazar. Açıkken salvo kendi çemberini KURMAZ (silahlar halkada döner, pozu halka verir),
## avantajlar yarı etkili. Basış anında kubbe içindeyse zincir efekti doğmaz (zincirler halkaya uzanmasın).
var talon_dome_spin: bool = false


func _skill_talon_weapon_salvo() -> void:
	_talon_weapon_salvo_active = true
	talon_salvo_damage_penalty = TALON_SALVO_DAMAGE_PENALTY
	_talon_salvo_elapsed = 0.0
	_talon_salvo_angle_offset = 0.0
	_evo_talon_spin_hit_cd.clear()
	## Kubbe içinde basıldıysa girdap (bkz. talon_dome_spin) - halka yöneticisi bayrağı bir sonraki fizik karesinde yazar.
	## Halka kapalıyken (PaladinDome.WEAPONS_ON_RIM, 2026-11-08) girdap yok: Talon kubbede de kendi çemberini kurar.
	var in_dome: bool = PaladinDome.WEAPONS_ON_RIM and PaladinDome.owner_containing(get_tree(), global_position) != null
	talon_dome_spin = in_dome
	## Evrim "Koşan Salvo": salvo boyunca +%20 hareket hızı (bitişte _end_talon_weapon_salvo sıfırlar). Kubbe girdabında yarısı.
	if has_evo("talon_q4"):
		skill2_speed_multiplier = 1.0 + (EVO_TALON_SALVO_MOVE_MULT - 1.0) * (TalonFormationMath.DOME_SPIN_ADVANTAGE if in_dome else 1.0)
	## Evrim "Kalkan Çemberi" (E finali): silahların çizdiği çemberde yaratık atışlarını yok eden koruyucu halka. Görsel
	## karakterin çocuğu (diğer oyunculara AYNI sahne); asıl engelleme enemy_projectile.gd / fx_enemy_ability.gd'de
	## talon_ward_radius'a (yerel oyuncu + uzak kukla, bkz. get_talon_ward_radius) bakar.
	if has_evo("talon_qf"):
		_evo_talon_ward_fx = _play_and_broadcast_skill_fx(FxEvoTalonWardScene)
	for w in owned_weapon_nodes:
		if not is_instance_valid(w):
			continue
		if "fire_rate_multiplier" in w:
			w.fire_rate_multiplier = _talon_salvo_fire_mult()
		## kullanıcı isteği: "saldırı salvosu hedeflere doğru oluyor, baktıkları
		## yöne doğru olsun istemiştim, hedef yoksa bile atmalı" - bkz. weapon.gd
		## fire_in_facing_direction üstündeki not.
		if "fire_in_facing_direction" in w:
			w.fire_in_facing_direction = true
		## Yakın dövüş: süren savuruş ikonu zincirden kopuk tutmasın (salvoda vuruş zincirin ucunda, weapon.gd _salvo_melee_jab).
		if w.has_method("cancel_melee_swing"):
			w.call("cancel_melee_swing")
		## Kullanıcı isteği (2026-11-13): "Q basıldığı anda oto saldırı bekleme süresi sıfırlanmalı, bonuslar/saldırı hemen aktifleşmeli" -
		## FireTimer süren turu yeni hıza göre kısaltmaz (eski aralığın kalanı beklenirdi); bkz. weapon.gd reset_attack_cooldown.
		## Çarpan/yön YUKARIDA yazıldı - sıfırlama güncel aralığı okur.
		if w.has_method("reset_attack_cooldown"):
			w.call("reset_attack_cooldown")
	if not in_dome:
		_talon_set_weapons_circular(TALON_SALVO_RADIUS, 0.0)
		## Kullanıcı isteği: E'ye basılır basılmaz karakter ile silahlar arasında kırmızı/turuncu pixel zincirli bağ, silahlarla
		## birlikte dönsün. TEK referans: _play_and_broadcast_skill_fx (yerel + diğer oyuncular AYNI sahneyi doğurur).
		_play_and_broadcast_skill_fx(FxTalonChainsScene)
	_play_skill_sfx("talon_salvo")


## _process_talon_weapon_salvo (bkz. _physics_process çağrısı) her karede
## dönüş açısını ilerletir (3sn'de 2 tam tur) ve periyodik hasar tick'i
## tetikler.
func _process_talon_weapon_salvo(delta: float) -> void:
	if not _talon_weapon_salvo_active:
		return
	_talon_salvo_elapsed += delta
	## Dönüş açısı SABİT hızla ilerler (eskiden ilerleme 3 sn'ye kırpılıyordu - "Uzun Girdap" evrimiyle salvo 5 sn sürünce son
	## 2 sn'de silahlar donardı). Hız + evrim çarpanı talon_formation_math.gd'de TEK formül (uzak kopya AYNISINI çağırır).
	_talon_salvo_angle_offset = TalonFormationMath.advance_salvo_angle(_talon_salvo_angle_offset, delta, _talon_salvo_spin_mult())
	## Salvo sürerken (R ile kombine) sonradan eklenen Ayna Formu kopyaları da aynı hız/yön kuralına uysun.
	for w in owned_weapon_nodes:
		if not is_instance_valid(w):
			continue
		if "fire_rate_multiplier" in w:
			w.fire_rate_multiplier = _talon_salvo_fire_mult()
		if "fire_in_facing_direction" in w:
			w.fire_in_facing_direction = true
	## Kubbe girdabında silahlar halkada döner (konum + poz dome_weapon_ring.gd'de); kendi çemberi kurulmaz.
	if not talon_dome_spin:
		_talon_set_weapons_circular(TALON_SALVO_RADIUS, _talon_salvo_angle_offset)
	## Evrim "Keskin Çember": dönen silah ikonları çarptıkları yaratıklara hasar verir.
	if has_evo("talon_q3"):
		_process_talon_spin_hits(delta)


func _talon_salvo_fire_mult() -> float:
	return TalonFormationMath.salvo_fire_mult(has_evo("talon_q1"),
			TalonFormationMath.DOME_SPIN_ADVANTAGE if talon_dome_spin else 1.0)


## Kubbe halkası yöneticisi (dome_weapon_ring.gd) dönen kubbeyi bulmak için - uzak kopyada aynı adlı fonksiyon.
func is_talon_salvo() -> bool:
	return _talon_weapon_salvo_active and not is_dead


## "Uzun Girdap" evrimi: dönüş %20 hızlı (remote_player.gd _update_talon_formation has_evo("talon_q2") ile aynı çarpanı verir).
func _talon_salvo_spin_mult() -> float:
	return TalonFormationMath.EVO_SALVO_SPIN_MULT if has_evo("talon_q2") else 1.0


## _end_skill2_effects() (skill2 süresi dolunca) tarafından çağrılır - silah
## ikonlarını normal (WEAPON_ICON_SLOTS tabanlı) konumuna döndürür.
func _end_talon_weapon_salvo() -> void:
	_talon_weapon_salvo_active = false
	talon_dome_spin = false
	talon_salvo_damage_penalty = 0.0
	if has_evo("talon_q4"):
		skill2_speed_multiplier = 1.0
	if _evo_talon_ward_fx != null and is_instance_valid(_evo_talon_ward_fx):
		_stop_and_broadcast_skill_fx(_evo_talon_ward_fx)
	_evo_talon_ward_fx = null
	for w in owned_weapon_nodes:
		if not is_instance_valid(w):
			continue
		if "fire_rate_multiplier" in w:
			w.fire_rate_multiplier = 1.0
		if "fire_in_facing_direction" in w:
			w.fire_in_facing_direction = false
		if w.has_method("salvo_strike_clear"):
			w.call("salvo_strike_clear") ## zincir ucu vuruşu salvoyla biter (konum/dönüş formasyon ofseti)
	_talon_restore_weapon_aim()
	_reposition_weapon_icons()


## ---------- Hamle Vuruşu (2026-11-12'den beri E/skill2, DASH yetenekleri E'de - eskiden Q; skill id 38 - kullanıcı isteği: "R ile
## Q'nun yerini değiştir" sonrası) ----------
## "İleri doğru kısa mesafe atılır, isabet ettiği düşmanlara %60 saldırı
## gücü hasar verir ve isabet ettiği her düşman başına eksik kalkanın %4'ünü
## yeniler." - bkz. _assasin_dash2_execute() ile BİREBİR AYNI 8-yönlü dash +
## çizgi-tabanlı isabet tespiti şablonu, kalkan yenilemesi Elara'nın
## _skill_elara_dash_refill()'iyle AYNI heal_shield() çağrısı.
## Kullanıcı isteği (2026-09-21): "Talonun ve assasin çocuğun dash skilinin mesafesini %20 kısalt" - 160 -> 128 (x0.8).
const TALON_DASH_DISTANCE := 128.0
const TALON_DASH_TIME := TalonFormationMath.DASH_TIME ## bkz. talon_formation_math.gd DASH_TIME notu
const TALON_DASH_HIT_WIDTH := 48.0
const TALON_DASH_BURST_SHOTS := 3 ## Q sonrası silah başına ani atış sayısı
const TALON_DASH_BURST_GAP := 0.07 ## atışlar arası sn
const TALON_DASH_DAMAGE_MULT := 0.6 ## saldırı gücünün %60'ı
## 2026-09-28: artık sadece "Kalkan Hamlesi" evrimiyle ve %4 yerine %3 (kullanıcı: "eksik kalkanının %3'ü yenilenir").
const TALON_DASH_SHIELD_REFILL_PERCENT := 0.05 ## isabet başına eksik kalkanın %5'i (2026-11-09: %3 -> %5, kullanıcı isteği)
## Atılış sürerken hareket girdisi kilitlenir (yoksa move_and_slide tween'le çekişir) - bkz. _physics_process.
var _talon_dashing: bool = false


## KULLANICI İSTEĞİ: "anında ışınlanır gibi dash atmamalı, anında atılıyor gibi atmalı + kırmızı/turuncu pixel dash izi".
## Eski hal: 0.16sn DOĞRUSAL hareket (~10 kare) - 160px'i o kadar kısa sürede kat edince ışınlanma gibi görünüyordu, üstelik
## uzak istemcilerde 20Hz paketle 3 örnek = tam ışınlanma. Şimdi 0.3sn, QUART ease-out (ilk karede hızlı fırlar, sonra
## yavaşlar) ve hasar tüm yolun sonunda değil, dash düşmanın yanından geçerken uygulanır.
func _skill_talon_dash() -> void:
	var input_dir: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var raw_dir: Vector2 = input_dir if input_dir.length() > 0.1 else _facing_to_vector(facing)
	var snapped_angle: float = round(raw_dir.angle() / (PI / 4.0)) * (PI / 4.0)
	var dash_dir: Vector2 = Vector2(cos(snapped_angle), sin(snapped_angle))
	var start_pos: Vector2 = global_position
	var end_pos: Vector2 = IslandSafety.safe_dash_end(start_pos, start_pos + dash_dir * TALON_DASH_DISTANCE)
	var path_length: float = maxf(1.0, start_pos.distance_to(end_pos))

	var total_damage: float = 0.0
	for w: Node in owned_weapon_nodes:
		if is_instance_valid(w) and "damage" in w:
			total_damage += float(w.get("damage"))
	if total_damage <= 0.0:
		total_damage = 10.0
	var hit_damage: float = total_damage * TALON_DASH_DAMAGE_MULT

	## Vurulacaklar (yol çizgisine TALON_DASH_HIT_WIDTH içinde), yol üzerindeki konumlarına (0..1) göre.
	var pending: Array = [] ## [enemy, t_along_path]
	## Evrim "Sarsıcı Hamle": vuruş alanı (yol genişliği) %30 geniş.
	var hit_width: float = TALON_DASH_HIT_WIDTH * (EVO_TALON_E_AREA_MULT if has_evo("talon_e4") else 1.0)
	for e: Node in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or e.get("is_dead") == true or not (e is Node2D):
			continue
		var epos: Vector2 = (e as Node2D).global_position
		var closest: Vector2 = Geometry2D.get_closest_point_to_segment(epos, start_pos, end_pos)
		if epos.distance_to(closest) <= hit_width:
			pending.append([e, clampf((closest - start_pos).length() / path_length, 0.0, 1.0)])

	_talon_dashing = true
	## Atılma pozu hemen: fx_talon_dash ilk hayaletini _ready'de o anki kareden çizer.
	_talon_dash_pose_dir = CharAnim.dir_from_vector(dash_dir)
	_play_dash_pose(_talon_dash_pose_dir)
	## Evrim "Sert Duruş": hamleden sonra 3 sn +%15 kalkan soğurma (kalkan baloncuğu da bu süre görünür - diğer oyunculara
	## shield_bubble_visible ile gider).
	if has_evo("talon_e3"):
		_evo_talon_absorb_until_msec = Time.get_ticks_msec() + int((TalonFormationMath.DASH_TIME + EVO_TALON_E_ABSORB_TIME) * 1000.0)
		_damage_flash_timer = maxf(_damage_flash_timer, TalonFormationMath.DASH_TIME + EVO_TALON_E_ABSORB_TIME)
	## Evrim "Hayalet Hamle" (Q finali): hamle boyunca %100 sıvışma (take_damage) - hayalet gibi yarı saydam geçer.
	if has_evo("talon_ef"):
		_evo_talon_ghost_dash = true
		anim.modulate.a = EVO_TALON_GHOST_ALPHA
	_play_and_broadcast_skill_fx(FxTalonDashScene)
	_play_skill_sfx("talon_dash")
	var dash_tween := create_tween()
	dash_tween.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	dash_tween.set_trans(Tween.TRANS_QUART)
	dash_tween.set_ease(Tween.EASE_OUT)
	dash_tween.tween_method(func(f: float) -> void:
		if not is_instance_valid(self):
			return
		global_position = start_pos.lerp(end_pos, f)
		_talon_dash_apply_hits(pending, f, hit_damage)
	, 0.0, 1.0, TALON_DASH_TIME)
	await dash_tween.finished
	_talon_dashing = false
	if _evo_talon_ghost_dash:
		_evo_talon_ghost_dash = false
		if is_instance_valid(anim):
			anim.modulate.a = 1.0
	if not is_instance_valid(self) or is_dead:
		return
	_talon_dash_apply_hits(pending, 1.01, hit_damage) ## tween kareyi atlamışsa kalanlar da vurulsun
	## 2026-10-17 (kullanıcı): Q'dan sonra silahlar aniden 3 atışı üst üste ateşler.
	for w: Node in owned_weapon_nodes:
		if is_instance_valid(w) and w.has_method("fire_burst"):
			w.call("fire_burst", TALON_DASH_BURST_SHOTS, TALON_DASH_BURST_GAP)


## Yolu (path_fraction) dash'in geçtiği düşmanlara hasar + kalkan yenilemesi uygular; vurulanlar listeden düşer.
func _talon_dash_apply_hits(pending: Array, path_fraction: float, hit_damage: float) -> void:
	var i: int = pending.size() - 1
	while i >= 0:
		if float(pending[i][1]) <= path_fraction:
			var e: Node = pending[i][0]
			pending.remove_at(i)
			if is_instance_valid(e) and e.get("is_dead") != true and e.has_method("take_damage") and is_inside_tree():
				var is_crit: bool = _roll_ability_crit()
				BalanceLogScript.tag(&"s:talon_dash")
				e.call("take_damage", _apply_ability_crit(hit_damage, is_crit), is_crit, 0.0, true)
				## 2026-09-28: isabet başına eksik kalkan yenilemesi temel yetenekten çıktı - "Kalkan Hamlesi" evrimiyle %3.
				if has_evo("talon_e1") and item_shield_max > 0.0:
					heal_shield((item_shield_max - item_shield_hp) * TALON_DASH_SHIELD_REFILL_PERCENT, true, true, &"s:talon_dash")
				## Evrim "Sarsıcı Hamle": isabet eden yaratık 2 sn sersemler (bosslar enemy.gd apply_stun'da bağışık).
				if has_evo("talon_e4") and e.has_method("apply_stun"):
					BalanceLogScript.on_cc("s:talon_dash", "stun", e, EVO_TALON_E_STUN_TIME)
					e.call("apply_stun", EVO_TALON_E_STUN_TIME)
		i -= 1


## ---------- Ayna Formu (3. yetenek/R, skill3 id 37 - kullanıcı isteği: "R
## ile Q'nun yerini değiştir" sonrası) ----------
## "15 saniye boyunca form değiştirir ve silahlarının sayısı 2 katına
## çıkar ... kopyalanan her silah başına saldırı gücü %8 azalmalı." - bkz.
## dosya başı "BİLİNÇLİ MİMARİ KARAR" notu: kopyalar buy_weapon_copy() ile
## GERÇEKTEN oluşturulup bağımsız ateş eder (kozmetik DEĞİL).
const TALON_MIRROR_RADIUS := TalonFormationMath.MIRROR_RADIUS
const TALON_MIRROR_DMG_PENALTY_PER_COPY := 0.04 ## kopya başına -%4 saldırı gücü (2026-10-17: -%8 yarıya indi)
var _talon_mirror_form_active: bool = false
## SADECE bu ulti tarafından eklenen kopyalar - orijinal silahlarla
## KARIŞTIRILMAZ, biterken SADECE bunlar kaldırılır.
var _talon_mirror_copies: Array = []


func _skill_talon_mirror_form() -> void:
	_talon_mirror_form_active = true
	_talon_mirror_copies.clear()
	## owned_weapon_nodes'u DUPLICATE ediyoruz çünkü buy_weapon_copy() aynı
	## diziye ekleme yapıyor - orijinal listenin üzerinde SIRAYLA dönerken
	## dizi büyürse (yeni eklenen kopyalar da tekrar kopyalanır, sonsuz
	## döngü/istenmeyen ikinci nesil kopyalar) diye sabit bir anlık görüntü
	## alınıyor.
	var originals: Array = owned_weapon_nodes.duplicate()
	for w in originals:
		if not is_instance_valid(w):
			continue
		var key: String = w.get_meta("shop_key", "")
		if key == "":
			continue
		if buy_weapon_copy(key, 1, true):
			_talon_mirror_copies.append(owned_weapon_nodes[owned_weapon_nodes.size() - 1])
	## Evrim "Kan Aynası" (R finali): kopyalar %20 can çalma kazanır (bkz. evo_weapon_hit) - kan kırmızısı parlarlar
	## (uzak kopyada remote_player.gd _update_talon_formation aynı tonu son yarıdaki ikonlara verir).
	if has_evo("talon_rf"):
		for c in _talon_mirror_copies:
			if is_instance_valid(c):
				c.modulate = EVO_TALON_BLOOD_COPY_TINT
	## Evrim "Yansıyan Hız": Ayna Formu Silah Salvosu'nun (Q) bekleme süresini sıfırlar (2026-11-12: salvo Q'da).
	if has_evo("talon_r1"):
		_evo_reset_cooldown("skill")
	_talon_recompute_damage_bonus()
	_talon_set_weapons_circular(TALON_MIRROR_RADIUS, 0.0, _talon_weapon_salvo_active)
	## Kullanıcı isteği: R'ye basınca anime "öfke formu" gibi turuncu/kırmızı parıldayan pixel alev aurası, karakter ve
	## silahlar %10 büyür. Aura/dönüşüm görseli fx_talon_form.gd (yerel + diğer oyuncular AYNI sahneyi doğurur), boyut
	## artışı _talon_form_apply_scale (uzak kopya: remote_player.gd, AYNI TalonFormationMath.FORM_SCALE_MULT çarpanı).
	_talon_form_apply_scale(true)
	_play_and_broadcast_skill_fx(FxTalonFormScene)
	_play_skill_sfx("talon_mirror")
	## Form görünümü (kullanıcı 2026-10-12: "kırmızı-siyah bir forma geçip gözleri beyaz parıldayacak ve silahlar da kırmızı beyaz görünecek"):
	## fx_talon_form.gd karaktere shaders/talon_form.gdshader, silah ikonlarına talon_form_weapon.gdshader takar (uzak kuklada AYNI sahne takar,
	## ekstra senkron yok). Eskiden burada kök modulate turuncu-kırmızıya boyanıyordu (Color(1.0, 0.62, 0.36)); KALDIRILDI - beyaz gözleri ve
	## silahlardaki beyazı da turuncuya çeviriyordu. _end_talon_mirror_form()'daki modulate sıfırlaması zararsız olduğu için duruyor.


## Sabit dairesel dizilim (Silah Salvosu'nun aksine DÖNMÜYOR) - her karede
## yeniden uygulanıyor çünkü silah SAYISI süre içinde değişebilir (bir kopya
## ya da orijinal, oyuncu ölmeden/silah satmadan de facto kaybolabilir).
func _process_talon_mirror_form(_delta: float) -> void:
	if not _talon_mirror_form_active:
		return
	## Silahların boyutu %10 büyük (yeni eklenen kopyalar dahil - bkz. weapon.gd form_scale_mult).
	for w in owned_weapon_nodes:
		if is_instance_valid(w) and "form_scale_mult" in w:
			w.form_scale_mult = TalonFormationMath.FORM_SCALE_MULT
	## DÜZELTME (kullanıcı bildirimi: "E skilinin animasyonu R skili açıkken
	## gerçekleşmiyor") - Silah Salvosu (E) aynı anda aktifse onun dönen
	## dizilimi ÖNCELİKLİ olmalı. İkisi de _talon_set_weapons_circular
	## çağırdığı için (bkz. _physics_process çağrı sırası:
	## _process_talon_weapon_salvo SONRA _process_talon_mirror_form), Ayna
	## Formu'nun sabit (angle=0) dizilimi HER KAREDE Silah Salvosu'nun o
	## karede ilerlemiş dönüş açısının ÜSTÜNE yazıp onu görsel olarak
	## donmuş/sabit gösteriyordu. Salvo bittiğinde (_talon_weapon_salvo_active
	## false olunca) Ayna Formu'nun sabit dizilimi buradan normal şekilde
	## devam eder.
	if _talon_weapon_salvo_active:
		return
	## R TEK BAŞINA: sadece çember konumu, namlular yaratığa dönük (bkz. _talon_set_weapons_circular face_outward).
	_talon_set_weapons_circular(TALON_MIRROR_RADIUS, 0.0, false)


## _end_skill_effects() (ULTİ süresi dolunca) tarafından çağrılır - SADECE bu
## ulti tarafından eklenen kopyaları kaldırır (gerçek/orijinal silahlara
## DOKUNMAZ), ceza (talon_damage_bonus) ve ikon konumlarını geri alır.
func _end_talon_mirror_form() -> void:
	_talon_mirror_form_active = false
	for w in _talon_mirror_copies:
		var idx: int = owned_weapon_nodes.find(w)
		if idx >= 0:
			owned_weapon_nodes.remove_at(idx)
		if is_instance_valid(w):
			w.queue_free()
	_talon_mirror_copies.clear()
	_talon_recompute_damage_bonus()
	_talon_restore_weapon_aim()
	_reposition_weapon_icons()
	_talon_form_apply_scale(false)
	## bkz. _skill_talon_mirror_form()'daki kırmızı ton notu - GERÇEK bitiş
	## burası, kızıl parlamayı burada söndürüyoruz.
	modulate = Color(1, 1, 1, 1)
## Ayna Formu boyut artışı: karakter (char_base_anim_scale TABAN olduğu için ateş sarsıntısı/_end_skill_effects sonrası da
## korunur) + tüm silahlar (weapon.gd form_scale_mult). Kapatınca orijinal taban geri gelir.
var _talon_form_orig_scale: Vector2 = Vector2.ZERO


func _talon_form_apply_scale(on: bool) -> void:
	if on:
		if _talon_form_orig_scale == Vector2.ZERO:
			_talon_form_orig_scale = char_base_anim_scale
		char_base_anim_scale = _talon_form_orig_scale * TalonFormationMath.FORM_SCALE_MULT
		if is_instance_valid(anim):
			anim.scale = char_base_anim_scale * _pet_size_mult
	else:
		if _talon_form_orig_scale != Vector2.ZERO:
			char_base_anim_scale = _talon_form_orig_scale
			_talon_form_orig_scale = Vector2.ZERO
			if is_instance_valid(anim):
				anim.scale = char_base_anim_scale * _pet_size_mult
		for w in owned_weapon_nodes:
			if is_instance_valid(w) and "form_scale_mult" in w:
				w.form_scale_mult = 1.0
## ================= /Talon YENİ KİT =================


## Talon: "yere geniş büyük bir darbe indirip isabet ettirdiği tüm
## yaratıkları 3 saniye boyunca sersemletir" - kullanıcı isteği, eski Öfke
## Patlaması kendi buff'ıyla (boyut/hasar/geri tepme artışı) birlikte
## TAMAMEN kaldırıldı. Sersemleyen yaratıklar enemy.gd'nin is_frozen
## sistemiyle (bkz. apply_stun) hareket edemez ve kimseye hasar veremez -
## Buz Asası'nın donmasıyla BİREBİR aynı mekanizma, sadece süresi sabit 3sn
## ve chill_stacks birikimine bağlı değil.
## #56 DÜZELTME: bu Talon'un TEMEL (E, skill2 id 8) yeteneği - eskiden
## yanlışlıkla ULTİ (R) eşleme tablosunda duruyordu (bkz. yukarıdaki not),
## şimdi _activate_skill2()'nin eşleme tablosunda çağrılıyor.
func _skill_berserk() -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		if global_position.distance_to(e.global_position) <= TALON_SLAM_RADIUS:
			if e.has_method("apply_stun"):
				e.apply_stun(TALON_SLAM_STUN_DURATION)
	_spawn_burst(Color(1.0, 0.55, 0.15))
	
	if FxTalhaRageScene:
		var fx := FxTalhaRageScene.instantiate() as Node2D
		add_child(fx)
	_broadcast_skill_scene("res://scenes/fx_talha_rage.tscn")


## Matthew R "Plazma Yükü" (id 9; eski Yıldırım Kalkanı). Madde 787 (kullanıcı 2026-11-19: "dışındaki kalkan olmucak ... artık kalkan
## veren bir skill değil"): KALKAN YOK - hasar emmez, halka yok, kırılmaz. 15 sn boyunca Matthew'in gözleri sarı parlar, gövdesi
## şimşeklenir, %20 toplam hareket hızı kazanır (_matthew_ult_move_mult); gidilen yol TAVANSIZ şarj biriktirir (_process_matthew_lightning)
## ve görünüm şarjla turuncu-sarı plazmaya döner. R'ye tekrar basınca (1 sn spam korumasıyla) ya da süre dolunca patlar:
## SG x (%400 + biriken pay).
func _skill_shield_dome() -> void:
	_matthew_ult_charge = 0.0 ## şarj her açılışta sıfırdan, gidilen yolla birikir
	_matthew_ult_last_pos = global_position
	matthew_dome_active = true
	_toggle_mark_opened("skill3") ## R'ye tekrar basmak patlatır - açılıştan sonraki 1 sn'lik basış yok sayılır (spam koruması)
	_matthew_update_glow() ## sarı gözler + şimşekli gövde hemen (fizik karesini beklemeden)
	## Gökten Matthew'in başına inen çağırma şimşeği (karaktere bağlı, tek seferlik - diğer oyunculara da gider).
	_play_and_broadcast_skill_fx(FxMatthewShieldCastScene, {"position": MatthewLightning.HEAD_TOP})


## Ulti biter. exploded: patlama (R'ye tekrar basış / süre sonu); ölü/yerdeyken süre dolarsa patlamaz.
## from_skill_end: _end_skill3_effects'ten (süre doldu) - R zaten bekleme süresine geçiyor, erken iptal çağrılmaz.
func _pop_matthew_dome(exploded: bool, from_skill_end: bool = false) -> void:
	matthew_dome_active = false
	if exploded:
		_matthew_dome_explosion()
		## Erken patlatınca (R'ye tekrar basış) bekleme süresi o an başlar.
		if not from_skill_end and get_skill3_id() == MatthewLightning.R_SKILL_ID:
			_cancel_active_skill3_early()
	_matthew_ult_charge = 0.0
	_matthew_update_glow() ## ulti görünümü (sarı gözler / plazma) hemen kalkar


## Same shape as _do_repel() - area damage + knockback around the player.
## Madde 356 ("pikachunun çıldırışı gibi"): en yakın BURST_MAX_BOLTS yaratığa Matthew'dan Q şimşeği çakar, Matthew BURST_GLOW_TIME
## boyunca tam parlar (ağda parıltı basamağıyla), patlama sayfası tools/gen_matthew_ult_burst.py + güçlü sarsıntı / çift ses
## (scenes/fx_matthew_nova.tscn). Madde 787: hasar SG x (%400 + %300 x hareket şarjı) x kritik (emilen hasar payı kalkanla kalktı).
func _matthew_dome_explosion() -> void:
	## Kullanıcı isteği: "bütün yetenekler kritik vuruş yapabilir".
	var is_crit: bool = _roll_ability_crit()
	var dmg: float = MatthewLightning.burst_damage(damage_bonus, _apply_ability_crit(1.0, is_crit), _matthew_ult_charge)
	_matthew_ult_charge = 0.0
	var body: Vector2 = _matthew_body_center()
	var struck: Array = [] ## [mesafe, yaratık] - şimşek hedefleri
	for e in EnemyQueryScript.candidates(get_tree(), global_position, MatthewLightning.BURST_RADIUS):
		if not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		var d: float = global_position.distance_to(e.global_position)
		if d > MatthewLightning.BURST_RADIUS:
			continue
		if e.has_method("take_damage"):
			BalanceLogScript.tag(&"s:matthew_kubbe")
			e.take_damage(dmg, is_crit, 0.0, true)
		struck.append([d, e])
		if d > 0.1:
			var dir: Vector2 = (e.global_position - global_position).normalized()
			if e.has_method("apply_knockback_force"):
				e.apply_knockback_force(dir, MatthewLightning.BURST_KNOCKBACK)
			else:
				e.global_position += dir * MatthewLightning.BURST_KNOCKBACK
	## Dünyada kalan patlama (yarıçap = hasar yarıçapı); diğer oyunculara aynı sahne gider ("hitscan_impact").
	_evo_world_fx(FxMatthewNovaScene, body)
	## En yakın yaratıklara Matthew'dan şimşek (Q'nun sahnesi; itmeden önceki konuma çakar - aynı karede).
	struck.sort_custom(func(a: Array, b: Array) -> bool: return float(a[0]) < float(b[0]))
	for i in range(mini(struck.size(), MatthewLightning.BURST_MAX_BOLTS)):
		var t_v: Variant = struck[i][1] ## serbest kalmış olabilir: cast'ten (release'de çöker) önce is_instance_valid
		if not is_instance_valid(t_v):
			continue
		var t: Node2D = t_v as Node2D
		var target_pos: Vector2 = t.global_position + Vector2(0.0, -8.0)
		var from: Vector2 = body + (target_pos - body).limit_length(5.0)
		var span: Vector2 = target_pos - from
		if span.length() < 12.0:
			continue
		_evo_world_fx(FxMatthewBoltScene, from, span.length(), span.angle())
	_matthew_burst_until_msec = Time.get_ticks_msec() + int(MatthewLightning.BURST_GLOW_TIME * 1000.0)
	_matthew_update_glow()


## Helper: broadcast a skill overlay scene to remote players.
func _broadcast_skill_scene(scene_path: String) -> void:
	if not NetworkManager.is_multiplayer_active:
		return
	NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "skill_scene", global_position, {
		"scene_path": scene_path,
		"position": Vector2.ZERO
	})


## YENİ YETENEK/EFEKT EKLERKEN BUNU KULLAN: bir "kendine bağlı" (karakteri
## takip eden) FX sahnesini hem kendi ekranında oynatıp HEM diğer oyunculara
## yayınlamanın TEK, doğru yolu.
##
## KÖK NEDEN NOTU: eskiden her yetenek bunu elle iki AYRI yerde yapıyordu -
## instantiate() için preload edilmiş bir sahne DEĞİŞKENİ, broadcast için
## ayrıca elle yazılmış bir String yol (bkz. _spawn_buyucu_meteor_strike
## üstündeki "ziva agent" notu - tam bu yüzden yeni eklenen bir efekt hiç
## görünmüyordu). Biri güncellenip diğeri unutulunca diğer oyuncularda ESKİ
## efekt/animasyon kalıyordu. Burada TEK referans var: `scene` parametresi -
## broadcast edilen yol da doğrudan `scene.resource_path`'ten okunuyor, elle
## yazılmış ikinci bir String asla olmuyor, yani ikisi YAPISAL OLARAK
## birbirinden sapamaz.
##
## `scene`: FX'in PackedScene'i (bir @onready/const preload). Karaktere
## child olarak eklenir (self'e - yani seni takip eder), fx_shield_active.gd/
## fx_oyku_heal.gd gibi mevcut "kendine bağlı" efektlerle AYNI desen. Dünya
## konumunda SABİT duran (ör. meteor, telegraph ring, patlama) efektler için
## bunun yerine _spawn_world_explosion_fx / _spawn_local_telegraph_ring gibi
## konum-tabanlı yardımcıları kullan - bu fonksiyon onların yerini tutmaz.
##
## Kullanım: eskiden
##   if FxYeniEfekt: var fx := FxYeniEfekt.instantiate() as Node2D; add_child(fx)
##   _broadcast_skill_scene("res://scenes/fx_yeni_efekt.tscn")
## artık tek satır:
##   _play_and_broadcast_skill_fx(FxYeniEfekt)
## props (2026-09-28, yetenek evrimleri): sahneye add_child'dan ÖNCE set() edilen alanlar (ör. Bombardıman alanının
## yarıçap çarpanı / sabit mi) - AYNI sözlük diğer oyunculara gider, uzak kopya da add_child'dan önce aynısını uygular
## (network_manager.gd "skill_scene" dalı). Böylece evrimle değişen görsel de tek kaynaktan iki tarafta aynı kurulur.
func _play_and_broadcast_skill_fx(scene: PackedScene, props: Dictionary = {}) -> Node:
	if not scene:
		return null
	var fx: Node = scene.instantiate()
	for key in props:
		fx.set(key, props[key])
	add_child(fx)
	if NetworkManager.is_multiplayer_active and not scene.resource_path.is_empty():
		## DÜZELTME (çok oyunculu senkron testi): uzak kopyanın konumu eskiden HER ZAMAN
		## Vector2.ZERO'ya eziliyordu, ama bazı sahnelerin kökü ofsetli çiziliyor (Life/Mana
		## Recovery aura'ları (0, 30) - halka karakterin ayak gölgesinde). Kaster halkayı
		## ayağının altında, diğer oyuncular 30 birim yukarıda görüyordu. Artık kasterin
		## kendi kopyasının GERÇEK yerel konumu gönderiliyor - iki taraf yapısal olarak aynı.
		var fx_local_position: Vector2 = Vector2.ZERO
		if fx is Node2D:
			fx_local_position = (fx as Node2D).position
		var data: Dictionary = {
			"scene_path": scene.resource_path,
			"position": fx_local_position
		}
		if not props.is_empty():
			data["props"] = props
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "skill_scene", global_position, data)
	return fx


## _play_and_broadcast_skill_fx'in KAPANIŞ karşılığı: kendi süresi olmayan, stop() ile biten karaktere bağlı bir FX'i
## (ör. Assasin hamle izi, fx_assasin_dash.gd) hem burada hem diğer oyuncularda durdurur.
## BUG DÜZELTMESİ (çok oyunculu senkron denetimi 2026-09-25): açılış "skill_scene" ile gidiyordu ama kapanış HİÇ
## gitmiyordu - uzak kopya sadece kendi güvenlik tavanında (SAFETY_DURATION) bitiyordu: E hamlesinden (~0.2 sn) sonra
## diğer oyuncular Assasin'in arkasında 6 sn gölge izi görüyor, 10 sn'lik R'nin izi ise onlarda 6. sn'de kesiliyordu.
func _stop_and_broadcast_skill_fx(fx: Node) -> void:
	if fx == null or not is_instance_valid(fx):
		return
	if fx.has_method("stop"):
		fx.call("stop")
	if NetworkManager.is_multiplayer_active and not fx.scene_file_path.is_empty():
		NetworkManager.broadcast_player_fx_stop.rpc(multiplayer.get_unique_id(), fx.scene_file_path)


func _spawn_burst(color: Color) -> void:
	var p := CPUParticles2D.new()
	get_tree().current_scene.add_child(p)
	p.global_position = global_position
	p.amount = 28
	p.lifetime = 0.7
	p.one_shot = true
	p.emitting = true
	p.explosiveness = 0.9
	p.direction = Vector2.UP
	p.spread = 180.0
	p.initial_velocity_min = 70.0
	p.initial_velocity_max = 170.0
	p.gravity = Vector2(0, 40)
	p.scale_amount_min = 2.0
	p.scale_amount_max = 5.0
	p.color = color
	get_tree().create_timer(1.2).timeout.connect(p.queue_free)
	# Broadcast to remote players
	if NetworkManager.is_multiplayer_active:
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "skill_burst", global_position, {
			"radius": 100.0,
			"color": color
		})

	_spawn_ring(color)
	_spawn_ring(color.lightened(0.3))


func _spawn_ring(color: Color) -> void:
	var ring := Node2D.new()
	ring.set_script(load("res://scripts/fx_ring.gd"))
	get_tree().current_scene.add_child(ring)
	ring.global_position = global_position
	ring.color = color
	# Broadcast to remote players
	if NetworkManager.is_multiplayer_active:
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "skill_ring", global_position, {
			"radius": 120.0,
			"color": color
		})


func _spawn_floating_text(text: String, color: Color, big: bool = false, y_offset: float = -30.0) -> void:
	var ft = FloatingText.instantiate()
	get_tree().current_scene.add_child(ft)
	ft.follow_target = self
	ft.follow_offset = Vector2(0, y_offset)
	ft.global_position = global_position + Vector2(0, y_offset)
	ft.setup(text, color, big)



## =====================================================================================
## Vampir Çocuk (roster id 13, bkz. characters.gd DEFS[13])
## =====================================================================================
## Kullanıcı isteği (2026-09-21): yetenekleri kalkan YERİNE CAN harcar - Q ve E maksimum canın %4'ü,
## R (ulti) açıkken her saniye maksimum canın %5'i. Pasif: %1 can emme + her 1 saldırı gücü için 1 can.
## Q: yakındaki 4 düşmanın kanını emer (%130 saldırı gücü), kalıcı +1 maksimum can (6sn).
## E: 5sn büyük yarasa formu (%60 hız, %80 hasar azaltma, temas hasarı %80, silahlar gövdeye çekilir) (22sn).
## R: 6 küçük yarasa (%60 hasar, dönünce %5 saldırı gücü kadar can, hızları saldırı hızıyla artar).
##
## MULTIPLAYER: yetenekler/hasar/can SADECE bu (yetkili) istemcide işlenir; diğerleri şunları görür:
##  - yarasa formu: "bat_<yön>" animasyon ADI zaten ağdan gidiyor (main.gd cur_anim) -> remote_player.gd
##    aynı klibi oynatır VE silahları gövdeye çeker (VampirMath, ortak formül)
##  - Q/temas/geçiş efektleri: broadcast_player_vfx "vampir_fx" (network_manager.gd)
##  - R yarasaları: main.gd ~20Hz konum paketi (vampir_bat_swarm.gd kozmetik mod)
const VAMPIR_SKILL_COST_PERCENT := 0.04 ## E: maksimum canın %4'ü (Q 2026-10-01'den beri standart kalkan tarifesini öder)
const VAMPIR_LIFESTEAL_RATIO := 0.01 ## pasif: verdiği hasarın %1i kadar can emme (kullanıcı isteği: %4 -> %2 -> 2026-09-24 %1)
const VAMPIR_HEALTH_PER_ATTACK_POWER := 1.0 ## pasif: her 1 saldırı gücü = 1 maksimum can
const VAMPIR_Q_TARGET_COUNT := 4 ## kullanıcı isteği 2026-10-08: 3 -> 4 (Doymak Bilmez +2, Kan Ziyafeti +1: 2026-12-02)
const VAMPIR_Q_RADIUS := 320.0
const VAMPIR_Q_DAMAGE_RATIO := 1.3
const VAMPIR_Q_MAX_HEALTH_GAIN := 1.0
## Kullanıcı isteği (2026-09-28, yetenek evrimleri): "Yarasa formundaki hasar azaltmayı ve duvarların üstünden uçabilme
## özelliğini kaldırıyoruz ve hareket hızı bonusunu %30'a düşürüyoruz çünkü geliştirmeye eklenecek" - taban %30 hız, hasar
## azaltma YOK (evrim "Gölge Kanatlar" %70), duvar geçişi YOK (evrim "Gece Uçuşu" + %60 hız). Yaratıkların içinden geçme
## temel yetenekte kaldı (kullanıcı sadece duvarları çıkardı).
## Q'nun "+1 Maks. Can"ı 2026-09-28'de "Kan Bağı" evrimine geçmişti; kullanıcı isteği 2026-12-02 ile yeniden TEMEL özellik
## oldu, boşalan yuvaya "Doymak Bilmez" (+2 hedef) geldi (bkz. _skill_vampir_blood_drain / _vampir_q_targets).
const VAMPIR_BAT_SPEED_MULT := 1.3 ## Yarasa Formu: %30 hareket hızı
const EVO_VAMPIR_BAT_FAST_SPEED_MULT := 1.6 ## Gece Uçuşu: %60
const EVO_VAMPIR_BAT_DAMAGE_TAKEN_MULT := 0.3 ## Gölge Kanatlar: aldığı hasar %70 azalır
const EVO_VAMPIR_Q_HEAL_RATIO := 0.03 ## Kanla Beslenme: Q hasarının %3'ü can
const EVO_VAMPIR_Q_SHIELD_RATIO := 0.06 ## Kan Kalkanı: Q hasarının %6'sı kalkan (kullanıcı isteği 2026-10-08: %3 -> %6, Q kalkan bedeli geri geldiği için)
const EVO_VAMPIR_Q_EXTRA_TARGETS := 2 ## Doymak Bilmez (vampir_q1): 4 -> 6 hedef
const EVO_VAMPIR_Q_FINAL_EXTRA_TARGETS := 1 ## Kan Ziyafeti (vampir_qf, final): +1 hedef daha (q1 ile 7)
const EVO_VAMPIR_BAT_KNOCK_DISTANCE := 95.0 ## Kanat Darbesi: yoldan savurma mesafesi (px, enemy.gd apply_skill_push)
const EVO_VAMPIR_R_EXTRA_BATS := 2 ## Büyüyen Sürü
const EVO_VAMPIR_R_SPEED_MULT := 1.4 ## Hızlı Kanatlar
const EVO_VAMPIR_R_BURST_RATIO := 0.1 ## Kan Patlaması: her patlama saldırı gücünün %10'u
const EVO_VAMPIR_R_BURST_RADIUS := 55.0
const VAMPIR_BAT_CONTACT_DAMAGE_RATIO := 0.8
## Aynı yaratığa temas hasarı bu aralıkla tekrarlanır (yaratığın içinde durmak her karede vurmasın).
const VAMPIR_BAT_CONTACT_INTERVAL := 0.6
const VAMPIR_BAT_CONTACT_REACH := 38.0 ## yaratık gövde yarıçapına eklenen "yarasa kanadı" payı
const VAMPIR_R_DAMAGE_RATIO := 0.6
const VAMPIR_R_HEAL_RATIO := 0.04 ## 2026-10-10: 0,05 -> 0,04 (kullanıcı: "ulti can yenileme saldırı gücü oranını %5 den %4 e düşür")
const VAMPIR_R_RADIUS := 260.0
## Kullanıcı isteği (2026-09-21): "yarasalar daha yavaş uçup geri dönsün" - eskiden 320 (dönüş 1.1x = 352).
## Kullanıcı isteği (2026-09-28, yetenek evrimleri): "yarasa sayısını 3'e düşürüyoruz ve uçup dönme hızlarını %20
## azaltıyoruz" - 190 -> 152 (sayı VampirMath.BAT_COUNT, 6 -> 3).
const VAMPIR_R_BASE_BAT_SPEED := 152.0
const VAMPIR_HEAL_TEXT_INTERVAL := 0.5

var _vampir_bat_form_active: bool = false
var _vampir_bats_active: bool = false
var _vampir_pull: float = 0.0
var _vampir_swarm: Node2D = null
var _vampir_contact_cooldowns: Dictionary = {}
var _vampir_ap_health_applied: float = 0.0
var _vampir_heal_display_accum: float = 0.0
var _vampir_heal_text_timer: float = 0.0
var _vampir_weapon_rest_offsets: Dictionary = {}


func _is_vampir() -> bool:
	return GameManager.selected_char_id == VampirMath.CHAR_ID


## enemy.gd (host'un yaratık simülasyonu) bu oyuncunun/kuklasının "içinden geçilebilir" olup olmadığını buradan öğrenir
## (remote_player.gd is_ghost_now'ın karşılığı) - aksi halde yaratık, üstüne binen yarasayı sert yapıştırmayla dışarı iterdi.
func is_ghost_now() -> bool:
	## Shaman golem sıçrayışında havadayken de (uzak kuklada: golem_jump_* klibi). Matthew'in Elektrik Topu da: yaratıkların
	## içinden geçer (değdiğini zaten fırlatır).
	return _vampir_bat_form_active or _elara_evasion_timer > 0.0 or _hadime_q_active or _shaman_golem_jumping or _matthew_ball_active \
		or has_item("ninjanin_el_kitabi") or _ghost_cover_timer > 0.0 \
		or assasin_passive_active() ## evcil Hayalet örtüsü (madde 509) / Assasin pasifi (madde 770): yaratıkların içinden geçer


func vampir_can_target(e: Node) -> bool:
	return VisionFogScript.can_target(e)


## Yetenek maliyeti (can): maksimum canın yüzdesi, Yetenek Kitabı (kalkan bedelini azaltan eşya) can
## bedelini de aynı oranda azaltır.
func _vampir_skill_health_cost(percent: float) -> float:
	return max_health * percent * maxf(0.0, 1.0 - item_skill_shield_cost_reduction)


## Kendini ÖLDÜRMEZ: can bedele eşit/altındaysa yetenek tetiklenmez (Necromancer'ın "RUH YETERSİZ"
## kontrolüyle aynı desen).
func _vampir_try_pay_health(cost: float, show_text: bool) -> bool:
	if cost <= 0.0:
		return true
	if health <= cost:
		_spawn_floating_text("CAN YETERSİZ", Color(1.0, 0.35, 0.35))
		return false
	health -= cost
	health_changed.emit(health, max_health)
	if show_text:
		_spawn_floating_text("-%d" % int(round(cost)), Color(0.85, 0.15, 0.2))
	return true


## Can yenilemeyi (can emme / yarasa dönüşü) her seferinde ayrı yazı çıkarmadan biriktirip
## VAMPIR_HEAL_TEXT_INTERVAL'de bir toplu gösterir (silahlar saniyede onlarca kez vurabilir).
func _vampir_add_heal(amount: float, src: StringName = &"s:vampir_pasif") -> void:
	if is_dead or is_downed or amount <= 0.0 or health >= max_health:
		return
	var before: float = health
	health = minf(max_health, health + amount)
	health_changed.emit(health, max_health)
	BalanceLogScript.on_gain(String(src), health - before, 0.0) ## hasar istatistiği (damage_stats.gd)
	_vampir_heal_display_accum += health - before


## enemy.gd take_damage() TAM OLARAK vuran istemcide çağırır (dealer-side, bkz. match_damage_dealt notu) -
## pasif can emme host'a değil vuran Vampir'in kendisine işler (genel on_damage_dealt host-only'dir).
func on_dealer_hit(amount: float, is_area: bool = false) -> void:
	## Genel can emme (kart/eşya, şans tabanlı) - eskiden enemy._apply_damage'ın host-only çağrısıydı, artık vuran istemcide.
	on_damage_dealt(amount, is_area)
	## Yetenek evrimi Elara "Akışta Kal": bir yaratığa HER hasar verişte Sıvışma'nın (E) kalan bekleme süresi %2 azalır.
	if amount > 0.0 and skill2_state == "cooldown" and has_evo("elara_e3"):
		## Vuruş başına değil en çok CD_REFUND_MIN_GAP_MSEC'te bir (saniyede onlarca vuruşta Q hep hazırdı; bkz. item_on_weapon_attack notu).
		var now_ms: int = Time.get_ticks_msec()
		if now_ms - _elara_q_refund_last_msec >= CD_REFUND_MIN_GAP_MSEC:
			_elara_q_refund_last_msec = now_ms
			skill2_timer *= 1.0 - EVO_ELARA_E_CD_PER_HIT
	if not _is_vampir():
		return
	## Kullanıcı isteği: alan hasarı vuran skill/silahlarda can emme sadece %33 geçerli (LIFESTEAL_EFFECTIVENESS).
	var scale_mult: float = GameManager.LIFESTEAL_EFFECTIVENESS if is_area else 1.0
	_vampir_add_heal(amount * VAMPIR_LIFESTEAL_RATIO * scale_mult)


## Pasif: her 1 saldırı gücü için 1 maksimum can. Saldırı gücü değiştikçe (level, kart, eşya) FARK
## uygulanır - maksimum can üzerinde başka kaynaklar (level +20, kartlar, kalıcı Q kazancı) da
## çalıştığı için taban değer yeniden yazılmaz, sadece delta eklenip çıkarılır.
func _sync_vampir_attack_power_health() -> void:
	var want: float = floorf(damage_bonus * VAMPIR_HEALTH_PER_ATTACK_POWER)
	var delta: float = want - _vampir_ap_health_applied
	if absf(delta) < 0.5:
		return
	_vampir_ap_health_applied = want
	max_health = maxf(1.0, max_health + delta)
	if delta > 0.0:
		health += delta
	health = clampf(health, 0.0, max_health)
	health_changed.emit(health, max_health)


func _process_vampir(delta: float) -> void:
	if not _is_vampir():
		return
	if is_dead or is_downed:
		if _vampir_bat_form_active:
			_end_vampir_bat_form()
			skill2_state = "cooldown"
			skill2_timer = _skill2_cooldown
		if _vampir_bats_active:
			_vampir_end_ulti()
	elif _vampir_bats_active and (is_in_merchant_zone or is_indoors):
		_vampir_end_ulti()
	_process_vampir_weapon_pull(delta)
	if is_dead:
		return
	_sync_vampir_attack_power_health()
	if _vampir_bat_form_active:
		_vampir_process_contact(delta)
	if _vampir_bats_active:
		_vampir_process_bats(delta)
	_vampir_heal_text_timer -= delta
	if _vampir_heal_text_timer <= 0.0:
		_vampir_heal_text_timer = VAMPIR_HEAL_TEXT_INTERVAL
		if _vampir_heal_display_accum >= 1.0:
			var shown: int = int(_vampir_heal_display_accum)
			_vampir_heal_display_accum -= float(shown)
			_spawn_floating_text("+%d" % shown, Color(0.4, 0.9, 0.45), true)


## ---------- Q: Kan Emme ----------
func _vampir_q_targets() -> Array:
	var cands: Array = []
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		if not VisionFogScript.can_target(e):
			continue
		var d: float = global_position.distance_to(e.global_position)
		if d <= VAMPIR_Q_RADIUS:
			cands.append([d, e])
	cands.sort_custom(func(a, b): return a[0] < b[0])
	var out: Array = []
	var target_count: int = VAMPIR_Q_TARGET_COUNT
	if has_evo("vampir_q1"):
		target_count += EVO_VAMPIR_Q_EXTRA_TARGETS
	if has_evo("vampir_qf"):
		target_count += EVO_VAMPIR_Q_FINAL_EXTRA_TARGETS
	for i in range(mini(cands.size(), target_count)):
		out.append(cands[i][1])
	return out


func _skill_vampir_blood_drain() -> void:
	var points := PackedVector2Array()
	var total_dealt: float = 0.0
	for t in _vampir_q_targets():
		var is_crit: bool = _roll_ability_crit()
		var dmg: float = _apply_ability_crit(damage_bonus * VAMPIR_Q_DAMAGE_RATIO, is_crit)
		if t.has_method("take_damage"):
			BalanceLogScript.tag(&"s:vampir_kan_emme")
			t.take_damage(dmg, is_crit, 0.0, true) ## birden çok hedefe: çoklu hedefli = alan
			total_dealt += dmg
		points.append(t.global_position)
	if points.is_empty():
		return
	## Kalıcı +1 maksimum can (cast başına; en az 1 hedef vurulduysa) - yeni can da +1 eklenir. 2026-09-28'de "Kan Bağı"
	## evrimine taşınmıştı, kullanıcı isteği 2026-12-02 ile yeniden temel özellik.
	max_health += VAMPIR_Q_MAX_HEALTH_GAIN
	health = minf(max_health, health + VAMPIR_Q_MAX_HEALTH_GAIN)
	health_changed.emit(health, max_health)
	var gain_text: String = Loc.t("+%d Maks. Can") % int(VAMPIR_Q_MAX_HEALTH_GAIN)
	## Can emme yazısıyla (aynı anda +N) üst üste binmesin diye biraz daha yukarıda.
	_spawn_floating_text(gain_text, Color(0.95, 0.25, 0.35), true, -62.0)
	## Evrimler "Kanla Beslenme" (hasarın %3'ü can) / "Kan Kalkanı" (hasarın %6'sı kalkan).
	if has_evo("vampir_q3"):
		_vampir_add_heal(total_dealt * EVO_VAMPIR_Q_HEAL_RATIO, &"s:vampir_kan_emme")
	if has_evo("vampir_q4") and item_shield_max > 0.0:
		heal_shield(total_dealt * EVO_VAMPIR_Q_SHIELD_RATIO, true, true, &"s:vampir_kan_emme")
	VampirMath.spawn_fx(get_tree().current_scene, "drain", global_position, {"points": points, "sink": self})
	_vampir_broadcast_fx("drain", global_position, points, gain_text)
	## Kan Kalkanı: emilen kan kalkana da akar - drain'in üstüne mavi-kan kalkan parıltısı (diğer oyunculara da).
	if has_evo("vampir_q4"):
		_play_and_broadcast_skill_fx(FxEvoBloodShieldScene)
	_play_skill_sfx("vampir_drain")


## ---------- E: Yarasa Formu ----------
func _skill_vampir_bat_form() -> void:
	_vampir_bat_form_active = true
	_toggle_mark_opened("skill2")
	skill2_speed_multiplier = EVO_VAMPIR_BAT_FAST_SPEED_MULT if has_evo("vampir_e2") else VAMPIR_BAT_SPEED_MULT
	_vampir_contact_cooldowns.clear()
	## Evrim "Silahlı Yarasa" (E finali): silahlar gövdeye çekilmez, form boyunca ateş etmeye devam eder.
	if _vampir_weapons_absorbed():
		_vampir_capture_weapon_offsets()
		## Silahlar HEMEN durur (ateş etmez) - gövdeye çekilme animasyonu _process_vampir_weapon_pull'da.
		_vampir_set_weapons_processing(false)
	_vampir_puff(true)
	_play_skill_sfx("vampir_bat_form")


## Yarasa formunda silahlar gövdeye çekilip susar mı (temel) - "Silahlı Yarasa" evrimiyle hayır. remote_player.gd AYNI kararı
## has_evo("vampir_ef") ile verir (uzak ekranda da silahlar dışarıda kalsın).
func _vampir_weapons_absorbed() -> bool:
	## Shaman golem formu da aynı çekilme mekanizmasını kullanır (silahlar devre dışı + gövdeye çekilip solar).
	## Matthew'in Elektrik Topu (2026-10-12) da.
	return (_vampir_bat_form_active and not has_evo("vampir_ef")) or _shaman_golem_active or _matthew_ball_active


## Şovalye kubbesinin silah halkası (dome_weapon_ring.gd) bu oyuncunun silahlarını almasın: ölü/yerde, Talon formasyonu ya da
## Vampir/Shaman/Matthew formunda silahlar zaten başka bir sistemin elinde. remote_player.gd AYNI adlı karşılığı var.
## Talon E/R artık ENGELLEMEZ (2026-10-15): kubbe içinde Talon'un silahları (Ayna Formu kopyaları dahil) de halkada durur; E halkanın
## tamamını döndürür (kubbe girdabı, dome_weapon_ring.gd). Kubbe dışında bu fonksiyon zaten okunmaz.
func dome_rim_blocked() -> bool:
	return is_dead or is_downed or _vampir_weapons_absorbed()


func _end_vampir_bat_form() -> void:
	_vampir_bat_form_active = false
	skill2_speed_multiplier = 1.0
	_vampir_contact_cooldowns.clear()
	## İnsan formuna dönünce sprite normal (tam) ölçeğine döner - _update_animation'ın yarasa dalı
	## artık çalışmadığı için bu sıfırlama burada ŞART (yoksa yarasaya küçültülmüş ölçek insan
	## formunda kalırdı).
	if is_instance_valid(anim):
		anim.scale = char_base_anim_scale * _pet_size_mult
	_vampir_puff(false)


## E'ye tekrar basınca: _process_skill2'nin "active -> cooldown" geçişiyle AYNI sonuç (temizlik + tam bekleme
## süresi), sadece süre dolmadan. Silahların geri çıkışı ayrıca bir şey gerektirmez: _vampir_pull artık
## _vampir_bat_form_active=false'a doğru azalır ve 0'a inince silahlar normal işleyişe döner
## (bkz. _process_vampir_weapon_pull). Diğer istemcilerde "bat_*" anim adı kalktığı için aynı şey kendiliğinden olur.
func _vampir_cancel_bat_form() -> void:
	if not _vampir_bat_form_active or skill2_state != "active":
		return
	_end_skill2_effects()
	skill2_state = "cooldown"
	skill2_timer = _skill2_cooldown
	## HUD halkası doğal bitişle AYNI noktadan (aktif süre kadar dolu) dolmaya başlasın.
	skill2_total_elapsed = _skill2_duration


## Yarasa Formu geçiş efekti (madde 516 "Kızıl Girdap"): giriş "bat_in", dönüş "bat_out"; efekt oyuncuyu izler. Uzak istemcide
## network_manager "vampir_fx" dalı AYNI türü kuklayı izleyerek doğurur.
func _vampir_puff(entering: bool) -> void:
	var fx_kind: String = "bat_in" if entering else "bat_out"
	var pos: Vector2 = global_position + VampirMath.BODY_CENTER
	VampirMath.spawn_fx(get_tree().current_scene, fx_kind, pos, {"follow": self})
	_vampir_broadcast_fx(fx_kind, pos)


func _vampir_hit_fx(pos: Vector2) -> void:
	VampirMath.spawn_fx(get_tree().current_scene, "hit", pos)
	if not NetworkManager.should_throttle("vampir_hit", 0.06):
		_vampir_broadcast_fx("hit", pos)


func _vampir_broadcast_fx(kind: String, pos: Vector2, points: PackedVector2Array = PackedVector2Array(), text: String = "") -> void:
	if not NetworkManager.is_multiplayer_active:
		return
	NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "vampir_fx", pos, {
		"kind": kind,
		"points": points,
		"text": text,
	})


## Temas hasarı: form boyunca değdiği her yaratığa saldırı gücünün %80'i (aynı yaratığa
## VAMPIR_BAT_CONTACT_INTERVAL'de bir).
func _vampir_process_contact(delta: float) -> void:
	for id in _vampir_contact_cooldowns.keys():
		_vampir_contact_cooldowns[id] -= delta
		if _vampir_contact_cooldowns[id] <= 0.0:
			_vampir_contact_cooldowns.erase(id)
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or e.get("is_dead") == true:
			continue
		var reach: float = (float(e._body_radius) if "_body_radius" in e else 20.0) + VAMPIR_BAT_CONTACT_REACH
		if global_position.distance_squared_to(e.global_position) > reach * reach:
			continue
		if not VisionFogScript.can_target(e):
			continue
		var id: int = e.get_instance_id()
		if _vampir_contact_cooldowns.has(id):
			continue
		_vampir_contact_cooldowns[id] = VAMPIR_BAT_CONTACT_INTERVAL
		var is_crit: bool = _roll_ability_crit()
		var dmg: float = _apply_ability_crit(damage_bonus * VAMPIR_BAT_CONTACT_DAMAGE_RATIO, is_crit)
		if e.has_method("take_damage"):
			BalanceLogScript.tag(&"s:vampir_yarasa_temas")
			e.take_damage(dmg, is_crit, 0.0, true) ## temas: birden çok yaratığa değer = alan
		_vampir_hit_fx(e.global_position)
		## Evrim "Kanat Darbesi": çarptığı yaratık uçuş yolunun YANINA savrulur (hangi taraftaysa o yana) - geçtiği yol temizlenir.
		## Hareketsizken dışa doğru. Bosslar enemy.gd apply_skill_push'ta azaltılır.
		if has_evo("vampir_e4") and e.has_method("apply_skill_push"):
			var to_e: Vector2 = e.global_position - global_position
			var push_dir: Vector2 = to_e.normalized() if to_e.length() > 0.1 else Vector2.UP
			if velocity.length() > 20.0:
				var side: Vector2 = velocity.normalized().orthogonal()
				push_dir = (side if side.dot(to_e) >= 0.0 else -side) * 0.8 + velocity.normalized() * 0.35
			e.apply_skill_push(push_dir.normalized(), EVO_VAMPIR_BAT_KNOCK_DISTANCE)
			_evo_world_fx(FxEvoBatSwoopScene, e.global_position, 0.0, push_dir.angle())


## Form sırasında silah ikonları gövdeye çekilir/geri çıkar - formül vampir_math.gd'de (remote_player.gd
## AYNISINI çağırır). Çekilme SIRASINDA ve geri çıkma bitene kadar silahlar process_mode=DISABLED
## (ateş etmez); animasyon bitince (pull 0'a dönünce) normal işleyişe döner.
func _vampir_iconed_weapons() -> Array:
	var out: Array = []
	for w in owned_weapon_nodes:
		if is_instance_valid(w) and w.has_method("set_icon_offset") and "icon_sprite" in w and w.icon_sprite != null:
			out.append(w)
	return out


func _vampir_set_weapons_processing(enabled: bool) -> void:
	var mode: ProcessMode = Node.PROCESS_MODE_INHERIT if enabled else Node.PROCESS_MODE_DISABLED
	for w in owned_weapon_nodes:
		if not is_instance_valid(w):
			continue
		w.process_mode = mode
		## Şimşek Asası'nın açık ışını (dünyaya bağlı FX) devre dışı kalan silahtan sahipsiz kalmasın
		## (bkz. set_combat_active'teki AYNI koruma).
		if not enabled and w.get("continuous_beam") == true and w.has_method("_end_beam"):
			w._end_beam()


func _vampir_capture_weapon_offsets() -> void:
	_vampir_weapon_rest_offsets.clear()
	var inv_scale: float = 1.0 / maxf(scale.x, 0.001)
	for w in _vampir_iconed_weapons():
		_vampir_weapon_rest_offsets[w.get_instance_id()] = (w.global_position - global_position) * inv_scale


func _vampir_slot_for(_w: Node, index: int) -> Vector2:
	## (Eskiden dönen kılıç için istisna vardı - 2026-09-26'dan beri kılıç da normal slotunda duruyor.)
	return WEAPON_ICON_SLOTS[mini(index, WEAPON_ICON_SLOTS.size() - 1)]


func _process_vampir_weapon_pull(delta: float) -> void:
	var prev: float = _vampir_pull
	_vampir_pull = VampirMath.step_pull(_vampir_pull, _vampir_weapons_absorbed(), delta)
	if _vampir_pull <= 0.0:
		if prev > 0.0:
			## Geri çıkış bitti: silahlar normal işleyişe döner, ikon konumu/saydamlık sıfırlanır.
			_vampir_set_weapons_processing(true)
			for w in owned_weapon_nodes:
				if not is_instance_valid(w):
					continue
				w.modulate.a = 1.0
				if w.get("shadow_sprite") != null:
					w.shadow_sprite.modulate.a = 0.4
				## Hover takibi bayat konumdan kayarak gelmesin, doğrudan yerine otursun.
				if "_floaty_global_pos" in w:
					w._floaty_global_pos = Vector2.ZERO
			_reposition_weapon_icons()
			_vampir_weapon_rest_offsets.clear()
		return
	var alpha: float = VampirMath.icon_alpha(_vampir_pull)
	var iconed: Array = _vampir_iconed_weapons()
	for i in range(iconed.size()):
		var w: Node2D = iconed[i]
		## Sırttaki görüntü (madde 451) OYUNCUNUN çocuğu: silah devre dışıyken (_wf_update koşmaz) son hâliyle sırtta asılı
		## kalıyordu - yarasa/golem/top formunda silah sırtta da görünmez (kullanıcı 2026-11-16). Form bitince _wf_update
		## yeniden karar verir. Kukla tarafı remote_player.gd _wf_identity aynı işi yapar.
		var back: Variant = w.get("_wf_back")
		if is_instance_valid(back) and back is CanvasItem:
			(back as CanvasItem).visible = false
		w.global_position = global_position + VampirMath.icon_offset(_vampir_slot_for(w, i), _vampir_pull) * scale
		w.modulate.a = alpha
		var sh: Variant = w.get("shadow_sprite")
		if sh != null and is_instance_valid(sh):
			sh.modulate.a = 0.4 * alpha
			if w.has_method("_update_icon_shadow"):
				w._update_icon_shadow()


## ---------- R: Kan Yarasaları ----------
func _vampir_start_bats() -> void:
	_vampir_bats_active = true
	_play_skill_sfx("vampir_bats")
	if is_instance_valid(_vampir_swarm):
		_vampir_swarm.set_bat_count(_vampir_bat_count())
		_vampir_swarm.unretire()
	else:
		var swarm := Node2D.new()
		swarm.set_script(VampirBatSwarmScript)
		swarm.set("authoritative", true)
		swarm.set("caster", self)
		swarm.set("launch_radius", VAMPIR_R_RADIUS)
		swarm.set("bat_count", _vampir_bat_count())
		add_child(swarm)
		_vampir_swarm = swarm


## Yarasa sayısı: taban VampirMath.BAT_COUNT (2026-09-28: 3), "Büyüyen Sürü" evrimiyle +2. Uzak kopyalar sayıyı ağdaki konum
## dizisinin uzunluğundan öğrenir (vampir_bat_swarm.gd apply_net_positions).
func _vampir_bat_count() -> int:
	return VampirMath.BAT_COUNT + (EVO_VAMPIR_R_EXTRA_BATS if has_evo("vampir_r1") else 0)


func _vampir_stop_bats() -> void:
	_vampir_bats_active = false
	## Yarasalar uçuşlarını bitirip (döndüklerinde can yenileyerek) kaybolur - bkz. swarm.retire().
	if is_instance_valid(_vampir_swarm):
		_vampir_swarm.retire()


## Süre dolmadan bitiş (ev/dükkan, ölüm): sürü dağılır ve 90 sn bekleme o an başlar.
func _vampir_end_ulti() -> void:
	if skill3_state == "active" and get_skill3_id() == 42:
		_cancel_active_skill3_early()
		skill3_total_elapsed = _skill3_duration ## HUD halkası doğal bitişle aynı noktadan dolsun
	elif _vampir_bats_active:
		_vampir_stop_bats()


## Yarasaların hızı saldırı hızına göre artar (aralık çarpanı ne kadar DÜŞÜKSE o kadar hızlı) - bkz. get_attack_interval_mult.
func _vampir_attack_speed_mult() -> float:
	return clampf(1.0 / maxf(0.1, get_attack_interval_mult()), 0.5, 4.0)


func _vampir_process_bats(_delta: float) -> void:
	if is_instance_valid(_vampir_swarm):
		var evo_speed: float = EVO_VAMPIR_R_SPEED_MULT if has_evo("vampir_r2") else 1.0
		_vampir_swarm.set("bat_speed", VAMPIR_R_BASE_BAT_SPEED * _vampir_attack_speed_mult() * evo_speed)


## Yarasa sürüsü bir yaratığa ulaştı (swarm.gd çağırır).
func vampir_bat_hit(target: Node, pos: Vector2) -> void:
	if not is_instance_valid(target) or target.get("is_dead") == true:
		return
	var is_crit: bool = _roll_ability_crit()
	var dmg: float = _apply_ability_crit(damage_bonus * VAMPIR_R_DAMAGE_RATIO, is_crit)
	var burst_center: Vector2 = target.global_position
	if target.has_method("take_damage"):
		BalanceLogScript.tag(&"s:vampir_yarasa_r")
		target.take_damage(dmg, is_crit)
	_vampir_hit_fx(pos)
	## Evrim "Kan Patlaması" (R finali): vurulan yaratığın çevresinde kan patlar - yarıçaptaki HERKESE (vurulan dahil)
	## saldırı gücünün %10'u.
	if has_evo("vampir_rf"):
		var burst_crit: bool = _roll_ability_crit()
		var burst_dmg: float = _apply_ability_crit(damage_bonus * EVO_VAMPIR_R_BURST_RATIO, burst_crit)
		for e in Enemy.get_enemies_near(get_tree(), burst_center, EVO_VAMPIR_R_BURST_RADIUS):
			if is_instance_valid(e) and e.get("is_dead") != true and e.has_method("take_damage"):
				BalanceLogScript.tag(&"s:vampir_r_patlama")
				e.take_damage(burst_dmg, burst_crit, 0.0, true)
		_evo_world_fx(FxEvoBloodBurstScene, burst_center, EVO_VAMPIR_R_BURST_RADIUS)


## Yarasa geri döndü (swarm.gd çağırır): saldırı gücünün %5'i kadar can.
func vampir_bat_returned(_pos: Vector2) -> void:
	_vampir_add_heal(damage_bonus * VAMPIR_R_HEAL_RATIO, &"s:vampir_yarasa_r")


## main.gd ağ yayını için: yarasa konumları (sürü yoksa boş dizi).
func get_vampir_swarm_net_positions() -> PackedVector2Array:
	if is_instance_valid(_vampir_swarm) and _vampir_swarm.has_method("get_net_positions"):
		return _vampir_swarm.get_net_positions()
	return PackedVector2Array()


## =====================================================================================
## RUHANİ YETENEKLER (F tuşu, action "skill4") - kullanıcı isteği (2026-09-21), tanımlar/sayılar: spiritual_skills.gd
## =====================================================================================
## Karakterden BAĞIMSIZ: karakter seçim ekranında/lobide seçilen 1 ruhani yetenek (GameManager.selected_spiritual).
## Kendi durum makinesi: "ready" -> "active" (aktif süre) -> "cooldown". Standart skill/skill2/skill3 makinelerinden AYRI.
## Bekleme süreleri "Bekleme Süresi Azaltma" (cooldown_reduction_percent) statından ETKİLENMEZ (kullanıcı isteği) - bkz.
## _spirit_begin_active: taban süre doğrudan kullanılır.
##
## MULTIPLAYER:
##  - Hasar/hız/kalkan/can buff'ları SADECE kasterin kendi yetkili istemcisinde işlenir (kendi oyuncusuna uygulanır).
##  - "Can" hepsini etkiler: _rpc_spirit_team_buff (network_manager.gd) HER istemcide kendi oyuncusuna apply_spirit_can_buff uygular.
##  - Karakter-bağlı aura FX'leri (adc/tank/taktik) _play_and_broadcast_skill_fx ile (yerel + diğer oyuncular AYNI sahne),
##    ışınlanma izleri "spirit_blink", Dükkan iptali "spirit_cancel" vfx tipleriyle (network_manager.gd).
const SpiritualSkillsScript: GDScript = preload("res://scripts/spiritual_skills.gd")
const FxSpiritCanScene := preload("res://scenes/fx_spirit_can.tscn")
const FxSpiritAdcScene := preload("res://scenes/fx_spirit_adc.tscn")
const FxSpiritTankScene := preload("res://scenes/fx_spirit_tank.tscn")
const FxSpiritTaktikScene := preload("res://scenes/fx_spirit_taktik.tscn")
const FxSpiritBlinkScript: GDScript = preload("res://scripts/fx_spirit_blink.gd")
const SPIRIT_SOUND_TELEPORT := "res://assets/audio/spiritual/spirit_teleport.wav"
const ToplayiciScript := preload("res://scripts/toplayici.gd") ## Toplayıcı ruhanisi (madde 625)
const SPIRIT_SOUND_TANK_REFLECT := "res://assets/audio/spiritual/spirit_tank_reflect.wav"

var spirit_state: String = "ready" ## "ready" | "active" | "cooldown"
var spirit_timer: float = 0.0 ## bulunulan aşamanın kalan süresi (active: aktif süre, cooldown: bekleme)
var _spirit_active_total: float = 0.0
var _spirit_cooldown_total: float = 0.0
var _spirit_para_timer: float = SpiritualSkillsScript.PARA_INTERVAL
var _toplayici_timer: float = -1.0 ## Toplayıcı: sonraki çekişe kalan (-1 = ilk karede aralığa kurulur)
var _toplayici_pull_left: float = 0.0 ## 2v2: çekiş sonrası rakip hasarının çekişi kestiği pencere
var _spirit_invuln_timer: float = 0.0
## Aktif buff'ların stat karşılıkları (weapon.gd _player_stat, on_damage_dealt, _current_temp_speed_boost okur).
var spirit_attack_speed: float = 0.0 ## Adc: +%30 saldırı hızı
var pet_attack_speed: float = 0.0 ## Kelebek Ruhu: +%10 saldırı hızı (aynı toplanan havuz, bkz. _attack_interval_mult_uncapped)
var spirit_ap_percent: float = 0.0 ## Adc: +%15 saldırı gücü (_refresh_item_ap_percent havuzu)
var spirit_lifesteal: float = 0.0 ## Adc: +%2 can emme
var spirit_speed_bonus: float = 0.0 ## Taktiksel: +%30 hareket hızı
var _spirit_tank_on: bool = false
var _spirit_tank_fx: Node = null
var _spirit_sound_cache: Dictionary = {}
var _spirit_last_reflect_msec: int = 0


## Seçili ruhani yetenek ("" = seçim ekranından geçilmedi -> ruhani yetenek yok).
func get_spirit_id() -> String:
	var id: String = GameManager.selected_spiritual
	return id if SpiritualSkillsScript.is_valid(id) else ""


## HUD (hud.gd) için: ilerleme 0..1 (hazır = 1, aktifken 0 - aktiflik çerçevesi ayrı çizilir, bekleme sırasında dolar).
func get_spirit_progress() -> float:
	if not SpiritualSkillsScript.is_active_skill(get_spirit_id()):
		return 1.0
	match spirit_state:
		"ready":
			return 1.0
		"active":
			return 0.0
	return clampf(1.0 - spirit_timer / maxf(_spirit_cooldown_total, 0.001), 0.0, 1.0)


func is_spirit_active() -> bool:
	return spirit_state == "active"


func get_spirit_active_fraction() -> float:
	if spirit_state != "active" or _spirit_active_total <= 0.0:
		return 0.0
	return clampf(spirit_timer / _spirit_active_total, 0.0, 1.0)


func get_spirit_cooldown_remaining() -> float:
	return spirit_timer if spirit_state == "cooldown" else 0.0


func _spirit_play_sound(path: String, volume_db: float = -4.0) -> AudioStreamPlayer:
	var stream: AudioStream = _spirit_sound_cache.get(path)
	if stream == null:
		stream = load(path) as AudioStream
		_spirit_sound_cache[path] = stream
	if stream == null:
		return null
	var sfx := AudioStreamPlayer.new()
	sfx.stream = stream
	sfx.volume_db = volume_db
	add_child(sfx)
	sfx.finished.connect(sfx.queue_free)
	sfx.play()
	return sfx


## Her fizik karesinde çağrılır (bkz. _physics_process, is_downed/is_dead erken dönüşlerinden ÖNCE): Para pasifi, dokunulmazlık
## sayacı, aktif/bekleme süreleri, Dükkan odaklanması.
func _process_spirit(delta: float) -> void:
	var id: String = get_spirit_id()
	if _spirit_invuln_timer > 0.0:
		_spirit_invuln_timer = maxf(0.0, _spirit_invuln_timer - delta)
	## Kalkan Bağı KOŞULSUZ çalışır - bkz. sınıf üstü not: PASİF taraf (bağın diğer ucu) kendi spirit_state/id
	## alanlarıyla İLGİSİZ olabilir (başka bir ruhani yetenek seçmiş olabilir), bu yüzden aşağıdaki id/
	## spirit_state'e bağlı erken dönüşlerin HİÇBİRİNE girmeden en başta işlenir.
	_process_kalkan_bagi(delta)
	if is_dead or is_downed:
		if spirit_state == "active":
			_spirit_end_active()
		elif spirit_state == "cooldown": ## madde 325: ölüyken ruhani yetenek beklemesi de dolar (güvenli alanda donuk)
			spirit_timer -= _rdelta(delta)
			if spirit_timer <= 0.0:
				spirit_state = "ready"
				spirit_timer = 0.0
		return
	## Para (pasif): her 10sn'de +5 altın (güvenli alanda donar - madde 325: dükkanda bekleyerek altın kasılmasın).
	if id == SpiritualSkillsScript.PARA:
		_spirit_para_timer -= _rdelta(delta)
		if _spirit_para_timer <= 0.0:
			_spirit_para_timer += SpiritualSkillsScript.PARA_INTERVAL
			BalanceLogScript.on_util("s:ruhani_para", "gold", SpiritualSkillsScript.PARA_GOLD) ## Shift ipucu "BU OYUNDA" (madde 531)
			BalanceLogScript.on_util("s:ruhani_para", "profit", SpiritualSkillsScript.PARA_GOLD)
			GoldRewardFx.give(get_tree(), SpiritualSkillsScript.PARA_GOLD, global_position) ## anında eklenir; "+N" yazısını HUD altın çerçevesi gösterir (gold_gain_popup.gd)
		return
	if id == SpiritualSkillsScript.TOPLAYICI:
		_process_toplayici(delta)
		return
	if spirit_state == "ready":
		return
	if spirit_state == "active":
		## Güvenlik ağı: Kalkan Bağı'nın "aktif" fazı gerçek bir süre değil (KALKAN_BAGI_ACTIVE_CAP ~ sonsuz), SADECE
		## bağ sürdükçe anlamlı - bağ hangi yoldan kaybolmuş olursa olsun (bkz. receive_kalkan_bagi_bond notu)
		## yetenek "aktif" takılı kalmasın, bekleme süresine girsin.
		if id == SpiritualSkillsScript.KALKAN_BAGI and not _kalkan_bagi_active:
			_kalkan_bagi_enter_cooldown("")
			return
		spirit_timer -= delta
		if spirit_timer <= 0.0:
			_spirit_end_active()
	elif spirit_state == "cooldown":
		spirit_timer -= _rdelta(delta) ## ruhani yetenek beklemesi güvenli alanda donar (madde 325)
		if spirit_timer <= 0.0:
			spirit_state = "ready"
			spirit_timer = 0.0


## Toplayıcı (pasif, madde 625, kurallar scripts/toplayici.gd): aralık dolunca görüşteki XP kristallerini çeker. Görüşte küre yoksa
## sayaç kurulmaz, 1 sn sonra yeniden bakar (çekiş boşa harcanmasın). Güvenli alanda donar (_rdelta, madde 327).
func _process_toplayici(delta: float) -> void:
	var pvp: bool = GameModeScript.is_pvp()
	if _toplayici_pull_left > 0.0:
		_toplayici_pull_left = maxf(0.0, _toplayici_pull_left - delta)
	if _toplayici_timer < 0.0:
		_toplayici_timer = SpiritualSkillsScript.toplayici_interval(pvp)
	if spirit_state == "cooldown": ## F bekleme süresi (otomatik çekiş de başlatır)
		spirit_timer -= _rdelta(delta)
		if spirit_timer <= 0.0:
			spirit_state = "ready"
			spirit_timer = 0.0
	_toplayici_timer -= _rdelta(delta)
	if _toplayici_timer > 0.0:
		return
	if not ToplayiciScript.any_visible(get_tree(), global_position):
		_toplayici_timer = 1.0
		return
	_toplayici_do_pull()


## Haritadaki tüm XP kristallerini çeker (otomatik aralık ya da F); otomatik sayacı sıfırlar, F beklemesini başlatır.
func _toplayici_do_pull() -> void:
	var pvp: bool = GameModeScript.is_pvp()
	_toplayici_timer = SpiritualSkillsScript.toplayici_interval(pvp)
	_toplayici_pull_left = SpiritualSkillsScript.TOPLAYICI_PULL_WINDOW if pvp else 0.0
	var cd: float = SpiritualSkillsScript.toplayici_cooldown(pvp)
	spirit_state = "cooldown"
	spirit_timer = cd
	_spirit_cooldown_total = cd
	_spirit_active_total = 0.0
	BalanceLogScript.on_util("s:ruhani_toplayici", "uses", 1) ## "BU OYUNDA" (madde 531)
	NetworkManager.toplayici_pull_local(self)


## Toplayıcı HUD sayacı (skill_icon ipucu "Şu an" satırı): sonraki çekişe kalan saniye.
func get_toplayici_time_left() -> float:
	return maxf(0.0, _toplayici_timer)


## F tuşu (bkz. _physics_process girdi bloğu).
func _try_spirit_skill() -> void:
	if is_dead or is_downed:
		return
	var id: String = get_spirit_id()
	if not SpiritualSkillsScript.is_active_skill(id):
		return
	## Kalkan Bağı bir TOGGLE (bkz. sınıf üstü not) - aktifken tekrar F'ye basmak KAPATIR; bu kontrol
	## "spirit_state != ready" kontrolünden ÖNCE olmalı.
	if id == SpiritualSkillsScript.KALKAN_BAGI and spirit_state == "active":
		if _toggle_close_allowed("spirit"): ## spam koruması - bkz. TOGGLE_CLOSE_GUARD_MSEC
			_end_kalkan_bagi("KAPATILDI")
		return
	if spirit_state != "ready":
		return
	match id:
		SpiritualSkillsScript.CAN:
			_spirit_cast_can()
		SpiritualSkillsScript.ADC:
			_spirit_cast_adc()
		SpiritualSkillsScript.TANK:
			_spirit_cast_tank()
		SpiritualSkillsScript.TAKTIK:
			_spirit_cast_taktik()
		SpiritualSkillsScript.KALKAN_BAGI:
			_spirit_cast_kalkan_bagi()
		SpiritualSkillsScript.TOPLAYICI:
			if ToplayiciScript.any_visible(get_tree(), global_position):
				_toplayici_do_pull()
				_spirit_play_sound(str(SpiritualSkillsScript.get_def(SpiritualSkillsScript.TOPLAYICI).get("sound", ""))) ## yalnız F (otomatik çekiş sessiz)


func _spirit_begin_active(active_time: float, cooldown: float) -> void:
	_toggle_mark_opened("spirit") ## Kalkan Bağı F ile kapatılır - spam koruması (bkz. TOGGLE_CLOSE_GUARD_MSEC)
	spirit_state = "active"
	spirit_timer = active_time
	_spirit_active_total = active_time
	_spirit_cooldown_total = cooldown ## Bekleme Süresi Azaltma statı BİLEREK uygulanmaz (kullanıcı isteği)


## Aktif aşama bitti (süre doldu / ölüm): buff'ları söküp bekleme sürecini başlatır.
func _spirit_end_active() -> void:
	var id: String = get_spirit_id()
	if id == SpiritualSkillsScript.ADC:
		spirit_attack_speed = 0.0
		spirit_ap_percent = 0.0
		spirit_lifesteal = 0.0
		_apply_weapon_bonuses()
	elif id == SpiritualSkillsScript.TANK:
		_spirit_tank_on = false
	elif id == SpiritualSkillsScript.TAKTIK:
		spirit_speed_bonus = 0.0
	elif id == SpiritualSkillsScript.KALKAN_BAGI:
		## Pratikte SADECE ölüm/yere düşme yoluyla buraya girilir (bkz. _process_spirit) - normal
		## toggle-kapatma/mesafe kopması _end_kalkan_bagi() üzerinden gider, buraya hiç uğramaz.
		_clear_kalkan_bagi_bond()
	spirit_state = "cooldown"
	spirit_timer = _spirit_cooldown_total


## ---------- Can ----------
func _spirit_cast_can() -> void:
	_spirit_begin_active(SpiritualSkillsScript.CAN_INVULN_TIME, SpiritualSkillsScript.CAN_COOLDOWN)
	BalanceLogScript.on_util("s:ruhani_can", "uses") ## Shift ipucu "BU OYUNDA" (madde 531)
	if NetworkManager.is_multiplayer_active:
		## call_local: kaster dahil HER istemci kendi oyuncusuna uygular (mesafe fark etmez).
		NetworkManager._rpc_spirit_team_buff.rpc(multiplayer.get_unique_id())
	else:
		apply_spirit_can_buff()


## Takım buff'ı BU istemcinin oyuncusuna: maksimum canın %8'i + maksimum kalkanın %15'i + 3sn dokunulmazlık.
## (network_manager.gd _rpc_spirit_team_buff HER istemcide çağırır; kalıcı ölmüş/yerdeki oyuncular etkilenmez.)
func apply_spirit_can_buff() -> void:
	if is_dead or is_downed:
		return
	heal(max_health * SpiritualSkillsScript.CAN_HEAL_PERCENT, true, &"s:ruhani_can")
	if item_shield_max > 0.0:
		var shield_gain: float = item_shield_max * SpiritualSkillsScript.CAN_SHIELD_PERCENT
		heal_shield(shield_gain, true, true, &"s:ruhani_can")
		_spawn_floating_text(Loc.t("+%d mana kalkanı") % int(round(shield_gain)), Color(0.4, 0.7, 1.0), false, -46.0)
	_spirit_invuln_timer = maxf(_spirit_invuln_timer, SpiritualSkillsScript.CAN_INVULN_TIME)
	add_child(FxSpiritCanScene.instantiate())
	_spirit_play_sound(str(SpiritualSkillsScript.get_def(SpiritualSkillsScript.CAN)["sound"]))


## ---------- Adc ----------
func _spirit_cast_adc() -> void:
	_spirit_begin_active(SpiritualSkillsScript.ADC_DURATION, SpiritualSkillsScript.ADC_COOLDOWN)
	spirit_attack_speed = SpiritualSkillsScript.ADC_ATTACK_SPEED
	spirit_ap_percent = SpiritualSkillsScript.ADC_AP_PERCENT
	spirit_lifesteal = SpiritualSkillsScript.ADC_LIFESTEAL
	BalanceLogScript.on_util("s:ruhani_adc", "uses")
	_apply_weapon_bonuses()
	_play_and_broadcast_skill_fx(FxSpiritAdcScene)
	_spirit_play_sound(str(SpiritualSkillsScript.get_def(SpiritualSkillsScript.ADC)["sound"]))


## ---------- Tank ----------
func _spirit_cast_tank() -> void:
	_spirit_begin_active(SpiritualSkillsScript.TANK_DURATION, SpiritualSkillsScript.TANK_COOLDOWN)
	_spirit_tank_on = true
	BalanceLogScript.on_util("s:ruhani_tank", "uses")
	_spirit_tank_fx = _play_and_broadcast_skill_fx(FxSpiritTankScene)
	_spirit_play_sound(str(SpiritualSkillsScript.get_def(SpiritualSkillsScript.TANK)["sound"]))


## take_damage'den (dodge kontrolünden SONRA, kalkan/can emilimlerinden ÖNCE) çağrılır: alınan hasarın %60'ı hasarı verene
## yansır, her hasarda eksik kalkanın %3'ü yenilenir.
func _spirit_tank_on_hit(incoming: float, source: Node2D) -> void:
	if not _spirit_tank_on:
		return
	if item_shield_max > 0.0 and item_shield_hp < item_shield_max:
		heal_shield((item_shield_max - item_shield_hp) * SpiritualSkillsScript.TANK_SHIELD_REGEN, true, true, &"s:ruhani_tank")
	if source and is_instance_valid(source) and source.has_method("take_damage") and incoming > 0.0:
		BalanceLogScript.tag(&"s:ruhani_tank")
		source.take_damage(incoming * SpiritualSkillsScript.TANK_REFLECT)
		var now_msec: int = Time.get_ticks_msec()
		if now_msec - _spirit_last_reflect_msec > 120:
			_spirit_last_reflect_msec = now_msec
			## Rün Mührü (madde 734): en yakın köşeden saldırana altın çizgi + pırıltı; kuklada "spirit_tank_zap" ile aynısı.
			if is_instance_valid(_spirit_tank_fx) and _spirit_tank_fx.has_method("zap"):
				_spirit_tank_fx.zap(source.global_position)
			if NetworkManager.is_multiplayer_active:
				NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "spirit_tank_zap", source.global_position, {})
			_spirit_play_sound(SPIRIT_SOUND_TANK_REFLECT, -8.0)


## ---------- Taktiksel ----------
func _spirit_cast_taktik() -> void:
	if is_indoors:
		_spawn_floating_text("BURADA KULLANILAMAZ", Color(1.0, 0.7, 0.3))
		return
	var input_dir: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var raw_dir: Vector2 = input_dir if input_dir.length() > 0.1 else _facing_to_vector(facing)
	var snapped_angle: float = round(raw_dir.angle() / (PI / 4.0)) * (PI / 4.0)
	var dir: Vector2 = Vector2(cos(snapped_angle), sin(snapped_angle))
	var start_pos: Vector2 = global_position
	var target: Vector2 = _spirit_blink_through(start_pos, dir, SpiritualSkillsScript.TAKTIK_DISTANCE)
	if start_pos.distance_to(target) < 24.0:
		_spawn_floating_text("YOL KAPALI", Color(1.0, 0.7, 0.3))
		return
	_spirit_begin_active(SpiritualSkillsScript.TAKTIK_SPEED_TIME, SpiritualSkillsScript.TAKTIK_COOLDOWN)
	spirit_speed_bonus = SpiritualSkillsScript.TAKTIK_SPEED_BONUS
	BalanceLogScript.on_util("s:ruhani_taktik", "uses")
	_spirit_teleport_to(target)
	_spirit_blink_fx("streak", start_pos, target)
	_play_and_broadcast_skill_fx(FxSpiritTaktikScene)
	_spirit_play_sound(str(SpiritualSkillsScript.get_def(SpiritualSkillsScript.TAKTIK)["sound"]))


## BUG DÜZELTMESİ (kullanıcı bildirimi 2026-09-25: "ruhani büyülerden taktiksel skill duvarların arkasına ışınlanmıyor") -
## Taktiksel eskiden _spirit_walk_clear kullanıyordu: yol boyunca İLK duvarda (orman/uçurum karosu) durduğu için duvara
## dayanınca "YOL KAPALI" diyor, duvarın arkasına asla geçemiyordu. Işınlanma yürümek değil: artık menzilin EN
## UZAĞINDAN geriye doğru taranır, duvarın ötesindeki ilk açık (engelsiz + harita içi) nokta hedef olur. Menzilde hiç açık
## nokta yoksa başlangıç döner (çağıran "YOL KAPALI" der).
func _spirit_blink_through(from: Vector2, dir: Vector2, dist: float) -> Vector2:
	var map_rect: Rect2 = play_bounds()
	var step: float = 8.0
	var walked: float = dist
	while walked >= step:
		var p: Vector2 = from + dir * walked
		var in_map: bool = map_rect.size == Vector2.ZERO or map_rect.grow(-MAP_EDGE_INSET).has_point(p)
		if in_map and not GameManager.is_position_blocked_by_walls(p) and _blink_spot_has_room(p) and IslandSafety.can_land(p):
			return p
		walked -= step
	return from


## Hedefin hemen çevresi de açık mı (karakter gövdesi yarı yarıya duvara gömülmesin).
func _blink_spot_has_room(p: Vector2) -> bool:
	for off: Vector2 in [Vector2(12, 0), Vector2(-12, 0), Vector2(0, 12), Vector2(0, -12)]:
		if GameManager.is_position_blocked_by_walls(p + off):
			return false
	return true


## from'dan dir yönünde en fazla dist kadar, orman/uçurum duvarına ve harita sınırına çarpmadan ulaşılabilen son nokta.
func _spirit_walk_clear(from: Vector2, dir: Vector2, dist: float) -> Vector2:
	var map_rect: Rect2 = play_bounds()
	var best: Vector2 = from
	var step: float = 8.0
	var walked: float = step
	while walked <= dist + 0.01:
		var p: Vector2 = from + dir * walked
		if GameManager.is_position_blocked_by_walls(p):
			break
		if map_rect.size != Vector2.ZERO and not map_rect.has_point(p):
			break
		best = p
		walked += step
	return best


## Kullanıcı bildirimi (2026-09-24): "oyuncular mapin dışına çıkabiliyor" - hareket engeli (bkz. _block_movement_into_
## terrain) SADECE orman karolarına bakıyordu, haritanın dış kenarında karo yoksa oyuncu boşluğa yürüyebiliyordu. Her
## hareket karesinden sonra konum haritanın dünya dikdörtgenine (GameManager.get_map_world_rect - kamera sınırlarıyla
## AYNI kaynak) MAP_EDGE_INSET kadar içeriden kıstırılır; dash/ışınlanma gibi global_position'ı doğrudan değiştiren
## yetenekler de bir sonraki karede buraya takılır. Ev içi (INTERIOR_OFFSET ile harita dışında duran ayrı bir alan)
## ve harita olmayan sahneler (Rect2() - testler/menü) muaf.
const MAP_EDGE_INSET := 16.0

## Oyuncunun O ANKİ gerçek yürüme hızı (px/sn) - hareketin kendisi (_physics_process) ve "Kopyanı Öldür" kopyası
## (mission_player_copy.gd, kullanıcı isteği 2026-09-24: "hareket hızı kopyaladığı kişinin hızından %20 daha az
## olmalı") AYNI formülü okusun diye tek yerde. Diğer oyunculara main.gd extra["move_speed"] ile gider (bkz.
## remote_player.gd get_effective_move_speed).
## SALDIRI HIZI - TEK KAYNAK. Kullanıcı bildirimi (2026-09-24): "stat arayüzünde ... saldırı hızı yükseltmeme rağmen
## azaldı veya azaldığı görünüyor" / "atış hızı ve saldırı hızı farklı algılanıyor". Oyunda TEK bir saldırı hızı havuzu
## var ama iki adla anılıyordu: seviye kartı "Ateş Hızı" (fire_rate_mult'u çarparak küçültür), eşyalar/ruhani yetenek
## "saldırı hızı" (item_fire_rate_percent/spirit_attack_speed, toplanarak düşülür) ve Elara pasifi. Hepsi burada tek bir
## "atış ARALIĞI çarpanı"nda birleşir (düşük = hızlı); silahlar (_apply_weapon_bonuses), Vampir yarasaları ve stat
## ekranları (get_attack_speed_bonus_percent) AYNI değeri okur. Eskiden stat ekranı bunun yerine SADECE ilk silahın
## saniyedeki atışını gösteriyordu - ilk silah değişince/başka silah yükseltilince değer atlıyor ya da hiç değişmiyordu.
##
## SALDIRI HIZI ÜST SINIRI + TAŞMA (kullanıcı isteği 2026-10-11): toplam saldırı hızı bonusu en çok %600 (aralık çarpanı >= 1/7). Sınırı AŞAN
## her 1 puan saldırı hızı, 0.5 saldırı gücüne (damage_bonus) dönüşür - ama KALICI DEĞİL: taşma her an CANLI hesaplanır (toplam saldırı hızı
## geçici bir buff'la - ör. ruhani "Adc", Işığın Muhafızı - sınırın üstüne çıktıysa kazanılan güç buff bitince geri alınır; bkz.
## _sync_attack_speed_overflow_ap). Kart/eşya gibi kalıcı kaynaklar da aynı canlı hesaba girer (eşya satılırsa güç düşer).
## Sabitler GameManager.ATTACK_SPEED_CAP_PERCENT / ATTACK_SPEED_OVERFLOW_AP_PER_PERCENT (weapon.gd de okur).


## Eşya + ruhani "Adc" + evcil hayvan saldırı hızı havuzunun ARALIK çarpanı. 2026-10-13 (kullanıcı: "çeviklik yüzüğü toplam saldırı hızını
## arttırıyor, oyunu aşırı bozuyor"): eskiden toplam 1'den ÇIKARILIYORDU (aralık = 1 - toplam) - %10'luk 5 yüzük aralığı 0,5'e (= +%100 hız),
## 9 yüzük 0,1'e (= +%900) indiriyordu; yani "+%10 saldırı hızı" yığıldıkça katlanarak büyüyordu (parça slotu = seviye kadar, 27. seviyede 27 yüzük).
## Artık toplam HIZA eklenir: aralık = 1 / (1 + toplam) - 5 yüzük = +%50, 10 yüzük = +%100 (metindeki "%10" gerçekten %10).
func _item_attack_interval_mult() -> float:
	return 1.0 / maxf(0.1, 1.0 + item_fire_rate_percent + spirit_attack_speed + pet_attack_speed)


## Sınırsız aralık çarpanı (düşük = hızlı).
func _attack_interval_mult_uncapped() -> float:
	var safe_item_mult: float = _item_attack_interval_mult()
	## Matthew pasifi "Yıldırım Hızı" (2026-10-12): hız birikiminin her %1'i = %1 saldırı hızı. Elara pasifi gibi taşma->saldırı
	## gücü dönüşümüne GİRMEZ (get_attack_speed_overflow_percent bu çarpanı saymaz).
	return fire_rate_mult * _elara_passive_fire_rate_mult() * _matthew_momentum_fire_mult() * safe_item_mult


func get_attack_interval_mult() -> float:
	return maxf(_attack_interval_mult_uncapped(), 1.0 / (1.0 + GameManager.ATTACK_SPEED_CAP_PERCENT / 100.0))


## Sınırsız toplam saldırı hızı bonusu (%): 1/aralık_çarpanı - 1 (üst sınır UYGULANMAZ; taşma hesabı bunu okur).
func _attack_speed_bonus_percent_uncapped() -> float:
	return (1.0 / maxf(0.01, _attack_interval_mult_uncapped()) - 1.0) * 100.0


## Toplam saldırı hızı bonusu (%), en çok ATTACK_SPEED_CAP_PERCENT. Kart/eşya aldıkça ARTAR (geçici "Adc" bitince düşer).
func get_attack_speed_bonus_percent() -> float:
	return minf(_attack_speed_bonus_percent_uncapped(), GameManager.ATTACK_SPEED_CAP_PERCENT)


## Sınırı aşan saldırı hızı puanı (%) - 0 = sınırın altında.
func get_attack_speed_overflow_percent() -> float:
	## Elara pasifi taşma->saldırı gücü dönüşümüne GİRMEZ (2026-10-12 denge): sınır aşımı yalnız kart/eşya/ruhani hızdan sayılır.
	var no_passive: float = fire_rate_mult * _item_attack_interval_mult()
	var total_pct: float = minf(_attack_speed_bonus_percent_uncapped(), (1.0 / maxf(0.01, no_passive) - 1.0) * 100.0)
	return maxf(0.0, total_pct - GameManager.ATTACK_SPEED_CAP_PERCENT)


## Taşmadan gelen saldırı gücü (şu anki toplam saldırı hızına göre). Son Şans ile AYNI fark-uygulama deseni (damage_bonus'a yalnız değişim eklenir).
func attack_speed_overflow_ap() -> float:
	return get_attack_speed_overflow_percent() * GameManager.ATTACK_SPEED_OVERFLOW_AP_PER_PERCENT


var _attack_speed_overflow_ap_applied: float = 0.0


func _sync_attack_speed_overflow_ap() -> void:
	var want: float = attack_speed_overflow_ap()
	if not is_equal_approx(want, _attack_speed_overflow_ap_applied):
		damage_bonus += want - _attack_speed_overflow_ap_applied
		_attack_speed_overflow_ap_applied = want
		_apply_weapon_bonuses()


## Sadece KALICI hız (taban + hız kartları + eşyalar) - yetenek/ruhani/geçici buff'lar HARİÇ. "Kopyanı Öldür"
## görevindeki kopya bunu kopyalar (bkz. mission_player_copy.gd - oyuncunun yetenekleri kopyaya geçmesin).
func get_base_move_speed() -> float:
	return speed * (1.0 + item_speed_percent + speed_card_percent)


## Yetenek evrimleri: _evo_move_bonus (ek %, kart/eşyalarla aynı havuz - Melek "Kanatlı Adımlar", Matthew "Avcı Sabrı") ve
## _evo_move_mult (çarpan - Şovalye "Yürüyen Kale" kalkan içinde %30).
func get_effective_move_speed() -> float:
	return speed * skill_speed_multiplier * skill2_speed_multiplier * _hadime_move_mult() * _evo_move_mult() * _matthew_ult_move_mult() * _wade_move_mult() * _kis_cold_move_mult() * _kum_move_mult * _pvp_slow_mult()		* (1.0 + item_speed_percent + speed_card_percent + _current_temp_speed_boost() + _evo_move_bonus() + _item_flow_bonus() + _item_urkek_bonus() + _assasin_passive_speed_bonus())


## (2026-09-25'teki "rüzgar yönüne göre hızlan/yavaşla" etkisi - _wind_move_mult / WIND_MOVE_EFFECT - kullanıcı isteğiyle
## 2026-09-27'de KALDIRILDI: "rüzgar bundan sonra oyuncunun hareket hızını etkilemesin". Rüzgar artık sadece görsel/ses.)


func _clamp_to_map_bounds() -> void:
	if is_indoors:
		return
	var map_rect: Rect2 = play_bounds()
	if map_rect.size == Vector2.ZERO:
		return
	var inner: Rect2 = map_rect.grow(-MAP_EDGE_INSET)
	var clamped := Vector2(
		clampf(global_position.x, inner.position.x, inner.end.x),
		clampf(global_position.y, inner.position.y, inner.end.y))
	if clamped != global_position:
		global_position = clamped


## ADADAN KOPMA KURTARMASI (island_safety.gd; kullanıcı 2026-11-30: "dışarda sıkışıyoruz"): karakter ISLAND_RESCUE_DELAY boyunca denizde / dış
## adacıkta kalırsa (uçuş biçimi orada bitti, ulti zinciri yarıda kaldı...) en yakın kıyıya süzülür. Uçarken, atılırken, yolcuyken ve harita
## dışı alanlarda (ev içi, zindan) çalışmaz. Konum normal durum senkronuyla gider.
const ISLAND_RESCUE_DELAY := 0.4
const ISLAND_RESCUE_SPEED := 220.0
var _island_stranded_time: float = 0.0
var _island_rescue_target: Vector2 = Vector2.INF


func _process_island_rescue(delta: float) -> void:
	var busy: bool = is_dead or in_limbo or is_indoors or in_dungeon != "" or cadi_ride_host_peer != 0 or passes_walls() \
			or _talon_dashing or _matthew_q_dashing or is_assasin_dashing or _evo_dash_lock or _shaman_golem_jumping \
			or Time.get_ticks_msec() < _assasin_dash2_moving_until_msec
	if not busy:
		var bounds: Rect2 = play_bounds()
		busy = bounds.size != Vector2.ZERO and not bounds.has_point(global_position)
	if busy:
		_island_stranded_time = 0.0
		_island_rescue_target = Vector2.INF
		return
	if _island_rescue_target == Vector2.INF:
		if not IslandSafety.is_stranded(global_position):
			_island_stranded_time = 0.0
			return
		_island_stranded_time += delta
		if _island_stranded_time < ISLAND_RESCUE_DELAY:
			return
		_island_rescue_target = IslandSafety.nearest_landing(global_position)
		if _island_rescue_target == Vector2.INF:
			return
	global_position = global_position.move_toward(_island_rescue_target, ISLAND_RESCUE_SPEED * delta)
	if global_position.is_equal_approx(_island_rescue_target):
		_island_stranded_time = 0.0
		_island_rescue_target = Vector2.INF


func _spirit_teleport_to(pos: Vector2) -> void:
	global_position = pos
	reset_physics_interpolation()
	_knockback_velocity = Vector2.ZERO


func _spirit_blink_fx(kind: String, from: Vector2, to: Vector2) -> void:
	var fx := Node2D.new()
	fx.set_script(FxSpiritBlinkScript)
	get_tree().current_scene.add_child(fx)
	fx.call("setup", kind, from, to, self) ## kaster: hayalet silüetler onun karesinden (madde 734)
	if NetworkManager.is_multiplayer_active:
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "spirit_blink", from, {"kind": kind, "to": to})


## (2026-11-09: "Dükkan" ruhani yeteneği - odaklanıp seyyar satıcıya ışınlanma - kullanıcı isteğiyle silindi, madde 543.)


## ---------- Kalkan Bağı (kullanıcı isteği 2026-09-23) ----------
## Oakley'nin Koruyucu Büyü'sünden (bkz. oakley_bond_*) TEMEL FARKI: o tek yönlü bir "hedefi buffla" büyüsü,
## bu İKİ TARAFLI simetrik bir bağ - ikisi de birbirine EŞİT şekilde bağlı, "kalkan artışları gibi her türlü
## kalkan değişikliği" iki yöne de akar. Bağı KURAN taraf kendi F/spirit_state makinesini kullanır (ready ->
## active -> cooldown, active fazının süresi KALKAN_BAGI_ACTIVE_CAP - gerçek bir süre değil, Paladin ultisi/
## Vampir R toggle'larıyla AYNI "tekrar kapatılana kadar sürer" deseni). PASİF taraf (bağın diğer ucu) KENDİ
## spirit_state'ine HİÇ dokunmaz (belki başka bir ruhani yetenek kullanıyordur, onu bozmamalı) - SADECE
## _kalkan_bagi_active/_partner_peer_id alanları set edilir (bkz. receive_kalkan_bagi_bond).
var _kalkan_bagi_active: bool = false
var _kalkan_bagi_partner_peer_id: int = 0
var _kalkan_bagi_link_fx: Node2D = null

func _spirit_cast_kalkan_bagi() -> void:
	if _kalkan_bagi_active:
		return
	var target: Node2D = _kalkan_bagi_nearest_ally(SpiritualSkillsScript.KALKAN_BAGI_RANGE)
	if not target or not ("peer_id" in target):
		_spawn_floating_text("ARKADAŞ YOK", Color(1.0, 0.4, 0.4))
		return
	var target_peer_id: int = int(target.get("peer_id"))
	if target_peer_id <= 0 or not NetworkManager.is_multiplayer_active:
		_spawn_floating_text("ARKADAŞ YOK", Color(1.0, 0.4, 0.4))
		return
	_spirit_begin_active(SpiritualSkillsScript.KALKAN_BAGI_ACTIVE_CAP, SpiritualSkillsScript.KALKAN_BAGI_COOLDOWN)
	_kalkan_bagi_active = true
	_kalkan_bagi_partner_peer_id = target_peer_id
	_ensure_kalkan_bagi_link_fx()
	NetworkManager.sync_kalkan_bagi_bond.rpc(target_peer_id, multiplayer.get_unique_id(), true)
	NetworkManager.report_support(target_peer_id, SpiritualSkillsScript.KALKAN_BAGI_ACTIVE_CAP) ## destek sayacı (balans kaydı, NetworkManager.report_support)
	_spawn_burst(Color(0.4, 0.75, 1.0))
	_spirit_play_sound(str(SpiritualSkillsScript.get_def(SpiritualSkillsScript.KALKAN_BAGI).get("sound", "")))


## "En yakın arkadaşın" - Oakley'nin "canı en az olan" seçimiNDEN farklı, SADECE mesafeye göre (kullanıcı
## isteğinin metni birebir: "en yakın arkadaşınla"). Kendisi hariç, sadece gerçek oyuncular (peer_id'liler).
func _kalkan_bagi_nearest_ally(max_range: float) -> Node2D:
	var best: Node2D = null
	var best_dist: float = INF
	for ally in get_tree().get_nodes_in_group("player_ally"):
		if not is_instance_valid(ally) or not ("peer_id" in ally):
			continue
		if ally.get("is_dead") == true:
			continue
		var d: float = global_position.distance_to(ally.global_position)
		if d <= max_range and d < best_dist:
			best = ally
			best_dist = d
	return best


## Bağın KARŞI ucundaki oyuncunun KENDİ client'ında çağrılır (bkz. network_manager.gd sync_kalkan_bagi_bond) -
## kendi spirit_state'ine DOKUNMAZ (bkz. sınıf üstü not), SADECE bağ bayraklarını/görselini günceller.
func receive_kalkan_bagi_bond(source_peer_id: int, active: bool) -> void:
	if active:
		_kalkan_bagi_active = true
		_kalkan_bagi_partner_peer_id = source_peer_id
		_ensure_kalkan_bagi_link_fx()
	else:
		## Başka (eski) bir partnerden gelen gecikmiş "bitti" paketi şu anki bağı koparmasın.
		if _kalkan_bagi_active and source_peer_id != _kalkan_bagi_partner_peer_id:
			return
		var was_active: bool = _kalkan_bagi_active
		_kalkan_bagi_active = false
		_kalkan_bagi_partner_peer_id = 0
		_remove_kalkan_bagi_link_fx()
		## DÜZELTME (kullanıcı bildirimi: "kalkan bağı varken biri eve girince bağ koptu ama skill bekleme
		## süresine girmedi"): eve giren oyuncu anında uzağa ışınlandığı için kopuşu ÇOĞU ZAMAN ilk O taraf
		## algılıyor (bkz. _process_kalkan_bagi) ve buraya sadece bu RPC geliyor - bağı BEN kurduysam eskiden
		## spirit_state "active" (KALKAN_BAGI_ACTIVE_CAP ~ sonsuz) kalıyordu: bekleme süresi hiç başlamıyor,
		## F de _end_kalkan_bagi'nin "zaten aktif değil" kapısına takılıp hiçbir şey yapmıyordu.
		if was_active:
			_kalkan_bagi_enter_cooldown("KALKAN BAĞI KOPTU")


## Bağı BU tarafta bitirir (toggle kapatma VEYA mesafe kopması, bkz. _process_kalkan_bagi) - partnere de
## RPC ile bildirir (partner kendi tarafını AYNI şekilde temizler, bkz. receive_kalkan_bagi_bond). Bu
## oyuncunun KENDİ F becerisi bu bağsa (yani bağı BEN kurmuşsam ya da BEN de Kalkan Bağı seçiliyse) bekleme
## süresine sokar - pasif taraf başka bir ruhani yetenek kullanıyorsa onun bekleme süresine ASLA dokunmaz.
## Bağı bu tarafta temizler (partnere bildirir, görseli kaldırır) - spirit_state'e DOKUNMAZ, bkz. çağıranlar:
## _end_kalkan_bagi (tam "kapat + bekleme süresine sok") VE _spirit_end_active (ölüm/normal bitişte zaten
## kendi ortak tail'inde cooldown'a sokuyor, burada tekrar etmeye gerek yok).
func _clear_kalkan_bagi_bond() -> void:
	if not _kalkan_bagi_active:
		return
	var partner_id: int = _kalkan_bagi_partner_peer_id
	_kalkan_bagi_active = false
	_kalkan_bagi_partner_peer_id = 0
	_remove_kalkan_bagi_link_fx()
	if NetworkManager.is_multiplayer_active and partner_id > 0:
		NetworkManager.sync_kalkan_bagi_bond.rpc(partner_id, multiplayer.get_unique_id(), false)


func _end_kalkan_bagi(reason: String) -> void:
	if not _kalkan_bagi_active:
		return
	_clear_kalkan_bagi_bond()
	_kalkan_bagi_enter_cooldown(reason)


## Bağ hangi taraftan koparsa kopsun (bkz. _end_kalkan_bagi / receive_kalkan_bagi_bond) ortak son adım: bu
## oyuncunun KENDİ F becerisi Kalkan Bağı ve aktifse bekleme süresine sokar; pasif tarafın başka bir ruhani
## yeteneğine dokunmaz.
func _kalkan_bagi_enter_cooldown(reason: String) -> void:
	if not reason.is_empty():
		_spawn_floating_text(reason, Color(0.5, 0.8, 1.0))
	if spirit_state == "active" and get_spirit_id() == SpiritualSkillsScript.KALKAN_BAGI:
		spirit_state = "cooldown"
		_spirit_cooldown_total = SpiritualSkillsScript.KALKAN_BAGI_COOLDOWN
		spirit_timer = _spirit_cooldown_total


## Her fizik karesi (bkz. _process_spirit): +%1/sn maksimum kalkan yenilenmesi (mirror=false - bu regen HER
## İKİ TARAFTA da AYRI AYRI kendi item_shield_max'ine göre çalışıyor, mirror'lanırsa çift sayılır) + mesafe
## kontrolü (bkz. _process_damage_redirect_range_check ile AYNI "remote_players" grubunda peer_id ara" deseni).
func _process_kalkan_bagi(delta: float) -> void:
	if not _kalkan_bagi_active:
		return
	if item_shield_max > 0.0:
		heal_shield(item_shield_max * SpiritualSkillsScript.KALKAN_BAGI_REGEN_PERCENT_PER_SEC * delta, false, true, &"s:ruhani_kalkan_bagi")
	var partner: Node2D = null
	for rp in get_tree().get_nodes_in_group("remote_players"):
		if is_instance_valid(rp) and "peer_id" in rp and int(rp.peer_id) == _kalkan_bagi_partner_peer_id:
			partner = rp
			break
	if partner == null or global_position.distance_to(partner.global_position) > SpiritualSkillsScript.KALKAN_BAGI_RANGE:
		_end_kalkan_bagi("KALKAN BAĞI KOPTU")


## Kullanıcı isteği: "alınan hasarlar, yetenek bedellerinden giden kalkanlar ve kalkan artışları gibi her
## türlü kalkan değişikliği birbirinizin kalkanına yarı yarıya yansıtılır" - TEK giriş noktası: heal_shield()/
## _spend_ability_shield_cost()/take_damage()'ın kalkan emilimi HEPSİ buraya, GERÇEKTEN uygulanan (clamp
## SONRASI) delta ile uğrar. delta_amount pozitif = artış, negatif = azalış.
func _kalkan_bagi_mirror(delta_amount: float) -> void:
	if not _kalkan_bagi_active or delta_amount == 0.0 or not NetworkManager.is_multiplayer_active:
		return
	var ratio: float = SpiritualSkillsScript.KALKAN_BAGI_MIRROR_RATIO
	## 2026-09-25: kalkanı daha AZ olan partner artışlardan %80 pay alır (bkz. KALKAN_BAGI_WEAKER_GAIN_RATIO).
	var partner: Node2D = _kalkan_bagi_partner()
	if delta_amount > 0.0 and partner != null and float(partner.get("item_shield_hp")) < item_shield_hp:
		ratio = SpiritualSkillsScript.KALKAN_BAGI_WEAKER_GAIN_RATIO
	var mirrored: float = delta_amount * ratio
	if _kalkan_bagi_partner_peer_id > 0:
		NetworkManager.sync_kalkan_bagi_shield_delta.rpc(_kalkan_bagi_partner_peer_id, mirrored)
		NetworkManager.kalkan_bagi_pulse_visual(multiplayer.get_unique_id(), _kalkan_bagi_partner_peer_id, mirrored)


## Bağlı partnerin bu makinedeki kuklası (RemotePlayer; item_shield_hp durum kanalından senkron) - yoksa null.
func _kalkan_bagi_partner() -> Node2D:
	if _kalkan_bagi_partner_peer_id <= 0:
		return null
	for rp in get_tree().get_nodes_in_group("remote_players"):
		if is_instance_valid(rp) and "peer_id" in rp and int(rp.peer_id) == _kalkan_bagi_partner_peer_id:
			return rp as Node2D
	return null


## Kullanıcı isteği (2026-09-25): "kalkan bağı aktifken kalkanı olmayan kişi kalkanı olan kişinin kalkanını kullanabilir".
## Kalkanı biten bu oyuncunun aldığı hasarın soğurulan kısmı partnerin kalkanından düşülür (doğrudan, %50 yansıma
## oranı UYGULANMADAN - gerçekten o kalkan kullanılıyor). Partnerin kalkanı kuklasından okunur; RPC gidene kadar aynı
## karede gelen ikinci bir vuruş onu tekrar saymasın diye kukladaki değer de hemen düşülür (sonraki senkron düzeltir).
## Döner: soğurulan miktar (0 = partnerde de kalkan yok).
func _kalkan_bagi_borrow_absorb(amount: float, protection: float) -> float:
	if not _kalkan_bagi_active or not NetworkManager.is_multiplayer_active or amount <= 0.0:
		return 0.0
	var partner: Node2D = _kalkan_bagi_partner()
	if partner == null:
		return 0.0
	var partner_shield: float = float(partner.get("item_shield_hp"))
	if partner_shield <= 0.0:
		return 0.0
	var prot: float = protection if protection > 0.0 else SpiritualSkillsScript.KALKAN_BAGI_BORROW_PROTECTION
	var absorbed: float = minf(partner_shield, amount * prot)
	if absorbed <= 0.0:
		return 0.0
	partner.set("item_shield_hp", partner_shield - absorbed)
	NetworkManager.sync_kalkan_bagi_shield_delta.rpc(_kalkan_bagi_partner_peer_id, -absorbed)
	NetworkManager.kalkan_bagi_pulse_visual(multiplayer.get_unique_id(), _kalkan_bagi_partner_peer_id, -absorbed)
	return absorbed


## Yetenek bedeli için ödünç alınabilecek kalkan: bağ açıkken partnerin (kuklasındaki) kalkanı, değilse 0.
func _kalkan_bagi_borrowable_shield() -> float:
	if not _kalkan_bagi_active or not NetworkManager.is_multiplayer_active:
		return 0.0
	var partner: Node2D = _kalkan_bagi_partner()
	if partner == null:
		return 0.0
	return maxf(0.0, float(partner.get("item_shield_hp")))


## Kendi kalkanının karşılamadığı yetenek bedelini partnerin kalkanından düşer - _kalkan_bagi_borrow_absorb ile AYNI
## desen: doğrudan (yansıma oranı yok, gerçekten o kalkan harcanıyor), kukladaki değer de hemen düşülür ki aynı karede
## gelen ikinci bir bedel onu tekrar saymasın (sonraki durum senkronu düzeltir).
func _kalkan_bagi_borrow_cost(amount: float) -> void:
	var partner: Node2D = _kalkan_bagi_partner()
	if amount <= 0.0 or partner == null or not _kalkan_bagi_active:
		return
	var partner_shield: float = float(partner.get("item_shield_hp"))
	var taken: float = minf(partner_shield, amount)
	if taken <= 0.0:
		return
	partner.set("item_shield_hp", partner_shield - taken)
	NetworkManager.sync_kalkan_bagi_shield_delta.rpc(_kalkan_bagi_partner_peer_id, -taken)
	NetworkManager.kalkan_bagi_pulse_visual(multiplayer.get_unique_id(), _kalkan_bagi_partner_peer_id, -taken)


## Partnerden gelen yansımış kalkan değişikliğini uygular (bkz. network_manager.gd sync_kalkan_bagi_shield_
## delta) - mirror=false ile heal_shield çağrılır (aksi halde bu ZATEN yansımış değer bir kez daha yansırdı,
## sonsuz "sen bana ben sana" döngüsü olurdu).
func receive_kalkan_bagi_shield_delta(delta_amount: float) -> void:
	if not _kalkan_bagi_active or item_shield_max <= 0.0:
		return
	if delta_amount > 0.0:
		show_received_shield_number(delta_amount) ## bağdan gelen kalkan görünür olsun (mavi sayı; heal_shield'den ÖNCE - "zaten dolu" kontrolü)
		heal_shield(delta_amount, false, false)
	elif delta_amount < 0.0:
		item_shield_hp = max(0.0, item_shield_hp + delta_amount)
		item_shield_changed.emit(item_shield_hp, item_shield_max)


## Bağın PİKSEL TARZI görseli (kullanıcı isteği: "Kalkan bağı için pixel tarzda bir kalkan bağı efekti
## hazırla") - HER İKİ oyuncunun da KENDİ üstünde duran (bkz. FxPaladinBarrierLink'in "kaster görür,
## diğerleri görmez" hatasına düşmeme deseni), partnerin CANLI konumuna bakıp aralarına gerilen ince
## piksel-zincir çizen bir efekt (bkz. fx_kalkan_bagi_link.gd) - Şovalye'nin bariyer halkasının aksine
## GERÇEKTEN iki noktayı birbirine bağlıyor.
func _ensure_kalkan_bagi_link_fx() -> void:
	if is_instance_valid(_kalkan_bagi_link_fx):
		return
	_kalkan_bagi_link_fx = Node2D.new()
	_kalkan_bagi_link_fx.set_script(load("res://scripts/fx_kalkan_bagi_link.gd"))
	add_child(_kalkan_bagi_link_fx)
	_kalkan_bagi_link_fx.call("setup", self)


func _remove_kalkan_bagi_link_fx() -> void:
	if is_instance_valid(_kalkan_bagi_link_fx):
		_kalkan_bagi_link_fx.queue_free()
	_kalkan_bagi_link_fx = null


## ================= Suriyeli Hadime (karakter 14) =================
## Kullanıcı isteği (2026-09-25, hadime.zip "hadime yetenekleri.txt" + soru-cevap). Sabitler, lanet uçuş eğrisi, form
## görünümü ve ceset scripts/hadime_math.gd'de - remote_player.gd ve network_manager.gd ("hadime_fx" dalı) AYNI yerden
## okur (CLAUDE.md madde 3). Diğer oyunculara giden durum: main.gd extra["hadime"] (get_hadime_net_state).
##  Q (46) AÇ/KAPA kanal (2026-09-25: basılı tutmaktan aç/kapa'ya geçti): standart skill_state makinesi bypass (bkz.
##         _physics_process Q dalı, _hadime_toggle_q, _process_hadime_q).
##  E (47, Kara Delik) / R (48): standart skill2/skill3 makineleri (_activate_skill2/_activate_skill3 match dalları).
##  Pasif: _process_downed -> _hadime_rise_ghost; hayaletken _physics_process _process_hadime_ghost'a düşer.
const FxHadimeNightmareBurstScene := preload("res://scenes/fx_hadime_nightmare_burst.tscn")

var _hadime_q_active: bool = false
var _hadime_q_time: float = 0.0 ## kanal başından beri (süzülme salınımı)
var _hadime_q_cost_timer: float = 0.0
var _hadime_q_curse_timer: float = 0.0
## Yaratık instance_id -> son lanetlendiği an (ms): lanetler "tek tek" en uzun süredir lanetlenmemiş yaratığa düşer.
var _hadime_curse_last: Dictionary = {}
var _hadime_nightmare_active: bool = false
var _hadime_r_tick_timer: float = 0.0
var _hadime_r_fear_timer: float = 0.0
var _hadime_r_feared: Dictionary = {} ## instance_id -> son korkutma anı (ms)
var _hadime_nightmare_orig_scale: Vector2 = Vector2.ZERO
var _hadime_aura_on: bool = false
var _hadime_levitate_on: bool = false
var _hadime_ghost_active: bool = false
var _hadime_ghost_time: float = 0.0
var _hadime_corpse_pos: Vector2 = Vector2.ZERO
var _hadime_corpse_clip: String = ""
var _hadime_saved_collision_layer: int = -1
var _hadime_base_offset: Vector2 = Vector2(0, -1.8)


func _is_hadime() -> bool:
	return GameManager.selected_char_id == HadimeMath.CHAR_ID


## Dışarıdan (drop_attraction.gd, world_event_manager.gd) sorulur - remote_player.gd'de aynı adlı karşılığı var.
func is_hadime_ghost() -> bool:
	return _hadime_ghost_active


## Pasif: hayaletken verdiği hasar %80 az - Hadime'nin TÜM yetenek hasarları bu çarpandan geçer.
func _hadime_damage_mult() -> float:
	return HadimeMath.GHOST_DAMAGE_MULT if _hadime_ghost_active else 1.0


## Kara Bataklık suyu (madde 596): ayakları suyun içindeki (uçmayan) oyuncunun TOPLAM hareket hızı %25 düşer (bkz. get_effective_move_speed).
## Bayrağı WadeFx (scripts/wade_fx.gd, yalnız yürünür su haritasında kurulur) her karede yerel oyuncu için yazar; ana haritada hep false.
## Ağ: ek alan yok - uzak ekran sahibinin gerçek hızını durum paketinden (extra["move_speed"]) zaten okur.
const WADE_MOVE_MULT := 0.75
var wade_slow_active: bool = false


func _wade_move_mult() -> float:
	return (WADE_MOVE_MULT if wade_slow_active else 1.0) * BataklikTehlike.sink_mult(_sink_pull)


## KARA BATAKLIK BATMA (bataklik_tehlike.gd): suda SINK_DELAY sn kıpırdamadan duran gömülür, gömülüyken yürümeye kalkınca PULL_TIME sn
## yerinden kıpırdayamaz (_wade_move_mult x0). Her ekran kendi oyuncusunu sayar; uzak ekrana su çizgisi derinliği extra["wsk"] (main.gd) ile,
## hız zaten extra["move_speed"] ile gider. Erken dönüşlerden (yerde / ölü) ÖNCE çağrılır ki o hâllerde sıfırlansın.
const BataklikTehlike := preload("res://scripts/bataklik_tehlike.gd")
var _sink_still: float = 0.0
var _sink_pull: float = 0.0
var _sink_last_pos := Vector2.INF
var wade_sink_px: int = 0
var _swamp_hazards: int = -1 ## -1 = henüz bakılmadı (harita koşu boyunca değişmez)


func _process_wade_sink(delta: float) -> void:
	if _swamp_hazards < 0:
		_swamp_hazards = 1 if BataklikTehlike.enabled() else 0
	if _swamp_hazards == 0:
		return
	var moved: float = 0.0 if _sink_last_pos == Vector2.INF else global_position.distance_to(_sink_last_pos)
	_sink_last_pos = global_position
	if not wade_slow_active or is_dead or is_downed or in_limbo:
		_sink_still = 0.0
		_sink_pull = 0.0
	else:
		var wants: bool = false
		if not _menu_input_locked and not is_chat_typing:
			wants = Input.get_vector("move_left", "move_right", "move_up", "move_down").length() > BataklikTehlike.MOVE_INPUT_MIN
		var s: Vector2 = BataklikTehlike.sink_step(_sink_still, _sink_pull, delta, wants, moved)
		_sink_still = s.x
		_sink_pull = s.y
	wade_sink_px = BataklikTehlike.sink_px(_sink_still, _sink_pull)


## AYAZ DAĞI ÜŞÜME (madde 709): kis_soguk.gd (yalnız Ayaz Dağı'nda kurulur) her karede yerel oyuncu için yazar - ateşten uzakta geçen sn.
## Hız çarpanı %1 adımlı (bkz. KisSoguk.move_mult) -> uzak ekranlara extra["move_speed"] ile gider; ton + ısı çubuğu için extra["kc"].
const KisSogukScript := preload("res://scripts/kis_soguk.gd")
var kis_cold: float = 0.0
var _kis_cold_mult: float = 1.0


func set_kis_cold(c: float) -> void:
	if c == kis_cold:
		return
	kis_cold = c
	_kis_cold_mult = KisSogukScript.move_mult(c)
	KisSogukScript.apply_tint(self, anim, c)
	KisSogukScript.apply_bar(overhead_bar, c)


func _kis_cold_move_mult() -> float:
	return _kis_cold_mult


## ALTIN KUMLAR KUM FIRTINASI (madde 718): atmosphere.gd her karede açık havadaki fırtına şiddetini (0..1) yazar; hız çarpanı %1 adımlı
## (kum_firtinasi.gd move_mult) -> uzak ekranlara extra["move_speed"] ile gider. Rozet get_status_effects'te.
const KumFirtinasiScript := preload("res://scripts/kum_firtinasi.gd")
var kum_firtinasi: float = 0.0
var _kum_move_mult: float = 1.0


func set_kum_firtinasi(k: float) -> void:
	if k == kum_firtinasi:
		return
	kum_firtinasi = k
	_kum_move_mult = KumFirtinasiScript.move_mult(k)


## Q kanalı sürerken %30 yavaş (bkz. get_effective_move_speed). Evrim "Hafif Süzülüş": yavaşlatma yerine %10 hızlı.
func _hadime_move_mult() -> float:
	if not _hadime_q_active:
		return 1.0
	return HadimeMath.EVO_Q_FAST_MOVE_MULT if has_evo("hadime_q2") else HadimeMath.Q_MOVE_MULT


func _process_hadime(delta: float) -> void:
	if not _is_hadime():
		return
	_process_hadime_q(delta)
	_process_hadime_nightmare(delta)


## ---------- Q: Lanet Kitabı ----------
## Kullanıcı düzeltmesi (2026-09-25): "Q su temel skillerin kalkan bedelinin yarısı kadar harcasın" - saniyelik bedel
## (ilk saniyeninki kanal başında). Yetenek Kitabı (item_skill_shield_cost_reduction) indirimi burada da geçerli.
## Evrimler: "Tutumlu Okuma" saniyelik bedeli yarıya indirir, "Bedelsiz Kabus" (R finali) Karabasan formunda sıfırlar.
func _hadime_q_cost() -> float:
	if _evo_skill_free("skill"):
		return 0.0
	var evo_mult: float = HadimeMath.EVO_Q_COST_MULT if has_evo("hadime_q3") else 1.0
	return (item_shield_max * SKILL2_SHIELD_COST_PERCENT_OF_MAX + SKILL2_SHIELD_COST_FLAT) * HadimeMath.Q_COST_RATIO \
		* (1.0 - item_skill_shield_cost_reduction) * evo_mult


## Q tuşu: kapalıysa (ve hazırsa) açar, açıksa kapatır - açıldıktan sonraki 1 sn'de gelen basış yok sayılır (spam
## koruması, bkz. TOGGLE_CLOSE_GUARD_MSEC). Bekleme süresindeyken basmak hiçbir şey yapmaz (diğer yeteneklerle aynı).
func _hadime_toggle_q() -> void:
	if _hadime_q_active:
		if _toggle_close_allowed("skill"):
			_hadime_end_q()
	elif skill_state == "ready":
		_hadime_try_start_q()


func _hadime_try_start_q() -> void:
	if _hadime_q_active or skill_state != "ready":
		return
	var cost: float = _hadime_q_cost()
	if not _has_enough_ability_shield(cost):
		_spawn_floating_text("MANA YETERSİZ", Color(0.4, 0.7, 1.0))
		return
	_spend_ability_shield_cost(cost)
	var timing: Dictionary = _skill_timing_for(HadimeMath.Q_SKILL_ID)
	_skill_duration = timing["duration"]
	_skill_cooldown = timing["cooldown"] * (1.0 - get_cooldown_reduction())
	skill_state = "active"
	skill_timer = _skill_duration
	skill_total_elapsed = 0.0
	_hadime_q_active = true
	_toggle_mark_opened("skill")
	_hadime_q_time = 0.0
	_hadime_q_cost_timer = 1.0
	_hadime_q_curse_timer = HadimeMath.Q_FIRST_CURSE_DELAY
	## Q cast klibi (shrug) yerine read oynadığı için efsun "yetenek kullanınca" tetiği burada elle.
	_notify_enchants_skill_used()
	_play_hadime_read_anim()
	## Kullanıcı seçimi (2026-10-01): "Kara girdap" kara büyü sesi (tools/event_sfx/round8_sfx.py hadime_spell_D_fit), ilk
	## lanetlerin yükselişinin bittiği ana (Q_FIRST_CURSE_DELAY + CURSE_RISE_TIME = 0.68 sn) oturtuldu. Eski hadime_q.wav duruyor.
	_play_skill_sfx("hadime_q_spell")


## Q'ya tekrar basılınca (_hadime_toggle_q), satıcı bölgesine/eve girilince (orada yetenek kullanılamaz) ya da bir
## sonraki saniyenin kalkan bedeli yetmeyince biter.
func _process_hadime_q(delta: float) -> void:
	if not _hadime_q_active:
		return
	if is_in_merchant_zone or is_indoors:
		_hadime_end_q()
		return
	_hadime_q_time += delta
	_hadime_q_cost_timer -= delta
	if _hadime_q_cost_timer <= 0.0:
		_hadime_q_cost_timer += 1.0
		var cost: float = _hadime_q_cost()
		if not _has_enough_ability_shield(cost):
			_spawn_floating_text("MANA YETERSİZ", Color(0.4, 0.7, 1.0))
			_hadime_end_q()
			return
		_spend_ability_shield_cost(cost)
	_hadime_q_curse_timer -= delta
	if _hadime_q_curse_timer <= 0.0:
		if _hadime_launch_curse():
			## Her atışta Q_CURSES_PER_VOLLEY lanet (3); evrim "Çifte Lanet" (Q finali) sayıyı ikiye katlar (6). Her lanet
			## sıradaki en uzun süredir lanetlenmemiş yaratığa gider - yaratık azsa artanlar en yakına düşer.
			var volley: int = HadimeMath.Q_CURSES_PER_VOLLEY * (HadimeMath.EVO_CURSE_VOLLEY_MULT if has_evo("hadime_qf") else 1)
			for _i in range(volley - 1):
				_hadime_launch_curse()
			_hadime_q_curse_timer = maxf(0.0, _hadime_q_curse_timer + _hadime_curse_interval())
		else:
			## Menzilde hedef yok: kısa aralıkla tekrar bak (yaratık gelince lanet beklemeden düşsün).
			_hadime_q_curse_timer = 0.2
	## Evrim "Hafif Süzülüş": artık hızlı süzüldüğü için yürürken arkasında koyu mor hız çizgileri (Elara/Matthew'le aynı sahne).
	if has_evo("hadime_q2") and velocity.length() > 20.0:
		_hadime_speed_line_timer -= delta
		if _hadime_speed_line_timer <= 0.0:
			_hadime_speed_line_timer = 0.06
			_spawn_speed_line(velocity, EVO_HADIME_SPEED_LINE_COLOR)


## Lanet aralığı: taban 1 sn; evrim "Hızlı Okuma" ile saldırı hızına bağlı kısalır (aralık çarpanı - düşük = hızlı).
func _hadime_curse_interval() -> float:
	if has_evo("hadime_q4"):
		return maxf(HadimeMath.EVO_CURSE_MIN_INTERVAL, HadimeMath.Q_CURSE_INTERVAL * get_attack_interval_mult())
	return HadimeMath.Q_CURSE_INTERVAL


## Kanal biter -> 8 sn bekleme (HUD halkası 0'dan dolar: _skill_duration 0 + _skill_cooldown).
func _hadime_end_q() -> void:
	if not _hadime_q_active:
		return
	_hadime_q_active = false
	skill_state = "cooldown"
	_skill_duration = 0.0
	_skill_cooldown = float(_skill_timing_for(HadimeMath.Q_SKILL_ID)["cooldown"]) * (1.0 - get_cooldown_reduction())
	skill_timer = _skill_cooldown
	skill_total_elapsed = 0.0


func _play_hadime_read_anim() -> bool:
	if not is_instance_valid(anim) or anim.sprite_frames == null:
		return false
	var read_name: String = "read_" + facing
	if not anim.sprite_frames.has_animation(read_name):
		return false
	if anim.animation != read_name or not anim.is_playing():
		anim.play(read_name)
	anim.speed_scale = 1.0
	return true


## Menzildeki (görülebilen) yaratıklar arasından EN UZUN süredir lanetlenmemiş olan (hiç lanetlenmemişler önce),
## eşitlikte en yakını - "etrafındaki yaratıklara tek tek".
func _hadime_pick_curse_target() -> Node2D:
	if _hadime_curse_last.size() > 256:
		_hadime_curse_last.clear()
	var best: Node2D = null
	var best_last: int = 0
	var best_d: float = INF
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or not (e is Node2D) or e.get("is_dead") == true:
			continue
		var d: float = global_position.distance_to((e as Node2D).global_position)
		if d > HadimeMath.Q_TARGET_RADIUS or not VisionFogScript.can_target(e):
			continue
		var last: int = int(_hadime_curse_last.get(e.get_instance_id(), -1000000000))
		if best == null or last < best_last or (last == best_last and d < best_d):
			best = e as Node2D
			best_last = last
			best_d = d
	return best


func _hadime_launch_curse() -> bool:
	var target: Node2D = _hadime_pick_curse_target()
	if target == null:
		return false
	_hadime_curse_last[target.get_instance_id()] = Time.get_ticks_msec()
	## Kitap ofseti karakterin YEREL biriminde - kök 0.5 ölçekli olduğu için dünyaya to_global ile çevrilir.
	var from: Vector2 = to_global(HadimeMath.book_offset(facing, HadimeMath.channel_lift(_hadime_q_time)))
	var to: Vector2 = HadimeMath.enemy_hit_point(target)
	HadimeMath.spawn_fx(get_tree().current_scene, "curse", {"from": from, "to": to, "target": target, "on_land": _on_hadime_curse_land})
	if NetworkManager.is_multiplayer_active:
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "hadime_fx", from, {
			"kind": "curse",
			"to": to,
			"net_id": int(target.get_meta("network_enemy_id", 0)),
		})
	return true


## Lanet yere indiği AN hasar (uçuş ~0.7 sn - hedef bu arada ölmüşse boşa düşer). target tipsiz: silinmiş olabilir.
func _on_hadime_curse_land(target, _pos: Vector2) -> void:
	if target == null or not is_instance_valid(target) or target.get("is_dead") == true:
		return
	var is_crit: bool = _roll_ability_crit()
	var dmg: float = _apply_ability_crit(damage_bonus * HadimeMath.Q_DAMAGE_RATIO * _hadime_damage_mult(), is_crit)
	var land_pos: Vector2 = HadimeMath.enemy_hit_point(target)
	if target.has_method("take_damage"):
		BalanceLogScript.tag(&"s:hadime_lanet")
		target.take_damage(dmg, is_crit, 0.0, false)
	## Evrim "Patlayan Lanet": düştüğü yerde patlar, çevresindeki DİĞER yaratıklara verdiği hasarın %70'i.
	if has_evo("hadime_q1"):
		for e in Enemy.get_enemies_near(get_tree(), land_pos, HadimeMath.EVO_CURSE_BURST_RADIUS):
			if e == target or not is_instance_valid(e) or e.get("is_dead") == true or not e.has_method("take_damage"):
				continue
			BalanceLogScript.tag(&"s:hadime_lanet_patlama")
			e.take_damage(dmg * HadimeMath.EVO_CURSE_BURST_RATIO, is_crit, 0.0, true)
		_evo_world_fx(FxEvoHadimeCurseBurstScene, land_pos, HadimeMath.EVO_CURSE_BURST_RADIUS)
	_play_skill_sfx("hadime_curse", randf_range(0.92, 1.08))


## ---------- E: Kara Delik ----------
## Ayak altına 6 sn duran kara delik bırakır (HadimeMath.spawn_black_hole / hadime_black_hole.gd). Hasar + kalkan bu
## oyuncunun kopyasında (_on_hadime_hole_tick), yaratık çekimi host'taki kopyada - kaster host değilse diğer oyunculara
## (host dahil) broadcast_hadime_black_hole (reliable) ile gider.
const HADIME_HOLE_SOUND := "res://assets/audio/skills/hadime_kara_delik.wav"
const HADIME_HOLE_SOUND_DB := 1.5
func _skill_hadime_black_hole() -> void:
	var pos: Vector2 = to_global(HadimeMath.HOLE_FEET_LOCAL)
	var pull_here: bool = not NetworkManager.is_multiplayer_active or NetworkManager.is_host
	## Evrimler: Genişleyen Boşluk (boyut), Gezgin Delik (kalabalığa ilerler), Süpernova (ömür sonunda patlar) - diğer
	## oyunculardaki kopyalar AYNI seçeneklerle kurulur (network_manager.gd broadcast_hadime_black_hole).
	var size_mult: float = HadimeMath.EVO_HOLE_SIZE_MULT if has_evo("hadime_e1") else 1.0
	var moving: bool = has_evo("hadime_e2")
	var my_peer: int = multiplayer.get_unique_id() if NetworkManager.is_multiplayer_active else 0
	HadimeMath.spawn_black_hole(get_tree().current_scene, pos, true, pull_here, _on_hadime_hole_tick, {
		"radius_mult": size_mult,
		"moving": moving,
		"owner_peer": my_peer,
		"on_end": _on_hadime_hole_end if has_evo("hadime_ef") else Callable(),
	})
	if NetworkManager.is_multiplayer_active:
		NetworkManager.broadcast_hadime_black_hole.rpc(my_peer, pos, {"r": size_mult, "mv": moving})
	## Kullanıcının "hadime E" sesi (madde 533): başı deliğin doğuşuna (giriş ~0,12 sn, intro 0,4 sn), sondaki çöküş vuruşu deliğin
	## çöküş karesine (HOLE_DURATION + outro'nun 4. karesi = 6,25 sn) oturacak şekilde tools/hazir_ses/gen_hazir_ses.py'de uzatıldı.
	## Perde HEP 1.0 (_play_skill_sfx'in +-%3'ü 6 sn'de ~0,2 sn kaydırırdı). Süre/outro değişirse betiği yeniden çalıştır.
	_play_networked_sound(HADIME_HOLE_SOUND, 1.0, HADIME_HOLE_SOUND_DB)


## Her saniye (5 tik): yarıçaptaki yaratıklara %80 saldırı gücü (tik başına tek kritik zarı - Korsan bombardımanıyla aynı),
## verilen toplam hasarın %20'si kadar Hadime'nin kalkanı yenilenir ("kalkanlarını emerek"). Hayaletken hasar %80 az.
## Delik yerinde kaldığı için Hadime uzaklaşsa da çalışır.
## 2026-09-28: kalkan yenileme ("kalkanlarını emerek") temel yetenekten çıkarıldı - artık SADECE "Kalkan Emici" evrimiyle.
func _on_hadime_hole_tick(center: Vector2, radius: float = HadimeMath.HOLE_RADIUS) -> void:
	var is_crit: bool = _roll_ability_crit()
	var dmg: float = _apply_ability_crit(damage_bonus * HadimeMath.HOLE_DAMAGE_RATIO * _hadime_damage_mult(), is_crit)
	var dealt: float = 0.0
	var r2: float = radius * radius
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or not (e is Node2D) or e.get("is_dead") == true:
			continue
		if center.distance_squared_to((e as Node2D).global_position) > r2:
			continue
		if e.has_method("take_damage"):
			BalanceLogScript.tag(&"s:hadime_kuyu")
			e.take_damage(dmg, is_crit, 0.0, true)
			dealt += dmg
	if has_evo("hadime_e3"):
		_hadime_gain_shield(dealt * HadimeMath.HOLE_SHIELD_RATIO)


## Evrim "Süpernova" (E finali): delik ömrünün sonunda çöker - yarıçapındaki yaratıklara saldırı gücünün %150'si + patlama
## efekti (diğer oyunculara dünya konumlu yayınla, deliğin ölçeğiyle).
func _on_hadime_hole_end(center: Vector2, radius: float) -> void:
	var is_crit: bool = _roll_ability_crit()
	var dmg: float = _apply_ability_crit(damage_bonus * HadimeMath.EVO_HOLE_BURST_RATIO * _hadime_damage_mult(), is_crit)
	for e in Enemy.get_enemies_near(get_tree(), center, radius):
		if is_instance_valid(e) and e.get("is_dead") != true and e.has_method("take_damage"):
			BalanceLogScript.tag(&"s:hadime_kuyu")
			e.take_damage(dmg, is_crit, 0.0, true)
	_evo_world_fx(FxEvoHadimeHoleBurstScene, center, radius)
	_play_skill_sfx("hadime_blackhole", 0.7)


## heal_shield ölüyken çalışmaz - hayalet de (is_dead) Kara Delik ile kalkan yenileyebilmeli.
func _hadime_gain_shield(amount: float) -> void:
	if amount <= 0.0 or item_shield_max <= 0.0:
		return
	var before: float = item_shield_hp
	item_shield_hp = minf(item_shield_max, item_shield_hp + amount)
	var gained: float = item_shield_hp - before
	if gained <= 0.0:
		return
	BalanceLogScript.on_gain("s:hadime_kuyu", 0.0, gained)
	item_shield_changed.emit(item_shield_hp, item_shield_max)
	_kalkan_bagi_mirror(gained)
	_spawn_floating_text("+%d" % int(round(gained)), Color(0.4, 0.7, 1.0), true, -46.0)


## ---------- R: Karabasan ----------
func _skill_hadime_nightmare() -> void:
	_hadime_nightmare_active = true
	_hadime_r_tick_timer = 0.5
	_hadime_r_fear_timer = 0.0
	_hadime_r_feared.clear()
	## Talon Ayna Formu'yla aynı desen: TABAN ölçek büyür (ateş sarsıntısı/diğer sıfırlamalar formu bozmasın).
	if _hadime_nightmare_orig_scale == Vector2.ZERO:
		_hadime_nightmare_orig_scale = char_base_anim_scale
	char_base_anim_scale = _hadime_nightmare_orig_scale * HadimeMath.R_SCALE_MULT
	if is_instance_valid(anim):
		anim.scale = char_base_anim_scale * _pet_size_mult
	_play_and_broadcast_skill_fx(FxHadimeNightmareBurstScene)
	_play_skill_sfx("hadime_nightmare")


func _end_hadime_nightmare() -> void:
	_hadime_nightmare_active = false
	_hadime_r_feared.clear()
	if _hadime_nightmare_orig_scale != Vector2.ZERO:
		char_base_anim_scale = _hadime_nightmare_orig_scale
		_hadime_nightmare_orig_scale = Vector2.ZERO
		if is_instance_valid(anim):
			anim.scale = char_base_anim_scale * _pet_size_mult


## Yaklaşan her yaratık 1 sn korkar (aynı yaratık en erken korkusu bitince yeniden - istemcide her apply_fear host'a
## bir RPC olduğu için sürekli değil). Yakındakiler saniyede %80 saldırı gücü hasar alır. Bosslar korkmaz (enemy.gd).
func _process_hadime_nightmare(delta: float) -> void:
	if not _hadime_nightmare_active:
		return
	_hadime_r_fear_timer -= delta
	if _hadime_r_fear_timer <= 0.0:
		_hadime_r_fear_timer = HadimeMath.R_FEAR_SCAN
		var now: int = Time.get_ticks_msec()
		var fear_ms: int = int(HadimeMath.R_FEAR_TIME * 1000.0)
		if _hadime_r_feared.size() > 256:
			_hadime_r_feared.clear()
		for e in get_tree().get_nodes_in_group("enemies"):
			if not is_instance_valid(e) or not (e is Node2D) or e.get("is_dead") == true or e.get("is_boss") == true:
				continue
			if global_position.distance_to((e as Node2D).global_position) > HadimeMath.R_RADIUS:
				continue
			var id: int = e.get_instance_id()
			if now - int(_hadime_r_feared.get(id, -1000000)) < fear_ms:
				continue
			_hadime_r_feared[id] = now
			if e.has_method("apply_fear"):
				BalanceLogScript.on_cc("s:hadime_kabus", "fear", e, HadimeMath.R_FEAR_TIME)
				e.apply_fear(global_position, HadimeMath.R_FEAR_TIME)
	_hadime_r_tick_timer -= delta
	if _hadime_r_tick_timer <= 0.0:
		_hadime_r_tick_timer += HadimeMath.R_TICK
		var is_crit: bool = _roll_ability_crit()
		var dmg: float = _apply_ability_crit(damage_bonus * HadimeMath.R_DAMAGE_RATIO * _hadime_damage_mult(), is_crit)
		for e in get_tree().get_nodes_in_group("enemies"):
			if not is_instance_valid(e) or not (e is Node2D) or e.get("is_dead") == true:
				continue
			if global_position.distance_to((e as Node2D).global_position) > HadimeMath.R_RADIUS:
				continue
			if e.has_method("take_damage"):
				BalanceLogScript.tag(&"s:hadime_kabus")
				e.take_damage(dmg, is_crit, 0.0, true)


## ---------- Pasif: Ruh Göçü (hayalet) ----------
## Yere düşerken (_go_down): kanal/form kapanır (ceset normal boyda, düz yatsın).
func _hadime_on_go_down() -> void:
	if not _is_hadime():
		return
	_hadime_end_q()
	if _hadime_nightmare_active:
		if skill3_state == "active":
			_cancel_active_skill3_early()
		else:
			_end_hadime_nightmare()
	_hadime_ghost_active = false


## Düştükten GHOST_RISE_DELAY sn sonra (_process_downed): beden (ölüm klibinin son karesi) yerde kalır, ruh ölüm klibinin
## TERSİYLE (ghostrise_<yön>, SpriteFrames'te ayrı klip - uzak istemciler de sadece klip adını görür) yarı saydam kalkar.
func _hadime_rise_ghost() -> void:
	_hadime_ghost_active = true
	_hadime_ghost_time = 0.0
	BalanceLogScript.on_util("s:hadime_pasif", "uses") ## Shift ipucu "BU OYUNDA" (madde 531)
	## Kullanıcı isteği (2026-09-25): "hayalet formu olarak kalktığında kalkanı dolu olarak hayalet formuna geçsin yoksa
	## yetenek kullanamıyor" - düşerken kalkan genelde sıfırdır (hasar önce kalkandan düşer). Doğrudan doldurulur:
	## heal_shield ölüyken çalışmaz ve Kalkan Bağı'na YANSITILMAZ (bu bir pasif sıfırlama, partnere bedava kalkan olmasın).
	if item_shield_max > 0.0:
		item_shield_hp = item_shield_max
		_shield_regen_tick_pending = 0.0
		item_shield_changed.emit(item_shield_hp, item_shield_max)
	_hadime_corpse_pos = global_position
	var clip: String = String(anim.animation) if is_instance_valid(anim) else ""
	if not clip.begins_with("death") and is_instance_valid(anim):
		clip = CharAnim.pick(anim.sprite_frames, ["death_" + facing, "death"])
	_hadime_corpse_clip = clip
	var corpse: Node2D = HadimeMath.spawn_corpse(self, anim, clip, _hadime_corpse_pos)
	## Ölüm ve diriltme (geri sarma) efektleri bedenin üstünde kalsın - arkadaşlar CESEDİ diriltir (bkz. _death_fx_parent).
	for fx in [_death_status_fx, _revive_rewind_fx]:
		if fx != null and is_instance_valid(fx):
			fx.reparent(corpse, false)
	## Hiçbir Area2D (altın/yemek/sandık/satıcı/ev kapısı) hayaleti görmesin: hiçbir şey toplayamaz, etkileşemez.
	_hadime_saved_collision_layer = collision_layer
	collision_layer = 0
	_hadime_set_weapons_visible(false)
	facing = CharAnim.dir_of(clip)
	var rise: String = CharAnim.pick(anim.sprite_frames, [HadimeMath.GHOST_RISE_PREFIX + facing])
	if rise != "":
		_play_action_anim(rise)
	_play_skill_sfx("hadime_ghost")
	_spawn_floating_text("RUH GÖÇÜ", Color(0.8, 1.0, 0.9))


## Hayalet: SADECE yürür ve Q/E/R kullanır. Silahlar (weapon.gd is_dead/is_downed), toplama (collision_layer 0),
## diriltme (uzak kopyada is_downed), yaratık hedeflemesi (enemy.gd downed kontrolü) mevcut "yerde" kurallarıyla kapalı.
## Kalkan yenilenmeye devam eder (yetenek bedelleri için).
func _process_hadime_ghost(delta: float) -> void:
	_hadime_ghost_time += delta
	var input_direction := Vector2.ZERO
	var rising: bool = _hadime_ghost_time < HadimeMath.GHOST_RISE_LOCK
	if not rising and not _menu_input_locked and not is_chat_typing:
		input_direction = _reading_filter_input(Input.get_vector("move_left", "move_right", "move_up", "move_down"))
	velocity = input_direction * get_effective_move_speed()
	_block_movement_into_terrain()
	move_and_slide()
	_clamp_to_map_bounds()
	_update_facing(input_direction)
	_update_animation(input_direction.length() > 0.1)
	_process_skill(_cd_delta(skill_state, delta))
	_process_skill2(_cd_delta(skill2_state, delta))
	_process_skill3(_cd_delta(skill3_state, delta))
	_process_item_shield(_rdelta(delta))
	_process_shield_regen_tick(_rdelta(delta))
	_process_hadime(delta)
	if rising or _skill_keys_blocked():
		return
	if Input.is_action_just_pressed("mana_shield") and not _menu_input_locked:
		toggle_mana_shield() ## madde 842
	if is_in_merchant_zone:
		return
	if Input.is_action_just_pressed("skill") and _skill_slot_unlocked_or_warn("skill"):
		_hadime_toggle_q()
	if Input.is_action_just_pressed("skill2") and skill2_state == "ready" and _skill_slot_unlocked_or_warn("skill2"):
		_activate_skill2()
	if Input.is_action_just_pressed("skill3") and skill3_state == "ready" and _skill_slot_unlocked_or_warn("skill3"):
		_activate_skill3()


## Diriltme (arkadaş cesedi diriltti / tek oyunculuda süre doldu) ya da kalıcı ölüm: ruh bedenine döner.
## final_death: kalıcı ölümde beden yeniden "ölmesin" diye ölüm klibinin son karesinde bırakılır (_detach_death_camera
## aynı klibi görünce baştan oynatmaz).
func _hadime_end_ghost(final_death: bool) -> void:
	if not _hadime_ghost_active:
		return
	_hadime_ghost_active = false
	_hadime_end_q()
	if _hadime_nightmare_active:
		if skill3_state == "active":
			_cancel_active_skill3_early()
		else:
			_end_hadime_nightmare()
	global_position = _hadime_corpse_pos
	velocity = Vector2.ZERO
	reset_physics_interpolation()
	HadimeMath.remove_corpse(self)
	if _hadime_saved_collision_layer >= 0:
		collision_layer = _hadime_saved_collision_layer
		_hadime_saved_collision_layer = -1
	_hadime_set_weapons_visible(true)
	facing = CharAnim.dir_of(_hadime_corpse_clip)
	if final_death and is_instance_valid(anim) and anim.sprite_frames and anim.sprite_frames.has_animation(_hadime_corpse_clip):
		anim.play(_hadime_corpse_clip)
		anim.frame = anim.sprite_frames.get_frame_count(_hadime_corpse_clip) - 1
		anim.pause()


## Hayalet silah kullanamaz (weapon.gd zaten ateş etmez). Yere saçılan silahlar karakterin ANLIK konumuna göre
## yerleştiği için hayaletle birlikte sürüklenirdi - hayalet süresince gizlenir (remote_player.gd'de aynı karar).
## Gölge sprite'ı silahın değil karakterin çocuğu (weapon.gd _attach_shadow_under_owner) - ayrıca gizlenir.
func _hadime_set_weapons_visible(v: bool) -> void:
	for w in owned_weapon_nodes:
		if not is_instance_valid(w):
			continue
		w.visible = v
		var sh: Variant = w.get("shadow_sprite")
		if sh != null and is_instance_valid(sh):
			(sh as CanvasItem).visible = v


## Diriltme kanalının ölçüldüğü nokta: hayaletken CESET (arkadaşlar bedenin yanında durur), değilse karakterin kendisi.
func _revive_anchor_position() -> Vector2:
	return _hadime_corpse_pos if _hadime_ghost_active else global_position


## Ölüm (fx_death) / diriltme (fx_revive_rewind) efektlerinin ebeveyni: hayaletken ceset.
func _death_fx_parent() -> Node:
	if _hadime_ghost_active:
		var corpse: Node2D = HadimeMath.get_corpse(self)
		if corpse != null:
			return corpse
	return self


## Tek oyunculuda diriltecek arkadaş yok: Hadime'nin hayaleti GHOST_SP_TIME sn savaşır, SON 3 sn'de (REVIVE_CHANNEL_TIME)
## normal diriltme kanalı dolar ve bedenine döner (kullanıcı seçimi: "Hayalet 20sn, sonra dirilir").
func _hadime_sp_revive_allowed() -> bool:
	if not _is_hadime():
		return true
	return _downed_time >= HadimeMath.GHOST_RISE_DELAY + HadimeMath.GHOST_SP_TIME - REVIVE_CHANNEL_TIME


## Her kare (ölü/düşmüşken de): Q'da havaya süzülme, Karabasan (koyu siluet + aura) / hayalet (yarı saydam) görünümü.
func _process_hadime_visuals(_delta: float) -> void:
	if not _is_hadime() or not is_instance_valid(anim):
		return
	var lift: float = HadimeMath.channel_lift(_hadime_q_time) if _hadime_q_active else 0.0
	anim.offset = _hadime_base_offset + Vector2(0, -lift)
	HadimeMath.apply_form(anim, _hadime_nightmare_active, _hadime_ghost_active)
	if _hadime_aura_on != _hadime_nightmare_active:
		_hadime_aura_on = _hadime_nightmare_active
		HadimeMath.set_nightmare_aura(self, _hadime_aura_on)
	## Q'da havaya süzülürken ayak altında karanlık uçma parçacıkları (sprite sayfası, bkz. fx_hadime_ground_loop.gd).
	if _hadime_levitate_on != _hadime_q_active:
		_hadime_levitate_on = _hadime_q_active
		HadimeMath.set_levitate_fx(self, _hadime_levitate_on)
	if shadow:
		shadow.modulate.a = HadimeMath.GHOST_ALPHA if _hadime_ghost_active else 1.0


## main.gd extra["hadime"] - diğer oyunculardaki kukla (remote_player.gd _apply_hadime_net_state) bundan kurulur.
func get_hadime_net_state() -> Dictionary:
	if not _is_hadime():
		return {}
	var st: Dictionary = {"q": _hadime_q_active, "nm": _hadime_nightmare_active, "gh": _hadime_ghost_active}
	if _hadime_ghost_active:
		st["cp"] = _hadime_corpse_pos
		st["cc"] = _hadime_corpse_clip
	return st


## =====================================================================================
## CADI (roster id 15, kullanıcı isteği 2026-10-13) - sabitler/formüller/görsel yardımcılar scripts/cadi_math.gd (TEK kaynak)
## =====================================================================================
## Pasif Şans Tılsımı, Q Zehirli Duman (aç/kapa), E Uçan Süpürge (takım arkadaşlarını da taşır), R İksir Çantası (5 yük,
## rastgele iksir). Tasarım notu cadi_math.gd başında. Çok oyunculu:
##  - sürekli durumlar (Q açık mı, süpürgede mi) main.gd extra["cadi"] ile, YOLCULUK (her karakter) extra["cride"] ile gider;
##  - dünya efektleri (bulut, şişe atışı, biniş dumanı) "cadi_fx" / "cadi_throw" (network_manager.gd) - kopyalar sadece görsel;
##  - hasar/yaratık etkileri kasterin kopyasında bir kez hesaplanır (yaratık tarafı istemciden host'a kendi yoluyla taşır).
var _cadi_passive_luck: float = 0.0
var _cadi_q_active: bool = false
var _cadi_q_cost_timer: float = 0.0
var _cadi_since_smoke: float = 0.0
var _cadi_last_smoke_pos: Vector2 = Vector2.INF
var _cadi_potion_on: bool = false
var _cadi_smoke_scan: float = 0.0
## Yaratık (instance id) -> dumandan bir sonraki hasarı alabileceği an (msn): kaç bulutun içinde olursa olsun saniyede 3 tik (CadiMath.Q_HIT_INTERVAL).
var _cadi_smoke_next_hit: Dictionary = {}
## Yaratık (instance id) -> Yapışkan Duman yavaşlatmasının bir sonraki yenilenme anı (msn): tikte değil saniyede bir (CadiMath.Q_SLOW_REFRESH).
var _cadi_smoke_next_slow: Dictionary = {}
var _cadi_broom_active: bool = false
var _cadi_broom_time: float = 0.0
var _cadi_broom_visual_on: bool = false
var _cadi_regen_timer: float = 0.0
var _cadi_knock_bonus: float = 0.0
var _cadi_contact_cooldowns: Dictionary = {}
var cadi_r_charges: int = CadiMath.R_MAX_CHARGES
var _cadi_r_recharge_timer: float = 0.0
var _cadi_r_recharge_total: float = 0.0
var _cadi_r_lock: float = 0.0
var _cadi_next_potion: int = -1
var _cadi_last_potion: int = -1
## Karakter sprite'ının taban ofseti (DEFS "offset") - süpürgedeyken yükselme bu tabana eklenir; süpürge görseli de okur.
var cadi_base_offset: Vector2 = Vector2(0, -1.8)
## YOLCULUK (HER karakter): süpürgesine bindiğimiz cadının peer id'si (0 = binmiyoruz).
var cadi_ride_host_peer: int = 0
var _cadi_ride_time: float = 0.0
var _cadi_remount_lock: float = 0.0
var _cadi_dismount_hold: float = 0.0 ## süpürgedeyken hareket girdisinin kesintisiz basılı kaldığı süre
var _cadi_autorun_dir: Vector2 = Vector2.ZERO ## inişten sonra girdi yokken koşulan yön
var _cadi_autorun_left: float = 0.0
var _cadi_lift_applied: bool = false


func _is_cadi() -> bool:
	return CadiMath.is_cadi(GameManager.selected_char_id)


## Süpürge görseli ve yolcular bu üçünü sorar (remote_player.gd'de aynı adlı karşılıkları var).
func is_cadi_broom_active() -> bool:
	return _cadi_broom_active


func cadi_broom_time() -> float:
	return _cadi_broom_time


func cadi_peer() -> int:
	return CadiMath.local_peer(get_tree())


## main.gd extra["cadi"]: [Q açık mı, süpürgede mi] - remote_player.gd _apply_cadi_net_state.
func get_cadi_net_state() -> Array:
	return [1 if _cadi_q_active else 0, 1 if _cadi_broom_active else 0]


func _cadi_facing_vector() -> Vector2:
	match facing:
		"left":
			return Vector2.LEFT
		"right":
			return Vector2.RIGHT
		"up":
			return Vector2.UP
	return Vector2.DOWN


func _cadi_feet() -> Vector2:
	return global_position + CadiMath.FEET_LOCAL * 0.5


## Her kare, ölü/düşmüşken de (erken dönüşlerden ÖNCE): ölünce süpürge/duman kapanır, binenlerin yükselmesi ve cadının
## şişe/süpürge görselleri güncellenir. Yolculuk kısmı HER karakterde çalışır.
func _process_cadi_visuals(delta: float) -> void:
	if is_dead or is_downed:
		if cadi_ride_host_peer != 0:
			_cadi_dismount()
		if _cadi_broom_active:
			_cadi_cancel_broom()
		if _cadi_q_active:
			_cadi_end_q()
	if _cadi_broom_active:
		_cadi_broom_time += delta
	var riding: bool = _cadi_broom_active or cadi_ride_host_peer != 0
	if is_instance_valid(anim):
		if riding:
			var t: float = _cadi_broom_time
			if not _cadi_broom_active:
				var host: Node = CadiMath.player_node(get_tree(), cadi_ride_host_peer)
				t = float(host.call("cadi_broom_time")) if host != null and host.has_method("cadi_broom_time") else _cadi_ride_time
			anim.offset = cadi_base_offset + Vector2(0, -CadiMath.rider_lift(t))
			_cadi_lift_applied = true
		elif _cadi_lift_applied:
			anim.offset = cadi_base_offset
			_cadi_lift_applied = false
	if not _is_cadi():
		return
	if _cadi_potion_on != _cadi_q_active:
		_cadi_potion_on = _cadi_q_active
		CadiMath.set_potion_visual(self, _cadi_potion_on)
	if _cadi_broom_visual_on != _cadi_broom_active:
		_cadi_broom_visual_on = _cadi_broom_active
		CadiMath.set_broom_visual(self, _cadi_broom_visual_on)


func _process_cadi(delta: float) -> void:
	if not _is_cadi():
		return
	_process_cadi_passive()
	_process_cadi_q(delta)
	_process_cadi_smoke(delta)
	_process_cadi_broom(delta)
	_process_cadi_r(delta)


## ---------- Pasif: Şans Tılsımı ----------
## Her eksik %5 can başına +1 şans. Şans tek bir sayaç (luck) olduğu için fark kadar eklenip çıkarılır.
func _process_cadi_passive() -> void:
	var want: float = 0.0
	if not is_dead and max_health > 0.0:
		var missing: float = clampf(1.0 - health / max_health, 0.0, 1.0)
		## 0,001: tam eşikteki (ör. tam %95 can) kayan nokta hatası bir basamak eksik saymasın.
		want = floorf(missing / CadiMath.PASSIVE_HP_STEP + 0.001) * CadiMath.PASSIVE_LUCK_PER_STEP
	if not is_equal_approx(want, _cadi_passive_luck):
		luck += want - _cadi_passive_luck
		_cadi_passive_luck = want


## HUD pasif rozeti (hud.gd): şu an pasiften gelen şans.
func get_cadi_passive_luck() -> int:
	return int(_cadi_passive_luck)


## ---------- Q: Zehirli Duman ----------
## Saniyelik bedel = azami kalkanın %0,5'i + 5 (CadiMath.Q_COST_*). Evrim "Tutumlu Karışım": yarısı.
func _cadi_q_cost() -> float:
	if _evo_skill_free("skill"):
		return 0.0
	var evo_mult: float = CadiMath.EVO_Q_COST_MULT if has_evo("cadi_q3") else 1.0
	return (item_shield_max * CadiMath.Q_COST_PERCENT_OF_MAX + CadiMath.Q_COST_FLAT) \
		* (1.0 - item_skill_shield_cost_reduction) * evo_mult


## Q tuşu: kapalıysa (ve hazırsa) açar, açıksa kapatır - açıldıktan sonraki 1 sn'de gelen basış yok sayılır (spam koruması).
func _cadi_toggle_q() -> void:
	if _cadi_q_active:
		if _toggle_close_allowed("skill"):
			_cadi_end_q()
	elif skill_state == "ready":
		_cadi_try_start_q()


func _cadi_try_start_q() -> void:
	if _cadi_q_active or skill_state != "ready":
		return
	var cost: float = _cadi_q_cost()
	if not _has_enough_ability_shield(cost):
		_spawn_floating_text("MANA YETERSİZ", Color(0.4, 0.7, 1.0))
		return
	_spend_ability_shield_cost(cost)
	var timing: Dictionary = _skill_timing_for(CadiMath.Q_SKILL_ID)
	_skill_duration = timing["duration"]
	_skill_cooldown = timing["cooldown"] * (1.0 - get_cooldown_reduction())
	skill_state = "active"
	skill_timer = _skill_duration
	skill_total_elapsed = 0.0
	_cadi_q_active = true
	_toggle_mark_opened("skill")
	_cadi_q_cost_timer = 1.0
	## İlk bulut hemen düşsün.
	_cadi_since_smoke = CadiMath.SMOKE_IDLE_INTERVAL
	_play_cast_animation()
	_play_skill_sfx("hadime_q") ## geçici: Cadı'ya özel ses yok (kullanıcıdan referans bekleniyor - bkz. madde notu)


## Q'ya tekrar basılınca, satıcı bölgesine/eve girilince ya da bir sonraki saniyenin kalkan bedeli yetmeyince biter.
## Yerdeki bulutlar ömürlerini tamamlar (hasar vermeye devam eder).
func _cadi_end_q() -> void:
	if not _cadi_q_active:
		return
	_cadi_q_active = false
	skill_state = "cooldown"
	_skill_duration = 0.0
	_skill_cooldown = float(_skill_timing_for(CadiMath.Q_SKILL_ID)["cooldown"]) * (1.0 - get_cooldown_reduction())
	skill_timer = _skill_cooldown
	skill_total_elapsed = 0.0


func _process_cadi_q(delta: float) -> void:
	if not _cadi_q_active:
		return
	if is_in_merchant_zone or is_indoors:
		_cadi_end_q()
		return
	_cadi_q_cost_timer -= delta
	if _cadi_q_cost_timer <= 0.0:
		_cadi_q_cost_timer += 1.0
		var cost: float = _cadi_q_cost()
		if not _has_enough_ability_shield(cost):
			_spawn_floating_text("MANA YETERSİZ", Color(0.4, 0.7, 1.0))
			_cadi_end_q()
			return
		_spend_ability_shield_cost(cost)
	## Şişe cadının tam arkasında (görsel düğümle AYNI kural - cadi_potion_visual.gd); bulut dumanın indiği noktada doğar.
	_cadi_since_smoke += delta
	var land: Vector2 = global_position + CadiMath.smoke_land_offset(facing, CadiMath.broom_riders(self))
	var gap: float = INF if _cadi_last_smoke_pos == Vector2.INF else land.distance_to(_cadi_last_smoke_pos)
	var moved: bool = gap >= CadiMath.SMOKE_MIN_STEP
	## Hızlanınca süre dolmadan çok uzaklaşıldıysa hemen yeni bulut: arada boşluk kalmasın (CadiMath.SMOKE_MAX_GAP).
	var gap_open: bool = gap >= CadiMath.SMOKE_MAX_GAP and _cadi_since_smoke >= CadiMath.SMOKE_MIN_DROP_TIME
	if (moved and _cadi_since_smoke >= CadiMath.SMOKE_V_DROP_INTERVAL) or gap_open or _cadi_since_smoke >= CadiMath.SMOKE_IDLE_INTERVAL:
		_cadi_drop_smoke(land, CadiMath.smoke_is_vertical(facing))


## vert: dar + derin bulut (CadiMath.SMOKE_V_RX; artık her bakışta) - kopyalar da aynı türü açsın diye mesajda gider.
func _cadi_drop_smoke(pos: Vector2, vert: bool = false) -> void:
	_cadi_since_smoke = 0.0
	_cadi_last_smoke_pos = pos
	## Evrimler: Kalıcı Duman (+1,5 sn), Yoğun Duman (+%30 boyut) - diğer oyunculardaki kopyalar AYNI seçeneklerle kurulur.
	var life: float = CadiMath.SMOKE_LIFE + (CadiMath.EVO_SMOKE_LIFE_BONUS if has_evo("cadi_q2") else 0.0)
	var size: float = CadiMath.EVO_SMOKE_SIZE_MULT if has_evo("cadi_q4") else 1.0
	var my_peer: int = cadi_peer()
	CadiMath.spawn_smoke(get_tree().current_scene, pos, true, {"life": life, "size": size, "owner_peer": my_peer, "vert": vert})
	if NetworkManager.is_multiplayer_active:
		NetworkManager.send_player_vfx(my_peer, "cadi_fx", pos, {"kind": "smoke", "life": life, "size": size, "vert": vert})


## Dumandaki yaratıklar: saniyede saldırı gücünün %120'si, saniyede 3 küçük tik olarak (her tik %40; kullanıcı 2026-11-06: "tick-tick görünsün,
## saniyede 3 kez, hasar sayıları bölünerek"). Q kapansa da yerdeki bulutlar sürdüğü için her zaman çalışır.
func _process_cadi_smoke(delta: float) -> void:
	_cadi_smoke_scan -= delta
	if _cadi_smoke_scan > 0.0:
		return
	## Artığı koruyarak yeniden kur: `= aralık` her taramaya yarım kare ekler, saniyede 3 yerine ~2,9 tik olurdu. Uzun takılmada birikmesin.
	_cadi_smoke_scan = maxf(_cadi_smoke_scan, -CadiMath.Q_SCAN_INTERVAL) + CadiMath.Q_SCAN_INTERVAL
	var clouds: Array = []
	for s in get_tree().get_nodes_in_group("cadi_smokes"):
		if is_instance_valid(s) and s.get("authoritative") == true and s.is_active():
			clouds.append(s)
	var now: int = Time.get_ticks_msec()
	if clouds.is_empty():
		if _cadi_smoke_next_hit.size() > 0:
			_cadi_smoke_next_hit.clear()
		if _cadi_smoke_next_slow.size() > 0:
			_cadi_smoke_next_slow.clear()
		return
	if _cadi_smoke_next_hit.size() > 512:
		_cadi_smoke_next_hit.clear()
	if _cadi_smoke_next_slow.size() > 512:
		_cadi_smoke_next_slow.clear()
	var tick_ratio: float = CadiMath.Q_DAMAGE_RATIO * CadiMath.Q_HIT_INTERVAL
	var slow: bool = has_evo("cadi_q1")
	var leech: bool = has_evo("cadi_qf")
	var seen: Dictionary = {}
	for s in clouds:
		var reach: float = CadiMath.SMOKE_RX * float(s.size_mult) + 30.0
		for e in EnemyQueryScript.candidates(get_tree(), s.global_position, reach):
			if not is_instance_valid(e) or not (e is Node2D) or e.get("is_dead") == true:
				continue
			var id: int = e.get_instance_id()
			if seen.has(id):
				continue
			var body: float = float(e._body_radius) if "_body_radius" in e else 20.0
			if not s.contains((e as Node2D).global_position, body * 0.5):
				continue
			seen[id] = true
			if now < int(_cadi_smoke_next_hit.get(id, 0)):
				continue
			_cadi_smoke_next_hit[id] = now + int(CadiMath.Q_HIT_MIN_GAP * 1000.0)
			var is_crit: bool = _roll_ability_crit()
			var dmg: float = _apply_ability_crit(damage_bonus * tick_ratio, is_crit)
			if e.has_method("take_damage"):
				## Genel can çalma şansı tik süresiyle ölçeklenir (tik sayısı 3 katına çıktı, saniyelik toplam aynı kalsın).
				lifesteal_tick_mult = CadiMath.Q_HIT_INTERVAL
				BalanceLogScript.tag(&"s:cadi_duman") ## etiket take_damage'ın HEMEN üstünde olmalı (test_balance_log kaynak denetimi)
				e.take_damage(dmg, is_crit, 0.0, true)
				lifesteal_tick_mult = 1.0
			## Evrim "Yapışkan Duman": saniyede bir yenilenir (her tikte değil, istemciden host'a giden etki isteği sayısı düşük
			## kalsın); süre bir sonraki yenilemeye kadar yeter.
			if slow and e.has_method("apply_slow") and now >= int(_cadi_smoke_next_slow.get(id, 0)):
				_cadi_smoke_next_slow[id] = now + int(CadiMath.Q_SLOW_REFRESH * 1000.0)
				BalanceLogScript.on_cc("s:cadi_duman", "slow", e, CadiMath.Q_SLOW_REFRESH + CadiMath.EVO_SMOKE_SLOW_TIME)
				e.apply_slow(CadiMath.EVO_SMOKE_SLOW, CadiMath.Q_SLOW_REFRESH + CadiMath.EVO_SMOKE_SLOW_TIME)
			## Evrim "Kan Buharı": dumanın %3 can emmesi - oyunun can emme kuralıyla (isabet başına o ihtimalle sabit can;
			## alan hasarı olduğu için şans x LIFESTEAL_EFFECTIVENESS; tik başına şans x tik süresi = saniyelik toplam eskisi gibi).
			if leech and not is_dead and health < max_health and randf() < CadiMath.EVO_SMOKE_LIFESTEAL * GameManager.LIFESTEAL_EFFECTIVENESS * CadiMath.Q_HIT_INTERVAL:
				health = min(max_health, health + GameManager.LIFESTEAL_HEAL * heal_power_mult())
				health_changed.emit(health, max_health)


## ---------- E: Uçan Süpürge ----------
func _skill_cadi_broom() -> void:
	_cadi_broom_active = true
	_cadi_broom_time = 0.0
	_cadi_regen_timer = CadiMath.E_REGEN_TICK
	_cadi_contact_cooldowns.clear()
	## Evrim "Rüzgâr Süpürgesi": hız bonusu %20 -> %50.
	skill2_speed_multiplier = CadiMath.EVO_E_SPEED_MULT if has_evo("cadi_e3") else CadiMath.E_SPEED_MULT
	## Evrim "Süpüren Darbe": süpürgedeyken cadının silah isabetleri yaratıkları geri iter (yolculara verilmez) -
	## weapon.gd/projectile.gd'nin okuduğu knockback_force'a süre boyunca eklenir.
	if has_evo("cadi_e4"):
		_cadi_knock_bonus = CadiMath.EVO_E_KNOCKBACK
		knockback_force += _cadi_knock_bonus
	_notify_enchants_skill_used() ## cast klibi (shrug) oynamadığı için efsun "yetenek kullanınca" tetiği elle
	_cadi_poof()
	_play_skill_sfx("vampir_bat_form") ## geçici: Cadı'ya özel ses yok


func _end_cadi_broom() -> void:
	if not _cadi_broom_active:
		return
	_cadi_broom_active = false
	skill2_speed_multiplier = 1.0
	if _cadi_knock_bonus != 0.0:
		knockback_force -= _cadi_knock_bonus
		_cadi_knock_bonus = 0.0
	_cadi_contact_cooldowns.clear()
	_cadi_poof()


## Ölünce/düşünce: doğal bitişle AYNI sonuç (temizlik + tam bekleme), sadece süre dolmadan.
func _cadi_cancel_broom() -> void:
	if not _cadi_broom_active:
		return
	if skill2_state != "active":
		_end_cadi_broom()
		return
	_end_skill2_effects()
	skill2_state = "cooldown"
	skill2_timer = _skill2_cooldown
	skill2_total_elapsed = _skill2_duration


func _cadi_poof() -> void:
	var pos: Vector2 = global_position + Vector2(0, 4)
	CadiMath.spawn_poof(get_tree().current_scene, pos)
	if NetworkManager.is_multiplayer_active:
		NetworkManager.send_player_vfx(cadi_peer(), "cadi_fx", pos, {"kind": "poof"})


func _process_cadi_broom(delta: float) -> void:
	if not _cadi_broom_active:
		return
	_cadi_regen_timer -= delta
	if _cadi_regen_timer <= 0.0:
		_cadi_regen_timer += CadiMath.E_REGEN_TICK
		## "Her saniye saldırı gücünün %10'u kadar kalkan ve can" - yolcular da (cadının saldırı gücüyle; RPC ile kendi istemcilerine).
		var amount: float = damage_bonus * CadiMath.E_REGEN_RATIO
		heal(amount, true, &"s:cadi_supurge")
		heal_shield(amount, true, true, &"s:cadi_supurge")
		for peer in CadiMath.riders_of(get_tree(), cadi_peer()):
			var rider: Node2D = CadiMath.player_node(get_tree(), int(peer))
			if rider != null:
				BalanceLogScript.on_cc("s:cadi_supurge", "passenger", rider, CadiMath.E_DURATION) ## Shift ipucu: taşınan arkadaş (biniş başına bir)
				_apply_heal_to_ally(rider, amount, &"s:cadi_supurge")
				_apply_shield_heal_to_ally(rider, amount, &"s:cadi_supurge")
	if has_evo("cadi_ef"):
		_cadi_process_contact(delta)


## Evrim "Pike" (E finali): süpürgedeyken değdiği yaratığa saldırı gücünün %100'ü + 2 sn yere sabitleme (aynı yaratığa
## EVO_E_CONTACT_INTERVAL'de bir - sabitlemeden uzun, yaratık sonsuza dek kilitlenmez).
func _cadi_process_contact(delta: float) -> void:
	for id in _cadi_contact_cooldowns.keys():
		_cadi_contact_cooldowns[id] -= delta
		if _cadi_contact_cooldowns[id] <= 0.0:
			_cadi_contact_cooldowns.erase(id)
	for e in EnemyQueryScript.candidates(get_tree(), global_position, 90.0):
		if not is_instance_valid(e) or not (e is Node2D) or e.get("is_dead") == true:
			continue
		var reach: float = (float(e._body_radius) if "_body_radius" in e else 20.0) + CadiMath.EVO_E_CONTACT_REACH
		if global_position.distance_squared_to((e as Node2D).global_position) > reach * reach:
			continue
		var id: int = e.get_instance_id()
		if _cadi_contact_cooldowns.has(id):
			continue
		_cadi_contact_cooldowns[id] = CadiMath.EVO_E_CONTACT_INTERVAL
		var is_crit: bool = _roll_ability_crit()
		var dmg: float = _apply_ability_crit(damage_bonus * CadiMath.EVO_E_CONTACT_DAMAGE, is_crit)
		if e.has_method("take_damage"):
			BalanceLogScript.tag(&"s:cadi_supurge_temas")
			e.take_damage(dmg, is_crit, 0.0, true)
		if e.has_method("apply_root"):
			BalanceLogScript.on_cc("s:cadi_supurge", "root", e, CadiMath.EVO_E_CONTACT_ROOT)
			e.apply_root(CadiMath.EVO_E_CONTACT_ROOT)


## Süpürgedeyken sıvışma (evrim "Kıvrak Süpürge", %25): cadı VE yolcular (yolcu cadının evrimine bakar). Yetenek kaynaklı
## olduğu için genel sıvışma sınırının üstüne biner (Elara Q'su gibi - bkz. take_damage).
func _cadi_ride_dodge() -> float:
	if _cadi_broom_active:
		return CadiMath.EVO_E_DODGE if has_evo("cadi_e2") else 0.0
	if cadi_ride_host_peer != 0:
		var host: Node = CadiMath.player_node(get_tree(), cadi_ride_host_peer)
		if host != null and host.has_method("has_evo") and bool(host.call("has_evo", "cadi_e2")):
			return CadiMath.EVO_E_DODGE
	return 0.0


## ---------- Yolculuk (HER karakter; _physics_process hareket bölümünden çağrılır) ----------
## Dönen: bu karede cadının süpürgesinde yolcu muyuz (evetse konum cadıya göre kuruldu, normal hareket atlanır).
## İlk DISMOUNT_LOCK saniye inilemez; sonra hareket girdisi indirir (kullanıcı cevabı 2026-10-13). Silah ve yetenekler çalışır.
func _cadi_passenger_follow(input_dir: Vector2, delta: float) -> bool:
	if _cadi_remount_lock > 0.0:
		_cadi_remount_lock -= delta
	if cadi_ride_host_peer == 0:
		_cadi_try_mount()
		if cadi_ride_host_peer == 0:
			return false
	var host: Node2D = CadiMath.player_node(get_tree(), cadi_ride_host_peer)
	if not CadiMath.can_ride(host) or is_indoors or global_position.distance_to(host.global_position) > CadiMath.RIDE_BREAK_DIST:
		_cadi_dismount()
		return false
	_cadi_ride_time += delta
	_cadi_dismount_hold = _cadi_dismount_hold + delta if input_dir.length() > 0.2 else 0.0
	if _cadi_ride_time >= CadiMath.DISMOUNT_LOCK and _cadi_dismount_hold >= CadiMath.DISMOUNT_HOLD:
		_cadi_dismount(input_dir)
		return false
	var host_facing: String = CadiMath.facing_of(host)
	var seat: int = CadiMath.seat_index(get_tree(), cadi_ride_host_peer, cadi_peer())
	global_position = host.global_position + CadiMath.seat_offset(seat, host_facing)
	facing = host_facing
	return true


## Süpürgedeki bir cadıya değince bineriz (yolcunun KENDİ istemcisi karar verir - konumunu da o yayınlar).
func _cadi_try_mount() -> void:
	if not NetworkManager.is_multiplayer_active or _cadi_remount_lock > 0.0 or _cadi_broom_active or is_indoors or is_in_merchant_zone:
		return
	## Kendi formundayken (yarasa, golem, top, hayalet, hamle/kanal kilitleri) binilmez.
	if _vampir_bat_form_active or _shaman_golem_active or _matthew_ball_active or _hadime_ghost_active or _paladin_movement_locked \
			or is_assasin_dashing or _talon_dashing or _matthew_q_dashing or is_buyucu_channeling or _buyucu_nova_focus_timer > 0.0:
		return
	for rp in get_tree().get_nodes_in_group("remote_allies"):
		if not CadiMath.is_broom_rider(rp):
			continue
		if global_position.distance_to((rp as Node2D).global_position) > CadiMath.MOUNT_RADIUS:
			continue
		if CadiMath.riders_of(get_tree(), int(rp.peer_id)).size() >= CadiMath.MAX_PASSENGERS:
			continue
		cadi_ride_host_peer = int(rp.peer_id)
		_cadi_ride_time = 0.0
		_cadi_poof()
		return


## run_dir: inerken basılı olan hareket girdisi (yoksa cadının baktığı yön). Ölü/düşmüşken otomatik koşu yok.
func _cadi_dismount(run_dir: Vector2 = Vector2.ZERO) -> void:
	if cadi_ride_host_peer == 0:
		return
	var host: Node = CadiMath.player_node(get_tree(), cadi_ride_host_peer)
	cadi_ride_host_peer = 0
	_cadi_ride_time = 0.0
	_cadi_dismount_hold = 0.0
	_cadi_remount_lock = CadiMath.REMOUNT_LOCK
	if not is_dead and not is_downed:
		_cadi_poof()
		if run_dir.length() > 0.2:
			return ## basılı girdiyle indi: zaten koşuyor, oyuncu kendi yönünü yönetir
		if host != null and is_instance_valid(host):
			match CadiMath.facing_of(host):
				"left": _cadi_autorun_dir = Vector2.LEFT
				"right": _cadi_autorun_dir = Vector2.RIGHT
				"up": _cadi_autorun_dir = Vector2.UP
				_: _cadi_autorun_dir = Vector2.DOWN
			_cadi_autorun_left = CadiMath.DISMOUNT_AUTORUN


## ---------- R: İksir Çantası ----------
## Yük dolum süresi: 8 sn; evrim "Hızlı Demleme" dolum hızını %25 artırır. Bekleme azaltma statı da geçerli (Shaman yükleri gibi).
func _cadi_r_recharge_time() -> float:
	var base: float = CadiMath.R_RECHARGE / (CadiMath.EVO_R_RECHARGE_DIV if has_evo("cadi_r2") else 1.0)
	return maxf(0.05, base * (1.0 - get_cooldown_reduction()) * get_pet_ult_cd_mult())


func _cadi_start_r_recharge() -> void:
	_cadi_r_recharge_total = _cadi_r_recharge_time()
	_cadi_r_recharge_timer = _cadi_r_recharge_total


func _process_cadi_r(delta: float) -> void:
	if _cadi_next_potion < 0:
		_cadi_next_potion = CadiMath.roll_potion(_cadi_last_potion)
	if _cadi_r_lock > 0.0:
		_cadi_r_lock -= delta
	_tick_cadi_r_recharge(_rdelta(delta)) ## iksir yük dolumu güvenli alanda donar (madde 325)


## Cadı R iksir yük dolumu (ölüyken de ilerler - bkz. _process_cooldowns_while_down).
func _tick_cadi_r_recharge(delta: float) -> void:
	if cadi_r_charges >= CadiMath.R_MAX_CHARGES:
		return
	_cadi_r_recharge_timer -= delta
	if _cadi_r_recharge_timer <= 0.0:
		cadi_r_charges += 1
		_cadi_r_recharge_timer = 0.0
		if cadi_r_charges < CadiMath.R_MAX_CHARGES:
			_cadi_start_r_recharge()


## Atış başına kalkan bedeli: ulti tarifesinin 1/5'i (5 yük = bir ulti bedeli).
func _cadi_r_cost() -> float:
	if _evo_skill_free("skill3"):
		return 0.0
	return (item_shield_max * SKILL_SHIELD_COST_PERCENT_OF_MAX + SKILL_SHIELD_COST_FLAT) * CadiMath.R_COST_SHARE * (1.0 - item_skill_shield_cost_reduction)


func _cadi_try_throw() -> void:
	if _cadi_r_lock > 0.0:
		return ## spam koruması: atışlar arası 0,5 sn (sessiz)
	if cadi_r_charges <= 0:
		_spawn_floating_text("YÜK YOK", Color(1.0, 0.55, 0.25))
		return
	var cost: float = _cadi_r_cost()
	if not _has_enough_ability_shield(cost):
		_spawn_floating_text("MANA YETERSİZ", Color(0.4, 0.7, 1.0))
		return
	_spend_ability_shield_cost(cost)
	item_shield_ability_slow_timer = ABILITY_SLOW_DURATION
	if _cadi_next_potion < 0:
		_cadi_next_potion = CadiMath.roll_potion(_cadi_last_potion)
	var potion: int = _cadi_next_potion
	_cadi_last_potion = potion
	_cadi_next_potion = CadiMath.roll_potion(potion)
	cadi_r_charges -= 1
	if _cadi_r_recharge_timer <= 0.0:
		_cadi_start_r_recharge()
	_cadi_r_lock = CadiMath.R_THROW_LOCK
	## Süpürgedeyken oturuş pozu bozulmasın (cast klibi _update_animation'da zaten ezilirdi; efsun tetiği elle).
	if _cadi_broom_active or cadi_ride_host_peer != 0:
		_notify_enchants_skill_used()
	else:
		_play_cast_animation()
	## Evrimler: Uzun Etki (+1,5 sn alan), Geniş Karışım (+%40 alan/patlama) - diğer oyunculardaki kopya AYNI seçeneklerle.
	var opts: Dictionary = {
		"duration": CadiMath.ZONE_DURATION + (CadiMath.EVO_ZONE_DURATION_BONUS if has_evo("cadi_r1") else 0.0),
		"size": CadiMath.EVO_ZONE_SIZE_MULT if has_evo("cadi_rf") else 1.0,
		"owner_peer": LimboScript.local_peer(), ## ruh hâli (madde 438): sahibi menüdeyken donsun (limbo.gd)
	}
	var from: Vector2 = global_position + Vector2(0, -14)
	var to: Vector2 = _cadi_pick_throw_target(potion, float(opts["size"]))
	CadiMath.spawn_bottle(get_tree().current_scene, potion, from, to, _on_cadi_bottle_land.bind(opts), opts)
	if NetworkManager.is_multiplayer_active:
		NetworkManager.send_player_vfx(cadi_peer(), "cadi_throw", from, {"to": to, "potion": potion, "duration": opts["duration"], "size": opts["size"]})
	_play_skill_sfx("korsan_bomb_place") ## geçici: Cadı'ya özel ses yok
	_pet_on_ult_used() ## evcil Minik Cadı büyüsü (madde 509; bekleme 90 sn olduğu için her atışta değil)


## Otomatik hedef (kullanıcı cevabı): şifa -> menzildeki canı (oran) en az müttefik, herkes tamsa cadının kendisi;
## diğer iksirler -> menzilde görülebilen yaratıklardan, alan yarıçapında en çok komşusu olanın üstü (en kalabalık küme).
## Yaratık yoksa baktığı yöne sabit mesafe.
func _cadi_pick_throw_target(potion: int, size_mult: float) -> Vector2:
	var feet: Vector2 = _cadi_feet()
	if potion == CadiMath.POTION_SHIELD:
		## Şifa'nın aynısı, ama oran = mana kalkanı doluluğu; kalkanı olmayan (azami 0) müttefik aday değil.
		var best_s: Vector2 = feet
		var best_s_ratio: float = item_shield_hp / item_shield_max if item_shield_max > 0.0 else 1.0
		for rp in get_tree().get_nodes_in_group("remote_allies"):
			if not is_instance_valid(rp) or _ally_is_down(rp):
				continue
			if global_position.distance_to((rp as Node2D).global_position) > CadiMath.R_RANGE:
				continue
			var s_max: float = float(rp.get("item_shield_max"))
			if s_max <= 0.0:
				continue
			var s_ratio: float = float(rp.get("item_shield_hp")) / s_max
			if s_ratio < best_s_ratio - 0.001:
				best_s_ratio = s_ratio
				best_s = (rp as Node2D).global_position + CadiMath.FEET_LOCAL * 0.5
		return best_s
	if potion == CadiMath.POTION_HEAL:
		var best: Vector2 = feet
		var best_ratio: float = health / maxf(1.0, max_health)
		for rp in get_tree().get_nodes_in_group("remote_allies"):
			if not is_instance_valid(rp) or _ally_is_down(rp):
				continue
			if global_position.distance_to((rp as Node2D).global_position) > CadiMath.R_RANGE:
				continue
			var ratio: float = float(rp.get("health")) / maxf(1.0, float(rp.get("max_health")))
			if ratio < best_ratio - 0.001:
				best_ratio = ratio
				best = (rp as Node2D).global_position + CadiMath.FEET_LOCAL * 0.5
		return best
	var cands: Array = []
	for e in EnemyQueryScript.candidates(get_tree(), global_position, CadiMath.R_RANGE + 1.0):
		if not is_instance_valid(e) or not (e is Node2D) or e.get("is_dead") == true:
			continue
		if global_position.distance_to((e as Node2D).global_position) > CadiMath.R_RANGE or not VisionFogScript.can_target(e):
			continue
		cands.append((e as Node2D).global_position)
		if cands.size() >= 80:
			break
	if cands.is_empty():
		return feet + _cadi_facing_vector() * CadiMath.R_FALLBACK_DISTANCE
	var r: Vector2 = CadiMath.zone_radius(size_mult)
	var best_pos: Vector2 = cands[0]
	var best_n: int = -1
	var best_d: float = INF
	for p in cands:
		var n: int = 0
		for q in cands:
			if CadiMath.in_ellipse(q, p, r.x, r.y):
				n += 1
		var d: float = global_position.distance_squared_to(p)
		if n > best_n or (n == best_n and d < best_d):
			best_n = n
			best_d = d
			best_pos = p
	return best_pos


## Şişe yere değdi (SADECE kasterin kopyası): patlama anında hasar verir, diğerleri alan açar.
func _on_cadi_bottle_land(potion: int, pos: Vector2, opts: Dictionary) -> void:
	if not is_inside_tree():
		return
	var size: float = float(opts.get("size", 1.0))
	if potion == CadiMath.POTION_BOOM:
		CadiMath.spawn_boom(get_tree().current_scene, pos, size)
		var radius: float = CadiMath.BOOM_RADIUS * size
		for e in EnemyQueryScript.candidates(get_tree(), pos, radius + 30.0):
			if not is_instance_valid(e) or not (e is Node2D) or e.get("is_dead") == true or not e.has_method("take_damage"):
				continue
			var body: float = float(e._body_radius) if "_body_radius" in e else 20.0
			if pos.distance_to((e as Node2D).global_position) > radius + body * 0.5:
				continue
			var is_crit: bool = _roll_ability_crit()
			BalanceLogScript.tag(&"s:cadi_patlama")
			e.take_damage(_apply_ability_crit(damage_bonus * CadiMath.BOOM_DAMAGE_RATIO, is_crit), is_crit, 0.0, true)
		return
	CadiMath.spawn_zone(get_tree().current_scene, potion, pos, true, _on_cadi_zone_scan, opts)


## Yetkili alan kopyasının taraması (cadi_zone.gd, ZONE_SCAN_INTERVAL'de bir).
func _on_cadi_zone_scan(zone: Node2D, dt: float) -> void:
	if not is_instance_valid(zone) or not is_inside_tree():
		return
	var potion: int = int(zone.get("potion"))
	if potion == CadiMath.POTION_HEAL:
		zone.heal_timer -= dt
		if zone.heal_timer > 0.0:
			return
		zone.heal_timer += CadiMath.HEAL_TICK
		## "Müttefikler üstünde durunca her saniye cadının saldırı gücünün %20'si kadar can" - cadının kendisi dahil.
		var amount: float = damage_bonus * CadiMath.HEAL_RATIO
		if not is_dead and not is_downed and zone.contains(_cadi_feet()):
			heal(amount, true, &"s:cadi_iksir")
		for rp in get_tree().get_nodes_in_group("remote_allies"):
			if is_instance_valid(rp) and zone.contains((rp as Node2D).global_position + CadiMath.FEET_LOCAL * 0.5):
				_apply_heal_to_ally(rp as Node2D, amount, &"s:cadi_iksir")
		return
	if potion == CadiMath.POTION_SHIELD:
		## Şifa iksiriyle AYNI mantık (saniyelik tik, cadı dahil), can yerine mana kalkanı: saldırı gücünün %25'i.
		zone.heal_timer -= dt
		if zone.heal_timer > 0.0:
			return
		zone.heal_timer += CadiMath.HEAL_TICK
		var shield_amount: float = damage_bonus * CadiMath.SHIELD_RATIO
		if not is_dead and not is_downed and item_shield_max > 0.0 and zone.contains(_cadi_feet()):
			heal_shield(shield_amount, true, true, &"s:cadi_kalkan")
		for rp in get_tree().get_nodes_in_group("remote_allies"):
			if not is_instance_valid(rp) or not zone.contains((rp as Node2D).global_position + CadiMath.FEET_LOCAL * 0.5):
				continue
			var ally_max: float = float(rp.get("item_shield_max"))
			if ally_max > 0.0 and float(rp.get("item_shield_hp")) < ally_max: ## kalkanı yok/dolu dosta boş destek+asist yazılmasın
				_apply_shield_heal_to_ally(rp as Node2D, shield_amount, &"s:cadi_kalkan")
		return
	var hits: Dictionary = zone.hit_ids
	var now: int = Time.get_ticks_msec()
	var r: Vector2 = zone.radius()
	for e in EnemyQueryScript.candidates(get_tree(), zone.global_position, r.x + 30.0):
		if not is_instance_valid(e) or not (e is Node2D) or e.get("is_dead") == true:
			continue
		var body: float = float(e._body_radius) if "_body_radius" in e else 20.0
		if not zone.contains((e as Node2D).global_position, body * 0.5):
			continue
		var id: int = e.get_instance_id()
		match potion:
			CadiMath.POTION_MAD:
				## Boss ve elitler delirmez (kullanıcı cevabı). Alanda kaldıkça süre MAD_REAPPLY'de bir tazelenir.
				if e.get("is_boss") == true or e.get("is_elite") == true or not e.has_method("apply_madness"):
					continue
				if now - int(hits.get(id, -1000000)) < int(CadiMath.MAD_REAPPLY * 1000.0):
					continue
				hits[id] = now
				BalanceLogScript.on_cc("s:cadi_iksir", "mad", e, CadiMath.MAD_DURATION)
				e.apply_madness(CadiMath.MAD_DURATION)
			CadiMath.POTION_ICE:
				if hits.has(id):
					continue
				hits[id] = now
				if e.has_method("apply_freeze_full"):
					BalanceLogScript.on_cc("s:cadi_iksir", "freeze", e, CadiMath.ICE_FREEZE_TIME)
					e.apply_freeze_full(CadiMath.ICE_FREEZE_TIME)
				_cadi_zone_damage(e, CadiMath.ICE_DAMAGE_RATIO, &"s:cadi_don")
			CadiMath.POTION_FEAR:
				if hits.has(id):
					continue
				hits[id] = now
				if e.has_method("apply_fear"):
					BalanceLogScript.on_cc("s:cadi_iksir", "fear", e, CadiMath.FEAR_TIME)
					e.apply_fear(zone.global_position, CadiMath.FEAR_TIME)
				_cadi_zone_damage(e, CadiMath.FEAR_DAMAGE_RATIO, &"s:cadi_korku")


func _cadi_zone_damage(e: Node, ratio: float, tag: StringName) -> void:
	if not e.has_method("take_damage"):
		return
	var is_crit: bool = _roll_ability_crit()
	BalanceLogScript.tag(tag)
	e.take_damage(_apply_ability_crit(damage_bonus * ratio, is_crit), is_crit, 0.0, true)


## HUD (hud.gd R ikonu): {} = bu karakter Cadı değil. Yük sayısı/dolumu + SIRADAKİ iksirin ikonu/adı/açıklaması.
func get_cadi_r_hud_state() -> Dictionary:
	if not _is_cadi():
		return {}
	var full: bool = cadi_r_charges >= CadiMath.R_MAX_CHARGES
	var fraction: float = 1.0 if full or _cadi_r_recharge_total <= 0.0 \
		else clampf(1.0 - _cadi_r_recharge_timer / _cadi_r_recharge_total, 0.0, 1.0)
	var p: int = clampi(_cadi_next_potion, 0, CadiMath.POTION_COUNT - 1)
	return {
		"charges": cadi_r_charges,
		"max": CadiMath.R_MAX_CHARGES,
		"fraction": fraction,
		"remaining": 0.0 if full else _cadi_r_recharge_timer,
		"icon": CadiMath.R_ICONS[p],
		"name": Loc.t("%s - sıradaki: %s") % [str(Characters.get_def(CadiMath.CHAR_ID).get("skill3_name", "")), str(CadiMath.POTION_NAMES[p])],
		"desc": "SIRADAKİ - %s: %s

%s" % [str(CadiMath.POTION_NAMES[p]), str(CadiMath.POTION_DESCS[p]), str(Characters.get_def(CadiMath.CHAR_ID).get("skill3_desc", ""))],
		"short_desc": "SIRADAKİ - %s: %s\n\n%s" % [str(CadiMath.POTION_NAMES[p]), str(CadiMath.POTION_DESCS[p]), Characters.short_desc(Characters.get_def(CadiMath.CHAR_ID), "skill3")], ## madde 756
	}


## =====================================================================================
## YETENEK EVRİMLERİ (kullanıcı isteği 2026-09-28) - kart tanımları/metinleri scripts/skill_evolutions.gd (TEK kaynak)
## =====================================================================================
## Her 5 takım seviyesinde level kartlarının YERİNE karaktere özel 3 evrim kartı gelir (level_up_screen.gd evrim modu,
## main.gd _on_upgrade_chosen "evo:<id>" -> apply_skill_evolution). Sahip olunan evrimler skill_evolutions'ta; etkileri
## ilgili yeteneğin kendi kodunda has_evo("<id>") ile okunur (Hadime/Vampir/Melek/Talon/Elara/Korsan/Şovalye/Matthew
## bölümlerinde "Evrim ..." notlarıyla işaretli). Sayılar bu blokta EVO_* sabitlerinde (Hadime'ninkiler hadime_math.gd'de -
## kara delik kopyaları da okur); kart metni skill_evolutions.gd'de - biri değişirse diğeri de değişmeli.
##
## MULTIPLAYER: liste main.gd extra["evo"] ile diğer oyunculara gider (remote_player.gd has_evo) - uzak kuklanın görsel
## kararları (Vampir yarasa formunda silahlar, Talon salvo dönüş hızı, kan kopyaları) ve host'taki simülasyonun sorduğu
## şeyler (Talon mermi kalkanı - get_talon_ward_radius) oradan okunur. Dostlara verilen süreli etkiler (Melek) hedefin KENDİ
## istemcisine NetworkManager.sync_evo_buff ile gider (apply_evo_buff). Dünyada duran evrim alanları (Korsan ateş/mayın)
## evo_area.gd (yetkili kopya burada, diğerleri görsel).
const SkillEvolutionsScript := preload("res://scripts/skill_evolutions.gd")
const EvoAreaScript := preload("res://scripts/evo_area.gd")

## ---- Evrim sabitleri (kart metinleriyle birebir - bkz. skill_evolutions.gd) ----
const EVO_BUFF_REFRESH_TIME := 1.6 ## dost buff'ları saniyelik tiklerde tazelenir, tik kesilince bu kadar sonra düşer
const EVO_KNOCK_INTERVAL := 0.35 ## aynı yaratığa evrim geri itmesi en sık bu aralıkla (her isabet host'a bir RPC)
## Suriyeli Hadime
const EVO_HADIME_HOLE_CD_MULT := 0.7 ## Hızlı Çöküş
const EVO_HADIME_R_EXTRA_DURATION := 5.0 ## Uzun Kabus
const EVO_HADIME_R_CD_MULT := 0.75 ## Tekrarlayan Kabus
const EVO_HADIME_SPEED_LINE_COLOR := Color(0.55, 0.32, 0.75, 0.7) ## Hafif Süzülüş hız çizgisi (koyu mor)
## Vampir Çocuk
const EVO_VAMPIR_Q_CD_MULT := 0.5 ## Açlık
const EVO_VAMPIR_E_CD_MULT := 0.75 ## Çabuk Dönüşüm
## Melek
const EVO_MELEK_KNOCK_DISTANCE := 34.0 ## İtici Işık: "kısa bir mesafe" (px, enemy.gd apply_skill_push)
const EVO_MELEK_Q_CD_MULT := 0.75 ## Çabuk Dua
const EVO_MELEK_RANGE_MULT := 1.5 ## Kopmaz Bağ / Sarsılmaz Bağ
const EVO_MELEK_HEAL_MULT := 1.2 ## Bereket
const EVO_MELEK_SECOND_TARGET_RATIO := 0.5 ## İkiz Şifa
const EVO_MELEK_E_ABSORB := 0.10 ## Kutsal Zırh: +%10 kalkan soğurma
const EVO_MELEK_E_DAMAGE_REDUCTION := 0.15 ## Kutsal Zırh: %15 hasar azaltma
const EVO_MELEK_E_CD_MULT := 0.75 ## Çabuk Kalkan
const EVO_MELEK_SHIELD_MULT := 1.25 ## Güçlü Kalkan
const EVO_MELEK_E_SPEED := 0.25 ## Kanatlı Adımlar
const EVO_MELEK_R_CD_MULT := 0.85 ## Bedelsiz Işık (2026-10-11 R rework): kalkan harcamaz + %15 az bekleme
const EVO_MELEK_HEAL_SHIELD_POWER := 0.15 ## Kutsal Lütuf: +%15 İyileştirme ve Kalkan Gücü (get_heal_shield_power)
const EVO_MELEK_SPEED_LINE_COLOR := Color(0.75, 0.9, 1.0, 0.7)
## Talon
const EVO_TALON_E_CD_MULT := 0.7 ## Çevik Hamle
const EVO_TALON_E_ABSORB := 0.15 ## Sert Duruş
const EVO_TALON_E_ABSORB_TIME := 3.0
const EVO_TALON_E_STUN_TIME := 2.0 ## Sarsıcı Hamle
const EVO_TALON_E_AREA_MULT := 1.3
const EVO_TALON_GHOST_ALPHA := 0.45 ## Hayalet Hamle: hamle boyunca yarı saydam
const EVO_TALON_Q_EXTRA_DURATION := 2.0 ## Uzun Girdap (+%20 dönüş: TalonFormationMath.EVO_SALVO_SPIN_MULT)
const EVO_TALON_SPIN_DAMAGE_RATIO := 0.5 ## Keskin Çember: isabet başına saldırı gücünün %50'si
const EVO_TALON_SPIN_HIT_RADIUS := 22.0 ## dönen silah ikonunun yaratığa "çarptığı" mesafe (dünya birimi)
const EVO_TALON_SPIN_HIT_INTERVAL := 0.5 ## aynı silah aynı yaratığa en sık bu aralıkla çarpar
const EVO_TALON_SALVO_MOVE_MULT := 1.2 ## Koşan Salvo
const EVO_TALON_R_EXTRA_DURATION := 4.0 ## Uzun Yansıma
const EVO_TALON_COPY_LIFESTEAL := 0.2 ## Kan Aynası: kopyaların isabetinde %20 ihtimalle +1 can (oyunun can çalma kuralı)
const EVO_TALON_BLOOD_COPY_TINT := Color(1.0, 0.55, 0.55, 1.0)
## Elara
const EVO_ELARA_E_CD_PER_HIT := 0.02 ## Akışta Kal
const EVO_ELARA_DASH_DISTANCE := 110.0 ## Atılım (dünya birimi)
const EVO_ELARA_DASH_TIME := 0.18
const EVO_ELARA_INVIS_TIME := 1.5 ## Kaybolan Gölge
const EVO_ELARA_TRUE_DAMAGE_RATIO := 0.15 ## Delici Oklar
const EVO_ELARA_LIFESTEAL := 0.15 ## Kan Oku
const EVO_ELARA_Q_KNOCK_DISTANCE := 34.0 ## Ağır Atış
const EVO_ELARA_Q_EXTRA_DURATION := 2.0 ## Uzun Odak
const EVO_ELARA_R_CD_MULT := 0.8 ## Çabuk Tetik
const EVO_ELARA_R_AP_BONUS := 0.2 ## Güçlü Tetik
## Korsan
const KORSAN_MAX_BOMBS_ON_GROUND := 6 ## yeni temel kural (kullanıcı: "normal haline 6 bomba sınırı ekleyelim")
const EVO_KORSAN_BOMB_RADIUS_MULT := 1.3 ## Büyük Barut
const EVO_KORSAN_BOMB_STUN_TIME := 1.0 ## Sersemleten Patlama
const EVO_KORSAN_BLAST_SPEED := 0.3 ## Patlama Rüzgarı
const EVO_KORSAN_BLAST_SPEED_TIME := 2.0
const EVO_KORSAN_FIRE_DURATION := 4.0 ## Cehennem Ateşi
const EVO_KORSAN_FIRE_DPS_RATIO := 0.2
const EVO_KORSAN_FIRE_RADIUS_RATIO := 0.55 ## ateş alanı yarıçapı = patlama yarıçapının bu oranı
const EVO_KORSAN_MAX_BOMB_CHARGES := 5 ## Dolu Cephanelik
const EVO_KORSAN_RECHARGE_SPEED_MULT := 1.25 ## Hızlı Dolum
const EVO_KORSAN_BOMB_POWER_BONUS := 0.2 ## Kuvvetli Barut: saldırı gücü oranı +%20
const EVO_KORSAN_MINE_COUNT := 3 ## Mayın Saçan
const EVO_KORSAN_MINE_DAMAGE_RATIO := 0.3
const EVO_KORSAN_MINE_SLOW := 0.3
const EVO_KORSAN_MINE_LIFETIME := 20.0
const EVO_KORSAN_BOMBARD_BASE_MULT := 0.7 ## temel: alan %30 küçük (kullanıcı)
const EVO_KORSAN_BOMBARD_WIDE_MULT := 1.5 ## Geniş Bombardıman
const EVO_KORSAN_BOMBARD_SLOW := 0.5 ## Ağır Ateş
## Şovalye Adam
const EVO_SOVALYE_TAUNT_VULN := 0.10 ## Meydan Okuma
const EVO_SOVALYE_Q_ABSORB := 0.20 ## Demir İrade (sınırı aşar)
const EVO_SOVALYE_Q_REGEN_MULT := 1.25 ## Güçlü Yenilenme
const EVO_SOVALYE_Q_EXTRA_DURATION := 2.0 ## Uzun Nöbet
const EVO_SOVALYE_Q_INSTANT_SHIELD := 0.15 ## Anında Kalkan: maks. kalkanın %15'i
const EVO_SOVALYE_E_CD_MULT := 0.75 ## Çabuk Bariyer
const EVO_SOVALYE_E_REDIRECT := 0.5 ## Büyük Fedakarlık
const EVO_SOVALYE_E_DAMAGE_BONUS := 0.20 ## Öfkeli Siper: E aktifken saldırı gücü (silah + yetenek hasarı) +%20
const EVO_SOVALYE_E_MOVE_MULT := 1.2 ## Koruyucu Adım
const EVO_SOVALYE_RETRIBUTION_RADIUS := 200.0 ## İntikam Patlaması (dünya birimi)
const EVO_SOVALYE_R_PUSH_RADIUS := 240.0 ## Sarsıcı Patlama
const EVO_SOVALYE_R_PUSH_DISTANCE := 230.0
const EVO_SOVALYE_R_REFLECT := 0.10 ## Yansıtan Kubbe: vuran yaratığa Şovalye'nin azami kalkanının bu oranı (2026-10-10, kullanıcı: "kalkanının %10'u kadar hasar versin")
const EVO_SOVALYE_R_WALK_MULT := 0.3 ## Yürüyen Kale
## Matthew
const EVO_MATTHEW_Q_DAMAGE_MULT := 1.3 ## Keskin Dişler
const EVO_MATTHEW_Q_CD_MULT := 0.7 ## Çevik Köpek (eski adı Çevik Tilki)
const EVO_MATTHEW_Q_TARGETS := 10 ## Sürü Avı
const EVO_MATTHEW_HASTE_MOVE := 0.3 ## Vahşi Koşu
const EVO_MATTHEW_HASTE_ATTACK := 0.5
const EVO_MATTHEW_E_EXTRA_DURATION := 4.0 ## Uzun Av
const EVO_MATTHEW_FOX_STUN_TIME := 1.0 ## Sersemleten Isırık
const EVO_MATTHEW_PATIENCE_TIME := 3.0 ## Avcı Sabrı
const EVO_MATTHEW_PATIENCE_SPEED := 0.15
const EVO_MATTHEW_R_CD_MULT := 0.75 ## Çabuk Fedakarlık
const EVO_MATTHEW_R_SLOW := 0.3 ## Ağır Pençeler
const EVO_MATTHEW_R_SLOW_TIME := 1.5
const EVO_MATTHEW_SPEED_LINE_COLOR := Color(1.0, 0.82, 0.4, 0.55)
## Shaman (2026-10-04) - kart metinleri skill_evolutions.gd DEFS[12]; golem sayıları shaman_golem_math.gd EVO_*, totem sayıları totem_*.gd
const EVO_SHAMAN_Q_CD_MULT := 0.8 ## Çabuk Totem: bekleme -%20
const EVO_SHAMAN_Q_LIFESTEAL := 0.05 ## Ruh Emici: totem isabetlerinde +%5 can çalma (oyunun can çalma kuralı: isabet başına o ihtimalle +1 can)
## Assasin Çocuk (2026-09-30)
const EVO_ASSASIN_Q_EXTRA_DURATION := 6.0 ## Uzun Gölge (madde 774: +2 -> +6 sn)
const EVO_ASSASIN_Q_AP_BONUS := 0.25 ## Pusu: +%25 saldırı gücü (Gölge Adımı aktifken)
const EVO_ASSASIN_Q_SPEED := 0.20 ## Sessiz Adımlar: görünmezken +%20 hareket hızı
const EVO_ASSASIN_SPEED_LINE_COLOR := Color(0.5, 0.25, 0.8, 0.55)
const EVO_ASSASIN_CLONE_TINT := Color(0.24, 0.1, 0.4, 0.78) ## Gölge Kopyası: karakterin kendi sprite'ı bu tonla (evo_area.gd)
const EVO_ASSASIN_TELEPORT_SOUND := "res://assets/audio/arcane_attack.mp3" ## görünmezliğin kendi "fısıltı" sesi, tiz
const EVO_ASSASIN_E_MAX_CHARGES := 3 ## Üçüncü Hamle
const EVO_ASSASIN_E_KILL_REFUND := 0.2 ## Av Zinciri: öldürülen yaratık başına yük bekleme süresi -0,2 sn
const EVO_ASSASIN_E_KILL_FLAG_TIME := 0.6 ## isabetten sonra bu kadar içinde ölürse "bu yetenekle öldürüldü" sayılır (Korsan Ganimet ile aynı)
const EVO_ASSASIN_E_DAMAGE_MULT := 1.3 ## Keskin Pençe: hasar oranı %30 artar (%150 -> %195)
const EVO_ASSASIN_EVADE_TIME := 0.75 ## Rüzgar Gibi: %100 sıvışma süresi
const EVO_ASSASIN_KUNAI_COUNT := 6 ## Kunai Yağmuru
const EVO_ASSASIN_KUNAI_DAMAGE_RATIO := 0.5
const EVO_ASSASIN_KUNAI_SPEED := 520.0 ## dünya birimi/sn
const EVO_ASSASIN_KUNAI_RANGE := 250.0 ## dünya birimi (orman duvarında daha erken düşer)
const EVO_ASSASIN_KUNAI_HIT_RADIUS := 16.0
const EVO_ASSASIN_KUNAI_SOUND := "res://assets/audio/assasin_swing2.mp3"
const EVO_ASSASIN_TRAIL_DURATION := 1.0 ## Gölge İzi
const EVO_ASSASIN_TRAIL_DAMAGE_RATIO := 0.8
const EVO_ASSASIN_TRAIL_WIDTH := 18.0 ## şerit çizgisine bu mesafedeki yaratıklar "temas" eder (dünya birimi)
const EVO_ASSASIN_TRAIL_HIT_INTERVAL := 0.5 ## aynı yaratık üst üste binen şeritlerden en sık bu aralıkla hasar alır
const EVO_ASSASIN_R_CD_MULT := 0.75 ## Çabuk Gölge
## Büyücü Kız (2026-10-04) - kart metinleri skill_evolutions.gd DEFS[4]. E/R evrimleri yuvadaki İKİ varyasyona birden uygulanır.
const EVO_BUYUCU_Q1_SHIELD_RATIO := 0.10 ## Kalkan Akışı: set değişiminde maks. kalkanın %10'u
const EVO_BUYUCU_Q1_COOLDOWN := 10.0
const EVO_BUYUCU_Q2_SPEED := 0.20 ## Büyü Rüzgarı: her yetenekte 2 sn +%20 hareket hızı
const EVO_BUYUCU_Q2_TIME := 2.0
const EVO_BUYUCU_SPEED_LINE_COLOR := Color(0.72, 0.45, 1.0, 0.6)
const EVO_BUYUCU_ALL_CD_MULT := 0.85 ## Akıcı Büyü: Q dahil tüm yetenekler -%15
const EVO_BUYUCU_COST_MULT := 0.75 ## Tutumlu Büyü: kalkan bedeli -%25
const EVO_BUYUCU_ENCHANT_EVERY := 5 ## Efsunlu Büyü: Q hariç her 5 kullanımda bir varyasyon efsunlanır
const EVO_BUYUCU_ENCHANT_POWER := 1.25 ## efsunlu dökümde boyut ve hasar
const EVO_BUYUCU_ARCANE_BLAST_RATIO := 0.75 ## Arcane Patlama: isabetin %75'i çevreye
const EVO_BUYUCU_ARCANE_BLAST_RADIUS := 52.5 ## dünya birimi (2026-11-11 madde 563: 75 -> 52,5, kullanıcı "patlama alanını %30 küçült" - yarıçap x0,7)
const EVO_BUYUCU_TORNADO_VULN := 0.20 ## Arcane Patlama: hortuma yakalanan +%20 hasar alır (enemy.gd "vuln")
const EVO_BUYUCU_TORNADO_VULN_TIME := 2.0 ## her temasta tazelenir (hortum aynı yaratığa saniyede bir değer)
const EVO_BUYUCU_E_CD_MULT := 0.8 ## Çabuk Büyü: Arcane Lanet + Hortum -%20
const EVO_BUYUCU_E_RATIO_MULT := 1.3 ## Güçlü Büyü: oranlar x1,3 (%80 -> %104, %90 -> %117)
const EVO_BUYUCU_ARCANE_PUSH := 45.0 ## Savuran Büyü: "bir miktar" (px, enemy.gd apply_skill_push)
const EVO_BUYUCU_TORNADO_STUN := 1.0
const EVO_BUYUCU_ARCANE_BOUNCES := 7 ## Büyü Fırtınası
const EVO_BUYUCU_TORNADO_COUNT := 5
const EVO_BUYUCU_NOVA_PUSH_MARGIN := 24.0 ## Yükseliş: Don Nova alanın kenarının bu kadar dışına iter
const EVO_BUYUCU_NOVA_PUSH_MIN := 50.0
const EVO_BUYUCU_METEOR_RATE_MULT := 1.3 ## Meteor Sağanağı: sıklık +%30
const EVO_BUYUCU_CRATER_TIME := 5.0 ## Ateş ve Buz: krater ömrü (kullanıcı vermedi - kanal kadar)
const EVO_BUYUCU_CRATER_DPS_RATIO := 0.30 ## yanma: saniyede saldırı gücünün %30'u
const EVO_BUYUCU_CRATER_BURN_TIME := 3.0
const EVO_BUYUCU_CRATER_RADIUS_RATIO := 0.8 ## krater = meteor patlama alanının bu oranı
const EVO_BUYUCU_NOVA_FREEZE_TIME := 3.0 ## Ateş ve Buz: Don Nova'nın ilk 3 sn'si donma
const EVO_BUYUCU_NOVA_FREEZE_MAX_DELAY := 0.75 ## itmeyle birlikteyken donma itme bitince başlar (en geç)

## ---- Evrim efektleri (tools/gen_evolution_fx.py -> assets/fx/evolution). Sahneler ilk kullanımda yüklenir (preload DEĞİL):
## yeni sayfalar editörde henüz içe aktarılmamışsa player.gd'nin derlenmesini bozmasın, sadece efekt çıkmasın. Dünya konumlu
## olanlar _evo_world_fx ("hitscan_impact" yayını), karaktere bağlı olanlar _play_and_broadcast_skill_fx ile - iki durumda
## da diğer oyuncular AYNI sahneyi görür.
static var _evo_scene_cache: Dictionary = {}

static func _evo_scene(path: String) -> PackedScene:
	if not _evo_scene_cache.has(path):
		_evo_scene_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return _evo_scene_cache[path]

var FxEvoGainScene: PackedScene:
	get:
		return _evo_scene("res://scenes/fx_evo_gain.tscn")
var FxEvoHadimeCurseBurstScene: PackedScene:
	get:
		return _evo_scene("res://scenes/fx_evo_curse_burst.tscn")
var FxEvoHadimeHoleBurstScene: PackedScene:
	get:
		return _evo_scene("res://scenes/fx_evo_hole_burst.tscn")
var FxEvoBloodShieldScene: PackedScene:
	get:
		return _evo_scene("res://scenes/fx_evo_blood_shield.tscn")
var FxEvoBatSwoopScene: PackedScene:
	get:
		return _evo_scene("res://scenes/fx_evo_bat_swoop.tscn")
var FxEvoBloodBurstScene: PackedScene:
	get:
		return _evo_scene("res://scenes/fx_evo_blood_burst.tscn")
var FxEvoHealPulseScene: PackedScene:
	get:
		return _evo_scene("res://scenes/fx_evo_heal_pulse.tscn")
var FxEvoCooldownResetScene: PackedScene:
	get:
		return _evo_scene("res://scenes/fx_evo_cooldown_reset.tscn")
var FxEvoTalonWardScene: PackedScene:
	get:
		return _evo_scene("res://scenes/fx_evo_talon_ward.tscn")
var FxEvoSpinSparkScene: PackedScene:
	get:
		return _evo_scene("res://scenes/fx_evo_spin_spark.tscn")
var FxEvoVanishScene: PackedScene:
	get:
		return _evo_scene("res://scenes/fx_evo_vanish.tscn")
var FxEvoShieldRefillScene: PackedScene:
	get:
		return _evo_scene("res://scenes/fx_evo_shield_refill.tscn")
var FxEvoReflectSparkScene: PackedScene:
	get:
		return _evo_scene("res://scenes/fx_evo_reflect_spark.tscn")
var FxEvoShockwaveScene: PackedScene:
	get:
		return _evo_scene("res://scenes/fx_evo_shockwave.tscn")
var FxEvoRetributionScene: PackedScene:
	get:
		return _evo_scene("res://scenes/fx_evo_retribution.tscn")
var FxEvoAssasinEmpowerScene: PackedScene:
	get:
		return _evo_scene("res://scenes/fx_evo_assasin_empower.tscn")
var FxEvoShadowPuffScene: PackedScene:
	get:
		return _evo_scene("res://scenes/fx_evo_shadow_puff.tscn")
var FxEvoAssasinEvadeScene: PackedScene:
	get:
		return _evo_scene("res://scenes/fx_evo_assasin_evade.tscn")
var FxEvoKunaiHitScene: PackedScene:
	get:
		return _evo_scene("res://scenes/fx_evo_kunai_hit.tscn")
## Büyücü Kız "Efsunlu Büyü": efsunlu varyasyon dökülünce ayak altında altın-mor rün parlaması + yükselen kıvılcımlar.
var FxBuyucuSurgeWaveScene: PackedScene:
	get:
		return _evo_scene("res://scenes/fx_buyucu_surge_wave.tscn")
var FxEvoBuyucuEnchantScene: PackedScene:
	get:
		return _evo_scene("res://scenes/fx_evo_buyucu_enchant.tscn")

## Sahip olunan evrimler (id -> true).
var skill_evolutions: Dictionary = {}
## Elara "Tam Odak" (E finali): Gerçek Hasar'ın saldırı hızı TOPLAM hıza uygulanır - weapon.gd _effective_fire_wait
## _player_flag("elara_focus_total") ile okur (özellik: silahın okuyabilmesi için "in"/get() ile görünür olmalı).
var elara_focus_total: bool:
	get:
		return has_evo("elara_qf")
## Dostlardan (Melek) ya da kendinden gelen süreli evrim buff'ları: anahtar -> [değer, bitiş ms]. Anahtarlar: "knock"
## (saldırıların geri itme mesafesi), "absorb" (+kalkan soğurma), "dmg_red" (hasar azaltma), "speed" (+hareket hızı).
var _evo_buffs: Dictionary = {}
var _evo_hit_cd: Dictionary = {} ## "<yaratık id>:<tür>" -> bir sonraki izinli ms (evrim vuruş etkilerinin RPC seli olmasın)
var _evo_speed_line_timer: float = 0.0
## Hadime
var _hadime_speed_line_timer: float = 0.0
## Melek "İkiz Şifa"
var _melek_q_ally_target2: Node2D = null
var _melek_heal_ally2_aura_on: bool = false
## Talon
var _evo_talon_absorb_until_msec: int = 0
var _evo_talon_ghost_dash: bool = false
var _evo_talon_spin_hit_cd: Dictionary = {}
var _evo_talon_ward_fx: Node = null
## Elara
var _evo_elara_invis_timer: float = 0.0
var _evo_elara_r_ap_bonus: float = 0.0
var _evo_dash_lock: bool = false
## Korsan
var _evo_korsan_speed_until_msec: int = 0
## Şovalye
var _sovalye_retribution_active: bool = false
var _sovalye_retribution_accum: float = 0.0
## Assasin Çocuk
var _assasin_empower_fx: Node = null
var _assasin_clone: Variant = null ## evo_area.gd "assasin_clone" (tipsiz: güvenlik süresinde kendi kendine silinebilir)
## Oakley (madde 348, skill_evolutions.gd DEFS[2]). Q'nun ek sayıları fx_oakley_bee_guard.gd (FLOWER_DUST_*) ve enemy.gd (BEE_PLAGUE_*) içinde.
const EVO_OAKLEY_Q_CD_MULT := 0.75 ## Çabuk Kovan
const EVO_OAKLEY_Q_STING_INTERVAL := 0.7 ## Öfkeli Sürü (varsayılan 1,0 sn)
const EVO_OAKLEY_Q_RANGE_MULT := 1.3 ## Geniş Halka
const EVO_OAKLEY_Q_EXTRA_DURATION := 3.0 ## Geniş Halka
const EVO_OAKLEY_E_CD_MULT := 0.75 ## Çabuk Filiz
const EVO_OAKLEY_E_DAMAGE_RATIO := 0.60 ## Dikenli Sarmaşık (varsayılan 0,40)
const EVO_OAKLEY_E_VINE_COUNT := 5 ## Çok Filiz (varsayılan 3)
const EVO_OAKLEY_E_ROOT_DURATION := 6.0 ## Sıkı Dolanma (varsayılan 4)
const EVO_OAKLEY_E_BOSS_SLOW := 0.50 ## Sıkı Dolanma (varsayılan 0,30)
const EVO_OAKLEY_E_VULN := 0.25 ## Kök Hapishanesi: sabitliyken alınan hasar +%25 (enemy.gd "vuln")
const EVO_OAKLEY_R_EXTRA_DURATION := 4.0 ## Kadim Gövde (12 -> 16 sn)
const EVO_OAKLEY_R_ZONE_MULT := 1.25 ## Kadim Gövde
const EVO_OAKLEY_R_FRUIT_MULT := 1.4 ## Bereketli Meyve
const EVO_OAKLEY_R_FLOWER_COUNT := 6 ## Bereketli Meyve (varsayılan 3)
var _evo_assasin_evade_until_msec: int = 0
## Büyücü Kız
var _evo_buyucu_q1_ready_msec: int = 0
var _evo_buyucu_speed_until_msec: int = 0
var _buyucu_enchant_counter: int = 0
var _buyucu_enchanted: Dictionary = {} ## Efsunlu Büyü: varyasyon (0-3) -> true, bir sonraki dökümünde tüketilir
var _buyucu_cast_power: float = 1.0 ## o anki dökümün boyut/hasar çarpanı (efsunluysa EVO_BUYUCU_ENCHANT_POWER)


func has_evo(evo_id: String) -> bool:
	return skill_evolutions.has(evo_id)


## main.gd extra["evo"] (sıralı - her pakette aynı dizi olsun, değişmedikçe yeniden gönderilmesin).
func get_skill_evolution_ids() -> Array:
	var ids: Array = skill_evolutions.keys()
	ids.sort()
	return ids


## HUD boncukları: (sahip olunan, toplam) - yuva "skill"/"skill2"/"skill3".
func get_evolution_progress(slot: String) -> Vector2i:
	var total: int = SkillEvolutionsScript.slot_list(GameManager.selected_char_id, slot).size()
	return Vector2i(SkillEvolutionsScript.owned_count(GameManager.selected_char_id, slot, skill_evolutions), total)


## Evrim kartı seçildi (main.gd _on_upgrade_chosen) ya da debug menüsü verdi (quiet: yazı/efekt yok - toplu verirken).
func apply_skill_evolution(evo_id: String, quiet: bool = false) -> void:
	if evo_id == "" or skill_evolutions.has(evo_id):
		return
	var def: Dictionary = SkillEvolutionsScript.find(evo_id)
	if def.is_empty():
		return
	skill_evolutions[evo_id] = true
	## Anında geçerli olması gereken sayısal durumlar (diğerleri yeteneğin bir sonraki kullanımında okunur).
	match evo_id:
		"korsan_e1":
			if korsan_bomb_charges < get_korsan_max_bomb_charges() and _korsan_bomb_recharge_timer <= 0.0:
				_korsan_bomb_recharge_timer = _korsan_bomb_recharge_time()
		"vampir_r1":
			if is_instance_valid(_vampir_swarm) and _vampir_swarm.has_method("set_bat_count"):
				_vampir_swarm.set_bat_count(_vampir_bat_count())
		"shaman_q1":
			## Yeni 3. yük hemen dolmaya başlasın (Assasin "Üçüncü Hamle" ile aynı).
			if shaman_q_charges < get_shaman_q_max_charges() and _shaman_q_recharge_timer <= 0.0:
				_shaman_start_q_recharge()
		"assasin_e1":
			## Yeni 3. yük hemen dolmaya başlasın (Korsan "Dolu Cephanelik" ile aynı).
			if assasin_dash2_charges < get_assasin_dash2_max_charges() and _assasin_dash2_recharge_timer <= 0.0:
				_assasin_dash2_recharge_timer = _assasin_dash2_recharge_time()
	if quiet:
		return
	var final_tag: String = " (FİNAL)" if bool(def.get("final", false)) else ""
	_spawn_floating_text(Loc.t("EVRİM: %s%s") % [str(def.get("name", "")), final_tag], Color(0.86, 0.62, 1.0), true, -58.0)
	_play_and_broadcast_skill_fx(FxEvoGainScene)


## Süre/bekleme evrimleri - _skill_timing_for / _skill2_timing_for / _skill3_timing_for üçü de buradan geçer.
func _evo_timing(skill_id: int, base: Dictionary) -> Dictionary:
	if skill_evolutions.is_empty():
		return base
	var cd_mult: float = 1.0
	var dur_add: float = 0.0
	match GameManager.selected_char_id:
		14: ## Suriyeli Hadime: E 47, R 48
			if skill_id == 47 and has_evo("hadime_e4"):
				cd_mult *= EVO_HADIME_HOLE_CD_MULT
			elif skill_id == 48:
				if has_evo("hadime_r1"):
					dur_add += EVO_HADIME_R_EXTRA_DURATION
				if has_evo("hadime_r2"):
					cd_mult *= EVO_HADIME_R_CD_MULT
		13: ## Vampir Çocuk: Q 40, E 41
			if skill_id == 40 and has_evo("vampir_q2"):
				cd_mult *= EVO_VAMPIR_Q_CD_MULT
			elif skill_id == 41 and has_evo("vampir_e3"):
				cd_mult *= EVO_VAMPIR_E_CD_MULT
		10: ## Melek: Q 1, E 10, R 32
			if skill_id == 1 and has_evo("melek_q2"):
				cd_mult *= EVO_MELEK_Q_CD_MULT
			elif skill_id == 10 and has_evo("melek_e2"):
				cd_mult *= EVO_MELEK_E_CD_MULT
			elif skill_id == 32 and has_evo("melek_r1"):
				cd_mult *= EVO_MELEK_R_CD_MULT ## Bedelsiz Işık (kalkan bedeli: _evo_skill_free)
		2: ## Oakley: Q 33 (Arı Sürüsü), E 10 (Sarmaşıklar), R 39 (Hayat Ağacı)
			if skill_id == 33:
				if has_evo("oakley_q1"):
					cd_mult *= EVO_OAKLEY_Q_CD_MULT
				if has_evo("oakley_q3"):
					dur_add += EVO_OAKLEY_Q_EXTRA_DURATION
			elif skill_id == 10 and has_evo("oakley_e1"):
				cd_mult *= EVO_OAKLEY_E_CD_MULT
			elif skill_id == 39 and has_evo("oakley_r1"):
				dur_add += EVO_OAKLEY_R_EXTRA_DURATION
		1: ## Talon: Q 36 (Silah Salvosu), E 38 (Hamle Vuruşu), R 37 (2026-11-12: dash'ler E'de)
			if skill_id == 38 and has_evo("talon_e2"):
				cd_mult *= EVO_TALON_E_CD_MULT
			elif skill_id == 36 and has_evo("talon_q2"):
				dur_add += EVO_TALON_Q_EXTRA_DURATION
			elif skill_id == 37 and has_evo("talon_r2"):
				dur_add += EVO_TALON_R_EXTRA_DURATION
		8: ## Elara: Q 11 (Gerçek Hasar), E 12 (Sıvışma - süre/bekleme evrimi yok), R 31 (2026-11-12: dash'ler E'de)
			if skill_id == 11 and has_evo("elara_q4"):
				dur_add += EVO_ELARA_Q_EXTRA_DURATION
			elif skill_id == 31 and has_evo("elara_r1"):
				cd_mult *= EVO_ELARA_R_CD_MULT
		7: ## Şovalye Adam: Q 45, E 29
			if skill_id == 45 and has_evo("sovalye_q4"):
				dur_add += EVO_SOVALYE_Q_EXTRA_DURATION
			elif skill_id == 29 and has_evo("sovalye_e1"):
				cd_mult *= EVO_SOVALYE_E_CD_MULT
		3: ## Matthew: Q 43, E 50 (Elektrik Topu - 2026-10-12 rework; eski Vahşi Hız 21), R 9
			if skill_id == 43 and has_evo("matthew_q4"):
				cd_mult *= EVO_MATTHEW_Q_CD_MULT
			elif skill_id == MatthewLightning.E_SKILL_ID and has_evo("matthew_e2"):
				dur_add += MatthewLightning.EVO_BALL_EXTRA_DURATION
			elif skill_id == 9 and has_evo("matthew_r2"):
				cd_mult *= EVO_MATTHEW_R_CD_MULT
		12: ## Shaman: Q 27 (Saldırı Totemi - yük başına bekleme, bkz. _shaman_q_recharge_time)
			if skill_id == 27 and has_evo("shaman_q3"):
				cd_mult *= EVO_SHAMAN_Q_CD_MULT
		5: ## Assasin Çocuk: Q 30 (Gölge Adımı), R 16 (Gölge Hücumu) - E (5, Şahin Hamlesi) yük tabanlı, bkz. get_assasin_dash2_max_charges (2026-11-12: dash'ler E'de)
			if skill_id == 30 and has_evo("assasin_q1"):
				dur_add += EVO_ASSASIN_Q_EXTRA_DURATION
			elif skill_id == 16 and has_evo("assasin_r2"):
				cd_mult *= EVO_ASSASIN_R_CD_MULT
		4: ## Büyücü Kız: Q 3 (Büyü Değişimi), varyasyonlar 22 Arcane / 23 Don Nova / 24 Hortum / 25 Meteor (_skill2_timing_for)
			if (skill_id == 3 or (skill_id >= 22 and skill_id <= 25)) and has_evo("buyucu_q3"):
				cd_mult *= EVO_BUYUCU_ALL_CD_MULT
			if (skill_id == 22 or skill_id == 24) and has_evo("buyucu_e2"):
				cd_mult *= EVO_BUYUCU_E_CD_MULT
	if cd_mult == 1.0 and dur_add == 0.0:
		return base
	var t: Dictionary = base.duplicate()
	if cd_mult != 1.0:
		t["cooldown"] = float(t.get("cooldown", 0.0)) * cd_mult
	if dur_add != 0.0:
		t["duration"] = float(t.get("duration", 0.0)) + dur_add
	return t


## Bu yuvadaki yetenek şu an kalkan harcamaz mı: Hadime "Bedelsiz Kabus" (Karabasan formunda HER yetenek), Matthew "Bedava
## Av" (Q), Elara "Kalkan Tetiği" (R). _activate_skill/_activate_skill2/_activate_skill3 ve Hadime Q'nun saniyelik bedeli sorar.
func _evo_skill_free(slot: String) -> bool:
	if skill_evolutions.is_empty():
		return false
	match GameManager.selected_char_id:
		14:
			return _hadime_nightmare_active and has_evo("hadime_rf")
		3:
			return slot == "skill" and has_evo("matthew_q2")
		8:
			return slot == "skill3" and has_evo("elara_rf")
		10:
			return slot == "skill3" and has_evo("melek_r1")
	return false


## take_damage: evrimlerin hasar azaltmaları (kalkan/sıvışma katmanlarından ÖNCE, ham miktara).
func _evo_damage_taken_mult() -> float:
	var m: float = 1.0
	if paladin_guard_active: ## Şovalye E taban özelliği (2026-11-17): aktifken alınan hasar %30 az (eski "Sağlam Duruş" gelişimi buraya taşındı)
		m *= 1.0 - PALADIN_BARRIER_DAMAGE_REDUCTION
	var red: float = _evo_buff("dmg_red")
	if red > 0.0:
		m *= 1.0 - red
	return m


## take_damage: kalkan soğurma bonusu (genel tavanın İÇİNDE) - Talon "Sert Duruş", Melek "Kutsal Zırh" buff'ı.
func _evo_absorb_bonus() -> float:
	var b: float = _evo_buff("absorb")
	if Time.get_ticks_msec() < _evo_talon_absorb_until_msec:
		b += EVO_TALON_E_ABSORB
	return b


## take_damage: tavanı AŞAN kalkan soğurma - Şovalye "Demir İrade" (Q aktifken).
func _evo_absorb_over_cap() -> float:
	if skill_state == "active" and get_skill_character_id() == 45 and has_evo("sovalye_q2"):
		return EVO_SOVALYE_Q_ABSORB
	return 0.0


## get_effective_move_speed çarpanı: Şovalye "Yürüyen Kale" - baloncuk içinde hareket hızının %30'u.
func _evo_move_mult() -> float:
	if paladin_zone_active and has_evo("sovalye_rf"):
		return EVO_SOVALYE_R_WALK_MULT
	return 1.0


## get_effective_move_speed çarpanı: Matthew R "Plazma Yükü" açıkken %20 TOPLAM hareket hızı (madde 787 2. tur; E topunun çarpanıyla çarpılır).
func _matthew_ult_move_mult() -> float:
	return MatthewLightning.ULT_SPEED_MULT if matthew_dome_active else 1.0


## get_effective_move_speed ek yüzdesi: Melek "Kanatlı Adımlar" buff'ı, Matthew pasifi "Yıldırım Hızı" (hız birikimi, 0..%30 -
## 2026-10-12 rework; eski "Avcı Sabrı" evrimi kalktı, matthew_ef artık Elektrik Topu'nun finali).
func _evo_move_bonus() -> float:
	var b: float = _evo_buff("speed")
	b += _matthew_momentum
	if _assasin_invis_active() and has_evo("assasin_q4"):
		b += EVO_ASSASIN_Q_SPEED
	if Time.get_ticks_msec() < _evo_buyucu_speed_until_msec:
		b += EVO_BUYUCU_Q2_SPEED ## Büyücü "Büyü Rüzgarı": her yetenekten sonra 2 sn
	return b


## Shaman "Ruh Emici" (shaman_q4): Saldırı Totemi'nin ATEŞ isabetlerinde (totem_attack.gd _tick) +%5 can çalma. Totem take_damage'ı
## çağırmadan hemen önce set eder, hemen sonra sıfırlar - enemy.take_damage -> on_dealer_hit -> on_damage_dealt eşzamanlı olduğu
## için bonus yalnızca o isabete uygulanır (silah isabetleri etkilenmez). Çalınan can doğrudan bu oyuncuya (kaster) yenilenir.
var evo_hit_lifesteal: float = 0.0


func get_shaman_totem_lifesteal() -> float:
	return EVO_SHAMAN_Q_LIFESTEAL if has_evo("shaman_q4") else 0.0


func _evo_lifesteal_bonus() -> float:
	if elara_true_damage_active and has_evo("elara_q2"):
		return EVO_ELARA_LIFESTEAL
	return 0.0


## ---------- Süreli buff'lar (Melek'in dostlarına ve kendisine verdikleri) ----------
func apply_evo_buff(key: String, value: float, duration: float) -> void:
	if is_dead or value <= 0.0 or duration <= 0.0:
		return
	_evo_buffs[key] = [value, Time.get_ticks_msec() + int(duration * 1000.0)]


func _evo_buff(key: String) -> float:
	var b: Variant = _evo_buffs.get(key)
	if b == null:
		return 0.0
	if Time.get_ticks_msec() > int(b[1]):
		_evo_buffs.erase(key)
		return 0.0
	return float(b[0])


## Hedef bu oyuncuysa doğrudan, başka bir gerçek oyuncuysa (peer_id) onun istemcisine (sync_evo_buff) - evcil hayvanlara verilmez.
func _evo_give_buff(target: Variant, key: String, value: float, duration: float) -> void:
	if target == null or not is_instance_valid(target):
		return
	if target == self:
		apply_evo_buff(key, value, duration)
		return
	if not ("peer_id" in target) or not NetworkManager.is_multiplayer_active:
		return
	var peer: int = int(target.get("peer_id"))
	if peer > 0:
		NetworkManager.sync_evo_buff.rpc(peer, key, value, duration)
		NetworkManager.report_support(peer, duration) ## destek sayacı (balans kaydı, NetworkManager.report_support)


## ---------- Melek ----------
## Melek'in KENDİ payı (madde 292): Q/E'de bir dosta gerçekten can/kalkan gidiyorsa %50, kimseye gitmiyorsa (sadece kendine basıyorsa) %100.
## Dostun aldığı miktar bundan etkilenmez. Melek dışı (Oakley vb.) hep 1.0.
const MELEK_SELF_SHARE_WITH_ALLY := 0.5
func _melek_self_amount_mult(ally_receives: bool) -> float:
	if GameManager.selected_char_id != 10:
		return 1.0
	return MELEK_SELF_SHARE_WITH_ALLY if ally_receives else 1.0


## Dostun canı eksik mi (can alabilir mi)? target tipsiz: serbest kalmış / null olabilir.
func _ally_has_missing_health(target: Variant) -> bool:
	if target == null or not is_instance_valid(target) or _ally_is_down(target):
		return false
	if not ("health" in target) or not ("max_health" in target):
		return false
	return float(target.health) < float(target.max_health)


## Bağ hâlâ geçerli mi: hedef yaşıyor VE (menzilde ya da "kopmaz bağ" evrimi var). target tipsiz: serbest kalmış olabilir.
func _melek_bond_holds(target: Variant, base_range: float, unbreakable_evo: String) -> bool:
	if target == null or not is_instance_valid(target) or _ally_is_down(target):
		return false
	if has_evo(unbreakable_evo):
		return true
	return global_position.distance_to((target as Node2D).global_position) <= base_range


## "İtici Işık": Can Basma sürerken Melek'e ve bağlı dost(lar)a saldırılarıyla geri itme (her tikte tazelenir).
func _melek_refresh_q_buffs() -> void:
	if not has_evo("melek_q1") or skill_state != "active":
		return
	apply_evo_buff("knock", EVO_MELEK_KNOCK_DISTANCE, EVO_BUFF_REFRESH_TIME)
	for ally in [_oakley_q_ally_target, _melek_q_ally_target2]:
		if _melek_bond_holds(ally, OAKLEY_Q_RANGE, "melek_q3"):
			_evo_give_buff(ally, "knock", EVO_MELEK_KNOCK_DISTANCE, EVO_BUFF_REFRESH_TIME)


## "Kutsal Zırh" / "Kanatlı Adımlar": Kalkan Yenileme sürerken Melek'e (her zaman) ve bağlı dosta (bağ sürerken).
func _melek_refresh_e_buffs(ally_bonded: bool) -> void:
	var armor: bool = has_evo("melek_e1")
	var speed_buff: bool = has_evo("melek_ef")
	if not armor and not speed_buff:
		return
	var targets: Array = [self]
	if ally_bonded:
		targets.append(_oakley_e_ally_target)
	for t in targets:
		if armor:
			_evo_give_buff(t, "absorb", EVO_MELEK_E_ABSORB, EVO_BUFF_REFRESH_TIME)
			_evo_give_buff(t, "dmg_red", EVO_MELEK_E_DAMAGE_REDUCTION, EVO_BUFF_REFRESH_TIME)
		if speed_buff:
			_evo_give_buff(t, "speed", EVO_MELEK_E_SPEED, EVO_BUFF_REFRESH_TIME)


## (Kutsal Korku evrimleri 2026-10-11 R rework'üyle değişti: "Bedelsiz Işık" -> _evo_skill_free + _evo_timing, "Kutsal
## Lütuf" -> get_heal_shield_power, "Yeniden Doğuş" -> _skill_melek_fear içinde.)


## Bekleme süresindeki bir yuvayı anında hazır yapar (bir sonraki karede "ready" - _process_skill*'in 0 bekleme koruması).
func _evo_reset_cooldown(slot: String) -> void:
	match slot:
		"skill":
			if skill_state == "cooldown":
				skill_timer = 0.0
		"skill2":
			if skill2_state == "cooldown":
				skill2_timer = 0.0
		"skill3":
			if skill3_state == "cooldown":
				skill3_timer = 0.0


## ---------- Silah isabet kancası (weapon.gd _evo_on_hit / projectile.gd) ----------
## Evrimlerin "saldırıların ..." etkileri: geri itme (Melek buff'ı, Elara "Ağır Atış"), ek gerçek hasar (Elara "Delici
## Oklar"), yavaşlatma (Matthew "Ağır Pençeler"), kopya silah can çalması (Talon "Kan Aynası"). Tek hedefli etkiler aynı
## yaratığa sınırlı sıklıkla uygulanır (her biri istemcide host'a bir RPC).
func evo_weapon_hit(weapon: Node, target: Node2D, dmg: float, dir: Vector2) -> void:
	_kelebek_on_weapon_hit(weapon, target)
	if skill_evolutions.is_empty() and _evo_buffs.is_empty():
		return
	if not is_instance_valid(target) or target.get("is_dead") == true:
		return
	var push_dir: Vector2 = dir if dir.length() > 0.01 else (target.global_position - global_position)
	var knock: float = _evo_buff("knock")
	if elara_true_damage_active and has_evo("elara_q3"):
		knock = maxf(knock, EVO_ELARA_Q_KNOCK_DISTANCE)
	if knock > 0.0 and target.has_method("apply_skill_push") and _evo_hit_ready(target, "knock", EVO_KNOCK_INTERVAL):
		target.apply_skill_push(push_dir.normalized(), knock)
	if elara_true_damage_active and has_evo("elara_q1") and dmg > 0.0 and target.has_method("take_damage"):
		BalanceLogScript.tag(&"s:elara_gercek_hasar")
		target.take_damage(dmg * EVO_ELARA_TRUE_DAMAGE_RATIO, false, 1.0)
	if matthew_dome_active and has_evo("matthew_rf") and target.has_method("apply_slow") and _evo_hit_ready(target, "slow", 0.5):
		BalanceLogScript.on_cc("s:matthew_kubbe", "slow", target, EVO_MATTHEW_R_SLOW_TIME)
		target.apply_slow(EVO_MATTHEW_R_SLOW, EVO_MATTHEW_R_SLOW_TIME)
	if _talon_mirror_form_active and has_evo("talon_rf") and _talon_mirror_copies.has(weapon) \
			and health < max_health and randf() < EVO_TALON_COPY_LIFESTEAL:
		health = minf(max_health, health + 1.0)
		health_changed.emit(health, max_health)


func _evo_hit_ready(target: Node, kind: String, interval: float) -> bool:
	var key: String = "%d:%s" % [target.get_instance_id(), kind]
	var now: int = Time.get_ticks_msec()
	if now < int(_evo_hit_cd.get(key, 0)):
		return false
	if _evo_hit_cd.size() > 512:
		_evo_hit_cd.clear()
	_evo_hit_cd[key] = now + int(interval * 1000.0)
	return true


## Dünya konumlu, tek seferlik evrim efekti: yerelde oynar + diğer oyunculara AYNI sahne ("hitscan_impact"). radius > 0 ise
## sahnenin setup(radius) ile ölçeklenir (fx_evo_burst.gd), rot yön verir. throttle_key: sık tetiklenen efektlerde yayın sınırı.
func _evo_world_fx(scene: PackedScene, pos: Vector2, radius: float = 0.0, rot: float = 0.0, throttle_key: String = "", throttle: float = 0.0) -> void:
	if scene == null or not is_inside_tree() or get_tree().current_scene == null:
		return
	var fx: Node2D = scene.instantiate() as Node2D
	if fx == null:
		return
	fx.rotation = rot
	get_tree().current_scene.add_child(fx)
	fx.global_position = pos
	if radius > 0.0 and fx.has_method("setup"):
		fx.call("setup", radius, Color.WHITE)
	if not NetworkManager.is_multiplayer_active:
		return
	if throttle_key != "" and NetworkManager.should_throttle(throttle_key, throttle):
		return
	var data: Dictionary = {"scene_path": scene.resource_path, "rotation": rot}
	if radius > 0.0:
		data["radius"] = radius
	NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "hitscan_impact", pos, data)


## ---------- Talon ----------
## "Kalkan Çemberi" (E finali): salvo sürerken silahların çizdiği çemberin DÜNYA yarıçapı (0 = kapalı). enemy_projectile.gd /
## enemy_fireball.gd bu çembere giren yaratık atışlarını yok eder (yerel oyuncu + uzak kuklalar - remote_player.gd aynı adla).
func get_talon_ward_radius() -> float:
	if _talon_weapon_salvo_active and has_evo("talon_qf") and not is_dead:
		return maxf(TALON_SALVO_RADIUS * absf(global_scale.x), get_enchant_ward_radius())
	return get_enchant_ward_radius()


## Efsun mermi kalkanı (2026-09-30: Dönen Saldırı Finali anlık hava dalgası, Astral Yörünge Seviye 2 yörünge çemberi) -
## Talon'un çemberiyle AYNI kanal (enemy_projectile.gd / enemy_fireball.gd get_talon_ward_radius). Host'taki simülasyon
## uzak oyuncuyu kuklasıyla sorar: main.gd extra["ench_ward"] -> remote_player.gd.
var _enchant_ward_radius: float = 0.0
var _enchant_ward_until_msec: int = 0


func set_enchant_ward(radius: float, dur: float) -> void:
	var now: int = Time.get_ticks_msec()
	if now < _enchant_ward_until_msec:
		radius = maxf(radius, _enchant_ward_radius)
	_enchant_ward_radius = radius
	_enchant_ward_until_msec = now + int(dur * 1000.0)


func get_enchant_ward_radius() -> float:
	if is_dead or Time.get_ticks_msec() >= _enchant_ward_until_msec:
		return 0.0
	return _enchant_ward_radius


## "Keskin Çember": dönen silah ikonları (dünya konumları) değdikleri yaratığa saldırı gücünün %50'si - aynı silah aynı yaratığa
## en sık EVO_TALON_SPIN_HIT_INTERVAL'de bir. Her isabette küçük kıvılcım (yayını sınırlı).
func _process_talon_spin_hits(_delta: float) -> void:
	var icons: Array = _talon_iconed_weapons()
	if icons.is_empty():
		return
	var now: int = Time.get_ticks_msec()
	if _evo_talon_spin_hit_cd.size() > 512:
		_evo_talon_spin_hit_cd.clear()
	for w in icons:
		var wp: Vector2 = (w as Node2D).global_position
		for e in Enemy.get_enemies_near(get_tree(), wp, EVO_TALON_SPIN_HIT_RADIUS):
			if not is_instance_valid(e) or e.get("is_dead") == true or not e.has_method("take_damage"):
				continue
			var key: String = "%d:%d" % [e.get_instance_id(), w.get_instance_id()]
			if now < int(_evo_talon_spin_hit_cd.get(key, 0)):
				continue
			_evo_talon_spin_hit_cd[key] = now + int(EVO_TALON_SPIN_HIT_INTERVAL * 1000.0)
			var is_crit: bool = _roll_ability_crit()
			## Kubbe girdabında (halkadaki Talon silahları) avantaj yarı etkili.
			var spin_ratio: float = EVO_TALON_SPIN_DAMAGE_RATIO * (TalonFormationMath.DOME_SPIN_ADVANTAGE if talon_dome_spin else 1.0)
			BalanceLogScript.tag(&"s:talon_spin")
			e.take_damage(_apply_ability_crit(damage_bonus * spin_ratio, is_crit), is_crit, 0.0, true)
			_evo_world_fx(FxEvoSpinSparkScene, e.global_position, 0.0, (e.global_position - global_position).angle(), "talon_spin_spark", 0.1)


## ---------- Elara ----------
## "Atılım": baktığı/yürüdüğü yöne kısa, hızlı bir atılış (orman duvarının önünde durur). Hareket girdisi atılış boyunca
## kilitli (_evo_dash_lock, _physics_process'teki diğer atılış kilitleriyle aynı yer); yol boyunca Elara'nın hız çizgileri.
func _elara_evo_dash() -> void:
	var input_dir: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var dir: Vector2 = input_dir if input_dir.length() > 0.1 else _facing_to_vector(facing)
	dir = dir.normalized()
	var start_pos: Vector2 = global_position
	var end_pos: Vector2 = start_pos
	for i in range(1, 9):
		var p: Vector2 = start_pos + dir * EVO_ELARA_DASH_DISTANCE * (float(i) / 8.0)
		if GameManager.is_position_blocked_by_walls(p):
			break
		end_pos = p
	end_pos = IslandSafety.safe_dash_end(start_pos, end_pos)
	if end_pos.distance_to(start_pos) < 4.0:
		return
	_evo_dash_lock = true ## atılış görseli: Sıvışma'nın ardıl görüntüleri (ElaraFx) zaten hareket boyunca doğar
	var tw := create_tween()
	tw.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.set_trans(Tween.TRANS_QUART)
	tw.set_ease(Tween.EASE_OUT)
	tw.tween_method(func(f: float) -> void:
		if is_instance_valid(self):
			global_position = start_pos.lerp(end_pos, f)
	, 0.0, 1.0, EVO_ELARA_DASH_TIME)
	await tw.finished
	if is_instance_valid(self):
		_evo_dash_lock = false


## ---------- Korsan ----------
## Her bomba patlamasında (player.gd _skill_korsan_detonate_all, bombanın kendi hasarından hemen sonra): "Patlama Rüzgarı"
## hızı, "Cehennem Ateşi" ateş alanı, "Mayın Saçan" mayınları. Alanlar evo_area.gd'nin yetkili kopyası (hasar burada - istemcide
## take_damage/apply_* host'a gider), diğer oyuncularda aynı görsel kopya.
func _korsan_on_bomb_exploded(pos: Vector2, radius: float) -> void:
	if has_evo("korsan_q4"):
		apply_temp_speed_boost(EVO_KORSAN_BLAST_SPEED, EVO_KORSAN_BLAST_SPEED_TIME, false)
		_evo_korsan_speed_until_msec = Time.get_ticks_msec() + int(EVO_KORSAN_BLAST_SPEED_TIME * 1000.0)
	var my_peer: int = multiplayer.get_unique_id() if NetworkManager.is_multiplayer_active else 0
	if has_evo("korsan_qf"):
		EvoAreaScript.spawn(get_tree(), "korsan_fire", pos, {
			"radius": radius * EVO_KORSAN_FIRE_RADIUS_RATIO,
			"duration": EVO_KORSAN_FIRE_DURATION,
			"dps": damage_bonus * EVO_KORSAN_FIRE_DPS_RATIO,
			"peer": my_peer,
		}, true)
	if has_evo("korsan_ef"):
		var base_ang: float = randf() * TAU
		for i in range(EVO_KORSAN_MINE_COUNT):
			var ang: float = base_ang + TAU * float(i) / float(EVO_KORSAN_MINE_COUNT) + randf_range(-0.35, 0.35)
			var d: float = randf_range(radius * 0.35, radius * 0.7)
			var mine_pos: Vector2 = pos + Vector2(cos(ang), sin(ang) * 0.8) * d
			if GameManager.is_position_blocked_by_forest(mine_pos):
				mine_pos = pos
			EvoAreaScript.spawn(get_tree(), "korsan_mine", mine_pos, {
				"dmg": damage_bonus * EVO_KORSAN_MINE_DAMAGE_RATIO,
				"slow": EVO_KORSAN_MINE_SLOW,
				"duration": EVO_KORSAN_MINE_LIFETIME,
				"peer": my_peer,
			}, true)


## ---------- Şovalye ----------
## "İntikam Patlaması" (E finali): Koruma Bariyeri sürerken alınan tüm hasar (take_damage'de birikir) bitişte çevreye patlar.
func _sovalye_retribution_explode() -> void:
	var total: float = _sovalye_retribution_accum
	_sovalye_retribution_accum = 0.0
	if total < 1.0 or is_dead or not is_inside_tree():
		return
	for e in Enemy.get_enemies_near(get_tree(), global_position, EVO_SOVALYE_RETRIBUTION_RADIUS):
		if is_instance_valid(e) and e.get("is_dead") != true and e.has_method("take_damage"):
			BalanceLogScript.tag(&"s:sovalye_misilleme")
			e.take_damage(total, false, 0.0, true)
	_evo_world_fx(FxEvoRetributionScene, global_position, EVO_SOVALYE_RETRIBUTION_RADIUS)
	_spawn_floating_text(Loc.t("İNTİKAM %d") % int(round(total)), Color(1.0, 0.82, 0.35), true, -58.0)
	_play_skill_sfx("sovalye_taunt", 0.75)


## ---------- Matthew ----------
## (Eski E finali "Avcı Sabrı" 2026-10-12 rework'ünde kalktı - matthew_ef artık Elektrik Topu'nun finali, bkz. _matthew_ball_radius.)


## ---------- Assasin Çocuk (2026-09-30) ----------
## (2026-11-12 DASH yetenekleri E'ye taşındı, KALICI) E = Şahin Hamlesi (id 5, yük sayacı - _try_assasin_dash2, skill2 dalından), Q = Gölge Adımı (id 30,
## standart skill makinesi), R = Gölge
## Hücumu (id 16, skill3 makinesi). Süre/bekleme evrimleri _evo_timing'de, hız _evo_move_bonus'ta, sıvışma take_damage'de.
## Dünyada duran/uçan parçalar (gölge kopyası, kunailer, gölge izi) evo_area.gd türleri: yetkili kopya burada kurulur (hasar
## orada, isabetleri evo_area_hit'e geri döner), diğer oyuncular AYNI türü görsel kopya olarak kurar.
const EVO_ASSASIN_FEET_LOCAL_Y := 30.0 ## ayak hizası, karakterin yerel biriminde (kök 0.5 ölçekli - to_global ile dünyaya)


## Gölge Adımı'nın görünmezlik penceresi sürüyor mu.
func _assasin_invis_active() -> bool:
	return is_invisible and skill_state == "active" and get_skill_character_id() == 30


## GÖLGE ADIMI BEDELİ (kullanıcı isteği 2026-11-17, madde 774): "görünmezliğin süresini 16 saniyeye yükselt, görünmezken kalkanı saniyede %1
## azalsın ve yenilenemesin". Görünmezlik penceresinde (2 sn odak HARİÇ) mana kalkanı saniyede MAKSİMUMUN %1'i erir - kalkan
## yenilenmesiyle aynı dille saniyede 1 tik (SHIELD_REGEN_TICK_INTERVAL); hiçbir kaynak dolduramaz: doğal yenilenme (_process_item_shield),
## Kalkan Yenileme birikimi (_process_shield_regen_tick), dışarıdan kalkan (heal_shield). Erime Kalkan Bağı'na yansımaz (bedel, hasar değil).
## Güvenli alanda (_rdelta 0) erimez. "%1" = maksimum kalkanın %1'i (BENİM okumam).
const ASSASIN_INVIS_SHIELD_DRAIN := 0.01
var _assasin_invis_drain_timer: float = 0.0


func assasin_shield_locked() -> bool:
	return _assasin_invis_active()


func _process_assasin_invis_shield_drain(delta: float) -> void:
	if not _assasin_invis_active() or item_shield_max <= 0.0:
		_assasin_invis_drain_timer = 0.0
		return
	_assasin_invis_drain_timer += delta
	if _assasin_invis_drain_timer < SHIELD_REGEN_TICK_INTERVAL:
		return
	_assasin_invis_drain_timer -= SHIELD_REGEN_TICK_INTERVAL
	if item_shield_hp <= 0.0:
		return
	item_shield_hp = maxf(0.0, item_shield_hp - item_shield_max * ASSASIN_INVIS_SHIELD_DRAIN * SHIELD_REGEN_TICK_INTERVAL)
	item_shield_changed.emit(item_shield_hp, item_shield_max)


## _skill_assasin_invisibility_r sonunda: "Pusu" parıltısı, "Kesintisiz Uzmanlık", "Gölge Kopyası".
func _assasin_on_invisibility_started() -> void:
	if _assasin_invis_damage_bonus_add > 0.0:
		if is_instance_valid(_assasin_empower_fx):
			_stop_and_broadcast_skill_fx(_assasin_empower_fx)
		_assasin_empower_fx = _play_and_broadcast_skill_fx(FxEvoAssasinEmpowerScene)
	if has_evo("assasin_q3"):
		## "Kesintisiz Uzmanlık" (kullanıcı seçimi 2026-11-17, madde 775; eski "Gölge Nefesi" - görünmezlik açılınca kalkan yenilenme
		## beklemesini sıfırlardı - madde 774'te görünmezken kalkan yenilenmediği için işlevsiz kalmıştı): pasif görünmezlik boyunca açık
		## (assasin_passive_active), Gölge Yankısı görseli de görünmezliğin kalan süresince.
		_assasin_passive_fx_for(skill_timer)
	if has_evo("assasin_qf"):
		_assasin_place_clone()


## _end_assasin_invisibility_r: görünmezlik hangi yoldan biterse bitsin (süre, erken iptal) parıltı söner, kopya kaybolur.
func _assasin_on_invisibility_ended() -> void:
	if is_instance_valid(_assasin_empower_fx):
		_stop_and_broadcast_skill_fx(_assasin_empower_fx)
	_assasin_empower_fx = null
	_assasin_remove_clone()
	if has_evo("assasin_q3"):
		## Kesintisiz Uzmanlık: görünmezlik (erken de olsa) bitince Gölge Yankısı pasifin KALAN süresine iner (en az solma payı).
		_assasin_passive_fx_for(maxf(_assasin_passive_timer, AssasinUltFxScript.PassiveFxScript.BLINK_TIME), true)


## "Gölge Kopyası": karakterin kendi SpriteFrames'inden, baktığı yöne duran koyu mor kopya (evo_area.gd "assasin_clone" -
## uzak oyuncular aynı kaynak yoldan aynı kopyayı kurar). Güvenlik süresi: görünmezlik süresi + 1 sn (normalde bitiş kaldırır).
func _assasin_place_clone() -> void:
	_assasin_remove_clone()
	if not is_inside_tree() or not is_instance_valid(anim) or anim.sprite_frames == null or anim.sprite_frames.resource_path.is_empty():
		return
	var clip: String = "idle_" + facing
	if not anim.sprite_frames.has_animation(clip):
		clip = String(anim.animation)
	var my_peer: int = multiplayer.get_unique_id() if NetworkManager.is_multiplayer_active else 0
	_assasin_clone = EvoAreaScript.spawn(get_tree(), "assasin_clone", global_position, {
		"frames": anim.sprite_frames.resource_path,
		"anim": clip,
		"flip": anim.flip_h,
		"scale": anim.global_scale,
		"offset": anim.offset,
		"rel": anim.global_position - global_position,
		"ground": to_global(Vector2(0.0, EVO_ASSASIN_FEET_LOCAL_Y)) - global_position,
		"tint": EVO_ASSASIN_CLONE_TINT,
		"duration": _skill_duration + 1.0,
		"peer": my_peer,
	}, true)
	## Ev içi / dışı ayrı alanlar (kapı ışınlar): kopya bırakıldığı taraftan başka tarafa ışınlanılmasın (is_indoors bozulurdu).
	if is_instance_valid(_assasin_clone):
		(_assasin_clone as Node).set_meta("indoors", is_indoors)
	_toggle_mark_opened("skill") ## spam koruması: yeteneği açan basışın hemen ardından gelen basış ışınlamasın (Gölge Adımı Q'da)


## Kopyayı söndürür (duman pufuyla) - yerel + diğer oyuncular (broadcast_evo_area_end).
func _assasin_remove_clone() -> void:
	var c: Variant = _assasin_clone
	_assasin_clone = null
	if not is_instance_valid(c):
		return
	var area_id: int = int(c.get("area_id"))
	if NetworkManager.is_multiplayer_active and area_id != 0:
		NetworkManager.broadcast_evo_area_end.rpc(area_id, (c as Node2D).global_position)
	c.call("_pop")


func _assasin_clone_ready() -> bool:
	return has_evo("assasin_qf") and is_instance_valid(_assasin_clone) and not is_dead and not is_downed \
		and not is_assasin_dashing and Time.get_ticks_msec() >= _assasin_dash2_moving_until_msec \
		and bool((_assasin_clone as Node).get_meta("indoors", false)) == is_indoors


## E'ye görünmezlikteyken tekrar basıldı: kopyanın yerine ışınlan. Görünmezlik (ve diğer E evrimleri) sürmeye devam eder;
## kopya tek kullanımlık (söner). Diğer oyuncularda kukla kaymadan anında sıçrar ("teleport_snap").
func _assasin_teleport_to_clone() -> void:
	var c: Variant = _assasin_clone
	if not is_instance_valid(c):
		return
	var from: Vector2 = global_position
	var to: Vector2 = (c as Node2D).global_position
	_assasin_remove_clone()
	_evo_world_fx(FxEvoShadowPuffScene, from)
	global_position = to
	reset_physics_interpolation()
	_knockback_velocity = Vector2.ZERO
	_play_networked_sound(EVO_ASSASIN_TELEPORT_SOUND, 1.35, -6.0)
	if NetworkManager.is_multiplayer_active:
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "teleport_snap", to, {})


## "Rüzgar Gibi": hamleden sonraki pencerede yetenek kaynaklı %100 sıvışma (take_damage effective_dodge'a eklenir).
func _assasin_evade_dodge() -> float:
	return 1.0 if Time.get_ticks_msec() < _evo_assasin_evade_until_msec else 0.0


## "Av Zinciri": bu yaratık kısa süre içinde ölürse host bana "assasin_dash_kill" olayını gönderir (enemy.gd "evo_kill" bayrağı -
## bayrak isteği hasar isteğinden ÖNCE aynı güvenilir kanaldan gider, bkz. Korsan "Ganimet").
func _assasin_mark_dash_kill(e: Node) -> void:
	if has_evo("assasin_e2") and e.has_method("apply_element"):
		e.apply_element("evo_kill", {"dur": EVO_ASSASIN_E_KILL_FLAG_TIME, "event": "assasin_dash_kill"})


func _assasin_dash2_on_kill() -> void:
	if not has_evo("assasin_e2") or assasin_dash2_charges >= get_assasin_dash2_max_charges():
		return
	## 0'a değil küçük bir pozitife: yük bir sonraki karede _process_assasin_dash2_charges'ta dolar (araya giren bir hamle
	## _try_assasin_dash2'nin "sayaç 0 ise yeniden kur" dalına düşüp bu indirimi silmesin).
	_assasin_dash2_recharge_timer = maxf(0.001, _assasin_dash2_recharge_timer - EVO_ASSASIN_E_KILL_REFUND)


## "Kunai Yağmuru": hamle bittiği noktadan 6 kunai (60° arayla, biri hamle yönünde).
func _assasin_throw_kunai(dir: Vector2) -> void:
	var my_peer: int = multiplayer.get_unique_id() if NetworkManager.is_multiplayer_active else 0
	EvoAreaScript.spawn(get_tree(), "assasin_kunai", global_position, {
		"count": EVO_ASSASIN_KUNAI_COUNT,
		"angle": dir.angle(),
		"speed": EVO_ASSASIN_KUNAI_SPEED,
		"range": EVO_ASSASIN_KUNAI_RANGE,
		"dmg": damage_bonus * EVO_ASSASIN_KUNAI_DAMAGE_RATIO,
		"hit_radius": EVO_ASSASIN_KUNAI_HIT_RADIUS,
		"peer": my_peer,
	}, true, self)
	_play_networked_sound(EVO_ASSASIN_KUNAI_SOUND, 1.45, -5.0)


## "Gölge İzi": Gölge Hücumu'nun bir sıçrayışının (from -> to, karakter kökü hizası) yolunda 1 sn kalan şerit. Görsel ayak
## hizasında çizilir ("ground"), temas testi kök hizasındaki çizgiye göre (yaratık konumlarıyla aynı hiza).
func _assasin_spawn_shadow_trail(from: Vector2, to: Vector2) -> void:
	if not has_evo("assasin_rf") or not is_inside_tree() or from.distance_to(to) < 4.0:
		return
	var my_peer: int = multiplayer.get_unique_id() if NetworkManager.is_multiplayer_active else 0
	EvoAreaScript.spawn(get_tree(), "assasin_trail", from, {
		"to": to,
		"ground": to_global(Vector2(0.0, EVO_ASSASIN_FEET_LOCAL_Y)) - global_position,
		"duration": EVO_ASSASIN_TRAIL_DURATION,
		"dmg": damage_bonus * EVO_ASSASIN_TRAIL_DAMAGE_RATIO,
		"width": EVO_ASSASIN_TRAIL_WIDTH,
		"hit_interval": EVO_ASSASIN_TRAIL_HIT_INTERVAL,
		"peer": my_peer,
	}, true, self)


## evo_area.gd yetkili kopyalarının (kunai / gölge izi) isabeti buraya döner: yetenek kritik zarı ("bütün yetenekler kritik
## vurabilir"), kunaide "Av Zinciri" bayrağı, küçük mor isabet kıvılcımı (yayını sınırlı - diğer oyuncular da görür).
func evo_area_hit(e: Node, dmg: float, kind: String, dir: Vector2) -> void:
	if not is_instance_valid(e) or e.get("is_dead") == true or not e.has_method("take_damage"):
		return
	if kind == "assasin_kunai":
		_assasin_mark_dash_kill(e)
	var is_crit: bool = _roll_ability_crit()
	BalanceLogScript.tag(StringName("s:evo_" + kind))
	e.take_damage(_apply_ability_crit(dmg, is_crit), is_crit, 0.0, true)
	if e is Node2D:
		var rot: float = dir.angle() if dir.length() > 0.01 else randf() * TAU
		_evo_world_fx(FxEvoKunaiHitScene, (e as Node2D).global_position, 0.0, rot, "assasin_evo_hit", 0.06)


## ============================================================== GERİ KATILIM (2026-10-04)
## Kullanıcı isteği: "oyundan düşen oyuncu kaldığı haliyle geri katılabilsin; herkesin leveli aynı olmalı, seçemediği seviye
## kartlarının statları rastgele verilsin". Düşen oyuncunun istemcisi bu anlık görüntüyü periyodik olarak host'a gönderir
## (main.gd -> NetworkManager.report_rejoin_snapshot); geri girince host aynısını geri yollar ve restore_from_rejoin_snapshot uygular.
func get_rejoin_snapshot() -> Dictionary:
	return {
		"gm": GameManager.capture_run_state(), "level": level, "upgrades": upgrade_log.duplicate(true),
		"evos": skill_evolutions.keys(), "hp": health, "max_hp": max_health, "shield": item_shield_hp,
		"pos": global_position, "indoors": is_indoors, "char": GameManager.selected_char_id,
		## Hasar sıralaması (grup paneli + oyun sonu tablosu): yeni Player sıfırdan başlıyordu -> host devrinde / geri katılımda sıralama silinirdi.
		"dmg_dealt": match_damage_dealt, "dmg_taken": match_damage_taken,
	}


## Yeni kurulmuş Player'a (silahlar _ready'de GameManager.owned_weapons'tan kuruldu) kaydedilmiş durumu uygular ve TAKIM seviyesine
## eşitler: seviye kazanımları (can/saldırı gücü/eşya yuvası) tüm seviyeler için, kaydedilmiş kartlar aynı yoldan, düşükken
## kaçırılan seviyelerin kartları RASTGELE (evrim seviyelerinde rastgele evrim). Anlık görüntü boşsa (hiç gönderilememişse) de
## seviye eşitlenir. Döner: kaçırılan seviye sayısı.
func restore_from_rejoin_snapshot(snap: Dictionary, team_level: int) -> int:
	var snap_level: int = int(snap.get("level", 1))
	match_damage_dealt = maxf(match_damage_dealt, float(snap.get("dmg_dealt", 0.0)))
	match_damage_taken = maxf(match_damage_taken, float(snap.get("dmg_taken", 0.0)))
	## 1) Seviye kazanımları (on_team_leveled_up) - takım seviyesine kadar HER seviye için
	for lvl in range(2, team_level + 1):
		on_team_leveled_up(lvl)
	level = maxi(level, team_level)
	## 2) Kaydedilmiş kartlar (günlük temizlenip aynı yoldan yeniden yazılır) + evrimler
	var log_copy: Array = (snap.get("upgrades", []) as Array).duplicate(true)
	upgrade_log.clear()
	upgrade_counts.clear()
	for entry in log_copy:
		apply_upgrade(str((entry as Array)[0]), int((entry as Array)[1]))
	for evo_id in (snap.get("evos", []) as Array):
		apply_skill_evolution(str(evo_id), true)
	## 3) Eşyaların statları (kayıtlar GameManager.restore_run_state'te yazıldı) + kalkan
	_rebuild_item_counts()
	for e in GameManager.owned_items:
		_apply_item_stats(str((e as Dictionary).get("key", "")), 1.0)
	_item_after_inventory_change()
	refresh_shield_stats()
	## 4) Düşükken kaçırılan seviyeler: rastgele kart / evrim
	var missed: int = 0
	var cards_pool: Array = ((load("res://scripts/level_up_screen.gd") as GDScript).get_script_constant_map().get("UPGRADES", []) as Array)
	for lvl in range(snap_level + 1, team_level + 1):
		missed += 1
		GameManager.gold += GameManager.LEVEL_UP_GOLD_REWARD ## o seviyelerin altın ödülü de kaçmıştı
		var picked_evo: bool = false
		if SkillEvolutionsScript.has_evolutions(GameManager.selected_char_id) and SkillEvolutionsScript.is_evolution_level(lvl):
			var offer: Array = SkillEvolutionsScript.available(GameManager.selected_char_id, skill_evolutions, lvl)
			if not offer.is_empty():
				apply_skill_evolution(str((offer[randi() % offer.size()] as Dictionary)["id"]), true)
				picked_evo = true
		if not picked_evo and not cards_pool.is_empty():
			var card: Dictionary = cards_pool[randi() % cards_pool.size()]
			apply_upgrade(str(card["id"]), TierSystem.roll(luck))
	_apply_weapon_bonuses()
	## 5) Can / kalkan: kaydedilen oran (en az %35) - kaçırılan seviyelerin can kazanımları dahil dolu bar hissi
	var frac: float = clampf(float(snap.get("hp", max_health)) / maxf(1.0, float(snap.get("max_hp", max_health))), 0.35, 1.0)
	health = max_health * frac
	health_changed.emit(health, max_health)
	if item_shield_max > 0.0:
		item_shield_hp = minf(item_shield_max, maxf(float(snap.get("shield", item_shield_max)), item_shield_max * 0.35))
		item_shield_changed.emit(item_shield_hp, item_shield_max)
	return missed


## Geri katılım / host devri (madde 872): çıkarken yerde ya da ölü olan oyuncu öyle döner (durumu host bildirir). Kalp HARCANMAZ
## (yerdeyse zaten harcanmıştı). Arkadaşlar hâlâ yükleniyor olabilir: yerde dönenin kurtarıcısız kalıcı ölüm sayacı ek süre geç başlar.
const REJOIN_DOWNED_EXTRA_GRACE := 30.0


func restore_life_state(state: String) -> void:
	if state == "downed":
		_go_down()
		_no_rescuer_time = -REJOIN_DOWNED_EXTRA_GRACE
	elif state == "dead":
		if overhead_bar:
			overhead_bar.visible = false
		_finalize_death() ## died -> Main izleyici ekranını açar ve host'a bildirir
	else:
		return
	health_changed.emit(health, max_health)


## ---------- Büyücü Kız (2026-10-04) ----------
## Q = Büyü Değişimi (_skill_buyucu_switch_variation), E/R = varyasyonlar (_buyucu_try_activate_variation[_r] ->
## _buyucu_cast_variation). Süre/bekleme evrimleri _evo_timing'de, hız _evo_move_bonus'ta, hava (Yükseliş) take_damage +
## is_invisible_now'da. Dünyada duran krater evo_area.gd "buyucu_crater"; buton parıltısı hud.gd -> skill_icon.gd set_enchant_glow.

func _buyucu_arcane_bounce_count() -> int:
	return EVO_BUYUCU_ARCANE_BOUNCES if has_evo("buyucu_ef") else BUYUCU_ARCANE_BOUNCE_COUNT


func _buyucu_tornado_count() -> int:
	return EVO_BUYUCU_TORNADO_COUNT if has_evo("buyucu_ef") else BUYUCU_TORNADO_COUNT


func _buyucu_arcane_ratio() -> float:
	return BUYUCU_ARCANE_BOUNCE_RATIO * (EVO_BUYUCU_E_RATIO_MULT if has_evo("buyucu_e3") else 1.0)


func _buyucu_tornado_ratio() -> float:
	return BUYUCU_TORNADO_HIT_RATIO * (EVO_BUYUCU_E_RATIO_MULT if has_evo("buyucu_e3") else 1.0)


## Varyasyonun kalkan bedeli çarpanı: "Meteor Sağanağı" Don Nova'yı bedelsiz yapar, "Tutumlu Büyü" x0,75.
func _buyucu_shield_cost_mult(variation: int) -> float:
	if variation == 1 and has_evo("buyucu_r2"):
		return 0.0
	return EVO_BUYUCU_COST_MULT if has_evo("buyucu_q4") else 1.0


## E ve R'nin ortak dökümü (bedel/bekleme çağıranda ödendi): Efsunlu Büyü'yü tüketir (bu dökümün _buyucu_cast_power'ı), yeteneği
## çalıştırır, sonra pasifi ve sayaçları işletir. Hedefsiz Arcane Lanet efsunu harcamaz (geri verilir).
func _buyucu_cast_variation(variation: int, slot: String) -> void:
	var enchanted: bool = _buyucu_enchanted.has(variation)
	_buyucu_cast_power = EVO_BUYUCU_ENCHANT_POWER if enchanted else 1.0
	var cast_ok: bool = true
	match variation:
		0: cast_ok = _skill_buyucu_arcane_curse()
		1: _skill_buyucu_frost_nova()
		2: _skill_buyucu_tornado()
		3: _skill_buyucu_meteor()
	_buyucu_cast_power = 1.0
	if enchanted and cast_ok:
		_buyucu_enchanted.erase(variation)
		_spawn_floating_text("EFSUNLU!", Color(1.0, 0.82, 0.45), false, -58.0)
		_play_and_broadcast_skill_fx(FxEvoBuyucuEnchantScene)
	_buyucu_on_skill_used(slot, variation)


## PASİF "Büyü Dalgası" + Q evrimlerinin "her yetenek" etkileri - E ve R kullanımında (slot "skill2"/"skill3"). Q (set değişimi) bunu
## ÇAĞIRMAZ (2026-10-04: "Q yeteneğiyle etkinleşmesini istemiyorum").
func _buyucu_on_skill_used(slot: String, _variation: int) -> void:
	## Pasif "Büyü Dalgası" HİSSEDİLSİN (2026-10-04): karakterin ayağından mor bir dalga yayılır (kaster + diğer oyuncular aynı sahneyi
	## görür); silahlar bekleme sıfırlayıp hemen ateş eder (weapon.gd arcane_surge) ama ikonlarında animasyon oynamaz.
	_play_and_broadcast_skill_fx(FxBuyucuSurgeWaveScene)
	for w in owned_weapon_nodes:
		if is_instance_valid(w) and w.has_method("arcane_surge"):
			w.arcane_surge(BUYUCU_PASSIVE_SHOT_MULT)
	if has_evo("buyucu_q2"):
		_evo_buyucu_speed_until_msec = Time.get_ticks_msec() + int(EVO_BUYUCU_Q2_TIME * 1000.0)
	if slot != "skill" and has_evo("buyucu_qf"):
		_buyucu_enchant_counter += 1
		if _buyucu_enchant_counter >= EVO_BUYUCU_ENCHANT_EVERY:
			_buyucu_enchant_counter = 0
			_buyucu_grant_enchant()


## "Efsunlu Büyü" (Q finali): henüz efsunlu olmayan, yuvası açık varyasyonlardan rastgele biri efsunlanır - o varyasyonu taşıyan
## buton parıldar (hud.gd is_buyucu_slot_enchanted); diğer settedeyse Q butonu sönük parıldar (set değiştir ipucu).
func _buyucu_grant_enchant() -> void:
	var pool: Array = []
	for v in range(BUYUCU_VARIATION_COUNT):
		if _buyucu_enchanted.has(v):
			continue
		if not is_skill_slot_unlocked("skill2" if BUYUCU_SET_E_VARIATIONS.has(v) else "skill3"):
			continue
		pool.append(v)
	if pool.is_empty():
		return
	var pick: int = pool[randi() % pool.size()]
	_buyucu_enchanted[pick] = true
	_spawn_floating_text(Loc.t("EFSUN: %s") % BUYUCU_VARIATION_NAMES[pick], Color(1.0, 0.82, 0.45), false, -58.0)


func is_buyucu_variation_enchanted(variation: int) -> bool:
	return _buyucu_enchanted.has(variation)


## HUD: o anki setin E ("skill2") / R ("skill3") butonu efsunlu mu; "skill" = efsunlu bir varyasyon DİĞER sette (Q ipucu).
func is_buyucu_slot_enchanted(slot: String) -> bool:
	if GameManager.selected_char_id != 4 or _buyucu_enchanted.is_empty():
		return false
	var e_now: int = BUYUCU_SET_E_VARIATIONS[buyucu_variation_set]
	var r_now: int = BUYUCU_SET_R_VARIATIONS[buyucu_variation_set]
	match slot:
		"skill2":
			return _buyucu_enchanted.has(e_now)
		"skill3":
			return _buyucu_enchanted.has(r_now)
		"skill":
			for v in _buyucu_enchanted:
				if int(v) != e_now and int(v) != r_now:
					return true
	return false


## "Arcane Patlama" (E1): Arcane Lanet'in isabet noktasında mühür patlaması - çevredeki yaratıklara (vurulan hariç) dmg, alan
## hasarı (can çalma alan oranıyla). Görsel: "Yıldız Tozu" (fx_arcane_blast.gd, madde 563) - sayfa DRAWN_RADIUS için çizildi, ölçek = r / o.
func _buyucu_arcane_explode(pos: Vector2, dmg: float, is_crit: bool, exclude: Node, power: float = 1.0) -> void:
	var r: float = EVO_BUYUCU_ARCANE_BLAST_RADIUS * power
	for e in Enemy.get_enemies_near(get_tree(), pos, r):
		if e == exclude or not is_instance_valid(e) or e.get("is_dead") == true or not e.has_method("take_damage"):
			continue
		if pos.distance_to((e as Node2D).global_position) > r:
			continue
		BalanceLogScript.tag(&"s:buyucu_arcane_patlama")
		e.take_damage(dmg, is_crit, 0.0, true)
	_spawn_world_explosion_fx(pos, r / FxArcaneBlast.DRAWN_RADIUS)


## fx_buyucu_tornado.gd temas anı (hasardan ÖNCE - bu temas da artıştan yararlansın): "Arcane Patlama" +%20 alınan hasar
## (enemy.gd "vuln", çok oyunculuda host'a gider), "Savuran Büyü" 1 sn sersemletme (bosslar bağışık).
func buyucu_tornado_touch(e: Node) -> void:
	if not is_instance_valid(e):
		return
	if has_evo("buyucu_e1") and e.has_method("apply_element"):
		e.apply_element("vuln", {"pct": EVO_BUYUCU_TORNADO_VULN, "dur": EVO_BUYUCU_TORNADO_VULN_TIME})
	if has_evo("buyucu_e4") and e.has_method("apply_stun"):
		BalanceLogScript.on_cc("s:buyucu_kasirga", "stun", e, EVO_BUYUCU_TORNADO_STUN)
		e.apply_stun(EVO_BUYUCU_TORNADO_STUN)


## "Yükseliş" (R1): Meteor kanalı boyunca havada - yaratıklar hedef almaz (is_invisible_now: GDScript hedeflemesi + C++ köprüsü)
## ve hiçbir hasar işlemez (take_damage). Uzak kukla main.gd extra["byc_fly"] ile aynı görünümü kurar, host'ta da hedef dışı.
func is_buyucu_airborne() -> bool:
	return _buyucu_meteor_channel_active and has_evo("buyucu_r1") and not is_dead and not is_downed


## ---------- Her kare ----------
func _process_evo(delta: float) -> void:
	## Elara "Kaybolan Gölge" görünmezliğinin sonu.
	if _evo_elara_invis_timer > 0.0:
		_evo_elara_invis_timer -= delta
		if _evo_elara_invis_timer <= 0.0:
			_evo_elara_invis_timer = 0.0
			is_invisible = false
			modulate.a = 1.0
	if skill_evolutions.is_empty() and _evo_buffs.is_empty():
		return
	## Hız veren evrim buff'larının hız çizgileri (Melek "Kanatlı Adımlar", Matthew "Avcı Sabrı", Korsan "Patlama Rüzgarı") -
	## Elara/Matthew'in mevcut hız çizgisi sahnesi ("speed_line" yayını, diğer oyuncular da görür).
	var line_color: Color = Color(0, 0, 0, 0)
	if _evo_buff("speed") > 0.0:
		line_color = EVO_MELEK_SPEED_LINE_COLOR
	elif Time.get_ticks_msec() < _evo_korsan_speed_until_msec:
		line_color = Color(1.0, 0.6, 0.25, 0.7)
	elif _assasin_invis_active() and has_evo("assasin_q4"):
		line_color = EVO_ASSASIN_SPEED_LINE_COLOR ## Sessiz Adımlar: koyu mor
	elif Time.get_ticks_msec() < _evo_buyucu_speed_until_msec:
		line_color = EVO_BUYUCU_SPEED_LINE_COLOR ## Büyücü "Büyü Rüzgarı": arcane moru
	if line_color.a > 0.0 and velocity.length() > 20.0:
		_evo_speed_line_timer -= delta
		if _evo_speed_line_timer <= 0.0:
			_evo_speed_line_timer = 0.09
			_spawn_speed_line(velocity, line_color)



## ============================================================== SHAMAN: ELEMENTAL GOLEM (R, id 49, 2026-09-30)
## Kullanıcı isteği ve sayılar: bkz. scripts/shaman_golem_math.gd (tek kaynak). Form standart skill3 makinesiyle çalışır
## (_activate_skill3 -> _skill_shaman_golem, 20 sn sonra _end_skill3_effects -> _end_shaman_golem). Formdayken:
##  - otomatik darbe: yakında (AUTO_RADIUS) yaratık varsa saldırı aralığında bir golem_slam klibi; yumruk yere değdiği anda
##    (SLAM_IMPACT_FRAME) yarıçaptaki her yaratığa %120 AP (yaratık başına ayrı kritik zarı);
##  - Q = Sarsıcı Darbe (1 sn sersemletme + %250 AP), E = Golem Sıçrayışı (ileri atlar, inişte yaratıkları birbirine çeker +
##    %150 AP) - ikisi de standart skill/skill2 makinelerini bypass eder (kendi sayaçları; totemlerin bekleme süreleri akmaya
##    devam eder) ve kalkan bedeli ödemez (formun bedeli R'de ödendi);
##  - silahlar Vampir yarasa formunun mekanizmasıyla gövdeye çekilir ve ateş etmez (bkz. _vampir_weapons_absorbed).
## Ağ: golem_* klip ADLARI (transform kanalı - remote_player.gd formu, silah çekilmesini, sıçrayışta içinden geçilmeyi bundan
## çıkarır), zemin efektleri "hitscan_impact" (sahne yolu), sesler _play_networked_sound. Hasar/sersemletme/çekme enemy.gd'nin
## mevcut istemci -> host yönlendirmelerinden geçer (take_damage, apply_stun, apply_skill_push).

var _shaman_golem_active: bool = false
var _shaman_golem_jumping: bool = false
var _golem_auto_timer: float = 0.0
var _golem_q_cd: float = 0.0
var _golem_e_cd: float = 0.0
## Başlamış bir darbenin yumruğu yere değene kadar bekleyen vuruşu: "auto" | "quake" | "".
var _golem_pending_kind: String = ""
var _golem_pending_timer: float = 0.0
var _golem_slam_alt: bool = false
var _golem_jump_tween: Tween = null
## Efekt sahneleri tembel yüklenir: yeni PNG'ler henüz import edilmemişse player.gd'nin derlenmesi bozulmasın.
var _golem_fx_cache: Dictionary = {}


func _is_shaman() -> bool:
	return GameManager.selected_char_id == ShamanGolemMath.CHAR_ID


func _skill_shaman_golem() -> void:
	_shaman_golem_active = true
	_golem_evo_apply(true)
	_golem_pending_kind = ""
	_golem_auto_timer = 0.35 ## dönüşüm parlaması bitmeden ilk darbe inmesin
	_vampir_capture_weapon_offsets()
	_vampir_set_weapons_processing(false)
	_shaman_golem_world_fx("transform", _golem_ground_pos())
	_play_skill_sfx("shaman_golem_form")
	if is_instance_valid(anim) and anim.sprite_frames and anim.sprite_frames.has_animation(ShamanGolemMath.IDLE + facing):
		anim.speed_scale = 1.0
		anim.play(ShamanGolemMath.IDLE + facing)


func _end_shaman_golem() -> void:
	if not _shaman_golem_active:
		return
	_shaman_golem_active = false
	_golem_evo_apply(false)
	_golem_pending_kind = ""
	_shaman_golem_stop_jump()
	ShamanGolemMath.apply_overhead_lift(self, false)
	if is_instance_valid(anim):
		anim.speed_scale = 1.0
		if ShamanGolemMath.is_golem_anim(String(anim.animation)) and not is_dead:
			anim.play("idle_" + facing)
	if not is_dead:
		_shaman_golem_world_fx("transform", _golem_ground_pos())
		_play_skill_sfx("shaman_golem_form", 1.15)
	## Silahlar: _vampir_weapons_absorbed artık false -> _process_vampir_weapon_pull onları geri çıkarıp yeniden açar.


## Yere düşerken / ölürken: R "aktif"se standart erken bitişten (bekleme süresi başlar), değilse doğrudan.
func _shaman_golem_on_go_down() -> void:
	if not _shaman_golem_active:
		return
	if skill3_state == "active" and get_skill3_id() == ShamanGolemMath.R_SKILL_ID:
		_cancel_active_skill3_early()
	else:
		_end_shaman_golem()


func _process_shaman_golem(delta: float) -> void:
	if not _is_shaman():
		return
	if _shaman_golem_active and (is_dead or is_downed):
		_shaman_golem_on_go_down()
	_process_vampir_weapon_pull(delta)
	ShamanGolemMath.apply_overhead_lift(self, _shaman_golem_active, ShamanGolemMath.EVO_BIG_SCALE_MULT if has_evo("shaman_rf") else 1.0)
	var golem_cd_delta: float = _rdelta(delta) ## golem Q/E beklemesi güvenli alanda donar (madde 325)
	_golem_q_cd = maxf(0.0, _golem_q_cd - golem_cd_delta)
	_golem_e_cd = maxf(0.0, _golem_e_cd - golem_cd_delta)
	if not _shaman_golem_active or is_dead or is_downed:
		return
	if _golem_pending_kind != "":
		_golem_pending_timer -= delta
		if _golem_pending_timer <= 0.0:
			var kind: String = _golem_pending_kind
			_golem_pending_kind = ""
			if kind == "quake":
				_shaman_golem_quake_hit()
			else:
				_shaman_golem_auto_hit()
	_golem_auto_timer = maxf(0.0, _golem_auto_timer - delta)
	if _golem_auto_timer > 0.0 or _golem_pending_kind != "" or _shaman_golem_jumping or is_in_merchant_zone:
		return
	## Yakında yaratık yoksa sayaç 0'da bekler - yaklaşan ilk yaratığa hemen iner.
	if not _golem_enemy_near(ShamanGolemMath.AUTO_RADIUS * _golem_area_mult()):
		return
	var interval: float = _golem_auto_interval()
	_golem_auto_timer = interval
	## Saldırı hızı yükseldikçe darbe klibi de hızlanır ki bir sonraki darbeden önce bitsin.
	_shaman_golem_start_slam("auto", clampf(ShamanGolemMath.slam_total_time() / (interval * 0.95), 1.0, 3.0))


## Aralık = taban x oyuncunun saldırı aralığı çarpanı (kart/eşya/ruhani saldırı hızı, Elara pasifi - silahlarla aynı kaynak).
func _golem_auto_interval() -> float:
	return maxf(ShamanGolemMath.AUTO_MIN_INTERVAL, ShamanGolemMath.AUTO_BASE_INTERVAL * get_attack_interval_mult())


## ---- Shaman R evrimleri (kart metinleri skill_evolutions.gd DEFS[12]; sayılar shaman_golem_math.gd EVO_*) ----
var _golem_big_orig_scale: Vector2 = Vector2.ZERO
var _golem_big_ap_added: float = 0.0


## "Dev Golem" (shaman_rf): form boyunca darbe/sarsıntı/iniş alanları +%30.
func _golem_area_mult() -> float:
	return ShamanGolemMath.EVO_BIG_AREA_MULT if _shaman_golem_active and has_evo("shaman_rf") else 1.0


## Form boyutu: golem kareleri (Golem 3 paketi, madde 722) yaratık piksel yoğunluğunda çizili -> form boyunca sprite
## ShamanGolemMath.form_sprite_scale kadar büyür (char_base_anim_scale TABAN olduğundan ateş sarsıntısı vb. sonrası da korunur;
## bitişte kaydedilen taban geri yüklenir). "Dev Golem" (shaman_rf) bunun üstüne +%30 boyut ve +%15 saldırı gücü (eklenen
## miktar tutulur, bitişte aynısı geri alınır - arada level atlanırsa kazanılan güç kaybolmasın; Elara "Güçlü Tetik" deseni).
## Uzak kukla boyutu remote_player.gd _apply_shaman_golem_scale ile aynı çarpanı klip adından + has_evo'dan türetir.
func _golem_evo_apply(on: bool) -> void:
	if on:
		var big: bool = has_evo("shaman_rf")
		if _golem_big_orig_scale == Vector2.ZERO:
			_golem_big_orig_scale = char_base_anim_scale
		char_base_anim_scale = _golem_big_orig_scale * ShamanGolemMath.form_sprite_scale(big)
		if is_instance_valid(anim):
			anim.scale = char_base_anim_scale * _pet_size_mult
		if not big:
			return
		_golem_big_ap_added = damage_bonus * ShamanGolemMath.EVO_BIG_AP_BONUS
		damage_bonus += _golem_big_ap_added
		_apply_weapon_bonuses()
	else:
		if _golem_big_orig_scale != Vector2.ZERO:
			char_base_anim_scale = _golem_big_orig_scale
			_golem_big_orig_scale = Vector2.ZERO
			if is_instance_valid(anim):
				anim.scale = char_base_anim_scale * _pet_size_mult
		if _golem_big_ap_added != 0.0:
			damage_bonus -= _golem_big_ap_added
			_golem_big_ap_added = 0.0
			_apply_weapon_bonuses()


## "Taşın Dirilişi" (shaman_r2): formdayken biten her öldürme başına eksik canın %1'i yenilenir (öldürme bildirimi on_enemy_killed/_remote).
func _shaman_golem_on_kill() -> void:
	if not _shaman_golem_active or is_dead or is_downed or not has_evo("shaman_r2"):
		return
	var missing: float = max_health - health
	if missing > 0.0:
		heal(missing * ShamanGolemMath.EVO_HEAL_MISSING_PER_KILL)


func _golem_cd(base: float) -> float:
	return base * (1.0 - get_cooldown_reduction())


func _golem_enemy_near(radius: float) -> bool:
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e) and e is Node2D and e.get("is_dead") != true \
				and global_position.distance_to((e as Node2D).global_position) <= radius:
			return true
	return false


## Ayak hizası (efektlerin yer noktası): karakter kökünün yerel biriminde FEET_LOCAL_Y aşağısı (kök 0.5 ölçekli - to_global).
func _golem_ground_pos() -> Vector2:
	return to_global(Vector2(0.0, ShamanGolemMath.FEET_LOCAL_Y))


func _shaman_golem_start_slam(kind: String, speed: float) -> void:
	_golem_pending_kind = kind
	_golem_pending_timer = ShamanGolemMath.slam_impact_time() / speed
	_golem_slam_alt = not _golem_slam_alt
	var clip: String = (ShamanGolemMath.SLAM_ALT if _golem_slam_alt else ShamanGolemMath.SLAM) + facing
	if is_instance_valid(anim) and anim.sprite_frames and anim.sprite_frames.has_animation(clip):
		anim.play(clip)
		anim.speed_scale = speed


func _shaman_golem_auto_hit() -> void:
	_golem_area_damage(global_position, ShamanGolemMath.AUTO_RADIUS * _golem_area_mult(), ShamanGolemMath.AUTO_DAMAGE_RATIO, 0.0)
	_shaman_golem_world_fx("slam", _golem_ground_pos())
	_play_skill_sfx("shaman_golem_oto")


func _shaman_golem_quake_hit() -> void:
	_golem_area_damage(global_position, ShamanGolemMath.Q_RADIUS * _golem_area_mult(), ShamanGolemMath.Q_DAMAGE_RATIO, ShamanGolemMath.Q_STUN_TIME)
	_shaman_golem_world_fx("quake", _golem_ground_pos())
	_play_skill_sfx("shaman_golem_q")


## Yarıçaptaki her yaratığa saldırı gücü x oran (yaratık başına ayrı kritik zarı - "bu saldırılar kritik vurabilir"), isteğe
## bağlı sersemletme (bosslar enemy.gd'de bağışık) ve merkeze çekme (pull_keep >= 0: merkezin bu kadar yakınına kadar).
## Hedef SEÇMEDİĞİ için görünürlük (can_target) şartı yok - alan hasarı kuralı (bkz. vision_fog.gd).
func _golem_area_damage(center: Vector2, radius: float, ratio: float, stun: float, pull_keep: float = -1.0) -> int:
	var base: float = damage_bonus * ratio
	var hits: int = 0
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or not (e is Node2D) or e.get("is_dead") == true:
			continue
		var epos: Vector2 = (e as Node2D).global_position
		var d: float = center.distance_to(epos)
		if d > radius:
			continue
		if pull_keep >= 0.0 and d > pull_keep and e.has_method("apply_skill_push"):
			e.apply_skill_push(center - epos, d - pull_keep, true) ## Shaman R golem formu = ulti
		if stun > 0.0 and e.has_method("apply_stun"):
			BalanceLogScript.on_cc("s:shaman_golem_alan", "stun", e, stun)
			e.apply_stun(stun)
		if e.has_method("take_damage"):
			var is_crit: bool = _roll_ability_crit()
			BalanceLogScript.tag(&"s:shaman_golem_alan")
			e.take_damage(_apply_ability_crit(base, is_crit), is_crit, 0.0, true)
		hits += 1
	return hits


## Q (form hâli) - Sarsıcı Darbe: golem_slam klibi, yumruk yere değince büyük alan + sersemletme. Kalkan bedeli YOK
## (kullanıcı isteği 2026-09-30: formdayken yetenekler kalkan tüketmez) - _activate_skill'e bilerek gidilmez.
func _shaman_golem_try_q() -> void:
	if _shaman_golem_jumping or _golem_pending_kind == "quake" or _golem_q_cd > 0.0:
		return
	_golem_q_cd = _golem_cd(ShamanGolemMath.Q_COOLDOWN)
	_notify_enchants_skill_used() ## efsun "yetenek kullanınca" tetikleri (standart makinede _play_cast_animation çağırırdı)
	_shaman_golem_start_slam("quake", 1.0) ## yarım kalmış otomatik darbenin yerini alır


## E (form hâli) - Golem Sıçrayışı: yürüme yönüne (duruyorsa baktığı yöne, 8 yöne yuvarlanmış) E_DISTANCE atlar; orman
## duvarında / öncesinde kısalır. Havadayken hareket kilitli ve yaratıkların içinden geçer (is_ghost_now). İnişte çekme + hasar.
func _shaman_golem_try_e() -> void:
	if _shaman_golem_jumping or _golem_e_cd > 0.0 or _golem_pending_kind == "quake":
		return
	_golem_e_cd = _golem_cd(ShamanGolemMath.E_COOLDOWN)
	_notify_enchants_skill_used()
	_golem_pending_kind = "" ## havalanırken yarım kalan otomatik darbe iptal
	var input_dir: Vector2 = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var raw_dir: Vector2 = input_dir if input_dir.length() > 0.1 else _facing_to_vector(facing)
	var snapped_angle: float = round(raw_dir.angle() / (PI / 4.0)) * (PI / 4.0)
	var dir: Vector2 = Vector2(cos(snapped_angle), sin(snapped_angle))
	var start: Vector2 = global_position
	var end: Vector2 = _golem_safe_jump_end(start, dir)
	_shaman_golem_jumping = true
	var clip: String = ShamanGolemMath.JUMP + facing
	if is_instance_valid(anim) and anim.sprite_frames and anim.sprite_frames.has_animation(clip):
		anim.speed_scale = 1.0
		anim.play(clip)
	## (Havalanma sesi yok - madde 533: kullanıcının "yere vurduğunda çıkan ses"i _shaman_golem_land'de, iniş anında çalar.)
	var takeoff: float = ShamanGolemMath.jump_time_to_frame(ShamanGolemMath.JUMP_TAKEOFF_FRAME)
	var land: float = ShamanGolemMath.jump_time_to_frame(ShamanGolemMath.JUMP_LAND_FRAME)
	var total: float = ShamanGolemMath.jump_total_time()
	var tw: Tween = create_tween()
	tw.set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.tween_interval(takeoff)
	tw.tween_method(_golem_jump_step.bind(start, end), 0.0, 1.0, land - takeoff) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(_shaman_golem_land)
	tw.tween_interval(maxf(0.01, total - land))
	tw.tween_callback(_shaman_golem_jump_done)
	_golem_jump_tween = tw


func _golem_jump_step(f: float, start: Vector2, end: Vector2) -> void:
	if _shaman_golem_jumping and is_instance_valid(self):
		global_position = start.lerp(end, f)


func _golem_safe_jump_end(start: Vector2, dir: Vector2) -> Vector2:
	var steps: int = 12
	var last: Vector2 = start
	for i in range(1, steps + 1):
		var p: Vector2 = start + dir * ShamanGolemMath.E_DISTANCE * float(i) / float(steps)
		if GameManager.is_position_blocked_by_walls(p):
			break
		last = p
	return last


func _shaman_golem_land() -> void:
	if not _shaman_golem_active or is_dead:
		return
	_golem_area_damage(global_position, ShamanGolemMath.E_RADIUS * _golem_area_mult(), ShamanGolemMath.E_DAMAGE_RATIO, 0.0, ShamanGolemMath.E_PULL_KEEP)
	_shaman_golem_world_fx("land", _golem_ground_pos())
	_play_skill_sfx("shaman_golem_e") ## yere vuruş sesi (sesin vuruşu dosyanın ilk ~20 ms'sinde)


func _shaman_golem_jump_done() -> void:
	_shaman_golem_jumping = false
	_golem_jump_tween = null


func _shaman_golem_stop_jump() -> void:
	if _golem_jump_tween != null and _golem_jump_tween.is_valid():
		_golem_jump_tween.kill()
	_golem_jump_tween = null
	_shaman_golem_jumping = false


## _update_animation'ın golem dalı: darbe/sıçrayış klibi bitene kadar ezilmez, yoksa golem yürüme/bekleme. true = işlendi.
func _update_shaman_golem_animation(is_moving: bool) -> bool:
	if not (is_instance_valid(anim) and anim.sprite_frames):
		return false
	var cur: String = String(anim.animation)
	if ShamanGolemMath.is_golem_action_anim(cur) and anim.is_playing():
		return true
	var clip: String = (ShamanGolemMath.WALK if is_moving else ShamanGolemMath.IDLE) + facing
	if not anim.sprite_frames.has_animation(clip):
		return false
	if cur != clip:
		anim.play(clip)
	anim.speed_scale = clampf(get_effective_move_speed() / _anim_base_speed, WALK_ANIM_SPEED_SCALE_MIN, WALK_ANIM_SPEED_SCALE_MAX) \
		if is_moving else 1.0
	return true


## Dünya konumlu tek seferlik efekt ("slam" | "quake" | "land" | "transform") + diğer oyunculara aynı sahne yolu.
func _shaman_golem_world_fx(kind: String, pos: Vector2) -> void:
	var path: String = "res://scenes/fx_shaman_golem_%s.tscn" % kind
	var scene: PackedScene = _golem_fx_cache.get(path) as PackedScene
	if scene == null:
		if not ResourceLoader.exists(path):
			return
		scene = load(path) as PackedScene
		if scene == null:
			return
		_golem_fx_cache[path] = scene
	if not is_inside_tree() or get_tree().current_scene == null:
		return
	var fx: Node2D = scene.instantiate() as Node2D
	if fx == null:
		return
	## "Dev Golem" (shaman_rf): efektler de alan kadar büyür; diğer oyunculara "fx_scale" ile aynı ölçek gider (network_manager hitscan_impact).
	var fx_scale: float = _golem_area_mult()
	if not is_equal_approx(fx_scale, 1.0):
		fx.scale = Vector2.ONE * fx_scale
	get_tree().current_scene.add_child(fx)
	fx.global_position = pos
	if NetworkManager.is_multiplayer_active:
		var payload: Dictionary = {"scene_path": path}
		if not is_equal_approx(fx_scale, 1.0):
			payload["fx_scale"] = fx_scale
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "hitscan_impact", pos, payload)


## HUD (hud.gd): golem formunda Q/E ikonları form hâllerini gösterir - ad/açıklama/ikon characters.gd DEFS[12]
## "golem_skill*" alanlarından, bekleme süresi bu dosyadaki sayaçlardan. Form dışında (ve başka karakterlerde) boş.
func get_hud_skill_override(slot: String) -> Dictionary:
	if not _shaman_golem_active or not _is_shaman() or (slot != "skill" and slot != "skill2"):
		return {}
	var def: Dictionary = Characters.get_def(GameManager.selected_char_id)
	var key: String = "golem_" + slot
	if not def.has(key + "_name"):
		return {}
	var base_cd: float = ShamanGolemMath.Q_COOLDOWN if slot == "skill" else ShamanGolemMath.E_COOLDOWN
	var total: float = _golem_cd(base_cd)
	var remaining: float = _golem_q_cd if slot == "skill" else _golem_e_cd
	return {
		"name": str(def[key + "_name"]),
		"desc": str(def.get(key + "_desc", "")),
		"short_desc": Characters.short_desc(def, key), ## madde 756
		"icon": str(def.get(key + "_icon", "")),
		"cooldown": base_cd,
		"remaining": remaining,
		"progress": 1.0 if total <= 0.0 else clampf(1.0 - remaining / total, 0.0, 1.0),
	}


## =====================================================================================
## EŞYA SİSTEMİ - satın alma + pasifler (kullanıcı tasarımı 2026-10-02, bkz. scripts/items.gd dosya başı)
## =====================================================================================
## Yeni statlar (_apply_item_stats genel set/get ile doldurur):
var heal_shield_power: float = 0.0 ## İyileştirme ve Kalkan Gücü - oyuncunun sağladığı TÜM can/kalkanı büyütür
var item_shield_regen_flat: float = 0.0 ## Kalkan Yenilenmesi - saniyede kalkan (Savaş Kalkanı yarısını alır)
var item_health_regen: float = 0.0 ## Can Yenilenmesi - 5 saniyede can (bkz. _process_regen)
var item_crit_damage_bonus: float = 0.0 ## Son Felaket Pençesi - kritik çarpanına eklenir (sınırı aşabilir)

const ITEM_VITAMIN_WINDOW := 6.0 ## Yenilenme Özütü: hasar sonrası can yenilenmesi penceresi
const ITEM_PASSIVE_COOLDOWN := 120.0 ## Ölüm Eşiği / Güneşin İradesi / Zaman Kıran
const ITEM_KIRILMAZ_SHIELD := 2.0
const ITEM_OLUM_ESIGI_HP := 0.30
const ITEM_OLUM_ESIGI_SHIELD := 0.20
const ITEM_GUNES_HP := 0.20
const ITEM_GUNES_SHIELD_AP := 2.5
const ITEM_GUNES_HEAL := 0.25
const ITEM_GUNES_HEAL_TIME := 6.0
const ITEM_ZAMAN_HP := 10.0
const ITEM_ZAMAN_INVULN := 1.0
const ITEM_ZAMAN_FREEZE := 5.0
const ITEM_ANKA_HP := 0.40
const ITEM_AEGIS_SHIELD := 0.40
const ITEM_AEGIS_PER_SEC := 0.01
const ITEM_RUH_EMICI_KILLS := 10
const ITEM_KIZIL_CHANCE := 0.10
const ITEM_KIZIL_MISSING := 0.01
const ITEM_KADEH_KILLS := 40
const ITEM_KADEH_RADIUS := 650.0
## 2026-10-18 (kullanıcı): eşya efsanevi oldu ve ilk önce orb başına %1 -> %0,5 yapıldı; sonra "ilk orbun verdiği hız yenilenmesin, %1 kalabilir" dendi:
## orb başına %1'e DÖNÜLDÜ ama her toplamanın bonusu artık KENDİ 4 sn'sinde söner, yeni orb eskisinin süresini baştan BAŞLATMAZ (bkz. _item_on_xp_orb, _item_flow_tick).
const ITEM_FLOW_PER_ORB := 0.01
const ITEM_FLOW_TIME := 4.0
const ITEM_ZAMANBUKEN_CDR := 0.03
const ITEM_LIGHT_GUARD_TIME := 6.0
const ITEM_LIGHT_GUARD_AS := 0.15
const ITEM_LIGHT_GUARD_AP := 5.0
const ITEM_LIGHT_GUARD_SEND_GAP := 1.0

var _owned_item_counts: Dictionary = {} ## anahtar -> adet (has_item hızlı yolu)
var _item_olum_cd: float = 0.0
var _item_gunes_cd: float = 0.0
var _item_zaman_cd: float = 0.0
var _item_anka_revive_cd: float = 0.0 ## Anka Mührü (bkz. _item_after_health_damage)
const ITEM_ANKA_REVIVE_COOLDOWN := 180.0
const ITEM_SIFA_FENERI_HEAL_POWER := 0.25 ## Şifa Feneri pasifi: +%25 İyileştirme ve Mana Kalkanı Gücü
## Yeni efsanevi/epik eşya pasifleri (2026-10-10, kullanıcının "Yeni eşyalar.txt"i; tanımlar items.gd):
var item_ap_percent: float = 0.0 ## Savaşçı Bileyi %5, Kıyamet Bıçağı %25: saldırı gücünü yüzdece artırır (bkz. _refresh_item_ap_percent)
var item_extra_lifesteal: float = 0.0 ## Kanlı Biçer "%1 Can Emme" (can çalma şansına eklenir)
var item_melee_mult_bonus: float = 0.0 ## Gladyatör Eldivenleri / Barbar Kralın Miğferi: yakın dövüş silahı hasarına %% (weapon.gd, madde 486)
var item_ranged_mult_bonus: float = 0.0 ## Avcı Okluğu / Gök Kartalın Kanatları: menzilli silah hasarına %%
var _ap_pct_applied: float = 0.0
var _bastion_last_max_hp: float = -1.0
const ITEM_BASTION_HP_TO_SHIELD := 0.30 ## Ahenk Bastiyonu: azami canın %30'u kadar ek azami kalkan


## Saldırı gücü yüzdesi: damage_bonus'u okuyan HER yer (silahlar, yetenekler, köpek...) etkin değeri görsün diye yüzde payı damage_bonus'un İÇİNE
## yazılır ve her karede yeniden hesaplanır (taban = damage_bonus - önceki pay; kart/eşya/Savaş Şevki tabanı değiştirse de doğru kalır).
func _refresh_item_ap_percent() -> void:
	var base: float = damage_bonus - _ap_pct_applied
	var want: float = base * (item_ap_percent + pet_ap_percent + spirit_ap_percent) ## evcil Minik Cadı payı da aynı havuzda (madde 509)
	if absf(want - _ap_pct_applied) > 0.01:
		damage_bonus = base + want
		_ap_pct_applied = want
		_apply_weapon_bonuses()
	## Ahenk Bastiyonu: azami can değişince ek kalkan da güncellensin
	if has_item("ahenk_bastiyonu") and not is_equal_approx(max_health, _bastion_last_max_hp):
		_bastion_last_max_hp = max_health
		refresh_shield_stats()


## Etkin sıvışma sınırı (Rüzgâr Yürüyen Çizmeleri ile yükselir).
func dodge_cap() -> float:
	return DODGE_CHANCE_CAP_BOOTS if has_item("ruzgar_yuruyen_cizmeleri") else DODGE_CHANCE_CAP
var _item_invuln_timer: float = 0.0
var _item_gunes_heal_left: float = 0.0
var _item_gunes_heal_rate: float = 0.0
var _item_ruh_kills: int = 0
var _item_kadeh_count: int = 0
var _item_flow_orbs: Array = [] ## Ruhların Maskesi: [[orb adedi, kalan sn], ...] - her toplamanın kendi süresi var (aynı karedeki orblar tek satırda birleşir)
var _item_son_sans_ap: float = 0.0

## ---- Yeni eşyalar (madde 486, Yeni_Esyalar.zip) ----
const ITEM_KEMIK_CHARGES := 6 ## Kemik Kolye: yetenek sonrası ilk 6 saldırı
const ITEM_KEMIK_AP_RATIO := 0.05
const ITEM_KEMIK_FLAT := 10.0
const ITEM_KEMIK_COOLDOWN := 10.0
const ITEM_VAMPIR_HEAL_CHANCE := 0.10 ## Vampir Dişleri
const ITEM_VAMPIR_HEAL := 5.0
const ITEM_KAPAN_HEAL_CHANCE := 0.20 ## Kan Kapanı
const ITEM_KAPAN_HEAL_RATIO := 0.05
const ITEM_URKEK_HP := 0.25 ## Ürkek Yürek
const ITEM_URKEK_SPEED := 50.0 ## düz hareket hızı (px/sn)
const ITEM_URKEK_TIME := 6.0
const ITEM_URKEK_COOLDOWN := 60.0
const ITEM_KAN_DAMLASI_HP := 0.5 ## Kan Damlası Kolyesi
const ITEM_KAN_DAMLASI_LIFESTEAL := 0.002
const ITEM_KACKIN_SPEED := 0.05 ## Kaçkının Çizmeleri (boss yaşarken)
const ITEM_KACKIN_DODGE := 0.03
const ITEM_HAYDUT_KESE_KILLS := 10 ## Haydut Kesesi: 10 öldürmede 5 altın
const ITEM_HAYDUT_KESE_GOLD := 5
const ITEM_HAYDUT_TAC_GOLD := 1 ## Haydut Kralının Tacı: her öldürmede 1 altın
var _item_kemik_charges: int = 0
var _item_kemik_cd: float = 0.0
var _item_urkek_timer: float = 0.0
var _item_urkek_cd: float = 0.0
var _item_kese_kills: int = 0
var _item_kackin_speed_applied: float = 0.0
var _item_kackin_dodge_applied: float = 0.0
var _item_kackin_check: float = 0.0
var _item_prev_skill_ready: Array = [true, true, true]


## Kemik Kolye: bir yetenek kullanılınca (hazır -> hazır değil geçişi) sonraki 6 saldırıya yük yazılır (10 sn bekleme).
func _item_watch_skill_use(rd: float) -> void:
	var now_ready: Array = [skill_state == "ready", skill2_state == "ready", str(get("skill3_state")) == "ready"]
	if has_item("kemik_kolye") and _item_kemik_cd <= 0.0:
		for i in 3:
			if bool(_item_prev_skill_ready[i]) and not bool(now_ready[i]):
				_item_kemik_charges = ITEM_KEMIK_CHARGES
				_item_kemik_cd = ITEM_KEMIK_COOLDOWN
				_item_fx("bone_fangs") ## belde dönen 6 diş (madde 742); sayıyı _item_kemik_charges'tan okur
				break
	_item_prev_skill_ready = now_ready
	if _item_kemik_cd > 0.0:
		_item_kemik_cd = maxf(0.0, _item_kemik_cd - rd)


## weapon.gd _item_hit_bonus: bu saldırı için Kemik Kolye fazladan hasarı (yük harcanır); yoksa 0.
func item_kemik_take_bonus() -> float:
	if _item_kemik_charges <= 0 or not has_item("kemik_kolye"):
		return 0.0
	_item_kemik_charges -= 1
	## uzak kuklalardaki diş halkası (fx_item_bone_fangs.gd set_charges) - harcama başına bir, en çok 6 / 10 sn
	if NetworkManager.is_multiplayer_active:
		NetworkManager.send_player_vfx(multiplayer.get_unique_id(), "kemik_charges", global_position, {"n": _item_kemik_charges})
	return ITEM_KEMIK_FLAT + maxf(0.0, damage_bonus) * ITEM_KEMIK_AP_RATIO


## weapon.gd: kritik vuruş anında (final_damage = kritik dahil hasar). Vampir Dişleri / Kan Kapanı can yeniler.
func item_on_crit(crit_damage: float) -> void:
	if is_dead or is_safe_zone_frozen():
		return
	if has_item("vampir_disleri") and randf() < ITEM_VAMPIR_HEAL_CHANCE:
		heal(ITEM_VAMPIR_HEAL, true, &"s:vampir_disleri")
	if has_item("kan_kapani") and randf() < ITEM_KAPAN_HEAL_CHANCE:
		heal(maxf(0.0, crit_damage) * ITEM_KAPAN_HEAL_RATIO, true, &"s:kan_kapani")


## Ürkek Yürek: canın %25 altı -> 6 sn'de doğrusal sönen +50 hareket hızı (oran olarak eklenir), 60 sn bekleme.
func _item_urkek_bonus() -> float:
	if _item_urkek_timer <= 0.0 or speed <= 0.0:
		return 0.0
	return (ITEM_URKEK_SPEED / speed) * (_item_urkek_timer / ITEM_URKEK_TIME)


func _item_urkek_check() -> void:
	if has_item("urkek_yurek") and _item_urkek_cd <= 0.0 and health < max_health * ITEM_URKEK_HP:
		_item_urkek_cd = ITEM_URKEK_COOLDOWN
		_item_urkek_timer = ITEM_URKEK_TIME
		_item_fx("fear_heart") ## çarpan kalp + hız sürdükçe rüzgâr çizgileri (madde 742)


func _item_kan_damlasi_lifesteal() -> float:
	if has_item("kan_damlasi_kolyesi") and health < max_health * ITEM_KAN_DAMLASI_HP:
		return ITEM_KAN_DAMLASI_LIFESTEAL
	return 0.0


## Kaçkının Çizmeleri: yaşayan boss varken +%5 hız +%3 sıvışma (0,5 sn'de bir yoklanır; eşya satılırsa bonus geri alınır).
func _item_kackin_sync(delta: float) -> void:
	_item_kackin_check -= delta
	if _item_kackin_check > 0.0:
		return
	_item_kackin_check = 0.5
	var want: bool = false
	if has_item("kackinin_cizmeleri"):
		for b in get_tree().get_nodes_in_group("boss"):
			if is_instance_valid(b) and b.get("is_dead") != true:
				want = true
				break
	var spd: float = ITEM_KACKIN_SPEED if want else 0.0
	var dod: float = ITEM_KACKIN_DODGE if want else 0.0
	var changed: bool = false
	if not is_equal_approx(spd, _item_kackin_speed_applied):
		item_speed_percent += spd - _item_kackin_speed_applied
		_item_kackin_speed_applied = spd
		changed = true
	if not is_equal_approx(dod, _item_kackin_dodge_applied):
		dodge_chance = clampf(dodge_chance + dod - _item_kackin_dodge_applied, 0.0, 1.0)
		_item_kackin_dodge_applied = dod
		changed = true
	if changed:
		stats_changed.emit()


func _item_gold(amount: int) -> void:
	GameManager.gold += amount
	BalanceLogScript.on_util("s:haydut_esya", "gold", float(amount)) ## Shift ipucu "BU OYUNDA" ile aynı kanal (korsan pasifiyle aynı desen)

var _item_aegis_fx_cd: float = 0.0
var _item_anka_fx_cd: float = 0.0
var _item_blood_fx_cd: float = 0.0
var _light_guard_timer: float = 0.0
var _light_guard_sent: Dictionary = {} ## peer -> son gönderim (msec)
var _item_signals_ready: bool = false


func has_item(key: String) -> bool:
	return int(_owned_item_counts.get(key, 0)) > 0


func _rebuild_item_counts() -> void:
	_owned_item_counts.clear()
	for e in GameManager.owned_items:
		var k: String = str((e as Dictionary).get("key", ""))
		_owned_item_counts[k] = int(_owned_item_counts.get(k, 0)) + 1


## Tarifli satın alma: plan (Items.plan_purchase) tüketilecek sahip olunan parçaları verir; onların statları geri alınıp
## kayıtları silinir, yeni eşyanın statları eklenir ve envantere yazılır. paid = ödenen altın (sadece kayıt amaçlı -
## satış iadesi eşyanın tam fiyatından hesaplanır, bkz. Items.sell_refund). Altını ÇAĞIRAN düşer.
func acquire_item(key: String, plan: Dictionary = {}, paid: int = 0) -> bool:
	if not Items.DEFS.has(key):
		return false
	if plan.is_empty():
		plan = {"cost": paid, "consume": [], "full": Items.cost(key)}
	if Items.purchase_block_reason(key, GameManager.owned_items, get_max_item_slots(), plan) != "":
		return false
	var consume: Array = (plan.get("consume", []) as Array).duplicate()
	consume.sort()
	consume.reverse()
	for idx in consume:
		var i: int = int(idx)
		if i >= 0 and i < GameManager.owned_items.size():
			remove_owned_item(i)
			GameManager.owned_items.remove_at(i)
	_apply_item_stats(key, 1.0)
	GameManager.owned_items.append({"key": key, "spent": paid})
	_rebuild_item_counts()
	_item_after_inventory_change()
	return true


## Eski çağrılar için (sandık/debug): tüketimsiz ekleme. Sahiplik kaydını da yazar.
func buy_item(key: String, _power_mult: float = 1.0) -> bool:
	return acquire_item(key, {}, 0)


## Envanterden satar (stat geri alınır, kayıt silinir); döner: iade edilen altın (0 = başarısız).
func sell_owned_item(index: int) -> int:
	if index < 0 or index >= GameManager.owned_items.size():
		return 0
	var key: String = str((GameManager.owned_items[index] as Dictionary).get("key", ""))
	remove_owned_item(index)
	GameManager.owned_items.remove_at(index)
	_rebuild_item_counts()
	_item_after_inventory_change()
	var refund: int = Items.sell_refund(key)
	GameManager.gold += refund
	return refund


func _item_after_inventory_change() -> void:
	## Son Şans: şans değişmiş olabilir; diğer pasif bayrakları has_item'den okunur.
	_sync_son_sans_ap()


func _ensure_item_signals() -> void:
	if _item_signals_ready:
		return
	_item_signals_ready = true
	if not GameManager.enemy_died.is_connected(_item_on_enemy_died_near):
		GameManager.enemy_died.connect(_item_on_enemy_died_near)
	_rebuild_item_counts()


## SON KALKAN (kullanıcı isteği 2026-12-02): can %10'un altına düşünce mana kalkanı kendiliğinden AÇILIR ve 3 sn boyunca +%25 kalkan soğurma gelir.
## Tek vuruşta %10 eşiğini aşıp ölümcül olan darbe: eşiğe kadarki pay normal oranla, eşiğin ALTINA düşen pay bonuslu oranla hesaplanır
## (bkz. _last_stand_protection) - böylece bonus devreye girmeden tek yenmez. Bekleme yok; yeniden kurulması için can %10'a çıkmalı.
const LAST_STAND_HP_FRAC := 0.10
const LAST_STAND_ABSORB := 0.25
const LAST_STAND_TIME := 3.0
var _last_stand_timer: float = 0.0
var _last_stand_armed: bool = true


## take_damage: kalkan soğurma oranını (kalkan havuzu hasarın bu kadarını yutar) son kalkan payına göre ayarlar. `base_prot` bonussuz,
## `boosted_prot` bonuslu (+%25, tavanlara tabi) oran. Darbe eşiği aşıyorsa iki oranın pay ağırlıklı karışımı döner (soğurma hasarla doğrusal).
func _last_stand_protection(amount: float, base_prot: float, boosted_prot: float) -> float:
	if max_health <= 0.0 or amount <= 0.0:
		return base_prot
	if _last_stand_timer > 0.0:
		_last_stand_open_shield()
		return boosted_prot
	if not _last_stand_armed:
		return base_prot
	var budget: float = health - max_health * LAST_STAND_HP_FRAC ## eşiğe kadar harcanabilecek can
	if budget <= 0.0:
		_last_stand_start()
		return boosted_prot if mana_shield_on else base_prot
	## Ön hesap: bu darbe bonussuz oranla cana ne kadar işlerdi (take_damage'in sonundaki formülle aynı).
	var shield_up: bool = mana_shield_on and item_shield_hp > 0.0 and base_prot > 0.0
	var absorbed0: float = 0.0
	if shield_up:
		absorbed0 = minf(item_shield_hp / maxf(_special_dmg_shield_mult, 0.01), amount * base_prot)
	var d0: float = maxf(amount - absorbed0, 1.0) * damage_taken_mult * _talon_passive_damage_taken_mult()
	if d0 <= budget:
		return base_prot ## eşiğin altına inmiyor
	var pre_share: float = budget / d0 ## darbenin eşiğe kadarki payı
	_last_stand_start()
	if not mana_shield_on:
		return base_prot ## kalkan açılamadı (kalkanı yok / ilk kalkan açılmaz): bonus işlemez
	var pre_prot: float = base_prot if shield_up else 0.0 ## kalkan kapalıydıysa eşik öncesi pay soğurulmaz
	return pre_share * pre_prot + (1.0 - pre_share) * boosted_prot


func _last_stand_start() -> void:
	_last_stand_armed = false
	_last_stand_timer = LAST_STAND_TIME
	_last_stand_open_shield()
	_spawn_floating_text("SON KALKAN", Color(0.4, 0.7, 1.0))


func _last_stand_open_shield() -> void:
	if not mana_shield_on:
		set_mana_shield(true)


## Her kare: can başka yoldan (hasar dışı) eşiğin altına inmişse de tetikle; sayaç akar; can %10'a çıkınca yeniden kurulur.
func _process_last_stand(delta: float) -> void:
	if is_dead or is_downed:
		_last_stand_timer = 0.0
		return
	if _last_stand_timer > 0.0:
		_last_stand_timer = maxf(0.0, _last_stand_timer - delta)
		_last_stand_open_shield() ## süre boyunca kapatılsa bile açık kalır
	if max_health <= 0.0:
		return
	var frac: float = health / max_health
	if frac >= LAST_STAND_HP_FRAC:
		_last_stand_armed = true
	elif _last_stand_armed and health > 0.0:
		_last_stand_start()


## Her kare (bkz. _process_item_passives).
func _process_new_item_passives(delta: float) -> void:
	_process_last_stand(delta)
	_ensure_item_signals()
	## Eşya BEKLEME sayaçları + eşya iyileştirmeleri güvenli alanda donar (madde 325); süreli koruma/efekt sayaçları akar.
	var rd: float = _rdelta(delta)
	for cd_name in ["_item_olum_cd", "_item_gunes_cd", "_item_zaman_cd", "_item_anka_revive_cd"]:
		var cdv: float = float(get(cd_name))
		if cdv > 0.0:
			set(cd_name, maxf(0.0, cdv - rd))
	for cd_name in ["_item_urkek_cd"]:
		if float(get(cd_name)) > 0.0:
			set(cd_name, maxf(0.0, float(get(cd_name)) - rd))
	if _item_urkek_timer > 0.0:
		_item_urkek_timer = maxf(0.0, _item_urkek_timer - delta)
	_item_watch_skill_use(rd)
	_item_kackin_sync(delta)
	for cd_name in ["_item_invuln_timer", "_item_aegis_fx_cd", "_item_anka_fx_cd", "_item_blood_fx_cd"]:
		var v: float = float(get(cd_name))
		if v > 0.0:
			set(cd_name, maxf(0.0, v - delta))
	## Güneşin İradesi: 6 saniyede %25 can (yenilenen can).
	if _item_gunes_heal_left > 0.0 and not is_dead:
		var step: float = minf(_item_gunes_heal_left, _item_gunes_heal_rate * rd)
		_item_gunes_heal_left -= step
		if health < max_health:
			health = minf(max_health, health + step)
			health_changed.emit(health, max_health)
	## Ruhların Maskesi: her toplamanın bonusu kendi 4 sn'sinde doğrusal söner (bkz. get_effective_move_speed _item_flow_bonus).
	if not _item_flow_orbs.is_empty():
		_item_flow_tick(delta)
	## Işığın Muhafızı (alıcı taraf) buff süresi.
	if _light_guard_timer > 0.0:
		_light_guard_timer -= delta
		if _light_guard_timer <= 0.0:
			_end_light_guard_buff()
	_sync_son_sans_ap()
	_sync_attack_speed_overflow_ap() ## saldırı hızı %600'ü aşan kısım -> canlı saldırı gücü (geçici buff bitince geri alınır)
	## Aegis'in Sonsuz Muhafızı: kalkan %40'ın altındayken (yenilenme beklemesinde de) saniyede maksimumun %1'i.
	if has_item("aegisin_muhafizi") and not is_dead and item_shield_max > 0.0 and item_shield_hp < item_shield_max * ITEM_AEGIS_SHIELD:
		_shield_regen_tick_pending += item_shield_max * ITEM_AEGIS_PER_SEC * heal_power_mult() * rd
		if _item_aegis_fx_cd <= 0.0 and rd > 0.0:
			_item_aegis_fx_cd = 1.2
			_item_fx("aegis")
	## Anka Kuşunun Kalbi: düşük canda yenilenme x2 (bkz. _process_regen) - görünür kor nabzı.
	if has_item("anka_kusunun_kalbi") and not is_dead and health < max_health * ITEM_ANKA_HP and _item_anka_fx_cd <= 0.0:
		_item_anka_fx_cd = 1.6
		_item_fx("phoenix")


## Ruhların Maskesi hız bonusu (azalarak): get_effective_move_speed'e eklenir. Her toplamanın payı kendi kalan süresiyle orantılı söner.
func _item_flow_bonus() -> float:
	if _item_flow_orbs.is_empty():
		return 0.0
	var total: float = 0.0
	for e in _item_flow_orbs:
		total += float(e[0]) * (float(e[1]) / ITEM_FLOW_TIME)
	return total * ITEM_FLOW_PER_ORB


## Her toplamanın kalan süresini azaltır, süresi dolanı atar (yeni orb eskisinin süresini YENİLEMEZ).
func _item_flow_tick(delta: float) -> void:
	var keep: Array = []
	for e in _item_flow_orbs:
		var left: float = float(e[1]) - delta
		if left > 0.0:
			e[1] = left
			keep.append(e)
	_item_flow_orbs = keep


func _item_on_xp_orb() -> void:
	if not has_item("ruhlarin_akisi"):
		return
	## Birikir; her orbun payı KENDİ süresinde söner, yeni orb eskileri baştan başlatmaz (kullanıcı 2026-10-18). Aynı karede gelenler (birleşen küre
	## toplaması: 32'ye kadar çağrı) tek satırda birleşir - satırın kalan süresi hâlâ tam ise aynı kare demektir.
	if not _item_flow_orbs.is_empty():
		var last: Array = _item_flow_orbs[_item_flow_orbs.size() - 1]
		if float(last[1]) >= ITEM_FLOW_TIME - 0.0001:
			last[0] = float(last[0]) + 1.0
			return
	_item_flow_orbs.append([1.0, ITEM_FLOW_TIME])


## Son Şans: her 1 şans başına 1 saldırı gücü (şans değiştikçe fark uygulanır).
func _sync_son_sans_ap() -> void:
	var want: float = floorf(maxf(0.0, luck)) if has_item("son_sans") else 0.0
	if not is_equal_approx(want, _item_son_sans_ap):
		damage_bonus += want - _item_son_sans_ap
		_item_son_sans_ap = want
		_apply_weapon_bonuses()


## take_damage: kalkan/sıvışma sonrası her isabet (Kırılmaz İrade).
func _item_on_hit_taken() -> void:
	if has_item("kirilmaz_irade") and item_shield_max > 0.0:
		heal_shield(ITEM_KIRILMAZ_SHIELD * float(_owned_item_counts.get("kirilmaz_irade", 1)))


## take_damage: cana hasar işlendikten SONRA, ölüm kontrolünden ÖNCE.
func _item_after_health_damage() -> void:
	if has_item("yenilenme_ozutu"):
		item_vitamin_regen_timer = ITEM_VITAMIN_WINDOW
	_item_urkek_check()
	## Zaman Kıran: 10 canın altı -> bu isabetten sağ çıkar (en az 1 can), 1 sn ölümsüz, görüş alanındaki yaratıklar donar.
	if has_item("zaman_kiran") and _item_zaman_cd <= 0.0 and health < ITEM_ZAMAN_HP:
		_item_zaman_cd = ITEM_PASSIVE_COOLDOWN
		health = maxf(health, 1.0)
		health_changed.emit(health, max_health)
		_item_invuln_timer = ITEM_ZAMAN_INVULN
		_item_freeze_vision_enemies()
		_item_fx("time_freeze") ## Tutulma (madde 742): "ZAMAN DURDU!" yazısı kalktı - can çubuğunun üstündeki tutulmanın üstüne biniyordu
	## Anka Mührü (efsanevi, 2026-10-10): ölümcül darbede anında %100 can ve kalkanla dirilirsin, 1 sn dokunulmaz (3 dk bekleme).
	if health <= 0.0 and has_item("anka_muhru") and _item_anka_revive_cd <= 0.0:
		_item_anka_revive_cd = ITEM_ANKA_REVIVE_COOLDOWN
		health = max_health
		health_changed.emit(health, max_health)
		if item_shield_max > 0.0:
			item_shield_hp = item_shield_max
			item_shield_changed.emit(item_shield_hp, item_shield_max)
		_item_invuln_timer = 1.0
		_play_and_broadcast_skill_fx(FxReviveHeartScene)
		_spawn_floating_text("ANKA MÜHRÜ!", Color(1.0, 0.55, 0.25))
		CameraShakeScript.add(0.25)
	if health <= 0.0:
		return
	## Evcil Hayalet (madde 509): can %25 altına düştüğü AN kaplar - aynı karedeki sonraki vuruş da engellenir.
	if _pet_kind == "hayalet" and not is_safe_zone_frozen():
		var ghost: Node = get_node_or_null("Hayalet")
		if ghost and ghost.has_method("check_low_health"):
			ghost.check_low_health()
	if has_item("olum_esigi") and _item_olum_cd <= 0.0 and health < max_health * ITEM_OLUM_ESIGI_HP and item_shield_max > 0.0:
		_item_olum_cd = ITEM_PASSIVE_COOLDOWN
		heal_shield(item_shield_max * ITEM_OLUM_ESIGI_SHIELD)
		_item_fx("death_threshold")
	if has_item("gunesin_iradesi") and _item_gunes_cd <= 0.0 and health < max_health * ITEM_GUNES_HP:
		_item_gunes_cd = ITEM_PASSIVE_COOLDOWN
		if item_shield_max > 0.0:
			heal_shield(maxf(0.0, damage_bonus) * ITEM_GUNES_SHIELD_AP)
		_item_gunes_heal_left = max_health * ITEM_GUNES_HEAL * heal_power_mult()
		_item_gunes_heal_rate = _item_gunes_heal_left / ITEM_GUNES_HEAL_TIME
		_item_fx("sun_will")


## Zaman Kıran: KENDİ görüş alanındaki (sis elipsi) tüm yaratıklar donar - bosslar dahil. Yetkili donma host'ta
## (enemy.gd apply_freeze_full istemcide host'a yönlendirir).
func _item_freeze_vision_enemies() -> void:
	var r: float = VisionFogScript.current_radius(get_tree())
	if r <= 0.0:
		r = 520.0
	for e in get_tree().get_nodes_in_group("enemies"):
		if not is_instance_valid(e) or e.get("is_dead") == true or not e.has_method("apply_freeze_full"):
			continue
		var d: Vector2 = (e as Node2D).global_position - global_position
		if VisionFogScript.normalized_distance(d, r, VisionFogScript.VISION_WIDTH_SCALE) <= 1.0:
			e.apply_freeze_full(ITEM_ZAMAN_FREEZE, true)


func _item_on_kill() -> void:
	if is_safe_zone_frozen(): ## güvenli alanda eşya pasifleri çalışmaz (madde 327)
		return
	if has_item("haydut_kralinin_taci"):
		_item_gold(ITEM_HAYDUT_TAC_GOLD)
	if has_item("haydut_kesesi"):
		_item_kese_kills += 1
		if _item_kese_kills >= ITEM_HAYDUT_KESE_KILLS:
			_item_kese_kills = 0
			_item_gold(ITEM_HAYDUT_KESE_GOLD)
	if has_item("ruh_emici"):
		_item_ruh_kills += 1
		if _item_ruh_kills >= ITEM_RUH_EMICI_KILLS:
			_item_ruh_kills = 0
			heal(1.0)
	if has_item("kizil_hasat") and health < max_health and randf() < ITEM_KIZIL_CHANCE:
		heal(maxf(1.0, (max_health - health) * ITEM_KIZIL_MISSING))
		_item_fx("crimson_harvest")


## Kral'ın Kadehi: çevrede (ITEM_KADEH_RADIUS) ölen her 40 düşman -> kalıcı +1 maksimum can. enemy.gd die() her
## istemcide çalıştığı için (GameManager.enemy_died) sayım yerel, ağ gerekmez.
func _item_on_enemy_died_near(death_pos: Vector2) -> void:
	if not has_item("kralin_kadehi") or is_dead:
		return
	if death_pos.distance_to(global_position) > ITEM_KADEH_RADIUS:
		return
	_item_kadeh_count += 1
	if _item_kadeh_count >= ITEM_KADEH_KILLS:
		_item_kadeh_count = 0
		max_health += 1.0
		health = minf(max_health, health + 1.0)
		health_changed.emit(health, max_health)
		_spawn_floating_text("+1 MAKS CAN", Color(1.0, 0.45, 0.45))
		_item_fx("kings_chalice")


## Kan Ağlayan: can doluyken can çalmadan gelen can kalkana eklenir. Döner: işlendi mi.
func _item_lifesteal_overflow(amount: float) -> bool:
	if not has_item("kan_aglayan") or health < max_health or item_shield_max <= 0.0:
		return false
	heal_shield(amount, true, false)
	if _item_blood_fx_cd <= 0.0:
		_item_blood_fx_cd = 0.8
		_item_fx("blood_shield")
	return true


## Zamanbükenin Eldiveni: her silah saldırısı temel yeteneklerin (Q = skill, E = skill2) KALAN bekleme süresini %3 azaltır.
## 2026-10-20 denge turu (BALANCE_REV 95): saldırı başına bekleme azaltmaları en çok bu aralıkta bir işler (saniyede 4 kez). Çok silah x yüksek saldırı hızında (~10 atış/sn)
## 10 sn'lik Q/E ~4 sn'ye iniyordu ve %60 bekleme azaltma tavanı bunlara işlemiyordu; sınırla en kötü durumda ~6 sn.
const CD_REFUND_MIN_GAP_MSEC := 250
var _zamanbuken_last_msec: int = -1000
var _elara_q_refund_last_msec: int = -1000


func item_on_weapon_attack() -> void:
	if not has_item("zamanbukenin_eldiveni"):
		return
	var now_ms: int = Time.get_ticks_msec()
	if now_ms - _zamanbuken_last_msec < CD_REFUND_MIN_GAP_MSEC:
		return
	_zamanbuken_last_msec = now_ms
	if skill_state == "cooldown" and skill_timer > 0.0:
		skill_timer *= (1.0 - ITEM_ZAMANBUKEN_CDR)
	if skill2_state == "cooldown" and skill2_timer > 0.0:
		skill2_timer *= (1.0 - ITEM_ZAMANBUKEN_CDR)


## Azrail'in Gözü: bu oyuncunun bu yaratığa İLK vuruşu mu (işaretler). Yaratık başına yerel işaret (meta).
func item_first_hit(target: Node) -> bool:
	if not has_item("azrailin_gozu") or target == null or not is_instance_valid(target) or not target.is_in_group("enemies"):
		return false
	if target.has_meta("azrail_marked"):
		return false
	target.set_meta("azrail_marked", true)
	return true


## İyileştirme ve Kalkan Gücü çarpanı (oyuncunun SAĞLADIĞI can/kalkan).
func heal_power_mult() -> float:
	return 1.0 + maxf(0.0, get_heal_shield_power())


## Toplam İyileştirme ve Kalkan Gücü: eşyalar (heal_shield_power) + Melek "Kutsal Lütuf" evrimi. İstatistik panelleri de bunu okur.
func get_heal_shield_power() -> float:
	var p: float = heal_shield_power
	if has_item("sifa_feneri"):
		p += ITEM_SIFA_FENERI_HEAL_POWER ## pasif (stat satırı değil)
	if GameManager.selected_char_id == 10 and has_evo("melek_r2"):
		p += EVO_MELEK_HEAL_SHIELD_POWER
	return p


## Işığın Muhafızı Parşomeni (veren taraf): arkadaşa can/kalkan verince ona 6 sn %15 saldırı hızı + 5 saldırı gücü.
## Sık tiklerde ağ yükü olmasın diye peer başına ITEM_LIGHT_GUARD_SEND_GAP'te bir gönderilir (süre her seferinde tazelenir).
func _item_light_guard_on_support(ally: Node) -> void:
	if not has_item("isigin_muhafizi") or ally == null or not is_instance_valid(ally) or not ("peer_id" in ally):
		return
	var pid: int = int(ally.peer_id)
	if pid <= 0 or not NetworkManager.is_multiplayer_active:
		return
	var now: int = Time.get_ticks_msec()
	if now - int(_light_guard_sent.get(pid, -100000)) < int(ITEM_LIGHT_GUARD_SEND_GAP * 1000.0):
		return
	_light_guard_sent[pid] = now
	NetworkManager.grant_light_guard_buff.rpc_id(pid, ITEM_LIGHT_GUARD_TIME)


## Alıcı taraf (NetworkManager.grant_light_guard_buff): buff yoksa başlar (statlar bir kez eklenir), varsa süre tazelenir.
func apply_light_guard_buff(duration: float) -> void:
	if is_dead:
		return
	if _light_guard_timer <= 0.0:
		damage_bonus += ITEM_LIGHT_GUARD_AP
		item_fire_rate_percent += ITEM_LIGHT_GUARD_AS
		_apply_weapon_bonuses()
		_item_fx("light_guard")
	_light_guard_timer = maxf(_light_guard_timer, duration)


func _end_light_guard_buff() -> void:
	_light_guard_timer = 0.0
	damage_bonus -= ITEM_LIGHT_GUARD_AP
	item_fire_rate_percent -= ITEM_LIGHT_GUARD_AS
	_apply_weapon_bonuses()


## Eşya pasif efektleri (scenes/fx_item_<ad>.tscn) - karakterin üstünde, diğer oyunculara da yayınlanır.
func _item_fx(fx_name: String) -> void:
	var path: String = "res://scenes/fx_item_%s.tscn" % fx_name
	if not ResourceLoader.exists(path):
		return
	var scene: PackedScene = load(path) as PackedScene
	if scene:
		_play_and_broadcast_skill_fx(scene)
