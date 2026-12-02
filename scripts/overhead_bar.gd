extends Node2D

## Karakterin/yaratığın üstünde duran can (+ kalkan) çubuğu - kullanıcı
## isteği üzerine yuvarlak/hap şeklindeki "modern" görünüm yerine PİKSEL
## SANATI oyuna uygun, keskin köşeli, kalın siyah pikselik anahatlı bir
## stile çevrildi (bkz. _draw_pixel_bar - anti-aliasing YOK, tüm koordinatlar
## tam pixel'e yuvarlanıyor). Can çubuğunda ayrıca LoL'daki can çubuğu gibi
## her SEGMENT_HP (40) can başına ince bir bölme çizgisi var (bkz.
## _draw_health_segments) - örn. 200 canlı bir yaratıkta çubuk 5 eşit dilime
## bölünmüş görünür. Shield strip only shows up while there's shield to show.

const HudTheme := preload("res://scripts/hud_theme.gd")

const WIDTH := 44.0
const HEIGHT := 7.0
const GAP := 2.0
const SHADOW_OFFSET := Vector2(1.0, 1.0)
const OUTLINE := 2.0 ## kalın, piksel-sanatı tarzı siyah çerçeve

## Kaç can biriminde bir bölme çizgisi çizileceği (kullanıcı isteği: "can
## barında her 40 can başına bir çizgi olsun loldeki can barı gibi").
## DÜZELTME (kullanıcı bildirimi: "boss'larda çizgi çok fazla göründüğü için
## can barları simsiyah oluyor, 400 can başına 1 çizgi görünsün, veya
## çizgilerin bir sınırı olsun") - bir süre 40'tan 400'e çıkarılmıştı, ama bu
## küçük canlı yaratıklarda/oyuncuda 40'lık bölünmeyi tamamen kaybettiriyordu.
## Kullanıcı isteği (yeni tur): "40 can başına bir çizgi olmalı ama çizgi
## sayısı 20'yi geçmemeli" - SEGMENT_HP tekrar 40'a döndü, aşırı yüksek canlı
## yaratıklarda (bkz. boss) çizgi patlamasını/simsiyah görünümü önleyen üst
## sınır (MAX_SEGMENT_LINES) 20'ye çekildi. (2026-09-21: 800 canı aşan yaratıklarda çizgiler artık ilk 800 canda yığılmıyor - 20 çizgi
## de tüm çubuğa EŞİT aralıkla yayılıyor, bkz. _segment_line_offsets.)
##
## GÖRÜNÜŞ "D - KABARTMA BÖLME" (madde 502, 2026-11-08; prototip tools/proto_20261108/ust_bar/): ölçüler/konum/bölme kuralı aynı, çizim
## _draw_carved_bar: sıcak koyu 2 birimlik çerçeve (köşe pikseli yok), her bölme çizgisi = 1 birim derz, aradaki her dilim kabartma karo (sol/üst
## açık, sağ/alt koyu), boşlar oyuk yuva, kırık karonun ucu açık kesit; kalkan tek kabartma plaka. Renkler hud_theme.gd: can
## HudTheme.hp_color (oyuncu panelindeki çubukla aynı: %50 altı amber, %20 altı kırmızı), kalkan SHIELD_BAR. Hepsi draw_rect tam birimde
## (oyuncu kökü 0,5 x kamera 2 = 1 birim 1080p'de 1 ekran px). Eski siyah çerçeveli çizim (draw_pixel_bar) telefon grup sütunu için duruyor.
const SEGMENT_HP := 40.0
const MAX_SEGMENT_LINES := 20

## Above the character's head, with clear breathing room. Default is tuned
## for the player sprite; bosses (much bigger, wildly varying sizes) call
## set_offset() right after this script is attached to push it clear of
## their head instead - see enemy_spawner.gd's _attach_boss_bar.
var y_offset: float = -62.0

