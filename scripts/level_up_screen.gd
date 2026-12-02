extends CanvasLayer
const Loc := preload("res://scripts/localization.gd") ## dil desteği: Loc.t / Loc.pct (madde 446)

signal upgrade_chosen(id: String, tier: int)

## Kategori renkleri artık bej kart parşömeni ÜSTÜNDE okunan koyu tonlar (kullanıcı isteği 2026-09-24: oyun içi arayüzler
## menülerle aynı bej/ahşap kite geçti) - TEK kaynak UIKit (silah seçim kartları da aynılarını kullanır).
const UiAnim := preload("res://scripts/ui_anim.gd")
const CAT_ATTACK := UIKit.C_CAT_ATTACK
const CAT_DEFENSE := UIKit.C_CAT_DEFENSE
const CAT_UTILITY := UIKit.C_CAT_UTILITY

## Kullanıcı isteği: "level atlama kartlarının tier'ı olucak. 4 tier olucak...
## ilk tierın bir kat fazla hali olarak verecek her tierda... rasgele olarak
## çıkacak, şansa bağlı olarak artacak, üst tierlar diğerlerine göre daha
## nadir çıkacak." - Tier 1 kartın normal/varsayılan görünümünü (renk/isim
## yok) korur, Tier 2/3/4 sırasıyla mavi/mor/kırmızı bir çerçeve VE kart
## üzerinde (eskiden kullanılmayan Title etiketinde) tier adını gösterir.
## Gerçek stat değeri player.apply_upgrade()'te tier ile ÇARPILIR (bkz. o
## fonksiyonun üstündeki not).
##
## İsim/renk/nadirlik artık TierSystem'de (bkz. tier_system.gd) yaşıyor -
## kullanıcı isteğiyle ("bundan sonra 'ekstralar' eşyalarının tierları
## olacak") sandık eşyaları da (bkz. chest_menu.gd) AYNI tier görsel dilini
## kullanmaya başladığı için ortak yere taşındı, iki taraf asla sapamaz.

## Fixed typography for every upgrade card. These are applied at runtime to
## all three cards so no inherited/theme difference can change their size.
## Kullanıcı isteği: "başlıkları %15 küçültüp açıklamaları %15 büyüt" -
## Category (kategori rozeti, "Saldırı/Savunma/Yardımcı") başlık olarak
## küçültüldü (48 -> 41), Desc (asıl stat adı+değeri) büyütüldü (24 -> 28).
## Kullanıcı isteği: "yeni level kartları... aynı göründüğünden emin ol" -
## eski düz renkli StyleBoxFlat çerçeve yerine artık her tier'ın kendi çizilmiş
## kart çerçevesi (bkz. TierSystem.FRAME_TEXTURES) kullanılıyor. Çerçevenin süslemeli
## (mücevher/köşe) kısımları yer kapladığı için yazı alanı eskisinden dar -
## font boyutları buna göre küçültüldü (bkz. _apply_card_tier_frame ve
## Content kutusunun scenedeki offset'leri - CARD_CONTENT_* ile AYNI oranlardan
## geliyor, 4 kart dosyası da PIL ile analiz edilip HEPSİNİN çerçevesiyle
## çakışmayan ortak (en dar) iç alan hesaplandı).
## DÜZELTME (kullanıcı isteği: "kartları büyütmekle ilgili değişikliği geri
## al") - kart kutusu (level_up_screen.tscn) ve buradaki font/ikon boyutları
## eski (büyütme öncesi) değerlerine döndürüldü.
## 2026-09-25 (savaş kartı yeniden tasarımı, bkz. scripts/tier_card_fx.gd): açıklama artık kartın alt yarısını kaplayan
## parşömen levhada - m5x7'nin keskin durduğu 32 px'e (UIKit.FS_BODY) büyütüldü; çok uzun bir metin levhaya sığmazsa
## _fit_plaque_desc 24'e kadar küçültür.
const CARD_CATEGORY_FONT_SIZE := 32
const CARD_DESCRIPTION_FONT_SIZE := 32
const CARD_DESCRIPTION_MIN_FONT_SIZE := 24
const CARD_COUNT_FONT_SIZE := 16
const CARD_TIER_FONT_SIZE := 32
const CARD_VALUE_FONT_SIZE := 64
const TierCardFx := preload("res://scripts/tier_card_fx.gd")

## Her tier'ın kendi çizilmiş kart çerçevesi (kullanıcının yüklediği 4 ayrı
## dosya - 499x665, hepsi aynı oranlı/hizalı). Kartın KENDİ StyleBoxFlat
## arka planı artık tamamen saydam (bkz. level_up_screen.tscn CardStyle_
## transparent); görünen çerçeve tamamen bu dokulardan geliyor, "Frame"
## TextureRect'in texture'ı _apply_card_tier_frame() içinde tier'a göre
## buradan atanıyor. Dizinin kendisi artık TierSystem.FRAME_TEXTURES'ta
## yaşıyor (bkz. o dosyadaki not) - seyyar satıcı/sandık ekranları da AYNI
## dokuları kullanabilsin diye tek bir yere taşındı.

## desc metinlerindeki sayılar player.gd'nin apply_upgrade()'iyle birebir eş
## olmalı - level atlama kolaylaştırıldığı için bütün bonuslar orada yarı
## yarıya düşürüldü, buradaki metinler de ona göre güncellendi.
const UPGRADES = [
	{"id": "speed", "title": "Hız", "desc": "+%4", "cat": "Yardımcı", "color": CAT_UTILITY},
	{"id": "max_health", "title": "Can", "desc": "+20", "cat": "Savunma", "color": CAT_DEFENSE},
	{"id": "damage", "title": "Saldırı Gücü", "desc": "+6", "cat": "Saldırı", "color": CAT_ATTACK},
	## "Ateş Hızı" -> "Saldırı Hızı" (2026-09-24): eşyalar/stat ekranı aynı stat için "saldırı hızı" diyordu, iki ayrı stat
	## sanılıyordu (bkz. player.gd get_attack_interval_mult).
	{"id": "fire_rate", "title": "Saldırı Hızı", "desc": "+%6", "cat": "Saldırı", "color": CAT_ATTACK},
	{"id": "health_regen", "title": "Can Yenilenmesi", "desc": "+2", "cat": "Savunma", "color": CAT_DEFENSE},
	## 2026-11-15 (cila A4): "+%2.5" -> "+%3.5" - player.gd apply_upgrade `_nice_up(0.025 * 1.3, 0.005)` = 0.035 uyguluyor (denge değişmedi, yalnız metin).
	{"id": "crit_chance", "title": "Kritik Oran", "desc": "+%3.5", "cat": "Saldırı", "color": CAT_ATTACK},
	## Kullanıcı isteği: "kritik hasar oranını arttıran kartta kritik hasar
	## çarpanı yerine kritik hasar miktarı yazsın" - eskiden "+0.125x kritik
	## vuruş çarpanı" (hem çarpan/x notasyonu hem de player.gd'deki gerçek
	## _nice_up değeriyle uyuşmayan eski bir sayı) yazıyordu. Artık diğer
	## yüzdesel kartlarla (crit_chance, armor_pen_percent, exp_gain vb.)
	## AYNI "+%X miktar" formatında ve player.gd'deki gerçek uygulanan
	## değerle (_nice_up(0.125*1.3,0.005)=0.165 -> %16.5) birebir eşleşiyor.
	## 2026-09-25: %16.5 -> %6 (bkz. player.gd CRIT_DAMAGE_CARD_BASE - ikisi aynı sayıyı göstermeli).
	{"id": "crit_damage", "title": "Kritik Hasar", "desc": "+%6", "cat": "Saldırı", "color": CAT_ATTACK},
	## Kullanıcı isteği (2026-10-04): "toplama mesafesi ve menzili level atlama kartlarından kaldırıyoruz ancak bu statlar
	## oyundan silinmesin ilerde eşyalara vb ekleyeceğim" - "pickup_range" ve "range" kartları havuzdan çıktı; statlar,
	## player.gd apply_upgrade dalları, stat ikonları ve DURUMUN satırları duruyor.
	## 2026-10-10 (kullanıcı: "level atlama kartlarından gelen kalkan delme statlarını kaldır"): "shield_pen_percent" kartı havuzdan çıktı; stat eşya/ruhani yetenekten gelir
	## (player.gd apply_upgrade dalı duruyor, kayıtlı eski kartlar bozulmasın).
	{"id": "exp_gain", "title": "Tecrübe Kazanımı", "desc": "+%5", "cat": "Yardımcı", "color": CAT_UTILITY},
	{"id": "luck", "title": "Şans", "desc": "+3", "cat": "Yardımcı", "color": CAT_UTILITY},
	## cila A4: dodge "+%2.5" -> "+%3.5" (`_nice_up(0.025 * 1.3, 0.005)`), shield_amount "+%5" -> "+%6.5" (`_nice_up(0.05 * 1.3, 0.005)`); metin player.gd'deki uygulanan değere uydu.
	{"id": "dodge", "title": "Sıvışma", "desc": "+%3.5", "cat": "Savunma", "color": CAT_DEFENSE},
	{"id": "shield_amount", "title": "Mana Kalkanı Miktarı", "desc": "+%6.5", "cat": "Savunma", "color": CAT_DEFENSE},
	{"id": "cooldown_reduction", "title": "Bekleme Süresi Azaltma", "desc": "-%4", "cat": "Yardımcı", "color": CAT_UTILITY},
	## Kullanıcı isteği (2026-09-26): "geri tepmeyi level atlama kartlarından kaldırıyoruz ... kalkan soğurmayı da level
	## atlama kartlarından kaldırıyoruz" - "knockback" (Geri Tepme) ve "shield_protection" (Kalkan Soğurma) kartları
	## havuzdan çıkarıldı. Geri tepme artık bir stat değil, ileride efsun özelliği olacak. player.gd apply_upgrade'deki
	## dallar duruyor (bu havuzdan artık hiç seçilmiyor).
	## Kullanıcı isteği: "Can çalma veren tüm statları %70 azalt" - +%1 -> +%0.3.
	{"id": "lifesteal", "title": "Can Çalma", "desc": "+%1", "cat": "Saldırı", "color": CAT_ATTACK},
	## Madde 380 (kullanıcı: yeni stat kartları): ikisinin de statı zaten vardı (eşya + Ruh Mağazası + stat paneli), kartı yoktu. Kazanç kademe tablosu
	## TierSystem'de (desc yalnız kademe 1 yazısı), bedel level_special_cards.gd PLAIN_COSTS.
	{"id": "shield_regen", "title": "Kalkan Yenilenmesi", "desc": "+0.8/sn", "cat": "Savunma", "color": CAT_DEFENSE},
	{"id": "heal_power", "title": "İyileştirme Gücü", "desc": "+%2", "cat": "Yardımcı", "color": CAT_UTILITY},
]
## Kullanıcı isteği (1. tur): "kalkan emilimini ve geri tepmeyi kaldır, can
## yenilenmesini ekle" - "shield_protection" (o zamanki adıyla "Kalkan
## Koruması") ve "knockback" (Geri Tepme) kartları bu havuzdan çıkarılmıştı,
## yerine "health_regen" eklenmişti. "shield_protection" artık "Kalkan
## Soğurma" adıyla yeniden eklendi (2. tur kullanıcı isteği), "knockback" da
## şimdi (3. tur) "lifesteal" ile birlikte YUKARIDA geri/yeni eklendi.
## 2026-09-26: ikisi de TEKRAR çıkarıldı (bkz. yukarıdaki "lifesteal" satırının üstündeki not).

@onready var cards: Array = [$CardsContainer/Card1, $CardsContainer/Card2, $CardsContainer/Card3]
@onready var reroll_button: Button = $RerollButton
@onready var level_up_sound: AudioStreamPlayer = $LevelUpSound ## (artık çalınmıyor - madde 533: LEVEL_UP_STREAM kökte, _play_root_sfx)

## Kullanıcının sesleri (masaüstü "hazır ses", madde 533; hazırlayan tools/hazir_ses/gen_hazir_ses.py - seviyeler eski seslerin
## oyun içi gürlüğüne eşitlendi: level -24,7 dB, seçim -22, evrim -21; 400 ms RMS + volume_db).
const LEVEL_UP_STREAM: AudioStream = preload("res://assets/audio/level_atlama.wav")
const LEVEL_UP_DB := -12.2
const CARD_PICK_STREAM: AudioStream = preload("res://assets/audio/level_kart_secme.wav")
const CARD_PICK_DB := -4.3
const EVO_PICK_STREAM: AudioStream = preload("res://assets/audio/evrim_kart_secme.wav")
const EVO_PICK_DB := -3.3
## anahtar -> kökteki AudioStreamPlayer (ekranlar arasında yaşar; ağaç duraklıyken de çalsın diye PROCESS_MODE_ALWAYS).
static var _root_sfx: Dictionary = {}


func _play_root_sfx(key: String, stream: AudioStream, db: float, pitch: float = 1.0) -> void:
	if stream == null or not is_inside_tree():
		return
	var v: Variant = _root_sfx.get(key)
	var p: AudioStreamPlayer = v as AudioStreamPlayer if is_instance_valid(v) else null
	if p == null:
		p = AudioStreamPlayer.new()
		p.name = "LevelScreenSfx_" + key
		p.process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().root.add_child(p)
		_root_sfx[key] = p
	p.stream = stream
	p.volume_db = db
	p.pitch_scale = pitch
	p.play()
## Küçük, diğer panellerle (kart stilleriyle) uyumlu tasarımlı geri sayım
## paneli - bkz. level_up_screen.tscn CountdownPanelStyle. Panelin kendisi
## ("Diğer oyuncular bekleniyor" + sayı) görünürlüğü toggle edilir,
## countdown_label sadece SAYIYI günceller.
@onready var countdown_panel: PanelContainer = $CountdownPanel
@onready var countdown_label: Label = $CountdownPanel/VBox/CountdownLabel
@onready var waiting_label: Label = $CountdownPanel/VBox/WaitingLabel


## Kartların içeri "geliş" animasyonu (bkz. _animate_cards_in) - kullanıcı
## isteği: "kartlar animasyonla gelsin, ease ease olmalı ve yorucu olmamalı."
## Kısa süre + ease-out + küçük bir kademe (stagger) gecikmesiyle her kart
## sırayla, yumuşakça yerine oturuyor - göz yormasın diye zıplama/elastik
## efekt YOK, tek seferlik ve hızlı (bkz. aşağıdaki sabitler).
const CARD_ANIM_DURATION := 0.26
const CARD_ANIM_STAGGER := 0.07
const CARD_ANIM_RISE := 22.0
const CARD_ANIM_START_SCALE := 0.92
## Reroll'a art arda hızlı basılırsa aynı karttaki eski tween'le yenisi
## çakışmasın diye her kartın en son tween'i burada tutulup yenisi
## başlamadan önce öldürülüyor.
var _card_tweens: Array = [null, null, null]

## Bu YEREL oyuncu zaten bir kart seçti mi - bkz. _on_card_pressed /
## _auto_pick_random_card. Süre (25sn) dolduğunda henüz seçmemiş oyuncular
## için otomatik bir kart seçilir; zaten seçmiş oyuncu için (bekleme
## durumundaki) tekrar seçim yapılmaz.
var _has_chosen: bool = false

## Her kartın o anki tier'ı (hover halesi rengi + seçim kutlaması için) ve boşta parlama tween'leri (reroll'da öldürülür).
var _card_tiers: Array = [1, 1, 1]
## Kartlardaki yükseltme kimlikleri (otomatik seçim puanı için, auto_pick.gd); evrim modunda boş kalır.
var _card_ids: Array = ["", "", ""]
const AutoPick := preload("res://scripts/auto_pick.gd")
var _shine_tweens: Array = [null, null, null]
## Seçim kıvılcımlarının çizildiği, tüm ekranı kaplayan en üst katman (bkz. _ensure_fx_layer).
var _fx_layer: Control = null


const ReadingUiWatcher := preload("res://scripts/reading_ui_watcher.gd")
## Kart seçim ekranı açıkken karakter okuma (read) pozuna geçer - bkz. ReadingUiWatcher.
func _enter_tree() -> void:
	add_to_group(ReadingUiWatcher.GROUP)


