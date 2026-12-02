extends Node2D

## SU YAŞAMI (2026-11-30, kullanıcı: "balık assetleri ... ada haritasının suyuna ekler misin animasyonlu hallerini yaratarak, sadece sağ sol yüzme
## animasyonları olsa yeterli, sadece bu değil suyun içini süslememiz gerekiyor başka şeylerle de"): profilin "su_yasami" özelliği açık haritada
## "Su" düğümünün içine, "Su/Su altı" ile "Su/Su" ARASINA konur -> yarı saydam su (+ dalgacık shader'ı) bunların ÜSTÜNDEN çizilir, her şey
## kendiliğinden su altında görünür (ayrı renk / saydamlık kodu yok). Dokular + bölgeler tools/gen_su_yasami.py'den (scripts/su_yasami_atlas.gd).
##  - Taban süsleri (kaya, mercan, çakıl, deniz çimi; arşivdeki "Deniz Tabani Tileseti") bu düğümün _draw'ında BİR KEZ çizilir.
##  - Animasyonlu yosun / kabarcık (6 kare x 150 ms) "Yosun" çocuğunda, yalnız kare değişince yeniden çizilir.
##  - Balıklar "Baliklar" çocuğunda: sağa/sola yüzer, durup dinlenir, döner; kıyıya / karaya gelince geri döner, oyuncu yaklaşınca kaçar.
## Yerleşim SABİT tohumla -> çok oyunculuda her istemcide aynı taban; balıklar yalnız süs (ağ yok, her istemci kendi yüzdürür).

const AtlasScript := preload("res://scripts/su_yasami_atlas.gd")
const MapProfilesScript := preload("res://scripts/map_profiles.gd")
const NODE_NAME := "SuYasami"
const KARE_SURE := 0.15
const TOHUM := 811300
## Hücre başına süs olasılığı, kıyıya uzaklığa (hücre) göre: sığlık kalabalık, açık su seyrek.
const SUS_SIK_KIYI := 0.085   ## d <= 2
const SUS_SIK_ORTA := 0.045   ## d <= 5
const SUS_SIK_ACIK := 0.018
const BALIK_HUCRE_BASINA := 70  ## kaç uygun su hücresine bir balık (110'da ekranda 2-3 balık kalıyordu)
const BALIK_EN_AZ := 10
const BALIK_EN_COK := 64
const KACMA_MESAFE := 44.0
const KACMA_HIZ := 52.0

var _tex_taban: Texture2D
var _tex_balik: Texture2D
var _hucre := Vector2(16, 16)
var _su: TileMapLayer
var _balik_ok := {}     ## Vector2i -> kıyıya uzaklık (hücre); balığın yüzebildiği hücreler
var _durgun: Array = [] ## [Rect2 hedef, Rect2 kaynak]
var _anim: Array = []   ## [Rect2 hedef, Rect2 kaynak (kare 0), faz]
var _baliklar: Array = []
var _tik := 0
var _tik_t := 0.0
var _kacma_t := 0.0
var _rng := RandomNumberGenerator.new()
var _yosun: Node2D
var _balik_dugum: Node2D


static func attach(harita: Node) -> Node2D:
	if harita == null:
		return null
	var su_kok := harita.get_node_or_null("Su") as Node2D
	var water := harita.get_node_or_null("Su/Su") as TileMapLayer
	if su_kok == null or water == null or su_kok.get_node_or_null(NODE_NAME) != null:
		return null
	var n: Node2D = (load("res://scripts/su_yasami.gd") as GDScript).new()
	n.name = NODE_NAME
	n.call("_kur", harita, water)
	su_kok.add_child(n)
	su_kok.move_child(n, water.get_index())
	return n


func _kur(harita: Node, water: TileMapLayer) -> void:
	_su = water
	_tex_taban = load(AtlasScript.TABAN_TEX) as Texture2D
	_tex_balik = load(AtlasScript.BALIK_TEX) as Texture2D
	if water.tile_set != null:
		_hucre = Vector2(water.tile_set.tile_size)
	_rng.seed = TOHUM
	var su := {}
	for c: Vector2i in water.get_used_cells():
		su[c] = true
	## Kara / kıyı karosu olan hücre balığa kapalı; batık yamaç + nilüfer hücresine süs konmaz (balık altından geçer).
	var kapali := {}
	for yol: String in ["Yer/Zemin Çimen", "Su/Su ayrıntılar 2"]:
		_isaretle(harita.get_node_or_null(yol) as TileMapLayer, kapali)
	var sus_kapali := {}
	for yol: String in ["Su/Su altı", "Su/Su ayrıntılar 3"]:
		_isaretle(harita.get_node_or_null(yol) as TileMapLayer, sus_kapali)
	var acik := {}
	for c: Vector2i in su:
		if not kapali.has(c):
			acik[c] = true
	_balik_ok = _uzaklik(acik)
	_suslari_yerlestir(sus_kapali)
	_baliklari_yerlestir()
	_yosun = Node2D.new()
	_yosun.name = "Yosun"
	_yosun.draw.connect(_yosun_ciz)
	add_child(_yosun)
	_balik_dugum = Node2D.new()
	_balik_dugum.name = "Baliklar"
	_balik_dugum.draw.connect(_balik_ciz)
	add_child(_balik_dugum)


