extends Node2D

## Matthew pasifi "Yıldırım Hızı"nın görseli - HAYALET HIZ İZİ (madde 781, kullanıcı seçimi 2026-11-17; prototip
## tools/proto_20261117/matthew_pasif/mt_pasif_proto.py, 10. tur "A yavaş giriş" + 9. tur sakin gövde çizgileri). Eski görsel (madde 98:
## yerde 1 sn kalan şimşek damgaları, trail.png / trail_max.png) kaldırıldı.
##  - HAYALET KOPYALAR: gövdenin GEÇMİŞ konum + karesinden (GHOST_GAP aralıkla) düz sarı silüetler (shaders/matthew_ghost_echo.gdshader,
##    1 texel sarı hale). Kopya sayısı ÖLÇÜLEN hıza bağlı: her +%10 hız bir kopya, taban hızda HİÇ iz yok (pasif tavanı +%15 = 1 kopya),
##    en çok 7 -> iz hızla uzar (Q atılışında en uzun).
##  - ELEKTRİK ÇİZGİLERİ: HER çizgi Matthew'in KENDİ silüetinden (rastgele pikselden gidiş yönünün tersine yürüyüp silüetin kenarından)
##    çıkar, gövdeye BAĞLI kalır (sahibin yerel koordinatında çizilir), 1 px zikzak (3-5 px'te bir 1-2 px kırılır, kırılmalar bağlı),
##    0,1 sn'de bir çıtırdar; ömür 0,35 sn: uzar, sonra kuyruk gövdeye geri çekilir. Saniyede 2 + 2 x kopya çizgi (kopya yoksa yok).
##  - DURUNCA (ölçülen hız MOVING_SPEED altına düşünce ya da seviye 0): kopyalar o anki yerlerinden SLOW_IN_TIME'da (1 - s)^2 ile
##    YAVAŞLAYARAK gövdeye girer, koşu karelerinde donar, yarıya kadar solar; çizgiler de aynı eğriyle çekilir.
## Hız SAHİBİN GERÇEK yer değiştirmesinden ölçülür (velocity değil): tween'le atılan Q da, ağ konumuyla kayan uzak kukla da aynı izi
## kendiliğinden üretir -> ağda yeni alan YOK. Seviye (0 kapalı / 1 normal / 2 güçlenmiş) yalnız rengi + güçlenmiş vuruş noktalarını
## belirler: kasterde hız birikiminden, kuklada main.gd extra["mt"]'den.
## Güçlenmiş izin VURUŞU player.gd _matthew_trail_scan'de (kullanıcı seçimi: "hayalet izine değen alsın") - bu düğüm yalnız
## `points` (canlı kopyaların gövde ortaları, DÜNYA) listesini tutar; kukla tarafında okunmaz.
## Düğüm gövde sprite'ının HEMEN ÖNÜNE (çocuk sırasında) taşınır: kopyalar + çizgiler karakterin ARKASINDA çizilir (player.tscn'de y_sort yok).
## E "Elektrik Topu" sürerken (gövde gizli, sahibin `_matthew_ball_fx`'i var; 2026-11-18 kullanıcı isteği): hayalet kopya YOK, yalnız elektrik
## çizgileri - aynı kurallarla ama TOPUN silüetinden çıkar; taban hızda da çıkar (en az BALL_LINE_MIN_GHOSTS kopyalık sıklık). Top ağda zaten
## gider (extra["mt"][0]) ve kukla aynı betiği koşar -> ağda yeni alan yok.

const ML := preload("res://scripts/matthew_lightning.gd")
const NightGlowScript := preload("res://scripts/night_glow.gd")
const ECHO_SHADER: Shader = preload("res://shaders/matthew_ghost_echo.gdshader")

## Renkler (prototip paleti = şimşek sayfalarının paleti)
const COL_AMB := Color8(204, 136, 20)
const COL_YEL := Color8(250, 208, 52)
const COL_PALE := Color8(255, 240, 140)
const COL_CREAM := Color8(255, 255, 232)

var level: int = 0 ## 0 kapalı, 1 normal, 2 güçlenmiş
var intensity: float = 1.0 ## 0..1 hız birikimi / tavan - normal izin görünürlüğü
var points: Array = [] ## güçlenmiş iz vuruş noktaları: [[Vector2 dünya konumu, float saat], ...] (her kare yeniden kurulur)

