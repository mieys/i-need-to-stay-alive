extends Node2D

## Assasin Çocuk pasifi "Bıçak Uzmanlığı" görseli - "GÖLGE YANKISI" (kullanıcı seçimi 2026-11-16, madde 770; prototip C:
## tools/proto_20261116/assasin_pasif/asa_pasif_proto.py fx_echo). Eski görsel (madde 183: tetiklenme halkası + kırmızı dış hat + yıldız
## parıltıları) kaldırıldı. Pasif: yetenek kullanımından sonraki 3 sn +%30 kritik, +%15 hız, birimlerin içinden geçme (player.gd).
## Gövdeye (yerel Player ya da uzak kukla) eklenen TEK düğüm; assasin_ult_fx.gd trigger_passive() her yetenek kullanımında yeniler:
##  - Karakterin karesinin DÜZ kırmızı silüet kopyaları (shaders/assasin_passive_echo.gdshader): yakın çift (gövdenin iki yanında,
##    titreşerek açılıp kapanır) + uzak soluk çift + koşarken arkada kalan iz. Kopyalar gövdenin GEÇMİŞ konum/karesinden (HISTORY) çizilir:
##    durunca iki yana ayrılmış görünür, koşarken / atılırken arkada iz bırakır.
##  - Tetiklenince TRIGGER_TIME boyunca kopyalar geniş açılıp yerine oturur (ilk FLASH_TIME turuncu).
##  - Son BLINK_TIME sn kopyalar gövdeye geri çekilir ve solar; süre dolunca düğüm silinir.
## Düğüm gövde sprite'ının HEMEN ÖNÜNE (çocuk sırasında) taşınır: kopyalar karakterin ARKASINDA, gölgesinin üstünde çizilir. Gövdenin
## çocuğu olduğu için modulate'ini (görünmezlik saydamlığı, ulti koyu tonu) kendiliğinden miras alır. Gece ışığı YOK (gizlilik).
## Uzaklıklar karakter PİKSELİ cinsinden (gövde sprite'ının ölçeğiyle çarpılır - 48x48 dili, tam piksele yuvarlanır).

const ECHO_SHADER: Shader = preload("res://shaders/assasin_passive_echo.gdshader")
const BLINK_TIME := 0.6
const TRIGGER_TIME := 0.3
const FLASH_TIME := 0.12
const SPLIT_OPEN := 11.0 ## tetiklenme anında yakın çiftin gövdeden uzaklığı (karakter px)
const SPLIT_BASE := 4.0
const SPLIT_WOBBLE := 1.5
const SPLIT_HZ := 1.6
const HISTORY_SEC := 0.3
const FLASH_COLOR := Color(0.98, 0.455, 0.298)
## [gecikme sn, yan (-1 sol / +1 sağ / 0 iz), uzaklık çarpanı, renk, alfa] - prototip C ile aynı. Yan 0: sadece gövde yer değiştirdiyse görünür.
const ECHOES: Array = [
	[0.05, -1, 1.0, Color(0.871, 0.231, 0.18), 0.62],
	[0.05, 1, 1.0, Color(0.871, 0.231, 0.18), 0.62],
	[0.12, -1, 2.0, Color(0.667, 0.118, 0.141), 0.4],
	[0.12, 1, 2.0, Color(0.667, 0.118, 0.141), 0.4],
	[0.2, 0, 0.0, Color(0.439, 0.071, 0.11), 0.32],
]

static var _echo_mat: ShaderMaterial = null

var _time_left: float = 0.0
var _age: float = 0.0
var _clock: float = 0.0
var _sprite: AnimatedSprite2D = null
var _echoes: Array[Sprite2D] = []
## [saat, global konum, kare dokusu, flip_h] - en yeni sonda
var _history: Array = []


## Yeniden tetik süreyi KISALTMAZ (madde 775: "Kesintisiz Uzmanlık" görünmezlik boyunca uzun süre kurar; arada E/R kullanımı 3 sn'ye
## indirmesin); açılma vuruşu (_age) her tetikte yeniden oynar.
func refresh(duration: float) -> void:
	_time_left = maxf(_time_left, duration)
	_age = 0.0
	_ensure_parts()


## Kalan süreyi en fazla `t` yap (görünmezlik erken biterse); açılma vuruşunu yeniden oynatmaz.
func cap(t: float) -> void:
	_time_left = minf(_time_left, t)