func _isaretle(layer: TileMapLayer, hedef: Dictionary) -> void:
	if layer == null:
		return
	for c: Vector2i in layer.get_used_cells():
		hedef[c] = true


## Açık hücrelerde kıyıya (açık olmayan komşuya) 8 yönlü BFS uzaklığı: kıyı komşusu = 1.
func _uzaklik(acik: Dictionary) -> Dictionary:
	var d := {}
	var kuyruk: Array[Vector2i] = []
	for c: Vector2i in acik:
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				if (dx != 0 or dy != 0) and not acik.has(c + Vector2i(dx, dy)):
					d[c] = 1
					break
			if d.has(c):
				kuyruk.append(c)
				break
	var i := 0
	while i < kuyruk.size():
		var c: Vector2i = kuyruk[i]
		i += 1
		for dy in range(-1, 2):
			for dx in range(-1, 2):
				var n := c + Vector2i(dx, dy)
				if acik.has(n) and not d.has(n):
					d[n] = int(d[c]) + 1
					kuyruk.append(n)
	return d


func _hucre_merkez(c: Vector2i) -> Vector2:
	return _su.position + _su.map_to_local(c)


func _hucreye(p: Vector2) -> Vector2i:
	return _su.local_to_map(p - _su.position)


func _sec(bolge_kabul: Array) -> int:
	var toplam := 0.0
	for p: Array in AtlasScript.PARCALAR:
		if bolge_kabul.has(int(p[5])):
			toplam += float(p[6])
	var r := _rng.randf() * toplam
	for i in AtlasScript.PARCALAR.size():
		var p: Array = AtlasScript.PARCALAR[i]
		if not bolge_kabul.has(int(p[5])):
			continue
		r -= float(p[6])
		if r <= 0.0:
			return i
	return AtlasScript.PARCALAR.size() - 1


func _suslari_yerlestir(sus_kapali: Dictionary) -> void:
	var dolu := {}
	var hucreler: Array = _balik_ok.keys()
	hucreler.sort() ## sözlük sırası her istemcide aynı olmalı (sabit tohum + sabit sıra = aynı taban)
	for c: Vector2i in hucreler:
		if sus_kapali.has(c) or dolu.has(c):
			continue
		var d: int = _balik_ok[c]
		var sik := SUS_SIK_KIYI if d <= 2 else (SUS_SIK_ORTA if d <= 5 else SUS_SIK_ACIK)
		if _rng.randf() >= sik:
			continue
		var kabul: Array = [0, 1] if d <= 2 else ([1, 2] if d > 4 else [0, 1, 2])
		var p: Array = AtlasScript.PARCALAR[_sec(kabul)]
		var boyut := Vector2(float(p[2]), float(p[3]))
		## Tabanı hücre içinde rastgele bir noktaya oturur (bitkiler aşağıdan büyür).
		var dip := _hucre_merkez(c) + Vector2(_rng.randf_range(-5.0, 5.0), _rng.randf_range(-2.0, 6.0))
		var hedef := Rect2((dip - Vector2(boyut.x * 0.5, boyut.y)).round(), boyut)
		## Kapladığı hücrelerin hepsi süse uygun ve boş olmalı (kıyıya / nilüfere / başka süse binmez).
		var a := _hucreye(hedef.position)
		var b := _hucreye(hedef.end - Vector2.ONE)
		var uygun := true
		for y in range(a.y, b.y + 1):
			for x in range(a.x, b.x + 1):
				var h := Vector2i(x, y)
				if not _balik_ok.has(h) or sus_kapali.has(h) or dolu.has(h):
					uygun = false
		if not uygun:
			continue
		for y in range(a.y, b.y + 1):
			for x in range(a.x, b.x + 1):
				dolu[Vector2i(x, y)] = true
		var kaynak := Rect2(float(p[0]), float(p[1]), boyut.x, boyut.y)
		if int(p[4]) > 1:
			_anim.append([hedef, kaynak, _rng.randi_range(0, int(p[4]) - 1)])
		else:
			_durgun.append([hedef, kaynak])