static var _echo_mat: ShaderMaterial = null
static var _masks: Dictionary = {} ## kare dokusu -> [genişlik, yükseklik, PackedByteArray maske] (aynı kare bir kez okunur)

var _sprite: AnimatedSprite2D = null
var _src: AnimatedSprite2D = null ## çizgilerin çıktığı sprite: gövde ya da (E topu sürerken) topun sprite'ı
var _src_pos: Vector2 = Vector2.ZERO ## _src'nin bu düğümdeki (= sahibin yerel) konumu
var _ball_mode: bool = false
var _echoes: Array[Sprite2D] = []
var _lines_node: Node2D = null
var _glow: Node2D = null
var _clock: float = 0.0
var _history: Array = [] ## [saat, global konum, kare dokusu, flip_h] - en yeni sonda
var _speed: float = 0.0 ## yumuşatılmış ölçülen hız (dünya birimi/sn)
var _dir: Vector2 = Vector2.RIGHT ## son gidiş yönü
var _has_prev: bool = false
var _prev_pos: Vector2 = Vector2.ZERO
var _moving: bool = false
var _still_frames: int = 99 ## art arda yer değiştirmeyen kare sayısı (durmayı ANINDA yakalar; yumuşatılmış hız geç düşer)
var _stop_t: float = -1.0 ## durduktan beri geçen sn (< 0: koşuyor ya da hiç iz yok)
var _frozen: Array = [] ## durma anındaki kopyalar: [yerel ofset, doku, flip, renk, alfa]
var _lines: Array = [] ## [doğum saati, başlangıç (kare pikseli), adım (Vector2i), dik (Vector2i), uzunluk, tohum]
var _spawn_acc: float = 0.0
var _glow_k: float = 0.0


func _ready() -> void:
	_ensure_parts()


func _ensure_parts() -> void:
	var body: Node = get_parent()
	if body == null:
		return
	if _sprite == null or not is_instance_valid(_sprite):
		_sprite = body.get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
		if _sprite != null and _sprite.get_parent() == body and get_index() > _sprite.get_index():
			body.move_child(self, _sprite.get_index())
	if _echoes.is_empty():
		if _echo_mat == null:
			_echo_mat = ShaderMaterial.new()
			_echo_mat.shader = ECHO_SHADER
		for i in ML.GHOST_MAX:
			var e := Sprite2D.new()
			e.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			e.material = _echo_mat
			e.visible = false
			add_child(e)
			_echoes.append(e)
	if _lines_node == null:
		_lines_node = Node2D.new()
		_lines_node.name = "SpeedLines"
		_lines_node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(_lines_node) ## kopyalardan SONRA: çizgiler kopyaların üstünde, gövdenin arkasında
		_lines_node.draw.connect(_draw_lines)
	if _glow == null and is_inside_tree():
		## Gece ışığı (2026-10-13, kullanıcı: "yıldırım izi karanlıkta parıldamalı") - eski damgalarda vardı; artık izle birlikte
		## giden tek ışık, gücü get_night_glow_energy()'den (iz görünürken 1, girerken söner).
		_glow = NightGlowScript.attach(self, {"color": Color(1.0, 0.86, 0.3), "radius": 26.0, "energy": 0.5, "flicker": 0.2})


func get_night_glow_energy() -> float:
	return _glow_k


func get_night_glow_color() -> Color:
	return Color(1.0, 0.93, 0.55) if level >= 2 else Color(1.0, 0.86, 0.3)


## Taban hızda 0 (iz yok); her +%10 hız bir kopya (pasif tavanı +%15 = 1), en çok GHOST_MAX.
static func ghost_count(speed_mult: float) -> int:
	return clampi(int(floorf((speed_mult - 1.0) / ML.GHOST_STEP + 0.0001)), 0, ML.GHOST_MAX)


static func _rnd(i: float, k: float) -> float:
	var v: float = sin(i * 12.9898 + k * 78.233) * 43758.5453
	return v - floorf(v)


