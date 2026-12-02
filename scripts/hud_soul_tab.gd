extends Control
## RUH KIYMIĞI ROZETİ (madde 865 kulağı, kullanıcı 2026-12-02: "paneli ufalt, sadece mevcut oyunda kazanılan ruh kıymıkları görünsün,
## oyun içinde birikince de arttığı gözüksün o kadar"). HUD'un SOL kenarına yapışık KÜÇÜK rozet: mor yıldız + BU OYUNDA kazanılan kıymık.
## Açılır panel / toplam / son kazançlar / sonraki kademe KALDIRILDI.
##
## Kazanç kaynağı: GameManager.run_shards_gained (main.gd _bank_meta -> _emit_shard_gain; her peer KENDİ kaydına yazar, ağ yok).
## Kazanınca: rozetten "+N" yükselir, sayı sayarak artar, rozet parlar, kıymık sesi yükselen tıklarla çalar.
## Debug / kilit açık modunda kıymık yazılmaz -> sayı sönük + ipucu. Telefon arayüzünde kurulmaz (hud.gd _create_soul_tab).

const DK := preload("res://scripts/menu_dark_kit.gd")
const HT := preload("res://scripts/hud_theme.gd")
const Loc := preload("res://scripts/localization.gd")

const FS := 32 ## m5x7 tam katı (stil rehberi 16/32/48)
const TAB_W := 96.0
const TAB_H := 48.0
const TOP_FRAC := 0.40 ## rozetin ekran yüksekliğindeki yeri (sağ sütundaki minimap + grup listesinin altı)
const ROLL_SEC := 0.7
## SAYAÇ SESİ (kullanıcı 2026-12-01: "artarken ses efekti çıkmalı tatmin edici"): sayı sayarken oyunun MEVCUT kıymık sesi (Ruh Mağazası /
## anahtar: events/crystal_collect.wav, sentez YOK) kısa aralıklarla tıklar, her tık majör gamda bir basamak yükselir, son tık bir oktav
## yukarıda ve biraz daha yüksek. Tık sayısı kazançla artar (+2 -> 2 tık, kademe -> 6-8 tık). Önizleme: tools/proto_20261201/ruh_kulak/ses_onizleme.py
const TICK_STREAM := preload("res://assets/audio/events/crystal_collect.wav")
const TICK_SCALE: Array[int] = [0, 2, 4, 5, 7, 9, 11] ## yarım ton; son tık her zaman 12 (oktav)
const TICK_MIN := 2
const TICK_MAX := 8
const TICK_GAP_MIN := 0.075
const TICK_DB := -11.0
const TICK_FINAL_DB := -7.0
const TICK_VOICES := 4

var _tab: PanelContainer
var _tab_count: Label

var _shown: int = 0
var _roll_tw: Tween
var _flash_tw: Tween
var _pending_plus: int = 0
var _plus_queued: bool = false
var _voices: Array[AudioStreamPlayer] = []
var _voice_i: int = 0
var _tick_tw: Tween


func _ready() -> void:
	name = "SoulTab"
	process_mode = Node.PROCESS_MODE_ALWAYS ## duraklatma (kart seçimi, dükkan) sırasında da sayar
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_build()
	_shown = GameManager.run_shards_earned
	_tab_count.text = str(_shown)
	if not GameManager.run_shards_gained.is_connected(_on_gained):
		GameManager.run_shards_gained.connect(_on_gained)
	get_viewport().size_changed.connect(_place)
	_place.call_deferred()
	_apply_disabled.call_deferred()


func _build() -> void:
	## Rozet: ekranın sol kenarına yapışık, sol köşeleri düz
	_tab = PanelContainer.new()
	var tsb := DK.sb(Color(HT.WIN_PANEL, 0.92), HT.WIN_LINE, 3, 6, 9.0)
	tsb.corner_radius_top_left = 0
	tsb.corner_radius_bottom_left = 0
	_tab.add_theme_stylebox_override("panel", tsb)
	_tab.custom_minimum_size = Vector2(TAB_W, TAB_H)
	_tab.mouse_filter = Control.MOUSE_FILTER_PASS ## yalnız ipucu için; tıklama yok
	_tab.tooltip_text = Loc.t("Ruh Kıymığı")
	add_child(_tab)
	var th := DK.h(6)
	_tab.add_child(th)
	th.add_child(DK.ShardIcon.new(23.0))
	_tab_count = DK.lbl("0", FS, HT.SOUL)
	_tab_count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	th.add_child(_tab_count)