func _baliklari_yerlestir() -> void:
	var aday: Array = []
	for c: Vector2i in _balik_ok:
		var d: int = _balik_ok[c]
		if d >= 2 and d <= 16:
			aday.append(c)
	aday.sort()
	var sayi := clampi(int(float(aday.size()) / BALIK_HUCRE_BASINA), BALIK_EN_AZ, BALIK_EN_COK)
	if aday.is_empty():
		return
	for i in sayi:
		var c: Vector2i = aday[_rng.randi() % aday.size()]
		_baliklar.append({
			"p": _hucre_merkez(c) + Vector2(_rng.randf_range(-6, 6), _rng.randf_range(-6, 6)),
			"yon": -1.0 if _rng.randf() < 0.5 else 1.0,
			"v": 0.0,
			"hedef_v": _rng.randf_range(6.0, 14.0),
			"t": _rng.randf_range(1.0, 5.0),
			"kare": _rng.randf_range(0.0, 4.0),
			"faz": _rng.randf_range(0.0, TAU),
			"tur": _rng.randi() % AtlasScript.BALIK_TUR,
			"kac": 0.0,
			## derinlik hissi: bazıları biraz soluk (daha derinde)
			"a": _rng.randf_range(0.7, 1.0),
		})


func _draw() -> void:
	for s: Array in _durgun:
		draw_texture_rect_region(_tex_taban, s[0], s[1])


func _yosun_ciz() -> void:
	for s: Array in _anim:
		var src: Rect2 = s[1]
		var k: int = (_tik + int(s[2])) % 6
		_yosun.draw_texture_rect_region(_tex_taban, s[0], Rect2(src.position + Vector2(src.size.x * k, 0), src.size))


func _balik_ciz() -> void:
	var cw := float(AtlasScript.BALIK_HUCRE.x)
	var ch := float(AtlasScript.BALIK_HUCRE.y)
	for f: Dictionary in _baliklar:
		var sutun := int(f["kare"]) % 4 + (4 if float(f["yon"]) > 0.0 else 0)
		var src := Rect2(sutun * cw, int(f["tur"]) * ch, cw, ch)
		var pos: Vector2 = (f["p"] as Vector2) - Vector2(cw, ch) * 0.5
		_balik_dugum.draw_texture_rect_region(_tex_balik, Rect2(pos.round(), Vector2(cw, ch)), src, Color(1, 1, 1, float(f["a"])))


func _process(delta: float) -> void:
	_tik_t += delta
	if _tik_t >= KARE_SURE:
		_tik_t -= KARE_SURE
		_tik += 1
		if not _anim.is_empty():
			_yosun.queue_redraw()
	if _baliklar.is_empty():
		return
	_kacma_t -= delta
	if _kacma_t <= 0.0:
		_kacma_t = 0.2
		_oyunculardan_kac()
	for f: Dictionary in _baliklar:
		_balik_guncelle(f, delta)
	_balik_dugum.queue_redraw()


func _oyunculardan_kac() -> void:
	var oyuncular := get_tree().get_nodes_in_group("player")
	if oyuncular.is_empty():
		return
	var konumlar: Array[Vector2] = []
	for o: Node in oyuncular:
		if o is Node2D:
			konumlar.append(to_local((o as Node2D).global_position))
	for f: Dictionary in _baliklar:
		var p: Vector2 = f["p"]
		for k: Vector2 in konumlar:
			if p.distance_squared_to(k) < KACMA_MESAFE * KACMA_MESAFE:
				f["yon"] = 1.0 if p.x >= k.x else -1.0
				f["kac"] = 0.9
				break


func _suda_mi(p: Vector2) -> bool:
	return int(_balik_ok.get(_hucreye(p), 0)) >= 1


func _balik_guncelle(f: Dictionary, delta: float) -> void:
	var kac: float = f["kac"]
	if kac > 0.0:
		f["kac"] = kac - delta
	else:
		f["t"] = float(f["t"]) - delta
		if float(f["t"]) <= 0.0:
			var r := randf()
			if r < 0.25:
				f["hedef_v"] = 0.0 ## dinlen
				f["t"] = randf_range(1.2, 3.0)
			else:
				if r < 0.45:
					f["yon"] = -float(f["yon"])
				f["hedef_v"] = randf_range(5.0, 15.0)
				f["t"] = randf_range(2.5, 6.0)
	var hedef: float = KACMA_HIZ if float(f["kac"]) > 0.0 else float(f["hedef_v"])
	var v: float = move_toward(float(f["v"]), hedef, (40.0 if float(f["kac"]) > 0.0 else 8.0) * delta)
	f["v"] = v
	var yon: float = f["yon"]
	var p: Vector2 = f["p"]
	## Önü (burnun 8 px ilerisi) su değilse geri dön.
	if not _suda_mi(p + Vector2(yon * 8.0, 0.0)):
		yon = -yon
		f["yon"] = yon
		if float(f["kac"]) > 0.0:
			f["kac"] = 0.0
	f["faz"] = float(f["faz"]) + delta * 0.9
	var yeni := p + Vector2(yon * v * delta, sin(float(f["faz"])) * 2.0 * delta)
	if _suda_mi(yeni):
		f["p"] = yeni
	elif _suda_mi(Vector2(yeni.x, p.y)):
		f["p"] = Vector2(yeni.x, p.y)
	## Kuyruk hızla çırpar: dururken yavaş, kaçarken hızlı.
	f["kare"] = float(f["kare"]) + delta * (2.5 + v * 0.45)