func _process(delta: float) -> void:
	_clock += delta
	_ensure_parts()
	var body: Node2D = get_parent() as Node2D
	if body == null or _sprite == null or not is_instance_valid(_sprite):
		return
	_measure(body, delta)
	var ball_spr: AnimatedSprite2D = _ball_sprite(body) if not _sprite.visible else null
	var ball_mode: bool = ball_spr != null
	if ball_mode != _ball_mode: ## kaynak değişti (top açıldı / kapandı): eski çizgiler öbür sprite'ın kare pikselinde, sil
		_ball_mode = ball_mode
		_lines.clear()
		_spawn_acc = 0.0
	if not _sprite.visible and not ball_mode: ## gövde gizli, top da yok - iz yok
		_hide_all()
		return
	var mult: float = _speed / ML.GHOST_BASE_SPEED
	if ball_mode:
		## E topu: kopya yok (geçmiş tutulmaz - top bitince eski konumda hayalet çakmasın), yalnız topun silüetinden çizgiler.
		_src = ball_spr
		_src_pos = (ball_spr.get_parent() as Node2D).position + ball_spr.position
		_history.clear()
		for e: Sprite2D in _echoes:
			e.visible = false
		_frozen.clear()
		points.clear()
		var ball_active: bool = level > 0 and _moving
		if ball_active:
			_stop_t = -1.0
		else:
			_update_stopping(delta)
		_update_lines(delta, ball_active, maxi(ghost_count(mult), ML.BALL_LINE_MIN_GHOSTS))
		_glow_k = 1.0 if ball_active else (0.0 if _stop_t < 0.0 else maxf(0.0, 1.0 - _stop_t / ML.GHOST_SLOW_IN_TIME))
		return
	_src = _sprite
	_src_pos = _sprite.position
	_record(body)
	## Hız tabanın üstüne çıkmadıysa (kopya yok) iz tamamen kapalı - çizgi de yok.
	var active: bool = level > 0 and _moving and ghost_count(mult) > 0
	if active:
		_stop_t = -1.0
		_frozen.clear()
		## Tek karelik duraksamada (ağ / kare titremesi) kopyalar olduğu yerde bekler: geçmiş izlenirse koşu hızıyla gövdeye çarpardı.
		if _still_frames == 0:
			points.clear()
			_update_running(body, ghost_count(mult))
	else:
		points.clear()
		_update_stopping(delta)
	_update_lines(delta, active, ghost_count(mult))
	_glow_k = 1.0 if active else (0.0 if _stop_t < 0.0 else maxf(0.0, 1.0 - _stop_t / ML.GHOST_SLOW_IN_TIME))


## Sahibin E topu sürüyorsa topun sprite'ı (player.gd / remote_player.gd `_matthew_ball_fx` -> fx_matthew_ball.gd `_sprite`), yoksa null.
func _ball_sprite(body: Node) -> AnimatedSprite2D:
	var fx: Variant = body.get("_matthew_ball_fx")
	if not (fx is Node2D) or not is_instance_valid(fx):
		return null
	var spr: Variant = (fx as Node2D).get("_sprite")
	if not (spr is AnimatedSprite2D) or not is_instance_valid(spr) or not (spr as AnimatedSprite2D).visible:
		return null
	return spr as AnimatedSprite2D


func _measure(body: Node2D, delta: float) -> void:
	var pos: Vector2 = body.global_position
	if not _has_prev:
		_has_prev = true
		_prev_pos = pos
		return
	var step: Vector2 = pos - _prev_pos
	_prev_pos = pos
	if step.length() > ML.GHOST_TELEPORT_DIST: ## ışınlanma / yeniden doğma: araya iz çekme
		_history.clear()
		_speed = 0.0
		return
	var raw: float = step.length() / maxf(delta, 0.0001)
	_speed = lerpf(_speed, raw, 1.0 - exp(-delta * 14.0))
	if step.length() > 0.01:
		_dir = step.normalized()
	## DURMA anlık yer değiştirmeden: 2 kare üst üste kıpırdamazsa durdu (yumuşatılmış hızı beklemek kopyaları önce koşu hızıyla gövdeye
	## sokuyordu - "yavaş giriş" hiç görünmüyordu). Tek karelik duraksama tolere edilir.
	_still_frames = 0 if raw > ML.MOVING_SPEED else mini(_still_frames + 1, 99)
	_moving = _still_frames < 2