func _ready() -> void:
	UISound.connect_all_buttons(self)
	UiAnim.skip($CardsContainer) ## kartların kendi giriş/üstüne gelme/seçim animasyonu var (madde 200)
	UISound.apply_wood_buttons(self) ## bkz. ui_sound.gd - tüm butonları ahşap stile çevirir (kart butonları "icon slot" gibi dikey orantılı oldukları için bu zaten atlıyor, bkz. o dosyadaki _looks_like_icon_slot)
	## Yetenek evrimi seviyesi mi (5/10/15... - kartlar evrim kartı olur, bkz. dosya sonundaki "YETENEK EVRİMİ" bloğu).
	_evo_offers = _roll_evolution_offers()
	_evo_mode = not _evo_offers.is_empty()
	_apply_reroll_button_style()
	_apply_kit_style()
	_layout_rows()
	## Kart sütunu (madde 388/396/432) satır düğümlerini de kurar ama kartları kendi sütununa alır; satır yazıları (RowValue/
	## RowVerb...) gizli kartta dolmaya devam eder (testler ve _fill_row ortak). Pazar artık ayrı ekran (main.gd _try_open_level_market).
	if COMPACT_CARD_COLUMN and not _evo_mode and not MobileUIScript.enabled:
		_build_market()
	_apply_mobile_layout()
	if _evo_mode:
		_populate_evolution_rows()
	else:
		_populate_cards()
	_wire_card_hover_feedback()
	reroll_button.pressed.connect(_on_reroll_pressed)
	_refresh_reroll_button()
	## Evrim kartlarında karıştırma: yalnız koşu başına ücretsiz hak (2026-11-13; eskiden 2026-09-28 "pardon reroll olmasın" ile kapalıydı).
	if _evo_mode:
		## Üç geniş kart ekranın sağına kadar uzanır - sağ sütundaki görev satırları (katman 40) üçüncü kartın üstüne
		## binmesin diye ekran onların üstüne alınır (ipucu/geri sayım katmanları 50/90+ yine üstte).
		layer = EVO_LAYER
		var title_lbl: Label = get_node_or_null("Title") as Label
		if title_lbl:
			title_lbl.text = EVO_TITLE
	## Artık autoplay değil (bkz. level_up_screen.tscn) - "hepsinde random
	## pitch olucak" isteğiyle her seviye atlamada hafif farklı bir perde
	## kullanılsın diye elle çalınıyor.
	## 2026-11-09 (madde 533, kullanıcının "level atlama" sesi): sahnedeki LevelUpSound (eski levelup.wav) yerine kökte çalar - kart
	## seçilip ekran kapanınca ses kesilmez; sonraki level ekranı açılınca aynı oynatıcı baştan başlar (üst üste binmez).
	_play_root_sfx("level", LEVEL_UP_STREAM, LEVEL_UP_DB, randf_range(0.94, 1.06))
	_animate_cards_in()
	## Ayarlar > Otomatik Kart Seçimi: kartlar belirdikten sonra en uygununu kendisi seçer (elle seçim önce gelirse iş yapmaz).
	if AutoPick.enabled():
		get_tree().create_timer(AutoPick.DELAY, true).timeout.connect(_auto_pick_best_card)
	
	if NetworkManager.is_multiplayer_active:
		NetworkManager.multiplayer_level_up_timer_tick.connect(_on_level_up_timer_tick)
		## DÜZELTME (kullanıcı isteği: "bir oyuncu diğerlerinin seçmesini
		## beklemeden tüm kartlarını seçebilsin") - bu ekran artık kart
		## seçilir seçilmez ANINDA kapanıyor (bkz. main.gd _on_upgrade_chosen),
		## "diğer oyuncular bekleniyor" durumu hiç yaşanmıyor - panel SADECE bu
		## oyuncunun KENDİ 25sn'lik karar süresini gösteriyor (bkz.
		## waiting_label'a atanan sabit ipucu metni).
		if waiting_label:
			waiting_label.text = "Süre dolarsa otomatik seçilir"
		if countdown_panel:
			countdown_panel.visible = NetworkManager.level_up_timer_active and _market_view == null
			if countdown_panel.visible and countdown_label:
				countdown_label.text = "%ds" % int(ceil(NetworkManager.level_up_countdown))
		if _market_view and NetworkManager.level_up_timer_active:
			_market_view.set_countdown(NetworkManager.level_up_countdown)


## Kartların arka planı artık saydam olduğu için (görünen çerçeve "Frame"
## TextureRect'in dokusu - bkz. _apply_card_tier_frame) Button'ın kendi
## normal/hover/pressed StyleBox geçişleri hiçbir şey ÇİZMİYOR. Basılabilir
## hissi vermesi için hover/basma geri bildirimi burada elle, "Frame"
## dokusunun modulate'ini hafifçe parlatıp/kartı küçültüp uygulanıyor. Kalıcı
## (tekrar reroll'da bozulmayan) bir bağlantı olduğu için bir kez, _ready()'de
## kuruluyor - id/tier gibi çekilişe özgü bir veriye ihtiyacı yok.
func _wire_card_hover_feedback() -> void:
	for card: Button in cards:
		if not is_instance_valid(card):
			continue
		card.mouse_entered.connect(_on_card_hover.bind(card, true))
		card.mouse_exited.connect(_on_card_hover.bind(card, false))
		## Kumanda (bkz. gamepad_ui.gd): odaklanan kart fareyle üstüne gelinmiş gibi parlar; açılışta ilk odak kartlarda.
		card.focus_entered.connect(_on_card_hover.bind(card, true))
		card.focus_exited.connect(_on_card_hover.bind(card, false))
		card.add_to_group(&"gamepad_first_focus")
		card.button_down.connect(_on_card_press.bind(card, true))
		card.button_up.connect(_on_card_press.bind(card, false))


## Kullanıcı isteği: "level atlama kartlarını 1-2-3 ile seçebilelim" - kartın
## üstüne görsel bir "1/2/3" etiketi eklenmedi (kullanıcı isteği: "üstüne
## bişey yazmana gerek yok"), sadece klavye kısayolu. _has_chosen/card.
## disabled ile AYNI korumalar (bekleme durumunda basılamaz); chat yazarken
## de tetiklenmez - player.gd'nin kendi yetenek kısayollarındaki (bkz. o
## dosyada "and not is_chat_typing") AYNI desen.
func _unhandled_input(event: InputEvent) -> void:
	if _has_chosen or not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var idx: int = -1
	match event.keycode:
		KEY_1:
			idx = 0
		KEY_2:
			idx = 1
		KEY_3:
			idx = 2
	if idx < 0 or idx >= cards.size():
		return
	var player := get_tree().get_first_node_in_group("player")
	if player and bool(player.get("is_chat_typing")):
		return
	var card: Button = cards[idx]
	if is_instance_valid(card) and card.visible and not card.disabled:
		card.pressed.emit()


## Kullanıcı isteği (2026-09-25): "level seçim kartlarının karıştırması space tuşu ile yeniden rerollanabilsin" -
## Karıştır butonuna basmakla BİREBİR aynı (altın bedeli/yetersiz altında kapalı buton kuralları aynen). GUI'den ÖNCE
## (_input) yakalanır: Space varsayılan "ui_accept" olduğu için yoksa klavye odağındaki KART seçilirdi.
func _input(event: InputEvent) -> void:
	if _has_chosen or not (event is InputEventKey) or not event.pressed or event.echo or event.keycode != KEY_SPACE:
		return
	var player := get_tree().get_first_node_in_group("player")
	if player and bool(player.get("is_chat_typing")):
		return
	get_viewport().set_input_as_handled()
	if is_instance_valid(reroll_button) and reroll_button.visible and not reroll_button.disabled:
		reroll_button.pressed.emit()


func _on_card_hover(card: Button, entered: bool) -> void:
	if card.disabled or _has_chosen:
		return ## bekleme/kutlama sırasında kartların üstü hover'la aydınlanmasın
	if _evo_box:
		_evo_grow(card, entered) ## madde 461: masaüstü evrim kartı büyür (altın kenar yok)
		return
	if _market_view:
		_market_view.hover_card(card, entered) ## madde 456: kart sütununda üstünde = altın kenar (hale yok)
		return
	var frame: TextureRect = card.get_node_or_null("Frame")
	if frame:
		frame.modulate = Color(1.12, 1.12, 1.12, 1.0) if entered else Color(1, 1, 1, 1)
	var idx: int = cards.find(card)
	TierCardFx.set_hover_glow(card, int(_card_tiers[idx]) if idx >= 0 else 1, entered)


func _on_card_press(card: Button, is_down: bool) -> void:
	if _has_chosen or _evo_box:
		return ## seçim kutlaması kartın ölçeğini kendisi canlandırıyor; piksel kutu ölçeklenmez (basılı = "pressed" kutusu)
	card.pivot_offset = card.size * 0.5
	card.scale = Vector2(0.97, 0.97) if is_down else Vector2.ONE


func _on_level_up_timer_tick(remaining: float) -> void:
	if _market_view:
		_market_view.set_countdown(remaining)
		## Süre doldu: seçilmemişse kart otomatik seçilir (kutlama sonrası ekran kapanır, pazar açılmaz - main.gd sayaç 0).
		if remaining <= 0.0 and not _has_chosen:
			_auto_pick_random_card()
		return
	if countdown_panel:
		countdown_panel.visible = true
	if countdown_label:
		countdown_label.text = "%ds" % int(ceil(remaining))
	## Süre dolduğunda ("25 saniye içinde otomatik seçilmesi gerekiyor
	## eğer seçmezse" - kullanıcı isteği): bu oyuncu henüz bir kart
	## seçmediyse, kendi adına rastgele bir kart otomatik seçilir - böylece
	## oyun herkes için normal şekilde devam eder, kimse sonsuza kadar
	## beklemede kalmaz.
	if remaining <= 0.0 and not _has_chosen:
		_auto_pick_random_card()


## Süre dolduğunda henüz kart seçmemiş oyuncu için rastgele bir kart
## "tıklanmış" gibi davranır - _on_card_pressed ile TAMAMEN aynı akıştan
## geçer (upgrade_chosen sinyali, player.apply_upgrade, mark_local_upgrade_
## chosen, bekleme durumuna geçiş), tekrar kod yazmaya gerek yok.
## Otomatik seçim (auto_pick.gd): stat kartında kademe x durum puanı en yüksek kart, evrimde FİNAL önce. Aynı tıklama yolu.
func _auto_pick_best_card() -> void:
	if not is_instance_valid(self) or _has_chosen or cards.is_empty():
		return
	var pickable: Array = cards.map(func(c): return is_instance_valid(c) and c.visible and not c.disabled)
	var idx: int
	if _evo_mode:
		idx = AutoPick.best_tier_index(_card_tiers, pickable)
	else:
		idx = AutoPick.best_upgrade_index(_card_ids, _card_tiers, pickable, get_tree().get_first_node_in_group("player"))
	if idx < 0:
		_auto_pick_random_card()
		return
	(cards[idx] as Button).pressed.emit()


func _auto_pick_random_card() -> void:
	if _has_chosen or cards.is_empty():
		return
	## Evrim modunda 3'ten az kart kalmışsa boş satırlar gizli - sadece görünenlerden seçilir.
	var pickable: Array = cards.filter(func(c): return is_instance_valid(c) and c.visible and not c.disabled)
	if pickable.is_empty():
		return
	var card: Button = pickable[randi() % pickable.size()]
	if is_instance_valid(card):
		card.pressed.emit()



## Her kartı hafifçe küçük/saydam/aşağıda başlatıp normal haline (scale 1,
## alfa 1, orijinal konum) ease-out ile yumuşakça getirir - kartlar
## CARD_ANIM_STAGGER kadar arayla, soldan sağa sırayla belirir. _populate_cards
## içerik/etiketlere DOKUNMAZ, bu yüzden reroll'da da güvenle tekrar çağrılabilir.
## Kartlar HBoxContainer'ın çocuğu olduğundan gerçek position/size'ları ancak
## container bir "sort" geçirdikten SONRA doğru olur - bunu _ready()'nin
## kendi karesinde garanti edemediğimiz için (container sort'u deferred
## olabilir) bir kare bekleniyor. Bu tek karede kartların çıplak/final
## haliyle görünüp sonra aniden küçülüp geri büyümesi gibi bir "çakma"
## olmasın diye alfa/scale HEMEN (kare beklemeden) sıfırlanıyor, sadece
## konum/pivot hesabı karenin sonuna bırakılıyor.
func _animate_cards_in() -> void:
	for card in cards:
		if is_instance_valid(card):
			card.modulate.a = 0.0
			## Masaüstü evrim kartı (piksel kutu) yalnız belirip yükselir, kesirli ölçek yok (stil rehberi).
			card.scale = Vector2.ONE if _evo_box else Vector2(CARD_ANIM_START_SCALE, CARD_ANIM_START_SCALE)
	await get_tree().process_frame
	if not is_instance_valid(self) or not is_inside_tree():
		return
	for i in range(cards.size()):
		var card: Control = cards[i]
		if not is_instance_valid(card):
			continue
		if _card_tweens[i] and _card_tweens[i].is_valid():
			_card_tweens[i].kill()
		card.pivot_offset = card.size * 0.5
		var base_y: float = card.position.y
		card.position.y = base_y + CARD_ANIM_RISE
		var delay: float = i * CARD_ANIM_STAGGER
		var tween := create_tween()
		_card_tweens[i] = tween
		tween.set_parallel(true)
		tween.set_ease(Tween.EASE_OUT)
		tween.set_trans(Tween.TRANS_CUBIC)
		tween.tween_property(card, "modulate:a", 1.0, CARD_ANIM_DURATION).set_delay(delay)
		tween.tween_property(card, "scale", Vector2.ONE, CARD_ANIM_DURATION).set_delay(delay)
		tween.tween_property(card, "position:y", base_y, CARD_ANIM_DURATION).set_delay(delay)


## Kullanıcı isteği (#36 - önceki %15 bonus yetersiz bulunup tekrar
## bildirildi: "Level kartlarında saldırı/hasar kartı çıkma ihtimalini
## arttır"): Saldırı kategorisindeki kartların çıkma ihtimali diğerlerine
## göre ARTIRILDI - eski %15 bonus %50'ye çıkarıldı. Ağırlıklı, TEKRARSIZ
## bir seçim: her adımda kalan havuzdaki her kartın ağırlığına göre
## (Saldırı = 1.5, diğerleri = 1.0) rastgele bir tanesi seçilip havuzdan
## çıkarılıyor, bu da normal shuffle+ilk N alma yerine kategoriye göre
## ağırlıklı bir dağılım sağlıyor.
const ATTACK_CATEGORY_WEIGHT_BONUS := 0.5

## Madde 637: kart ağırlığı ayrıca OYNAYIŞ PROFİLİYLE çarpılır (build_affinity.gd: abanılan statın kartı en çok x1,6); son
## Affinity.EXPLORE_PICKS kart profilsiz (keşif). prof boşsa eski davranış.
const BuildAffinityScript := preload("res://scripts/build_affinity.gd")

## Madde 864: yetenekleri silahlarından çok hasar veren oyuncuda (damage_stats.gd ability_damage_leads) Saldırı Hızı kartının
## ağırlığının bu oranı Saldırı Gücü kartına geçer - toplam ağırlık aynı, kaybedilen olasılık aynen Saldırı Gücü'ne eklenir.
const ABILITY_FIRE_RATE_SHIFT := 0.5
const DamageStatsScript := preload("res://scripts/damage_stats.gd")

## Yetenekleri saldırı hızından yararlanan karakterler kuraldan MUAF (kullanıcı isteği): Talon (salvo), Elara (Q bonusu),
## Morgana (iskeletler), Ulric (totem/golem), Damian (R yarasalar), Hadime (Q lanet). Assasin yalnız R evrimi "Hızlanan Hücum" ile.
const ATTACK_SPEED_CHAR_IDS := [1, 8, 11, 12, 13, 14]
const ASSASIN_CHAR_ID := 5

static func _uses_attack_speed(char_id: int, player: Node) -> bool:
	if char_id == ASSASIN_CHAR_ID:
		return player != null and player.has_method("has_evo") and bool(player.call("has_evo", "assasin_r1"))
	return ATTACK_SPEED_CHAR_IDS.has(char_id)


## İki kart da havuzdaysa ağırlık aktarır (profil çarpanından SONRA); biri yoksa dokunmaz.
static func _shift_to_attack_power(pool: Array, weights: Array) -> void:
	var from: int = -1
	var to: int = -1
	for i in pool.size():
		match str(pool[i]["id"]):
			"fire_rate":
				from = i
			"damage":
				to = i
	if from < 0 or to < 0:
		return
	var moved: float = float(weights[from]) * ABILITY_FIRE_RATE_SHIFT
	weights[from] -= moved
	weights[to] += moved


func _weighted_sample(pool: Array, count: int, prof: Dictionary = {}, ability_build: bool = false) -> Array:
	var working: Array = pool.duplicate()
	var result: Array = []
	for i in range(count):
		if working.is_empty():
			break
		var weights: Array = []
		var total: float = 0.0
		var use_prof: bool = not prof.is_empty() and i < count - BuildAffinityScript.EXPLORE_PICKS
		for item in working:
			var w: float = 1.0 + ATTACK_CATEGORY_WEIGHT_BONUS if item["cat"] == "Saldırı" else 1.0
			if use_prof:
				w *= BuildAffinityScript.card_weight(prof, str(item["id"]))
			weights.append(w)
			total += w
		if ability_build:
			_shift_to_attack_power(working, weights)
		var r: float = randf() * total
		var idx: int = weights.size() - 1
		var acc: float = 0.0
		for j in range(weights.size()):
			acc += weights[j]
			if r <= acc:
				idx = j
				break
		result.append(working[idx])
		working.remove_at(idx)
	return result


## Kullanıcı isteği: "rerollanan şeyler rerollandığında asla önceki
## seçeneklerden birini içermemeli" - bu ekranda GÖSTERİLMİŞ (ilk açılış +
## tüm reroll'lar) tüm kart id'lerini tutar, bir sonraki çekilişte havuzdan
## çıkarılır. Kalan benzersiz kart sayısı istenenden azsa (havuz tükendi)
## son çare olarak sıfırlanır - sonsuza dek tekrarsız kalmak mümkün değil.
var _shown_upgrade_ids: Array = []

## Madde 367: 3 kartın 1'i ÖZEL havuzdan (takas - level_special_cards.gd), 2'si düz stat kartı. Özel havuz boşsa (oyuncuda hiç
## uygun kart yok) eski gibi 3 düz kart. Reroll'da özel kart da tekrarlanmaz (_shown_upgrade_ids).
const LevelSpecialCardsScript := preload("res://scripts/level_special_cards.gd")
const ROW_COST_COLOR := Color("#ff9a86") ## takas kartında bedel satırı