func time_left() -> float:
	return _time_left


func echo_nodes() -> Array[Sprite2D]:
	return _echoes


func _ensure_parts() -> void:
	if _sprite == null or not is_instance_valid(_sprite):
		_sprite = get_parent().get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
		## Kopyalar karakterin ARKASINDA: düğümü gövde sprite'ının önüne al (player.tscn'de y_sort yok, çocuk sırası = çizim sırası).
		if _sprite != null and _sprite.get_parent() == get_parent() and get_index() > _sprite.get_index():
			get_parent().move_child(self, _sprite.get_index())
	if _echoes.is_empty():
		if _echo_mat == null:
			_echo_mat = ShaderMaterial.new()
			_echo_mat.shader = ECHO_SHADER
		for i in ECHOES.size():
			var e := Sprite2D.new()
			e.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			e.material = _echo_mat
			e.visible = false
			add_child(e)
			_echoes.append(e)
	_record()


func _process(delta: float) -> void:
	_time_left -= delta
	_age += delta
	_clock += delta
	var body: Node = get_parent()
	if _time_left <= 0.0 or body == null or body.get("is_dead") == true:
		name = "AssasinPassiveFxEnd" ## aynı karede yeniden tetiklenirse yeni düğüm asıl adı alabilsin (yoksa iki kopya takımı)
		queue_free()
		return
	_record()
	_update_echoes()


func _record() -> void:
	var s: AnimatedSprite2D = _sprite
	var body: Node2D = get_parent() as Node2D
	if body == null or s == null or not is_instance_valid(s) or s.sprite_frames == null or not s.sprite_frames.has_animation(s.animation):
		return
	_history.append([_clock, body.global_position, s.sprite_frames.get_frame_texture(s.animation, s.frame), s.flip_h])
	while _history.size() > 2 and _clock - float(_history[1][0]) > HISTORY_SEC:
		_history.pop_front()


## Gecikmeye en yakın (o andan eski ya da eşit) kayıt; yoksa en eskisi.
func _sample(delay: float) -> Array:
	var want: float = _clock - delay
	for i in range(_history.size() - 1, -1, -1):
		if float(_history[i][0]) <= want:
			return _history[i]
	return _history[0]


## Yakın çiftin gövdeden uzaklığı (karakter px) + kopyaların alfa çarpanı.
func split_and_fade() -> Vector2:
	var split: float
	if _age < TRIGGER_TIME:
		split = SPLIT_OPEN - (SPLIT_OPEN - SPLIT_BASE) * (1.0 - pow(1.0 - _age / TRIGGER_TIME, 3.0))
	else:
		split = SPLIT_BASE + SPLIT_WOBBLE * sin(TAU * SPLIT_HZ * _clock)
	var fade: float = 1.0
	if _time_left < BLINK_TIME:
		var k: float = clampf(_time_left / BLINK_TIME, 0.0, 1.0)
		split *= k
		fade = 0.35 + 0.65 * k
	return Vector2(split, fade)


func _update_echoes() -> void:
	var s: AnimatedSprite2D = _sprite
	if s == null or not is_instance_valid(s) or _history.is_empty():
		for e in _echoes:
			e.visible = false
		return
	var sf: Vector2 = split_and_fade()
	var px: float = absf(s.scale.x)
	for i in _echoes.size():
		var e: Sprite2D = _echoes[i]
		var cfg: Array = ECHOES[i]
		var rec: Array = _sample(float(cfg[0]))
		var side: int = int(cfg[1])
		var back: Vector2 = to_local(rec[1])
		if side == 0 and back.length() < px:
			e.visible = false ## iz kopyası: gövde yerinde duruyorsa tam arkasında kalır, çizmeye gerek yok
			continue
		e.visible = true
		e.texture = rec[2]
		e.flip_h = bool(rec[3])
		e.centered = s.centered
		e.offset = s.offset
		e.scale = s.scale
		e.rotation = s.rotation
		e.position = back + s.position + Vector2(roundf(side * sf.x * float(cfg[2])) * px, 0.0)
		var col: Color = FLASH_COLOR if _age < FLASH_TIME else cfg[3]
		e.self_modulate = Color(col.r, col.g, col.b, float(cfg[4]) * sf.y)