func _record(body: Node2D) -> void:
	var s: AnimatedSprite2D = _sprite
	if s.sprite_frames == null or not s.sprite_frames.has_animation(s.animation):
		return
	_history.append([_clock, body.global_position, s.sprite_frames.get_frame_texture(s.animation, s.frame), s.flip_h])
	while _history.size() > 2 and _clock - float(_history[1][0]) > ML.GHOST_HISTORY_SEC:
		_history.pop_front()


## Gecikmeye en yakın (o andan eski ya da eşit) kayıt; yoksa en eskisi.
func _sample(delay: float) -> Array:
	var want: float = _clock - delay
	for i in range(_history.size() - 1, -1, -1):
		if float(_history[i][0]) <= want:
			return _history[i]
	return _history[0]


func _ghost_style(u: float) -> Color:
	var col: Color = COL_PALE if u < 0.34 else (COL_YEL if u < 0.67 else COL_AMB)
	var a: float = 0.55 - 0.4 * u
	if level < 2:
		a *= lerpf(0.6, 1.0, clampf(intensity, 0.0, 1.0))
	return Color(col.r, col.g, col.b, a)


func _place_echo(e: Sprite2D, local_off: Vector2, tex: Texture2D, flip: bool, col: Color) -> void:
	var s: AnimatedSprite2D = _sprite
	e.visible = true
	e.texture = tex
	e.flip_h = flip
	e.centered = s.centered
	e.offset = s.offset
	e.scale = s.scale
	e.rotation = s.rotation
	## Kopya da karakter pikseli ızgarasında dursun (gövdeye göre tam piksel).
	var px: float = absf(s.scale.x)
	e.position = s.position + Vector2(roundf(local_off.x / px), roundf(local_off.y / px)) * px
	## DERİNLİK (madde 784, kullanıcı: "yukarı doğru yürüyünce hız izi arkasında görünmüyor"): yukarıdan bakışta GÜNEYDEKİ kopya öndedir.
	## Düğüm gövdenin arkasında olduğu için yukarı koşarken (kopyalar gövdenin altında) gövde onları tamamen örtüyordu -> gövdeden aşağıda
	## kalan kopya gövdenin ÖNÜNE (z 1, sahibin içinde göreli) çizilir; yana / yukarıdaki kopyalar arkada kalır.
	## Öndeki kopya gövdenin üstüne biner: Matthew sarıya boğulmasın diye alfası FRONT_ALPHA ile kısılır.
	var front: bool = local_off.y > px * 2.0
	e.z_index = 1 if front else 0
	e.self_modulate = Color(col.r, col.g, col.b, col.a * (ML.GHOST_FRONT_ALPHA if front else 1.0))


func _update_running(body: Node2D, n: int) -> void:
	var px: float = absf(_sprite.scale.x)
	var used: int = 0
	if not _history.is_empty():
		for i in range(n, 0, -1): ## uzaktan yakına (yakın kopya üstte)
			var rec: Array = _sample(float(i) * ML.GHOST_GAP)
			var off: Vector2 = to_local(rec[1])
			if off.length() < px:
				continue
			var u: float = float(i - 1) / float(maxi(1, n - 1))
			_place_echo(_echoes[used], off, rec[2], bool(rec[3]), _ghost_style(u))
			used += 1
			if level >= 2:
				points.append([Vector2(rec[1]) + ML.BODY_CENTER * body.global_scale, _clock])
	if level >= 2:
		points.append([body.global_position + ML.BODY_CENTER * body.global_scale, _clock])
	for j in range(used, _echoes.size()):
		_echoes[j].visible = false


func _update_stopping(delta: float) -> void:
	if _stop_t < 0.0:
		## Durma anı: görünen kopyaları dondur (yerel ofset, kare, renk).
		_stop_t = 0.0
		_frozen.clear()
		for e: Sprite2D in _echoes:
			if e.visible:
				var c0: Color = e.self_modulate
				if e.z_index == 1: ## öndeki kopyanın kısılmış alfası geri açılır (_place_echo yeniden kısar - iki kez kısılmasın)
					c0.a /= ML.GHOST_FRONT_ALPHA
				_frozen.append([e.position - _sprite.position, e.texture, e.flip_h, c0])
	else:
		_stop_t += delta
	var s: float = clampf(_stop_t / ML.GHOST_SLOW_IN_TIME, 0.0, 1.0)
	var k: float = (1.0 - s) * (1.0 - s)
	var used: int = 0
	if s < 1.0:
		for f: Array in _frozen:
			var col: Color = f[3]
			col.a *= 1.0 - 0.5 * s
			_place_echo(_echoes[used], Vector2(f[0]) * k, f[1], bool(f[2]), col)
			used += 1
	else:
		_frozen.clear()
	for j in range(used, _echoes.size()):
		_echoes[j].visible = false