func _populate_cards() -> void:
	var player := get_tree().get_first_node_in_group("player")
	var special_ids: Array = LevelSpecialCardsScript.available_ids(player)
	var stat_need: int = 2 if not special_ids.is_empty() else 3
	## Madde 379/398: bedeli olan kartlarda (şu an yalnız özel kartlar; düz kartlar bedelsiz) bedel statı zeminde olan oyuncuya o kart çıkmaz (LevelSpecialCards.can_pay).
	var payable: Callable = func(u): return LevelSpecialCardsScript.can_pay(str(u["id"]), player)
	var available: Array = UPGRADES.filter(func(u): return not _shown_upgrade_ids.has(u["id"]) and payable.call(u))
	var special_avail: Array = special_ids.filter(func(id): return not _shown_upgrade_ids.has(id))
	if available.size() < stat_need or (not special_ids.is_empty() and special_avail.is_empty()):
		_shown_upgrade_ids.clear()
		available = UPGRADES.filter(payable)
		if available.size() < stat_need:
			available = UPGRADES.duplicate() ## neredeyse hiçbir bedel ödenemiyor: kart yine çıkar, bedel zeminde yutulur (_trade_apply_stat)
		special_avail = special_ids.duplicate()
	var prof: Dictionary = BuildAffinityScript.profile(player)
	var ability_build: bool = DamageStatsScript.ability_damage_leads() and not _uses_attack_speed(GameManager.selected_char_id, player)
	var pool: Array = _weighted_sample(available, stat_need, prof, ability_build)
	if not special_avail.is_empty():
		var si: int = BuildAffinityScript.pick_index(special_avail.map(func(id) -> float: return BuildAffinityScript.card_weight(prof, str(id))))
		var sc: Dictionary = LevelSpecialCardsScript.as_card(str(special_avail[si]))
		sc["color"] = CAT_UTILITY
		pool.append(sc)
		pool.shuffle() ## özel kart hep aynı sırada olmasın
	for u in pool:
		_shown_upgrade_ids.append(u["id"])

	for i in range(3):
		var upgrade = pool[i]
		var card: Button = cards[i]
		## Her kart için BAĞIMSIZ bir tier zarı - aynı çekilişteki 3 kart
		## farklı tierlarda olabilir (bkz. tier_system.gd TierSystem.WEIGHTS).
		## Kullanıcı isteği: "çıkma ihtimalleri şansa bağlı olarak artacak" -
		## gerçek luck değeri geçiliyor (bkz. TierSystem.TIER_LUCK_WEIGHT_
		## BONUS_PER_POINT).
		var tier: int = TierSystem.roll(player.luck if player and "luck" in player else 0.0)

		# A reroll re-runs this on the same buttons - drop whatever the
		# previous draw connected so clicking never fires an old, stale id.
		for conn in card.pressed.get_connections():
			card.pressed.disconnect(conn["callable"])

		var count: int = 0
		if player and player.has_method("get_upgrade_count"):
			count = player.get_upgrade_count(upgrade["id"])

		## Metin artık tek bir kalın buton yazısı değil; okunması kolay olsun
		## diye başlık/açıklama/tekrar-sayısı ayrı etiketlere ve stat'a özgü
		## bir simgeye (bkz. stat_icon.gd) bölündü.
		card.text = ""
		card.pressed.connect(_on_card_pressed.bind(upgrade["id"], tier, card))

		var content: Node = card.get_node("Content")

		## Category artık (eski: Card'ın doğrudan çocuğu, elle konumlanmış)
		## Content VBoxContainer'ın İLK çocuğu - bkz. level_up_screen.tscn.
		## Böylece Category/Icon/Title/Desc/CountLabel TEK bir dikey yığın
		## olarak otomatik diziliyor, yeni (daha dar) iç alana elle piksel
		## hesabı yapmadan sığıyor.
		## 2026-09-25 savaş kartı: kategori artık koyu tier zemininin üstünde (kartın üst satırı) - krem yazı + koyu kontur
		## (kategori renkleri parşömen için seçilmiş koyu tonlardı, tier renginin üstünde okunmuyordu).
		var category_label: Label = content.get_node("Category")
		category_label.text = upgrade["cat"]
		category_label.modulate = Color(1, 1, 1, 1)
		UIKit.style_label(category_label, CARD_CATEGORY_FONT_SIZE, UIKit.C_CREAM, 4)

		content.get_node("Icon").setup(str(upgrade.get("icon", upgrade["id"])), upgrade["color"]) ## özel kartlar (madde 367) kendi simgesini taşır

		## Title etiketi = tier adı (Sıradan/Nadir/Epik/Efsanevi) - artık kartın tier renkli kurdelesinin üstünde, krem yazı.
		var title_label: Label = content.get_node("Title") as Label
		title_label.visible = true
		title_label.text = TierSystem.NAMES[tier - 1]
		UIKit.style_label(title_label, CARD_TIER_FONT_SIZE, UIKit.C_CREAM, 4)

		_card_tiers[i] = tier
		_card_ids[i] = str(upgrade["id"])
		_apply_card_tier_frame(card, tier)
		if _shine_tweens[i] and _shine_tweens[i].is_valid():
			_shine_tweens[i].kill()
		_shine_tweens[i] = TierCardFx.start_idle_shine(self, card.get_node_or_null("Frame") as TextureRect, tier, 0.5 + 0.35 * i)

		var desc_label: RichTextLabel = _card_desc(card)
		desc_label.text = _get_friendly_desc(upgrade, tier)
		_set_desc_font_size(desc_label, CARD_DESCRIPTION_FONT_SIZE)

		var count_label: Label = _card_count(card)
		count_label.add_theme_font_size_override("font_size", CARD_COUNT_FONT_SIZE)
		count_label.text = (tr("%dx alındı") % count) if count > 0 else ""
		_fill_row(card, upgrade, tier, count)
		if _market_view:
			_market_view.fill_card(card, _market_card_data(upgrade, tier, count))
	_fit_plaque_desc.call_deferred()


## Görünür çerçeve artık bir StyleBoxFlat rengi DEĞİL, tier'a özel çizilmiş
## bir doku (bkz. TierSystem.FRAME_TEXTURES) - "Frame" TextureRect'e atanıyor.
## Bir reroll önceki karttan kalma "seçili" parlaklığı/parıltısı miras
## almasın diye modulate/glow burada HER ZAMAN varsayılana sıfırlanıyor.
func _apply_card_tier_frame(card: Button, tier: int) -> void:
	var frame: TextureRect = card.get_node_or_null("Frame")
	if frame:
		TierCardFx.apply_frame(frame, tier)
		## Satır dokusu (savaş kartı yerine) + ışıltı shader'ının sanat pikseli ızgarası satırın boyuna göre.
		## Evrim modunda efsun ekranının dikey kartı (mor / FİNAL kırmızı - bkz. "YETENEK EVRİMİ" bloğu).
		if _evo_mode:
			frame.texture = EnchantScreenScript.CARD_TEXTURES[clampi(tier, 1, 4) - 1]
			(frame.material as ShaderMaterial).set_shader_parameter("art_size", EnchantScreenScript.CARD_ART_SIZE)
		else:
			frame.texture = ROW_TEXTURES[clampi(tier, 1, 4) - 1]
			(frame.material as ShaderMaterial).set_shader_parameter("art_size", ROW_ART_SIZE)
		frame.modulate = Color(1, 1, 1, 1)
	var glow: Control = card.get_node_or_null("SelectGlow")
	if glow:
		glow.visible = false
	TierCardFx.set_hover_glow(card, tier, false)
	card.modulate = Color(1, 1, 1, 1)


## ---------------------------------------------------------------- level atlama SATIRLARI (2026-09-25)
## Kullanıcı isteği: savaş kartı (ve denenen başka kart tasarımları) yerine prototiplerden "A2 - Liste Satırları" seçildi
## (survivor-like: 3 yatay satır; solda ikon yuvası, ortada ad + "Tier · Kategori · Nx alındı", sağda değer). "soldaki düz
## uzun çizgi olmasın, çerçeve sola simetrik hizalansın" (ikon yuvası her kenardan 18 px), "genişlikleri %20 azalt" (804 px),
## "oyunun panellerine benzetmene gerek yok" (koyu gövde + tier renkli çerçeve, bej yok), Tier 1 GRİ. Doku:
## tools/gen_menu_kit.py levelup_row (yuva dokunun içinde). .tscn'ye DOKUNULMADI (açık editör eski hâli üstüne yazabilir):
## kartlar çalışma anında yeni bir dikey "Rows" kutusuna taşınır, satır yazıları burada kurulur; eski Content'in yalnız
## Icon'u kalır (yuvanın içinde), diğer etiketleri gizlenir (yine doldurulurlar, zararsız). Hover halesi / seçim kutlaması
## TierCardFx'in aynı kodu - satır boyutu ve dokusu kart meta'larıyla verilir (bkz. TierCardFx.ensure_glow). Sandık ödül
## kartları (chest_menu.gd) savaş kartında kalır.
const ROW_SIZE := Vector2(804, 150)
## 2026-10-11 "Yüzen Kapsül" (kullanıcı seçimi): doku gövdenin 2 sanat px (6 px) altında yumuşak gölge taşır -> 268x52 sanat
## px; satırın kendisi (tıklama alanı, yazılar, hale) yine 804x150, Frame TextureRect gölge kadar aşağı taşar.
const ROW_ART_SIZE := Vector2(268, 52)
const ROW_SHADOW := 6.0
const ROW_SEPARATION := 22
## Ekran ortasına göre (başlığın altı, karıştır butonunun üstü). 2026-09-25: yeni başlık/karıştır butonu seçilen
## prototipteki yerleşimle geldi - satırlar y 216'dan başlıyor (eskiden 270), buton satırların 90 px altında (y 800).
const ROW_TOP := -324.0
const ROW_TEXTURES := [
	preload("res://assets/ui/game/levelup_row_1.png"),
	preload("res://assets/ui/game/levelup_row_2.png"),
	preload("res://assets/ui/game/levelup_row_3.png"),
	preload("res://assets/ui/game/levelup_row_4.png"),
]
const ROW_GLOW := preload("res://assets/ui/game/levelup_row_glow.png")
## Tier yazı rengi (alt satır) = dokudaki tier "hi" tonu; Tier 1 gri. Işıltı renkleri de Tier 1'de gümüş.
const ROW_TIER_TEXT := [Color("#cdd1d6"), Color("#a6c6f4"), Color("#d8aef4"), Color("#f8a890")]
const ROW_GLOW_COLORS := [Color("#dfe4ea"), Color("#9cc4ff"), Color("#dcb0ff"), Color("#ffc65a")]
const ROW_VALUE_COLOR := Color("#ffd66e")
const ROW_DIM_COLOR := Color("#e6d2b0")
## Satır içi yerleşim (px): ikon (Yüzen Kapsül'de yuva yok, ikon doğrudan gövdede); yazılar ikonun sağından, değer sağa yaslı.
const ROW_ICON_RECT := Rect2(24, 24, 102, 102)
const ROW_TEXT_X := 156.0
const ROW_RIGHT_PAD := 36.0


func _layout_rows() -> void:
	if _evo_mode:
		_layout_evolution_cards()
		return
	var old: Control = get_node_or_null("CardsContainer") as Control
	var row_size: Vector2 = ROW_SIZE
	var rows := VBoxContainer.new()
	rows.name = "Rows"
	rows.theme = UIKit.theme()
	rows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows.add_theme_constant_override("separation", ROW_SEPARATION)
	rows.set_anchors_preset(Control.PRESET_CENTER)
	rows.offset_left = -row_size.x * 0.5
	rows.offset_right = row_size.x * 0.5
	rows.offset_top = ROW_TOP
	rows.offset_bottom = ROW_TOP + row_size.y * cards.size() + ROW_SEPARATION * (cards.size() - 1)
	_apply_desktop_scale(rows)
	add_child(rows)
	if old:
		move_child(rows, old.get_index())
		old.visible = false
	for card: Button in cards:
		if not is_instance_valid(card):
			continue
		card.reparent(rows, false)
		card.custom_minimum_size = row_size
		card.clip_contents = false ## seçim halesi satırın dışına taşar (bkz. TierCardFx.ensure_glow)
		card.set_meta("glow_texture", ROW_GLOW)
		card.set_meta("glow_card_size", row_size)
		card.set_meta("glow_colors", ROW_GLOW_COLORS)
		var frame: TextureRect = card.get_node_or_null("Frame") as TextureRect
		if frame:
			frame.offset_right = row_size.x
			frame.offset_bottom = row_size.y + ROW_SHADOW
		var content: VBoxContainer = card.get_node("Content") as VBoxContainer
		content.clip_contents = false
		content.alignment = BoxContainer.ALIGNMENT_CENTER
		content.offset_left = ROW_ICON_RECT.position.x
		content.offset_top = ROW_ICON_RECT.position.y
		content.offset_right = ROW_ICON_RECT.end.x
		content.offset_bottom = ROW_ICON_RECT.end.y
		for n in ["Category", "Title", "Desc", "CountLabel"]: ## dil:yok (düğüm adı)
			var node: CanvasItem = content.get_node_or_null(n) as CanvasItem
			if node:
				node.visible = false
		(content.get_node("Icon") as Control).custom_minimum_size = Vector2(90, 90)
		var sel: Control = card.get_node_or_null("SelectGlow") as Control
		if sel:
			sel.visible = false
		var right_x: float = ROW_SIZE.x - ROW_RIGHT_PAD - 300.0
		_row_label(card, "RowName", Rect2(ROW_TEXT_X, 30, 430, 44), 32, UIKit.C_CREAM, HORIZONTAL_ALIGNMENT_LEFT)
		_row_label(card, "RowValue", Rect2(right_x, 18, 300, 80), 64, ROW_VALUE_COLOR, HORIZONTAL_ALIGNMENT_RIGHT)
		_row_label(card, "RowVerb", Rect2(right_x, 84, 300, 40), 32, ROW_DIM_COLOR, HORIZONTAL_ALIGNMENT_RIGHT)
		var sub := RichTextLabel.new()
		sub.name = "RowSub"
		sub.bbcode_enabled = true
		sub.fit_content = false
		sub.scroll_active = false
		sub.autowrap_mode = TextServer.AUTOWRAP_OFF
		sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_set_desc_font_size(sub, 32)
		card.add_child(sub)
		sub.position = Vector2(ROW_TEXT_X, 82)
		sub.size = Vector2(ROW_SIZE.x - ROW_TEXT_X - ROW_RIGHT_PAD, 44)
		## Tek cümle (madde 433 ek 6): yazı alanının dikey ortasında, gerekirse 2 satır.
		var sbox := VBoxContainer.new()
		sbox.name = "RowSentenceBox"
		sbox.alignment = BoxContainer.ALIGNMENT_CENTER
		sbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(sbox)
		sbox.position = Vector2(ROW_TEXT_X, 0)
		sbox.size = Vector2(ROW_SIZE.x - ROW_TEXT_X - ROW_RIGHT_PAD, ROW_SIZE.y)
		var sen := RichTextLabel.new()
		sen.name = "RowSentence"
		sen.bbcode_enabled = true
		sen.fit_content = true
		sen.scroll_active = false
		sen.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sen.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sen.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_set_desc_font_size(sen, SENTENCE_FONT_SIZE)
		sbox.add_child(sen)


## ---------------------------------------------------------------- TELEFON (kullanıcı seçimi 2026-10-03, prototip "A")
## Masaüstündeki satırlar aynen, satır kutusu TAM 2 kat (804x150 -> 1608x300 = 6x sanat px; yazılar 32 -> 64, keskin) ve
## ekranın boyu kadar; ekran o kadar geniş değilse 1,5 kat. Karıştır sol kenarda, geri sayım sağ kenarda dikey büyük kutular
## (başparmak bölgesi). Evrim kartları kendi ölçeğini _layout_evolution_cards'ta kurar. Masaüstünde hiçbir şey değişmez.
const MobileUIScript := preload("res://scripts/mobile_ui.gd")
const MOBILE_ROW_SEPARATION := 8


func _apply_mobile_layout() -> void:
	if not MobileUIScript.enabled:
		return
	var vp: Viewport = get_viewport()
	var view: Vector2 = vp.get_visible_rect().size
	if not _evo_mode:
		_apply_phone_cards(vp, view)
		return
	var title: Label = get_node_or_null("Title") as Label
	if title:
		title.offset_top = 8.0
		title.offset_bottom = 8.0 + TITLE_SIZE.y
	## Karıştır: sol kenar, zar yazının üstünde.
	var rr: Rect2 = MobileUIScript.choice_side_rect(vp, true, 0, 1, 300.0)
	reroll_button.set_anchors_preset(Control.PRESET_TOP_LEFT)
	reroll_button.position = rr.position
	reroll_button.size = rr.size
	reroll_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	reroll_button.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	reroll_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	reroll_button.add_theme_font_size_override("font_size", 40)
	for state: String in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
		var sb := reroll_button.get_theme_stylebox(state) as StyleBoxTexture
		if sb:
			sb.content_margin_left = 12.0
			sb.content_margin_right = 12.0
			sb.content_margin_top = 40.0
			sb.content_margin_bottom = 24.0
	## Geri sayım: sağ kenar.
	if countdown_panel:
		var cr: Rect2 = MobileUIScript.choice_side_rect(vp, false, 0, 1, 260.0)
		countdown_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
		countdown_panel.position = cr.position
		countdown_panel.size = cr.size
		if waiting_label:
			waiting_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			waiting_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if countdown_label:
			countdown_label.add_theme_font_size_override("font_size", UIKit.FS_TITLE)
			countdown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


