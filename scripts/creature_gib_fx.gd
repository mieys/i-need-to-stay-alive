class_name CreatureGibFx
extends Node2D
## Yaratık ölüm parçalanması: ÇEVRİMDIŞI pişmiş KAROLU ATLAS animasyonunu bir kez oynatır (madde 1410 + 1413, docs/yaratik_parcalanma/).
## Kare ilerlemesi tek Tween (1/30 sn'lik adımlar, yalnız DEĞİŞEN karelerde geri çağrı); _process YOK. Kare değişince bir kez queue_redraw ->
## _draw o karenin karolarını (8x8, atlastan) çizer; kare değişmediği sürece (yerdeki ceset) yeniden çizim yok, renderer önbelleği çizer.
## Pişirme: tools/bake_creature_gibs.gd (kaynak = PlayerGibs + GibRaster + scripts/creature_gib_profiles.gd). Dosya yoksa (META'da id yok) özellik sessizce atlanır.
## MP: ek paket YOK. Karar host'ta (ağır darbe bilgisi orada) verilir, `death_state` RPC'sinin boş extra sözlüğüne "g" eklenir;
##     istemcide ipucu yoksa (net_dead yolu) tohumdan deterministik geri dönüş kararı çıkar.
## Doku: warm(id) arka planda yükletir; spawn() yalnız YÜKLENMİŞ veriyi alır (load_threaded_get, bloklamaz). Yüklenmediyse o ölümde parçalanma atlanır (takılma yok).

const META := preload("res://scripts/creature_gib_meta.gd").META
const GroundSlot := preload("res://scripts/ground_slot.gd")
const DIRS := ["on", "arka", "yan"]
const GROUP := &"creature_gibs"
## Kullanıcı kararı 2026-12-21: gore YALNIZ çok yüksek öldürücü darbede ya da kritik öldürmede; üst üste yığılmasın (hissiyat).
const MAX_ACTIVE := 4
## Öldürücü darbe azami canın en az bu oranıysa "çok yüksek hasar" sayılır.
const HEAVY_RATIO := 0.5
## İki parçalanma arasında en az bu kadar süre (host/tek oyunculu karar anında; istemci host ipucunu izler).
const MIN_GAP_SEC := 0.6
static var _last_gib_ms := -100000
const HOLD_SEC := 6.0
const FADE_SEC := 0.5
const FPS := 30.0
const DIR_PATH := "res://assets/fx/creature_gibs/"

static var _enabled_cache := -1
const MAX_RESIDENT_IDS := 8
## Bellekte tutulan atlasların toplam VRAM sınırı (KB, açılmış); aşılınca en eski çıkar (en yeni her zaman kalır).
const RESIDENT_KB := 16384
static var _warm := {}
static var _order: Array[String] = []
static var _res := {}

var _tex: Texture2D
var _seq: PackedInt32Array
var _idx: PackedInt32Array
var _cols := 1
var _tile := 8
var _org := Vector2.ZERO
var _frame := 0


static func enabled() -> bool:
	if _enabled_cache < 0:
		_enabled_cache = 0 if OS.get_environment("CREATURE_GIBS") == "0" else 1
	return _enabled_cache == 1


static func has_bake(id: String) -> bool:
	return META.has(id)


static func atlas_path(id: String) -> String:
	return "%s%s/atlas.png" % [DIR_PATH, id]


static func frames_path(id: String) -> String:
	return "%s%s/frames.res" % [DIR_PATH, id]


## Yaratık doğunca çağrılır: atlas + kare tablosunu arka planda yükletir (ilk ölümde senkron load() takılması olmasın).
## Aynı anda en çok MAX_RESIDENT_IDS yaratığın verisi bellekte tutulur (en az yakın zamanda doğan çıkar; yeniden doğarsa yine ısıtılır).
const ALIAS := {"minotaur9": "minotaur1"}


static func warm(id: String) -> void:
	id = ALIAS.get(id, id)
	if not enabled() or not META.has(id):
		return
	if _warm.has(id):
		var at: int = _order.find(id)
		if at >= 0 and at < _order.size() - 1:
			_order.remove_at(at)
			_order.append(id)
		return
	_warm[id] = true
	_order.append(id)
	while _order.size() > 1 and (_order.size() > MAX_RESIDENT_IDS or _resident_kb() > RESIDENT_KB):
		_evict(_order.pop_front())
	ResourceLoader.load_threaded_request(atlas_path(id), "Texture2D")
	ResourceLoader.load_threaded_request(frames_path(id), "Resource")


static func _resident_kb() -> int:
	var kb := 0
	for i: String in _order:
		kb += int((META[i] as Dictionary).get("vr", 0))
	return kb