func _hide_all() -> void:
	for e: Sprite2D in _echoes:
		e.visible = false
	_frozen.clear()
	_lines.clear()
	points.clear()
	_stop_t = -1.0
	_glow_k = 0.0
	if _lines_node != null:
		_lines_node.queue_redraw()


# ---------------------------------------------------------------- elektrik çizgileri

## Karenin silüet maskesi (alfa >= 0,5), kare dokusu başına bir kez.
static func _mask_of(tex: Texture2D) -> Array:
	if tex == null:
		return []
	if _masks.has(tex):
		return _masks[tex]
	var img: Image = tex.get_image()
	if img == null:
		return []
	if img.is_compressed():
		img.decompress()
	var w: int = img.get_width()
	var h: int = img.get_height()
	var m := PackedByteArray()
	m.resize(w * h)
	for y in h:
		for x in w:
			m[y * w + x] = 1 if img.get_pixel(x, y).a >= 0.5 else 0
	var out: Array = [w, h, m]
	_masks[tex] = out
	return out


## Gidiş yönünün tersi, 8 yöne yuvarlanmış tam piksel adımı.
func _back_step() -> Vector2i:
	var a: float = roundf((-_dir).angle() / (PI / 4.0)) * (PI / 4.0)
	return Vector2i(int(roundf(cos(a))), int(roundf(sin(a))))


func _spawn_line(mult: float) -> void:
	var s: AnimatedSprite2D = _src
	if s == null or not is_instance_valid(s):
		return
	if s.sprite_frames == null or not s.sprite_frames.has_animation(s.animation):
		return
	var mk: Array = _mask_of(s.sprite_frames.get_frame_texture(s.animation, s.frame))
	if mk.is_empty():
		return
	var w: int = mk[0]
	var h: int = mk[1]
	var m: PackedByteArray = mk[2]
	var seed_i: int = randi() % 100000
	## Rastgele dolu piksel (birkaç deneme), sonra geriye doğru silüetin dışına yürü -> çizgi silüetin arka kenarından çıkar.
	var p := Vector2i(-1, -1)
	for _try in range(12):
		var cx: int = randi() % w
		var cy: int = randi() % h
		var mx: int = (w - 1 - cx) if s.flip_h else cx
		if m[cy * w + mx] == 1:
			p = Vector2i(cx, cy)
			break
	if p.x < 0:
		return
	var step: Vector2i = _back_step()
	var guard: int = 0
	while guard < 64:
		guard += 1
		var q: Vector2i = p + step
		if q.x < 0 or q.y < 0 or q.x >= w or q.y >= h:
			break
		var qx: int = (w - 1 - q.x) if s.flip_h else q.x
		if m[q.y * w + qx] == 0:
			p = q
			break
		p = q
	var speed_px: float = _speed / ML.WORLD_TEXEL
	var L: float = minf(ML.LINE_MAX_PX, ML.LINE_LEN_K * speed_px * mult) * (0.55 + 0.45 * _rnd(float(seed_i), 34.0))
	if step.x != 0 and step.y != 0:
		L *= 0.75 ## çapraz adım ~1,4 px
	_lines.append([_clock, p, step, Vector2i(-step.y, step.x), maxf(L, 4.0), seed_i, w, h])


func _update_lines(delta: float, active: bool, n: int) -> void:
	var mult: float = _speed / ML.GHOST_BASE_SPEED
	if active:
		_spawn_acc += delta * (ML.LINE_RATE_BASE + ML.LINE_RATE_PER_GHOST * float(n))
		while _spawn_acc >= 1.0:
			_spawn_acc -= 1.0
			_spawn_line(mult)
	else:
		_spawn_acc = 0.0
	var i: int = 0
	while i < _lines.size():
		if _clock - float(_lines[i][0]) >= ML.LINE_LIFE:
			_lines.remove_at(i)
			continue
		i += 1
	if _lines_node != null and _src != null and is_instance_valid(_src):
		_lines_node.position = _src_pos
		_lines_node.scale = _src.scale
		_lines_node.queue_redraw()