## F3 arayüzü gizle (madde 612, bkz. ui_hide.gd): çubuk (+ saklanma/zaman simgesi çocukları) `visibility_layer` ile kapanır - sahipler
## (enemy.gd vb.) çubuğun `visible`ını sürekli değiştirdiği için `visible` kullanılmaz.
const UiHideScript := preload("res://scripts/ui_hide.gd")


func _ready() -> void:
	## F3 arayüz gizliyken de görünür kalır (kullanıcı isteği 2026-11-14): mark_world YOK
	set_process(false) ## yalnız mana kalkanı konturu açılırken/açıkken işler (set_mana_guard)


## OYNANABİLİR KARAKTERLERİN barı (kullanıcı bildirimi 2026-09-25: "karakterin üstündeki can ve kalkan barını biraz yukarı
## yükselt, bazı karakterlerin şapkasının görünmemesine neden oluyor"). Ölçüm (tüm karakterlerin idle/walk karelerindeki en
## üst opak piksel, characters.gd ölçek/ofset x EntityScale 0.95, karakter kökünün yerel biriminde): en uzunlar Büyücü
## (şapka) ve Melek -52.7, Assasin -50.6, Shaman -48.4. Eski -62'de can+kalkan çubuğu (7 + 2 + 5 px + çerçeve) -48'e kadar
## iniyor, şapkaların ucunu örtüyordu. -76'da çubukların altı ~-60 - en uzun şapkanın 7 px üstü. İsim etiketinin alt kenarı
## (remote_player_name.gd, -92) ile arasında hâlâ boşluk var. player.gd, remote_player.gd ve mission_player_copy.gd
## (oyuncunun kopyası) bunu set_offset ile uygular; varsayılan (-62) yaratık dışı diğer kullanıcılar (ağaç görevi) için
## değişmedi. downed_timer_label.gd de bu yüksekliğe hizalı.
## 2026-10-09: karakterler %15 küçüldü (EntityScale.BODY_REL) - en uzun şapka -52,7 -> ~-44,8; çubuk -76'dan -68'e indi (şapkanın üstündeki boşluk ~aynı kaldı).
const CHARACTER_Y_OFFSET := -68.0

var health_current: float = 1.0
var health_max: float = 1.0
var health_ratio: float = 1.0
## Can dolgusunun rengi - varsayılan yeşil (oyuncu/müttefik/görev objeleri); düşman bosslar kırmızı (kullanıcı isteği
## 2026-09-24: "düşman bossların can barı kırmızı renkte gözüksün" - bkz. enemy.gd _create_overhead_bar).
const HEALTH_COLOR_DEFAULT := Color(0.30, 0.82, 0.24, 1.0)
const HEALTH_COLOR_ENEMY := Color(0.88, 0.2, 0.17, 1.0)
var health_color: Color = HEALTH_COLOR_DEFAULT

var shield_current: float = 0.0
var shield_max: float = 0.0
var shield_ratio: float = 0.0
var show_shield: bool = false


func set_offset(offset: float) -> void:
	y_offset = offset
	_place_icons()
	queue_redraw()


## Simgelerin oturduğu "çubuk üstü": koruma konturu açıkken kontur (2 birim) kadar yukarı (simge hattın üstüne binmesin).
func _icon_bar_top() -> float:
	return y_offset - (float(GUARD_LIFT) if mana_guard_on else 0.0)


func _place_icons() -> void:
	if _brush_icon != null:
		_brush_icon.set_bar_top(_icon_bar_top())
	if _time_icon != null:
		_time_icon.set_bar_top(_icon_bar_top(), _time_icon_lift())