static func _evict(id: String) -> void:
	_warm.erase(id)
	_res.erase(id)


static func _loaded(path: String, type: String) -> bool:
	var stt: int = ResourceLoader.load_threaded_get_status(path)
	if stt == ResourceLoader.THREAD_LOAD_LOADED:
		return true
	if stt == ResourceLoader.THREAD_LOAD_INVALID_RESOURCE:
		ResourceLoader.load_threaded_request(path, type)
	return false


static func _parse(id: String, tex: Texture2D, fr: Resource) -> Dictionary:
	if tex == null or fr == null:
		return {}
	var seqs: Array = fr.get_meta("s", [])
	if seqs.size() != 6:
		return {}
	var idxs: Array = []
	var starts: Array = []
	for q: PackedInt32Array in seqs:
		var ix := PackedInt32Array()
		var st := PackedInt32Array()
		var o := 0
		while o < q.size():
			st.append(q[o])
			ix.append(o + 1)
			o += 2 + q[o + 1]
		idxs.append(ix)
		starts.append(st)
	var d := {"tex": tex, "seqs": seqs, "idx": idxs, "starts": starts, "cols": int(fr.get_meta("cols", 1)),
		"tile": int(fr.get_meta("tile", 8)), "org": fr.get_meta("org", Vector2i.ZERO)}
	_res[id] = d
	return d


## Yüklenmiş veri (bloklamaz). Hazır değilse boş sözlük (o ölümde parçalanma atlanır, bir sonrakine hazır olsun diye istek tazelenir).
static func _data(id: String) -> Dictionary:
	if _res.has(id):
		return _res[id]
	var pa: String = atlas_path(id)
	var pf: String = frames_path(id)
	var a_ok: bool = _loaded(pa, "Texture2D")
	var f_ok: bool = _loaded(pf, "Resource")
	if not (a_ok and f_ok):
		return {}
	return _parse(id, ResourceLoader.load_threaded_get(pa) as Texture2D, ResourceLoader.load_threaded_get(pf))


## Senkron yükleme (yalnız test / araç; oyun yolunda KULLANILMAZ).
static func load_now(id: String) -> bool:
	if _res.has(id):
		return true
	if not META.has(id):
		return false
	var d: Dictionary = _parse(id, ResourceLoader.load(atlas_path(id), "Texture2D") as Texture2D, ResourceLoader.load(frames_path(id), "Resource"))
	if d.is_empty():
		return false
	if not _warm.has(id):
		_warm[id] = true
		_order.append(id)
	return true


## 0..1 deterministik sayı (aynı kimlik -> aynı sonuç, her istemcide).
static func seed_roll(net_id: int, id: String, salt := 0) -> float:
	var x: int = (net_id * 2654435761 + id.hash() * 40503 + salt * 97531 + 12345) & 0xffffffff
	x = ((x ^ (x >> 16)) * 0x45d9f3b) & 0xffffffff
	x = ((x ^ (x >> 16)) * 0x45d9f3b) & 0xffffffff
	x = x ^ (x >> 16)
	return float(x % 100000) / 100000.0


## Seçim kuralı: boss her zaman; değilse kritik öldürme ya da çok yüksek öldürücü darbe (azami canın >= HEAVY_RATIO'su). Şans yok.
static func should_gib(is_crit: bool, killing_hit: float, max_hp: float, is_boss := false) -> bool:
	if is_boss:
		return true
	if max_hp <= 0.0:
		return false
	return is_crit or killing_hit >= max_hp * HEAVY_RATIO


## Sıklık freni: son parçalanmadan bu yana MIN_GAP_SEC geçmediyse false. true dönerse zamanı kaydeder.
static func take_slot(now_ms: int) -> bool:
	if now_ms - _last_gib_ms < int(MIN_GAP_SEC * 1000.0):
		return false
	_last_gib_ms = now_ms
	return true


static func active_count(tree: SceneTree) -> int:
	return tree.get_nodes_in_group(GROUP).size()


## "g" ipucu: 0 = parçalanma yok, aksi halde 1 + bakış_satırı * 2 + çeşit (satır 0..3 = aşağı, yukarı, sol, sağ).
static func make_hint(row: int, variant: int) -> int:
	return 1 + clampi(row, 0, 3) * 2 + clampi(variant, 0, 1)


## Host / tek oyunculu: karar. Üst sınır burada DEĞİL (her istemci kendi yerel sayısına bakar, spawn'da).
static func plan(id: String, net_id: int, is_crit: bool, killing_hit: float, max_hp: float, row: int, is_boss := false) -> int:
	if not enabled() or not META.has(id):
		return 0
	if not should_gib(is_crit, killing_hit, max_hp, is_boss):
		return 0
	return make_hint(row, int(seed_roll(net_id, id, 2) * 2.0))