func _place() -> void:
	if not is_inside_tree():
		return
	_tab.position = Vector2(-3.0, roundf(get_viewport_rect().size.y * TOP_FRAC)) ## sol çerçeve ekran dışında


func _apply_disabled() -> void:
	if not is_instance_valid(_tab_count) or not _shards_disabled():
		return
	_tab_count.add_theme_color_override("font_color", HT.DIM)
	_tab.tooltip_text = Loc.t("Bu modda kıymık yazılmaz")


## reason "tier:4" / "layer:2" / "time:3" / "victory:0" / "achievement:0" (main.gd _emit_shard_gain).
## main.gd sinyalden ÖNCE GameManager.run_shards_earned'i artırır -> hedef her zaman o.
func _on_gained(amount: int, _reason: String) -> void:
	_roll_to(GameManager.run_shards_earned)
	## Aynı bankalamada gelen parçalar (Kademe I/II/III + Süre) tek "+N" olarak yükselir, üst üste binmez.
	_pending_plus += amount
	if not _plus_queued:
		_plus_queued = true
		_flush_plus.call_deferred()


func _roll_to(target: int) -> void:
	if _roll_tw and _roll_tw.is_valid():
		_roll_tw.kill()
	_roll_tw = create_tween()
	_roll_tw.tween_method(_set_shown, _shown, target, ROLL_SEC)


func _set_shown(v: int) -> void:
	_shown = v
	_tab_count.text = str(v)


func _flush_plus() -> void:
	_plus_queued = false
	if _pending_plus > 0 and is_instance_valid(_tab):
		_float_plus(_pending_plus)
		_flash()
		_play_ticks(_pending_plus)
	_pending_plus = 0


## (oktav dahil) tık dizisi: [yarım ton, dB] - saf fonksiyon (test). Son tık oktav.
static func tick_plan(amount: int) -> Array:
	var n: int = clampi(amount, TICK_MIN, TICK_MAX)
	var out: Array = []
	for i in range(n - 1):
		out.append([TICK_SCALE[i], TICK_DB])
	out.append([12, TICK_FINAL_DB])
	return out


func _play_ticks(amount: int) -> void:
	if _voices.is_empty():
		for i in range(TICK_VOICES):
			var p := AudioStreamPlayer.new()
			p.stream = TICK_STREAM
			p.process_mode = Node.PROCESS_MODE_ALWAYS
			add_child(p)
			_voices.append(p)
	if _tick_tw and _tick_tw.is_valid():
		_tick_tw.kill() ## yeni kazanç eski diziyi keser (üst üste binmesin)
	var plan: Array = tick_plan(amount)
	var gap: float = maxf(TICK_GAP_MIN, ROLL_SEC / float(plan.size()))
	_tick_tw = create_tween()
	for i in range(plan.size()):
		if i > 0:
			_tick_tw.tween_interval(gap)
		_tick_tw.tween_callback(_tick.bind(int(plan[i][0]), float(plan[i][1])))


func _tick(semitones: int, db: float) -> void:
	var p: AudioStreamPlayer = _voices[_voice_i % _voices.size()]
	_voice_i += 1
	p.pitch_scale = pow(2.0, float(semitones) / 12.0)
	p.volume_db = db
	p.play()


## Rozetten "+N" yükselir (konum + saydamlık; ölçek animasyonu piksel yazıyı bulandırırdı, stil rehberi 3).
func _float_plus(amount: int) -> void:
	var l := DK.lbl("+%d" % amount, FS, HT.SOUL, HORIZONTAL_ALIGNMENT_CENTER)
	l.add_theme_color_override("font_outline_color", HT.DEEP)
	l.add_theme_constant_override("outline_size", 6)
	add_child(l)
	l.size = Vector2(TAB_W, 36)
	var start := _tab.position + Vector2(0.0, -30.0)
	l.position = start
	var tw := l.create_tween().set_parallel(true)
	tw.tween_property(l, "position:y", start.y - 54.0, 1.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.5).set_delay(0.8)
	tw.chain().tween_callback(l.queue_free)


func _flash() -> void:
	if _flash_tw and _flash_tw.is_valid():
		_flash_tw.kill()
	_tab.modulate = Color(1.6, 1.35, 1.7)
	_flash_tw = _tab.create_tween()
	_flash_tw.tween_property(_tab, "modulate", Color.WHITE, 0.6)


func _shards_disabled() -> bool:
	var main: Node = get_tree().current_scene if is_inside_tree() else null
	if main and main.has_method("_record_skip_reason"):
		var why: String = str(main.call("_record_skip_reason"))
		return why != "" and why != "headless"
	return false