## MANA KALKANI KORUMA KONTURU (madde 869; prototip tools/proto_20261201/kalkan_cerceve/ "A - İnce Mavi Kontur", kullanıcı seçimi 2026-12-01):
## mana kalkanı koruması (TAB, player/remote_player `mana_shield_on`) açıkken can çerçevesinin 1 birim dışında mavi hat - üstten ve iki yandan
## sarar, mana çubuğunun üst hizasında biter; dışında yarı saydam koyu kontur. Kapalıyken çubuk birebir eski (alttaki mana çubuğu hep görünür).
## Açılış/kapanış GUARD_OPEN_TIME: alttan üst ortaya sarar / geri çekilir. guard_hit(): kalkan darbesinde kısa beyaz parlama (yerelde
## player.gd take_damage, uzakta network_manager.gd "shield_hit_flash" + menzillide shield_bubble_hit.gd impact). Kalkan 0 iken (açık ama
## korumuyor) HudTheme.MANA_GUARD_DIM'e kayar. Üst hatta parıltı gezer. Ek RPC yok (açık/kapalı zaten extra["mana_shield_on"] ile gidiyor).
const GUARD_OPEN_TIME := 0.25
const GUARD_FLASH_TIME := 0.15
const GUARD_GLINT_SPEED := 30.0 ## birim/sn; parıltı 80 birimlik yolda döner (44'lük hattın iki yanında boşluk = ara)
const GUARD_LIFT := 2
var mana_guard_on: bool = false
var _guard_p: float = 0.0 ## 0 kapalı .. 1 tam açık
var _guard_flash: float = 0.0
var _guard_t: float = 0.0


func set_mana_guard(on: bool) -> void:
	if on == mana_guard_on:
		return
	mana_guard_on = on
	_place_icons()
	set_process(true)
	queue_redraw()


func guard_hit() -> void:
	if not mana_guard_on:
		return
	_guard_flash = GUARD_FLASH_TIME
	set_process(true)


func _process(delta: float) -> void:
	_guard_p = move_toward(_guard_p, 1.0 if mana_guard_on else 0.0, delta / GUARD_OPEN_TIME)
	_guard_flash = maxf(0.0, _guard_flash - delta)
	_guard_t += delta
	queue_redraw()
	if not mana_guard_on and _guard_p <= 0.0:
		_guard_flash = 0.0
		set_process(false)


## SAKLANMA GÖSTERGESİ (madde 275): çalıdaki oyuncunun can barının üstünde göz simgesi (1 saklı / 2 görüldü / 0 yok); bkz. brush_status_icon.gd.
## player.gd + remote_player.gd set_brush_state çağırır. İlk kez saklanınca kurulur (yaratık/boss barlarında hiç oluşmaz).
const BrushStatusIconScript := preload("res://scripts/brush_status_icon.gd")
var _brush_icon: Sprite2D = null


func set_brush_state(state: int) -> void:
	if _brush_icon == null:
		if state == 0:
			return
		_brush_icon = BrushStatusIconScript.new()
		add_child(_brush_icon)
	_brush_icon.show_state(state, _icon_bar_top())
	if _time_icon != null:
		_time_icon.set_bar_top(_icon_bar_top(), _time_icon_lift())


## ZAMAN DONDU GÖSTERGESİ (madde 327): güvenli alandaki (satıcı koruması / demirci) oyuncunun can barının üstünde kum saati; bkz. time_frozen_status_icon.gd.
## player.gd + remote_player.gd set_time_frozen çağırır (durum değişince). İlk kez donunca kurulur (yaratık/boss barlarında hiç oluşmaz).
## Aynı anda saklanma simgesi de varsa (çalı güvenli alanın içine denk gelirse) onun üstüne dizilir.
const TimeFrozenIconScript := preload("res://scripts/time_frozen_status_icon.gd")
var _time_icon: Sprite2D = null


func set_time_frozen(on: bool) -> void:
	if _time_icon == null:
		if not on:
			return
		_time_icon = TimeFrozenIconScript.new()
		add_child(_time_icon)
	_time_icon.show_state(on, _icon_bar_top(), _time_icon_lift())


## Saklanma simgesi görünürken kum saati onun yüksekliği kadar yukarı kayar (iki simge üst üste binmesin).
func _time_icon_lift() -> float:
	if _brush_icon != null and _brush_icon.visible and int(_brush_icon.get("state")) != 0:
		return float(BrushStatusIconScript.EYE.size() + 2)
	return 0.0