## İstemcide ipucu yoksa: darbe bilgisi yok -> parçalanma yok (host kararı gelmediyse göstermeyiz).
static func fallback_hint(_id: String, _net_id: int, _row: int) -> int:
	return 0


## Gerçek doğurma. Yaratığın sprite'ı gizlenir; başarıysa true. Üst sınır dolu / veri yok / henüz yüklenmedi -> false (bugünkü ölüm oynar).
static func spawn(enemy: Node2D, spr: Sprite2D, id: String, hint: int, parent: Node) -> bool:
	id = ALIAS.get(id, id)
	if hint <= 0 or spr == null or parent == null or not enabled() or not META.has(id):
		return false
	var tree: SceneTree = parent.get_tree()
	if tree == null or active_count(tree) >= MAX_ACTIVE and enemy.get("is_boss") != true:
		return false
	var row: int = (hint - 1) / 2
	var variant: int = (hint - 1) % 2
	var dir: int = 0 if row == 0 else (1 if row == 1 else 2)
	var data: Dictionary = _data(id)
	if data.is_empty():
		return false
	var m: Dictionary = META[id]
	var si: int = dir * 2 + variant
	var fx := CreatureGibFx.new()
	fx._tex = data["tex"]
	fx._seq = (data["seqs"] as Array)[si]
	fx._idx = (data["idx"] as Array)[si]
	fx._cols = int(data["cols"])
	fx._tile = int(data["tile"])
	var og: Vector2i = data["org"]
	fx._org = Vector2(og)
	fx.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fx.add_to_group(GROUP)
	parent.add_child(fx)
	enemy.set_meta(&"gib_fx", fx)
	## Yere inmiş ceset / parça / kan karakterlerin ALTINDA: zemin katmanı (haritanın hemen üstü, canlıların altı), madde 1413.
	GroundSlot.place(fx)
	var half: float = float(m["cell"]) * 0.5
	var local := Vector2(spr.offset.x, spr.offset.y + float((m["ry"] as Array)[dir]) - half) if spr.centered else spr.offset
	fx.global_position = spr.global_transform * local
	var sc: Vector2 = spr.global_transform.get_scale()
	var ps := Vector2.ONE
	if parent is Node2D:
		ps = (parent as Node2D).global_transform.get_scale()
	fx.scale = Vector2(absf(sc.x / ps.x) * (-1.0 if row == 2 else 1.0), absf(sc.y / ps.y))
	fx._play((data["starts"] as Array)[si], float(m.get("hold", HOLD_SEC)))
	if OS.get_environment("CREATURE_GIBS_LOG") == "1":
		print("PG GIBSPAWN ", id, " active=", active_count(tree))
	spr.visible = false
	var shadow: Node2D = enemy.get_node_or_null("Shadow") as Node2D
	if shadow:
		shadow.visible = false
	return true


func _play(starts: PackedInt32Array, hold: float) -> void:
	queue_redraw()
	var tw := create_tween()
	for i in range(1, starts.size()):
		tw.tween_interval(float(starts[i] - starts[i - 1]) / FPS)
		tw.tween_callback(_set_frame.bind(i))
	tw.tween_interval(hold)
	tw.tween_property(self, "modulate:a", 0.0, FADE_SEC)
	tw.tween_callback(queue_free)
	if hold < 1.0:
		return
	var snd := AudioStreamPlayer2D.new()
	snd.stream = PlayerGibs.SND_BURST[randi() % PlayerGibs.SND_BURST.size()]
	snd.volume_db = -3.0
	snd.pitch_scale = randf_range(0.92, 1.08)
	snd.max_distance = PlayerGibs.SND_DISTANCE
	add_child(snd)
	snd.finished.connect(snd.queue_free)
	snd.play()


func _set_frame(i: int) -> void:
	_frame = i
	queue_redraw()


## Yalnız kare değişince çalışır (30 Hz'e kadar, hareket süresince); yerleşmiş cesette çizim komutları önbellekte kalır.
func _draw() -> void:
	if _tex == null or _frame >= _idx.size():
		return
	var o: int = _idx[_frame]
	var n: int = _seq[o]
	var t: float = float(_tile)
	var sz := Vector2(t, t)
	for k in n:
		var e: int = _seq[o + 1 + k]
		var no: int = e & 0xffff
		draw_texture_rect_region(_tex, Rect2(float((e >> 16) & 255) * t - _org.x, float(e >> 24) * t - _org.y, t, t),
			Rect2(float(no % _cols) * t, float(no / _cols) * t, t, t))