## ---------------------------------------------------------------- TELEFON KARTLARI (madde 276; kullanıcı onayı 2026-10-18,
## madde 253 "Seçenek 1"; prototip tools/proto_20261018/mobil_proto.gd S_level): başlık sol üstte "SEVİYE N!", üç DİKEY kart yan
## yana (640x600 tuval px: nadirlik renkli kenar + şerit, büyük stat simgesi, değer, stat adı, "Şu an" kutusu; kartın kendisi
## düğme - tek dokunuş), Karıştır sol altta, geri sayım sağ üstte. "DOKUN = SEÇ" ve açıklama cümlesi yok. Prototipteki "YASAKLA"
## oyunda olmayan bir mekanik - eklenmedi. "Şu an" = HudStatPanel.values_for (oyuncunun o anki değeri; tahmini "-> yeni" yok).
## Renkler: Gece Sıvası (B) levha + oyunun nadirlik renk ailesi (gri / mavi / mor / kırmızı). Evrim kartları eski telefon yolunda.
const HudStatPanelScript := preload("res://scripts/hud_stat_panel.gd")
const ChestMenuScript := preload("res://scripts/chest_menu.gd") ## telefon üst koyulaşma şeridi (top_fade) ortak
const PH_CARD := Vector2(640, 600)
const PH_CARD_GAP := 64.0
const PH_CARD_TOP := 226.0
const PH_SIDE := 96.0 ## başlık / Karıştır sol kenar payı (prototip SX)
const PH_DIM := Color(HT.DEEP, 0.66)
const HT := preload("res://scripts/hud_theme.gd") ## tek arayüz paleti (stil rehberi, madde 403)
const PH_PANEL := HT.WIN_PANEL2
const PH_INSET := HT.WIN_INSET
const PH_LINE := HT.WIN_LINE
const PH_TEXT := HT.TEXT
const PH_DIM_TEXT := HT.DIM
const PH_ACCENT := HT.ACCENT
const PH_GOOD := HT.GOOD
const PH_TIER := [Color("#9ea4ad"), Color("#5f8fe0"), Color("#a070dc"), Color("#e0604c")]
const PH_TIER_NAMES := ["SIRADAN", "NADİR", "EPİK", "EFSANEVİ"]
var _phone_cards: bool = false