## AYAZ DAĞI ISI ÇUBUĞU (madde 709): kalkan (yoksa can) çubuğunun altında ince şerit - dolu = sıcak, boşaldıkça donmaya yaklaşır; donarken boş
## yuva buz tutar. kis_soguk.gd apply_bar besler (player.gd kendi değeri, remote_player.gd extra["kc"]); sıcakken (ve diğer haritalarda) gizli.
const WARMTH_HEIGHT := 3
var warmth_ratio: float = 1.0
var warmth_frozen: bool = false
var show_warmth: bool = false


func set_warmth(ratio: float, frozen: bool, on: bool) -> void:
	if is_equal_approx(ratio, warmth_ratio) and frozen == warmth_frozen and on == show_warmth:
		return
	warmth_ratio = clampf(ratio, 0.0, 1.0)
	warmth_frozen = frozen
	show_warmth = on
	queue_redraw()


func set_health(current: float, max_value: float) -> void:
	health_current = current
	health_max = max(max_value, 0.001)
	health_ratio = clamp(current / health_max, 0.0, 1.0)
	queue_redraw()


func set_shield(current: float, max_value: float) -> void:
	show_shield = max_value > 0.0
	shield_current = current
	shield_max = max(max_value, 0.001)
	shield_ratio = clamp(current / shield_max, 0.0, 1.0) if show_shield else 0.0
	queue_redraw()


## Kullanıcı isteği: "karakterin üstündeki can ve kalkan barları hafiften
## oval olsun" - eskiden tamamen keskin köşeli dikdörtgenlerdi (bkz. eski
## yorum), artık her katman (gölge/çerçeve/arkaplan/dolu kısım) StyleBoxFlat
## ile ÇOK HAFİF bir köşe yuvarlaklığıyla (bar yüksekliğinin ~%28'i - tam
## "hap" şekli DEĞİL, "hafiften oval" istendiği için bilinçli olarak küçük)
## çiziliyor. Piksel sanatı hissi (kalın siyah çerçeve, sert gölge, üstte
## parlama şeridi) korunuyor - sadece köşeler artık keskin değil.
const CORNER_RATIO := 0.28

## Çizimin kendisi STATIC: grup panelindeki müttefik çubukları da (ui_mini_bar.gd, kullanıcı isteği 2026-09-25: "can kalkan
## barları tıpkı karakterin üstündeki can kalkan barına benzer olmalı") AYNI fonksiyonu çağırır - iki görünüm ayrışmasın.
static func draw_pixel_bar(ci: CanvasItem, rect: Rect2, ratio: float, fill_color: Color, bg_color: Color) -> void:
	var r := Rect2(rect.position.round(), rect.size.round())
	var corner: float = r.size.y * CORNER_RATIO

	var shadow_rect := Rect2(r.position + SHADOW_OFFSET, r.size)
	var shadow_style := StyleBoxFlat.new()
	shadow_style.bg_color = Color(0, 0, 0, 0.5)
	shadow_style.set_corner_radius_all(int(corner))
	ci.draw_style_box(shadow_style, shadow_rect)

	var outer := r.grow(OUTLINE)
	var outline_style := StyleBoxFlat.new()
	outline_style.bg_color = Color(0, 0, 0, 1.0)
	outline_style.set_corner_radius_all(int(corner + OUTLINE))
	ci.draw_style_box(outline_style, outer)

	var bg_style := StyleBoxFlat.new()
	bg_style.bg_color = bg_color
	bg_style.set_corner_radius_all(int(corner))
	ci.draw_style_box(bg_style, r)

	if ratio > 0.0:
		var fill_w: float = round(r.size.x * ratio)
		if fill_w > 0.0:
			var fill_rect := Rect2(r.position, Vector2(fill_w, r.size.y))
			var fill_style := StyleBoxFlat.new()
			fill_style.bg_color = fill_color
			fill_style.set_corner_radius_all(int(corner))
			ci.draw_style_box(fill_style, fill_rect)
			var glow_rect := Rect2(r.position, Vector2(fill_w, max(1.0, r.size.y * 0.3)))
			var glow_style := StyleBoxFlat.new()
			glow_style.bg_color = fill_color.lightened(0.4)
			glow_style.corner_radius_top_left = int(corner)
			glow_style.corner_radius_top_right = int(corner)
			ci.draw_style_box(glow_style, glow_rect)