func _draw_lines() -> void:
	if _lines.is_empty() or _src == null or not is_instance_valid(_src):
		return
	var strong: bool = level >= 2
	var base_a: float = (1.0 if strong else lerpf(0.6, 1.0, clampf(intensity, 0.0, 1.0))) * ML.LINE_ALPHA
	var retract: float = 1.0
	if _stop_t >= 0.0:
		var s: float = clampf(_stop_t / ML.GHOST_SLOW_IN_TIME, 0.0, 1.0)
		retract = (1.0 - s) * (1.0 - s)
	var crack: int = int(_clock / ML.LINE_CRACK_SEC)
	for ln: Array in _lines:
		var age: float = _clock - float(ln[0])
		var u: float = age / ML.LINE_LIFE
		var L: float = float(ln[4])
		var reach: float = (L * u / 0.3) if u < 0.3 else L * (1.0 - (u - 0.3) / 0.7)
		reach *= retract
		if reach < 1.0:
			continue
		var a_life: float = base_a * (1.0 if u < 0.85 else 1.0 - (u - 0.85) / 0.15)
		var p0: Vector2i = ln[1]
		var stp: Vector2i = ln[2]
		var perp: Vector2i = ln[3]
		var sd: int = ln[5]
		var origin: Vector2 = _src.offset + ((Vector2(-float(ln[6]) * 0.5, -float(ln[7]) * 0.5)).floor() if _src.centered else Vector2.ZERO) ## kare sol üstü
		## Zikzak profili: her parça 3-5 px, ofset -amp..amp (kuyruk yarısında amp 2), ilk parça düz (silüetten temiz çıkış).
		var offs := PackedInt32Array()
		var d: int = 0
		var seg: int = 0
		while d < int(L) + 6:
			var seg_len: int = 3 + int(_rnd(float(sd * 31 + seg), 40.0 + float(crack)) * 3.0)
			var amp: int = 1 if float(d) < L * 0.45 else 2
			var o: int = 0 if seg == 0 else int(roundf((_rnd(float(sd * 31 + seg), 50.0 + float(crack)) - 0.5) * 2.0 * float(amp)))
			for _k in seg_len:
				offs.append(o)
			d += seg_len
			seg += 1
		var prev_o: int = 0
		for di in range(int(ceilf(reach))):
			var f: float = float(di) / maxf(L, 1.0)
			var col: Color
			if f < 0.3:
				col = COL_CREAM if strong else COL_PALE
			elif f < 0.7:
				col = COL_YEL
			else:
				col = COL_AMB
			var a: float = a_life * (1.0 - 0.6 * f)
			var o: int = offs[di]
			var base_px: Vector2i = p0 + stp * di
			if di > 0 and o != prev_o: ## kırılma: dik bağ (kesintisiz)
				var sg: int = 1 if o > prev_o else -1
				var kk: int = prev_o + sg
				while kk != o:
					_px(origin, base_px + perp * kk, col, a)
					kk += sg
				if strong and f < 0.6 and _rnd(float(sd * 7 + di), 60.0 + float(crack)) > 0.8: ## tavanda kısa dal
					_px(origin, base_px + perp * (o - sg) - stp, COL_PALE, a * 0.75)
			var c: Vector2i = base_px + perp * o
			_px(origin, c, col, a)
			if f < 0.45:
				_px(origin, c + perp, COL_YEL, a * 0.22)
				_px(origin, c - perp, COL_YEL, a * 0.22)
			prev_o = o


func _px(origin: Vector2, c: Vector2i, col: Color, a: float) -> void:
	_lines_node.draw_rect(Rect2(origin + Vector2(c), Vector2.ONE), Color(col.r, col.g, col.b, a))


## Canlı güçlenmiş iz noktalarının konumları (player.gd vuruş taraması).
func live_points() -> PackedVector2Array:
	var out := PackedVector2Array()
	for p: Array in points:
		out.append(p[0])
	return out


func _exit_tree() -> void:
	points.clear()