static func _ph_box(fill: Color, border: Color, bw: int, rad: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fill
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(rad)
	sb.corner_detail = 6
	return sb


func _ph_label(card: Control, n: String, r: Rect2, fs: int, c: Color, align: HorizontalAlignment) -> Label:
	var lbl: Label = card.get_node_or_null(n) as Label
	if lbl == null:
		lbl = Label.new()
		lbl.name = n
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(lbl)
	lbl.horizontal_alignment = align
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	lbl.clip_text = true
	UIKit.style_label(lbl, fs, c, 0)
	lbl.position = r.position
	lbl.size = r.size
	## _row_label boyutu ertelenmiş de yazar (bkz. orası) - bizimki ondan SONRA çalışsın diye yine ertelenmiş.
	lbl.set_deferred("size", r.size)
	return lbl


func _apply_phone_cards(vp: Viewport, view: Vector2) -> void:
	_phone_cards = true
	var safe: Rect2 = MobileUIScript.safe_margins(vp)
	var dim: ColorRect = get_node_or_null("Dim") as ColorRect
	if dim:
		dim.color = PH_DIM
		var fade: TextureRect = ChestMenuScript.top_fade(view.x)
		add_child(fade)
		move_child(fade, dim.get_index() + 1)
	var title: Label = get_node_or_null("Title") as Label
	if title:
		title.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
		UIKit.style_label(title, 96, PH_ACCENT, 6)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		title.set_anchors_preset(Control.PRESET_TOP_LEFT)
		title.position = Vector2(safe.position.x + PH_SIDE, 20.0)
		title.size = Vector2(900, 104)
		var player: Node = get_tree().get_first_node_in_group("player")
		title.text = (tr("SEVİYE %d!") % int(player.get("level"))) if player and "level" in player else "SEVİYE ATLADIN!"
	var rows: Control = get_node_or_null("Rows") as Control
	var holder := Control.new()
	holder.name = "PhoneCards"
	holder.theme = UIKit.theme()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(holder)
	if rows:
		move_child(holder, rows.get_index())
		rows.visible = false
	var x0: float = roundf((view.x - (PH_CARD.x * 3.0 + PH_CARD_GAP * 2.0)) * 0.5)
	var top: float = roundf(PH_CARD_TOP + maxf(0.0, (view.y - 1080.0) * 0.5))
	for i in cards.size():
		var card: Button = cards[i]
		if not is_instance_valid(card):
			continue
		card.reparent(holder, false)
		card.custom_minimum_size = PH_CARD
		card.position = Vector2(x0 + i * (PH_CARD.x + PH_CARD_GAP), top)
		card.size = PH_CARD
		card.clip_contents = false
		card.remove_meta("glow_texture") ## dikey kartın varsayılan halesi (satır halesi değil)
		card.set_meta("glow_card_size", PH_CARD)
		var frame: CanvasItem = card.get_node_or_null("Frame") as CanvasItem
		if frame:
			frame.visible = false
		for nm: String in ["PhBg", "PhBand"]:
			if card.get_node_or_null(nm) == null:
				var pn := Panel.new()
				pn.name = nm
				pn.mouse_filter = Control.MOUSE_FILTER_IGNORE
				card.add_child(pn)
				card.move_child(pn, 0 if nm == "PhBg" else 1)
		var bg: Panel = card.get_node("PhBg") as Panel
		bg.position = Vector2.ZERO
		bg.size = PH_CARD
		var band: Panel = card.get_node("PhBand") as Panel
		band.position = Vector2(4, 4)
		band.size = Vector2(PH_CARD.x - 8.0, 72.0)
		var content: Control = card.get_node("Content") as Control
		content.offset_left = PH_CARD.x * 0.5 - 96.0
		content.offset_top = 96.0
		content.offset_right = PH_CARD.x * 0.5 + 96.0
		content.offset_bottom = 288.0
		(content.get_node("Icon") as Control).custom_minimum_size = Vector2(192, 192)
		_ph_label(card, "PhTier", Rect2(0, 4, PH_CARD.x, 72), 48, PH_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
		_ph_label(card, "PhCount", Rect2(PH_CARD.x - 136.0, 4, 112, 72), 32, PH_DIM_TEXT, HORIZONTAL_ALIGNMENT_RIGHT)
		_ph_label(card, "RowValue", Rect2(0, 296, PH_CARD.x, 112), 112, PH_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
		_ph_label(card, "RowName", Rect2(0, 416, PH_CARD.x, 64), 64, PH_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
		if card.get_node_or_null("PhNowBox") == null:
			var nb := Panel.new()
			nb.name = "PhNowBox"
			nb.mouse_filter = Control.MOUSE_FILTER_IGNORE
			nb.add_theme_stylebox_override("panel", _ph_box(Color(PH_INSET, 0.85), PH_LINE, 2, 12))
			card.add_child(nb)
		var nbox: Panel = card.get_node("PhNowBox") as Panel
		nbox.position = Vector2(40, 500)
		nbox.size = Vector2(PH_CARD.x - 80.0, 64)
		_ph_label(card, "PhNow", Rect2(40, 500, PH_CARD.x - 80.0, 64), 48, PH_GOOD, HORIZONTAL_ALIGNMENT_CENTER)
		for hide: String in ["RowVerb", "RowSub"]:
			var h: CanvasItem = card.get_node_or_null(hide) as CanvasItem
			if h:
				h.visible = false
	## Karıştır: sol alt (başparmak); gerçek bedel (altın / ücretsiz) - prototipteki "2 hak" oyunda yok.
	reroll_button.set_anchors_preset(Control.PRESET_TOP_LEFT)
	## Alttaki tek düğme: kartların ekseninde ortalı (kullanıcı 2026-10-19: "asimetrilikler ... varsa düzelt" - sol altta tek başına
	## kalıyordu; prototipteki sağ alt YASAKLA oyunda yok).
	reroll_button.size = Vector2(500, 136)
	reroll_button.position = Vector2(roundf(safe.position.x + (view.x - safe.position.x - safe.size.x - 500.0) * 0.5),
			view.y - safe.size.y - 164.0)
	reroll_button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	reroll_button.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
	reroll_button.autowrap_mode = TextServer.AUTOWRAP_OFF
	reroll_button.add_theme_font_size_override("font_size", 48)
	reroll_button.expand_icon = true
	reroll_button.add_theme_constant_override("icon_max_width", 66) ## zar 33 px -> 2x
	for state: String in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
		var sb := reroll_button.get_theme_stylebox(state) as StyleBoxTexture
		if sb:
			sb.content_margin_left = 40.0
			sb.content_margin_right = 24.0
			sb.content_margin_top = 0.0
			sb.content_margin_bottom = 0.0
	## Geri sayım (çok oyunculu): sağ üst, Gece Sıvası levhası.
	if countdown_panel:
		countdown_panel.add_theme_stylebox_override("panel", _ph_box(Color(PH_PANEL, 0.94), PH_LINE, 3, 14))
		countdown_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
		countdown_panel.size = Vector2(420, 120)
		countdown_panel.position = Vector2(view.x - safe.size.x - PH_SIDE - 420.0, 24.0)
		if countdown_label:
			UIKit.style_label(countdown_label, 64, PH_ACCENT, 0)
			countdown_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if waiting_label:
			UIKit.style_label(waiting_label, 32, PH_DIM_TEXT, 0)
			waiting_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			waiting_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER


## Telefon kartının yazıları + nadirlik rengi (her çekilişte; _fill_row'dan).
func _fill_phone_card(card: Button, upgrade: Dictionary, tier: int, count: int) -> void:
	var t: int = clampi(tier, 1, 4) - 1
	var tc: Color = PH_TIER[t]
	var light: Color = tc.lightened(0.25)
	(card.get_node("PhBg") as Panel).add_theme_stylebox_override("panel", _ph_box(Color(PH_PANEL, 0.97), tc, 4, 18))
	(card.get_node("PhBand") as Panel).add_theme_stylebox_override("panel", _ph_box(Color(tc, 0.3), Color(0, 0, 0, 0), 0, 14))
	var tier_lbl: Label = card.get_node("PhTier") as Label
	tier_lbl.text = PH_TIER_NAMES[t]
	tier_lbl.add_theme_color_override("font_color", light)
	(card.get_node("PhCount") as Label).text = ("x%d" % count) if count > 0 else ""
	(card.get_node("RowName") as Label).add_theme_color_override("font_color", light if t > 0 else PH_TEXT)
	var now: String = ""
	var player: Node = get_tree().get_first_node_in_group("player")
	if player:
		var id: String = str(upgrade["id"])
		if id == "max_health" and "max_health" in player:
			now = str(int(round(float(player.get("max_health")))))
		else:
			now = str(HudStatPanelScript.values_for(player).get(id, ""))
	## Telefonda RowVerb gizli: bedel "Şu an" kutusunda (madde 367 özel kartlar, madde 379 düz kartlar da).
	var shows_cost: bool = LevelSpecialCardsScript.has_cost(str(upgrade["id"]))
	if shows_cost:
		now = LevelSpecialCardsScript.cost_text(str(upgrade["id"]), tier)
	var has_now: bool = now != "" and now != "-"
	(card.get_node("PhNowBox") as CanvasItem).visible = has_now
	var now_lbl: Label = card.get_node("PhNow") as Label
	now_lbl.visible = has_now
	now_lbl.text = now if shows_cost else tr("Şu an") + "  " + Loc.pct(now)


## PC'de level atlama satırları ve evrim kartları %15 küçük - kullanıcı isteği (2026-10-03): "pcde level atlama kartlarını
## %15 küçültmeni istiyorum". Telefonla AYNI yöntem (kutu ölçeği, bkz. _apply_mobile_layout 2x/1.5x); telefon kendi ölçeğini
## kurduğu için orada uygulanmaz. Kutu yatayda ortalı ve dikey merkezi yerinde kalır (karıştır düğmesi oynamaz).
const DESKTOP_CARD_SCALE := 0.85


func _apply_desktop_scale(box: Control) -> void:
	if MobileUIScript.enabled or box == null:
		return
	var w: float = box.offset_right - box.offset_left
	var h: float = box.offset_bottom - box.offset_top
	box.offset_left = -roundf(w * DESKTOP_CARD_SCALE * 0.5)
	box.offset_right = box.offset_left + w
	box.offset_top = roundf(box.offset_top + h * (1.0 - DESKTOP_CARD_SCALE) * 0.5)
	box.offset_bottom = box.offset_top + h
	box.scale = Vector2.ONE * DESKTOP_CARD_SCALE


func _row_label(card: Control, lbl_name: String, rect: Rect2, font_size: int, color: Color, align: HorizontalAlignment) -> void:
	var lbl := Label.new()
	lbl.name = lbl_name
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.horizontal_alignment = align
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	UIKit.style_label(lbl, font_size, color, 0)
	card.add_child(lbl)
	lbl.position = rect.position
	## Label ağaca girmeden/ilk karede varsayılan temayla en küçük boyutunu büyük ölçebiliyor - boyut ertelenerek de verilir.
	lbl.size = rect.size
	lbl.set_deferred("size", rect.size)


## Satırın yazıları: ad, "Tier · Kategori · Nx alındı" (tier kısmı tier renginde), sağda değer + fiil.
func _fill_row(card: Button, upgrade: Dictionary, tier: int, count: int) -> void:
	var name_lbl: Label = card.get_node_or_null("RowName") as Label
	if name_lbl == null:
		return
	## _populate_cards eski kart yerleşimi için tier adı etiketini (Content/Title) her çekilişte görünür yapıyor - satırda
	## tier adı alt satırda, bu yüzden burada gizlenir.
	var old_title: CanvasItem = card.get_node_or_null("Content/Title") as CanvasItem
	if old_title:
		old_title.visible = false
	name_lbl.text = upgrade["title"]
	var is_special: bool = bool(upgrade.get("special", false))
	var sub_text: String = "[color=#%s]%s  ·  %s[/color]" % [ROW_TIER_TEXT[clampi(tier, 1, 4) - 1].to_html(false),
		tr(TierSystem.NAMES[tier - 1]), tr(str(upgrade["cat"]))]
	if is_special and str(upgrade.get("gain_label", "")) != "":
		sub_text += "[color=#%s]  ·  %s[/color]" % [ROW_DIM_COLOR.to_html(false), upgrade.get("gain_label", "")]
	if count > 0:
		sub_text += "[color=#%s]  ·  %s[/color]" % [ROW_DIM_COLOR.to_html(false), tr("%dx alındı") % count]
	(card.get_node("RowSub") as RichTextLabel).text = sub_text
	var verb_lbl: Label = card.get_node("RowVerb") as Label
	var vt: Array = _card_value_texts(upgrade, tier)
	(card.get_node("RowValue") as Label).text = vt[0]
	verb_lbl.text = vt[1]
	## özel karttan kalan kırmızı reroll'da sıfırlanır
	verb_lbl.add_theme_color_override("font_color", ROW_COST_COLOR if bool(vt[2]) else ROW_DIM_COLOR)
	var sbox: Control = card.get_node_or_null("RowSentenceBox") as Control
	if sbox:
		var on: bool = not _phone_cards
		## Madde 456: kart sütunu (COMPACT_CARD_COLUMN) kartı kendi yüzüyle çizer - satır cümlesi / satır yazıları görünmez kalmalı
		## (eskiden bu satır sütunun gizlediği RowSentenceBox'ı yeniden açıp kart yüzünün üstüne yazdırıyordu).
		var column: bool = _market_view != null
		sbox.visible = on and not column
		(sbox.get_node("RowSentence") as RichTextLabel).text = card_sentence(upgrade, tier)
		for n: String in ["RowName", "RowSub", "RowValue", "RowVerb"]:
			var lbl: CanvasItem = card.get_node_or_null(n) as CanvasItem
			if lbl:
				lbl.visible = not on and not column
	if _phone_cards:
		_fill_phone_card(card, upgrade, tier, count)


## ---------------------------------------------------------------- KART CÜMLESİ (madde 433 ek 6)
## Kullanıcı 2026-11-06: "level atlama kartlarında şöyle yazsın: 'Kritik hasarın %5 artar'; dezavantajlılarda 'Saldırı gücün 10 artar ancak canın
## 20 azalır'; statlar renklendirmelerle uyumlu; başka bir şey yazmasın". Masaüstü satırında YALNIZ bu cümle (başlık / kademe / kategori / alınma
## sayısı / büyük sayı gizli). Kazanç (stat + miktar) GOOD yeşil, bedel BAD kırmızı, "artar / ancak / azalır" krem.
const SENTENCE_FONT_SIZE := 32
## Statın "senin ..." hâli (küçük harf; cümle başında büyür). Anahtar: düz kart id'si YA DA level_special_cards.gd STATS anahtarı.
const SENTENCE_STAT := {
	"speed": "hareket hızın", "max_health": "canın", "damage": "saldırı gücün", "fire_rate": "saldırı hızın",
	"health_regen": "can yenilenmen", "crit_chance": "kritik oranın", "crit_damage": "kritik hasarın", "exp_gain": "tecrübe kazanımın",
	"luck": "şansın", "dodge": "sıvışma şansın", "shield_amount": "mana kalkanın", "cooldown_reduction": "yetenek bekleme sürelerin",
	"lifesteal": "can çalman", "shield_regen": "kalkan yenilenmen", "heal_power": "iyileştirme gücün",
	"shield": "mana kalkanın",
}


static func _tr_cap(t: String) -> String:
	if t == "":
		return t
	var f: String = t.substr(0, 1)
	var up: String = "İ" if f == "i" else ("I" if f == "ı" else f.to_upper())
	return up + t.substr(1)


## Dil desteği (madde 446): kelime sırası dile göre değişir -> kalıp çevrilir ("{stat} {amount} artar" -> "{stat} increases by {amount}").
## Yer tutucular statın rengiyle, kalıbın geri kalanı kremle boyanır. Cümle başı büyük harf: kalıp {stat} ile başlıyorsa stat, yoksa kalıbın ilk harfi.
static func _sentence_part(phrase: String, amount: String, col: Color, decrease: bool, first: bool) -> String:
	var tpl: String = Loc.t("{stat} {amount} azalır") if decrease else Loc.t("{stat} {amount} artar")
	if first:
		if tpl.begins_with("{stat}"):
			phrase = _tr_cap(phrase)
		elif not tpl.begins_with("{"):
			tpl = _tr_cap(tpl)
	var cream: String = UIKit.C_CREAM.to_html(false)
	var c: String = col.to_html(false)
	var out: String = ""
	var rest: String = tpl
	while rest != "":
		var i: int = rest.find("{")
		var j: int = rest.find("}", i) if i >= 0 else -1
		if i < 0 or j < 0:
			out += "[color=#%s]%s[/color]" % [cream, rest]
			break
		if i > 0:
			out += "[color=#%s]%s[/color]" % [cream, rest.substr(0, i)]
		out += "[color=#%s]%s[/color]" % [c, phrase if rest.substr(i + 1, j - i - 1) == "stat" else amount]
		rest = rest.substr(j + 1)
	return out


## Kartın tek cümlesi (BBCode). Miktarlar kartta uygulananla aynı kaynaktan (_card_value_texts / LevelSpecialCards).
func card_sentence(upgrade: Dictionary, tier: int) -> String:
	var id: String = str(upgrade["id"])
	var special: bool = bool(upgrade.get("special", false))
	var gain_key: String = LevelSpecialCardsScript.gain_stat(id) if special else id
	var amount: String = ""
	if special:
		amount = LevelSpecialCardsScript.format_amount(gain_key, LevelSpecialCardsScript.gain_value(id, tier))
	else:
		amount = str(_card_value_texts(upgrade, tier)[0]).lstrip("+-")
	var phrase: String = tr(str(SENTENCE_STAT.get(gain_key, ""))) if SENTENCE_STAT.has(gain_key) else tr(str(upgrade["title"])).to_lower()
	var t: String = _sentence_part(phrase, amount, HT.GOOD, id == "cooldown_reduction", true)
	var cs: String = LevelSpecialCardsScript.cost_stat(id)
	if cs != "":
		var camt: String = LevelSpecialCardsScript.format_amount(cs, LevelSpecialCardsScript.cost_value(id, tier))
		t += " [color=#%s]%s[/color] " % [UIKit.C_CREAM.to_html(false), tr("ancak")]
		t += _sentence_part(tr(str(SENTENCE_STAT[cs])) if SENTENCE_STAT.has(cs) else LevelSpecialCardsScript.stat_label(cs).to_lower(), camt, HT.BAD, true, false)
	return t


## Kartın büyük sayısı + alt satırı: [değer, alt satır, alt satır bedel mi (kırmızımsı)]. Satır, telefon ve pazar yerleşimi ortak.
## Madde 367: özel kartta büyük sayı = kazanç, alt satır = bedel (takas) ya da kısıt (silah türü). Madde 398: düz stat kartları bedelsiz
## ("artar/azalır", kırmızı değil); PLAIN_COSTS'a bedel eklenen düz kartın alt satırı bedel olur (madde 379).
func _card_value_texts(upgrade: Dictionary, tier: int) -> Array:
	var id: String = str(upgrade["id"])
	if bool(upgrade.get("special", false)):
		return [LevelSpecialCardsScript.gain_text(id, tier), LevelSpecialCardsScript.verb_text(id, tier), LevelSpecialCardsScript.has_cost(id)]
	var is_cdr: bool = id == "cooldown_reduction"
	var clean_val: String = _scaled_desc_value(upgrade["desc"] as String, tier, id).replace("+", "").replace("-", "")
	var value: String = Loc.pct(("-" if is_cdr else "+") + clean_val) ## İngilizcede "+4%" (madde 446)
	if LevelSpecialCardsScript.has_cost(id):
		return [value, LevelSpecialCardsScript.cost_text(id, tier), true]
	return [value, tr("azalır") if is_cdr else tr("artar"), false]


func _card_desc(card: Node) -> RichTextLabel:
	var d: Node = card.get_node_or_null("Plaque/Desc")
	return (d if d else card.get_node("Content/Desc")) as RichTextLabel


func _card_count(card: Node) -> Label:
	var c: Node = card.get_node_or_null("Plaque/CountLabel")
	return (c if c else card.get_node("Content/CountLabel")) as Label


static func _set_desc_font_size(desc: RichTextLabel, font_size: int) -> void:
	for key in ["normal_font_size", "bold_font_size", "italics_font_size", "bold_italics_font_size"]:
		desc.add_theme_font_size_override(key, font_size)


## Levhaya sığmayan (çok satıra kırılan) açıklamayı CARD_DESCRIPTION_MIN_FONT_SIZE'a kadar küçültür (yerleşimden sonra çağrılır).
func _fit_plaque_desc() -> void:
	if not is_inside_tree():
		return
	for card: Button in cards:
		if not is_instance_valid(card):
			continue
		var desc: RichTextLabel = _card_desc(card)
		var room: float = TierCardFx.PLAQUE_INNER_RECT.size.y - 30.0
		var fs: int = CARD_DESCRIPTION_FONT_SIZE
		_set_desc_font_size(desc, fs)
		while fs > CARD_DESCRIPTION_MIN_FONT_SIZE and float(desc.get_content_height()) > room:
			fs -= 8
			_set_desc_font_size(desc, fs)


func _ensure_fx_layer() -> Control:
	if is_instance_valid(_fx_layer):
		return _fx_layer
	_fx_layer = Control.new()
	_fx_layer.name = "PickFx"
	_fx_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fx_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fx_layer)
	return _fx_layer


## Yetenek hover ipucundaki (bkz. skill_icon.gd _format_lol_style) İLE AYNI
## fikir: her statın adı kendi anlamını çağrıştıran bir renkte gösterilir
## (kullanıcı isteği: "can yazdığında can rengi yeşil görünüyor ya onun
## gibi") - böylece kartlar tek bakışta hangi kategoriye ait olduğunu
## belli eder. Sayı değeri her zaman altın turuncusuyla (#ffaa00) vurgulanır.
## 2026-09-24: renkler parşömen üstünde okunan koyu "mürekkep" tonlarına çekildi (eski neon tonlar bej kartta kayboluyordu) -
## TEK kaynak UIKit.INK (yetenek ipuçları da aynı tonları kullanır).
const STAT_TITLE_COLORS := {
	"speed": UIKit.INK["speed"],
	"max_health": UIKit.INK["health"],
	"damage": UIKit.INK["damage"],
	"fire_rate": UIKit.INK["attack_speed"],
	"health_regen": UIKit.INK["health"],
	"crit_chance": UIKit.INK["crit"],
	"crit_damage": UIKit.INK["damage"],
	"pickup_range": UIKit.INK["speed"],
	"shield_pen_percent": UIKit.INK["shield_pen"],
	"exp_gain": UIKit.INK["exp"],
	"luck": UIKit.INK["luck"],
	"range": UIKit.INK["range"],
	"dodge": UIKit.INK["health"],
	"shield_amount": UIKit.INK["shield"],
	"cooldown_reduction": UIKit.INK["cooldown"],
	"shield_protection": UIKit.INK["shield"],
	"shield_regen": UIKit.INK["shield"],
	"heal_power": UIKit.INK["health"],
}

## Kartta gösterilen sayı, upgrade["desc"]'teki (tier 1) ham sayının tier
## katı kadar büyütülmüş hali - gerçek uygulanan değerle (bkz. player.gd
## apply_upgrade tier_mult) birebir eşleşmesi için AYNI "taban × tier"
## mantığı burada da tekrarlanıyor (ikisi de tek bir kaynaktan - upgrade["desc"]
## ve tier parametresinden - türediği için asla sapamaz).
func _scaled_desc_value(raw_desc: String, tier: int, id: String = "") -> String:
	var sign_str: String = "+"
	var rest: String = raw_desc
	if rest.begins_with("+") or rest.begins_with("-"):
		sign_str = rest.substr(0, 1)
		rest = rest.substr(1)
	var is_percent: bool = rest.begins_with("%")
	if is_percent:
		rest = rest.substr(1)
	## DÜZELTME (kullanıcı isteği: "level atlama kartlarının her tier başına
	## artışını %30 yapalım") - bkz. player.gd apply_upgrade()'teki BİREBİR
	## AYNI formül (tier_mult) - ikisi de tier1=×1.0, tier2=×1.3, tier3=×1.6,
	## tier4=×1.9 versin diye TEK kaynaktan (raw_desc ve tier) türüyor, asla
	## sapamaz.
	## SONRAKİ DÜZELTME (kullanıcı isteği: "Can çalmanı statların 1. kademede
	## 0.3 kademe başına 0.3 arttırarak tekrar düzenle") - "lifesteal" bu
	## paylaşılan tier_mult eğrisinden BİLEREK çıkarıldı (bkz. player.gd
	## apply_upgrade "lifesteal" dalı), burada da AYNI özel dal olmadan
	## gösterilen sayı gerçek uygulanan değerden sapardı.
	## SONRAKİ DÜZELTME (kullanıcı isteği: "can çalma tier 1: %1 ... tier 4:
	## %2.5") - bkz. TierSystem.lifesteal_percent_for_tier (player.gd apply_upgrade
	## ile TEK kaynak). Ayrıca _get_friendly_desc bu fonksiyona eskiden `id`
	## GEÇMİYORDU (yani üstteki özel dal kartta hiç çalışmıyordu, ekranda
	## paylaşılan x1.3 eğrisiyle yanlış sayı görünüyordu) - artık geçiliyor.
	var scaled: float
	if id == "lifesteal":
		scaled = TierSystem.lifesteal_percent_for_tier(tier) * 100.0
	elif id == "max_health":
		scaled = TierSystem.health_card_for_tier(tier) ## 20/35/50/70 - bkz. TierSystem (player.gd ile tek kaynak)
	elif id == "health_regen":
		scaled = TierSystem.regen_card_for_tier(tier) ## 2/4/6/8 - bkz. TierSystem
	elif id == "shield_regen":
		scaled = TierSystem.shield_regen_card_for_tier(tier) ## 0,8/1,2/1,6/2,0 (madde 380)
	elif id == "heal_power":
		scaled = TierSystem.heal_power_card_for_tier(tier) * 100.0 ## %2/3/4/5 (madde 380)
	elif id == "luck":
		scaled = TierSystem.luck_card_for_tier(tier) ## 3/3,9/4,8/5,7 (madde 595; player.gd ile tek kaynak - eskiden kart +1 yazıp 1,5 veriyordu)
	else:
		scaled = rest.to_float() * (1.0 + float(tier - 1) * 0.3)
	var formatted: String
	if is_equal_approx(scaled, round(scaled)):
		formatted = str(int(round(scaled)))
	else:
		formatted = "%.1f" % scaled
	return "%s%s%s%s" % [sign_str, ("%" if is_percent else ""), formatted, ("/" + TranslationServer.translate("sn")) if id == "shield_regen" else ""] ## birim dile göre (madde 446)


func _get_friendly_desc(upgrade: Dictionary, tier: int) -> String:
	if bool(upgrade.get("special", false)):
		## Madde 367 (özel kart): ad / büyük kazanç / altta kazanılan stat + bedel (eski plaka düzeni; satır düzeninde RowValue/RowVerb kullanılır).
		var sid: String = str(upgrade["id"])
		var cost_line: String = LevelSpecialCardsScript.verb_text(sid, tier)
		var cost_col: String = UIKit.INK["damage"] if LevelSpecialCardsScript.has_cost(sid) else UIKit.C_TEXT_DIM.to_html(false)
		return "[color=%s][b]%s[/b][/color]\n[font_size=%d][color=%s]%s[/color][/font_size]\n[font_size=%d][color=%s]%s[/color]\n[color=%s]%s[/color][/font_size]" % [
			UIKit.INK["text"], tr(str(upgrade["title"])), CARD_VALUE_FONT_SIZE, UIKit.INK["value"], LevelSpecialCardsScript.gain_text(sid, tier),
			CARD_COUNT_FONT_SIZE * 2, UIKit.C_TEXT_DIM.to_html(false), upgrade.get("gain_label", ""), cost_col, cost_line]
	var value: String = _scaled_desc_value(upgrade["desc"] as String, tier, str(upgrade["id"]))
	var clean_val: String = Loc.pct(value.replace("+", "").replace("-", ""))
	var title_name: String = tr(upgrade["title"] as String)
	var title_color: String = STAT_TITLE_COLORS.get(upgrade["id"], UIKit.INK["text"])
	var colored_title: String = "[color=%s][b]%s[/b][/color]" % [title_color, title_name]
	## 2026-09-25 savaş kartı: kazanılan değer levhanın en büyük yazısı (m5x7'nin keskin durduğu 64 px) - kart bir bakışta
	## "ne kadar güçlendim" desin; stat adı üstünde kendi renginde, fiil (artar/azalır) değerin altında küçük.
	var colored_val: String = "[font_size=%d][color=%s]%s%s[/color][/font_size]" % [CARD_VALUE_FONT_SIZE, UIKit.INK["value"],
		"-" if upgrade["id"] == "cooldown_reduction" else "+", clean_val]
	var verb: String = tr("azalır") if upgrade["id"] == "cooldown_reduction" else tr("artar")
	var verb_color: String = UIKit.C_TEXT_DIM.to_html(false)
	var plain_id: String = str(upgrade["id"])
	if LevelSpecialCardsScript.has_cost(plain_id):
		## Madde 379: düz kartta "artar" yerine BEDEL satırı (özel kartlarla aynı koyu kırmızı).
		verb = LevelSpecialCardsScript.cost_text(plain_id, tier)
		verb_color = UIKit.INK["damage"]
	return "%s\n%s\n[font_size=%d][color=%s]%s[/color][/font_size]" % [colored_title, colored_val, CARD_COUNT_FONT_SIZE * 2,
		verb_color, verb]


## #48 DÜZELTME (kullanıcı isteği: "Level kartı reroll'u altınla olsun,
## level başına +1 altın"): eskiden reroll koşum başına sabit 2 ücretsiz
## hakla sınırlıydı. Artık SINIRSIZ ama her kullanımda altın harcıyor -
## her takım seviye atlayışında kazanılan +1 altınla (bkz. game_manager.gd
## LEVEL_UP_GOLD_REWARD) biriktirilip kullanılabiliyor.
## DÜZELTME (kullanıcı isteği 2026-09-24 denge turu: "oyunun ekonomisine bağlı olarak karıştırma fiyatı düşük
## pahalılıkta başlayıp rolladıkça fiyatı yükselsin") - eskiden sabit 5 altın/sınırsız: altını olan Efsanevi kart
## bulana kadar çevirebiliyordu. Artık:
##   fiyat = 3 altın tabanlı, Kademe/zamanla büyüyen ve her karıştırmada artan (3, 6, 9, 12 ...) formül - formülün
##   TEK kaynağı merchant_shop_screen.gd reroll_cost (seyyar satıcının karıştırması da aynısını kullanır).
## Her seviye atlayışında ekran yeniden oluşturulduğu için sayaç kendiliğinden sıfırlanır.
const MerchantShopScript := preload("res://scripts/merchant_shop_screen.gd")
var _rerolls_this_screen: int = 0
## Kalıcı "Ücretsiz Karıştırma" geliştirmesi KART BAŞINA geçerli: bu ekranda harcanan bedava karıştırma. Ekran her level atlamada
## yeniden oluşturulduğu için sayaç her kartta sıfırdan başlar (eskiden hak koşu boyunca tek seferdi, GameManager.free_rerolls_left).
var _free_rerolls_used: int = 0
## EVRİM kartları (5 levelde bir; 2026-11-13, kullanıcı: "oyun başına en fazla 2" - normal level kartları DEĞİL): hak KOŞU BAŞINA,
## havuz GameManager.free_evo_rerolls_left'te (1 + kalıcı "Evrim Karıştırma" geliştirmesi). Altınla karıştırma YOK, hak bitince düğme pasif.
## Karıştırmalarda daha önce gösterilen evrimler (_shown_evo_ids) havuz yettiği sürece tekrar gelmez.
var _shown_evo_ids: Array = []


func _free_rerolls_left() -> int:
	if _evo_mode:
		return maxi(GameManager.free_evo_rerolls_left, 0)
	return maxi(GameManager.free_rerolls_per_card - _free_rerolls_used, 0)


func _reroll_cost() -> int:
	return int(round(float(MerchantShopScript.reroll_cost(_rerolls_this_screen)) * GameManager.reroll_cost_mult)) ## Kumarbaz (madde 888)

## Kullanıcı seçimi (2026-09-25, prototip "Karıştır 2 - Altın Kenarlı + Zar"; eskiden kitin ahşap butonu): koyu gövde +
## altın kenarlı 9-slice buton (tools/gen_menu_kit.py levelup_reroll: 10x10 sanat px, pay 3 sanat px = 9 px), solda piksel
## zar (levelup_die, 33 px), krem yazı "Yeniden Karıştır (N altın)". Altın yetmezse gri kenarlı pasif doku + sönük yazı/zar.
## Prototipteki yerinde: satırların altında y 800..860 (1080p); geri sayım paneli (çok oyunculu) onun altına kaydı.
const REROLL_TEXTURES := {
	"normal": preload("res://assets/ui/game/levelup_reroll_normal.png"),
	"hover": preload("res://assets/ui/game/levelup_reroll_hover.png"),
	"pressed": preload("res://assets/ui/game/levelup_reroll_pressed.png"),
	"disabled": preload("res://assets/ui/game/levelup_reroll_disabled.png"),
}
const REROLL_DIE := preload("res://assets/ui/game/levelup_die.png")
const REROLL_SIZE := Vector2(420, 60)
const REROLL_TOP := 260.0 ## ekran ortasına göre


func _apply_reroll_button_style() -> void:
	for state: String in ["normal", "hover", "pressed", "disabled", "hover_pressed"]:
		var sb := StyleBoxTexture.new()
		sb.texture = REROLL_TEXTURES["pressed" if state == "hover_pressed" else state]
		sb.set_texture_margin_all(9.0)
		## Zar sol kenardan 26 px içeride (prototipte zarın merkezi x+42), yazı kalan alanda ortalı.
		sb.content_margin_left = 26.0
		sb.content_margin_right = 16.0
		sb.content_margin_top = 0.0
		sb.content_margin_bottom = 0.0
		reroll_button.add_theme_stylebox_override(state, sb)
	reroll_button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	reroll_button.icon = REROLL_DIE
	reroll_button.icon_alignment = HORIZONTAL_ALIGNMENT_LEFT
	reroll_button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	reroll_button.expand_icon = false
	reroll_button.add_theme_font_size_override("font_size", UIKit.FS_BODY)
	for c: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		reroll_button.add_theme_color_override(c, UIKit.C_CREAM)
	reroll_button.add_theme_color_override("font_disabled_color", Color(UIKit.C_CREAM, 0.45))
	reroll_button.add_theme_color_override("icon_disabled_color", Color(1, 1, 1, 0.45))
	reroll_button.add_theme_color_override("font_outline_color", UIKit.C_OUTLINE)
	reroll_button.add_theme_constant_override("outline_size", 4)
	reroll_button.offset_left = -REROLL_SIZE.x * 0.5
	reroll_button.offset_right = REROLL_SIZE.x * 0.5
	reroll_button.offset_top = REROLL_TOP
	reroll_button.offset_bottom = REROLL_TOP + REROLL_SIZE.y


## "SEVİYE ATLADIN!" başlığı - kullanıcı seçimi (2026-09-25, prototip "Başlık 4 - Işıltılı Yazı"; eskiden kitin kurdelesi):
## krem yazının arkasında 3 basamaklı altın ışık + 4 piksel kıvılcım (tools/gen_menu_kit.py levelup_title_glow, 224x32 sanat
## px = 672x96, esnetilmez - Label tam doku boyunda). Yazı 64 px krem, koyu kontur (prototipteki 2 px piksel kontur).
const TITLE_GLOW := preload("res://assets/ui/game/levelup_title_glow.png")
const TITLE_SIZE := Vector2(672, 96)
const TITLE_TOP := 22.0 ## ekranın üstünden (prototipte dış basamak y 28..112)


## Level atlama ekranı - oyun içi bej kit (bkz. UIKit): sıcak karartma, kurdele başlık, kartlarda koyu yazı (kart
## çerçeveleri TierSystem.FRAME_TEXTURES), kit penceresinde geri sayım, altın seçim parıltısı. CanvasLayer temayı
## çocuklarına aktarmadığı için tema her üst düzey Control'e ayrı verilir. .tscn'ye dokunulmadı (açık editör eski hâli
## üstüne yazabilir) - görünüm tamamen buradan.
func _apply_kit_style() -> void:
	var game_theme: Theme = UIKit.theme()
	var dim: ColorRect = get_node_or_null("Dim") as ColorRect
	if dim:
		dim.color = Color(0.12, 0.07, 0.03, 0.55)
	var title: Label = get_node_or_null("Title") as Label
	if title:
		title.theme = game_theme
		var glow_sb := StyleBoxTexture.new()
		glow_sb.texture = TITLE_GLOW
		title.add_theme_stylebox_override("normal", glow_sb)
		UIKit.style_label(title, UIKit.FS_BIG, UIKit.C_CREAM, 6)
		title.remove_theme_color_override("font_shadow_color")
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		title.autowrap_mode = TextServer.AUTOWRAP_OFF
		title.offset_left = -TITLE_SIZE.x * 0.5
		title.offset_right = TITLE_SIZE.x * 0.5
		title.offset_top = TITLE_TOP
		title.offset_bottom = TITLE_TOP + TITLE_SIZE.y
	var container: Control = get_node_or_null("CardsContainer") as Control
	if container:
		container.theme = game_theme
	for card: Button in cards:
		var glow: Panel = card.get_node_or_null("SelectGlow") as Panel
		if glow:
			var gs := StyleBoxFlat.new()
			gs.bg_color = Color(0, 0, 0, 0)
			gs.set_border_width_all(6)
			gs.border_color = Color("#eab748")
			gs.set_corner_radius_all(18)
			gs.shadow_color = Color(0.92, 0.72, 0.28, 0.5)
			gs.shadow_size = 10
			glow.add_theme_stylebox_override("panel", gs)
		var count_label: Label = _card_count(card)
		if count_label:
			count_label.add_theme_color_override("font_color", UIKit.C_TEXT_DIM)
		var desc: RichTextLabel = _card_desc(card)
		if desc:
			desc.add_theme_color_override("default_color", UIKit.C_TEXT)
	reroll_button.theme = game_theme
	if countdown_panel:
		countdown_panel.theme = game_theme
		countdown_panel.add_theme_stylebox_override("panel", UIKit.panel_style("window_tight"))
		countdown_panel.offset_top = REROLL_TOP + REROLL_SIZE.y + 12.0
		countdown_panel.offset_bottom = REROLL_TOP + REROLL_SIZE.y + 86.0
	if waiting_label:
		waiting_label.add_theme_color_override("font_color", UIKit.C_TEXT)
	if countdown_label:
		countdown_label.add_theme_color_override("font_color", UIKit.C_GOLD)


func _refresh_reroll_button() -> void:
	## Kalıcı "Ücretsiz Karıştırma" geliştirmesi (Ruh Mağazası): her level atlama kartında bir kez bedava.
	## Madde 456: kart sütununda da satırlarınki gibi "Yeniden Karıştır (...)" (eski "KARIŞTIR · ..." - "·" ayırıcı yapay zekâ tadı listesinde).
	if _evo_mode:
		## Kalan hak sayısı sonda (" x2"): msgid'ler değişmesin diye mevcut metin tr() ile alınıp sayı eklenir.
		reroll_button.text = "%s x%d" % [tr("Karıştır\nÜCRETSİZ" if MobileUIScript.enabled else "Yeniden Karıştır (ÜCRETSİZ)"),
			_free_rerolls_left()]
		reroll_button.disabled = _has_chosen or _free_rerolls_left() <= 0 or not _evo_reroll_possible()
		return
	if _free_rerolls_left() > 0:
		reroll_button.text = "Karıştır\nÜCRETSİZ" if MobileUIScript.enabled else "Yeniden Karıştır (ÜCRETSİZ)"
		reroll_button.disabled = _has_chosen
		return
	var cost: int = _reroll_cost()
	reroll_button.text = tr("Karıştır\n%d altın" if MobileUIScript.enabled else "Yeniden Karıştır (%d altın)") % cost
	reroll_button.disabled = GameManager.gold < cost or _has_chosen


## Evrim havuzunda şu an gösterilenlerden başka evrim var mı (yoksa karıştırmak aynı kartları getirir, hak harcanmasın).
func _evo_reroll_possible() -> bool:
	var player := get_tree().get_first_node_in_group("player")
	if player == null or not ("skill_evolutions" in player):
		return false
	var shown: Array = _evo_offers.map(func(e: Dictionary) -> String: return str(e["id"]))
	return SkillEvolutions.available(GameManager.selected_char_id, player.skill_evolutions, screen_level).any(
		func(e: Dictionary) -> bool: return not shown.has(str(e["id"])))


## Evrim kartlarını yeniden çeker: önce hiç gösterilmemişler, havuz yetmezse eskiler (karışık sırayla).
func _reroll_evolution_offers() -> void:
	var player := get_tree().get_first_node_in_group("player")
	if player == null or not ("skill_evolutions" in player):
		return
	for e: Dictionary in _evo_offers:
		if not _shown_evo_ids.has(str(e["id"])):
			_shown_evo_ids.append(str(e["id"]))
	var pool: Array = SkillEvolutions.available(GameManager.selected_char_id, player.skill_evolutions, screen_level)
	pool.shuffle()
	var fresh: Array = pool.filter(func(e: Dictionary) -> bool: return not _shown_evo_ids.has(str(e["id"])))
	var stale: Array = pool.filter(func(e: Dictionary) -> bool: return _shown_evo_ids.has(str(e["id"])))
	var n: int = _evo_offers.size()
	_evo_offers = (fresh + stale).slice(0, n)


func _on_reroll_pressed() -> void:
	if _has_chosen:
		return
	if _evo_mode:
		if _free_rerolls_left() <= 0 or not _evo_reroll_possible():
			return
		GameManager.free_evo_rerolls_left -= 1
		_reroll_evolution_offers()
		_populate_evolution_rows()
		_refresh_reroll_button()
		_animate_cards_in()
		return
	if _free_rerolls_left() > 0:
		_free_rerolls_used += 1
	else:
		var cost: int = _reroll_cost()
		if GameManager.gold < cost:
			return
		GameManager.spend_shop_gold(cost)
		_rerolls_this_screen += 1
	_populate_cards()
	_refresh_reroll_button()
	_animate_cards_in()


## DÜZELTME (kullanıcı isteği: "bir oyuncu diğerlerinin seçmesini beklemeden
## tüm kartlarını seçebilsin FAKAT hepsini seçtikten sonra bekleme süresi
## başlayacak") - eskiden çok oyunculuda burada ekran AÇIK kalıp (kartlar
## kilitlenip yeşil bir "seçildi" vurgusuyla) tüm oyuncular seçene kadar
## bekleniyordu - bir oyuncunun kendi kuyruğunda başka kartlar olsa bile
## HER kart seçiminde bu bekleme tekrarlanıyordu. Artık singleplayer/
## multiplayer FARK ETMEKSİZİN ekran ANINDA kapanıyor (bkz. main.gd
## _on_upgrade_chosen) - kuyruk bitmediyse bir sonraki kart hemen açılır,
## kuyruk BİTTİYSE main.gd ayrı bir "diğer oyuncular bekleniyor" ekranı
## gösterir (bkz. main.gd _show_level_up_wait_overlay).
##
## Kullanıcı isteği (2026-09-25): "bir kartı seçince parıltı ve ödüllendirici bir ses efekti çıksın ve 1 saniye boyunca kart
## parıldasın sonrasında level kart seçim ekranı kapansın böyle çok ruhsuz." - seçim artık önce TierCardFx.celebrate'i
## (ses + parlama + hale + kıvılcım, TierCardFx.PICK_DURATION = 1 sn) oynatıyor, upgrade_chosen ancak o bitince yayılıyor
## (main.gd ekranı onu alınca kapatır). Bu sürede ağaç zaten duraklatılmış (main.gd _show_level_up_screen) - oyun
## akmıyor; _has_chosen HEMEN true olduğundan ikinci bir tık/1-2-3 tuşu/süre dolumu otomatik seçimi yeniden tetiklemez,
## karıştır butonu da kapanır. Tween bu ekrana bağlı: ekran başka bir sebeple (oyun sıfırlama vb.) serbest kalırsa
## sinyal hiç yayılmaz, eski/yarım bir seçim uygulanmaz.
func _on_card_pressed(id: String, tier: int, card: Button) -> void:
	if _has_chosen:
		return
	## Seçme sesi (madde 533, kullanıcının sesleri; 2026-11-06'da kaldırılan card_pick.wav'ın yerine): level kartı / evrim kartı ayrı.
	## Kökte çalar - ekran seçimden kısa süre sonra kapanır, ses kesilmesin.
	## Masaüstünde kartlar pazar sütunundan seçilir (_market_view -> _market_pick): ses o dalın ÖNÜNDE olmalı, yoksa hiç çalmaz.
	if _evo_mode:
		_play_root_sfx("pick", EVO_PICK_STREAM, EVO_PICK_DB)
	else:
		_play_root_sfx("pick", CARD_PICK_STREAM, CARD_PICK_DB)
	if _market_view:
		_market_pick(id, tier, card)
		return
	_has_chosen = true
	if is_instance_valid(reroll_button):
		reroll_button.disabled = true
	for i in range(cards.size()):
		if _shine_tweens[i] and _shine_tweens[i].is_valid():
			_shine_tweens[i].kill()
		if _card_tweens[i] and _card_tweens[i].is_valid():
			_card_tweens[i].kill()
		var other: Button = cards[i]
		if not is_instance_valid(other):
			continue
		other.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if other == card:
			continue
		## Seçilmeyen kartlar sönüp hafifçe geri çekilir - göz seçilen karta gitsin.
		other.pivot_offset = other.size * 0.5
		var fade := create_tween().set_parallel(true).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		fade.tween_property(other, "modulate", Color(0.55, 0.52, 0.5, 0.35), 0.3)
		if not _evo_box: ## piksel kutu kesirli ölçeklenmez (stil rehberi) - masaüstü evrim kartı yalnız söner
			TierCardFx.set_hover_glow(other, int(_card_tiers[i]), false)
			fade.tween_property(other, "scale", Vector2(0.94, 0.94), 0.3)
	## Açılış animasyonu yarıda kesildiyse (ekran açılır açılmaz 1/2/3'e basıldı) kart tam görünür olsun ve HBox onu asıl
	## yerine geri koysun.
	card.modulate = Color(1, 1, 1, 1)
	var container: Container = card.get_parent() as Container
	if container:
		container.queue_sort()
	## Masaüstü evrim kartı (madde 428 -> 461): hale / kıvılcım yok - seçilen kart büyümüş kalır (fareyle değil tuşla seçildiyse de büyür),
	## diğerleri söner, kısa bekleyip kapanır.
	if _evo_box:
		_evo_grow(card, true)
		var hold: Tween = create_tween()
		hold.tween_interval(EVO_PICK_HOLD)
		hold.tween_callback(_finish_pick.bind(id, tier))
		return
	var frame: TextureRect = card.get_node_or_null("Frame") as TextureRect
	var tw: Tween = TierCardFx.celebrate(self, card, frame, tier, _ensure_fx_layer())
	tw.chain().tween_callback(_finish_pick.bind(id, tier))


## Ekranın kendisini serbest bırakmak main.gd'nin _on_upgrade_chosen'ına bırakılıyor (o zaten _active_level_up_screen'i -
## yani bu sahneyi - queue_free() ediyor).
func _finish_pick(id: String, tier: int) -> void:
	upgrade_chosen.emit(id, tier)


## ================================================================ KART SÜTUNU (madde 388 -> 432)
## Madde 388'de kartlar pazarla aynı ekrandaydı (solda kart, sağda 6 seçenek, DEVAM). Kullanıcı 2026-11-06: menü "karmaşık" ->
## madde 432: bu ekran masaüstünde yalnız kart sütununu ortada gösterir (level_market_view.gd "cards" kipi, madde 396 yüzleri);
## karta tıklamak seçer, kutlama oynar ve ekran kapanır (DEVAM yok). Pazar seviye kuyruğunun sonunda kendi ekranında
## (main.gd _try_open_level_market). Evrim seviyeleri + telefon eski ekranında.
## Kullanıcı 2026-11-06 (madde 433 ek 3): "level kartı seçme kartlarının görünüşünü eski hâline döndür, bunları bozmadan" -> false:
## masaüstünde de pazar öncesi "Yüzen Kapsül" satırları (madde 81; telefon/evrim zaten bunda). Akış AYNI: karta tık -> kutlama ->
## ekran kapanır -> kuyruk bitince pazar (main.gd _try_open_level_market). true = madde 396 "Artı / Eksi" küçük sütun (kod duruyor).
## Kullanıcı 2026-11-08 (madde 456, prototip kart_yumusak "M"): madde 394 C "Artı / Eksi"yi seçti, "envanter gibi kahverengimsi" +
## çerçevesiz simge + başlıksız + büyük çerçeve -> TRUE: masaüstünde kart sütunu (ahşap PAL_WOOD); false = Yüzen Kapsül satırları.
const COMPACT_CARD_COLUMN := true
const LevelMarketView := preload("res://scripts/level_market_view.gd")
var _market_view: Control = null


func _build_market() -> void:
	## (madde 456: mavimsi karartma 0.02/0.02/0.04 kalktı - _apply_kit_style'ın sıcak karartması kalır, envanterle aynı ahşap ton)
	var title_lbl: CanvasItem = get_node_or_null("Title") as CanvasItem
	if title_lbl:
		title_lbl.visible = false ## görünümün kendi "SEVİYE N" başlığı var
	if countdown_panel:
		countdown_panel.visible = false
	var old: CanvasItem = get_node_or_null("Rows") as CanvasItem
	_market_view = LevelMarketView.new()
	_market_view.name = "LevelMarket"
	add_child(_market_view)
	var lvl: int = screen_level if screen_level > 0 else GameManager.team_level
	_market_view.setup_cards(get_tree().get_first_node_in_group("player"), lvl, cards, reroll_button)
	if old:
		old.visible = false


## Pazar sütunundaki kart yüzünün verisi (level_market_view.gd fill_card).
func _market_card_data(upgrade: Dictionary, tier: int, count: int) -> Dictionary:
	var vt: Array = _card_value_texts(upgrade, tier)
	return {"title": upgrade["title"], "cat": upgrade["cat"], "tier": tier, "value": vt[0], "cost": vt[1], "cost_red": vt[2],
		"label": upgrade.get("gain_label", "") if bool(upgrade.get("special", false)) else "", "count": count,
		"icon": str(upgrade.get("icon", upgrade["id"]))}


## Seçim: kart altın kenarda kalır, diğerleri söner, kutlama (ses + hale + kıvılcım) bitince upgrade_chosen -> ekran kapanır.
func _market_pick(id: String, tier: int, card: Button) -> void:
	_has_chosen = true
	if is_instance_valid(reroll_button):
		reroll_button.disabled = true
	for i in range(cards.size()):
		if _shine_tweens[i] and _shine_tweens[i].is_valid():
			_shine_tweens[i].kill()
		if _card_tweens[i] and _card_tweens[i].is_valid():
			_card_tweens[i].kill()
		var other: Button = cards[i]
		if not is_instance_valid(other):
			continue
		other.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if other != card:
			TierCardFx.set_hover_glow(other, int(_card_tiers[i]), false)
	card.modulate = Color(1, 1, 1, 1)
	var container: Container = card.get_parent() as Container
	if container:
		container.queue_sort()
	_market_view.set_chosen(cards.find(card))
	var tw: Tween = TierCardFx.celebrate(self, card, card.get_node_or_null("Frame") as TextureRect, tier, _ensure_fx_layer())
	tw.chain().tween_callback(_finish_pick.bind(id, tier))


## ================================================================ YETENEK EVRİMİ (2026-09-28)
## Kullanıcı isteği: "her 5 levelde bir her karaktere oynadığı karaktere göre 3 kart sunulacak" - 5/10/15... seviyelerde bu
## ekran normal stat kartları YERİNE karakterin Q/E/R evrimlerinden rastgele 3'ünü gösterir (havuz kuralları ve metinler
## scripts/skill_evolutions.gd'de - TEK kaynak). Seçim upgrade_chosen("evo:<id>") ile gider (main.gd _on_upgrade_chosen ->
## player.apply_skill_evolution). Karıştırma YOK (kullanıcı: "pardon reroll olmasın"). Havuzda 3'ten az evrim kaldıysa boş
## kartlar gizlenir; hiç kalmadıysa (ya da karakterin evrimleri henüz yazılmadıysa) normal kartlar çıkar.
## Görünüm (kullanıcı isteği 2026-10-02: "skill evrimlerinin dikey mor kartlardan olmasını istiyorum final versiyonu da
## kırmızı dikey kartlardan olsun (oyunun içindeki efsun kartlarında bulunuyor bu kartlar)"): yatay satırlar yerine efsun
## ekranının dikey kartı (480x720, 4x sanat pikseli) - normal evrim mor (Tier 3), FİNAL kırmızı (Tier 4). Doku, hale ve
## kart içi yerleşim enchant_screen.gd'den okunur (tek kaynak): sol üstte yeteneğin ikonu + tuşu, sağında "EVRİM n/N" /
## "FİNAL EVRİM" ve "Q · Yetenek adı", altta evrim adı + açıklama (sayılar altın).
const SkillEvolutions := preload("res://scripts/skill_evolutions.gd")
const EnchantScreenScript := preload("res://scripts/enchant_screen.gd")
const EVO_TITLE := "YETENEK EVRİMİ!"
const EVO_CARD_GAP := 30
## 2026-10-02: kartlar 480x720 -> 360x540 (bkz. enchant_screen.gd CARD_TEXEL notu) - başlığın altında, geri sayım hemen altlarında.
const EVO_CARD_TOP := -340.0 ## ekran ortasına göre (başlığın altı) - 540 px kart y 200..740
const EVO_COUNTDOWN_TOP := 216.0 ## karıştır butonu evrimde gizli; geri sayım kartların altına iner
const EVO_TEXT_FONT_SIZE := 32
const EVO_TEXT_MIN_FONT_SIZE := 16
const EVO_TIER_REGULAR := 3
const EVO_TIER_FINAL := 4
const EVO_TITLE_COLOR := Color("#fff0d6")
const EVO_LAYER := 42

## main.gd verir (add_child'dan ÖNCE): bu ekranın ait olduğu takım seviyesi; debug menüsü evrim ekranını seviyeden bağımsız açar.
var screen_level: int = 0
var force_evolution: bool = false
var _evo_mode: bool = false
var _evo_offers: Array = []
## Telefonda evrim kartının 3x'e göre ölçeği (bkz. _layout_evolution_cards); masaüstünde 1.
var _k: float = 1.0


func _roll_evolution_offers() -> Array:
	var char_id: int = GameManager.selected_char_id
	if not SkillEvolutions.has_evolutions(char_id):
		return []
	if not force_evolution and not SkillEvolutions.is_evolution_level(screen_level):
		return []
	var player := get_tree().get_first_node_in_group("player")
	if player == null or not ("skill_evolutions" in player):
		return []
	return SkillEvolutions.roll_offer(char_id, player.skill_evolutions, screen_level)


## Kartlar çalışma anında yatay bir kutuya taşınır (.tscn'ye dokunulmaz - açık editör eski hâli üstüne yazabilir); eski
## Content/SelectGlow gizlenir, efsun kartının yazı düğümleri burada kurulur.
func _layout_evolution_cards() -> void:
	if not MobileUIScript.enabled:
		_layout_evolution_boxes()
		return
	var old: Control = get_node_or_null("CardsContainer") as Control
	var n: int = clampi(_evo_offers.size(), 1, cards.size())
	## Telefon: efsun ekranıyla aynı - kart k katı (5/3 -> 600x900), ekranın boyu kadar (bkz. enchant_screen.gd card_rect).
	var gap: float = EnchantScreenScript.MOBILE_CARD_GAP if MobileUIScript.enabled else float(EVO_CARD_GAP)
	_k = MobileUIScript.choice_card_scale(get_viewport(), EnchantScreenScript.CARD_SIZE, 3, gap)
	var card_size: Vector2 = (EnchantScreenScript.CARD_SIZE * _k).round()
	var total_w: float = card_size.x * n + gap * (n - 1)
	var row := HBoxContainer.new()
	row.name = "EvoCards"
	row.theme = UIKit.theme()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", int(gap))
	row.set_anchors_preset(Control.PRESET_CENTER)
	row.offset_left = -total_w * 0.5
	row.offset_right = total_w * 0.5
	row.offset_top = EVO_CARD_TOP
	if _k > 1.0:
		row.offset_top = MobileUIScript.CHOICE_TOP - get_viewport().get_visible_rect().size.y * 0.5
	row.offset_bottom = row.offset_top + card_size.y
	_apply_desktop_scale(row)
	add_child(row)
	if old:
		move_child(row, old.get_index())
		old.visible = false
	if countdown_panel:
		countdown_panel.offset_top = EVO_COUNTDOWN_TOP
		countdown_panel.offset_bottom = EVO_COUNTDOWN_TOP + 74.0
	for card: Button in cards:
		if not is_instance_valid(card):
			continue
		card.reparent(row, false)
		card.custom_minimum_size = card_size
		card.clip_contents = false ## seçim halesi kartın dışına taşar (bkz. TierCardFx.ensure_glow)
		card.set_meta("glow_texture", EnchantScreenScript.GLOW_TEXTURE)
		card.set_meta("glow_card_size", card_size)
		card.set_meta("glow_pad", TierCardFx.GLOW_PAD * _k)
		card.set_meta("glow_colors", EnchantScreenScript.GLOW_COLORS)
		var frame: TextureRect = card.get_node_or_null("Frame") as TextureRect
		if frame:
			frame.offset_right = card_size.x
			frame.offset_bottom = card_size.y
		for n_name in ["Content", "SelectGlow"]: ## dil:yok (düğüm adı)
			var node: CanvasItem = card.get_node_or_null(n_name) as CanvasItem
			if node:
				node.visible = false
		var icon_rect: Rect2 = EnchantScreenScript.card_rect(EnchantScreenScript.ICON_RECT, _k)
		var icon := TextureRect.new()
		icon.name = "EvoIcon"
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		card.add_child(icon)
		icon.position = icon_rect.position
		icon.size = icon_rect.size
		var key_box: float = 32.0 * _k
		_row_label(card, "EvoKey", Rect2(icon_rect.end - Vector2(key_box, key_box), Vector2(key_box, key_box)), 40 if _k > 1.0 else 24, UIKit.C_CREAM, HORIZONTAL_ALIGNMENT_RIGHT)
		var key_lbl: Label = card.get_node("EvoKey") as Label
		key_lbl.add_theme_constant_override("outline_size", 6)
		key_lbl.add_theme_color_override("font_outline_color", UIKit.C_OUTLINE)
		var head_fs: int = EnchantScreenScript.header_fonts(_k)[0]
		_row_label(card, "EvoTier", EnchantScreenScript.card_rect(EnchantScreenScript.TIER_RECT, _k), head_fs, UIKit.C_CREAM, HORIZONTAL_ALIGNMENT_LEFT)
		_row_label(card, "EvoSkill", EnchantScreenScript.card_rect(EnchantScreenScript.CATEGORY_RECT, _k), head_fs, EnchantScreenScript.DIM_COLOR, HORIZONTAL_ALIGNMENT_LEFT)
		for lbl_name in ["EvoTier", "EvoSkill"]:
			(card.get_node(lbl_name) as Label).clip_text = true
		var text := RichTextLabel.new()
		text.name = "EvoDesc"
		text.bbcode_enabled = true
		text.fit_content = false
		text.scroll_active = false
		text.clip_contents = true
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.mouse_filter = Control.MOUSE_FILTER_IGNORE
		text.add_theme_color_override("default_color", EnchantScreenScript.DIM_COLOR)
		text.add_theme_constant_override("line_separation", 2)
		_set_desc_font_size(text, EVO_TEXT_FONT_SIZE)
		card.add_child(text)
		text.position = EnchantScreenScript.card_rect(EnchantScreenScript.TEXT_RECT, _k).position
		text.size = EnchantScreenScript.card_rect(EnchantScreenScript.TEXT_RECT, _k).size


func _populate_evolution_rows() -> void:
	var player := get_tree().get_first_node_in_group("player")
	for i in range(cards.size()):
		var card: Button = cards[i]
		if not is_instance_valid(card):
			continue
		for conn in card.pressed.get_connections():
			card.pressed.disconnect(conn["callable"])
		card.text = ""
		if i >= _evo_offers.size():
			card.visible = false
			card.disabled = true
			continue
		var evo: Dictionary = _evo_offers[i]
		var tier: int = EVO_TIER_FINAL if bool(evo.get("final", false)) else EVO_TIER_REGULAR
		card.pressed.connect(_on_card_pressed.bind(SkillEvolutions.CHOICE_PREFIX + str(evo["id"]), tier, card))
		_card_tiers[i] = tier
		if _evo_box:
			_apply_evo_box_style(card, tier, false)
		else:
			_apply_card_tier_frame(card, tier)
			if _shine_tweens[i] and _shine_tweens[i].is_valid():
				_shine_tweens[i].kill()
			_shine_tweens[i] = TierCardFx.start_idle_shine(self, card.get_node_or_null("Frame") as TextureRect, tier, 0.5 + 0.35 * i)
		_fill_evolution_card(card, evo, tier, player)
	if _evo_box:
		_size_evolution_boxes.call_deferred()
	else:
		_fit_evolution_desc.call_deferred()


## Kart yazıları: "EVRİM n/N" ya da "FİNAL EVRİM" (tier renginde), "Q · Yetenek adı", evrim adı + açıklama (sayılar altın).
func _fill_evolution_card(card: Button, evo: Dictionary, tier: int, player: Node) -> void:
	var char_id: int = GameManager.selected_char_id
	var slot: String = str(evo.get("slot", "skill"))
	var def: Dictionary = Characters.get_def(char_id)
	var key: String = str(SkillEvolutions.SLOT_KEYS.get(slot, "Q"))
	var owned: Dictionary = player.skill_evolutions if player != null and "skill_evolutions" in player else {}
	var total: int = SkillEvolutions.slot_list(char_id, slot).size()
	var next_n: int = SkillEvolutions.owned_count(char_id, slot, owned) + 1
	if _evo_box:
		_fill_evolution_box(card, evo, tier, def, key, total, next_n - 1)
		return
	var tier_lbl: Label = card.get_node("EvoTier") as Label
	tier_lbl.text = "FİNAL EVRİM" if tier == EVO_TIER_FINAL else tr("EVRİM %d/%d") % [next_n, total]
	tier_lbl.add_theme_color_override("font_color", EnchantScreenScript.TIER_TEXT[clampi(tier, 1, 4) - 1])
	EnchantScreenScript._fit_header(tier_lbl, EnchantScreenScript.card_rect(EnchantScreenScript.TIER_RECT, _k).size.x, EnchantScreenScript.header_fonts(_k))
	var skill_lbl: Label = card.get_node("EvoSkill") as Label
	## "<yuva>_evo_name": iki varyasyonlu yuvalar (Büyücü Kız) evrim kartında ikisinin adını birden gösterir.
	skill_lbl.text = "%s  ·  %s" % [key, tr(str(def.get(slot + "_evo_name", def.get(slot + "_name", ""))))]
	EnchantScreenScript._fit_header(skill_lbl, EnchantScreenScript.card_rect(EnchantScreenScript.CATEGORY_RECT, _k).size.x, EnchantScreenScript.header_fonts(_k))
	(card.get_node("EvoKey") as Label).text = key
	(card.get_node("EvoDesc") as RichTextLabel).text = "[color=#%s]%s[/color]\n\n%s" % [
		EVO_TITLE_COLOR.to_html(false), tr(str(evo.get("name", ""))), _evo_desc_bbcode(Loc.pct(tr(str(evo.get("desc", "")))))]
	var icon_path: String = str(def.get(slot + "_icon", ""))
	var icon: TextureRect = card.get_node("EvoIcon") as TextureRect
	icon.texture = (load(icon_path) as Texture2D) if (icon_path != "" and ResourceLoader.exists(icon_path)) else null


## Açıklamadaki sayılar/yüzdeler altın renginde (level kartlarındaki değer rengi).
func _evo_desc_bbcode(text: String, num_col: Color = ROW_VALUE_COLOR) -> String:
	var regex := RegEx.new()
	if regex.compile("%?\\d+(?:[.,]\\d+)?(?:\\s*saniye)?") != OK:
		return text
	var out: String = ""
	var last: int = 0
	for m in regex.search_all(text):
		out += text.substr(last, m.get_start() - last)
		out += "[color=#%s]%s[/color]" % [num_col.to_html(false), m.get_string()]
		last = m.get_end()
	return out + text.substr(last)


## Karta sığmayan metin EVO_TEXT_MIN_FONT_SIZE'a kadar 8'er px küçülür (m5x7 8'in katlarında net; yerleşimden sonra).
func _fit_evolution_desc() -> void:
	if not is_inside_tree():
		return
	for card: Button in cards:
		if not is_instance_valid(card) or not card.visible:
			continue
		var desc: RichTextLabel = card.get_node_or_null("EvoDesc") as RichTextLabel
		if desc == null:
			continue
		var fs: int = EVO_TEXT_FONT_SIZE if _k <= 1.0 else int(EnchantScreenScript.body_fonts(_k)[0])
		_set_desc_font_size(desc, fs)
		## İlk ölçüm de bir kare sonra - yerleşim bitmeden okunan yükseklik eski/şişkin çıkıp yazıyı boşuna küçültüyordu.
		await get_tree().process_frame
		if not is_instance_valid(desc):
			return
		while fs > EVO_TEXT_MIN_FONT_SIZE and float(desc.get_content_height()) > desc.size.y:
			fs -= 8
			_set_desc_font_size(desc, fs)
			## İçerik yüksekliği bir sonraki karede güncellenir - hemen tekrar ölçmek eski değeri okur.
			await get_tree().process_frame
			if not is_instance_valid(desc):
				return


## ---------------------------------------------------------------- MASAÜSTÜ EVRİM KARTI "A - Mühür Kartı" (madde 428, 2026-11-06)
## Kullanıcı (madde 399 prototiplerinden): "A istiyorum fakat diğer pencereler gibi pixel değil bunlar pek ayrıca çok ufaklar".
## Efsun dokulu dikey kart yerine pencerelerin PİKSEL KUTUSU (pixel_box.gd, madde 417): zemin WIN_PANEL2, kenar 1 sanat px kademe rengi
## (diğer pencerelerle aynı kalınlık; normal MOR / FİNAL KIRMIZI = hud_theme EVO_EDGE / EVO_FINAL_EDGE; anlamlı renk, yalnız kenar + pip),
## kabartmanın ışık bandı kenar renginin KENDİ koyusu (`bevel_hi`; otomatik mor+kahve karışımı çamurlu leylak veriyordu), üstünde / basılı /
## seçili WIN_PANEL3 + ACCENT kenar, kumanda odağı ACCENT çerçeve. Ortada yetenek simgesi 144 (48 sanat px x3) ÇERÇEVESİZ (kullanıcı:
## "skillerin dışında çerçeve olmasını istemiyorum" - simgenin kendi çerçevesi var; kuyu + mor kenar iç içe 5 bant yapıyordu) + HUD tuş
## kapağı; altında "EVRİM n/N" (ACCENT 32), yetenek adı (DIM 32), ilerleme pipleri (alınan = kademe rengi, şimdiki = altın, kalan = kuyu,
## son = final elması), evrim adı (TEXT 48), açıklama (DIM 32, sayılar PRICE).
## 480 genişlik (eski 360x540 x0,85 = 306), boy = üç kartın en uzun içeriği (bütün evrimlerin en uzun açıklamasında bile ekrana sığar,
## tests/test_evolution_cards.gd), ölçek yok. Hale / kıvılcım / ölçek animasyonu yok (stil rehberi): seçilen kart altın kenarda kalır,
## diğerleri söner, EVO_PICK_HOLD sonra kapanır. Telefon (MobileUIScript.enabled) eski efsun kartında (_layout_evolution_cards).
## MADDE 461 (kullanıcı 2026-11-08, prototip `tools/proto_20261107/kart_yumusak` "N" - "eski efsun kartını hafif oval kenarlı ve envanterdeki
## pencereye benzer şekilde"): AHŞAP EFSUN KARTI. Eski efsun kartının iskeleti (dikey 390x480; üstte simge 96 + tuş kapağı | EVRİM n/N +
## yetenek adı + pipler; altta koyu iç kutuda ad 48 + açıklama 32) + envanterin seçim kartının görünüşü (kit kutusu, köşe 15 = hafif oval,
## iç kutu envanter kuyusu köşe 12). Gövde eski efsun kartının rengi (HudTheme.EVO_FILL / EVO_FINAL_FILL), kenar kısık mor / kırmızı.
## Üstündeki kart altın kenar yerine ortasından %5 BÜYÜR (sinüs ease-in-out 0,22 sn, kumanda odağı da); seçilen kart büyük kalır, diğerleri söner.
## (Yukarıdaki Mühür Kartı açıklaması madde 428 geçmişi.)
const EvoPixelBox := preload("res://scripts/pixel_box.gd")
const EVO_BOX_W := 390.0
const EVO_BOX_MIN_H := 480.0 ## eski efsun kartının dikey oranı; uzun açıklamada kart uzar
const EVO_BOX_GAP := 36
const EVO_BOX_TOP := 150.0 ## ekranın üstünden (başlık y 22..118)
const EVO_BOX_BORDER := 3 ## 1 sanat px (diğer pencereler gibi)
const EVO_BOX_RADIUS := 15 ## hafif oval (envanter kartı 6)
const EVO_BOX_EDGE_ALPHA := 0.8
const EVO_BOX_PAD := 21.0
const EVO_BOX_INNER := EVO_BOX_W - 2.0 * EVO_BOX_PAD
const EVO_WELL_PAD := 18.0
const EVO_WELL_RADIUS := 12
const EVO_SLOT_ICON := 96.0 ## 48 sanat px x2
const EVO_KEYCAP := 48.0
const EVO_KEYCAP_OUT := 12.0 ## tuş kapağı simgenin sağ alt köşesinden taşar
const EVO_HOVER_SCALE := 1.05
const EVO_HOVER_TIME := 0.22
const EVO_PICK_HOLD := 0.45
const EVO_COUNTDOWN_GAP := 18.0
var _evo_box: bool = false


## Tuş kapağı: HUD mini düğme levhası (yetenek ipucundaki HudTooltip.make_keycap ile aynı kutu) + m5x7 32 harf. Elle çizilir:
## PanelContainer kutunun doku paylarıyla şişiyor, Label'ın m5x7 satır kutusu da harfi aşağı itiyordu (prototip madde 399).
class EvoKeyCap extends Control:
	const HTK := preload("res://scripts/hud_theme.gd")
	var key: String = "Q"
	var box: StyleBox = null

	func _draw() -> void:
		if box:
			draw_style_box(box, Rect2(Vector2.ZERO, size))
		var font: Font = get_theme_default_font()
		if font == null:
			return
		## m5x7 büyük harf 7 font pikseli = 32 boyda 28 px; taban çizgisi kutuda ortalanır.
		var base: float = roundf((size.y + 28.0) * 0.5) - 7.0 ## levhanın alt gölge bandı: harf yüzün ortasına
		draw_string(font, Vector2(0, base + 4.0), key, HORIZONTAL_ALIGNMENT_CENTER, size.x, 32, Color(HTK.DEEP, 0.6)) ## dil:yok (tuş harfi)
		draw_string(font, Vector2(0, base), key, HORIZONTAL_ALIGNMENT_CENTER, size.x, 32, HTK.TEXT) ## dil:yok


## İlerleme pipleri (3 px ızgara): alınan evrimler kademe rengi, şimdiki altın, kalanlar kuyu (WIN_LINE kenar); son pip final elması.
class EvoPips extends Control:
	const HTP := preload("res://scripts/hud_theme.gd")
	const PX := 3.0
	const CELL := 15.0
	const DIAMOND := 21.0
	const GAP := 9.0
	var total: int = 1
	var owned: int = 0
	var edge: Color = Color.WHITE

	func setup(t: int, o: int, e: Color) -> void:
		total = maxi(1, t)
		owned = clampi(o, 0, total - 1)
		edge = e
		custom_minimum_size = Vector2((total - 1) * (CELL + GAP) + DIAMOND, DIAMOND)
		update_minimum_size()
		queue_redraw()

	func _draw() -> void:
		var x: float = 0.0
		for i in total:
			var col: Color = edge if i < owned else HTP.ACCENT
			var filled: bool = i <= owned
			if i == total - 1:
				var rows := [1, 3, 5, 7, 5, 3, 1]
				for r in 7:
					draw_rect(Rect2(x + (7 - rows[r]) * 0.5 * PX, r * PX, rows[r] * PX, PX), col if filled else HTP.WIN_LINE)
				if not filled:
					var inner := [1, 3, 5, 3, 1]
					for r in 5:
						draw_rect(Rect2(x + (7 - inner[r]) * 0.5 * PX, (r + 1) * PX, inner[r] * PX, PX), HTP.WIN_INSET)
			else:
				var y: float = (DIAMOND - CELL) * 0.5
				if filled:
					draw_rect(Rect2(x, y, CELL, CELL), col)
				else:
					draw_rect(Rect2(x, y, CELL, CELL), HTP.WIN_LINE)
					draw_rect(Rect2(x + PX, y + PX, CELL - 2.0 * PX, CELL - 2.0 * PX), HTP.WIN_INSET)
				x += CELL + GAP


## Kit kutusu (shop_dark_kit sb ile aynı: piksel kutu, otomatik kabartma - envanter kartı gibi).
func _evo_sb(fill: Color, edge: Color, bw: int, r: int, center: bool = true) -> StyleBox:
	var s := EvoPixelBox.new()
	s.bg_color = fill
	if edge.a > 0.0 and bw > 0:
		s.border_color = edge
		s.set_border_width_all(bw)
	s.set_corner_radius_all(r)
	s.draw_center = center
	s.set_content_margin_all(0)
	return s


func _evo_label(n: String, fs: int, col: Color) -> Label:
	var l := Label.new()
	l.name = n
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", col)
	return l


func _evo_gap(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


func _layout_evolution_boxes() -> void:
	_evo_box = true
	_k = 1.0
	var old: Control = get_node_or_null("CardsContainer") as Control
	var n: int = clampi(_evo_offers.size(), 1, cards.size())
	var total_w: float = EVO_BOX_W * n + EVO_BOX_GAP * (n - 1)
	var row := HBoxContainer.new()
	row.name = "EvoCards"
	row.theme = UIKit.theme()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", EVO_BOX_GAP)
	row.set_anchors_preset(Control.PRESET_CENTER_TOP)
	row.offset_left = -roundf(total_w * 0.5)
	row.offset_right = row.offset_left + total_w
	row.offset_top = EVO_BOX_TOP
	row.offset_bottom = EVO_BOX_TOP + 600.0 ## gerçek boy _size_evolution_boxes'ta (yazılar dolunca)
	UiAnim.skip(row)
	add_child(row)
	if old:
		move_child(row, old.get_index())
		old.visible = false
	for card: Button in cards:
		if not is_instance_valid(card):
			continue
		card.reparent(row, false)
		card.custom_minimum_size = Vector2(EVO_BOX_W, 0)
		card.clip_contents = false
		card.scale = Vector2.ONE
		for n_name in ["Frame", "Content", "SelectGlow"]: ## dil:yok (düğüm adı)
			var node: CanvasItem = card.get_node_or_null(n_name) as CanvasItem
			if node:
				node.visible = false
		var body := VBoxContainer.new()
		body.name = "EvoBody"
		body.mouse_filter = Control.MOUSE_FILTER_IGNORE
		body.add_theme_constant_override("separation", 15)
		card.add_child(body)
		body.set_anchors_preset(Control.PRESET_FULL_RECT)
		body.offset_left = EVO_BOX_PAD
		body.offset_top = EVO_BOX_PAD
		body.offset_right = -EVO_BOX_PAD
		body.offset_bottom = -EVO_BOX_PAD
		## Üst satır: çerçevesiz simge + tuş kapağı (kapak simgenin sağ alt köşesinden taşar) | EVRİM n/N, yetenek adı, pipler.
		var head := HBoxContainer.new()
		head.name = "EvoHead"
		head.mouse_filter = Control.MOUSE_FILTER_IGNORE
		head.add_theme_constant_override("separation", 18)
		body.add_child(head)
		var slot := Control.new()
		slot.name = "EvoSlot"
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.custom_minimum_size = Vector2.ONE * (EVO_SLOT_ICON + EVO_KEYCAP_OUT)
		head.add_child(slot)
		var icon := TextureRect.new()
		icon.name = "EvoIcon"
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		slot.add_child(icon)
		icon.position = Vector2.ZERO
		icon.size = Vector2.ONE * EVO_SLOT_ICON
		var cap := EvoKeyCap.new()
		cap.name = "EvoKey"
		cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cap.box = UIKit.button_style("hud", "normal", true)
		slot.add_child(cap)
		cap.position = Vector2.ONE * (EVO_SLOT_ICON - EVO_KEYCAP + EVO_KEYCAP_OUT)
		cap.size = Vector2.ONE * EVO_KEYCAP
		var info := VBoxContainer.new()
		info.name = "EvoInfo"
		info.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info.alignment = BoxContainer.ALIGNMENT_CENTER
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 3)
		head.add_child(info)
		var tier_lbl := _evo_label("EvoTier", 32, HT.ACCENT)
		tier_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		info.add_child(tier_lbl)
		## 24 = eski efsun kartının / envanter kartı gövdesinin boyu (prototipte onaylanan görünüş; stil rehberi 2'nin bilinen istisnası).
		var skill_lbl := _evo_label("EvoSkill", 24, HT.DIM)
		skill_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		info.add_child(skill_lbl)
		info.add_child(_evo_gap(6))
		var pips := EvoPips.new()
		pips.name = "EvoPips"
		pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pips.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		info.add_child(pips)
		## Alt: envanter kuyusu - evrimin adı (ACCENT 48) + açıklama (TEXT 32, sayılar PRICE); kartın kalan boyunu doldurur.
		var well := PanelContainer.new()
		well.name = "EvoWellBox"
		well.mouse_filter = Control.MOUSE_FILTER_IGNORE
		well.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var wsb: StyleBox = _evo_sb(HT.WIN_INSET, Color(0, 0, 0, 0), 0, EVO_WELL_RADIUS)
		wsb.set_content_margin_all(EVO_WELL_PAD)
		well.add_theme_stylebox_override("panel", wsb)
		body.add_child(well)
		var wv := VBoxContainer.new()
		wv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		wv.add_theme_constant_override("separation", 12)
		well.add_child(wv)
		var name_lbl := _evo_label("EvoName", 48, HT.ACCENT)
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_lbl.custom_minimum_size.x = EVO_BOX_INNER - 2.0 * EVO_WELL_PAD
		wv.add_child(name_lbl)
		var text := RichTextLabel.new()
		text.name = "EvoDesc"
		text.bbcode_enabled = true
		text.fit_content = true
		text.scroll_active = false
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.mouse_filter = Control.MOUSE_FILTER_IGNORE
		text.custom_minimum_size.x = EVO_BOX_INNER - 2.0 * EVO_WELL_PAD
		text.add_theme_color_override("default_color", HT.TEXT)
		text.add_theme_constant_override("line_separation", 8)
		_set_desc_font_size(text, EVO_TEXT_FONT_SIZE)
		wv.add_child(text)
		## Kumanda / klavye odağı da fare gibi büyütür: _wire_card_hover_feedback odak sinyallerini zaten _on_card_hover'a bağlıyor.


## Madde 461: her durumda aynı kutu (gövde eski efsun kartının rengi, kısık evrim kenarı); üstünde / odak / seçili = büyüme (_evo_grow), renk değişmez.
func _apply_evo_box_style(card: Button, tier: int, _chosen: bool) -> void:
	var is_final: bool = tier == EVO_TIER_FINAL
	var edge: Color = Color(HT.EVO_FINAL_EDGE if is_final else HT.EVO_EDGE, EVO_BOX_EDGE_ALPHA)
	var base: StyleBox = _evo_sb(HT.EVO_FINAL_FILL if is_final else HT.EVO_FILL, edge, EVO_BOX_BORDER, EVO_BOX_RADIUS)
	for st: String in ["normal", "disabled", "hover", "pressed", "hover_pressed"]:
		card.add_theme_stylebox_override(st, base)
	card.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	card.modulate = Color(1, 1, 1, 1)


## Üstündeki / odaktaki kart ortasından EVO_HOVER_SCALE'e büyür, ayrılınca geri; sinüs ease-in-out (madde 461, kullanıcı: "hafif büyüsün
## ease ease şeklinde"). Tween kartın meta'sında - yeni geçiş eskisini keser.
func _evo_grow(card: Button, on: bool) -> void:
	if not is_instance_valid(card):
		return
	card.pivot_offset = (card.size * 0.5).round()
	## get_meta(ad, null) eksik anahtarda hata basar (null "varsayılan yok" sayılır) - kullanıcı günlüğünde her ilk üstüne gelişte 2 ERROR.
	var old: Variant = card.get_meta("evo_grow_tw") if card.has_meta("evo_grow_tw") else null
	if old is Tween and (old as Tween).is_valid():
		(old as Tween).kill()
	var tw: Tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(card, "scale", Vector2.ONE * (EVO_HOVER_SCALE if on else 1.0), EVO_HOVER_TIME)
	card.set_meta("evo_grow_tw", tw)


func _fill_evolution_box(card: Button, evo: Dictionary, tier: int, def: Dictionary, key: String, total: int, have: int) -> void:
	var slot: String = str(evo.get("slot", "skill"))
	var is_final: bool = tier == EVO_TIER_FINAL
	(card.find_child("EvoTier", true, false) as Label).text = "FİNAL EVRİM" if is_final else tr("EVRİM %d/%d") % [have + 1, total]
	(card.find_child("EvoSkill", true, false) as Label).text = str(def.get(slot + "_evo_name", def.get(slot + "_name", "")))
	(card.find_child("EvoName", true, false) as Label).text = str(evo.get("name", ""))
	(card.find_child("EvoDesc", true, false) as RichTextLabel).text = _evo_desc_bbcode(Loc.pct(tr(str(evo.get("desc", "")))), HT.PRICE)
	(card.find_child("EvoPips", true, false) as EvoPips).setup(total, total - 1 if is_final else have, HT.EVO_FINAL_EDGE if is_final else HT.EVO_EDGE)
	var cap: EvoKeyCap = card.find_child("EvoKey", true, false) as EvoKeyCap
	cap.key = key
	cap.queue_redraw()
	var icon_path: String = str(def.get(slot + "_icon", ""))
	(card.find_child("EvoIcon", true, false) as TextureRect).texture = (load(icon_path) as Texture2D) if (icon_path != "" and ResourceLoader.exists(icon_path)) else null


## Kart boyu = görünen kartların en uzun içeriği (açıklama RichTextLabel'ı bir kare sonra boyunu bilir); geri sayım kartların altına.
func _size_evolution_boxes() -> void:
	if not is_inside_tree():
		return
	await get_tree().process_frame
	await get_tree().process_frame
	if not is_instance_valid(self) or not is_inside_tree():
		return
	var h: float = 0.0
	for card: Button in cards:
		if not is_instance_valid(card) or not card.visible:
			continue
		var body: Control = card.get_node_or_null("EvoBody") as Control
		if body:
			h = maxf(h, body.get_combined_minimum_size().y)
	h = maxf(EVO_BOX_MIN_H, ceilf(h + 2.0 * EVO_BOX_PAD))
	for card: Button in cards:
		if is_instance_valid(card):
			card.custom_minimum_size = Vector2(EVO_BOX_W, h)
	var row: Control = get_node_or_null("EvoCards") as Control
	if row:
		row.offset_bottom = row.offset_top + h
	## Karıştır düğmesi kartların hemen altında, geri sayım onun da altında (kartlar uzunsa sabit REROLL_TOP kartlara binerdi).
	var mid: float = get_viewport().get_visible_rect().size.y * 0.5
	var below: float = EVO_BOX_TOP + h + EVO_COUNTDOWN_GAP - mid
	if is_instance_valid(reroll_button) and reroll_button.visible:
		reroll_button.offset_top = below
		reroll_button.offset_bottom = below + REROLL_SIZE.y
		below += REROLL_SIZE.y + 12.0
	if countdown_panel:
		countdown_panel.offset_top = below
		countdown_panel.offset_bottom = below + 74.0