## LoL tarzı bölme çizgileri: can havuzu büyüdükçe çubuk daha çok dilime bölünür (yaklaşık her SEGMENT_HP canda bir çizgi,
## en fazla MAX_SEGMENT_LINES çizgi) - büyük can havuzlu yaratıklarda/oyuncuda can çubuğunun kaç "parça" olduğu anında okunur.
##
## KULLANICI BİLDİRİMİ (2026-09-21): "can barlarında belli bir miktar can başına çıkan çizgi simetrik durmuyor, kaç çizgi olursa
## olsun aralarındaki mesafe aynı olmalı." KÖK NEDENLER (eski hâl her çizgiyi x = genişlik * (40 * k / max_can) yuvarlayarak koyuyordu):
##  1) max_can 40'ın katı değilse son dilim diğerlerinden KISA kalıyordu (ör. 100 canda 40/40/20 oranında);
##  2) max_can > 800'de çizgiler yalnızca ilk 800 canın üstüne yığılıyor, barın geri kalanı çizgisiz düz kalıyordu;
##  3) kesirli konum piksele yuvarlanınca komşu aralıklar 8-9-8-9 piksel gibi dönüşümlü farklı çıkıyordu.
## Şimdi: çizgi sayısı can havuzundan hesaplanır (bkz. _segment_line_count), çizgiler barı EŞİT dilimlere böler ve aralık
## TAM PİKSEL (hepsi birebir aynı) tutulur; artan birkaç piksel iki uca simetrik olarak paylaştırılır (bkz. _segment_line_offsets).
static func _segment_line_count(max_health: float) -> int:
	if max_health <= SEGMENT_HP:
		return 0
	return mini(int(ceil(max_health / SEGMENT_HP)) - 1, MAX_SEGMENT_LINES)


## Çubuğun sol kenarından (iç genişlik `width` piksel) itibaren `lines` çizginin piksel konumları; ardışık iki çizgi arası hep aynı.
static func _segment_line_offsets(width: float, lines: int) -> Array[float]:
	var out: Array[float] = []
	if lines <= 0:
		return out
	var slices: int = lines + 1
	var gap: float = floor(width / float(slices))
	if gap < 1.0:
		return out ## çubuk bu kadar çizgiyi sığdıramaz
	var leftover: float = width - gap * float(slices)
	var first: float = gap + floor(leftover * 0.5)
	for i in range(lines):
		out.append(first + gap * float(i))
	return out


## Can dolgusunun rengi: varsayılan yeşilde oyuncu panelindeki çubuğun rengi (HudTheme.hp_color, can oranına göre), başka renk verildiyse o.
func _health_fill_color() -> Color:
	if health_color.is_equal_approx(HEALTH_COLOR_DEFAULT):
		return HudTheme.hp_color(health_ratio)
	return health_color


func _px(x: int, y: int, w: int, h: int, c: Color) -> void:
	if w > 0 and h > 0:
		draw_rect(Rect2(x, y, w, h), c)


## "D - Kabartma Bölme" (madde 502). r = çubuğun iç dikdörtgeni (tam birim); çerçeve 2 birim dışarıda (eski OUTLINE kadar).
## segmented: can çubuğu (40 canda bir derz); kalkan tek plaka.
func _draw_carved_bar(r: Rect2i, ratio: float, col: Color, segmented: bool) -> void:
	var x0: int = r.position.x
	var y0: int = r.position.y
	var w: int = r.size.x
	var h: int = r.size.y
	_px(x0 - 1, y0 + h + 2, w + 2, 1, Color(0, 0, 0, 0.35)) ## gölge
	## çerçeve: dış kontur köşe pikselsiz (iki dikdörtgen), iç koyu
	_px(x0 - 1, y0 - 2, w + 2, h + 4, HudTheme.OUTLINE)
	_px(x0 - 2, y0 - 1, w + 4, h + 2, HudTheme.OUTLINE)
	_px(x0, y0, w, h, HudTheme.DEEP)
	## karolar: [başlangıç, bitiş) çubuk içi koordinatta; her bölme çizgisinin pikseli derz olarak boş kalır
	var cuts: Array[int] = [0]
	if segmented:
		for off: float in _segment_line_offsets(float(w), _segment_line_count(health_max)):
			cuts.append(int(off))
	cuts.append(w)
	var fw: int = 0
	if ratio > 0.0:
		fw = clampi(int(round(float(w) * ratio)), 1, w)
	var hi: Color = col.lightened(0.35)
	var lo: Color = col.darkened(0.35)
	for i in range(cuts.size() - 1):
		var a: int = cuts[i] + (1 if i > 0 else 0)
		var b: int = cuts[i + 1]
		var tw: int = b - a
		if tw <= 0:
			continue
		var tx: int = x0 + a
		## boş yuva (oyuk): üst satır en koyu, alt satır hafif ışık
		_px(tx, y0, tw, h, HudTheme.INSET)
		_px(tx, y0, tw, 1, HudTheme.DEEP)
		_px(tx, y0 + h - 1, tw, 1, HudTheme.PLATE_ON)
		var fill_end: int = mini(b, fw)
		var fl: int = fill_end - a
		if fl <= 0:
			continue
		_px(tx, y0, fl, h, col)
		_px(tx, y0, fl, 1, hi)
		_px(tx, y0 + h - 1, fl, 1, lo)
		if tw >= 4: ## çok dar karoda (20 çizgide 1 birim) yan kabartma gürültü olur -> yalnız üst/alt
			_px(tx, y0 + 1, 1, h - 2, hi)
			if fill_end == b:
				_px(tx + tw - 1, y0 + 1, 1, h - 1, lo)
		if fill_end < b and fl >= 2:
			_px(tx + fl - 1, y0 + 1, 1, h - 2, col.lightened(0.5)) ## kırık karonun ucu: açık kesit
	## DOLU kısımdaki derzler oyuk (DEEP) değil, dolgunun koyu tonu (kullanıcı bildirimi 2026-11-13: "oyuncuların can barı bazen
	## siyah siyah görünüyor"): ~820+ canda 20 çizgi 44 birime düşünce aradaki karolar 1 birim kalıyor, çubuğun YARISI DEEP derz
	## olup yalnız iki uç karo yeşil görünüyordu (kamera uzaklaşınca 1 birimlik yeşil sütunlar örneklemede tamamen kayboluyordu).
	## Derz sayısı/konumu aynı (40 canda bir, en çok 20); yalnız dolu derz rengi değişti, boş kısımdaki derz yine oyuk.
	for i in range(1, cuts.size() - 1):
		var c: int = cuts[i]
		if c < fw:
			_px(x0 + c, y0, 1, h, filled_seam_color(col))


## Koruma konturunun pikselleri (çubuk iç dikdörtgeninin x0,y0,w,h'sine göre; can çerçevesi madde 502'deki köşesiz 2 birim): [x, y, tür]
## tür 0 = üst hat, 1 = köşe basamağı / yan. Yan kollar mana çubuğu çerçevesinin üst hizasında (y0 + h + 1) biter. Sıra önemsiz.
static func mana_guard_pixels(x0: int, y0: int, w: int, h: int) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	for x in range(x0 - 1, x0 + w + 1):
		out.append(Vector3i(x, y0 - 3, 0))
	out.append(Vector3i(x0 - 2, y0 - 2, 1))
	out.append(Vector3i(x0 + w + 1, y0 - 2, 1))
	for y in range(y0 - 1, y0 + h + 2):
		out.append(Vector3i(x0 - 3, y, 1))
		out.append(Vector3i(x0 + w + 2, y, 1))
	return out


## Konturun dışındaki yarı saydam koyu hat (mavi hattı çimenden ayırır); mana_guard_pixels'in bir birim dışı.
static func mana_guard_outline_pixels(x0: int, y0: int, w: int, h: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for x in range(x0 - 1, x0 + w + 1):
		out.append(Vector2i(x, y0 - 4))
	for x: int in [x0 - 2, x0 + w + 1]:
		out.append(Vector2i(x, y0 - 3))
	for x: int in [x0 - 3, x0 + w + 2]:
		out.append(Vector2i(x, y0 - 2))
	for y in range(y0 - 1, y0 + h + 2):
		out.append(Vector2i(x0 - 4, y))
		out.append(Vector2i(x0 + w + 3, y))
	return out


## Açılış sırası: alttaki uçlardan (0) üst ortaya (en büyük) doğru - prototipteki d = (alt - y) + max(0, w/2 + 3 - |x - orta|).
static func _guard_reveal(x: int, y: int, x0: int, y0: int, w: int, h: int) -> float:
	var cx: float = float(x0) + float(w) * 0.5
	return float(y0 + h + 1 - y) + maxf(0.0, float(w) * 0.5 + 3.0 - absf(float(x) + 0.5 - cx))


func _draw_mana_guard(x0: int, y0: int, w: int, h: int) -> void:
	var lim: float = _guard_p * _guard_reveal(x0 + w / 2, y0 - 3, x0, y0, w, h)
	var base: Color = HudTheme.SHIELD_BAR
	var dim: bool = shield_current <= 0.0
	var flash: float = _guard_flash / GUARD_FLASH_TIME
	var gx: float = float(x0) + float(w) * 0.5 - 40.0 + fmod(_guard_t * GUARD_GLINT_SPEED, 80.0)
	var shade: Color = HudTheme.OUTLINE
	shade.a = 0.55
	for p: Vector2i in mana_guard_outline_pixels(x0, y0, w, h):
		if _guard_reveal(p.x, p.y, x0, y0, w, h) <= lim + 1.0:
			_px(p.x, p.y, 1, 1, shade)
	for p: Vector3i in mana_guard_pixels(x0, y0, w, h):
		if _guard_reveal(p.x, p.y, x0, y0, w, h) > lim:
			continue
		var c: Color = base.lightened(0.3) if p.z == 0 else base
		if p.z == 0 and not dim and absf(float(p.x) - gx) < 1.5:
			c = base.lightened(0.8)
		if dim:
			c = c.lerp(HudTheme.MANA_GUARD_DIM, 0.7)
		if flash > 0.0:
			c = c.lerp(Color.WHITE, 0.65 * flash)
		_px(p.x, p.y, 1, 1, c)


## Dolu kısımdaki derzin rengi: dolgunun koyu tonu (çubuk dolu okunsun, bölme yine seçilsin).
static func filled_seam_color(col: Color) -> Color:
	return col.darkened(0.4)


func _draw() -> void:
	var x0: int = int(round(-WIDTH * 0.5))
	var y0: int = int(round(y_offset))
	_draw_carved_bar(Rect2i(x0, y0, int(WIDTH), int(HEIGHT)), health_ratio, _health_fill_color(), true)
	var bottom: int = y0 + int(HEIGHT)
	if show_shield:
		var sh_rect := Rect2i(x0, y0 + int(HEIGHT + GAP), int(WIDTH), int(round(HEIGHT * 0.72)))
		_draw_carved_bar(sh_rect, shield_ratio, HudTheme.SHIELD_BAR, false)
		bottom = sh_rect.end.y
	if _guard_p > 0.0:
		_draw_mana_guard(x0, y0, int(WIDTH), int(HEIGHT))
	if show_warmth:
		var wr := Rect2i(x0, bottom + int(GAP), int(WIDTH), WARMTH_HEIGHT)
		var col: Color = HudTheme.WARMTH_BAR if warmth_ratio > HudTheme.WARMTH_COLD_BELOW else HudTheme.WARMTH_BAR_COLD
		_draw_carved_bar(wr, warmth_ratio, col, false)
		if warmth_frozen:
			_px(wr.position.x, wr.position.y, wr.size.x, wr.size.y, HudTheme.WARMTH_FROST)
			_px(wr.position.x, wr.position.y, wr.size.x, 1, HudTheme.WARMTH_FROST.lightened(0.5))
